extends RefCounted
## Evolutions (KAN-75): shipped recipes, when a chest offers them, slot replacement, keeping
## evolved weapons out of level-ups, and Kampilan ng Kidlat's chain lightning on a fixed-seed crowd.

const World := preload("res://tests/weapon_test_world.gd")
const SEED := 6060

## base weapon -> [passive, evolution]
const RECIPES := {
	&"insenso": [&"passive_sampaguita", &"usok_ng_ninuno"],
	&"spirit_staff": [&"passive_agimat", &"tungkod_ng_babaylan"],
	&"kampilan": [&"passive_salakot", &"kampilan_ng_kidlat"],
}


func _weapon(id: StringName) -> WeaponData:
	return load("res://data/weapons/%s.tres" % str(id)) as WeaponData


func _passive(id: StringName) -> UpgradeData:
	return load("res://data/upgrades/%s.tres" % str(id)) as UpgradeData


func _all_weapons() -> Array:
	var result: Array = []
	var files: PackedStringArray = DirAccess.get_files_at("res://data/weapons")
	files.sort()
	for file_name in files:
		var clean: String = file_name.trim_suffix(".remap")
		if clean.ends_with(".tres"):
			result.append(load("res://data/weapons/%s" % clean))
	return result


func run() -> Array:
	var failures: Array = []
	var all_weapons: Array = _all_weapons()

	# Shipped recipes: each base points at a real evolution that cannot evolve again.
	var evolution_count := 0
	for weapon in all_weapons:
		if (weapon as WeaponData).is_evolution:
			evolution_count += 1
	if evolution_count != 3:
		failures.append("M3 ships 3 evolutions, found %d" % evolution_count)
	for base_id in RECIPES:
		var base: WeaponData = _weapon(base_id)
		var passive_id: StringName = RECIPES[base_id][0]
		var evolved_id: StringName = RECIPES[base_id][1]
		if base.evolves_with_passive_id != passive_id or base.evolved_weapon_id != evolved_id:
			failures.append("%s should evolve with %s into %s" % [base_id, passive_id, evolved_id])
		var evolved: WeaponData = _weapon(evolved_id)
		if evolved == null or not evolved.is_evolution or evolved.evolved_weapon_id != &"":
			failures.append("%s should be an evolution that does not evolve again" % evolved_id)
		if _passive(passive_id) == null:
			failures.append("recipe passive %s is missing" % passive_id)

	# When it is offered: max level AND the passive. Not before, not without the passive.
	var kampilan: WeaponData = _weapon(&"kampilan")
	var salakot: UpgradeData = _passive(&"passive_salakot")
	var state := RunState.new(LevelCurveData.new())
	state.set_weapon(kampilan, 7)
	state.set_passive(salakot, 1)
	if not Evolutions.options(state, all_weapons).is_empty():
		failures.append("a level 7 Kampilan should not evolve yet")
	state = RunState.new(LevelCurveData.new())
	state.set_weapon(kampilan, 8)
	if not Evolutions.options(state, all_weapons).is_empty():
		failures.append("a max Kampilan without Salakot should not evolve")
	state.set_passive(salakot, 1)
	var offers: Array[Dictionary] = Evolutions.options(state, all_weapons)
	if offers.size() != 1 or offers[0]["id"] != "kampilan_ng_kidlat" or offers[0]["replaces"] != "kampilan":
		failures.append("max Kampilan + Salakot should offer exactly Kampilan ng Kidlat, got %s" % str(offers))

	# Chest: the evolution comes first, the rest are normal options, 3 in total, no repeats.
	var rng := RunRng.new()
	rng.start(SEED)
	var pool: Array = []
	for weapon in all_weapons:
		if not (weapon as WeaponData).is_evolution:
			pool.append(weapon)
	var passives: Array = [salakot, _passive(&"passive_banig")]
	var chest: Array[Dictionary] = LevelUpPool.build_chest_options(state, all_weapons, pool, passives, rng, 3)
	if chest.size() != 3 or chest[0]["kind"] != "evolution":
		failures.append("the chest should lead with the evolution and offer 3 options, got %s" % str(chest))
	var seen: Dictionary = {}
	for option in chest:
		if seen.has(option["id"]):
			failures.append("the chest offered %s twice" % option["id"])
		seen[option["id"]] = true

	# Level-ups never offer evolved weapons, even when passed the full list (many seeds).
	var fresh := RunState.new(LevelCurveData.new())
	for s in 40:
		rng.start(SEED + s)
		for option in LevelUpPool.build_options(fresh, all_weapons, [], rng, 3):
			var data: WeaponData = _weapon(StringName(option["id"])) if option["kind"] == "weapon" else null
			if data != null and data.is_evolution:
				failures.append("seed %d: a level-up offered the evolution %s" % [SEED + s, option["id"]])

	# Evolving replaces the weapon in the same slot; the slot count does not change.
	state.set_weapon(_weapon(&"spirit_staff"), 3)
	var slots_before: int = state.weapon_count()
	state.replace_weapon(&"kampilan", _weapon(&"kampilan_ng_kidlat"), 1)
	if state.weapon_count() != slots_before or state.weapon_level(&"kampilan") != 0 or state.weapon_level(&"kampilan_ng_kidlat") != 1:
		failures.append("evolving should swap Kampilan for Kampilan ng Kidlat in the same slot")
	if not Evolutions.options(state, all_weapons).is_empty():
		failures.append("an evolved weapon should not be offered again")

	# Kampilan ng Kidlat: blade hits chain lightning to nearby enemies, once each, nearest first.
	var kidlat: WeaponData = _weapon(&"kampilan_ng_kidlat")
	var w := World.new()
	var victim: Enemy = w.spawn(World.dummy(10.0), Vector2(60.0, 0.0))  # in the forward sweep
	# Neighbours outside both sweeps (forward and back cover +/-80 degrees around the x axis),
	# at seeded distances from the victim; the farthest is beyond chain range.
	var seeded := RunRng.new()
	seeded.start(SEED)
	var near_a: Enemy = w.spawn(World.dummy(10.0), Vector2(60.0, -125.0 + seeded.float_range(-2.0, 2.0)))
	var near_b: Enemy = w.spawn(World.dummy(10.0), Vector2(60.0, -135.0 + seeded.float_range(-2.0, 2.0)))
	var far: Enemy = w.spawn(World.dummy(10.0), Vector2(60.0, -60.0 - kidlat.chain_range - 120.0))
	# Make sure the neighbours really are outside the blade's wedges.
	var arc: ArcWeapon = w.weapon(ArcWeapon, kidlat, 1)
	var direct: int = arc.attack(Vector2.RIGHT)
	var hit_damage: float = arc.current_damage()
	var chain_damage: float = hit_damage * kidlat.chain_damage_mult
	if direct != 1 or not is_equal_approx(World.damage_taken(victim), hit_damage):
		failures.append("only the victim should be hit by the blade (direct hits %d)" % direct)
	for neighbour in [near_a, near_b]:
		var inside: bool = neighbour.position.distance_to(victim.position) <= kidlat.chain_range + 10.0
		var taken: float = World.damage_taken(neighbour)
		if inside and not is_equal_approx(taken, chain_damage):
			failures.append("a neighbour %.0f px away should take %.1f lightning, took %.1f" % [neighbour.position.distance_to(victim.position), chain_damage, taken])
	if World.damage_taken(far) != 0.0:
		failures.append("an enemy beyond chain range was struck")
	if arc.last_chain_hits > kidlat.chain_count:
		failures.append("one struck enemy chained to %d targets, limit is %d" % [arc.last_chain_hits, kidlat.chain_count])
	w.free_all()

	# Fixed-seed crowd: every enemy takes at most one blade hit and one lightning hit per attack.
	w = World.new()
	var crowd: Array[Enemy] = []
	for pos in World.seeded_positions(SEED, 90, 220.0):
		crowd.append(w.spawn(World.dummy(10.0), pos))
	arc = w.weapon(ArcWeapon, kidlat, 1)
	direct = arc.attack(Vector2.RIGHT)
	hit_damage = arc.current_damage()
	chain_damage = hit_damage * kidlat.chain_damage_mult
	var struck := 0
	for enemy in crowd:
		var taken: float = World.damage_taken(enemy)
		if taken == 0.0:
			continue
		struck += 1
		if not (is_equal_approx(taken, hit_damage) or is_equal_approx(taken, chain_damage)):
			failures.append("enemy at %s took %.1f: should be one blade hit (%.1f) or one bolt (%.1f)" % [enemy.position, taken, hit_damage, chain_damage])
	if struck != direct + arc.last_chain_hits:
		failures.append("struck %d enemies, expected %d blade + %d lightning" % [struck, direct, arc.last_chain_hits])
	if arc.last_chain_hits == 0 or arc.last_chain_hits > direct * kidlat.chain_count:
		failures.append("chain hits %d should be between 1 and %d" % [arc.last_chain_hits, direct * kidlat.chain_count])
	w.free_all()

	# Usok ng Ninuno drops 3 clouds; Tungkod ng Babaylan fires 4 piercing bolts.
	w = World.new()
	var usok: ZoneWeapon = w.weapon(ZoneWeapon, _weapon(&"usok_ng_ninuno"), 1)
	if usok.drop_clouds(Vector2(100.0, 0.0)).size() != 3:
		failures.append("Usok ng Ninuno should drop 3 clouds")
	var tungkod: ProjectileWeapon = w.weapon(ProjectileWeapon, _weapon(&"tungkod_ng_babaylan"), 1)
	tungkod._fire_volley(Vector2.RIGHT)
	if w.shots().size() != 4:
		failures.append("Tungkod ng Babaylan should fire 4 bolts, fired %d" % w.shots().size())
	w.free_all()

	return failures
