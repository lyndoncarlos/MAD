class_name WeaponMath
extends RefCounted
## Weapon numbers as pure functions. Weapons (in game) and spawn pressure (difficulty
## scaling) both use these, so they always agree about how strong a build is.

## Chance that one orbiting orb is touching a given enemy at any moment (rough estimate).
const ORBIT_SINGLE_ORB_UPTIME := 0.35
## ARC: the forward swing always counts; each extra swing (behind, to the sides) only finds
## a target some of the time, so it is worth this fraction of a full swing.
const ARC_EXTRA_SWING_VALUE := 0.5
## ARC chain lightning: each chained hit lands on a different enemy, so it counts at half value
## toward "how strong is this build".
const CHAIN_HIT_VALUE := 0.5
## ZONE_TRAIL: share of the time a chasing enemy spends standing in the trail.
const TRAIL_UPTIME := 0.5
## ZONE: share of a cloud's life an enemy spends inside it, and how many clouds overlap at once
## is capped by how long they last compared with the cooldown.
const ZONE_UPTIME := 0.6


static func damage(data: WeaponData, level: int, damage_mult: float = 1.0) -> float:
	var level_mult: float = 1.0 + data.damage_per_level * float(level - 1)
	return data.base_damage * level_mult * damage_mult


## Patterns whose size follows `area`: a bigger area hits more of the crowd.
const AREA_PATTERNS: Array[WeaponData.Pattern] = [
	WeaponData.Pattern.ORBIT, WeaponData.Pattern.ARC, WeaponData.Pattern.AURA,
	WeaponData.Pattern.ZONE, WeaponData.Pattern.ZONE_TRAIL,
]


## Area multiplier at a level: base `area` grown by `area_per_level` each level after the first,
## times any area passive (Habing Inabel).
static func area(data: WeaponData, level: int, area_mult: float = 1.0) -> float:
	return data.area * (1.0 + data.area_per_level * float(level - 1)) * area_mult


## Projectiles per volley (or orbs), including the "+1 every N levels" bonus.
static func projectile_count(data: WeaponData, level: int) -> int:
	var extra := 0
	if data.extra_projectile_every_levels > 0:
		extra = floori(float(level - 1) / float(data.extra_projectile_every_levels))
	return data.projectile_count + extra


## Rough damage per second against enemies in range. Not a simulation: it exists so
## "how strong is this build" can be compared across upgrades. An area passive (`area_mult`)
## scales area weapons only, as a stand-in for "hits more enemies", so spawn pressure counts it.
static func estimated_dps(data: WeaponData, level: int, damage_mult: float = 1.0, area_mult: float = 1.0) -> float:
	var single: float = _single_target_dps(data, level, damage_mult)
	if data.pattern in AREA_PATTERNS:
		return single * area_mult
	return single


static func _single_target_dps(data: WeaponData, level: int, damage_mult: float) -> float:
	var hit: float = damage(data, level, damage_mult)
	var per_second: float = hit / maxf(data.cooldown, 0.05)
	var count: int = projectile_count(data, level)
	match data.pattern:
		WeaponData.Pattern.PROJECTILE, WeaponData.Pattern.THROWN:
			return per_second * float(count)
		WeaponData.Pattern.ARC:
			var swings: float = 1.0 + ARC_EXTRA_SWING_VALUE * float(count - 1)
			var chain: float = 1.0 + CHAIN_HIT_VALUE * float(data.chain_count) * data.chain_damage_mult
			return per_second * swings * chain
		WeaponData.Pattern.AURA:
			return hit / maxf(data.tick_interval, 0.05)
		WeaponData.Pattern.ZONE_TRAIL:
			return hit / maxf(data.tick_interval, 0.05) * TRAIL_UPTIME
		WeaponData.Pattern.ZONE:
			# Clouds alive at once (one per cooldown, `count` per drop), but a single enemy
			# stands in at most one of them.
			var overlap: float = minf(float(count) * data.duration / maxf(data.cooldown, 0.05), 1.0)
			return hit / maxf(data.tick_interval, 0.05) * ZONE_UPTIME * overlap
		WeaponData.Pattern.ORBIT:
			# One hit per enemy per cooldown, but more orbs means more of the time in contact.
			var uptime: float = 1.0 - pow(1.0 - ORBIT_SINGLE_ORB_UPTIME, float(count))
			return per_second * uptime
	return per_second
