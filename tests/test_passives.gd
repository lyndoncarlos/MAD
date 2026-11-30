extends RefCounted
## The six MVP passives (KAN-74): shipped data, stat sums, armour with its cap, regen,
## weapon area, spawn-pressure DPS, and level-up text.

const World := preload("res://tests/weapon_test_world.gd")

const SHIPPED := {
	&"passive_agimat": &"damage_mult",
	&"passive_bakya": &"move_speed_mult",
	&"passive_sampaguita": &"pickup_radius_mult",
	&"passive_salakot": &"damage_taken_mult",
	&"passive_banig": &"hp_regen",
	&"passive_habing_inabel": &"area_mult",
}


func _load(id: StringName) -> UpgradeData:
	return load("res://data/upgrades/%s.tres" % str(id)) as UpgradeData


func _hero(max_hp: float = 100.0) -> Hero:
	var data := HeroData.new()
	data.id = &"test_hero"
	data.max_hp = max_hp
	var hero := Hero.new()
	hero.setup(data)
	return hero


func run() -> Array:
	var failures: Array = []

	# All six ship, each with the stat it is meant to change.
	for id in SHIPPED:
		var passive: UpgradeData = _load(id)
		if passive == null:
			failures.append("%s.tres is missing" % str(id))
		elif passive.stat != SHIPPED[id]:
			failures.append("%s should change %s, changes %s" % [str(id), str(SHIPPED[id]), str(passive.stat)])
		elif not (passive.stat in UpgradeData.MULT_STATS or passive.stat in UpgradeData.FLAT_STATS):
			failures.append("%s uses a stat the game does not read" % str(id))
	var salakot: UpgradeData = _load(&"passive_salakot")
	var banig: UpgradeData = _load(&"passive_banig")
	var inabel: UpgradeData = _load(&"passive_habing_inabel")
	if salakot == null or banig == null or inabel == null:
		return failures

	# Stat sums: multipliers start at 1.0, flat stats at 0.
	var state := RunState.new(LevelCurveData.new())
	if not is_equal_approx(state.stat_total(&"hp_regen"), 0.0) or not is_equal_approx(state.stat_mult(&"area_mult"), 1.0):
		failures.append("with no passives, hp_regen should be 0 and area_mult 1.0")
	state.set_passive(salakot, 5)
	state.set_passive(banig, 3)
	state.set_passive(inabel, 2)
	if not is_equal_approx(state.stat_mult(&"damage_taken_mult"), 0.6):
		failures.append("Salakot 5 should mean 0.6x damage taken, got %s" % state.stat_mult(&"damage_taken_mult"))
	if not is_equal_approx(state.stat_total(&"hp_regen"), 1.2):
		failures.append("Banig 3 should give 1.2 HP/s, got %s" % state.stat_total(&"hp_regen"))
	if not is_equal_approx(state.stat_mult(&"area_mult"), 1.16):
		failures.append("Habing Inabel 2 should give 1.16x area, got %s" % state.stat_mult(&"area_mult"))

	# Salakot: less damage taken, never below the cap.
	var hero: Hero = _hero()
	hero.damage_taken_mult = 0.6
	hero.take_damage(10.0)
	if not is_equal_approx(hero.current_hp, 94.0):
		failures.append("with 0.6x damage taken, a 10 damage hit should leave 94 HP, left %s" % hero.current_hp)
	hero.free()
	hero = _hero()
	hero.damage_taken_mult = 0.1  # stacked past the cap
	hero.take_damage(10.0)
	var capped: float = 100.0 - 10.0 * Hero.MIN_DAMAGE_TAKEN_MULT
	if not is_equal_approx(hero.current_hp, capped):
		failures.append("armour should be capped at %.1fx damage, HP left %s (expected %s)" % [Hero.MIN_DAMAGE_TAKEN_MULT, hero.current_hp, capped])
	hero.free()

	# Banig: regen heals over time, stops at max HP, and does nothing for the dead.
	hero = _hero()
	hero.take_damage(30.0)
	hero.hp_regen = 2.0
	for i in 60:
		hero.tick_regen(1.0 / 60.0)
	if not is_equal_approx(hero.current_hp, 72.0):
		failures.append("2 HP/s for 1 s should heal 70 -> 72, got %s" % hero.current_hp)
	for i in 6000:
		hero.tick_regen(1.0 / 60.0)
	if hero.current_hp > 100.0:
		failures.append("regen healed past max HP (%s)" % hero.current_hp)
	hero.free()
	# Regen indicator: a "+N" popup once 1 HP has come back, at most once a second, none at full HP.
	hero = _hero()
	hero.take_damage(40.0)
	var popups: Array = []  # lambdas share Arrays, not ints
	hero.regen_shown.connect(func(amount: int) -> void: popups.append(amount))
	hero.hp_regen = 0.4
	for i in 150:  # 2.5 s at 0.4 HP/s = 1 HP
		hero.tick_regen(1.0 / 60.0)
	if popups != [1]:
		failures.append("0.4 HP/s should show one '+1' after 2.5 s, showed %s" % str(popups))
	popups.clear()
	hero.hp_regen = 3.0
	for i in 180:  # 3 s at 3 HP/s: one popup per second
		hero.tick_regen(1.0 / 60.0)
	if popups.size() != 3:
		failures.append("3 HP/s for 3 s should show 3 popups (once a second), showed %s" % str(popups))
	hero.current_hp = hero.data.max_hp
	popups.clear()
	for i in 180:
		hero.tick_regen(1.0 / 60.0)
	if not popups.is_empty():
		failures.append("no regen popups should show at full HP, showed %s" % str(popups))
	hero.free()
	hero = _hero(10.0)
	hero.take_damage(50.0)
	hero.hp_regen = 5.0
	hero.tick_regen(1.0)
	if not hero.is_dead() or hero.current_hp > 0.0:
		failures.append("a dead hero must not regenerate")
	hero.free()

	# Habing Inabel: area weapons grow, others do not.
	var bawang: WeaponData = load("res://data/weapons/bawang.tres")
	var kampilan: WeaponData = load("res://data/weapons/kampilan.tres")
	var staff: WeaponData = load("res://data/weapons/spirit_staff.tres")
	var w := World.new()
	var aura: AuraWeapon = w.weapon(AuraWeapon, bawang, 1)
	var arc: ArcWeapon = w.weapon(ArcWeapon, kampilan, 1)
	var plain_ring: float = aura.current_radius()
	var plain_reach: float = arc.current_reach()
	w.run_state.set_passive(inabel, 5)
	if not is_equal_approx(aura.current_radius(), plain_ring * 1.4):
		failures.append("Habing Inabel 5 should grow the Bawang ring to %.1f, got %.1f" % [plain_ring * 1.4, aura.current_radius()])
	if not is_equal_approx(arc.current_reach(), plain_reach * 1.4):
		failures.append("Habing Inabel 5 should grow the Kampilan reach to %.1f, got %.1f" % [plain_reach * 1.4, arc.current_reach()])
	# A fixed-seed crowd: the bigger ring reaches more of it.
	for pos in World.seeded_positions(5150, 80, 120.0):
		w.spawn(World.dummy(10.0), pos)
	var hits_big: int = aura.pulse()
	w.free_all()
	w = World.new()
	aura = w.weapon(AuraWeapon, bawang, 1)
	for pos in World.seeded_positions(5150, 80, 120.0):
		w.spawn(World.dummy(10.0), pos)
	var hits_plain: int = aura.pulse()
	if hits_big <= hits_plain:
		failures.append("with Habing Inabel the ring should hit more of the same crowd (%d vs %d)" % [hits_big, hits_plain])
	w.free_all()

	# Spawn pressure: area counts for area weapons only; armour and regen never count.
	var dps_state := RunState.new(LevelCurveData.new())
	dps_state.set_weapon(staff, 1)
	dps_state.set_weapon(bawang, 1)
	var before: float = dps_state.estimated_dps()
	dps_state.set_passive(salakot, 5)
	dps_state.set_passive(banig, 5)
	if not is_equal_approx(dps_state.estimated_dps(), before):
		failures.append("armour and regen should not change the dps estimate")
	dps_state.set_passive(inabel, 5)
	var expected: float = WeaponMath.estimated_dps(staff, 1) + WeaponMath.estimated_dps(bawang, 1) * 1.4
	if not is_equal_approx(dps_state.estimated_dps(), expected):
		failures.append("Habing Inabel 5 should raise only Bawang's share: expected %.2f, got %.2f" % [expected, dps_state.estimated_dps()])

	# Level-up text reads naturally for each kind of stat.
	var texts := {
		salakot: "Damage taken -8%",
		banig: "HP regen +0.4/s",
		inabel: "Weapon area +8%",
		_load(&"passive_agimat"): "Damage +10%",
	}
	for passive in texts:
		var text: String = LevelUpPool.passive_effect_text(passive)
		if text != texts[passive]:
			failures.append("%s level-up text should be '%s', got '%s'" % [passive.display_name, texts[passive], text])

	return failures
