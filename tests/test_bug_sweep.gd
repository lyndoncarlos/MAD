extends RefCounted
## Regression tests for bugs fixed in the KAN-101 sweep.


func run() -> Array:
	var failures: Array = []

	# M while Settings is open, then a slider: the sound used to come back on.
	var save := SaveData.new()
	var hub := HubScreen.new()
	hub.setup(save, {})
	var sent: Array = []
	hub.audio_changed.connect(func(music: float, sfx: float, muted: bool) -> void: sent.append([music, sfx, muted]))
	hub.show_settings()
	save.muted = true  # what the M key does
	hub._music_slider.value_changed.emit(0.3)
	if sent.is_empty() or sent.back()[2] != true:
		failures.append("moving a volume slider after muting with M should stay muted, sent %s" % [sent])
	if hub.has_method(&"_process"):
		hub.call(&"_process", 0.0)
	if not hub._mute.button_pressed:
		failures.append("the Mute switch should follow the M key while Settings is open")
	hub._mute.set_pressed_no_signal(false)
	hub._mute.toggled.emit(false)
	if sent.is_empty() or sent.back()[2] != false:
		failures.append("the Mute switch should still unmute")
	hub.free()

	var run_summary := {"cause": "tiyanak", "time": 372.0, "level": 14, "kills": 623, "seed": 7}
	if not GameOverScreen.summary_text(run_summary).begins_with("Felled by: tiyanak\nSurvived 06:12"):
		failures.append("a death should say what felled the hero")
	run_summary["won"] = true
	if GameOverScreen.summary_text(run_summary).contains("Felled"):
		failures.append("a win should not have a 'Felled by' line")

	var hero := HeroData.new()
	hero.max_hp = 100.0
	hero.move_speed = 200.0
	if Awakenings.hero_stats_text(hero, {}) != "HP 100  Speed 200":
		failures.append("without upgrades hero select should show base stats")
	if Awakenings.hero_stats_text(hero, {&"max_hp_mult": 0.16, &"move_speed_mult": 0.03}) != "HP 116  Speed 206":
		failures.append("hero select should include Spirit Vitality and Agility")

	var logger_script: GDScript = load("res://scripts/core/run_logger.gd")
	for flags: Array in [["--mound"], ["--start-minute=9"], ["--weapons=kris"], ["--save-test"], ["--balance=90"]]:
		if logger_script.dir_for(PackedStringArray(flags), false) != "user://run_logs_test":
			failures.append("a run with %s should log to the test folder" % [flags])
	if logger_script.dir_for(PackedStringArray(), false) != "user://run_logs":
		failures.append("a normal run should log to run_logs")
	var logger: Node = logger_script.new()
	logger.start_run(&"tala", 7)
	logger.advance(10.0, false)
	logger.advance(30.0, true)
	logger.advance(2.5, false)
	if not is_equal_approx(logger._played, 12.5):
		failures.append("paused time should not count as survival time, got %s" % logger._played)
	logger.free()

	# Biyaya while a rhythm is being played: it used to be lost to the cooldown that followed.
	var kalampag := Kalampag.new(KalampagData.new())
	kalampag.press()
	kalampag.recharge()
	kalampag.tick(10.0)
	if kalampag.state != Kalampag.State.READY:
		failures.append("a recharge during a rhythm should leave Kalampag ready when it ends")
	kalampag.press()
	kalampag.tick(10.0)
	if kalampag.state != Kalampag.State.COOLDOWN:
		failures.append("only that one rhythm should skip its cooldown")
	return failures
