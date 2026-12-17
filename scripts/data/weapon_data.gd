class_name WeaponData
extends BaseData

## Append new patterns at the end: .tres files store the number.
enum Pattern { PROJECTILE, ORBIT, AURA, ARC, ZONE_TRAIL, THROWN, ZONE }

@export var pattern: Pattern = Pattern.PROJECTILE
@export var base_damage: float = 10.0
## PROJECTILE / THROWN / ARC / ZONE: seconds between attacks. ZONE_TRAIL: minimum seconds
## between patches. AURA: unused (see `tick_interval`).
## ORBIT: seconds between hits on the same enemy.
@export var cooldown: float = 1.0
## Scales orbit radius (and later, area effects).
@export var area: float = 1.0
## Projectiles per volley (PROJECTILE, THROWN), orbs (ORBIT), swings (ARC) or clouds (ZONE)
## at level 1. Unused by AURA and ZONE_TRAIL.
@export var projectile_count: int = 1
## +1 projectile/orb every N levels (0 = never).
@export var extra_projectile_every_levels: int = 0
## PROJECTILE / THROWN: how long a shot lives. ZONE / ZONE_TRAIL: how long a patch lasts. Seconds.
@export var duration: float = 1.0
@export var projectile_speed: float = 400.0
## Radius of the shot or orb used for hit detection.
@export var hit_radius: float = 10.0
## How many extra enemies a projectile passes through (0 = stops on first hit).
@export var pierce: int = 0
## PROJECTILE / THROWN / ZONE: only attack enemies within this distance.
@export var target_range: float = 500.0
## ARC: how far a sweep reaches. AURA / ZONE / ZONE_TRAIL: radius of the damage circle.
## Scaled by `area` and `area_per_level`. `arc_degrees` is the ARC wedge width.
@export var reach: float = 90.0
@export var arc_degrees: float = 120.0
## Push (pixels per second) given to an enemy on hit, away from the hero or along the shot.
## Elites take only a fraction (Enemy.ELITE_KNOCKBACK_SCALE).
@export var knockback: float = 0.0
## THROWN: length of the shaft; it hits along its whole length, not just at the tip.
@export var shot_length: float = 0.0
## Grey-box colour for shots and sweeps until real art exists.
@export var color: Color = Color(0.65, 0.95, 1.0)
## Art for the shot, blade or orbiting item (drawn pointing right). Empty = drawn in code.
@export_file("*.png") var sprite_path: String = ""
## Fractional growth of `area` per level (0.1 = +10% radius per level after level 1).
@export var area_per_level: float = 0.0
## AURA / ZONE / ZONE_TRAIL: seconds between damage ticks. Each tick hits everything inside.
@export var tick_interval: float = 0.5
## Movement multiplier applied on hit (0.6 = 40% slower; 1.0 = no slow) and how long it lasts.
@export var slow_factor: float = 1.0
@export var slow_seconds: float = 0.0
## ZONE_TRAIL: the hero must move this far before the next patch is dropped.
@export var trail_spacing: float = 28.0
## ORBIT: distance from the hero (before `area`), and rotation speed.
@export var orbit_radius: float = 70.0
@export var orbit_speed_deg: float = 180.0
@export var max_level: int = 8
## Fractional damage gain per level (0.15 = +15% of base damage per level).
@export var damage_per_level: float = 0.15
## Optional status tag applied on hit, e.g. &"calm" for Insenso.
@export var status_effect: StringName = &""
## Calm (KAN-93): hits add this to a pacifiable enemy's pacify chance, for `calm_seconds`.
@export var calm_bonus: float = 0.0
@export var calm_seconds: float = 0.0
## ARC: after a swing, each enemy hit arcs lightning to up to `chain_count` other enemies
## within `chain_range`, for `chain_damage_mult` of the hit's damage (Kampilan ng Kidlat).
@export var chain_count: int = 0
@export var chain_range: float = 120.0
@export var chain_damage_mult: float = 0.5
## Evolution recipe: this weapon at max level + this passive (owned, any level) = evolved weapon,
## offered by an elite chest. See Evolutions.
@export var evolves_with_passive_id: StringName = &""
@export var evolved_weapon_id: StringName = &""
## True for evolved weapons: they never appear in normal level-ups, only as a chest evolution.
@export var is_evolution: bool = false
