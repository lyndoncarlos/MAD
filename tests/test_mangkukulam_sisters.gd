extends RefCounted
## Mangkukulam Sisters (KAN-79): arrival, their three attacks, and the shared fight rules.

const World := preload("res://tests/weapon_test_world.gd")
const IDS: Array = ["mangkukulam_fire", "mangkukulam_shadow", "mangkukulam_poison"]


func _spawn(w: World, id: String, where: Vector2) -> Sister:
	var data := load("res://data/enemies/%s.tres" % id) as SisterData
	return w.manager.add_boss(Sister.new(), data, where) as Sister


func _world() -> World:
	var w := World.new()
	w.hero.setup(load("res://data/heroes/tala.tres") as HeroData)
	return w


func run() -> Array:
	var failures: Array = []

	var director := RunDirector.new()
	if director.take_due_boss(840.0) != &"mangkukulam_sisters" or director.take_due_boss(900.0) != &"":
		failures.append("jumping to 14:00 should give the sisters once, skipping the White Lady")

	# Each attack hurts a hero who stays and misses one who leaves.
	for id in IDS:
		for leaves in [false, true]:
			var w := _world()
			var sister := _spawn(w, id, Vector2(-200.0, 0.0))
			sister.begin()
			if leaves:
				w.hero.position = Vector2(0.0, 600.0)
			var hp: float = w.hero.current_hp
			# Long enough for the windup and for the poison cloud to arrive, if the hero stayed.
			for i in int((6.0 if not leaves else 1.5) / World.STEP):
				sister._fight(World.STEP)
				if w.hero.current_hp < hp:
					break
			if (w.hero.current_hp == hp) != leaves:
				failures.append("%s: hero left = %s, lost %.1f HP" % [id, leaves, hp - w.hero.current_hp])
			w.free_all()

	# Together: 2000 HP each, at most two wind up, kneeling hastens the rest.
	var w := _world()
	var fight := BossEncounter.new(&"mangkukulam_sisters", "Mangkukulam Sisters")
	var sisters: Array[Sister] = []
	for i in IDS.size():
		sisters.append(_spawn(w, IDS[i], Vector2(300.0, 100.0 * i)))
		fight.add(sisters[i])
	var seen := {"all_knelt": 0, "defeated": 0}
	fight.all_knelt.connect(func() -> void: seen["all_knelt"] += 1)
	fight.defeated.connect(func() -> void: seen["defeated"] += 1)
	if sisters.any(func(s: Sister) -> bool: return s.data.max_hp != 2000.0):
		failures.append("each sister should have 2000 HP")
	sisters[0].begin()
	sisters[1].begin()
	if sisters[2].may_attack.call():
		failures.append("a third sister should have to wait")
	sisters[0].take_damage(999999.0)
	if not is_equal_approx(sisters[1].haste, 1.2) or seen["all_knelt"] != 0:
		failures.append("one kneeling should hasten the others and not end the fight")
	sisters[1].take_damage(999999.0)
	sisters[2].take_damage(999999.0)
	if seen["all_knelt"] != 1:
		failures.append("all three kneeling should be reported once")

	# Banished: all rise with x2 remaining HP and damage, and the fight ends when the last dies.
	fight.enrage()
	for s in sisters:
		var base := load("res://data/enemies/%s.tres" % s.data.id) as SisterData
		if not is_equal_approx(s.hp, 600.0) or s.sister_data().attack_damage != base.attack_damage * 2.0:
			failures.append("%s should rise with x2 remaining HP and damage" % s.data.id)
	for i in sisters.size():
		sisters[i].take_damage(999999.0)
		if seen["defeated"] != (1 if i == 2 else 0):
			failures.append("defeat should be reported only after the last sister")
	w.free_all()
	return failures
