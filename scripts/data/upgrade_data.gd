class_name UpgradeData
extends BaseData

enum Kind { PASSIVE_STAT, WEAPON_LEVEL, EVOLUTION }

@export var kind: Kind = Kind.PASSIVE_STAT
## Which stat a passive changes, e.g. &"damage_mult", &"move_speed_mult".
@export var stat: StringName = &""
@export var value_per_level: float = 0.1
@export var max_level: int = 5
## Stats the game reads (UpgradeData.STATS lists them; the validator rejects any other):
##   multipliers (RunState.stat_mult, 1.0 + sum):
##     &"damage_mult", &"move_speed_mult", &"pickup_radius_mult", &"area_mult",
##     &"damage_taken_mult" (use a negative value_per_level: -0.08 = 8% less damage per level)
##   flat amounts (RunState.stat_total, plain sum):
##     &"hp_regen" (HP per second)

const MULT_STATS: Array[StringName] = [
	&"damage_mult", &"move_speed_mult", &"pickup_radius_mult", &"area_mult", &"damage_taken_mult",
]
const FLAT_STATS: Array[StringName] = [&"hp_regen"]
