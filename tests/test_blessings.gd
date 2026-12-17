extends RefCounted
## The Nuno's mound (KAN-91): when it appears, asking, trampling, sinking, and the pieces its
## effects rely on.


func _rules() -> BlessingRules:
	return BlessingRules.new(BlessingData.new())


func run() -> Array:
	var failures: Array = []
	var O := BlessingRules.Outcome

	var rules := _rules()
	if rules.take_due(149.0, false):
		failures.append("no mound before 2:30")
	if rules.take_due(150.0, true):
		failures.append("no mound during a boss fight")
	if not rules.take_due(150.0, false):
		failures.append("a mound is due at 2:30")
	if rules.take_due(400.0, false):
		failures.append("only one mound at a time")
	rules.postpone()
	if rules.active or not rules.take_due(400.0, false):
		failures.append("a postponed mound should come back")

	var late := _rules()
	late.skip_before(700.0)
	if late.take_due(700.0, false) or not late.take_due(930.0, false):
		failures.append("a run starting at 11:40 should get only the 15:30 mound")

	rules = _rules()
	rules.begin()
	if rules.tick(1.5, 100.0, true) != O.NONE or rules.tick(0.6, 100.0, true) != O.BLESSED:
		failures.append("standing still in the ring for 2 s should be blessed")
	if rules.tick(1.0, 10.0, true) != O.NONE:
		failures.append("an answered mound cannot be trampled afterwards")

	rules = _rules()
	rules.begin()
	rules.tick(1.5, 100.0, true)
	rules.tick(1.0, 100.0, false)
	if not is_equal_approx(rules.asked, 0.5):
		failures.append("moving should drain the progress")
	if rules.tick(1.0, 200.0, true) != O.NONE or rules.asked != 0.0:
		failures.append("standing still outside the ring should not count")

	rules = _rules()
	rules.begin()
	if rules.tick(0.1, 29.0, false) != O.TRAMPLED or rules.trampled != 1:
		failures.append("touching the mound before asking should trample it")

	rules = _rules()
	rules.begin()
	if rules.tick(44.0, 500.0, false) != O.NONE or rules.tick(1.1, 500.0, false) != O.IGNORED:
		failures.append("an unanswered mound should sink after 45 s")

	rules = _rules()
	rules.begin()
	rules.tick(44.0, 500.0, false)
	if rules.tick(1.5, 100.0, true) != O.NONE or rules.tick(0.6, 100.0, true) != O.BLESSED:
		failures.append("a mound should not sink in the middle of being asked")

	var B := BlessingRules.Blessing
	if [BlessingRules.pick(0.0), BlessingRules.pick(0.5), BlessingRules.pick(0.999)] != [B.LUNAS, B.BIYAYA, B.DAAN]:
		failures.append("all three blessings should be reachable")

	var kalampag := Kalampag.new(KalampagData.new())
	kalampag.state = Kalampag.State.COOLDOWN
	kalampag.cooldown_left = 30.0
	kalampag.recharge()
	if kalampag.state != Kalampag.State.READY or kalampag.cooldown_left != 0.0:
		failures.append("recharge should end Kalampag's cooldown")
	kalampag.state = Kalampag.State.ACTIVE
	kalampag.recharge()
	if kalampag.state != Kalampag.State.ACTIVE:
		failures.append("recharge should not interrupt a rhythm")

	var enemy := Enemy.new()
	Enemy.world_speed_mult = 0.6
	if not is_equal_approx(enemy.speed_mult(), 0.6):
		failures.append("safe passage should slow regular enemies")
	Enemy.world_speed_mult = 1.0
	if enemy.speed_mult() != 1.0:
		failures.append("enemies should return to normal speed")
	enemy.free()
	var boss := WhiteLady.new()
	Enemy.world_speed_mult = 0.6
	if boss.speed_mult() != 1.0:
		failures.append("safe passage should not slow bosses")
	Enemy.world_speed_mult = 1.0
	boss.free()

	var bad := BlessingData.new()
	bad.id = &"bad"
	bad.display_name = "bad"
	bad.trample_radius = 500.0
	var problems: Array[String] = DataValidator.validate([{"category": &"blessings", "path": "res://bad.tres", "resource": bad}])
	if not problems.any(func(p: String) -> bool: return p.contains("ask_radius > trample_radius")):
		failures.append("the validator should reject a trample radius bigger than the ring")

	if not _mound_runs_do_not_save():
		failures.append("--mound runs should not save")
	return failures


func _mound_runs_do_not_save() -> bool:
	var service: GDScript = load("res://scripts/core/save_service.gd")
	return not service.may_save(PackedStringArray(["--mound"]), false)
