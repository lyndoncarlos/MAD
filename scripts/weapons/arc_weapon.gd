class_name ArcWeapon
extends WeaponBase
## Melee sweep toward the nearest enemy (Kampilan). `cooldown` is the delay between attacks,
## `reach` (times `area`) and `arc_degrees` shape the wedge. Extra swings from the
## "+1 every N levels" bonus go behind, then left, then right, so a crowd that surrounds the
## hero still gets cut. Each enemy is hit at most once per attack, even where wedges overlap.
## With `chain_count` > 0 (Kampilan ng Kidlat), every enemy the blade hits arcs lightning to
## its nearest untouched neighbours; an enemy is struck by lightning at most once per attack.

const SWING_SHOW_SECONDS := 0.22
## Order of extra swings, as turns from the forward direction.
const SWING_TURNS: Array[float] = [0.0, PI, -PI / 2.0, PI / 2.0]

var _cooldown_left: float = 0.0
var _found: Array = []
var _hit_this_attack: Dictionary = {}  # enemy serial -> true
var _shown: Array[Vector2] = []  # directions of the swings being drawn
var _bolts: Array[Vector2] = []  # pairs of hero-relative points: lightning lines being drawn
## Enemies struck by chain lightning in the most recent attack (for tests and logs).
var last_chain_hits: int = 0
var _show_left: float = 0.0
var _blade: Texture2D  # held here: a texture loaded inside _draw is freed before it renders


func _physics_process(delta: float) -> void:
	if data == null or hero == null:
		return
	if _show_left > 0.0:
		_show_left -= delta
		if _show_left <= 0.0:
			_shown.clear()
			_bolts.clear()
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
	_bolts.clear()
	last_chain_hits = 0
	var damage: float = current_damage()
	var hits := 0
	var struck: Array[Enemy] = []
	for swing_dir in swing_directions(direction, current_projectile_count()):
		hits += _swing(swing_dir, damage, struck)
		_shown.append(swing_dir)
	if data.chain_count > 0:
		_chain_lightning(struck, damage * data.chain_damage_mult)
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


func _swing(direction: Vector2, damage: float, struck: Array[Enemy]) -> int:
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
		struck.append(enemy)
		if data.knockback > 0.0:
			var away: Vector2 = enemy.position - hero.position
			away = away.normalized() if away.length() > 0.01 else direction
			enemy.apply_knockback(away * data.knockback)
		enemy.take_damage(damage)
		hits += 1
	return hits


## Arcs from each blade-struck enemy to its `chain_count` nearest neighbours that neither the
## blade nor earlier lightning touched this attack. Positions are read before damage, so an
## enemy killed by the blade still passes the lightning on.
func _chain_lightning(struck: Array[Enemy], damage: float) -> void:
	var zapped: Dictionary = {}  # serial -> true
	var origins: Array[Vector2] = []
	for enemy in struck:
		origins.append(enemy.position)
	for origin in origins:
		var targets: Array[Enemy] = chain_targets(origin, data.chain_count, data.chain_range, zapped)
		for target in targets:
			zapped[target.serial] = true
			_bolts.append(origin - hero.position)
			_bolts.append(target.position - hero.position)
			target.take_damage(damage)
			last_chain_hits += 1


## Up to `count` targetable enemies within `max_range` of `origin`, nearest first, skipping
## anything the blade hit or `excluded` lists. Ties go to the lower serial, so it is repeatable.
func chain_targets(origin: Vector2, count: int, max_range: float, excluded: Dictionary) -> Array[Enemy]:
	var candidates: Array[Enemy] = []
	hero.enemies.grid.query_circle(origin, max_range + EnemyData.MAX_RADIUS, _found)
	for item in _found:
		var enemy: Enemy = item
		if not enemy.is_targetable() or _hit_this_attack.has(enemy.serial) or excluded.has(enemy.serial):
			continue
		if origin.distance_to(enemy.position) > max_range + enemy.data.radius:
			continue
		candidates.append(enemy)
	candidates.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		var da: float = origin.distance_squared_to(a.position)
		var db: float = origin.distance_squared_to(b.position)
		return da < db if da != db else a.serial < b.serial
	)
	return candidates.slice(0, count)


func _draw() -> void:
	if data == null or _shown.is_empty():
		return
	var tint: Color = data.color
	tint.a = 0.45 * clampf(_show_left / SWING_SHOW_SECONDS, 0.0, 1.0)
	var reach: float = current_reach()
	var half_angle: float = deg_to_rad(data.arc_degrees) / 2.0
	if _blade == null and not data.sprite_path.is_empty():
		_blade = load(data.sprite_path)
	for swing_dir in _shown:
		if _blade != null:
			_draw_blade(_blade, swing_dir, reach, half_angle)
			continue
		var points := PackedVector2Array([Vector2.ZERO])
		var steps := 12
		for i in steps + 1:
			var t: float = -half_angle + 2.0 * half_angle * float(i) / float(steps)
			points.append(swing_dir.rotated(t) * reach)
		draw_colored_polygon(points, tint)
	draw_set_transform(Vector2.ZERO)
	var bolt: Color = Color(0.75, 0.9, 1.0, tint.a * 2.0)
	for i in range(0, _bolts.size() - 1, 2):
		var a: Vector2 = _bolts[i]
		var b: Vector2 = _bolts[i + 1]
		var mid: Vector2 = (a + b) / 2.0 + (b - a).orthogonal().normalized() * 6.0
		draw_polyline(PackedVector2Array([a, mid, b]), bolt, 2.0)


## The blade sweeps across the wedge with a slash trail behind it. Visual only: the hits
## all land when the swing starts.
func _draw_blade(blade: Texture2D, direction: Vector2, reach: float, half_angle: float) -> void:
	var t: float = 1.0 - clampf(_show_left / SWING_SHOW_SECONDS, 0.0, 1.0)
	var sweep: float = ease(minf(t / 0.75, 1.0), -2.0)
	var fade: float = 1.0 - clampf((t - 0.75) / 0.25, 0.0, 1.0)
	var start: float = direction.angle() - half_angle
	var angle: float = start + 2.0 * half_angle * sweep
	if angle - start > 0.05:
		var color: Color = data.color
		color.a = 0.55 * fade
		draw_arc(Vector2.ZERO, reach * 0.82, start, angle, 20, color, reach * 0.16)
		color.a = 0.25 * fade
		draw_arc(Vector2.ZERO, reach * 0.64, start, angle, 20, color, reach * 0.22)
	var size: Vector2 = blade.get_size() * (reach / blade.get_width())
	draw_set_transform(Vector2.ZERO, angle)
	draw_texture_rect(blade, Rect2(Vector2(reach * 0.08, -size.y * 0.5), size), false, Color(1, 1, 1, fade))
	draw_set_transform(Vector2.ZERO)
