class_name WeaponData
extends BaseData

enum Pattern { PROJECTILE, ORBIT, AURA, ARC, ZONE_TRAIL, THROWN }

@export var pattern: Pattern = Pattern.PROJECTILE
@export var base_damage: float = 10.0
## PROJECTILE / THROWN / ARC: seconds between attacks.
## ORBIT: seconds between hits on the same enemy.
@export var cooldown: float = 1.0
## Scales orbit radius (and later, area effects).
@export var area: float = 1.0
## Projectiles per volley (PROJECTILE, THROWN), orbs (ORBIT) or swings (ARC) at level 1.
@export var projectile_count: int = 1
## +1 projectile/orb every N levels (0 = never).
@export var extra_projectile_every_levels: int = 0
## PROJECTILE / THROWN: how long a shot lives, in seconds.
@export var duration: float = 1.0
@export var projectile_speed: float = 400.0
## Radius of the shot or orb used for hit detection.
@export var hit_radius: float = 10.0
## How many extra enemies a projectile passes through (0 = stops on first hit).
@export var pierce: int = 0
## PROJECTILE / THROWN: only fire at enemies within this distance.
@export var target_range: float = 500.0
## ARC: how far a sweep reaches (before `area`) and how wide the wedge is, in degrees.
@export var reach: float = 90.0
@export var arc_degrees: float = 120.0
## Push (pixels per second) given to an enemy on hit, away from the hero or along the shot.
## Elites take only a fraction (Enemy.ELITE_KNOCKBACK_SCALE).
@export var knockback: float = 0.0
## THROWN: length of the shaft; it hits along its whole length, not just at the tip.
@export var shot_length: float = 0.0
## Grey-box colour for shots and sweeps until real art exists.
@export var color: Color = Color(0.65, 0.95, 1.0)
## ORBIT: distance from the hero (before `area`), and rotation speed.
@export var orbit_radius: float = 70.0
@export var orbit_speed_deg: float = 180.0
@export var max_level: int = 8
## Fractional damage gain per level (0.15 = +15% of base damage per level).
@export var damage_per_level: float = 0.15
## Optional status applied on hit, e.g. &"calm" for Insenso (later milestone).
@export var status_effect: StringName = &""
## Evolution recipe: this weapon at max level + this passive = evolved weapon.
@export var evolves_with_passive_id: StringName = &""
@export var evolved_weapon_id: StringName = &""
