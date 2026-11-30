extends RefCounted
## Insenso (ZONE): clouds land on the nearest enemy in range, extra clouds ring the first,
## smoke slows (elites less) on a fixed-seed crowd, slows wear off, and the Calm tag is set.

const World := preload("res://tests/weapon_test_world.gd")
const SEED := 9001


func run() -> Array:
	var failures: Array = []
	var data: WeaponData = load("res://data/weapons/insenso.tres")
	if data == null or data.pattern != WeaponData.Pattern.ZONE:
		return ["insenso.tres is missing or not a ZONE weapon"]
	var built: WeaponBase = WeaponFactory.create(data)
	if not (built is ZoneWeapon):
		failures.append("the factory should build a ZoneWeapon for ZONE data")
	if built != null:
		built.free()
	if data.status_effect != &"calm":
		failures.append("Insenso should carry the calm status tag for the M6 Balance system")

	# Targeting: the cloud lands on the nearest enemy in range; nothing beyond range.
	var w := World.new()
	var near: Enemy = w.spawn(World.dummy(10.0), Vector2(200.0, 40.0))
	w.spawn(World.dummy(10.0), Vector2(-260.0, 0.0))
	var weapon: ZoneWeapon = w.weapon(ZoneWeapon, data, 1)
	weapon._physics_process(World.STEP)
	var clouds: Array[DamageZone] = w.zones()
	if clouds.size() != 1 or not clouds[0].position.is_equal_approx(near.position):
		failures.append("one cloud should land on the nearest enemy at %s" % near.position)
	w.free_all()
	w = World.new()
	w.spawn(World.dummy(10.0), Vector2(data.target_range + 50.0, 0.0))
	weapon = w.weapon(ZoneWeapon, data, 1)
	weapon._physics_process(World.STEP)
	if w.zones().size() != 0:
		failures.append("no cloud should be dropped when nobody is within target_range")
	w.free_all()

	# Level 5 adds a second cloud, 1.5 radii from the first.
	w = World.new()
	weapon = w.weapon(ZoneWeapon, data, 5)
	clouds = weapon.drop_clouds(Vector2(100.0, 100.0))
	var radius: float = data.reach * weapon.current_area()
	if clouds.size() != 2:
		failures.append("level 5 should drop 2 clouds, dropped %d" % clouds.size())
	elif not is_equal_approx(clouds[0].position.distance_to(clouds[1].position), radius * ZoneWeapon.RING_SPACING):
		failures.append("the extra cloud should sit %.1f px from the first" % (radius * ZoneWeapon.RING_SPACING))
	w.free_all()

	# Fixed-seed crowd: one smoke tick damages and slows everyone inside; elites feel half the slow.
	w = World.new()
	var enemies: Array[Enemy] = []
	for pos in World.seeded_positions(SEED, 60, 90.0):
		enemies.append(w.spawn(World.dummy(10.0), pos))
	var elite: Enemy = w.spawn(World.dummy(10.0, true), Vector2(5.0, 5.0))
	weapon = w.weapon(ZoneWeapon, data, 1)
	var cloud: DamageZone = weapon.drop_clouds(Vector2.ZERO)[0]
	radius = cloud.radius
	cloud.step(World.STEP)
	var inside := 0
	for enemy in enemies:
		var in_cloud: bool = enemy.position.length() <= radius + 10.0
		if in_cloud:
			inside += 1
			if not is_equal_approx(enemy.speed_mult(), data.slow_factor):
				failures.append("enemy at %s should move at %.2f speed, moves at %.2f" % [enemy.position, data.slow_factor, enemy.speed_mult()])
			if not is_equal_approx(World.damage_taken(enemy), weapon.current_damage()):
				failures.append("enemy at %s should take one smoke tick" % enemy.position)
		elif enemy.speed_mult() != 1.0 or World.damage_taken(enemy) != 0.0:
			failures.append("enemy at %s is outside the cloud but was affected" % enemy.position)
	if inside == 0:
		failures.append("the seeded crowd put nobody in the cloud; the test checks nothing")
	var elite_slow: float = lerpf(1.0, data.slow_factor, Enemy.ELITE_SLOW_SCALE)
	if not is_equal_approx(elite.speed_mult(), elite_slow):
		failures.append("an elite should move at %.2f speed in smoke, moves at %.2f" % [elite_slow, elite.speed_mult()])
	w.free_all()

	# A slowed chaser really moves slower, and the slow wears off after slow_seconds.
	w = World.new()
	var walker_data := World.dummy(10.0)
	walker_data.move_speed = 100.0
	var walker: Enemy = w.spawn(walker_data, Vector2(300.0, 0.0))
	walker.apply_slow(data.slow_factor, data.slow_seconds)
	var before: float = walker.position.x
	walker.step(0.1)
	var moved: float = before - walker.position.x
	if not is_equal_approx(moved, 100.0 * data.slow_factor * 0.1):
		failures.append("a slowed enemy should move %.1f px in 0.1 s, moved %.1f" % [100.0 * data.slow_factor * 0.1, moved])
	for i in 60:
		walker.step(World.STEP)
	if walker.speed_mult() != 1.0:
		failures.append("the slow should wear off after %.1f s" % data.slow_seconds)
	w.free_all()

	return failures
