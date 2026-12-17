class_name EssenceReward
extends RefCounted
## Works out a finished run's Anito Essence (KAN-84). No nodes and no saving.

## Outcomes that pay. "enraged" (chose to banish, then died to the risen boss) does not.
const RESOLVED: Array[String] = ["spared", "banished", "defeated"]


## `outcomes` maps encounter id -> outcome. Returns {"total": int, "lines": [[label, amount], ...]}.
static func compute(data: EssenceData, seconds: float, kills: int, outcomes: Dictionary) -> Dictionary:
	var lines: Array = []
	var minutes: int = floori(maxf(seconds, 0.0) / 60.0)
	lines.append(["Time survived", mini(minutes * data.per_minute, data.time_cap)])
	@warning_ignore("integer_division")
	lines.append(["Kills", mini(maxi(kills, 0) / data.kills_per_essence, data.kills_cap)])
	var bosses: Array = [
		[&"white_lady", "White Lady of Balete", data.white_lady],
		[&"mangkukulam_sisters", "Mangkukulam Sisters", data.sisters],
		[&"manananggal", "Mother Manananggal", data.manananggal],
	]
	for boss in bosses:
		if RESOLVED.has(outcomes.get(boss[0], "")):
			lines.append([boss[1], boss[2]])
	var total := 0
	for line in lines:
		total += int(line[1])
	return {"total": total, "lines": lines}
