extends RefCounted
## Mother Manananggal (KAN-80): arrival, phases, attacks, salting and the two endings.

const World := preload("res://tests/weapon_test_world.gd")


func _spawn(w: World, where: Vector2) -> Manananggal:
	w.hero.setup(load("res://data/heroes/tala.tres") as HeroData)
	var data := load("res://data/enemies/manananggal.tres") as ManananggalData
	return w.manager.add_boss(Manananggal.new(), data, where) as Manananggal


func _finish(boss: Manananggal) -> void:
	for i in 600:
		boss._fight(World.STEP)
		if boss.phase == Manananggal.Phase.REST:
			return


func run() -> Array:
	var failures: Array = []

	var director := RunDirector.new()
	if director.take_due_boss(1080.0) != &"manananggal":
		failures.append("the chapter boss should be due at 18:00")

	# Claw, swoop and tongue each hit a hero who stays and miss one who steps aside.
	for kind in [Manananggal.Attack.CLAW, Manananggal.Attack.SWOOP, Manananggal.Attack.TONGUE]:
		for dodges in [false, true]:
			var w := World.new()
			var boss := _spawn(w, Vector2(-120.0, 0.0))
			boss.begin(kind)
			if dodges:
				w.hero.position = Vector2(-120.0, 300.0)
			var hp: float = w.hero.current_hp
			_finish(boss)
			if (w.hero.current_hp == hp) != dodges:
				failures.append("attack %d: dodged = %s, lost %.1f HP" % [kind, dodges, hp - w.hero.current_hp])
			w.free_all()

	# Calling asks for Tiyanak.
	var w := World.new()
	var boss := _spawn(w, Vector2(300.0, 0.0))
	var calls: Array = []
	boss.called.connect(func(points: PackedVector2Array) -> void: calls.append(points.size()))
	boss.begin(Manananggal.Attack.CALL)
	_finish(boss)
	if calls != [4]:
		failures.append("she should call four Tiyanak")

	# Splitting leaves the lower half behind; standing by it grounds her and she takes more.
	boss.take_damage(boss.data.max_hp * 0.4)
	if boss.stage != 2 or boss.phase != Manananggal.Phase.FLEEING or boss.is_targetable():
		failures.append("at 60% HP she should fly off, untargetable, to split")
	var farthest: float = 0.0
	for i in 900:
		boss._fight(World.STEP)
		farthest = maxf(farthest, boss.position.distance_to(w.hero.position))
		if boss.phase == Manananggal.Phase.REST:
			break
	if farthest < 900.0 or boss.position.distance_to(w.hero.position) > 320.0 or not boss.is_targetable():
		failures.append("she should leave the screen and then come back")
	if boss.lower_half.distance_to(w.hero.position) < 700.0 or absf(boss.lower_half.x) > 2048.0 or absf(boss.lower_half.y) > 2048.0:
		failures.append("the lower half should be hidden on the map, away from the hero")
	w.hero.position = boss.lower_half
	boss.position = Vector2(900.0, 0.0)
	for i in int(2.0 / World.STEP):
		boss._update_salting(World.STEP)
	if boss.aggression() <= 1.0:
		failures.append("she should be more aggressive while being salted")
	var filled: float = boss.salt_progress
	w.hero.position = boss.lower_half + Vector2(500.0, 0.0)
	boss._update_salting(1.0)
	if not is_equal_approx(boss.salt_progress, filled - 0.5):
		failures.append("leaving should drain the salting gradually, not reset it")
	if boss.aggression() != 1.0:
		failures.append("she should calm down once the hero leaves the lower half")
	w.hero.position = boss.lower_half
	boss.salt_progress = 0.0
	for i in int(3.5 / World.STEP):
		boss._update_salting(World.STEP)
	if boss.phase == Manananggal.Phase.STUNNED:
		failures.append("salting should take four seconds")
	for i in int(0.6 / World.STEP):
		boss._update_salting(World.STEP)
	if boss.phase != Manananggal.Phase.STUNNED:
		failures.append("four seconds by the lower half should salt it")
	var before: float = boss.hp
	boss.take_damage(100.0)
	if not is_equal_approx(before - boss.hp, 150.0):
		failures.append("a salted boss should take 50% more")
	w.free_all()

	# Fewer than two fragments: no kneeling, she dies at 0.
	w = World.new()
	boss = _spawn(w, Vector2(300.0, 0.0))
	boss.can_kneel = false
	boss.take_damage(999999.0)
	if not boss.is_dying or boss.is_kneeling():
		failures.append("without fragments she should fight down to 0")
	w.free_all()

	# With them she kneels, and ending her raises x2 remaining HP in the last stage.
	w = World.new()
	boss = _spawn(w, Vector2(300.0, 0.0))
	boss.take_damage(999999.0)
	if not boss.is_kneeling() or boss.stage != 3:
		failures.append("with fragments she should kneel at 15%")
	boss.enrage()
	if not is_equal_approx(boss.hp, boss.data.max_hp * 0.3) or boss.info().swoop_damage != 46.0:
		failures.append("ending her should double remaining HP and damage")
	w.free_all()
	return failures
