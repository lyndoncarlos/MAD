extends RefCounted
## Music and SFX (KAN-95): layer choice, the anti-stacking gate, saved volumes, and that every
## sound in the data has a file.


func _heard(mode: MusicDirector.Mode, time: float, blood_moon: bool, boss: bool) -> Array:
	var targets: Dictionary = MusicDirector.targets(mode, time, blood_moon, boss)
	return MusicDirector.LAYERS.filter(func(l: StringName) -> bool: return targets[l] > 0.0)


func run() -> Array:
	var failures: Array = []
	var M := MusicDirector.Mode
	var cases := [
		[M.MENU, 0.0, false, false, [&"house"]],
		[M.RUN, 0.0, false, false, [&"drone"]],
		[M.RUN, 419.0, false, false, [&"drone"]],
		[M.RUN, 420.0, false, false, [&"drone", &"drums"]],
		[M.RUN, 100.0, true, false, [&"drone", &"tension"]],
		[M.RUN, 500.0, true, false, [&"drone", &"drums", &"tension"]],
		[M.RUN, 600.0, true, true, [&"boss"]],
		[M.ENDED, 600.0, true, true, []],
	]
	for c: Array in cases:
		var got: Array = _heard(c[0], c[1], c[2], c[3])
		if got != c[4]:
			failures.append("mode %s at %.0f, blood moon %s, boss %s: expected %s, got %s" % [c[0], c[1], c[2], c[3], c[4], got])
	if not is_equal_approx(MusicDirector.fade(0.0, 1.0, MusicDirector.FADE_SECONDS / 2.0), 0.5):
		failures.append("a layer should be half faded in after half the fade time")

	var data := SfxData.new()
	data.id = &"test"
	data.min_gap = 0.1
	data.max_voices = 2
	var gate := SfxGate.new()
	if not gate.allow(data, 1.0, 0):
		failures.append("the first play should be allowed")
	if gate.allow(data, 1.05, 1):
		failures.append("a repeat inside min_gap should be blocked")
	if not gate.allow(data, 1.2, 1):
		failures.append("a repeat after min_gap should be allowed")
	if gate.allow(data, 2.0, 2):
		failures.append("a play over max_voices should be blocked")

	var save := SaveData.new()
	save.music_volume = 0.25
	save.sfx_volume = 0.0
	save.muted = true
	var back := SaveData.from_dict(JSON.parse_string(JSON.stringify(save.to_dict())))
	if back.music_volume != 0.25 or back.sfx_volume != 0.0 or not back.muted:
		failures.append("audio settings should survive a save and reload")
	var old := SaveData.from_dict({"version": 3, "essence": 623, "stats": {"runs": 9}})
	if old.essence != 623 or old.runs != 9 or old.music_volume != 0.7 or old.sfx_volume != 0.8 or old.muted:
		failures.append("a v3 save should keep its progress and get the default volumes")

	var count := 0
	for entry: Dictionary in DataLoader.load_all()["entries"]:
		if entry["category"] == &"audio":
			count += 1
			var id: StringName = (entry["resource"] as SfxData).id
			if Sfx.find_stream("res://audio/sfx/sfx_%s" % id) == null:
				failures.append("sound '%s' has no file in audio/sfx" % id)
	if count == 0:
		failures.append("no sounds found in data/audio")
	for layer in MusicDirector.LAYERS:
		if Sfx.find_stream("res://audio/music/mus_ch1_%s" % layer) == null:
			failures.append("music layer '%s' has no file in audio/music" % layer)
	return failures
