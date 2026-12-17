class_name Projectile
extends Node2D
## A straight-flying shot. Assumes its parent sits at the world origin.
## Finds targets through the enemy manager's spatial grid, not by scanning every enemy.
## With `length` > 0 it is a shaft (a thrown spear) that hits along its whole length.

var damage: float = 1.0
var hit_radius: float = 8.0
var pierce: int = 0
var color: Color = Color(0.65, 0.95, 1.0)
## Push (pixels per second) along the flight direction on hit. 0 = none.
var knockback: float = 0.0
## Shaft length in pixels, centred on `position`. 0 = a round shot.
var length: float = 0.0
## Art drawn along the flight direction (it points right in the file). Null = a glowing bolt.
var sprite: Texture2D

var _age: float = 0.0
var _enemies: EnemyManager
var _velocity: Vector2 = Vector2.ZERO
var _direction: Vector2 = Vector2.RIGHT
var _life_left: float = 1.0
var _already_hit: Dictionary = {}  # enemy serial -> true
var _found: Array = []


func setup(enemies: EnemyManager, start: Vector2, direction: Vector2, speed: float, hit_damage: float, lifetime: float, radius: float, pierce_count: int) -> void:
	_enemies = enemies
	position = start
	_direction = direction.normalized()
	_velocity = _direction * speed
	damage = hit_damage
	_life_left = lifetime
	hit_radius = radius
	pierce = pierce_count


## How many enemies this shot has hit so far (for tests and logs).
func hit_count() -> int:
	return _already_hit.size()


func _physics_process(delta: float) -> void:
	position += _velocity * delta
	_age += delta
	queue_redraw()
	_life_left -= delta
	if _life_left <= 0.0:
		queue_free()
		return
	if _enemies == null:
		return
	_enemies.grid.query_circle(position, hit_radius + length * 0.5 + EnemyData.MAX_RADIUS, _found)
	for item in _found:
		var enemy: Enemy = item
		if not enemy.is_targetable() or _already_hit.has(enemy.serial):
			continue
		if touches(enemy.position, enemy.data.radius):
			if knockback > 0.0:
				enemy.apply_knockback(_direction * knockback)
			enemy.take_damage(damage)
			_already_hit[enemy.serial] = true
			pierce -= 1
			if pierce < 0:
				queue_free()
				return


## True if a circle (an enemy body) overlaps the shot or shaft at its current position.
func touches(point: Vector2, radius: float) -> bool:
	if length <= 0.0:
		return position.distance_to(point) <= hit_radius + radius
	var half: Vector2 = _direction * (length * 0.5)
	var closest: Vector2 = Geometry2D.get_closest_point_to_segment(point, position - half, position + half)
	return closest.distance_to(point) <= hit_radius + radius


func _draw() -> void:
	if sprite != null:
		_draw_sprite()
		return
	if length <= 0.0:
		_draw_bolt()
		return
	var half: Vector2 = _direction * (length * 0.5)
	draw_line(-half, half, color, maxf(3.0, hit_radius * 0.6))
	draw_circle(half, hit_radius * 0.7, color.lightened(0.3))


func _draw_sprite() -> void:
	# A shaft is stretched to its hit length; a small blade to a bit over its hit circle.
	var width: float = length * 1.25 if length > 0.0 else maxf(28.0, hit_radius * 4.5)
	var size: Vector2 = sprite.get_size() * (width / sprite.get_width())
	if length <= 0.0:
		var trail: Color = color
		trail.a = 0.35
		draw_line(-_direction * width * 0.95, -_direction * width * 0.3, trail, 2.0)
	draw_set_transform(Vector2.ZERO, _direction.angle())
	draw_texture_rect(sprite, Rect2(-size * 0.5, size), false)
	draw_set_transform(Vector2.ZERO)


func _draw_bolt() -> void:
	var pulse: float = 1.0 + 0.18 * sin(_age * 22.0)
	var side: Vector2 = _direction.orthogonal()
	for i in range(5, 0, -1):
		var tail: Color = color
		tail.a = 0.42 - 0.07 * float(i)
		var wobble: Vector2 = side * sin(_age * 18.0 - float(i)) * hit_radius * 0.3
		draw_circle(-_direction * hit_radius * 0.75 * float(i) + wobble, hit_radius * (0.85 - 0.12 * float(i)), tail)
	var glow: Color = color
	glow.a = 0.3
	draw_circle(Vector2.ZERO, hit_radius * 1.35 * pulse, glow)
	draw_circle(Vector2.ZERO, hit_radius * 0.8, color)
	draw_circle(Vector2.ZERO, hit_radius * 0.42, color.lerp(Color.WHITE, 0.75))
