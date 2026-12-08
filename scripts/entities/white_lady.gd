class_name WhiteLady
extends BossEnemy
## White Lady of Balete (KAN-78). Drifts at the hero and cycles three telegraphed attacks:
## Wail (a ring with one gap), Vanish (reappears ahead of the hero and lunges) and
## Falling petals (marked circles that burst).

enum Attack { WAIL, VANISH, PETALS }
enum Phase { REST, WINDUP, ACTIVE, VANISHED }

## Half the thickness of the wail ring that hurts.
const RING_HALF_WIDTH := 8.0
const BURST_SHOW_SECONDS := 0.25

var phase: Phase = Phase.REST
var attack: Attack = Attack.WAIL
var ring_radius: float = 0.0
## Direction (radians) of the safe gap in the wail ring.
var gap_angle: float = 0.0
## World positions of the marked petal circles.
var petals: PackedVector2Array = PackedVector2Array()

var _time: float = 0.0
var _next: int = 0
var _lunge_direction: Vector2 = Vector2.RIGHT
var _ring_hit: bool = false
var _burst_left: float = 0.0


func reset(enemy_data: EnemyData, target: Hero) -> void:
	super(enemy_data, target)
	_next = 0
	_burst_left = 0.0
	petals = PackedVector2Array()
	_rest()


## Starts an attack now. Public so tests can pick one.
func begin(kind: Attack) -> void:
	attack = kind
	_time = 0.0
	_burst_left = 0.0
	match kind:
		Attack.WAIL:
			phase = Phase.WINDUP
			ring_radius = 0.0
			_ring_hit = false
			# The gap opens to one side of the hero, so standing still is never safe.
			var side: float = 1.0 if _roll(0.0, 1.0) < 0.5 else -1.0
			gap_angle = (hero.position - position).angle() + side * deg_to_rad(_roll(50.0, 90.0))
		Attack.VANISH:
			phase = Phase.VANISHED
			_faded_left = boss_data().vanish_seconds
			self_modulate.a = 0.12
		Attack.PETALS:
			phase = Phase.WINDUP
			petals = PackedVector2Array([hero.position])
			for i in boss_data().petal_count - 1:
				var offset := Vector2.RIGHT.rotated(_roll(0.0, TAU)) * _roll(boss_data().petal_radius, boss_data().petal_spread)
				petals.append(hero.position + offset)


## True if a point `from_center` away is inside the wail's safe gap.
func in_gap(from_center: Vector2) -> bool:
	return absf(angle_difference(gap_angle, from_center.angle())) <= deg_to_rad(boss_data().wail_gap_degrees) * 0.5


func _fight(delta: float) -> void:
	_time += delta
	_burst_left = maxf(0.0, _burst_left - delta)
	match phase:
		Phase.REST:
			var to_hero: Vector2 = hero.position - position
			if to_hero.length() > 0.01:
				position += to_hero.normalized() * data.move_speed * delta
			if _time >= boss_data().rest_seconds:
				begin((_next % Attack.size()) as Attack)
				_next += 1
		Phase.VANISHED:
			_faded_left = maxf(0.0, boss_data().vanish_seconds - _time)
			if _faded_left <= 0.0:
				_reappear_ahead()
			return  # harmless while gone
		Phase.WINDUP:
			_wind_up()
		Phase.ACTIVE:
			_act(delta)
	if position.distance_to(hero.position) <= data.radius + Hero.DRAW_RADIUS:
		var lunging: bool = phase == Phase.ACTIVE and attack == Attack.VANISH
		hero.take_damage(boss_data().lunge_damage if lunging else data.contact_damage, data.id)


func _wind_up() -> void:
	match attack:
		Attack.WAIL:
			if _time >= boss_data().wail_windup_seconds:
				phase = Phase.ACTIVE
				_time = 0.0
		Attack.VANISH:
			if _time >= boss_data().lunge_windup_seconds:
				phase = Phase.ACTIVE
				_time = 0.0
		Attack.PETALS:
			if _time >= boss_data().petal_windup_seconds:
				for center in petals:
					if center.distance_to(hero.position) <= boss_data().petal_radius:
						hero.take_damage(boss_data().petal_damage, data.id)
						break
				_rest()
				_burst_left = BURST_SHOW_SECONDS


func _act(delta: float) -> void:
	if attack == Attack.VANISH:
		position += _lunge_direction * boss_data().lunge_speed * delta
		if _time >= boss_data().lunge_seconds:
			_rest()
		return
	ring_radius += boss_data().wail_speed * delta
	var from_center: Vector2 = hero.position - position
	if not _ring_hit and absf(from_center.length() - ring_radius) <= RING_HALF_WIDTH + Hero.DRAW_RADIUS * 0.5 and not in_gap(from_center):
		_ring_hit = true
		hero.take_damage(boss_data().wail_damage, data.id)
	if ring_radius >= boss_data().wail_max_radius:
		_rest()


func _reappear_ahead() -> void:
	var heading: Vector2 = hero.velocity.normalized()
	if heading == Vector2.ZERO:
		heading = Vector2.RIGHT.rotated(_roll(0.0, TAU))
	position = hero.position + heading * boss_data().vanish_lead
	self_modulate.a = 1.0
	_lunge_direction = -heading  # locked now, so changing direction dodges it
	phase = Phase.WINDUP
	_time = 0.0


func _rest() -> void:
	phase = Phase.REST
	_time = 0.0
	_faded_left = 0.0
	self_modulate.a = 1.0


func _on_knelt() -> void:
	_rest()
	_burst_left = 0.0


func _roll(low: float, high: float) -> float:
	if combat_rng == null:
		return (low + high) * 0.5
	return combat_rng.float_range(low, high, RunRng.COMBAT)


func _draw() -> void:
	if data == null:
		return
	var color: Color = Color.WHITE if _flash_left > 0.0 else data.body_color
	if is_kneeling():
		draw_circle(Vector2(0.0, data.radius * 0.4), data.radius * 0.7, color)
		return
	var warning := Color(1.0, 0.35, 0.2, 0.7)
	var gap: float = deg_to_rad(boss_data().wail_gap_degrees) * 0.5
	if attack == Attack.WAIL and phase == Phase.WINDUP:
		draw_arc(Vector2.ZERO, data.radius * 2.5, gap_angle + gap, gap_angle + TAU - gap, 48, warning, 3.0)
	elif attack == Attack.WAIL and phase == Phase.ACTIVE:
		draw_arc(Vector2.ZERO, ring_radius, gap_angle + gap, gap_angle + TAU - gap, 64, Color(0.85, 0.9, 1.0, 0.9), RING_HALF_WIDTH * 2.0)
	elif attack == Attack.VANISH and phase == Phase.WINDUP:
		var reach: float = boss_data().lunge_speed * boss_data().lunge_seconds
		draw_line(Vector2.ZERO, _lunge_direction * reach, Color(1.0, 0.35, 0.2, 0.35), data.radius * 1.6)
	if attack == Attack.PETALS and (phase == Phase.WINDUP or _burst_left > 0.0):
		for center in petals:
			if _burst_left > 0.0:
				draw_circle(center - position, boss_data().petal_radius, Color(1.0, 0.8, 0.85, 0.6))
			else:
				draw_circle(center - position, boss_data().petal_radius * clampf(_time / boss_data().petal_windup_seconds, 0.0, 1.0), Color(1.0, 0.35, 0.2, 0.2))
				draw_arc(center - position, boss_data().petal_radius, 0.0, TAU, 28, warning, 2.0)
	if is_enraged() and _flash_left <= 0.0:
		color = Color(1.0, 0.45, 0.45)
	draw_circle(Vector2.ZERO, data.radius, color)
	var bar := Rect2(-32.0, -data.radius - 14.0, 64.0, 7.0)
	draw_rect(bar.grow(1.0), Color.BLACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp_share(), bar.size.y)), Color(0.95, 0.2, 0.25))
