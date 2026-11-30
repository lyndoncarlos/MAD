extends RefCounted
## Bamboo Spear (THROWN): shaft hit area, pierce through a fixed-seed line, knockback, parallel lanes.

const World := preload("res://tests/weapon_test_world.gd")
const SEED := 777


func run() -> Array:
	var failures: Array = []
	var data: WeaponData = load("res://data/weapons/bamboo_spear.tres")
	if data == null or data.pattern != WeaponData.Pattern.THROWN:
		return ["bamboo_spear.tres is missing or not a THROWN weapon"]
	var built: WeaponBase = WeaponFactory.create(data)
	if not (built is ThrownWeapon):
		failures.append("the factory should build a ThrownWeapon for THROWN data")
	if built != null:
		built.free()

	# The shaft hits along its whole length, not only at the tip.
	var shaft := Projectile.new()
	shaft.setup(null, Vector2.ZERO, Vector2.RIGHT, 100.0, 1.0, 1.0, 8.0, 0)
	shaft.length = 48.0
	if not shaft.touches(Vector2(-20.0, 0.0), 5.0):
		failures.append("a body near the back of the shaft should be touched")
	if shaft.touches(Vector2(-40.0, 0.0), 5.0):
		failures.append("a body behind the shaft's end should not be touched")
	if shaft.touches(Vector2(0.0, 20.0), 5.0):
		failures.append("a body beside the shaft, out of reach, should not be touched")
	shaft.free()

	# Level 1: one spear through a seeded line of 8 hits 1 + pierce of them and pushes them on.
	var w := World.new()
	var rng := RunRng.new()
	rng.start(SEED)
	var line: Array[Enemy] = []
	var x := 70.0
	for i in 8:
		line.append(w.spawn(World.dummy(10.0), Vector2(x, rng.float_range(-6.0, 6.0))))
		x += rng.float_range(35.0, 55.0)
	var weapon: ThrownWeapon = w.weapon(ThrownWeapon, data, 1)
	var damage: float = weapon.current_damage()
	weapon._fire_volley(Vector2.RIGHT)
	# The spear reaches the first enemy after about 0.08 s; knockback fades over about 0.2 s.
	w.simulate(0.12)
	if World.damage_taken(line[0]) == 0.0:
		failures.append("the spear should have reached the first enemy by 0.12 s")
	elif line[0].knockback.x <= 0.0:
		failures.append("the first enemy hit should be pushed along the spear's flight")
	w.simulate(2.0)
	var hit := 0
	for i in line.size():
		var taken: float = World.damage_taken(line[i])
		if is_equal_approx(taken, damage):
			hit += 1
			if i > data.pierce:
				failures.append("enemy %d was hit, but only the first %d should be" % [i, data.pierce + 1])
		elif taken != 0.0:
			failures.append("enemy %d took %.1f, expected 0 or %.1f" % [i, taken, damage])
	if hit != data.pierce + 1:
		failures.append("the spear should hit %d enemies, hit %d" % [data.pierce + 1, hit])
	w.free_all()

	# Level 4: two spears in parallel lanes, same direction, LANE_SPACING apart.
	w = World.new()
	weapon = w.weapon(ThrownWeapon, data, 4)
	weapon._fire_volley(Vector2.RIGHT)
	var spears: Array[Projectile] = w.shots()
	if spears.size() != 2:
		failures.append("level 4 should throw 2 spears, threw %d" % spears.size())
	else:
		var gap: Vector2 = spears[1].position - spears[0].position
		if not is_equal_approx(absf(gap.y), ThrownWeapon.LANE_SPACING) or not is_zero_approx(gap.x):
			failures.append("spears should fly side by side %.0f px apart, gap was %s" % [ThrownWeapon.LANE_SPACING, gap])
		w.simulate(0.5)
		var after: Array[Projectile] = w.shots()
		if after.size() == 2 and not (after[1].position - after[0].position).is_equal_approx(gap):
			failures.append("spears should stay parallel")
	w.free_all()

	return failures
