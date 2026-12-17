class_name SpiritWisp
extends Node2D
## Tala's summon: a small spirit that circles her and shoots the nearest enemy.
## A child of the Hero; its shots go into the hero's parent (the world).

const ORBIT_RADIUS := 34.0
const ORBIT_SPEED := 1.8
const SHOT_SPEED := 380.0

var hero: Hero
var run_state: RunState
var _angle: float = 0.0
var _cooldown_left: float = 0.0


func setup(owner_hero: Hero, state: RunState) -> void:
	hero = owner_hero
	run_state = state
	position = Vector2.RIGHT * ORBIT_RADIUS


func _physics_process(delta: float) -> void:
	step(delta)


## Public so tests can drive it. Returns the shot fired this step, if any.
func step(delta: float) -> Projectile:
	if hero == null or run_state == null or hero.is_dead():
		return null
	_angle += ORBIT_SPEED * delta
	position = Vector2.RIGHT.rotated(_angle) * ORBIT_RADIUS
	queue_redraw()
	_cooldown_left -= delta
	if _cooldown_left > 0.0:
		return null
	var from: Vector2 = hero.position + position
	var target := Targeting.nearest_enemy(hero.enemies, from, hero.data.trait_range)
	if target == null:
		return null
	_cooldown_left = hero.data.trait_cooldown
	var shot := Projectile.new()
	var damage: float = hero.data.trait_damage_at(run_state.level, run_state.stat_mult(&"damage_mult"))
	shot.setup(hero.enemies, from, target.position - from, SHOT_SPEED, damage, hero.data.trait_range / SHOT_SPEED * 1.3, 5.0, 0)
	shot.color = Color(0.8, 1.0, 0.95)
	hero.get_parent().add_child(shot)
	return shot


func _draw() -> void:
	var behind: Vector2 = Vector2.RIGHT.rotated(_angle - PI / 2.0)
	for i in range(4, 0, -1):
		draw_circle(behind * 6.0 * float(i), 5.0 - float(i), Color(0.8, 1.0, 0.95, 0.45 - 0.09 * float(i)))
	var pulse: float = 1.0 + 0.2 * sin(_angle * 5.0)
	draw_circle(Vector2.ZERO, 6.0, Color(0.8, 1.0, 0.95, 0.9))
	draw_circle(Vector2.ZERO, 10.0 * pulse, Color(0.8, 1.0, 0.95, 0.25))
