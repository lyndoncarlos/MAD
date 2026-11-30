class_name ArcWeapon
extends WeaponBase
## Melee sweep toward the nearest enemy (Kampilan). `cooldown` is the delay between attacks,
## `reach` (times `area`) and `arc_degrees` shape the wedge. Extra swings from the
## "+1 every N levels" bonus go behind, then left, then right, so a crowd that surrounds the
## hero still gets cut. Each enemy is hit at most once per attack, even where wedges overlap.

const SWING_SHOW_SECONDS := 0.15
## Order of extra swings, as turns from the forward direction.
const SWING_TURNS: Array[float] = [0.0, PI, -PI / 2.0, PI / 2.0]

var _cooldown_left: float = 0.0
var _found: Array = []
var _hit_this_attack: Dictionary = {}  # enemy serial -> true
var _shown: Array[Vector2] = []  # directions of the swings being drawn
var _show_left: float = 0.0


func _physics_process(delta: float) -> void:
	if data == null or hero == null:
		return
	if _show_left > 0.0:
		_show_left -= delta
		if _show_left <= 0.0:
			_shown.clear()
		queue_redraw()
	_cooldown_left -= delta
	if _cooldown_left > 0.0:
		return
	var target := Targeting.nearest_enemy(hero.enemies, hero.position, current_reach() + EnemyData.MAX_RADIUS)
	if target == null:
		return  # stay ready; swing as soon as something comes into reach
	attack((target.position - hero.position).normalized())
	_cooldown_left = data.cooldown


func current_reach() -> float:
	return data.reach * current_area()


## Swings once per projectile count toward `direction` (then behind, left, right).
## Returns the number of enemies hit. Public so tests can drive it without a scene tree.
func attack(direction: Vector2) -> int:
	_hit_this_attack.clear()
	_shown.clear()
	var damage: float = current_damage()
	var hits := 0
	for swing_dir in swing_directions(direction, current_projectile_count()):
		hits += _swing(swing_dir, damage)
		_shown.append(swing_dir)
	_show_left = SWING_SHOW_SECONDS
	queue_redraw()
	return hits


static func swing_directions(forward: Vector2, count: int) -> Array[Vector2]:
	var result: Array[Vector2] = []
	for i in count:
		result.append(forward.rotated(SWING_TURNS[i % SWING_TURNS.size()]))
	return result


## True if a circle (an enemy body) overlaps the wedge. The angle test allows for the
## body's width, so an enemy whose edge pokes into the wedge still counts.
static func in_arc(origin: Vector2, direction: Vector2, reach: float, arc_degrees: float, point: Vector2, radius: float) -> bool:
	var offset: Vector2 = point - origin
	var dist: float = offset.length()
	if dist > reach + radius:
		return false
	if dist <= radius:
		return true  # standing on top of the hero
	var half_angle: float = deg_to_rad(arc_degrees) / 2.0
	var slack: float = asin(minf(radius / dist, 1.0))
	return absf(direction.angle_to(offset)) <= half_angle + slack


func _swing(direction: Vector2, damage: float) -> int:
	if hero.enemies == null:
		return 0
	var reach: float = current_reach()
	var hits := 0
	hero.enemies.grid.query_circle(hero.position, reach + EnemyData.MAX_RADIUS, _found)
	for item in _found:
		var enemy: Enemy = item
		if not enemy.is_targetable() or _hit_this_attack.has(enemy.serial):
			continue
		if not in_arc(hero.position, direction, reach, data.arc_degrees, enemy.position, enemy.data.radius):
			continue
		_hit_this_attack[enemy.serial] = true
		if data.knockback > 0.0:
			var away: Vector2 = enemy.position - hero.position
			away = away.normalized() if away.length() > 0.01 else direction
			enemy.apply_knockback(away * data.knockback)
		enemy.take_damage(damage)
		hits += 1
	return hits


func _draw() -> void:
	if data == null or _shown.is_empty():
		return
	var tint: Color = data.color
	tint.a = 0.45 * clampf(_show_left / SWING_SHOW_SECONDS, 0.0, 1.0)
	var reach: float = current_reach()
	var half_angle: float = deg_to_rad(data.arc_degrees) / 2.0
	for swing_dir in _shown:
		var points := PackedVector2Array([Vector2.ZERO])
		var steps := 12
		for i in steps + 1:
			var t: float = -half_angle + 2.0 * half_angle * float(i) / float(steps)
			points.append(swing_dir.rotated(t) * reach)
		draw_colored_polygon(points, tint)
