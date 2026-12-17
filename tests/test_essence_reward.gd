extends RefCounted
## Anito Essence payouts (KAN-84): sources, caps and which boss outcomes pay.


func run() -> Array:
	var failures: Array = []
	var data := load("res://data/rewards/essence_default.tres") as EssenceData
	# [seconds, kills, outcomes, expected total, what it checks]
	var cases: Array = [
		[0.0, 0, {}, 0, "nothing done"],
		[59.9, 99, {}, 0, "partial minute and partial hundred"],
		[300.0, 1500, {}, 40, "die at 5:00 with 1,500 kills"],
		[660.0, 3000, {&"white_lady": "spared"}, 125, "die at 11:00 after the White Lady"],
		[1200.0, 10000, {&"white_lady": "banished", &"mangkukulam_sisters": "spared", &"manananggal": "defeated"}, 500, "full clear"],
		[9999.0, 0, {}, 100, "time cap"],
		[0.0, 26000, {}, 100, "kill cap"],
		[0.0, 0, {&"white_lady": "banished"}, 40, "banishing pays like sparing"],
		[0.0, 0, {&"white_lady": "enraged"}, 0, "an unresolved boss pays nothing"],
		[0.0, 0, {&"mangkukulam_sisters": "banished"}, 60, "the sisters"],
		[0.0, 0, {&"manananggal": "spared"}, 200, "restoring the chapter boss"],
	]
	for case in cases:
		var total: int = EssenceReward.compute(data, case[0], case[1], case[2])["total"]
		if total != case[3]:
			failures.append("%s: expected %d, got %d" % [case[4], case[3], total])
	var bad := EssenceData.new()
	bad.id = &"bad"
	bad.display_name = "Bad"
	bad.kills_per_essence = 0
	var problems: Array[String] = DataValidator.validate([{"category": &"rewards", "path": "res://data/rewards/bad.tres", "resource": bad}])
	if problems.is_empty():
		failures.append("the validator should reject kills_per_essence = 0")
	return failures
