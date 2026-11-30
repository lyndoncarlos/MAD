class_name DamageZone
extends Node2D
## A patch of ground that hurts what stands in it (Sulo fire, Insenso smoke). It ticks as soon
## as it is placed, then every `tick_interval`, until its life runs out. Its parent must sit at
## the world origin, like projectiles.

var radius: float = 30.0
var damage: float = 1.0
var tick_interval: float = 0.5
var knockback: float = 0.0
var slow_factor: float = 1.0
var slow_seconds: float = 0.0
var color: Color = Color(1.0, 0.6, 0.2)

var _enemies: EnemyManager
var _lifetime: float = 1.0
var _life_left: float = 1.0
var _tick_left: float = 0.0
var _found: Array = []


## A zone with a weapon's current numbers, placed at `where` and added to the hero's world.
static func from_weapon(weapon: WeaponBase, where: Vector2) -> DamageZone:
	var data: WeaponData = weapon.data
	var zone := DamageZone.new()
	zone.setup(weapon.hero.enemies, where, data.reach * weapon.current_area(), weapon.current_damage(), data.duration, data.tick_interval)
	zone.knockback = data.knockback
	zone.slow_factor = data.slow_factor
	zone.slow_seconds = data.slow_seconds
	zone.color = data.color
	weapon.hero.get_parent().add_child(zone)
	return zone


func setup(enemies: EnemyManager, where: Vector2, zone_radius: float, hit_damage: float, lifetime: float, interval: float) -> void:
	_enemies = enemies
	position = where
	radius = zone_radius
	damage = hit_damage
	_lifetime = lifetime
	_life_left = lifetime
	tick_interval = interval
	_tick_left = 0.0


func _physics_process(delta: float) -> void:
	step(delta)


## Advances the zone; returns how many enemies it hit this step. Public so tests can drive it.
func step(delta: float) -> int:
	_life_left -= delta
	if _life_left <= 0.0:
		queue_free()
		return 0
	var hits := 0
	_tick_left -= delta
	if _tick_left <= 0.0:
		_tick_left += tick_interval
		hits = AreaHits.strike(_enemies, position, radius, damage, knockback, slow_factor, slow_seconds, _found)
	queue_redraw()
	return hits


func _draw() -> void:
	# Fade out over the last third of the zone's life.
	var fade: float = clampf(_life_left / maxf(_lifetime / 3.0, 0.01), 0.0, 1.0)
	var fill: Color = color
	fill.a = 0.28 * fade
	var edge: Color = color
	edge.a = 0.6 * fade
	draw_circle(Vector2.ZERO, radius, fill)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, edge, 1.5)
