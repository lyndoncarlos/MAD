extends RefCounted
## The Balance meter (KAN-92): states, choices, pacify chances and the killing blow.


func _balance(value: int) -> Balance:
	var balance := Balance.new(BalanceData.new())
	balance.value = value
	return balance


func run() -> Array:
	var failures: Array = []
	var S := Balance.State
	for c: Array in [
		[0, S.UNREST, 0.0], [34, S.UNREST, 0.0], [35, S.EVEN, 0.0], [64, S.EVEN, 0.0],
		[65, S.PEACE, 0.25], [84, S.PEACE, 0.25], [85, S.PEACE, 0.4], [100, S.PEACE, 0.4],
	]:
		var at := _balance(c[0])
		if at.state() != c[1] or not is_equal_approx(at.pacify_chance(), c[2]):
			failures.append("at %d expected state %s and chance %s" % [c[0], c[1], c[2]])

	var balance := Balance.new(BalanceData.new())
	if balance.value != 50 or balance.state() != S.EVEN:
		failures.append("a run should start even, at 50")
	balance.change(balance.data.blessing)
	if balance.state() != S.PEACE:
		failures.append("one blessing should reach Peace")
	balance = Balance.new(BalanceData.new())
	balance.change(balance.data.trample)
	if balance.state() != S.UNREST or not is_equal_approx(balance.speed_mult(), 1.15):
		failures.append("one trample should bring Unrest and faster spirits")
	balance.change(-500)
	if balance.value != 0:
		failures.append("the meter should stop at 0")
	balance.change(500)
	if balance.value != 100 or balance.speed_mult() != 1.0:
		failures.append("the meter should stop at 100, at normal speed")

	var spirit_data := EnemyData.new()
	spirit_data.pacifiable = true
	var other_data := EnemyData.new()
	var enemy := Enemy.new()
	Enemy.pacify_check = func(_bonus: float) -> bool: return true
	enemy.reset(spirit_data, null)
	enemy.take_damage(9999.0)
	if not enemy.is_dying or not enemy.pacified:
		failures.append("a pacifiable enemy should leave in peace when the roll succeeds")
	enemy.reset(spirit_data, null)
	if enemy.pacified:
		failures.append("a reused enemy should not still be pacified")
	Enemy.pacify_check = func(_bonus: float) -> bool: return false
	enemy.take_damage(9999.0)
	if not enemy.is_dying or enemy.pacified:
		failures.append("a failed roll should be an ordinary kill")
	Enemy.pacify_check = func(_bonus: float) -> bool: return true
	enemy.reset(other_data, null)
	enemy.take_damage(9999.0)
	if enemy.pacified:
		failures.append("an enemy that is not pacifiable should never be pacified")
	Enemy.pacify_check = Callable()

	Enemy.unrest_speed_mult = 1.15
	enemy.reset(spirit_data, null)
	if not is_equal_approx(enemy.speed_mult(), 1.15):
		failures.append("pacifiable enemies should be faster in unrest")
	enemy.reset(other_data, null)
	if enemy.speed_mult() != 1.0:
		failures.append("other enemies should not speed up in unrest")
	Enemy.unrest_speed_mult = 1.0
	enemy.free()

	var pacifiable: Array = []
	for entry: Dictionary in DataLoader.load_all()["entries"]:
		if entry["category"] == &"enemies" and (entry["resource"] as EnemyData).pacifiable:
			pacifiable.append(str((entry["resource"] as EnemyData).id))
	pacifiable.sort()
	if pacifiable != ["sigbin", "tiyanak"]:
		failures.append("only the Tiyanak and the Sigbin should be pacifiable, got %s" % [pacifiable])

	var bad := BalanceData.new()
	bad.id = &"bad"
	bad.display_name = "bad"
	bad.peace_from = 10
	var problems: Array[String] = DataValidator.validate([{"category": &"balance", "path": "res://bad.tres", "resource": bad}])
	if not problems.any(func(p: String) -> bool: return p.contains("unrest_below < peace_from")):
		failures.append("the validator should reject thresholds out of order")

	var service: GDScript = load("res://scripts/core/save_service.gd")
	if service.may_save(PackedStringArray(["--balance=90"]), false):
		failures.append("--balance runs should not save")
	return failures
