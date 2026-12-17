class_name Hero
extends CharacterBody2D
## Generic hero. Identity (speed, HP, colour, starting weapon) comes from HeroData,
## so Tala, Datu Kidlat and Hassan all use this one scene.

signal damaged(amount: float)
signal died
## Regen restored at least 1 HP since the last popup; `amount` is the whole HP shown.
signal regen_shown(amount: int)

const DRAW_RADIUS := 14.0
const INVULNERABLE_SECONDS := 0.5
## Armour can never cut damage taken below this share (Salakot is capped here).
const MIN_DAMAGE_TAKEN_MULT := 0.4
## Regen pops a green "+N" at most this often, once at least 1 HP has come back.
const REGEN_POPUP_SECONDS := 1.0
const REGEN_COLOR := Color(0.45, 1.0, 0.5)

var data: HeroData
var current_hp: float = 100.0
## From Spirit Vitality. The shared HeroData is never changed.
var max_hp_mult: float = 1.0
## Multipliers from passives, set by the run controller.
var speed_mult: float = 1.0
var pickup_mult: float = 1.0
## Below 1 while the Nuno's curse lasts.
var curse_mult: float = 1.0
## Share of incoming damage actually taken (Salakot lowers it; clamped to MIN_DAMAGE_TAKEN_MULT).
var damage_taken_mult: float = 1.0
## HP restored per second (Banig).
var hp_regen: float = 0.0
## Scales regen for the moment (the run lowers it during boss fights).
var regen_mult: float = 1.0
## Id of whatever dealt the last hit (shown on the game-over screen and logged).
var last_damage_source: StringName = &""
## Set by whoever creates the hero, so weapons can find enemies.
var enemies: EnemyManager
## Benchmarks and debugging: take no damage.
var god_mode: bool = false

var _facing: Vector2 = Vector2.RIGHT
var _invulnerable_left: float = 0.0
var _dead: bool = false
var _weapons: Dictionary = {}  # weapon id -> WeaponBase
var _regen_unshown: float = 0.0
var _regen_popup_left: float = 0.0
var _step_left: float = 0.0  # shadow step in progress
var _step_cooldown: float = 0.0
var _sprites: SpriteSet
var _anim_time: float = 0.0
var _anim_direction: StringName = &"south"
var _anim_frame: int = -1  # -1 = standing


## Call before adding the hero to the tree.
func setup(hero_data: HeroData) -> void:
	data = hero_data
	_sprites = SpriteSet.get_for(data.sprite_dir)
	current_hp = max_hp()
	queue_redraw()


func max_hp() -> float:
	return data.max_hp * max_hp_mult


func _ready() -> void:
	# Top-down game: no gravity or floor.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING


func is_dead() -> bool:
	return _dead


func pickup_radius() -> float:
	var base: float = data.pickup_radius if data != null else 60.0
	return base * pickup_mult


func take_damage(amount: float, source_id: StringName = &"") -> void:
	if god_mode or _dead or _invulnerable_left > 0.0 or amount <= 0.0:
		return
	amount *= clampf(damage_taken_mult, MIN_DAMAGE_TAKEN_MULT, 1.0)
	current_hp = maxf(0.0, current_hp - amount)
	last_damage_source = source_id
	_invulnerable_left = INVULNERABLE_SECONDS
	damaged.emit(amount)
	DamageNumber.spawn(get_parent(), global_position, amount, Color(1.0, 0.45, 0.45))
	if current_hp <= 0.0:
		_dead = true
		died.emit()
	elif data != null and data.hero_trait == HeroData.Trait.SHADOW_STEP and _step_cooldown <= 0.0:
		_step_left = data.trait_duration
		_step_cooldown = data.trait_cooldown
		_invulnerable_left = maxf(_invulnerable_left, data.trait_duration)


## Regenerates `hp_regen * delta` HP (never above max, never while dead) and shows it as a
## green "+N" above the hero. Called every physics tick; public so tests can drive it.
func tick_regen(delta: float) -> void:
	if hp_regen <= 0.0 or data == null or _dead:
		return
	var before: float = current_hp
	heal(hp_regen * regen_mult * delta)
	_regen_unshown += current_hp - before
	_regen_popup_left -= delta
	if _regen_popup_left <= 0.0 and _regen_unshown >= 1.0:
		var shown: int = floori(_regen_unshown)
		_regen_unshown -= float(shown)
		_regen_popup_left = REGEN_POPUP_SECONDS
		regen_shown.emit(shown)
		DamageNumber.spawn(get_parent(), global_position, float(shown), REGEN_COLOR, "+")


func heal(amount: float) -> void:
	if _dead:
		return
	current_hp = minf(max_hp(), current_hp + amount)


## Adds a weapon, or sets its level if the hero already has it.
func set_weapon(weapon_data: WeaponData, level: int, state: RunState) -> void:
	if _weapons.has(weapon_data.id):
		(_weapons[weapon_data.id] as WeaponBase).set_level(level)
		return
	var weapon := WeaponFactory.create(weapon_data)
	if weapon == null:
		return
	weapon.setup(weapon_data, self, state)
	weapon.set_level(level)
	add_child(weapon)
	_weapons[weapon_data.id] = weapon


## Adds the node behind this hero's trait, if it needs one. SHADOW_STEP lives in take_damage.
func start_trait(state: RunState) -> void:
	if data == null:
		return
	match data.hero_trait:
		HeroData.Trait.SPIRIT_SUMMON:
			var wisp := SpiritWisp.new()
			wisp.setup(self, state)
			add_child(wisp)
		HeroData.Trait.LIGHTNING:
			var kidlat := KidlatStrike.new()
			kidlat.setup(self, state)
			add_child(kidlat)


func is_shadow_stepping() -> bool:
	return _step_left > 0.0


## Counts down the shadow step and its cooldown. Public so tests can drive it.
func tick_trait(delta: float) -> void:
	_step_left = maxf(0.0, _step_left - delta)
	_step_cooldown = maxf(0.0, _step_cooldown - delta)


## Removes a weapon (used when it evolves into another).
func remove_weapon(weapon_id: StringName) -> void:
	if not _weapons.has(weapon_id):
		return
	var weapon: WeaponBase = _weapons[weapon_id]
	_weapons.erase(weapon_id)
	weapon.queue_free()


func _physics_process(delta: float) -> void:
	if _dead:
		velocity = Vector2.ZERO
		return
	var input_dir: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var speed: float = (data.move_speed if data != null else 180.0) * speed_mult * curse_mult
	if is_shadow_stepping():
		speed *= data.trait_speed_mult
	velocity = input_dir * speed
	if input_dir != Vector2.ZERO:
		_facing = input_dir.normalized()
		queue_redraw()
	move_and_slide()
	_animate(delta, input_dir)
	tick_regen(delta)
	tick_trait(delta)

	if _invulnerable_left > 0.0:
		_invulnerable_left -= delta
	modulate.a = 0.45 if _invulnerable_left > 0.0 else 1.0
	self_modulate = Color(0.35, 0.3, 0.6) if is_shadow_stepping() else Color.WHITE


func _animate(delta: float, input_dir: Vector2) -> void:
	if _sprites == null:
		return
	var direction: StringName = _anim_direction
	var frame := -1
	if input_dir == Vector2.ZERO:
		_anim_time = 0.0
	else:
		direction = SpriteSet.direction_for(input_dir)
		_anim_time += delta * speed_mult
		frame = int(_anim_time * SpriteSet.FPS) % maxi(1, _sprites.frame_count(direction))
	if direction != _anim_direction or frame != _anim_frame:
		_anim_direction = direction
		_anim_frame = frame
		queue_redraw()


func _draw() -> void:
	if _sprites != null:
		_sprites.draw(self, _anim_direction, _anim_frame)
		return
	var body_color: Color = data.body_color if data != null else Color.WHITE
	draw_circle(Vector2.ZERO, DRAW_RADIUS, body_color)
	draw_line(Vector2.ZERO, _facing * DRAW_RADIUS * 1.6, Color.BLACK, 3.0)
