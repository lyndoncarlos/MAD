class_name KidlatStrike
extends Node2D
## Datu Kidlat's trait: every few seconds lightning strikes the nearest enemy and jumps on to
## others. A child of the Hero.

const JUMP_RANGE := 130.0
const SHOW_SECONDS := 0.18

var hero: Hero
var run_state: RunState
var _cooldown_left: float = 0.0
var _show_left: float = 0.0
var _points := PackedVector2Array()  # hero-relative, for drawing
var _found: Array = []


func setup(owner_hero: Hero, state: RunState) -> void:
	hero = owner_hero
	run_state = state
	_cooldown_left = hero.data.trait_cooldown


func _physics_process(delta: float) -> void:
	if hero == null or run_state == null or hero.is_dead():
		return
	if _show_left > 0.0:
		_show_left -= delta
		queue_redraw()
	_cooldown_left -= delta
	if _cooldown_left <= 0.0 and strike() > 0:
		_cooldown_left = hero.data.trait_cooldown


## Strikes once; returns how many enemies were hit. Public for tests.
func strike() -> int:
	var target := Targeting.nearest_enemy(hero.enemies, hero.position, hero.data.trait_range)
	if target == null:
		return 0
	var damage: float = hero.data.trait_damage_at(run_state.level, run_state.stat_mult(&"damage_mult"))
	var hit: Dictionary = {}
	_points = PackedVector2Array([Vector2.ZERO])
	var jumps: int = hero.data.trait_chain
	while target != null:
		hit[target.serial] = true
		var from: Vector2 = target.position
		_points.append(from - hero.position)
		target.take_damage(damage)
		if hit.size() > jumps:
			break
		target = _next_target(from, hit)
	_show_left = SHOW_SECONDS
	queue_redraw()
	return hit.size()


func _next_target(from: Vector2, hit: Dictionary) -> Enemy:
	hero.enemies.grid.query_circle(from, JUMP_RANGE, _found)
	var best: Enemy = null
	var best_distance: float = INF
	for item in _found:
		var enemy: Enemy = item
		if not enemy.is_targetable() or hit.has(enemy.serial):
			continue
		var distance: float = from.distance_squared_to(enemy.position)
		if distance < best_distance:
			best = enemy
			best_distance = distance
	return best


func _draw() -> void:
	if _show_left > 0.0 and _points.size() > 1:
		draw_polyline(_points, Color(0.75, 0.9, 1.0, 0.9), 3.0)
