extends RefCounted
## Insenso's Calm (KAN-93): the pacify chances, who can be calmed, wearing off, and Unrest.


func run() -> Array:
	var failures: Array = []
	var weapons: Dictionary = {}
	for entry: Dictionary in DataLoader.load_all()["entries"]:
		if entry["category"] == &"weapons":
			weapons[(entry["resource"] as WeaponData).id] = entry["resource"]
	var insenso: float = (weapons[&"insenso"] as WeaponData).calm_bonus
	var usok: float = (weapons[&"usok_ng_ninuno"] as WeaponData).calm_bonus
	for id: StringName in weapons:
		if (weapons[id].calm_bonus > 0.0) != (id in [&"insenso", &"usok_ng_ninuno"]):
			failures.append("only Insenso and Usok ng Ninuno should calm, check %s" % id)

	var balance := Balance.new(BalanceData.new())
	for c: Array in [
		[20, 0.0, 0.25, 0.40], [50, 0.0, 0.25, 0.40], [70, 0.25, 0.50, 0.65], [90, 0.40, 0.65, 0.80],
	]:
		balance.value = c[0]
		var got: Array = [balance.pacify_chance(), balance.pacify_chance(insenso), balance.pacify_chance(usok)]
		for i in 3:
			if not is_equal_approx(got[i], c[i + 1]):
				failures.append("at %d expected chances %s, got %s" % [c[0], c.slice(1), got])
				break
	if not is_equal_approx(balance.pacify_chance(1.0), 0.9):
		failures.append("the pacify chance should be capped at 90%")

	var spirit := EnemyData.new()
	spirit.pacifiable = true
	var enemy := Enemy.new()
	enemy.reset(spirit, null)
	enemy.apply_calm(usok, 3.0)
	enemy.apply_calm(insenso, 3.0)
	if not is_equal_approx(enemy.calm_bonus(), usok):
		failures.append("the stronger smoke should count, without adding up")

	Enemy.unrest_speed_mult = 1.15
	if enemy.speed_mult() != 1.0:
		failures.append("a calm spirit should not get the Unrest speed-up")
	enemy.tick_calm(3.1)
	if enemy.calm_bonus() != 0.0 or not is_equal_approx(enemy.speed_mult(), 1.15):
		failures.append("Calm should wear off after its time, bonus and speed included")
	Enemy.unrest_speed_mult = 1.0
	enemy.apply_calm(insenso, 3.0)
	if not is_equal_approx(enemy.calm_bonus(), insenso):
		failures.append("an old, stronger bonus should not come back with new smoke")

	var seen: Array = []
	Enemy.pacify_check = func(bonus: float) -> bool:
		seen.append(bonus)
		return true
	enemy.take_damage(9999.0)
	if seen.size() != 1 or not is_equal_approx(seen[0], insenso):
		failures.append("the killing blow should roll with the Calm bonus, got %s" % [seen])
	enemy.reset(spirit, null)
	if enemy.calm_bonus() != 0.0:
		failures.append("a reused enemy should not still be calm")

	var other := EnemyData.new()
	enemy.reset(other, null)
	enemy.apply_calm(insenso, 3.0)
	if enemy.calm_bonus() != 0.0:
		failures.append("an enemy that is not pacifiable should not be calmed")
	Enemy.pacify_check = Callable()
	enemy.free()
	return failures
