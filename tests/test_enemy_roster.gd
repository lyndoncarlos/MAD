extends RefCounted
## Chapter 1 roster (KAN-76): Aswang Scout, Red Duwende, Sigbin and Gatui behaviours,
## and when each one joins the run.

const World := preload("res://tests/weapon_test_world.gd")
const STEP := 1.0 / 60.0


func _enemy(id: String) -> EnemyData:
	return load("res://data/enemies/%s.tres" % id) as EnemyData


func _hero(w: RefCounted) -> void:
	var data := HeroData.new()
	data.id = &"test_hero"
	data.max_hp = 100.0
	w.hero.setup(data)


func _shots(w: RefCounted) -> Array[EnemyShot]:
	var result: Array[EnemyShot] = []
	for child in w.manager.get_children():
		if child is EnemyShot and not child.is_queued_for_deletion():
			result.append(child)
	return result


func run() -> Array:
	var failures: Array = []
	for id in ["tiyanak", "aswang_scout", "red_duwende", "sigbin", "gatui"]:
		if _enemy(id) == null:
			failures.append("%s.tres is missing" % id)
	if not failures.is_empty():
		return failures
	var saved_rng: RunRng = Enemy.combat_rng
	var rng := RunRng.new()
	rng.start(1234)
	Enemy.combat_rng = rng

	# Aswang Scout: faster than a Tiyanak, and it sprints.
	var scout: EnemyData = _enemy("aswang_scout")
	if scout.move_speed <= _enemy("tiyanak").move_speed or scout.ability_interval_max <= 0.0 or scout.leap_chance > 0.0:
		failures.append("the Aswang Scout should be fast and sprint (never leap)")

	# Red Duwende: stops at range, throws only after aiming, and the pebble hurts.
	var w := World.new()
	_hero(w)
	var duwende_data: EnemyData = _enemy("red_duwende")
	var duwende: Enemy = w.spawn(duwende_data, Vector2(400.0, 0.0))
	for i in int(12.0 / STEP):
		duwende.step(STEP)
		for shot in _shots(w):
			shot.step(STEP)
	var distance: float = duwende.position.length()
	if distance > duwende_data.ranged_range + 0.1 or distance < duwende_data.ranged_range - 3.0:
		failures.append("the Duwende should hold at %.0f px, stands at %.1f" % [duwende_data.ranged_range, distance])
	if w.hero.current_hp >= 100.0 or w.hero.last_damage_source != &"red_duwende":
		failures.append("a thrown pebble should have hit the standing hero (HP %s)" % w.hero.current_hp)
	w.free_all()

	# A pebble thrown at where the hero was can be dodged.
	w = World.new()
	_hero(w)
	var shot := EnemyShot.new()
	shot.setup(w.hero, Vector2(200.0, 0.0), Vector2.LEFT, duwende_data)
	w.hero.position = Vector2(0.0, 80.0)  # stepped aside
	for i in 200:
		shot.step(STEP)
	if w.hero.current_hp < 100.0 or not shot.is_queued_for_deletion():
		failures.append("a dodged pebble should miss and then disappear")
	shot.free()
	w.free_all()

	# Sigbin: fades (untargetable, unhurt), keeps closing, reappears and leaps.
	w = World.new()
	_hero(w)
	var sigbin_data: EnemyData = _enemy("sigbin")
	var sigbin: Enemy = w.spawn(sigbin_data, Vector2(600.0, 0.0))
	for i in ceili(sigbin_data.fade_interval / STEP) + 1:
		sigbin.step(STEP)
	if not sigbin.is_faded() or sigbin.is_targetable():
		failures.append("the Sigbin should be faded and untargetable after %.0f s" % sigbin_data.fade_interval)
	var hp_before: float = sigbin.hp
	sigbin.take_damage(10.0)
	if sigbin.hp != hp_before:
		failures.append("a faded Sigbin should not take damage")
	var x_before: float = sigbin.position.x
	for i in ceili(sigbin_data.fade_seconds / STEP) + 1:
		sigbin.step(STEP)
	if sigbin.is_faded() or not sigbin.is_targetable() or sigbin.position.x >= x_before:
		failures.append("the Sigbin should reappear, closer than it faded")
	var leapt := false
	for i in 90:
		sigbin.step(STEP)
		leapt = leapt or sigbin.is_charging
	if not leapt:
		failures.append("the Sigbin should leap after reappearing")
	w.free_all()

	# Gatui: blinks (never onto the hero), repeatably for the same seed.
	var gatui_data: EnemyData = _enemy("gatui")
	var landings: Array = []
	for attempt in 2:
		rng.start(99)
		w = World.new()
		_hero(w)
		var gatui: Enemy = w.spawn(gatui_data, Vector2(300.0, 0.0))
		var previous: Vector2 = gatui.position
		var biggest_jump := 0.0
		for i in int(8.0 / STEP):
			gatui.step(STEP)
			var moved: float = gatui.position.distance_to(previous)
			biggest_jump = maxf(biggest_jump, moved)
			if moved > 20.0 and gatui.position.length() < Enemy.BLINK_MIN_HERO_DISTANCE - gatui_data.move_speed * STEP - 0.1:  # it also walks that frame
				failures.append("a blink landed %.0f px from the hero" % gatui.position.length())
			previous = gatui.position
		if biggest_jump < 50.0:
			failures.append("the Gatui should have blinked (largest step %.1f px)" % biggest_jump)
		landings.append(gatui.position)
		w.free_all()
	if not (landings[0] as Vector2).is_equal_approx(landings[1]):
		failures.append("the same seed should blink to the same places")

	# Gatui steals nearby loose Sinag, not shards flying to the hero or far away.
	w = World.new()
	var thief: Enemy = w.spawn(gatui_data, Vector2(500.0, 0.0))
	var near := SinagPickup.new()
	near.value = 3.0
	near.position = thief.position + Vector2(20.0, 0.0)
	var flying := SinagPickup.new()
	flying.value = 5.0
	flying.position = thief.position
	flying.attract()
	var far := SinagPickup.new()
	far.value = 7.0
	far.position = thief.position + Vector2(gatui_data.steal_radius + 10.0, 0.0)
	var taken: float = SinagThief.steal(thief, [near, flying, far])
	if not is_equal_approx(taken, 3.0) or not is_equal_approx(thief.stolen_xp, 3.0):
		failures.append("the Gatui should take only the loose nearby shard (took %s)" % taken)
	if not near.is_queued_for_deletion() or flying.is_queued_for_deletion() or far.is_queued_for_deletion():
		failures.append("only the stolen shard should be removed")
	if w.manager.thieves().size() != 1:
		failures.append("the manager should list the Gatui as a thief")
	near.free()
	flying.free()
	far.free()
	w.free_all()

	# A Gatui holding 300 Sinag flees, stops stealing, and escapes without counting as a kill.
	w = World.new()
	_hero(w)
	var runner: Enemy = w.spawn(gatui_data, Vector2(200.0, 0.0))
	var events: Array = []
	w.manager.enemy_escaped.connect(func(e: Enemy) -> void: events.append(e.stolen_xp))
	w.manager.enemy_died.connect(func(_e: Enemy) -> void: events.append("died"))
	runner.stolen_xp = gatui_data.flee_loot - 1.0
	if runner.is_fleeing():
		failures.append("a Gatui below the threshold should not flee")
	runner.stolen_xp = gatui_data.flee_loot
	var shard := SinagPickup.new()
	shard.value = 5.0
	shard.position = runner.position
	if SinagThief.steal(runner, [shard]) != 0.0:
		failures.append("a fleeing Gatui should not stop to steal more")
	shard.free()
	var start_distance: float = runner.position.length()
	runner.step(1.0)
	if runner.position.length() <= start_distance:
		failures.append("a fleeing Gatui should run away from the hero")
	for i in 1000:
		runner.step(STEP)
	if events != [gatui_data.flee_loot] or w.manager.alive_count() != 0:
		failures.append("the Gatui should escape once, with its loot and no kill; got %s" % str(events))
	w.free_all()

	# A leaping Sigbin takes only part of the damage.
	w = World.new()
	_hero(w)
	var jumper: Enemy = w.spawn(sigbin_data, Vector2(600.0, 0.0))
	jumper._start_ability(true)
	for i in 120:
		jumper.step(STEP)
		if jumper.is_charging:
			break
	var full: float = jumper.hp
	jumper.take_damage(20.0)
	if not is_equal_approx(full - jumper.hp, 20.0 * sigbin_data.leap_damage_taken_mult):
		failures.append("a leaping Sigbin should take %.0f of 20 damage, took %.1f" % [20.0 * sigbin_data.leap_damage_taken_mult, full - jumper.hp])
	w.free_all()

	# Late game: nothing changes before minute 8; tripled HP and harder hits by 20:00, more per evolution.
	var late: SpawnCurveData = load("res://data/spawn_curves/chapter_01.tres")
	if not is_equal_approx(late.enemy_hp_mult(8.0), 1.0) or not is_equal_approx(late.enemy_damage_mult(5.0), 1.0):
		failures.append("enemies should not be scaled before minute 8")
	if not is_equal_approx(late.enemy_hp_mult(20.0), 3.0) or not is_equal_approx(late.enemy_damage_mult(20.0), 1.5):
		failures.append("at 20:00 enemies should have 3x HP and 1.5x damage")
	if not is_equal_approx(late.enemy_hp_mult(14.0, 2), 2.0 * 1.3):
		failures.append("minute 14 with 2 evolutions should be 2.6x HP, got %s" % late.enemy_hp_mult(14.0, 2))
	w = World.new()
	_hero(w)
	w.manager.spawn_hp_mult = 3.0
	var tough: Enemy = w.spawn(_enemy("tiyanak"), Vector2(600.0, 0.0))
	var alpha: Enemy = w.spawn(_enemy("tiyanak_alpha"), Vector2(-600.0, 0.0))
	if not is_equal_approx(tough.hp, _enemy("tiyanak").max_hp * 3.0) or not is_equal_approx(alpha.hp, _enemy("tiyanak_alpha").max_hp):
		failures.append("late scaling should apply to regular enemies and leave elites alone")
	w.free_all()

	# Arrival times in the chapter 1 curve.
	var curve: SpawnCurveData = load("res://data/spawn_curves/chapter_01.tres")
	var arrivals: Dictionary = {}
	for wave in curve.waves:
		arrivals[wave.enemy_id] = minf(arrivals.get(wave.enemy_id, 999.0), wave.start_minute)
	var expected := {&"tiyanak": 0.0, &"aswang_scout": 2.0, &"red_duwende": 4.0, &"sigbin": 8.0, &"gatui": 12.0}
	for id in expected:
		if not arrivals.has(id) or not is_equal_approx(arrivals[id], expected[id]):
			failures.append("%s should join at minute %s, got %s" % [id, expected[id], arrivals.get(id, "never")])

	Enemy.combat_rng = saved_rng
	return failures
