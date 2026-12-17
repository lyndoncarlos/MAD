class_name LevelUpMenu
extends CanvasLayer
## Pauses the game and offers three choices. Press 1/2/3, click, or use the gamepad.

signal option_chosen(option: Dictionary)
signal reroll_requested
signal back_requested

var _options: Array[Dictionary] = []
var _title: Label
var _accent: Label
var _row: HBoxContainer
var _reroll: Button
var _back: Button


func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS  # keep working while the tree is paused
	visible = false


func _ready() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.65)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 24)
	center.add_child(column)

	_accent = Baybayin.label(&"sinag", 30)
	column.add_child(_accent)

	_title = Label.new()
	_title.theme_type_variation = UiTheme.TITLE
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override(&"font_size", 32)
	column.add_child(_title)

	_row = HBoxContainer.new()
	_row.add_theme_constant_override(&"separation", 16)
	column.add_child(_row)

	_reroll = Button.new()
	_reroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_reroll.custom_minimum_size = Vector2(220, 44)
	_reroll.visible = false
	_reroll.pressed.connect(_request_reroll)
	column.add_child(_reroll)

	_back = Button.new()
	_back.text = "[Esc] Back"
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back.custom_minimum_size = Vector2(220, 48)
	_back.visible = false
	_back.pressed.connect(_request_back)
	column.add_child(_back)


func present(options: Array[Dictionary], new_level: int, title_override: String = "", focus_index: int = 0, rerolls: int = 0) -> void:
	_options = options
	_title.text = title_override if not title_override.is_empty() else "Level %d! Choose one" % new_level
	_accent.visible = title_override.is_empty()  # only on an actual level-up
	for child in _row.get_children():
		_row.remove_child(child)
		child.queue_free()
	for i in options.size():
		var option: Dictionary = options[i]
		var button := Button.new()
		button.custom_minimum_size = Vector2(280, 150)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.text = "[%d] %s\n%s\n%s" % [i + 1, option["title"], option["subtitle"], option["description"]]
		button.pressed.connect(_choose.bind(i))
		_row.add_child(button)
	_reroll.visible = rerolls > 0
	_reroll.text = "[R] Reroll (%d left)" % rerolls
	visible = true
	if is_inside_tree():
		(_row.get_child(focus_index) as Button).call_deferred("grab_focus")


## Adds a Back button under the choices, also on Esc (hero select uses it; level-ups must not).
func enable_back() -> void:
	_back.visible = true


func _request_back() -> void:
	if visible and _back.visible:
		back_requested.emit()


func _choose(index: int) -> void:
	if not visible or index < 0 or index >= _options.size():
		return
	visible = false
	Sfx.play(&"ui_confirm")
	option_chosen.emit(_options[index])


func _request_reroll() -> void:
	if visible and _reroll.visible:
		reroll_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _back.visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_request_back()
		return
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	var index := -1
	match key_event.keycode:
		KEY_1:
			index = 0
		KEY_2:
			index = 1
		KEY_3:
			index = 2
		KEY_R:
			if _reroll.visible:
				_request_reroll()
				get_viewport().set_input_as_handled()
				return
	if index >= 0:
		_choose(index)
		get_viewport().set_input_as_handled()
