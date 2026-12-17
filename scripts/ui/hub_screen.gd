class_name HubScreen
extends CanvasLayer
## The Bahay Kubo (KAN-88): the home screen between runs. Emits what the player picked;
## main.gd does the routing. The picture has the title, panel and button frames painted in;
## this lays the live text and buttons over it, in the picture's own pixel coordinates.

const ART_SIZE := Vector2(1536, 1024)
const MENU_ART := "res://assets/ui/hub_menu.png"
const PANEL_ART := "res://assets/ui/hub_panel.png"
## Where the five button frames are painted.
const BUTTON_TOPS: Array[float] = [475.0, 552.0, 627.0, 701.0, 774.0]
const BUTTON_LEFT := 943.0
const BUTTON_SIZE := Vector2(408, 60)
## The empty inside of the panel, for Records and Settings.
const PANEL_INSIDE := Rect2(936, 410, 420, 430)

signal enter_night
signal open_store
signal quit_requested
## A volume slider or the mute box was changed.
signal audio_changed(music: float, sfx: float, muted: bool)

var _menu: Control
var _records: VBoxContainer
var _first: Button
var _records_back: Button
var _settings: VBoxContainer
var _music_slider: HSlider
var _sfx_slider: HSlider
var _mute: CheckButton
var _save: SaveData
var _art: TextureRect
var _stage: Control


func setup(save: SaveData, hero_names: Dictionary) -> void:
	layer = 20
	_save = save
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.03, 0.02, 0.06)
	add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_stage = Control.new()
	_stage.size = ART_SIZE
	add_child(_stage)
	_art = TextureRect.new()
	_art.texture = load(MENU_ART)
	_art.size = ART_SIZE
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_art)

	_menu = Control.new()
	_stage.add_child(_menu)
	var essence: Label = _label("%d Anito Essence" % save.essence, 28)
	essence.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	essence.position = Vector2(1058, 415)
	_menu.add_child(essence)
	var entries: Array = [
		["[1] Enter the night", func() -> void: enter_night.emit()],
		["[2] Sari-sari Store", func() -> void: open_store.emit()],
		["[3] Records", show_records],
		["[4] Settings", show_settings],
		["[5] Quit", func() -> void: quit_requested.emit()],
	]
	for i in entries.size():
		var button: Button = _button(_menu, entries[i][0], entries[i][1])
		button.position = Vector2(BUTTON_LEFT, BUTTON_TOPS[i])
		button.size = BUTTON_SIZE
		for state in [&"normal", &"pressed", &"disabled"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.add_theme_stylebox_override(&"hover", _glow(0.35))
		button.add_theme_stylebox_override(&"focus", _glow(1.0))
		if i == 0:
			_first = button

	_settings = _column()
	_settings.add_child(_title("Settings"))
	_music_slider = _slider("Music", save.music_volume)
	_sfx_slider = _slider("Sound effects", save.sfx_volume)
	_mute = CheckButton.new()
	_mute.text = "Mute all  [M]"
	_mute.add_theme_font_size_override(&"font_size", 25)
	_mute.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_mute.button_pressed = save.muted
	_mute.toggled.connect(func(_on: bool) -> void: _emit_audio())
	_settings.add_child(_mute)
	_back_button(_settings)

	_records = _column()
	_records.add_child(_title("Records"))
	_records.add_child(_label(records_text(save, hero_names), 23))
	_records_back = _back_button(_records)


## Scales the picture to fit the window, centred.
func _fit() -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var factor: float = minf(view.x / ART_SIZE.x, view.y / ART_SIZE.y)
	_stage.scale = Vector2.ONE * factor
	_stage.position = (view - ART_SIZE * factor) / 2.0



static func records_text(save: SaveData, hero_names: Dictionary) -> String:
	var best: int = int(save.best_time)
	var lines: PackedStringArray = [
		"Runs %d" % save.runs, "Wins %d" % save.wins,
		"Best time %02d:%02d" % [floori(best / 60.0), best % 60], "Total kills %d" % save.total_kills, "",
	]
	for id in hero_names:
		var hero: Dictionary = save.heroes.get(str(id), {})
		lines.append("%s   runs %d   wins %d" % [hero_names[id], hero.get("runs", 0), hero.get("wins", 0)])
	return "\n".join(lines)


func show_records() -> void:
	_menu.visible = false
	_records.visible = true
	_art.texture = load(PANEL_ART)
	_focus(_records_back)


func show_settings() -> void:
	# Read again: M may have changed the mute since this screen was built.
	_mute.set_pressed_no_signal(_save.muted)
	_menu.visible = false
	_settings.visible = true
	_art.texture = load(PANEL_ART)
	if is_inside_tree():
		_music_slider.call_deferred("grab_focus")


func _slider(text: String, value: float) -> HSlider:
	_settings.add_child(_label(text, 25))
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(300, 28)
	slider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(_v: float) -> void:
		_emit_volume()
		Sfx.play(&"ui_move")
	)
	_settings.add_child(slider)
	return slider


func _emit_audio() -> void:
	audio_changed.emit(_music_slider.value, _sfx_slider.value, _mute.button_pressed)


## A slider only changes its volume. The mute is read from the save, because M may have
## changed it since the switch was last drawn.
func _emit_volume() -> void:
	audio_changed.emit(_music_slider.value, _sfx_slider.value, _save.muted)


func _process(_delta: float) -> void:
	if _mute.button_pressed != _save.muted:
		_mute.set_pressed_no_signal(_save.muted)


func show_menu() -> void:
	_settings.visible = false
	_records.visible = false
	_menu.visible = true
	_art.texture = load(MENU_ART)
	_focus(_first)


func _ready() -> void:
	_fit()
	get_viewport().size_changed.connect(_fit)
	_focus(_first)


func _focus(button: Button) -> void:
	if is_inside_tree():
		button.call_deferred("grab_focus")


func _column() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 14)
	column.position = PANEL_INSIDE.position
	column.size = PANEL_INSIDE.size
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.visible = false
	_stage.add_child(column)
	return column


func _title(text: String) -> Label:
	var label: Label = _label(text, 38)
	label.theme_type_variation = UiTheme.TITLE
	return label


func _back_button(column: VBoxContainer) -> Button:
	var button: Button = _button(column, "[Esc] Back", show_menu)
	button.custom_minimum_size = Vector2(300, 58)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_stylebox_override(&"normal", UiTheme.frame(Color.WHITE, true))
	button.add_theme_stylebox_override(&"hover", UiTheme.frame(Color(1.3, 1.25, 1.35), true))
	button.add_theme_stylebox_override(&"pressed", UiTheme.frame(Color(0.75, 0.72, 0.8), true))
	button.add_theme_stylebox_override(&"focus", _glow(1.0))
	return button


## The gold frame that marks the chosen button.
func _glow(strength: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = Color(UiTheme.BRASS_BRIGHT, strength)
	box.set_border_width_all(4)
	box.set_corner_radius_all(10)
	box.set_expand_margin_all(4)
	box.shadow_color = Color(UiTheme.BRASS_BRIGHT, 0.3 * strength)
	box.shadow_size = 10
	return box


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	return label


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override(&"font_size", 28)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var letter := event as InputEventKey
	var z_or_x: Key = letter.keycode if letter != null and letter.pressed and not letter.echo else KEY_NONE
	if z_or_x == KEY_Z:
		var focused := get_viewport().gui_get_focus_owner() as BaseButton
		if focused != null:
			get_viewport().set_input_as_handled()
			if focused.toggle_mode:
				focused.button_pressed = not focused.button_pressed
			else:
				focused.pressed.emit()
		return
	if _records.visible or _settings.visible:
		if event.is_action_pressed(&"ui_cancel") or z_or_x == KEY_X:
			get_viewport().set_input_as_handled()
			show_menu()
		return
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	var index: int = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5].find(key_event.keycode)
	if index < 0:
		return
	get_viewport().set_input_as_handled()
	Sfx.play(&"ui_confirm")
	match index:
		0:
			enter_night.emit()
		1:
			open_store.emit()
		2:
			show_records()
		3:
			show_settings()
		4:
			quit_requested.emit()
