class_name OrbitWeapon
extends WeaponBase
## Orbs circle the hero and damage enemies they touch. `cooldown` in the data is the
## delay between hits on the same enemy, so crowds can't be melted every frame.

const PRUNE_INTERVAL := 5.0

var _angle: float = 0.0
var _clock: float = 0.0
var _next_prune: float = PRUNE_INTERVAL
var _last_hit: Dictionary = {}  # enemy serial -> clock time of last hit
var _orb_positions: Array[Vector2] = []
var _found: Array = []


func _physics_process(delta: float) -> void:
	if data == null or hero == null:
		return
	_clock += delta
	_angle += deg_to_rad(data.orbit_speed_deg) * delta

	var count: int = current_projectile_count()
	var radius: float = data.orbit_radius * current_area()
	_orb_positions.clear()
	for i in count:
		var orb_angle: float = _angle + TAU * float(i) / float(count)
		_orb_positions.append(Vector2.RIGHT.rotated(orb_angle) * radius)

	if hero.enemies != null:
		var damage: float = current_damage()
		for local_pos in _orb_positions:
			var orb_pos: Vector2 = hero.position + local_pos
			hero.enemies.grid.query_circle(orb_pos, data.hit_radius + EnemyData.MAX_RADIUS, _found)
			for item in _found:
				var enemy: Enemy = item
				if not enemy.is_targetable():
					continue
				if orb_pos.distance_to(enemy.position) > data.hit_radius + enemy.data.radius:
					continue
				var last_hit: float = _last_hit.get(enemy.serial, -999.0)
				if _clock - last_hit < data.cooldown:
					continue
				enemy.take_damage(damage)
				_last_hit[enemy.serial] = _clock

	if _clock >= _next_prune:
		_prune_hits()
		_next_prune = _clock + PRUNE_INTERVAL
	queue_redraw()


func _prune_hits() -> void:
	for enemy_serial in _last_hit.keys():
		if _clock - _last_hit[enemy_serial] > PRUNE_INTERVAL:
			_last_hit.erase(enemy_serial)


func _draw() -> void:
	if data == null:
		return
	for i in _orb_positions.size():
		_draw_powder(_orb_positions[i], i)


## A loose ball of salt powder, with a tail trailing back along the orbit.
func _draw_powder(at: Vector2, index: int) -> void:
	var r: float = data.hit_radius
	var orbit: float = at.length()
	if orbit < 1.0:
		return
	var back: float = -signf(data.orbit_speed_deg)
	var head: float = at.angle()
	for k in range(16, 0, -1):
		var t: float = float(k) / 16.0
		var angle: float = head + back * t * r * 6.0 / orbit
		var point: Vector2 = Vector2.RIGHT.rotated(angle) * orbit
		draw_circle(point, r * 0.85 * (1.0 - t) + 1.0, Color(0.9, 0.94, 1.0, 0.34 * (1.0 - t)))
		var scatter: float = sin(float(k) * 12.9 + float(index) * 4.1 + floor(_clock * 8.0)) * r * (0.4 + t)
		var grain: Vector2 = point + point.normalized() * scatter
		draw_rect(Rect2(grain - Vector2.ONE, Vector2(2, 2)), Color(1, 1, 1, 0.9 * (1.0 - t)))
	draw_circle(at, r * 1.3, Color(0.85, 0.92, 1.0, 0.16))
	draw_circle(at, r, Color(0.88, 0.92, 1.0, 0.6))
	draw_circle(at, r * 0.62, Color(1, 1, 1, 0.95))
	for g in 10:
		var a: float = float(g) * 2.4 + _clock * 2.0 + float(index)
		var d: float = r * (0.55 + 0.6 * fposmod(float(g) * 0.37, 1.0))
		var p: Vector2 = at + Vector2.RIGHT.rotated(a) * d
		draw_rect(Rect2(p - Vector2.ONE, Vector2(2, 2)), Color(1, 1, 1, 0.95))
