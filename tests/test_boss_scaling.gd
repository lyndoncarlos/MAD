extends RefCounted
## Boss HP scaling (KAN-82): follows build DPS to a power, within limits, and leaves the shared
## data alone.

const World := preload("res://tests/weapon_test_world.gd")


func _regen_failures() -> Array:
	var hero := Hero.new()
	hero.setup(load("res://data/heroes/tala.tres") as HeroData)
	hero.current_hp = 10.0
	hero.hp_regen = 2.0
	hero.regen_mult = RunDirector.BOSS_REGEN_MULT
	hero.tick_regen(0.5)
	var out: Array = []
	if not is_equal_approx(hero.current_hp, 10.5):
		out.append("2 HP/s regen should be 1 HP/s during a boss fight")
	if RunDirector.boss_spawn_mult(&"manananggal") <= RunDirector.boss_spawn_mult(&"mangkukulam_sisters"):
		out.append("the chapter boss should keep more mobs than the sisters")
	hero.free()
	var curve := load("res://data/spawn_curves/chapter_01.tres") as SpawnCurveData
	if SpawnPlanner.new(curve).plan(2.0, RunDirector.spawn_time(1200.0), {}).is_empty():
		out.append("mobs should keep spawning while the clock holds at 20:00")
	return out


func run() -> Array:
	var failures: Array = _regen_failures()
	# [dps, power, expected multiplier] against a reference DPS of 120
	for case in [[120.0, 1.4, 1.0], [240.0, 1.0, 2.0], [240.0, 2.0, 4.0], [60.0, 1.0, 0.5],
			[10.0, 1.4, BossScaling.MIN_MULT], [0.0, 1.4, BossScaling.MIN_MULT],
			[5000.0, 1.4, BossScaling.MAX_MULT]]:
		if not is_equal_approx(BossScaling.hp_mult(case[0], 120.0, case[1]), case[2]):
			failures.append("dps %d power %.1f should give x%.2f" % [case[0], case[1], case[2]])
	if not is_equal_approx(BossScaling.hp_mult(240.0, 120.0), pow(2.0, BossScaling.DEFAULT_POWER)):
		failures.append("power should default to DEFAULT_POWER")
	if BossScaling.hp_mult(240.0, 120.0) <= BossScaling.hp_mult(180.0, 120.0):
		failures.append("stronger builds should face more HP")
	if BossScaling.hp_mult(600.0, 0.0) != 1.0:
		failures.append("no reference DPS should mean no scaling")

	var w := World.new()
	var data := load("res://data/enemies/white_lady.tres") as BossData
	var boss := w.manager.add_boss(WhiteLady.new(), data, Vector2.ZERO)
	var authored: float = data.max_hp
	boss.scale_hp(2.0)
	if boss.hp != authored * 2.0 or boss.data.max_hp != authored * 2.0 or data.max_hp != authored:
		failures.append("scaling should change this boss only")
	w.free_all()
	return failures
