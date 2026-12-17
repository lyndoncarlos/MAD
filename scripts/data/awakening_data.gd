class_name AwakeningData
extends BaseData
## A permanent upgrade bought with Anito Essence (KAN-85). See Awakenings for the rules.

## Stats an awakening can raise. &"max_hp_mult", &"move_speed_mult" and &"pickup_radius_mult" are
## shares added to 1.0; &"rerolls" is a whole number of level-up rerolls per run.
## Damage and area are left out on purpose: spawn pressure and boss HP scale with them.
const STATS: Array[StringName] = [&"max_hp_mult", &"move_speed_mult", &"pickup_radius_mult", &"rerolls"]

@export var stat: StringName = &""
@export var value_per_level: float = 0.1
## Essence cost of each level, in order. The number of prices is the max level.
@export var prices: Array[int] = []


func max_level() -> int:
	return prices.size()
