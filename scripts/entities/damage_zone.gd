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
var calm_bonus: float = 0.0
var calm_seconds: float = 0.0
var color: Color = Color(1.0, 0.6, 0.2)
## Draws flames instead of drifting smoke.
var is_fire: bool = false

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
	zone.calm_bonus = data.calm_bonus
	zone.calm_seconds = data.calm_seconds
	zone.color = data.color
	zone.is_fire = data.pattern == WeaponData.Pattern.ZONE_TRAIL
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
		hits = AreaHits.strike(_enemies, position, radius, damage, knockback, slow_factor, slow_seconds, _found, calm_bonus, calm_seconds)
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
	var age: float = _lifetime - _life_left
	if is_fire:
		_draw_flames(age, fade)
	else:
		_draw_smoke(age, fade)


func _draw_flames(age: float, fade: float) -> void:
	for i in 5:
		var phase: float = float(i) * 1.9 + position.x * 0.05
		var base: Vector2 = Vector2.ZERO if i == 0 else Vector2.RIGHT.rotated(TAU * float(i) / 4.0) * radius * 0.55
		var height: float = radius * (0.75 + 0.3 * sin(age * 9.0 + phase))
		var width: float = radius * 0.28
		var sway: float = sin(age * 6.0 + phase) * width * 0.5
		var outer: Color = color
		outer.a = 0.85 * fade
		draw_colored_polygon(PackedVector2Array([
			base + Vector2(-width, 0), base + Vector2(sway, -height), base + Vector2(width, 0), base + Vector2(0, width * 0.6)]), outer)
		draw_colored_polygon(PackedVector2Array([
			base + Vector2(-width * 0.5, 0), base + Vector2(sway * 0.6, -height * 0.55), base + Vector2(width * 0.5, 0), base + Vector2(0, width * 0.35)]), Color(1.0, 0.92, 0.45, 0.9 * fade))


func _draw_smoke(age: float, fade: float) -> void:
	# Three incense sticks, each giving off thin strands that rise, curl wider and thin out.
	var bases: Array[Vector2] = [Vector2(-0.42, 0.45), Vector2(0.02, 0.68), Vector2(0.45, 0.38)]
	var smoke: Color = color.lightened(0.35)
	for s in bases.size():
		var foot: Vector2 = bases[s] * radius
		var tip: Vector2 = foot + Vector2(0, -radius * 0.24)
		draw_line(foot, tip, Color(0.48, 0.27, 0.16, fade), 2.0)
		var glow: float = 0.75 + 0.25 * sin(age * 5.0 + float(s) * 2.0)
		draw_circle(tip, 4.5, Color(1.0, 0.5, 0.15, 0.25 * glow * fade))
		draw_circle(tip, 1.8, Color(1.0, 0.65, 0.25, glow * fade))
		for strand in 2:
			var phase: float = float(s) * 2.1 + float(strand) * 3.0
			var previous: Vector2 = tip
			var steps := 18
			for k in range(1, steps + 1):
				var h: float = float(k) / float(steps)
				var curl: float = sin(h * 7.0 - age * 2.6 + phase) * radius * 0.24 * h
				var point: Vector2 = tip + Vector2(curl, -radius * 1.2 * h)
				smoke.a = 0.75 * pow(1.0 - h, 1.2) * fade
				draw_line(previous, point, smoke, 1.5 + 3.5 * h, true)
				previous = point
		for p in 3:
			var cycle: float = fposmod(age * 0.3 + float(p) / 3.0 + float(s) * 0.17, 1.0)
			var at: Vector2 = tip + Vector2(sin(cycle * 6.0 + float(s)) * radius * 0.2, -radius * (0.45 + 0.85 * cycle))
			smoke.a = 0.24 * sin(cycle * PI) * fade
			draw_circle(at, radius * (0.12 + 0.2 * cycle), smoke)
