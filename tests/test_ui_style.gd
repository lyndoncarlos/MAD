extends RefCounted
## UI styling (KAN-96): the theme, the Baybayin font, readable build names and the F3 numbers.


func run() -> Array:
	var failures: Array = []
	var theme: Theme = UiTheme.build()
	for state in [&"normal", &"hover", &"pressed", &"disabled", &"focus"]:
		if not theme.has_stylebox(state, &"Button"):
			failures.append("the theme has no '%s' style for buttons" % state)
	if theme.get_color(&"font_color", UiTheme.DANGER) != UiTheme.BLOOD:
		failures.append("danger titles should be blood red")

	var font: Font = Baybayin.font()
	if font == null:
		failures.append("the Baybayin font did not load")
	else:
		for key: StringName in Baybayin.WORDS:
			for character in Baybayin.WORDS[key] as String:
				var code: int = character.unicode_at(0)
				if code != 32 and not font.has_char(code):
					failures.append("'%s' uses U+%04X, which the font cannot draw" % [key, code])

	var state := RunState.new(LevelCurveData.new())
	var staff := WeaponData.new()
	staff.id = &"spirit_staff"
	staff.display_name = "Spirit Staff"
	state.set_weapon(staff, 4)
	var banig := UpgradeData.new()
	banig.id = &"passive_banig"
	banig.display_name = "Banig"
	state.set_passive(banig, 2)
	if state.build_summary() != "Spirit Staff 4\nBanig 2":
		failures.append("the build list should show display names, got '%s'" % state.build_summary())

	if UiTheme.info_text(12, 300, 1.5, 7, 60.0, false) != "Kills: 12":
		failures.append("without F3 the HUD should show only kills")
	var debug: String = UiTheme.info_text(12, 300, 1.5, 7, 60.0, true)
	for part in ["Alive: 300", "Pressure: x1.50", "Seed: 7", "FPS: 60"]:
		if not debug.contains(part):
			failures.append("with F3 the HUD should show '%s'" % part)
	return failures
