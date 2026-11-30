class_name WeaponFactory
extends RefCounted
## Maps a WeaponData pattern to the behaviour class that implements it.


static func create(data: WeaponData) -> WeaponBase:
	match data.pattern:
		WeaponData.Pattern.PROJECTILE:
			return ProjectileWeapon.new()
		WeaponData.Pattern.ORBIT:
			return OrbitWeapon.new()
		WeaponData.Pattern.ARC:
			return ArcWeapon.new()
		WeaponData.Pattern.THROWN:
			return ThrownWeapon.new()
		WeaponData.Pattern.AURA:
			return AuraWeapon.new()
		WeaponData.Pattern.ZONE_TRAIL:
			return TrailWeapon.new()
		WeaponData.Pattern.ZONE:
			return ZoneWeapon.new()
	push_error("[WeaponFactory] no behaviour for pattern %d (weapon '%s')" % [data.pattern, str(data.id)])
	return null
