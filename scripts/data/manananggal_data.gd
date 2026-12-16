class_name ManananggalData
extends BossData
## Mother Manananggal: the chapter boss. Phases are set by her share of HP.

@export var split_hp_share: float = 0.7
@export var desperate_hp_share: float = 0.35

@export_group("Claw")
@export var claw_windup_seconds: float = 0.8
@export var claw_range: float = 160.0
@export var claw_degrees: float = 100.0
@export var claw_damage: float = 20.0

@export_group("Call")
@export var call_count: int = 4
@export var call_distance: float = 150.0

@export_group("Swoop")
@export var swoop_windup_seconds: float = 0.55
@export var swoop_speed: float = 600.0
@export var swoop_length: float = 520.0
@export var swoop_damage: float = 23.0

@export_group("Tongue")
@export var tongue_windup_seconds: float = 0.8
@export var tongue_length: float = 620.0
@export var tongue_half_width: float = 10.0
@export var tongue_damage: float = 25.0

@export_group("Salting")
@export var salt_radius: float = 45.0
@export var salt_seconds: float = 4.0
## Progress lost per second away from the lower half (0.5 = a full ring takes 8 s to empty).
@export var salt_decay: float = 0.5
## While her lower half is being salted, she moves and readies attacks this much faster.
@export var salting_aggression: float = 1.6
@export var stun_seconds: float = 4.0
@export var stunned_damage_mult: float = 1.5
@export var salt_cooldown: float = 20.0
