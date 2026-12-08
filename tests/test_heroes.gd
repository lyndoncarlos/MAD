extends RefCounted
## The three heroes (KAN-69 to 71): shipped data and what each trait does.

const World := preload("res://tests/weapon_test_world.gd")


func _hero_data(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id) as HeroData


func run() -> Array:
	var failures: Array = []
	var expected := {
		"tala": [&"spirit_staff", HeroData.Trait.SPIRIT_SUMMON],
		"datu_kidlat": [&"kampilan", HeroData.Trait.LIGHTNING],
		"hassan": [&"shadow_kris", HeroData.Trait.SHADOW_STEP],
	}
	for id in expected:
		var data: HeroData = _hero_data(id)
		if data == null:
			failures.append("%s.tres is missing" % id)
		elif data.starting_weapon_id != expected[id][0] or data.hero_trait != expected[id][1]:
			failures.append("%s has the wrong starting weapon or trait" % id)
	if not failures.is_empty():
		return failures

	# Tala: the spirit shoots the nearest enemy in range, harder at higher level.
	var w := World.new()
	w.hero.setup(_hero_data("tala"))
	var target: Enemy = w.spawn(World.dummy(10.0), Vector2(150.0, 0.0))
	var wisp := SpiritWisp.new()
	wisp.setup(w.hero, w.run_state)
	w.hero.add_child(wisp)
	if wisp.step(World.STEP) == null:
		failures.append("the spirit should shoot an enemy in range")
	w.simulate(1.0)
	if not is_equal_approx(World.damage_taken(target), _hero_data("tala").trait_damage_at(1)):
		failures.append("the spirit's shot should deal %.1f, dealt %.1f" % [_hero_data("tala").trait_damage_at(1), World.damage_taken(target)])
	if _hero_data("tala").trait_damage_at(11) <= _hero_data("tala").trait_damage_at(1):
		failures.append("trait damage should grow with level")
	w.free_all()

	# Datu Kidlat: one strike hits the nearest and jumps to `trait_chain` more, once each.
	w = World.new()
	var datu: HeroData = _hero_data("datu_kidlat")
	w.hero.setup(datu)
	var line: Array[Enemy] = []
	for i in 7:
		line.append(w.spawn(World.dummy(10.0), Vector2(80.0 + 60.0 * float(i), 0.0)))
	var kidlat := KidlatStrike.new()
	kidlat.setup(w.hero, w.run_state)
	w.hero.add_child(kidlat)
	var hits: int = kidlat.strike()
	if hits != datu.trait_chain + 1:
		failures.append("a strike should hit %d enemies, hit %d" % [datu.trait_chain + 1, hits])
	for i in line.size():
		var want: float = datu.trait_damage_at(1) if i <= datu.trait_chain else 0.0
		if not is_equal_approx(World.damage_taken(line[i]), want):
			failures.append("enemy %d should take %.1f from the strike" % [i, want])
	w.free_all()

	# Hassan: getting hurt starts a shadow step (no damage, then it ends and has a cooldown).
	var hassan: HeroData = _hero_data("hassan")
	var hero := Hero.new()
	hero.setup(hassan)
	hero.take_damage(10.0)
	if not hero.is_shadow_stepping():
		failures.append("Hassan should shadow step when hurt")
	var hp: float = hero.current_hp
	if hero._invulnerable_left < hassan.trait_duration:
		failures.append("the shadow step should protect for its whole duration, not just the usual hit window")
	hero.take_damage(10.0)
	if hero.current_hp != hp:
		failures.append("a shadow stepping hero should not take damage")
	hero.tick_trait(hassan.trait_duration + 0.01)
	if hero.is_shadow_stepping():
		failures.append("the shadow step should end after %.1f s" % hassan.trait_duration)
	hero._invulnerable_left = 0.0
	hero.take_damage(10.0)
	if hero.is_shadow_stepping():
		failures.append("the shadow step should not retrigger during its cooldown")
	hero.tick_trait(hassan.trait_cooldown)
	hero._invulnerable_left = 0.0
	hero.take_damage(10.0)
	if not hero.is_shadow_stepping():
		failures.append("the shadow step should be ready again after its cooldown")
	hero.free()

	return failures
