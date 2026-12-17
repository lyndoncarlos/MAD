class_name AreaHits
extends RefCounted
## Hits every targetable enemy whose body overlaps a circle: optional push away from the
## centre, optional slow, then damage. Shared by the aura (Bawang) and ground zones
## (Sulo, Insenso). Uses the manager's spatial grid, never a scan of every enemy.


## Returns how many enemies were hit. `found` is a scratch array the caller reuses.
static func strike(
	manager: EnemyManager,
	center: Vector2,
	radius: float,
	damage: float,
	knockback: float,
	slow_factor: float,
	slow_seconds: float,
	found: Array,
	calm_bonus: float = 0.0,
	calm_seconds: float = 0.0
) -> int:
	if manager == null:
		return 0
	manager.grid.query_circle(center, radius + EnemyData.MAX_RADIUS, found)
	var hits := 0
	for item in found:
		var enemy: Enemy = item
		if not enemy.is_targetable():
			continue
		var offset: Vector2 = enemy.position - center
		if offset.length() > radius + enemy.data.radius:
			continue
		if knockback > 0.0:
			var away: Vector2 = offset.normalized() if offset.length() > 0.01 else Vector2.RIGHT
			enemy.apply_knockback(away * knockback)
		if slow_factor < 1.0:
			enemy.apply_slow(slow_factor, slow_seconds)
		if calm_bonus > 0.0:
			enemy.apply_calm(calm_bonus, calm_seconds)  # before the damage, so a killing hit counts
		enemy.take_damage(damage)
		hits += 1
	return hits
