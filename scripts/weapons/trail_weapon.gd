class_name TrailWeapon
extends WeaponBase
## Leaves burning patches behind the hero as it moves (Sulo). A new patch needs both
## `cooldown` seconds and `trail_spacing` pixels of movement since the last one, so standing
## still makes no fire: the weapon rewards kiting enemies through the trail.

var _cooldown_left: float = 0.0
var _last_drop: Vector2 = Vector2.ZERO
var _has_dropped: bool = false


func _physics_process(delta: float) -> void:
	if data == null or hero == null:
		return
	_cooldown_left -= delta
	if _cooldown_left > 0.0:
		return
	if _has_dropped and hero.position.distance_to(_last_drop) < data.trail_spacing:
		return
	drop(hero.position)


## Drops one patch at `where`. Public so tests can drive it.
func drop(where: Vector2) -> DamageZone:
	var zone := DamageZone.from_weapon(self, where)
	_last_drop = where
	_has_dropped = true
	_cooldown_left = data.cooldown
	return zone
