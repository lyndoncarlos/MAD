class_name GameOverScreen
extends CanvasLayer
## Shown when the hero dies. R restarts with the same seed, N goes back to the Bahay Kubo.

signal restart_requested(same_seed: bool)

var _summary: Label
var _title: Label
var _accent: Label
var _dim: ColorRect


func _init() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false


func _ready() -> void:
	_dim = ColorRect.new()
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 20)
	center.add_child(column)

	_accent = Baybayin.label(&"dilim", 34)
	column.add_child(_accent)

	_title = Label.new()
	_title.text = "The night takes you"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override(&"font_size", 36)
	column.add_child(_title)

	_summary = Label.new()
	_summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary.add_theme_font_size_override(&"font_size", 20)
	column.add_child(_summary)

	var same_button := Button.new()
	same_button.text = "Retry same seed  [R]"
	same_button.custom_minimum_size = Vector2(300, 48)
	same_button.pressed.connect(_request.bind(true))
	column.add_child(same_button)

	var new_button := Button.new()
	new_button.text = "Back to the Bahay Kubo  [N]"
	new_button.custom_minimum_size = Vector2(300, 48)
	new_button.pressed.connect(_request.bind(false))
	column.add_child(new_button)


## summary keys: title (String, optional), cause (String), time (float seconds), level (int), kills (int), seed (int).
func present(summary: Dictionary) -> void:
	var won: bool = summary.get("won", false)
	_title.text = summary.get("title", "The night takes you")
	_title.theme_type_variation = UiTheme.TITLE if won else UiTheme.DANGER
	_accent.text = Baybayin.WORDS[&"umaga" if won else &"dilim"]
	_accent.add_theme_color_override(&"font_color", UiTheme.BRASS if won else UiTheme.BLOOD)
	_dim.color = Color(0.04, 0.03, 0.12, 0.78) if won else Color(0.1, 0.0, 0.0, 0.75)
	_summary.text = summary_text(summary)
	if summary.get("seal_fragments", 0) > 0:
		_summary.text += "\nSeal Fragments %d" % summary["seal_fragments"]
	var essence: Dictionary = summary.get("essence", {})
	if not essence.is_empty():
		_summary.text += "\n\nAnito Essence +%d" % essence["total"]
		for line in essence["lines"]:
			_summary.text += "\n%s  +%d" % [line[0], line[1]]
		_summary.text += "\nTotal %d" % essence["balance"] if essence["saved"] else "\nTest run, not saved"
	visible = true


## The first lines of the results. A win has no killer, so it has no "Felled by".
static func summary_text(summary: Dictionary) -> String:
	var total_seconds: int = int(summary["time"])
	var text: String = "Survived %02d:%02d   Level %d   Kills %d\nSeed %d" % [
		floori(total_seconds / 60.0), total_seconds % 60, summary["level"], summary["kills"], summary["seed"],
	]
	if summary.get("won", false):
		return text
	return "Felled by: %s\n%s" % [summary["cause"], text]


func _request(same_seed: bool) -> void:
	if not visible:
		return
	visible = false
	restart_requested.emit(same_seed)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_R:
		get_viewport().set_input_as_handled()  # first: the request reloads the scene
		_request(true)
	elif key_event.keycode == KEY_N:
		get_viewport().set_input_as_handled()  # first: the request reloads the scene
		_request(false)
