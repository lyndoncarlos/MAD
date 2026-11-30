extends RefCounted
## Sulo (ZONE_TRAIL): no fire while standing still, spacing and cooldown between patches,
## burn ticks over a patch's life on a fixed-seed crowd.

const World := preload("res://tests/weapon_test_world.gd")
const SEED := 31337


func run() -> Array:
	var failures: Array = []
	var data: WeaponData = load("res://data/weapons/sulo.tres")
	if data == null or data.pattern != WeaponData.Pattern.ZONE_TRAIL:
		return ["sulo.tres is missing or not a ZONE_TRAIL weapon"]
	var built: WeaponBase = WeaponFactory.create(data)
	if not (built is TrailWeapon):
		failures.append("the factory should build a TrailWeapon for ZONE_TRAIL data")
	if built != null:
		built.free()

	# Standing still: one patch where the hero stands, then nothing.
	var w := World.new()
	var weapon: TrailWeapon = w.weapon(TrailWeapon, data, 1)
	for frame in 120:
		weapon._physics_process(World.STEP)
	if w.zones().size() != 1:
		failures.append("standing still should leave exactly 1 patch, left %d" % w.zones().size())
	w.free_all()

	# Walking: consecutive patches are at least trail_spacing apart and cooldown apart in time.
	w = World.new()
	weapon = w.weapon(TrailWeapon, data, 1)
	var drop_frames: Array[int] = []
	var seen := 0
	for frame in 180:
		w.hero.position.x += 3.0  # 180 px/s
		weapon._physics_process(World.STEP)
		var now: int = w.zones().size()
		if now > seen:
			drop_frames.append(frame)
			seen = now
	var patches: Array[DamageZone] = w.zones()
	if patches.size() < 4:
		failures.append("walking 3 s should leave several patches, left %d" % patches.size())
	for i in range(1, patches.size()):
		var gap: float = patches[i].position.distance_to(patches[i - 1].position)
		if gap < data.trail_spacing - 0.01:
			failures.append("patches %d and %d are only %.1f px apart (spacing %.0f)" % [i - 1, i, gap, data.trail_spacing])
		var frames_apart: int = drop_frames[i] - drop_frames[i - 1]
		if float(frames_apart) * World.STEP < data.cooldown - 0.001:
			failures.append("patches %d and %d were dropped %d frames apart, under the cooldown" % [i - 1, i, frames_apart])
	w.free_all()

	# One patch on a fixed-seed crowd: it burns everything inside on every tick of its life.
	w = World.new()
	var enemies: Array[Enemy] = []
	for pos in World.seeded_positions(SEED, 60, 50.0):
		enemies.append(w.spawn(World.dummy(10.0), pos))
	weapon = w.weapon(TrailWeapon, data, 1)
	var patch: DamageZone = weapon.drop(Vector2.ZERO)
	var damage: float = weapon.current_damage()
	var radius: float = data.reach * weapon.current_area()
	var ticks := 0
	var steps := 0
	while not patch.is_queued_for_deletion() and steps < 1000:
		if patch.step(World.STEP) > 0:
			ticks += 1
		steps += 1
	# Life 2.5 s, a tick at once and then every 0.4 s: 0, 0.4, ... 2.4 = 7 ticks.
	if ticks != 7:
		failures.append("a patch should burn 7 times over 2.5 s, burned %d" % ticks)
	var inside := 0
	for enemy in enemies:
		var taken: float = World.damage_taken(enemy)
		if enemy.position.length() <= radius + 10.0:
			inside += 1
			if not is_equal_approx(taken, damage * float(ticks)):
				failures.append("enemy at %s should take %.1f, took %.1f" % [enemy.position, damage * float(ticks), taken])
		elif taken != 0.0:
			failures.append("enemy at %s is outside the patch but took %.1f" % [enemy.position, taken])
	if inside == 0:
		failures.append("the seeded crowd put nobody in the patch; the test checks nothing")
	w.free_all()

	return failures
