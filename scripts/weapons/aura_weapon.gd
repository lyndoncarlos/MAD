class_name AuraWeapon
extends WeaponBase
## A constant ring of harm around the hero (Bawang). Every `tick_interval` it hits everything
## inside `reach` (times the area multiplier) and pushes it outward, so it guards the hero
## rather than hunting. `cooldown` and projectile counts are unused.

const PULSE_SHOW_SECONDS := 0.12

var _tick_left: float = 0.0
var _pulse_left: float = 0.0
var _found: Array = []
var _drawn_radius: float = 0.0


func _physics_process(delta: float) -> void:
	if data == null or hero == null:
		return
	if _pulse_left > 0.0:
		_pulse_left -= delta
		queue_redraw()
	elif not is_equal_approx(_drawn_radius, current_radius()):
		queue_redraw()  # an area passive changed the ring size
	_tick_left -= delta
	if _tick_left > 0.0:
		return
	_tick_left += data.tick_interval
	pulse()


func current_radius() -> float:
	return data.reach * current_area()


## Hits everything in the ring once; returns the number of enemies hit. Public for tests.
func pulse() -> int:
	var hits: int = AreaHits.strike(
		hero.enemies, hero.position, current_radius(), current_damage(),
		data.knockback, data.slow_factor, data.slow_seconds, _found
	)
	if hits > 0:
		_pulse_left = PULSE_SHOW_SECONDS
		queue_redraw()
	return hits


func _on_level_changed() -> void:
	queue_redraw()  # the ring grows with level


func _draw() -> void:
	if data == null:
		return
	var radius: float = current_radius()
	_drawn_radius = radius
	var fill: Color = data.color
	fill.a = 0.1 + 0.15 * clampf(_pulse_left / PULSE_SHOW_SECONDS, 0.0, 1.0)
	var edge: Color = data.color
	edge.a = 0.45
	draw_circle(Vector2.ZERO, radius, fill)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, edge, 1.5)
