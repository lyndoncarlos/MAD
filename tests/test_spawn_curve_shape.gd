extends RefCounted
## Guards the shipped spawn curves against authoring mistakes: gaps, jumps and cap blow-ups.

## Worst case alive at max pressure. The benchmark holds 1200 enemies at 100+ FPS, so 500 is safe.
const M1_MAX_ALIVE := 500
const MAX_ARRIVAL_RATE := 0.1
const MAX_ARRIVAL_CAP := 2


func run() -> Array:
	var failures: Array = []
	var result: Dictionary = DataLoader.load_all()
	for entry in result["entries"]:
		if entry["category"] != &"spawn_curves":
			continue
		_check_curve(entry["resource"] as SpawnCurveData, str(entry["path"]), failures)
	return failures


func _check_curve(curve: SpawnCurveData, path: String, failures: Array) -> void:
	var by_enemy: Dictionary = {}
	for wave in curve.waves:
		if not by_enemy.has(wave.enemy_id):
			by_enemy[wave.enemy_id] = []
		(by_enemy[wave.enemy_id] as Array).append(wave)

	var final_total := 0
	for wave in curve.waves:
		if absf(wave.end_minute - curve.duration_minutes) < 0.001:
			final_total += wave.cap_at(1.0)
	if final_total * curve.max_pressure > M1_MAX_ALIVE:
		failures.append("%s: all enemies together could exceed %d alive at max pressure (%d x %s)" % [path, M1_MAX_ALIVE, final_total, curve.max_pressure])

	for enemy_id in by_enemy:
		var waves: Array = by_enemy[enemy_id]
		waves.sort_custom(func(a: SpawnWave, b: SpawnWave) -> bool: return a.start_minute < b.start_minute)

		# An enemy may join later in the run, but only as a trickle, so nothing arrives in a lump.
		var first: SpawnWave = waves[0]
		if not is_zero_approx(first.start_minute) and (first.rate_at(0.0) > MAX_ARRIVAL_RATE or first.cap_at(0.0) > MAX_ARRIVAL_CAP):
			failures.append("%s: '%s' joins at minute %s too strongly (rate %s, cap %d)" % [path, enemy_id, first.start_minute, first.rate_at(0.0), first.cap_at(0.0)])
		if absf(waves[waves.size() - 1].end_minute - curve.duration_minutes) > 0.001:
			failures.append("%s: '%s' waves should end at the curve duration (%s)" % [path, enemy_id, curve.duration_minutes])

		for i in waves.size():
			var wave: SpawnWave = waves[i]
			if wave.rate_at(1.0) < wave.rate_at(0.0) - 0.0001:
				failures.append("%s: '%s' wave %d rate falls during the wave" % [path, enemy_id, i])
			if wave.cap_at(1.0) < wave.cap_at(0.0):
				failures.append("%s: '%s' wave %d cap falls during the wave" % [path, enemy_id, i])
			if wave.cap_at(1.0) * curve.max_pressure > M1_MAX_ALIVE:
				failures.append("%s: '%s' wave %d could exceed %d alive at max pressure" % [path, enemy_id, i, M1_MAX_ALIVE])
			if i == 0:
				continue
			var previous: SpawnWave = waves[i - 1]
			if absf(previous.end_minute - wave.start_minute) > 0.001:
				failures.append("%s: '%s' gap or overlap between waves %d and %d" % [path, enemy_id, i - 1, i])
			if absf(previous.rate_at(1.0) - wave.rate_at(0.0)) > 0.001:
				failures.append("%s: '%s' spawn rate jumps between waves %d and %d" % [path, enemy_id, i - 1, i])
			if previous.cap_at(1.0) != wave.cap_at(0.0):
				failures.append("%s: '%s' alive cap jumps between waves %d and %d" % [path, enemy_id, i - 1, i])
			var pack_step: int = wave.pack_at(0.0) - previous.pack_at(1.0)
			if pack_step < 0 or pack_step > 1:
				failures.append("%s: '%s' pack size jumps by %d between waves %d and %d" % [path, enemy_id, pack_step, i - 1, i])
