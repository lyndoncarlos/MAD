class_name BossIntro
extends CanvasLayer
## A short name card before a boss fight (KAN-81). Runs while the game is paused, pans the
## camera to the boss and back, then frees itself. A key or click skips it.

signal finished

const SECONDS := 2.5
const SKIP_AFTER := 0.5
## Share of the time spent panning out, and again panning back.
const PAN_SHARE := 0.3

var _camera: Camera2D
var _pan: Vector2 = Vector2.ZERO
var _time: float = 0.0
var _done: bool = false


func _init() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS


func setup(title: String, line: String, camera: Camera2D, pan: Vector2) -> void:
	_camera = camera
	_pan = pan
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var card := VBoxContainer.new()
	card.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	card.offset_top = -200.0
	add_child(card)
	for entry in [[title, 44], [line, 22], ["Press any key to skip", 14]]:
		var label := Label.new()
		label.text = entry[0]
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override(&"font_size", entry[1])
		if entry[1] == 44:
			label.theme_type_variation = UiTheme.DANGER
		card.add_child(label)


func _process(delta: float) -> void:
	_time += delta
	if _camera != null:
		var t: float = _time / SECONDS
		_camera.offset = _pan * smoothstep(0.0, 1.0, clampf(minf(t, 1.0 - t) / PAN_SHARE, 0.0, 1.0))
	if _time >= SECONDS:
		finish()


func _input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton) \
			and event.is_pressed() and not event.is_echo()
	if pressed and _time >= SKIP_AFTER:
		get_viewport().set_input_as_handled()
		finish()


func finish() -> void:
	if _done:
		return
	_done = true
	if _camera != null:
		_camera.offset = Vector2.ZERO
	finished.emit()
	queue_free()
