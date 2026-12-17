class_name PacifiedSpirit
extends Node2D
## What is left of a pacified enemy (KAN-92): a pale copy that floats up and fades. Only a picture.

const SECONDS := 1.2
const RISE := 70.0
const PALE := Color(0.75, 0.95, 1.0)

var _sprites: SpriteSet
var _data: EnemyData
var _age: float = 0.0


func setup(enemy: Enemy) -> void:
	_data = enemy.data
	_sprites = SpriteSet.get_for(_data.sprite_dir)
	position = enemy.position


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= SECONDS:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var t: float = clampf(_age / SECONDS, 0.0, 1.0)
	var at := Vector2(sin(t * 7.0) * 5.0, -RISE * t)
	var tint := Color(PALE, 0.85 * (1.0 - t))
	if _sprites != null:
		_sprites.draw(self, &"south", 0, at, tint, _data.sprite_scale)
	else:
		draw_circle(at, _data.radius, tint)
	draw_arc(at, _data.radius + 6.0, 0.0, TAU, 20, Color(1.0, 0.95, 0.6, 0.7 * (1.0 - t)), 2.0)
