extends RefCounted
## Bawang (AURA): ring hits on a fixed-seed crowd, outward push, pulse timing, growth with level.

const World := preload("res://tests/weapon_test_world.gd")
const SEED := 4242


func _pulse_crowd(data: WeaponData, level: int, failures: Array, label: String) -> int:
	var w := World.new()
	var enemies: Array[Enemy] = []
	for pos in World.seeded_positions(SEED, 80, 130.0):
		enemies.append(w.spawn(World.dummy(10.0), pos))
	var weapon: AuraWeapon = w.weapon(AuraWeapon, data, level)
	var radius: float = weapon.current_radius()
	var damage: float = weapon.current_damage()
	var hits: int = weapon.pulse()
	var expected := 0
	for enemy in enemies:
		var inside: bool = enemy.position.length() <= radius + 10.0
		var taken: float = World.damage_taken(enemy)
		if inside:
			expected += 1
			if not is_equal_approx(taken, damage):
				failures.append("%s: enemy at %s should take %.1f, took %.1f" % [label, enemy.position, damage, taken])
			elif enemy.knockback.dot(enemy.position) <= 0.0:
				failures.append("%s: enemy at %s was not pushed outward" % [label, enemy.position])
		elif taken != 0.0:
			failures.append("%s: enemy at %s is outside the ring but took %.1f" % [label, enemy.position, taken])
	if hits != expected:
		failures.append("%s: expected %d hits, got %d" % [label, expected, hits])
	if expected == 0:
		failures.append("%s: the seeded crowd put nobody in the ring; the test checks nothing" % label)
	w.free_all()
	return hits


func run() -> Array:
	var failures: Array = []
	var data: WeaponData = load("res://data/weapons/bawang.tres")
	if data == null or data.pattern != WeaponData.Pattern.AURA:
		return ["bawang.tres is missing or not an AURA weapon"]
	var built: WeaponBase = WeaponFactory.create(data)
	if not (built is AuraWeapon):
		failures.append("the factory should build an AuraWeapon for AURA data")
	if built != null:
		built.free()

	# Fixed-seed crowd: level 8's bigger ring reaches more of it. Same seed, same result.
	var hits_l1: int = _pulse_crowd(data, 1, failures, "L1")
	var hits_l8: int = _pulse_crowd(data, 8, failures, "L8")
	if hits_l8 <= hits_l1:
		failures.append("the level 8 ring should reach more of the crowd (%d vs %d)" % [hits_l8, hits_l1])
	if _pulse_crowd(data, 1, failures, "L1 repeat") != hits_l1:
		failures.append("the same seed gave a different number of hits")

	# Radius grows by area_per_level: 65 at L1, 65 * (1 + 0.08 * 7) at L8.
	var w := World.new()
	var weapon: AuraWeapon = w.weapon(AuraWeapon, data, 8)
	if not is_equal_approx(weapon.current_radius(), data.reach * (1.0 + data.area_per_level * 7.0)):
		failures.append("level 8 radius should be %.1f, got %.1f" % [data.reach * (1.0 + data.area_per_level * 7.0), weapon.current_radius()])
	w.free_all()

	# Pulse timing: one pulse at once, then one every tick_interval (2 pulses in 59 frames).
	w = World.new()
	var target: Enemy = w.spawn(World.dummy(10.0), Vector2(20.0, 0.0))
	weapon = w.weapon(AuraWeapon, data, 1)
	for frame in 59:
		weapon._physics_process(World.STEP)
	var pulses: float = World.damage_taken(target) / weapon.current_damage()
	if not is_equal_approx(pulses, 2.0):
		failures.append("expected 2 pulses in just under a second, counted %.2f" % pulses)
	w.free_all()

	return failures
