class_name RunState
extends RefCounted
## Everything that changes during one run: XP, level, kills, owned weapons/passives.
## Pure data and rules (no nodes), so it is easy to unit test.

signal leveled_up(new_level: int)

const MAX_WEAPONS := 6
const MAX_PASSIVES := 6

var level: int = 1
var xp: float = 0.0
var kills: int = 0
## Level-ups earned but not yet chosen (several can queue up from one big pickup).
var pending_level_ups: int = 0
var curve: LevelCurveData
## stat -> bonus that applies without owning any passive (Spirit Awakening).
var base_stats: Dictionary = {}

var _weapons: Dictionary = {}   # id -> level
var _weapon_data: Dictionary = {}  # id -> WeaponData (only for weapons added via set_weapon)
var _passives: Dictionary = {}  # id -> { "data": UpgradeData, "level": int }


func _init(level_curve: LevelCurveData) -> void:
	curve = level_curve


func xp_needed() -> float:
	return curve.xp_to_next(level)


## Adds XP and returns how many levels were gained.
func add_xp(amount: float) -> int:
	xp += amount
	var gained := 0
	while xp >= xp_needed():
		var needed: float = xp_needed()
		xp -= needed
		level += 1
		gained += 1
		pending_level_ups += 1
		leveled_up.emit(level)
	return gained


func weapon_level(id: StringName) -> int:
	return _weapons.get(id, 0)


func set_weapon_level(id: StringName, new_level: int) -> void:
	_weapons[id] = new_level


## Like set_weapon_level, but also remembers the data so estimated_dps() can count it.
func set_weapon(data: WeaponData, new_level: int) -> void:
	_weapons[data.id] = new_level
	_weapon_data[data.id] = data


## Rough total damage per second of owned weapons (those added with set_weapon).
## Drives spawn pressure. Movement and pickup passives do not count: they do not
## make the player kill faster.
func estimated_dps() -> float:
	var total := 0.0
	var damage_mult: float = stat_mult(&"damage_mult")
	var area_mult: float = stat_mult(&"area_mult")
	for id in _weapons:
		if _weapon_data.has(id):
			total += WeaponMath.estimated_dps(_weapon_data[id], _weapons[id], damage_mult, area_mult)
	return total


## Swaps an owned weapon for another in the same slot (an evolution). Keeps the weapon order.
func replace_weapon(old_id: StringName, data: WeaponData, new_level: int) -> void:
	var rebuilt: Dictionary = {}
	for id in _weapons:
		if id == old_id:
			rebuilt[data.id] = new_level
		else:
			rebuilt[id] = _weapons[id]
	if not rebuilt.has(data.id):
		rebuilt[data.id] = new_level
	_weapons = rebuilt
	_weapon_data.erase(old_id)
	_weapon_data[data.id] = data


## The data of an owned weapon (null if it was added without data or is not owned).
func weapon_data(id: StringName) -> WeaponData:
	return _weapon_data.get(id, null)


## How many owned weapons are evolutions.
func evolution_count() -> int:
	var total := 0
	for id in _weapons:
		if _weapon_data.has(id) and (_weapon_data[id] as WeaponData).is_evolution:
			total += 1
	return total


func weapon_count() -> int:
	return _weapons.size()


func passive_level(id: StringName) -> int:
	if not _passives.has(id):
		return 0
	return _passives[id]["level"]


func set_passive(data: UpgradeData, new_level: int) -> void:
	_passives[data.id] = {"data": data, "level": new_level}


## The data of an owned passive (null if not owned).
func passive_data(id: StringName) -> UpgradeData:
	return _passives[id]["data"] if _passives.has(id) else null


func passive_count() -> int:
	return _passives.size()


## Combined multiplier for a stat: 1.0 + sum of (value_per_level * level) over owned passives.
func stat_mult(stat: StringName) -> float:
	return 1.0 + stat_total(stat)


## Plain sum of (value_per_level * level) over owned passives, for flat stats like &"hp_regen".
func stat_total(stat: StringName) -> float:
	var total: float = base_stats.get(stat, 0.0)
	for id in _passives:
		var entry: Dictionary = _passives[id]
		var upgrade: UpgradeData = entry["data"]
		if upgrade.stat == stat:
			total += upgrade.value_per_level * float(entry["level"])
	return total


## One-line-per-item description of the build, for the HUD.
func build_summary() -> String:
	var lines: PackedStringArray = []
	for id in _weapons:
		var weapon: WeaponData = _weapon_data.get(id)
		lines.append("%s %d" % [weapon.display_name if weapon != null else str(id).capitalize(), _weapons[id]])
	for id in _passives:
		lines.append("%s %d" % [(_passives[id]["data"] as UpgradeData).display_name, _passives[id]["level"]])
	return "
".join(lines)
