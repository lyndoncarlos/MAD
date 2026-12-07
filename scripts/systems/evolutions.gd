class_name Evolutions
extends RefCounted
## Evolution rules. A weapon evolves when it is at its max level and the hero owns the passive
## named in its recipe (any level). Ready evolutions are offered by elite chests; choosing one
## replaces the weapon in the same slot. Evolved weapons (is_evolution) never appear in normal
## level-ups.


## Weapons the build could evolve into right now, as level-up options (kind "evolution").
## `all_weapons` is every WeaponData (evolved ones included), looked up by id.
static func options(run_state: RunState, all_weapons: Array) -> Array[Dictionary]:
	var by_id: Dictionary = {}
	for item in all_weapons:
		var data := item as WeaponData
		if data != null:
			by_id[data.id] = data
	var result: Array[Dictionary] = []
	for item in all_weapons:
		var base := item as WeaponData
		if base == null or not is_ready(run_state, base):
			continue
		var evolved: WeaponData = by_id.get(base.evolved_weapon_id, null)
		if evolved == null or evolved == base:
			continue
		var passive: UpgradeData = run_state.passive_data(base.evolves_with_passive_id)
		var passive_name: String = passive.display_name if passive != null else str(base.evolves_with_passive_id)
		result.append({
			"kind": "evolution",
			"id": str(evolved.id),
			"replaces": str(base.id),
			"level": 1,
			"title": evolved.display_name,
			"subtitle": "Evolution",
			"description": "Replaces %s (%s + %s)" % [base.display_name, base.display_name, passive_name],
		})
	return result


## True if this owned weapon is at max level and its recipe's passive is owned.
static func is_ready(run_state: RunState, base: WeaponData) -> bool:
	if base.is_evolution or base.evolved_weapon_id == &"" or base.evolves_with_passive_id == &"":
		return false
	if run_state.weapon_level(base.id) < base.max_level:
		return false
	return run_state.passive_level(base.evolves_with_passive_id) > 0
