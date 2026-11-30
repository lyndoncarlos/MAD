extends RefCounted
## Kampilan (ARC): wedge geometry, a fixed-seed crowd, the extra back swing, knockback.

const World := preload("res://tests/weapon_test_world.gd")
const SEED := 12345


## Independent reference for "is this body inside the sweep", written with atan2 rather
## than the angle_to() the weapon uses.
static func _expected_in_arc(forward_angle: float, reach: float, arc_degrees: float, pos: Vector2, radius: float) -> bool:
	var dist: float = pos.length()
	if dist > reach + radius:
		return false
	if dist <= radius:
		return true
	var diff: float = wrapf(atan2(pos.y, pos.x) - forward_angle, -PI, PI)
	return absf(diff) <= deg_to_rad(arc_degrees) / 2.0 + asin(radius / dist)


func _run_crowd(data: WeaponData, level: int, failures: Array, label: String) -> int:
	var w := World.new()
	var enemies: Array[Enemy] = []
	var body := World.dummy(10.0)
	for pos in World.seeded_positions(SEED, 80, 160.0):
		enemies.append(w.spawn(body, pos))
	var weapon: ArcWeapon = w.weapon(ArcWeapon, data, level)
	var damage: float = weapon.current_damage()
	var hits: int = weapon.attack(Vector2.RIGHT)

	var expected := 0
	for enemy in enemies:
		var inside: bool = _expected_in_arc(0.0, data.reach, data.arc_degrees, enemy.position, 10.0)
		if level >= 5:
			inside = inside or _expected_in_arc(PI, data.reach, data.arc_degrees, enemy.position, 10.0)
		var taken: float = World.damage_taken(enemy)
		if inside:
			expected += 1
			if not is_equal_approx(taken, damage):
				failures.append("%s: enemy at %s should take %.1f once, took %.1f" % [label, enemy.position, damage, taken])
			elif enemy.knockback.dot(enemy.position) <= 0.0:
				failures.append("%s: enemy at %s was not pushed away from the hero" % [label, enemy.position])
		elif taken != 0.0:
			failures.append("%s: enemy at %s is outside the sweep but took %.1f" % [label, enemy.position, taken])
	if hits != expected:
		failures.append("%s: expected %d hits, got %d" % [label, expected, hits])
	if expected == 0:
		failures.append("%s: the seeded crowd put nobody in the sweep; the test checks nothing" % label)
	w.free_all()
	return hits


func run() -> Array:
	var failures: Array = []
	var data: WeaponData = load("res://data/weapons/kampilan.tres")
	if data == null or data.pattern != WeaponData.Pattern.ARC:
		return ["kampilan.tres is missing or not an ARC weapon"]
	var built: WeaponBase = WeaponFactory.create(data)
	if not (built is ArcWeapon):
		failures.append("the factory should build an ArcWeapon for ARC data")
	if built != null:
		built.free()

	# Geometry: in front, behind, out of reach, and edges that only poke in.
	if not ArcWeapon.in_arc(Vector2.ZERO, Vector2.RIGHT, 95.0, 140.0, Vector2(60, 0), 10.0):
		failures.append("an enemy straight ahead should be in the sweep")
	if ArcWeapon.in_arc(Vector2.ZERO, Vector2.RIGHT, 95.0, 140.0, Vector2(-60, 0), 10.0):
		failures.append("an enemy behind should not be in the sweep")
	if ArcWeapon.in_arc(Vector2.ZERO, Vector2.RIGHT, 95.0, 140.0, Vector2(120, 0), 10.0):
		failures.append("an enemy beyond reach + radius should not be in the sweep")
	if not ArcWeapon.in_arc(Vector2.ZERO, Vector2.RIGHT, 95.0, 140.0, Vector2(100, 0), 10.0):
		failures.append("an enemy whose edge is inside the reach should be hit")
	# 75 degrees off-centre is outside the 70 degree half-angle, but a radius-10 body at
	# distance 50 is about 11.5 degrees wide, so its edge pokes in.
	if not ArcWeapon.in_arc(Vector2.ZERO, Vector2.RIGHT, 95.0, 140.0, Vector2.RIGHT.rotated(deg_to_rad(75.0)) * 50.0, 10.0):
		failures.append("an enemy whose edge pokes into the wedge should be hit")

	# Swing order: forward, then behind, then left (up on screen).
	var dirs: Array[Vector2] = ArcWeapon.swing_directions(Vector2.RIGHT, 3)
	if dirs.size() != 3 or not dirs[0].is_equal_approx(Vector2.RIGHT) or not dirs[1].is_equal_approx(Vector2.LEFT) or not dirs[2].is_equal_approx(Vector2.UP):
		failures.append("swing order should be forward, behind, left; got %s" % str(dirs))

	# Fixed-seed crowd at level 1 (front only) and level 5 (front + back swing).
	var hits_l1: int = _run_crowd(data, 1, failures, "L1")
	var hits_l5: int = _run_crowd(data, 5, failures, "L5")
	if hits_l5 <= hits_l1:
		failures.append("the level 5 back swing should hit more of the crowd (%d vs %d)" % [hits_l5, hits_l1])
	# Same seed, same result.
	if _run_crowd(data, 1, failures, "L1 repeat") != hits_l1:
		failures.append("the same seed gave a different number of hits")

	# Burrowed enemies are untouchable; elites take reduced knockback.
	var w := World.new()
	var burrowed: Enemy = w.spawn(World.dummy(10.0, false, true), Vector2(50, 0))
	var elite: Enemy = w.spawn(World.dummy(10.0, true), Vector2(50, 20))
	var weapon: ArcWeapon = w.weapon(ArcWeapon, data, 1)
	weapon.attack(Vector2.RIGHT)
	if World.damage_taken(burrowed) != 0.0:
		failures.append("a burrowed enemy was hit")
	var expected_push: float = data.knockback * Enemy.ELITE_KNOCKBACK_SCALE
	if not is_equal_approx(elite.knockback.length(), expected_push):
		failures.append("elite knockback should be %.1f, got %.1f" % [expected_push, elite.knockback.length()])
	w.free_all()

	return failures
