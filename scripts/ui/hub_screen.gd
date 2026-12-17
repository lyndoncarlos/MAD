class_name HubScreen
extends CanvasLayer
## The Bahay Kubo (KAN-88): the home screen between runs. Emits what the player picked;
## main.gd does the routing. The house is a grey-box drawing until real art exists.

signal enter_night
signal open_store
signal quit_requested
## A volume slider or the mute box was changed.
signal audio_changed(music: float, sfx: float, muted: bool)

var _menu: VBoxContainer
var _records: VBoxContainer
var _first: Button
var _records_back: Button
var _settings: VBoxContainer
var _music_slider: HSlider
var _sfx_slider: HSlider
var _mute: CheckButton
var _save: SaveData


func setup(save: SaveData, hero_names: Dictionary) -> void:
	layer = 20
	_save = save
	var art := Control.new()
	art.draw.connect(_draw_house.bind(art))
	add_child(art)
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.anchor_left = 0.45

	var stack := VBoxContainer.new()
	center.add_child(stack)

	_menu = _column(stack)
	_menu.add_child(_label("Bahay Kubo", 44))
	_menu.add_child(_label("%d Anito Essence" % save.essence, 24))
	_first = _button(_menu, "[1] Enter the night", func() -> void: enter_night.emit())
	_button(_menu, "[2] Sari-sari Store", func() -> void: open_store.emit())
	_button(_menu, "[3] Records", show_records)
	_button(_menu, "[4] Settings", show_settings)
	_button(_menu, "[5] Quit", func() -> void: quit_requested.emit())

	_settings = _column(stack)
	_settings.visible = false
	_settings.add_child(_label("Settings", 36))
	_music_slider = _slider("Music", save.music_volume)
	_sfx_slider = _slider("Sound effects", save.sfx_volume)
	_mute = CheckButton.new()
	_mute.text = "Mute all  [M]"
	_mute.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_mute.button_pressed = save.muted
	_mute.toggled.connect(func(_on: bool) -> void: _emit_audio())
	_settings.add_child(_mute)
	_button(_settings, "[Esc] Back", show_menu)

	_records = _column(stack)
	_records.visible = false
	_records.add_child(_label("Records", 36))
	_records.add_child(_label(records_text(save, hero_names), 22))
	_records_back = _button(_records, "[Esc] Back", show_menu)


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
	_focus(_records_back)


func show_settings() -> void:
	# Read again: M may have changed the mute since this screen was built.
	_mute.set_pressed_no_signal(_save.muted)
	_menu.visible = false
	_settings.visible = true
	if is_inside_tree():
		_music_slider.call_deferred("grab_focus")


func _slider(text: String, value: float) -> HSlider:
	_settings.add_child(_label(text, 20))
	var slider := HSlider.new()
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(300, 28)
	slider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slider.value_changed.connect(func(_v: float) -> void:
		_emit_audio()
		Sfx.play(&"ui_move")
	)
	_settings.add_child(slider)
	return slider


func _emit_audio() -> void:
	audio_changed.emit(_music_slider.value, _sfx_slider.value, _mute.button_pressed)


func show_menu() -> void:
	_settings.visible = false
	_records.visible = false
	_menu.visible = true
	_focus(_first)


func _ready() -> void:
	_focus(_first)


func _focus(button: Button) -> void:
	if is_inside_tree():
		button.call_deferred("grab_focus")


func _column(parent: Node) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 16)
	parent.add_child(column)
	return column


func _label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override(&"font_size", font_size)
	return label


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(300, 52)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _draw_house(art: Control) -> void:
	var size: Vector2 = art.size
	var at := Vector2(size.x * 0.26, size.y * 0.78)  # middle of the ground line
	var s: float = size.y / 720.0
	art.draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.035, 0.07))
	art.draw_circle(Vector2(size.x * 0.10, size.y * 0.18), 54.0 * s, Color(0.9, 0.88, 0.75))
	art.draw_rect(Rect2(0.0, at.y, size.x, size.y - at.y), Color(0.06, 0.08, 0.07))
	var wood := Color(0.30, 0.24, 0.17)
	for x in [-150.0, -50.0, 50.0, 150.0]:  # stilts
		art.draw_rect(Rect2(at + Vector2(x - 8.0, -110.0) * s, Vector2(16.0, 110.0) * s), wood)
	art.draw_rect(Rect2(at + Vector2(-175.0, -300.0) * s, Vector2(350.0, 195.0) * s), Color(0.42, 0.35, 0.23))
	art.draw_colored_polygon(PackedVector2Array([
		at + Vector2(-235.0, -285.0) * s, at + Vector2(0.0, -480.0) * s, at + Vector2(235.0, -285.0) * s,
	]), Color(0.24, 0.20, 0.12))
	art.draw_rect(Rect2(at + Vector2(-40.0, -250.0) * s, Vector2(80.0, 145.0) * s), Color(0.95, 0.68, 0.28))
	art.draw_rect(Rect2(at + Vector2(90.0, -245.0) * s, Vector2(60.0, 55.0) * s), Color(0.95, 0.68, 0.28))
	for x in [-34.0, 34.0]:  # ladder
		art.draw_line(at + Vector2(x, -105.0) * s, at + Vector2(x * 1.4, 0.0) * s, wood, 6.0 * s)
	for i in 4:
		var y: float = -85.0 + i * 25.0
		art.draw_line(at + Vector2(-42.0, y) * s, at + Vector2(42.0, y) * s, wood, 5.0 * s)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _records.visible or _settings.visible:
		if event.is_action_pressed(&"ui_cancel"):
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
