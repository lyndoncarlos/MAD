class_name Enemy
extends Node2D
## Grey-box enemy, pooled and driven by EnemyManager (it has no _physics_process of its own).
## States: BURROWED (warning, harmless, untargetable) -> BURSTING (fast lunge in a locked
## direction) -> CHASING (walks at the hero). RING-style enemies start in CHASING.
## All positions are world positions (the manager sits at the world origin), so this
## class uses `position`, not `global_position`.

signal died(enemy: Enemy)
## A ranged enemy threw something; the manager turns it into an EnemyShot.
signal shot_fired(enemy: Enemy, direction: Vector2)
## A fleeing thief got far enough away; the manager removes it without a kill.
signal escaped(enemy: Enemy)

const KNOCKBACK_DECAY := 1000.0
const CALM_TINT := Color(0.82, 0.74, 1.0)
## Elites shrug off most weapon knockback, so a spear cannot pin a Tiyanak Alpha in place.
const ELITE_KNOCKBACK_SCALE := 0.25
## Elites feel only this share of a slow: a 40% slow becomes 20%.
const ELITE_SLOW_SCALE := 0.5
## A blink never lands closer to the hero than this.
const BLINK_MIN_HERO_DISTANCE := 70.0

enum State { BURROWED, BURSTING, CHASING, WINDUP, SPRINTING, LEAPING }

## Burrowed enemies count down their warning this many times faster. Set each tick by the run
## scene (it grows over the run and spikes during a Blood Moon).
static var burrow_speed_mult: float = 1.0
## Seeded random streams for ability timing (set by the run scene; abilities stay off without it).
static var combat_rng: RunRng = null
## Slows every regular enemy at once (the Nuno's safe passage). Set each tick by the run.
static var world_speed_mult: float = 1.0
## Speed of pacifiable enemies (faster while the Balance is in unrest). Set each tick by the run.
static var unrest_speed_mult: float = 1.0
## Asked on a pacifiable enemy's killing blow: true means it leaves in peace. Set by the run.
static var pacify_check: Callable = Callable()

var data: EnemyData
var hero: Hero
var hp: float = 1.0
var is_dying: bool = false
## It left in peace instead of being killed (KAN-92).
var pacified: bool = false
## Unique per spawn (not per node, because nodes are reused). Safe to use as a lookup key.
var serial: int = 0

var _state: State = State.CHASING
var _state_time: float = 0.0
var _burst_direction: Vector2 = Vector2.RIGHT
var _flash_left: float = 0.0
## True while sprinting or leaping. The manager uses it to slam enemies out of the way.
var is_charging: bool = false
## Serials already slammed during the current charge, so each victim is hit once.
var slammed: Dictionary = {}
## Knockback velocity (pixels per second); decays on its own.
var knockback: Vector2 = Vector2.ZERO
var _ability_left: float = 0.0
var _use_leap: bool = false
var _charge_direction: Vector2 = Vector2.RIGHT
var _charge_target: Vector2 = Vector2.ZERO
var _leap_velocity: Vector2 = Vector2.ZERO
## Movement multiplier from weapon slows (1.0 = normal) and how long it lasts.
var _slow_factor: float = 1.0
var _slow_left: float = 0.0
## Calm from incense smoke: how long it lasts and what it adds to the pacify chance.
var _calm_left: float = 0.0
var _calm_bonus: float = 0.0
var _throw_left: float = 0.0
var _fade_in_left: float = 0.0  # time until the next fade
var _faded_left: float = 0.0  # time left faded (> 0 means out of sight)
var _blink_left: float = 0.0
## Sinag this enemy has snatched; given back when it dies.
var stolen_xp: float = 0.0
## Late-run scaling of contact and shot damage, set by the manager at spawn.
var damage_mult: float = 1.0
var _sprites: SpriteSet
var _anim_time: float = 0.0
var _anim_direction: StringName = &"south"
var _anim_frame: int = 0


## Prepares a new or recycled node for a fresh enemy.
func reset(enemy_data: EnemyData, target: Hero) -> void:
	data = enemy_data
	hero = target
	_sprites = SpriteSet.get_for(data.sprite_dir)
	# Spread the cycles out so a pack does not crawl in lockstep.
	_anim_time = float(serial % 8) / SpriteSet.FPS
	_anim_frame = 0
	_anim_direction = &"south"
	hp = data.max_hp
	is_dying = false
	pacified = false
	_state_time = 0.0
	_flash_left = 0.0
	_burst_direction = Vector2.RIGHT
	_ability_left = _roll_ability_delay()
	is_charging = false
	slammed.clear()
	knockback = Vector2.ZERO
	_slow_factor = 1.0
	_slow_left = 0.0
	_calm_left = 0.0
	_calm_bonus = 0.0
	_throw_left = data.ranged_cooldown
	_fade_in_left = data.fade_interval
	_faded_left = 0.0
	_blink_left = data.blink_interval
	stolen_xp = 0.0
	damage_mult = 1.0
	self_modulate.a = 1.0
	_state = State.BURROWED if data.spawn_style == EnemyData.SpawnStyle.BURROW else State.CHASING
	visible = true
	queue_redraw()


## False while burrowed or dying: weapons must not aim at or hit it.
func is_targetable() -> bool:
	return not is_dying and _state != State.BURROWED and not is_faded()


## Out of sight (Sigbin): weapons cannot aim at or hit it, and it cannot hurt the hero.
func is_faded() -> bool:
	return _faded_left > 0.0


## Called once per physics frame by EnemyManager.
func step(delta: float) -> void:
	if is_dying or hero == null or not is_instance_valid(hero):
		return
	if knockback != Vector2.ZERO:
		position += knockback * delta
		knockback = knockback.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)
	if _slow_left > 0.0:
		_slow_left -= delta
		if _slow_left <= 0.0:
			_slow_factor = 1.0
			queue_redraw()
	if _calm_left > 0.0:
		tick_calm(delta)
	_state_time += delta * (burrow_speed_mult if _state == State.BURROWED else 1.0)
	match _state:
		State.BURROWED:
			queue_redraw()  # animate the warning
			if _state_time >= data.burrow_telegraph_seconds:
				_begin_burst()
			return  # harmless while burrowed
		State.BURSTING:
			_update_burst(delta)
		State.CHASING:
			_update_chasing(delta)
		State.WINDUP:
			_update_windup()
		State.SPRINTING:
			_update_sprint(delta)
		State.LEAPING:
			_update_leap(delta)

	if _sprites != null:
		_animate(delta)

	if _state != State.LEAPING and not is_faded() and position.distance_to(hero.position) <=data.radius + Hero.DRAW_RADIUS:
		hero.take_damage(data.contact_damage * damage_mult, data.id)
	if _flash_left > 0.0:
		_flash_left -= delta
		if _flash_left <= 0.0:
			queue_redraw()


## Advances the movement cycle; redraws only when the visible frame changes.
func _animate(delta: float) -> void:
	var facing: Vector2 = hero.position - position
	match _state:
		State.BURSTING:
			facing = _burst_direction
		State.WINDUP, State.SPRINTING, State.LEAPING:
			facing = _charge_direction
	if is_fleeing():
		facing = -facing
	_anim_time += delta * speed_mult()
	var direction: StringName = SpriteSet.direction_for(facing)
	var frame: int = int(_anim_time * SpriteSet.FPS) % maxi(1, _sprites.frame_count(direction))
	if direction != _anim_direction or frame != _anim_frame:
		_anim_direction = direction
		_anim_frame = frame
		queue_redraw()


func _draw_body(offset: Vector2, radius: float, color: Color) -> void:
	if _sprites == null:
		draw_circle(offset, radius, color)
		return
	var tint: Color = data.sprite_tint
	if _flash_left > 0.0:
		tint *= SpriteSet.FLASH_TINT
	if _calm_left > 0.0:
		tint *= CALM_TINT
	_sprites.draw(self, _anim_direction, _anim_frame, offset, tint, data.sprite_scale)


## Lunge or sprint: fading afterimages of the sprite, or a streak for grey-box enemies.
func _draw_dash_trail(direction: Vector2, streak: Color, length: float, width: float) -> void:
	if _sprites == null:
		draw_line(Vector2.ZERO, -direction * data.radius * length, streak, data.radius * width)
		return
	for i in range(3, 0, -1):
		var ghost: Color = data.sprite_tint
		ghost.a = 0.42 - 0.11 * float(i)
		var offset: Vector2 = -direction * data.radius * length * float(i) / 3.0
		_sprites.draw(self, _anim_direction, _anim_frame + 8 - i, offset, ghost, data.sprite_scale)


## Weapon knockback: `velocity` in pixels per second, scaled down for elites.
func apply_knockback(velocity: Vector2) -> void:
	if is_dying or not is_targetable():
		return
	knockback = velocity * (ELITE_KNOCKBACK_SCALE if data.is_elite else 1.0)


## Weapon slow: moves at `factor` of normal speed (0.6 = 40% slower) for `seconds`.
## Overlapping slows keep the strongest factor and the longest time. Leaps are not slowed
## (their landing spot is already telegraphed).
func apply_slow(factor: float, seconds: float) -> void:
	if is_dying or not is_targetable() or factor >= 1.0 or seconds <= 0.0:
		return
	if data.is_elite:
		factor = lerpf(1.0, factor, ELITE_SLOW_SCALE)
	var was_slowed: bool = _slow_left > 0.0
	_slow_factor = minf(_slow_factor, factor) if was_slowed else factor
	_slow_left = maxf(_slow_left, seconds)
	if not was_slowed:
		queue_redraw()


## Incense smoke (KAN-93). Only pacifiable enemies can be calmed; the strongest bonus counts.
func apply_calm(bonus: float, seconds: float) -> void:
	if not data.pacifiable or not is_targetable() or bonus <= 0.0 or seconds <= 0.0:
		return
	if _calm_left <= 0.0:
		queue_redraw()
	_calm_bonus = maxf(_calm_bonus, bonus)
	_calm_left = maxf(_calm_left, seconds)


func tick_calm(delta: float) -> void:
	_calm_left = maxf(0.0, _calm_left - delta)
	if _calm_left <= 0.0:
		_calm_bonus = 0.0
		queue_redraw()


func calm_bonus() -> float:
	return _calm_bonus if _calm_left > 0.0 else 0.0


## Current movement multiplier from slows (1.0 when not slowed).
func speed_mult() -> float:
	var own: float = _slow_factor if _slow_left > 0.0 else 1.0
	if self is BossEnemy:
		return own
	var haste: float = unrest_speed_mult if data != null and data.pacifiable and _calm_left <= 0.0 else 1.0
	return minf(own, world_speed_mult) * haste


func take_damage(amount: float) -> void:
	if is_dying or _state == State.BURROWED or is_faded():
		return
	if _state == State.LEAPING:
		amount *= data.leap_damage_taken_mult
	hp -= amount
	DamageNumber.spawn(get_parent(), position, amount)
	Sfx.play(&"enemy_hit")
	_flash_left = 0.08
	queue_redraw()
	if hp <= 0.0:
		pacified = data.pacifiable and pacify_check.is_valid() and bool(pacify_check.call(calm_bonus()))
		is_dying = true
		visible = false
		died.emit(self)


func _begin_burst() -> void:
	_state_time = 0.0
	if data.emerge_burst_seconds <= 0.0 or data.emerge_speed_mult <= 1.0:
		_state = State.CHASING
	else:
		_state = State.BURSTING
		# The direction is locked at the moment of emerging, so a moving hero can dodge it.
		var to_hero: Vector2 = hero.position - position
		_burst_direction = to_hero.normalized() if to_hero.length() > 0.01 else Vector2.RIGHT
	queue_redraw()


func _update_burst(delta: float) -> void:
	var speed: float = EnemyMotion.burst_speed(
		_state_time, data.move_speed, data.emerge_speed_mult, data.emerge_burst_seconds
	)
	position += _burst_direction * speed * speed_mult() * delta
	if _state_time >= data.emerge_burst_seconds:
		_state = State.CHASING
		_state_time = 0.0
		queue_redraw()


func _roll_ability_delay() -> float:
	if data.ability_interval_max <= 0.0 or combat_rng == null:
		return INF
	return combat_rng.float_range(data.ability_interval_min, data.ability_interval_max, RunRng.COMBAT)


func _tick_ability(delta: float) -> void:
	_ability_left -= delta
	if _ability_left > 0.0:
		return
	_start_ability(combat_rng.chance(data.leap_chance, RunRng.COMBAT))


## Locks the target and begins the telegraph for a leap or a sprint.
func _start_ability(leap: bool) -> void:
	_use_leap = leap
	var to_hero: Vector2 = hero.position - position
	_charge_direction = to_hero.normalized() if to_hero.length() > 0.01 else Vector2.RIGHT
	_charge_target = hero.position
	_state = State.WINDUP
	_state_time = 0.0
	queue_redraw()


## Stands still and telegraphs; the direction (sprint) or landing spot (leap) was locked on entry.
func _update_windup() -> void:
	queue_redraw()
	var windup: float = data.leap_windup_seconds if _use_leap else data.sprint_windup_seconds
	if _state_time < windup:
		return
	_state_time = 0.0
	is_charging = true
	slammed.clear()
	if _use_leap:
		_state = State.LEAPING
		_leap_velocity = (_charge_target - position) / maxf(data.leap_seconds, 0.05)
	else:
		_state = State.SPRINTING


func _update_sprint(delta: float) -> void:
	position += _charge_direction * data.move_speed * data.sprint_speed_mult * speed_mult() * delta
	if _state_time >= data.sprint_seconds:
		_end_ability()


func _update_leap(delta: float) -> void:
	position += _leap_velocity * delta
	queue_redraw()
	if _state_time >= data.leap_seconds:
		_end_ability()


func _end_ability() -> void:
	is_charging = false
	_state = State.CHASING
	_state_time = 0.0
	_ability_left = _roll_ability_delay()
	queue_redraw()


## Normal pursuit, plus whatever this enemy's data adds: fading, blinking, throwing, charging.
func _update_chasing(delta: float) -> void:
	if is_fleeing():
		_flee(delta)
		return
	if is_faded():
		_faded_left -= delta
		_chase(delta)
		if _faded_left <= 0.0:
			_reappear()
		return
	if data.fade_interval > 0.0:
		_fade_in_left -= delta
		if _fade_in_left <= 0.0:
			_faded_left = data.fade_seconds
			self_modulate.a = 0.18
			return
	if data.blink_interval > 0.0:
		_blink_left -= delta
		if _blink_left <= 0.0:
			_blink()
			_blink_left = data.blink_interval
	if data.ranged_range > 0.0:
		_update_ranged(delta)
	else:
		_chase(delta)
	_tick_ability(delta)


## Running off with a big haul.
func is_fleeing() -> bool:
	return data.flee_loot > 0.0 and stolen_xp >= data.flee_loot


func _flee(delta: float) -> void:
	var away: Vector2 = position - hero.position
	var direction: Vector2 = away.normalized() if away.length() > 0.01 else Vector2.RIGHT
	position += direction * data.flee_speed * speed_mult() * delta
	queue_redraw()  # pulsing ring
	if position.distance_to(hero.position) >= data.escape_distance:
		is_dying = true
		visible = false
		escaped.emit(self)


func _reappear() -> void:
	_faded_left = 0.0
	_fade_in_left = data.fade_interval
	self_modulate.a = 1.0
	_start_ability(true)  # pounce from where it surfaced


## Approaches until in range, then stands, aims and throws.
func _update_ranged(delta: float) -> void:
	var to_hero: Vector2 = hero.position - position
	var in_range: bool = to_hero.length() <= data.ranged_range
	if not in_range:
		_chase(delta)
	var was_aiming: bool = _throw_left <= data.aim_seconds
	# Out of range the throw is held just before aiming, so every throw is telegraphed.
	_throw_left = maxf(_throw_left - delta, 0.0 if in_range else data.aim_seconds + 0.01)
	if was_aiming != (_throw_left <= data.aim_seconds):
		queue_redraw()
	if in_range and _throw_left <= 0.0:
		_throw_left = data.ranged_cooldown
		shot_fired.emit(self, to_hero.normalized())
		queue_redraw()


## Jumps sideways-and-forward by a seeded angle, never right on top of the hero.
func _blink() -> void:
	var to_hero: Vector2 = hero.position - position
	if to_hero.length() < 0.01:
		return
	var turn: float = PI / 3.0
	if combat_rng != null:
		turn = combat_rng.float_range(-PI / 2.0, PI / 2.0, RunRng.COMBAT)
	var landing: Vector2 = position + to_hero.normalized().rotated(turn) * data.blink_distance
	var from_hero: Vector2 = landing - hero.position
	if from_hero.length() < BLINK_MIN_HERO_DISTANCE:
		var away: Vector2 = from_hero.normalized() if from_hero.length() > 0.01 else -to_hero.normalized()
		landing = hero.position + away * BLINK_MIN_HERO_DISTANCE
	position = landing


func _chase(delta: float) -> void:
	var to_hero: Vector2 = hero.position - position
	var distance: float = to_hero.length()
	if distance > 0.01:
		position += to_hero / distance * data.move_speed * speed_mult() * delta


func _draw() -> void:
	if data == null:
		return
	if _state == State.BURROWED:
		_draw_burrow_warning()
		return
	var color: Color = Color.WHITE if _flash_left > 0.0 else data.body_color
	if _calm_left > 0.0:
		color *= CALM_TINT
		_draw_calm_curl()
	if _state == State.WINDUP:
		_draw_windup(color)
		return
	if _state == State.LEAPING:
		var t: float = clampf(_state_time / maxf(data.leap_seconds, 0.05), 0.0, 1.0)
		var lift: float = sin(t * PI) * data.leap_height
		draw_circle(Vector2(0.0, data.radius * 0.5), data.radius * (1.0 - 0.3 * sin(t * PI)), Color(0, 0, 0, 0.35))
		_draw_body(Vector2(0.0, -lift), data.radius, color)
		return
	if _state == State.SPRINTING:
		_draw_dash_trail(_charge_direction, Color(1.0, 0.7, 0.6, 0.6), 3.2, 1.4)
	if _state == State.BURSTING:
		_draw_dash_trail(_burst_direction, Color(1.0, 0.8, 0.8, 0.5), 2.6, 1.2)
	_draw_body(Vector2.ZERO, data.radius, color)
	if data.ranged_range > 0.0 and _throw_left <= data.aim_seconds:
		draw_arc(Vector2.ZERO, data.radius + 5.0, 0.0, TAU, 16, Color(1.0, 0.85, 0.3, 0.9), 2.0)
	if is_fleeing():
		var pulse: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 90.0)
		draw_arc(Vector2.ZERO, data.radius + 6.0 + 5.0 * pulse, 0.0, TAU, 20, Color(1.0, 0.9, 0.2), 3.0)
	if stolen_xp > 0.0:
		draw_circle(Vector2(0.0, -data.radius - 6.0), 4.0, Color(0.4, 0.95, 0.9))
	if _slow_left > 0.0:
		draw_arc(Vector2.ZERO, data.radius + 3.0, 0.0, TAU, 16, Color(0.8, 0.8, 0.85, 0.7), 2.0)


func _draw_calm_curl() -> void:
	var points := PackedVector2Array()
	for k in 8:
		var h: float = float(k) / 7.0
		points.append(Vector2(sin(h * 6.0) * 4.0, -data.radius - 8.0 - h * 14.0))
	draw_polyline(points, Color(0.82, 0.74, 1.0, 0.9), 2.0, true)


func _draw_burrow_warning() -> void:
	var progress: float = clampf(_state_time / maxf(data.burrow_telegraph_seconds, 0.01), 0.0, 1.0)
	var ring_radius: float = data.radius * (0.7 + 0.9 * progress)
	draw_circle(Vector2.ZERO, ring_radius, Color(0.25, 0.17, 0.1, 0.55))
	draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 24, Color(0.95, 0.75, 0.4, 0.4 + 0.5 * progress), 2.0)
	for i in 4:
		var crack_angle: float = TAU * float(i) / 4.0 + progress * 0.8
		var inner: Vector2 = Vector2.RIGHT.rotated(crack_angle) * ring_radius * 0.4
		var outer: Vector2 = Vector2.RIGHT.rotated(crack_angle) * ring_radius * 1.25
		draw_line(inner, outer, Color(0.15, 0.1, 0.05, 0.85), 2.0)


func _draw_windup(color: Color) -> void:
	var windup: float = data.leap_windup_seconds if _use_leap else data.sprint_windup_seconds
	var progress: float = clampf(_state_time / maxf(windup, 0.01), 0.0, 1.0)
	var shake := Vector2(sin(_state_time * 70.0), cos(_state_time * 83.0)) * 2.5
	var flash: Color = color.lerp(Color(1.0, 0.9, 0.5), progress)
	if _use_leap:
		var landing: Vector2 = _charge_target - position
		draw_arc(landing, data.radius * 1.4, 0.0, TAU, 28, Color(1.0, 0.35, 0.2, 0.35 + 0.5 * progress), 3.0)
		draw_circle(landing, data.radius * 1.4 * progress, Color(1.0, 0.35, 0.2, 0.18))
	else:
		var length: float = data.move_speed * data.sprint_speed_mult * data.sprint_seconds
		draw_line(Vector2.ZERO, _charge_direction * length, Color(1.0, 0.35, 0.2, 0.15 + 0.35 * progress), data.radius * 1.6)
	_draw_body(shake, data.radius * (1.0 + 0.12 * progress), flash)
