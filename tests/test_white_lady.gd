extends RefCounted
## White Lady of Balete (KAN-78): kneeling, the three attacks and the boss rules.

const World := preload("res://tests/weapon_test_world.gd")


func _spawn(w: World, where: Vector2) -> WhiteLady:
	var data := load("res://data/enemies/white_lady.tres") as BossData
	var hero_data := load("res://data/heroes/tala.tres") as HeroData
	w.hero.setup(hero_data)
	var boss := w.manager.add_boss(WhiteLady.new(), data, where) as WhiteLady
	w.refresh_grid()
	return boss


## Runs the boss until its current attack is over.
func _finish(boss: WhiteLady) -> void:
	for i in 600:
		boss.step(World.STEP)
		if boss.phase == WhiteLady.Phase.REST:
			return


func run() -> Array:
	var failures: Array = []
	var combat_rng: RunRng = Enemy.combat_rng
	var rng := RunRng.new()
	rng.start(78)
	Enemy.combat_rng = rng

	var director := RunDirector.new()
	if director.take_due_boss(599.0) != &"" or director.take_due_boss(600.0) != &"white_lady" or director.take_due_boss(700.0) != &"":
		failures.append("the boss should be due exactly once, at 10:00")

	# Kneels at the kneel share, even from one huge hit, and then cannot be hurt.
	var w := World.new()
	var boss := _spawn(w, Vector2(200.0, 0.0))
	var knelt: Array = []
	boss.knelt.connect(func(who: BossEnemy) -> void: knelt.append(who))
	boss.take_damage(999999.0)
	boss.take_damage(999999.0)
	if knelt.size() != 1 or boss.is_dying or boss.is_targetable():
		failures.append("a huge hit should make her kneel once, not die, and be untargetable")
	if not is_equal_approx(boss.hp_share(), boss.boss_data().kneel_hp_share):
		failures.append("HP should stop at the kneel share")
	var hp: float = w.hero.current_hp
	w.hero.position = boss.position
	boss.step(1.0)
	if w.hero.current_hp != hp:
		failures.append("a kneeling boss should be harmless")
	w.manager.remove(boss)
	if w.manager.alive_count() != 0:
		failures.append("removing the boss should leave nothing alive")
	w.free_all()

	# Wail: hurts outside the gap, not inside it.
	for safe in [false, true]:
		w = World.new()
		boss = _spawn(w, Vector2.ZERO)
		w.hero.position = Vector2(150.0, 0.0)
		boss.begin(WhiteLady.Attack.WAIL)
		if boss.in_gap(w.hero.position):
			failures.append("the gap should not open on the hero")
		if safe:
			w.hero.position = Vector2.RIGHT.rotated(boss.gap_angle) * 150.0
		hp = w.hero.current_hp
		_finish(boss)
		if (w.hero.current_hp == hp) != safe:
			failures.append("wail: hero in gap = %s, lost %.1f HP" % [safe, hp - w.hero.current_hp])
		w.free_all()

	# Petals: hurt if the hero stays, not if the hero leaves.
	for leaves in [false, true]:
		w = World.new()
		boss = _spawn(w, Vector2(300.0, 0.0))
		boss.begin(WhiteLady.Attack.PETALS)
		if leaves:
			w.hero.position = Vector2(-600.0, 0.0)
		hp = w.hero.current_hp
		_finish(boss)
		if (w.hero.current_hp == hp) != leaves:
			failures.append("petals: hero left = %s, lost %.1f HP" % [leaves, hp - w.hero.current_hp])
		w.free_all()

	# Vanish: untargetable, reappears ahead and lunges; sidestepping dodges it.
	for dodges in [false, true]:
		w = World.new()
		boss = _spawn(w, Vector2(-200.0, 0.0))
		w.hero.velocity = Vector2(180.0, 0.0)
		boss.begin(WhiteLady.Attack.VANISH)
		if boss.is_targetable():
			failures.append("a vanished boss should be untargetable")
		boss.step(boss.boss_data().vanish_seconds + 0.01)
		if not boss.is_targetable() or boss.position.x <= 0.0:
			failures.append("she should reappear ahead of the hero's path")
		if dodges:
			w.hero.position = Vector2(0.0, 200.0)
		hp = w.hero.current_hp
		_finish(boss)
		if (w.hero.current_hp == hp) != dodges:
			failures.append("lunge: dodged = %s, lost %.1f HP" % [dodges, hp - w.hero.current_hp])
		w.free_all()

	# Far behind, she is moved closer but not healed.
	w = World.new()
	boss = _spawn(w, Vector2(5000.0, 0.0))
	boss.take_damage(100.0)
	w.manager.recycle_picker = func(_data: EnemyData) -> Vector2: return Vector2(300.0, 0.0)
	w.manager._recycle_far()
	if boss.position != Vector2(300.0, 0.0) or boss.hp != boss.data.max_hp - 100.0:
		failures.append("recycling should move the boss and keep its HP")
	w.free_all()

	# Banished: she gets up with x3 stats, the shared data is untouched, and she can die.
	w = World.new()
	boss = _spawn(w, Vector2(200.0, 0.0))
	var base := boss.boss_data()
	boss.take_damage(999999.0)
	boss.enrage()
	var raised: bool = is_equal_approx(boss.hp, base.max_hp * base.kneel_hp_share * 3.0) and boss.data.max_hp == base.max_hp
	if boss.is_kneeling() or not raised or boss.data.move_speed != base.move_speed * 3.0 \
			or boss.boss_data().wail_damage != base.wail_damage * 3.0:
		failures.append("enraging should triple her remaining HP, speed and damage")
	if (load("res://data/enemies/white_lady.tres") as BossData).max_hp != base.max_hp:
		failures.append("enraging must not change the shared data")
	var deaths: Array = []
	w.manager.enemy_died.connect(func(who: Enemy) -> void: deaths.append(who))
	boss.take_damage(999999.0)
	if deaths.size() != 1 or w.manager.alive_count() != 0:
		failures.append("an enraged boss should die and be reported once")
	w.free_all()

	# Spared: nearby rank and file vanish; far ones and elites stay.
	w = World.new()
	boss = _spawn(w, Vector2(100.0, 0.0))
	var mob := load("res://data/enemies/tiyanak.tres") as EnemyData
	w.manager.spawn(mob, Vector2(200.0, 0.0))
	w.manager.spawn(mob, Vector2(900.0, 0.0))
	if w.manager.clear_around(Vector2.ZERO, boss.boss_data().spare_clear_radius) != 1 or w.manager.alive_count() != 2:
		failures.append("sparing should clear only nearby non-elite enemies")
	w.free_all()

	Enemy.combat_rng = combat_rng
	return failures
