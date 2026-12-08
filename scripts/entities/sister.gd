class_name Sister
extends BossEnemy
## A Mangkukulam Sister (KAN-79). Fire drops a burning patch on a marked spot, Shadow strikes
## along a marked line, Poison releases a cloud that drifts after the hero.

enum Phase { REST, WINDUP }

const STRIKE_SHOW_SECONDS := 0.2

var phase: Phase = Phase.REST
## Burn patches or poison clouds in play: {"at": Vector2, "left": float}.
var hazards: Array[Dictionary] = []
## Locked at the start of the windup: the marked spot (Fire) or the end of the line (Shadow).
var target: Vector2 = Vector2.ZERO

var _origin: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _strike_left: float = 0.0


func sister_data() -> SisterData:
	return data as SisterData


func reset(enemy_data: EnemyData, new_target: Hero) -> void:
	super(enemy_data, new_target)
	_clear()


func is_winding_up() -> bool:
	return phase == Phase.WINDUP


## Starts her attack now. Public so tests can drive it.
func begin() -> void:
	phase = Phase.WINDUP
	_time = 0.0
	_origin = position
	target = hero.position
	if sister_data().element == SisterData.Element.SHADOW:
		var heading: Vector2 = (hero.position - position).normalized()
		if heading == Vector2.ZERO:
			heading = Vector2.RIGHT
		target = position + heading * sister_data().line_length


func _enraged_properties() -> Array[StringName]:
	return [&"move_speed", &"contact_damage", &"attack_damage", &"drift_speed"]


func _fight(delta: float) -> void:
	var info: SisterData = sister_data()
	_time += delta
	_strike_left = maxf(0.0, _strike_left - delta)
	_update_hazards(delta)
	if phase == Phase.REST:
		var to_hero: Vector2 = hero.position - position
		if to_hero.length() > info.preferred_range:
			position += to_hero.normalized() * data.move_speed * delta
		if _time >= info.rest_seconds / haste and (not may_attack.is_valid() or may_attack.call()):
			begin()
	elif _time >= info.windup_seconds:
		_release()
	if position.distance_to(hero.position) <= data.radius + Hero.DRAW_RADIUS:
		hero.take_damage(data.contact_damage, data.id)


func _release() -> void:
	var info: SisterData = sister_data()
	phase = Phase.REST
	_time = 0.0
	match info.element:
		SisterData.Element.FIRE:
			hazards.append({"at": target, "left": info.hazard_seconds})
		SisterData.Element.POISON:
			hazards.append({"at": position, "left": info.hazard_seconds})
		SisterData.Element.SHADOW:
			_strike_left = STRIKE_SHOW_SECONDS
			var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(hero.position, _origin, target)
			if nearest.distance_to(hero.position) <= info.attack_radius + Hero.DRAW_RADIUS * 0.5:
				hero.take_damage(info.attack_damage, data.id)


func _update_hazards(delta: float) -> void:
	var info: SisterData = sister_data()
	for i in range(hazards.size() - 1, -1, -1):
		var hazard: Dictionary = hazards[i]
		hazard["left"] -= delta
		if hazard["left"] <= 0.0:
			hazards.remove_at(i)
			continue
		if info.element == SisterData.Element.POISON:
			hazard["at"] = (hazard["at"] as Vector2).move_toward(hero.position, info.drift_speed * delta)
		if (hazard["at"] as Vector2).distance_to(hero.position) <= info.attack_radius:
			hero.take_damage(info.attack_damage, data.id)


func _clear() -> void:
	phase = Phase.REST
	_time = 0.0
	_strike_left = 0.0
	hazards.clear()


func _on_knelt() -> void:
	_clear()


func _draw() -> void:
	if data == null:
		return
	var info: SisterData = sister_data()
	var color: Color = Color.WHITE if _flash_left > 0.0 else data.body_color
	if is_kneeling():
		draw_circle(Vector2(0.0, data.radius * 0.4), data.radius * 0.7, color)
		return
	var tint: Color = data.body_color
	for hazard in hazards:
		draw_circle((hazard["at"] as Vector2) - position, info.attack_radius, Color(tint, 0.35))
	var warning := Color(tint, 0.8)
	if info.element == SisterData.Element.SHADOW:
		if phase == Phase.WINDUP or _strike_left > 0.0:
			draw_line(_origin - position, target - position,
				Color(tint, 0.9 if _strike_left > 0.0 else 0.3), info.attack_radius * 2.0)
	elif phase == Phase.WINDUP:
		var spot: Vector2 = target - position if info.element == SisterData.Element.FIRE else Vector2.ZERO
		draw_arc(spot, info.attack_radius, 0.0, TAU, 32, warning, 2.0)
		draw_circle(spot, info.attack_radius * clampf(_time / info.windup_seconds, 0.0, 1.0), Color(tint, 0.2))
	if is_enraged():
		draw_arc(Vector2.ZERO, data.radius + 4.0, 0.0, TAU, 24, Color(1.0, 0.2, 0.2), 3.0)
	draw_circle(Vector2.ZERO, data.radius, color)
	var bar := Rect2(-28.0, -data.radius - 14.0, 56.0, 7.0)
	draw_rect(bar.grow(1.0), Color.BLACK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * hp_share(), bar.size.y)), tint)
