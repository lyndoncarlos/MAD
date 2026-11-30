class_name ThrownWeapon
extends ProjectileWeapon
## Heavy shafts thrown at the nearest enemy (Bamboo Spear). Unlike ProjectileWeapon's fan,
## extra spears fly side by side in parallel lanes, so a volley sweeps a wide line through
## the horde. Use `shot_length`, `pierce` and `knockback` in the data for the heavy feel.

## Gap between parallel spears, in pixels.
const LANE_SPACING := 26.0


func _fire_volley(direction: Vector2) -> void:
	var count: int = current_projectile_count()
	var side: Vector2 = direction.orthogonal()
	for i in count:
		var lane: float = (float(i) - float(count - 1) / 2.0) * LANE_SPACING
		_launch(hero.position + side * lane, direction)
