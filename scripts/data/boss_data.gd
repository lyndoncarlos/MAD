class_name BossData
extends EnemyData
## A boss: an EnemyData plus when it gives in. Attack numbers live in the boss's own group.

## Share of max HP at which the boss stops fighting and kneels. It cannot be hurt below this.
@export var kneel_hp_share: float = 0.15
## Banishing makes the boss rise again with remaining HP, damage and speeds
## multiplied by this.
@export var enrage_mult: float = 3.0
## Sparing clears non-elite enemies this close to the hero.
@export var spare_clear_radius: float = 450.0
## Estimated build DPS at which max_hp applies as written (see BossScaling). 0 = never scaled.
@export var reference_dps: float = 0.0
## How steeply HP follows build DPS (see BossScaling). Fights against several targets spread
## builds further apart, so they need a higher value.
@export var hp_scaling_power: float = 1.4
## Seconds of drifting between attacks.
@export var rest_seconds: float = 2.0

@export_group("Wail")
@export var wail_windup_seconds: float = 0.8
@export var wail_speed: float = 170.0
@export var wail_max_radius: float = 420.0
@export var wail_gap_degrees: float = 70.0
@export var wail_damage: float = 14.0

@export_group("Vanish")
@export var vanish_seconds: float = 1.2
## How far ahead of the hero's path she reappears.
@export var vanish_lead: float = 170.0
@export var lunge_windup_seconds: float = 0.6
@export var lunge_speed: float = 480.0
@export var lunge_seconds: float = 0.55
@export var lunge_damage: float = 16.0

@export_group("Petals")
@export var petal_count: int = 6
@export var petal_radius: float = 45.0
## The first petal marks the hero; the rest land within this distance.
@export var petal_spread: float = 150.0
@export var petal_windup_seconds: float = 1.1
@export var petal_damage: float = 12.0
