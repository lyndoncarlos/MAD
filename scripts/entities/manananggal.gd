class_name Manananggal
extends BossEnemy
## Mother Manananggal (KAN-80), the chapter boss.
## Phase 1: claw sweeps and calling Tiyanak. Phase 2: she flies off to split and returns as the
## upper half; the lower half is hidden somewhere on the map and can be salted. Phase 3: swoops in threes and a long tongue lash.

## She asks the run to spawn Tiyanak at these points.
signal called(points: PackedVector2Array)
signal phase_changed(phase_number: int)
signal salted

enum Attack { CLAW, CALL, SWOOP, TONGUE }
enum Phase { REST, WINDUP, DIVE, STUNNED, FLEEING, RETURNING }

const SWOOPS_WHEN_DESPERATE := 3
const STRIKE_SHOW_SECONDS := 0.2
## Splitting: she flies this fast until this far from the hero (well off screen), then comes back.
const FLEE_SPEED := 700.0
const OFF_SCREEN_DISTANCE := 900.0
const GONE_SECONDS := 1.0
const RETURN_SPEED := 450.0
const RETURN_DISTANCE := 300.0
## The lower half is hidden at least this far from the hero, and this far inside the map edge.
const HIDE_MIN_DISTANCE := 700.0
const HIDE_EDGE_MARGIN := 150.0

var phase: Phase = Phase.REST
var attack: Attack = Attack.CLAW
## 1, 2 or 3. Never goes back down.
var stage: int = 1
## Half the map's width (set by the run).
var map_half: float = 2048.0
## Where the lower half stands (valid from stage 2).
var lower_half: Vector2 = Vector2.ZERO
## 0..salt_seconds while the hero stays beside the lower half.
var salt_progress: float = 0.0

var _time: float = 0.0
var _next: int = 0
var _aim: Vector2 = Vector2.RIGHT
var _swoops_left: int = 0
var _dive_hit: bool = false
var _salt_wait: float = 0.0
var _strike_left: float = 0.0
var _salting: bool = false


## How much faster she moves and readies attacks right now.
func aggression() -> float:
	return info().salting_aggression if _salting else 1.0


func info() -> ManananggalData:
	return data as ManananggalData


func reset(enemy_data: EnemyData, target: Hero) -> void:
	super(enemy_data, target)
	stage = 1
	_next = 0
	salt_progress = 0.0
	_salt_wait = 0.0
	_salting = false
	_strike_left = 0.0
	_rest()


## Off to split, or on her way back: she cannot be hurt and hurts nobody.
func is_away() -> bool:
	return phase == Phase.FLEEING or phase == Phase.RETURNING


func is_targetable() -> bool:
	return not is_away() and super()


func is_winding_up() -> bool:
	return phase == Phase.WINDUP


func take_damage(amount: float) -> void:
	if is_away():
		return
	super(amount * (info().stunned_damage_mult if phase == Phase.STUNNED else 1.0))
	_update_stage()


## Starts an attack now. Public so tests can pick one.
func begin(kind: Attack) -> void:
	attack = kind
	phase = Phase.WINDUP
	_time = 0.0
	_aim = (hero.position - position).normalized()
	if _aim == Vector2.ZERO:
		_aim = Vector2.RIGHT
	if kind == Attack.SWOOP:
		_swoops_left = SWOOPS_WHEN_DESPERATE if stage == 3 else 1


func _enraged_properties() -> Array[StringName]:
	return [&"move_speed", &"contact_damage", &"claw_damage", &"swoop_speed", &"swoop_damage", &"tongue_damage"]


func _update_stage() -> void:
	var reached: int = 1
	if hp_share() <= info().desperate_hp_share:
		reached = 3
	elif hp_share() <= info().split_hp_share:
		reached = 2
	if reached <= stage or is_dying:
		return
	if stage == 1:
		lower_half = _hiding_place()
		if not is_kneeling():
			phase = Phase.FLEEING
			_time = 0.0
	stage = reached
	_next = 0
	phase_changed.emit(stage)


func _attacks() -> Array:
	match stage:
		1:
			return [Attack.CLAW, Attack.CALL]
		2:
			return [Attack.SWOOP]
	return [Attack.SWOOP, Attack.TONGUE]


func _fight(delta: float) -> void:
	_time += delta
	_strike_left = maxf(0.0, _strike_left - delta)
	_update_salting(delta)
	match phase:
		Phase.FLEEING:
			_flee_to_split(delta)
			return
		Phase.RETURNING:
			position = position.move_toward(hero.position, RETURN_SPEED * delta)
			if position.distance_to(hero.position) <= RETURN_DISTANCE:
				_rest()
			return
		Phase.STUNNED:
			if _time >= info().stun_seconds:
				_rest()
			return  # grounded and harmless
		Phase.REST:
			var to_hero: Vector2 = hero.position - position
			if to_hero.length() > 0.01:
				position += to_hero.normalized() * data.move_speed * aggression() * delta
			if _time >= info().rest_seconds / (haste * aggression()):
				var cycle: Array = _attacks()
				begin(cycle[_next % cycle.size()])
				_next += 1
		Phase.WINDUP:
			_wind_up()
		Phase.DIVE:
			_dive(delta)
	if position.distance_to(hero.position) <= data.radius + Hero.DRAW_RADIUS:
		if phase != Phase.DIVE:
			hero.take_damage(data.contact_damage, data.id)
		elif not _dive_hit:
			_dive_hit = true
			hero.take_damage(info().swoop_damage, data.id)


## Flies off screen, waits out of sight, then turns back.
func _flee_to_split(delta: float) -> void:
	var away: Vector2 = position - hero.position
	if away.length() < OFF_SCREEN_DISTANCE:
		_time = 0.0
		position += (away.normalized() if away.length() > 0.01 else Vector2.UP) * FLEE_SPEED * delta
	elif _time >= GONE_SECONDS:
		phase = Phase.RETURNING


## A seeded random spot on the map, away from where the hero is now.
func _hiding_place() -> Vector2:
	var reach: float = map_half - HIDE_EDGE_MARGIN
	var spot := Vector2(-reach, -reach)
	for i in 20:
		if combat_rng != null:
			spot = Vector2(combat_rng.float_range(-reach, reach, RunRng.COMBAT),
				combat_rng.float_range(-reach, reach, RunRng.COMBAT))
		else:
			spot = -hero.position.sign() * reach if hero.position != Vector2.ZERO else spot
		if spot.distance_to(hero.position) >= HIDE_MIN_DISTANCE:
			break
	return spot


func _wind_up() -> void:
	var d: ManananggalData = info()
	match attack:
		Attack.CLAW:
			if _time < d.claw_windup_seconds:
				return
			var to_hero: Vector2 = hero.position - position
			if to_hero.length() <= d.claw_range and absf(_aim.angle_to(to_hero)) <= deg_to_rad(d.claw_degrees) * 0.5:
				hero.take_damage(d.claw_damage, data.id)
			_strike()
		Attack.CALL:
			if _time < d.claw_windup_seconds:
				return
			var points := PackedVector2Array()
			for i in d.call_count:
				points.append(hero.position + Vector2.RIGHT.rotated(TAU * i / d.call_count) * d.call_distance)
			called.emit(points)
			_rest()
		Attack.SWOOP:
			if _time >= d.swoop_windup_seconds:
				phase = Phase.DIVE
				_time = 0.0
				_dive_hit = false
		Attack.TONGUE:
			if _time < d.tongue_windup_seconds:
				return
			var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(
				hero.position, position, position + _aim * d.tongue_length)
			if nearest.distance_to(hero.position) <= d.tongue_half_width + Hero.DRAW_RADIUS * 0.5:
				hero.take_damage(d.tongue_damage, data.id)
			_strike()


func _strike() -> void:
	phase = Phase.REST
	_time = 0.0
	_strike_left = STRIKE_SHOW_SECONDS


func _dive(delta: float) -> void:
	position += _aim * info().swoop_speed * delta
	if _time * info().swoop_speed < info().swoop_length:
		return
	_swoops_left -= 1
	if _swoops_left <= 0:
		_rest()
		return
	var left: int = _swoops_left
	begin(Attack.SWOOP)  # aim again from where she ended up
	_swoops_left = left


func _update_salting(delta: float) -> void:
	_salting = false
	if stage < 2 or phase == Phase.STUNNED or is_away():
		return
	_salt_wait = maxf(0.0, _salt_wait - delta)
	if _salt_wait > 0.0 or hero.position.distance_to(lower_half) > info().salt_radius:
		salt_progress = maxf(0.0, salt_progress - info().salt_decay * delta)
		return
	_salting = true
	salt_progress += delta
	if salt_progress >= info().salt_seconds:
		salt_progress = 0.0
		_salting = false
		_salt_wait = info().salt_cooldown
		phase = Phase.STUNNED
		_time = 0.0
		salted.emit()


func _rest() -> void:
	phase = Phase.REST
	_time = 0.0


func _on_knelt() -> void:
	_rest()
	_salting = false
	salt_progress = 0.0


func _draw() -> void:
	if data == null:
		return
	var d: ManananggalData = info()
	var color: Color = Color.WHITE if _flash_left > 0.0 else data.body_color
	if is_kneeling():
		draw_circle(Vector2(0.0, data.radius * 0.4), data.radius * 0.7, color)
		return
	var warning := Color(1.0, 0.35, 0.2, 0.35)
	if stage >= 2 and phase != Phase.FLEEING:
		var at: Vector2 = lower_half - position
		draw_rect(Rect2(at - Vector2(12, 4), Vector2(24, 30)), data.body_color.darkened(0.45))
		var ring := Color(1, 1, 1, 0.6 if _salt_wait <= 0.0 else 0.15)
		draw_arc(at, d.salt_radius, 0.0, TAU, 32, ring, 2.0)
		if salt_progress > 0.0:
			draw_arc(at, d.salt_radius - 5.0, -PI / 2.0, -PI / 2.0 + TAU * salt_progress / d.salt_seconds, 32, Color.WHITE, 5.0)
	if attack == Attack.CLAW and (phase == Phase.WINDUP or _strike_left > 0.0):
		var half: float = deg_to_rad(d.claw_degrees) * 0.5
		var cone := PackedVector2Array([Vector2.ZERO])
		for i in 13:
			cone.append(_aim.rotated(lerpf(-half, half, i / 12.0)) * d.claw_range)
		draw_colored_polygon(cone, Color(1.0, 0.35, 0.2, 0.8 if _strike_left > 0.0 else 0.3))
	elif attack == Attack.SWOOP and phase == Phase.WINDUP:
		draw_line(Vector2.ZERO, _aim * d.swoop_length, warning, data.radius * 1.6)
	elif attack == Attack.TONGUE and (phase == Phase.WINDUP or _strike_left > 0.0):
		draw_line(Vector2.ZERO, _aim * d.tongue_length,
			Color(0.9, 0.2, 0.35, 0.9 if _strike_left > 0.0 else 0.35), d.tongue_half_width * 2.0)
	if stage >= 2 and phase != Phase.STUNNED and phase != Phase.FLEEING:
		for side in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([
				Vector2(side * 10, -8), Vector2(side * 70, -34), Vector2(side * 52, 14)]), data.body_color.darkened(0.3))
	if is_enraged():
		draw_arc(Vector2.ZERO, data.radius + 5.0, 0.0, TAU, 28, Color(1.0, 0.2, 0.2), 3.0)
	draw_circle(Vector2.ZERO, data.radius, color)
	if phase == Phase.STUNNED:
		draw_arc(Vector2.ZERO, data.radius + 9.0, 0.0, TAU, 28, Color.WHITE, 3.0)
