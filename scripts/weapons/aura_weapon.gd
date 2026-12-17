class_name AuraWeapon
extends WeaponBase
## A constant ring of harm around the hero (Bawang). Every `tick_interval` it hits everything
## inside `reach` (times the area multiplier) and pushes it outward, so it guards the hero
## rather than hunting. `cooldown` and projectile counts are unused.

const PULSE_SHOW_SECONDS := 0.12
const CHUNKS := 9
const STINK := Color(0.6, 0.82, 0.25)

var _tick_left: float = 0.0
var _pulse_left: float = 0.0
var _found: Array = []
var _drawn_radius: float = 0.0
var _clock: float = 0.0


func _physics_process(delta: float) -> void:
	if data == null or hero == null:
		return
	_clock += delta
	queue_redraw()  # the garlic never sits still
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
	var pulse: float = clampf(_pulse_left / PULSE_SHOW_SECONDS, 0.0, 1.0)
	var fill: Color = data.color.lerp(STINK, 0.45)
	fill.a = 0.1 + 0.15 * pulse
	var edge: Color = STINK
	edge.a = 0.45
	draw_circle(Vector2.ZERO, radius, fill)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, edge, 1.5)
	for i in CHUNKS:
		var angle: float = _clock * 0.9 + TAU * float(i) / float(CHUNKS)
		var at: Vector2 = Vector2.RIGHT.rotated(angle) * (radius - 10.0)
		var hop: float = absf(sin(_clock * 5.0 + float(i) * 1.3))
		_draw_stink_line(at + Vector2(0, -8.0), float(i))
		_draw_chunk(at + Vector2(0, -hop * 9.0), hop, i, pulse)
	for i in 2:
		_draw_stink_cloud(radius, i)
	_draw_fly(radius)


## One chopped bit of garlic. It stretches in the air and squashes when it lands.
func _draw_chunk(at: Vector2, hop: float, index: int, pulse: float) -> void:
	var squash: float = lerpf(1.35, 0.8, hop)
	var size: float = (5.5 + float(index % 3)) * (1.0 + 0.25 * pulse)
	draw_set_transform(at, sin(_clock * 3.0 + float(index)) * 0.5 * hop, Vector2(squash, 1.0 / squash))
	var shape := PackedVector2Array([
		Vector2(-size, -size * 0.5), Vector2(-size * 0.2, -size), Vector2(size, -size * 0.6),
		Vector2(size * 0.85, size * 0.75), Vector2(-size * 0.75, size * 0.85)])
	draw_colored_polygon(shape, Color(0.98, 0.95, 0.8))
	draw_colored_polygon(PackedVector2Array([
		shape[2], shape[3], shape[4], Vector2(0, size * 0.15)]), Color(0.9, 0.82, 0.62))
	shape.append(shape[0])
	draw_polyline(shape, Color(0.42, 0.3, 0.25), 1.2)
	draw_set_transform(Vector2.ZERO)


## The classic cartoon smell: a green squiggle wobbling upward.
func _draw_stink_line(from: Vector2, phase: float) -> void:
	var cycle: float = fposmod(_clock * 0.55 + phase * 0.23, 1.0)
	var color: Color = STINK
	color.a = 0.85 * sin(cycle * PI)
	var points := PackedVector2Array()
	for k in 9:
		var h: float = float(k) / 8.0
		points.append(from + Vector2(sin(h * 9.0 + _clock * 5.0 + phase) * 3.5, -cycle * 22.0 - h * 24.0))
	draw_polyline(points, color, 2.0, true)


## A puff of smell that drifts up, unable to stand itself: X eyes and a queasy mouth.
func _draw_stink_cloud(radius: float, index: int) -> void:
	var t: float = _clock * 0.4 + float(index) * 0.5
	var cycle: float = fposmod(t, 1.0)
	var angle: float = floor(t) * 2.4 + float(index) * PI
	var at: Vector2 = Vector2.RIGHT.rotated(angle) * radius * 0.7 + Vector2(sin(cycle * 8.0) * 4.0, -cycle * radius * 0.7)
	var alpha: float = sin(cycle * PI)
	var r: float = 10.0 + 5.0 * cycle
	var body := Color(0.68, 0.86, 0.3, 0.8 * alpha)
	draw_circle(at, r, body)
	draw_circle(at + Vector2(-r * 0.85, r * 0.3), r * 0.62, body)
	draw_circle(at + Vector2(r * 0.85, r * 0.25), r * 0.68, body)
	draw_circle(at + Vector2(r * 0.15, -r * 0.7), r * 0.6, body)
	var ink := Color(0.2, 0.28, 0.05, alpha)
	for side: float in [-1.0, 1.0]:
		var eye: Vector2 = at + Vector2(side * r * 0.42, -r * 0.12)
		draw_line(eye - Vector2(2.5, 2.5), eye + Vector2(2.5, 2.5), ink, 1.5)
		draw_line(eye + Vector2(-2.5, 2.5), eye + Vector2(2.5, -2.5), ink, 1.5)
	var mouth := PackedVector2Array()
	for k in 7:
		mouth.append(at + Vector2((float(k) / 6.0 - 0.5) * r, r * 0.5 + (1.8 if k % 2 == 0 else -1.8)))
	draw_polyline(mouth, ink, 1.5)


## One very interested fly.
func _draw_fly(radius: float) -> void:
	var at := Vector2(cos(_clock * 2.3) * radius * 0.75, sin(_clock * 3.7) * radius * 0.5 - radius * 0.2)
	var flap: float = absf(sin(_clock * 40.0))
	var wing := Color(0.85, 0.95, 1.0, 0.75)
	draw_circle(at + Vector2(-3.0, -2.5 - 2.0 * flap), 2.6, wing)
	draw_circle(at + Vector2(3.0, -2.5 - 2.0 * flap), 2.6, wing)
	draw_circle(at, 2.8, Color(0.12, 0.12, 0.14))
