class_name Awakenings
extends RefCounted
## Rules for Spirit Awakening upgrades (KAN-85). No nodes and no file work.


static func level_of(save: SaveData, data: AwakeningData) -> int:
	return clampi(int(save.awakenings.get(str(data.id), 0)), 0, data.max_level())


## Cost of the next level, or -1 when the upgrade is maxed.
static func next_price(save: SaveData, data: AwakeningData) -> int:
	var level: int = level_of(save, data)
	return data.prices[level] if level < data.max_level() else -1


## Buys the next level if it exists and can be paid for. Changes nothing otherwise.
static func buy(save: SaveData, data: AwakeningData) -> bool:
	var price: int = next_price(save, data)
	if price < 0 or save.essence < price:
		return false
	save.essence -= price
	save.awakenings[str(data.id)] = level_of(save, data) + 1
	return true


## Essence paid for the levels owned, at current prices.
static func spent(save: SaveData, all: Array) -> int:
	var total := 0
	for item in all:
		var data := item as AwakeningData
		for level in level_of(save, data):
			total += data.prices[level]
	return total


## Returns everything spent to the balance and resets those upgrades. Gives the amount returned.
static func refund_all(save: SaveData, all: Array) -> int:
	var total: int = spent(save, all)
	save.essence += total
	for item in all:
		save.awakenings.erase(str((item as AwakeningData).id))
	return total


## stat -> total bonus. `levels` maps awakening id (String) -> owned level.
static func bonuses(all: Array, levels: Dictionary) -> Dictionary:
	var totals: Dictionary = {}
	for item in all:
		var data := item as AwakeningData
		var level: int = clampi(int(levels.get(str(data.id), 0)), 0, data.max_level())
		totals[data.stat] = float(totals.get(data.stat, 0.0)) + data.value_per_level * level
	return totals


## Testing aid: "vitality:5,lucky_talisman" -> {"spirit_vitality": 5, "lucky_talisman": 1}.
## A name matches a full id or its last word.
static func parse_levels(spec: String, all: Array) -> Dictionary:
	var levels: Dictionary = {}
	for entry in spec.split(",", false):
		var parts: PackedStringArray = entry.strip_edges().split(":")
		for item in all:
			var data := item as AwakeningData
			if str(data.id) == parts[0] or str(data.id).ends_with("_" + parts[0]):
				levels[str(data.id)] = parts[1].to_int() if parts.size() > 1 else 1
	return levels
