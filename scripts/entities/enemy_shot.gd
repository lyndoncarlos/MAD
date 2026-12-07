class_name EnemyShot
extends Node2D
## Something an enemy threw (the Duwende's pebble): flies straight, hurts the hero on touch,
## and fades out after a while. Its parent must sit at the world origin.

## A shot flies this many times its thrower's range before disappearing.
const RANGE_OVERSHOOT := 1.6

var hero: Hero
var damage: float = 1.0
var radius: float = 5.0
var source_id: StringName = &""

var _velocity: Vector2 = Vector2.ZERO
var _life_left: float = 1.0


func setup(target: Hero, start: Vector2, direction: Vector2, thrower: EnemyData, damage_mult: float = 1.0) -> void:
	hero = target
	position = start
	_velocity = direction.normalized() * thrower.shot_speed
	damage = thrower.shot_damage * damage_mult
	radius = thrower.shot_radius
	source_id = thrower.id
	_life_left = thrower.ranged_range * RANGE_OVERSHOOT / thrower.shot_speed


func _physics_process(delta: float) -> void:
	step(delta)


## Public so tests can drive it without a scene tree.
func step(delta: float) -> void:
	if is_queued_for_deletion():
		return
	position += _velocity * delta
	_life_left -= delta
	if hero != null and is_instance_valid(hero) and position.distance_to(hero.position) <= radius + Hero.DRAW_RADIUS:
		hero.take_damage(damage, source_id)
		queue_free()
		return
	if _life_left <= 0.0:
		queue_free()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, Color(1.0, 0.75, 0.35))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 12, Color(0.35, 0.15, 0.05), 1.5)
