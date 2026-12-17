extends RefCounted
## The Bahay Kubo (KAN-88): which screen opens when, Records, and Esc targets.


func run() -> Array:
	var failures: Array = []
	var S := ScreenRouter.Screen
	# [--hero, chosen, selecting, home, headless, expected screen, expected hero, what it checks]
	var cases: Array = [
		[&"", &"", false, false, false, S.HUB, &"", "launch opens the house"],
		[&"", &"", true, false, false, S.HERO_SELECT, &"", "Enter the night opens hero select"],
		[&"", &"hassan", false, false, false, S.RUN, &"hassan", "a picked hero or a retry goes into the run"],
		[&"", &"", false, true, false, S.HUB, &"", "New run goes home"],
		[&"tala", &"", false, false, false, S.RUN, &"tala", "--hero= skips the house"],
		[&"tala", &"", false, true, false, S.HUB, &"", "New run goes home even with --hero="],
		[&"tala", &"hassan", false, true, false, S.RUN, &"hassan", "after going home the picked hero beats --hero="],
		[&"", &"", false, false, true, S.RUN, &"tala", "headless runs never wait on a menu"],
	]
	for c in cases:
		var got: Dictionary = ScreenRouter.resolve(c[0], c[1], c[2], c[3], c[4], &"tala")
		if got["screen"] != c[5] or got["hero"] != c[6]:
			failures.append("%s: got %s" % [c[7], got])

	var save := SaveData.new()
	save.record_run(&"tala", true, 1200.0, 900)
	save.record_run(&"hassan", false, 300.0, 100)
	var text: String = HubScreen.records_text(save, {&"tala": "Tala", &"datu_kidlat": "Datu Kidlat", &"hassan": "Hassan"})
	for expected in ["Runs 2", "Wins 1", "Best time 20:00", "Total kills 1000", "Tala   runs 1   wins 1", "Datu Kidlat   runs 0   wins 0", "Hassan   runs 1   wins 0"]:
		if not text.contains(expected):
			failures.append("Records should show '%s'" % expected)

	var hub := HubScreen.new()
	hub.setup(save, {})
	hub.show_records()
	if hub._menu.visible or not hub._records.visible:
		failures.append("Records should replace the menu")
	hub.show_menu()
	if not hub._menu.visible or hub._records.visible:
		failures.append("Back from Records should return to the menu")
	hub.free()

	var menu := LevelUpMenu.new()
	menu._ready()
	var backs: Array = []
	menu.back_requested.connect(func() -> void: backs.append(true))
	var options: Array[Dictionary] = [LevelUpPool.heal_option()]
	menu.present(options, 2)
	menu._request_back()
	if not backs.is_empty():
		failures.append("a level-up menu should not have a way back")
	menu.enable_back()
	menu._request_back()
	if backs.size() != 1:
		failures.append("hero select should go back to the house")
	menu.free()
	return failures
