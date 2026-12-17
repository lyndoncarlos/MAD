class_name UiTheme
extends RefCounted
## The game's UI look (KAN-96): night indigo, brass text, and buttons framed like the ones in the
## Bahay Kubo art. `install()` merges it into the default theme, so every Control gets it.

const INDIGO := Color(0.09, 0.08, 0.19, 0.94)
const INDIGO_LIGHT := Color(0.16, 0.14, 0.32, 0.97)
const INDIGO_DARK := Color(0.05, 0.045, 0.11, 0.9)
const BRASS := Color(0.72, 0.56, 0.26)
const BRASS_BRIGHT := Color(0.98, 0.82, 0.42)
const BONE := Color(0.93, 0.89, 0.78)
const MUTED := Color(0.52, 0.49, 0.46)
const BLOOD := Color(0.88, 0.24, 0.24)
const TEAL := Color(0.3, 0.82, 0.78)

const TITLE := &"TitleLabel"
const DANGER := &"DangerLabel"

static var _theme: Theme


static func install() -> void:
	if _theme != null:
		return
	_theme = build()
	ThemeDB.get_default_theme().merge_with(_theme)


## The HUD's counter line. The tuning numbers only show with F3.
static func info_text(kills: int, alive: int, pressure: float, run_seed: int, fps: float, debug: bool) -> String:
	if not debug:
		return "Kills: %d" % kills
	return "Kills: %d   Alive: %d   Pressure: x%.2f   Seed: %d   FPS: %d" % [kills, alive, pressure, run_seed, fps]


static func build() -> Theme:
	var theme := Theme.new()
	theme.set_stylebox(&"normal", &"Button", frame(Color.WHITE))
	theme.set_stylebox(&"hover", &"Button", frame(Color(1.3, 1.25, 1.35)))
	theme.set_stylebox(&"pressed", &"Button", frame(Color(0.75, 0.72, 0.8)))
	theme.set_stylebox(&"disabled", &"Button", frame(Color(0.6, 0.6, 0.6, 0.75)))
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = BRASS_BRIGHT
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(7)
	focus.set_expand_margin_all(3)
	focus.shadow_color = Color(BRASS_BRIGHT, 0.25)
	focus.shadow_size = 6
	theme.set_stylebox(&"focus", &"Button", focus)
	theme.set_color(&"font_color", &"Button", BONE)
	theme.set_color(&"font_hover_color", &"Button", BRASS_BRIGHT)
	theme.set_color(&"font_focus_color", &"Button", BRASS_BRIGHT)
	theme.set_color(&"font_pressed_color", &"Button", BRASS_BRIGHT)
	theme.set_color(&"font_disabled_color", &"Button", MUTED)
	theme.set_color(&"font_color", &"Label", BONE)
	for entry: Array in [[TITLE, BRASS_BRIGHT], [DANGER, BLOOD]]:
		theme.add_type(entry[0])
		theme.set_type_variation(entry[0], &"Label")
		theme.set_color(&"font_color", entry[0], entry[1])

	var track := StyleBoxFlat.new()
	track.bg_color = INDIGO_DARK
	track.border_color = BRASS.darkened(0.3)
	track.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color.WHITE  # bars pick their colour with `modulate`
	theme.set_stylebox(&"background", &"ProgressBar", track)
	theme.set_stylebox(&"fill", &"ProgressBar", fill)
	return theme


## The purple frame from the Bahay Kubo art, as a nine-patch. `tint` shades it per state.
## `large` is the full-size cut, for screens drawn in the art's own pixel coordinates.
static func frame(tint: Color = Color.WHITE, large: bool = false) -> StyleBoxTexture:
	var k: float = 1.0 if large else 0.704
	var box := StyleBoxTexture.new()
	box.texture = load("res://assets/ui/button_frame_large.png" if large else "res://assets/ui/button_frame.png")
	box.texture_margin_left = roundf(66 * k)
	box.texture_margin_right = roundf(66 * k)
	box.texture_margin_top = roundf(14 * k)
	box.texture_margin_bottom = roundf(14 * k)
	box.set_content_margin_all(10)
	box.modulate_color = tint
	return box
