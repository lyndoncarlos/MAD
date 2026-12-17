class_name BlessingData
extends BaseData
## Numbers for a blessing place such as the Nuno's mound (KAN-91). See BlessingRules (when and
## what happens) and BlessingMound (effects and drawing).

@export_group("Appearing")
## Run times in minutes, ascending.
@export var minutes: PackedFloat32Array = PackedFloat32Array([2.5, 6.0, 11.5, 15.5])
@export var min_distance: float = 450.0
@export var max_distance: float = 700.0
## Unanswered, it sinks after this long.
@export var lifetime: float = 45.0

@export_group("Asking")
@export var ask_radius: float = 110.0
@export var ask_seconds: float = 2.0
## Touching this close before asking breaks it.
@export var trample_radius: float = 30.0

@export_group("Blessings")
@export var heal_share: float = 0.4
## Enemy speed multiplier during safe passage.
@export var passage_speed: float = 0.6
@export var passage_seconds: float = 12.0

@export_group("Curse")
## Hero speed multiplier while cursed.
@export var curse_speed: float = 0.75
@export var curse_seconds: float = 8.0
@export var curse_enemy_id: StringName = &"red_duwende"
@export var curse_enemy_count: int = 6
@export var curse_enemy_distance: float = 170.0
