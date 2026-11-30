class_name ZoneWeapon
extends WeaponBase
## Drops lingering clouds on the nearest enemy in range (Insenso). Extra clouds from the
## "+1 every N levels" bonus ring the first one, so a bigger part of the crowd is covered.

## Extra clouds sit this many radii from the first one's centre (slight overlap).
const RING_SPACING := 1.5

var _cooldown_left: float = 0.0


func _physics_process(delta: float) -> void:
	if data == null or hero == null:
		return
	_cooldown_left -= delta
	if _cooldown_left > 0.0:
		return
	var target := Targeting.nearest_enemy(hero.enemies, hero.position, data.target_range)
	if target == null:
		return  # stay ready; drop as soon as something comes into range
	drop_clouds(target.position)
	_cooldown_left = data.cooldown


## Drops this level's clouds centred on `center`. Public so tests can drive it.
func drop_clouds(center: Vector2) -> Array[DamageZone]:
	var result: Array[DamageZone] = []
	for where in cloud_positions(center, current_projectile_count(), data.reach * current_area()):
		result.append(DamageZone.from_weapon(self, where))
	return result


static func cloud_positions(center: Vector2, count: int, radius: float) -> Array[Vector2]:
	var result: Array[Vector2] = [center]
	var extra: int = count - 1
	for i in extra:
		result.append(center + Vector2.RIGHT.rotated(TAU * float(i) / float(extra)) * radius * RING_SPACING)
	return result
