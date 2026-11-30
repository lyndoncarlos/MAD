extends RefCounted
## Shadow Kris (fast piercing daggers): pierce limit, short range, extra dagger, fixed-seed line.

const World := preload("res://tests/weapon_test_world.gd")
const SEED := 2024


## Enemies along the +x axis with seeded gaps, starting at `start_x`.
static func _line(w: RefCounted, count: int, start_x: float) -> Array[Enemy]:
	var rng := RunRng.new()
	rng.start(SEED)
	var result: Array[Enemy] = []
	var x: float = start_x
	for i in count:
		result.append(w.spawn(World.dummy(8.0), Vector2(x, 0.0)))
		x += rng.float_range(30.0, 45.0)
	return result


func run() -> Array:
	var failures: Array = []
	var data: WeaponData = load("res://data/weapons/shadow_kris.tres")
	if data == null or data.pattern != WeaponData.Pattern.PROJECTILE:
		return ["shadow_kris.tres is missing or not a PROJECTILE weapon"]

	# Level 1: one dagger through a seeded line hits exactly 1 + pierce enemies, nearest first.
	var w := World.new()
	var line: Array[Enemy] = _line(w, 6, 60.0)
	var weapon: ProjectileWeapon = w.weapon(ProjectileWeapon, data, 1)
	weapon._fire_volley(Vector2.RIGHT)
	if w.shots().size() != 1:
		failures.append("level 1 should throw 1 dagger, threw %d" % w.shots().size())
	w.simulate(1.0)
	var damage: float = weapon.current_damage()
	for i in line.size():
		var taken: float = World.damage_taken(line[i])
		var should_hit: bool = i <= data.pierce
		if should_hit and not is_equal_approx(taken, damage):
			failures.append("enemy %d should take %.1f, took %.1f" % [i, damage, taken])
		if not should_hit and taken != 0.0:
			failures.append("enemy %d is past the pierce limit but took %.1f" % [i, taken])
	if w.shots().size() != 0:
		failures.append("the dagger should be gone after using up its pierce")
	w.free_all()

	# Short range: nothing past speed * duration is reached.
	var max_range: float = data.projectile_speed * data.duration
	w = World.new()
	var far: Enemy = w.spawn(World.dummy(8.0), Vector2(max_range + 40.0, 0.0))
	weapon = w.weapon(ProjectileWeapon, data, 1)
	weapon._fire_volley(Vector2.RIGHT)
	w.simulate(1.0)
	if World.damage_taken(far) != 0.0:
		failures.append("an enemy beyond the dagger's range (%.0f px) was hit" % max_range)
	w.free_all()

	# Level 4 adds a second dagger, fanned.
	w = World.new()
	weapon = w.weapon(ProjectileWeapon, data, 4)
	weapon._fire_volley(Vector2.RIGHT)
	if w.shots().size() != 2:
		failures.append("level 4 should throw 2 daggers, threw %d" % w.shots().size())
	w.free_all()

	return failures
