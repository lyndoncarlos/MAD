class_name EnemyData
extends BaseData

enum SpawnStyle { RING, BURROW }

## Largest allowed radius. The spatial grid's neighbour queries rely on it.
const MAX_RADIUS := 40.0

@export var max_hp: float = 10.0
@export var move_speed: float = 60.0
@export var contact_damage: float = 5.0
## Sinag (XP) dropped on death.
@export var xp_value: float = 1.0
@export var is_elite: bool = false
## True if the Balance system lets the player pacify this enemy instead of killing it.
@export var pacifiable: bool = false
@export var radius: float = 12.0
@export var body_color: Color = Color.WHITE
## Folder with this character's art (see SpriteSet). Empty = grey-box shape.
@export_dir var sprite_dir: String = ""
## Size and colour of the art. Visual only; the hitbox is `radius`.
@export var sprite_scale: float = 1.0
@export var sprite_tint: Color = Color.WHITE

@export_group("Spawn")
## RING: appears off-screen and walks in. BURROW: telegraphs from the ground close to the hero.
@export var spawn_style: SpawnStyle = SpawnStyle.RING
## BURROW: how far from the hero the mound may appear (min/max, in pixels).
@export var burrow_min_distance: float = 200.0
@export var burrow_max_distance: float = 420.0
## BURROW: seconds of warning (untargetable, harmless) before it emerges.
@export var burrow_telegraph_seconds: float = 0.9

@export_group("Emerge burst")
## Speed multiplier at the moment of emerging; eases back down to normal speed.
## 1.0 or less turns the burst off.
@export var emerge_speed_mult: float = 1.0
@export var emerge_burst_seconds: float = 0.0

@export_group("Charge abilities")
## While chasing, the enemy periodically winds up and then SPRINTS in a straight line or LEAPS
## onto where the hero stood. Both are telegraphed. 0 for the max interval turns abilities off.
@export var ability_interval_min: float = 0.0
@export var ability_interval_max: float = 0.0
## Chance (0..1) that an ability is a leap rather than a sprint.
@export var leap_chance: float = 0.4
@export var sprint_windup_seconds: float = 0.6
@export var sprint_seconds: float = 0.9
@export var sprint_speed_mult: float = 3.2
@export var leap_windup_seconds: float = 0.5
@export var leap_seconds: float = 0.55
## How high the leap looks (pixels). Visual only.
@export var leap_height: float = 46.0
## Share of damage taken while in the air (0.25 = a leaping Sigbin shrugs off 75%).
@export var leap_damage_taken_mult: float = 1.0
## While sprinting or leaping, other (non-elite) enemies touched on the way take this much
## damage and are knocked away. 0 turns the slam off.
@export var slam_damage: float = 0.0
@export var slam_knockback: float = 420.0

@export_group("Ranged attack")
## Stops this far from the hero and throws dodgeable shots (Red Duwende). 0 = no ranged attack.
@export var ranged_range: float = 0.0
@export var ranged_cooldown: float = 3.0
## Seconds of visible aiming before each throw.
@export var aim_seconds: float = 0.4
@export var shot_speed: float = 170.0
@export var shot_damage: float = 5.0
@export var shot_radius: float = 5.0

@export_group("Fade")
## While chasing, every `fade_interval` seconds it fades from sight (Sigbin): untargetable and
## harmless for `fade_seconds`, still closing in, then it reappears and leaps. 0 = never fades.
@export var fade_interval: float = 0.0
@export var fade_seconds: float = 1.8

@export_group("Trickster")
## While chasing, every `blink_interval` seconds it jumps `blink_distance` pixels (Gatui). 0 = never.
@export var blink_interval: float = 0.0
@export var blink_distance: float = 100.0
## Snatches Sinag lying within `steal_radius`; the stolen amount drops again when it dies.
@export var steals_sinag: bool = false
@export var steal_radius: float = 60.0
## Once it holds this much Sinag it runs from the hero (0 = never). If it gets
## `escape_distance` away it is gone, loot and all.
@export var flee_loot: float = 0.0
@export var flee_speed: float = 130.0
@export var escape_distance: float = 900.0
