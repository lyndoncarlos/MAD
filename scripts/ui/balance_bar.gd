class_name BalanceBar
extends Control
## The Balance meter on the HUD: a bar with the state's name, coloured by state (KAN-92).

const COLORS: Array[Color] = [Color(0.75, 0.3, 0.35), Color(0.55, 0.55, 0.6), Color(0.3, 0.65, 0.6)]

var balance: Balance


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(220, 18)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if balance == null:
		return
	var area := Rect2(Vector2.ZERO, size)
	draw_rect(area, Color(0.08, 0.06, 0.09, 0.85))
	draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * balance.value / 100.0, size.y)), COLORS[balance.state()])
	for mark in [balance.data.unrest_below, balance.data.peace_from]:
		var x: float = size.x * mark / 100.0
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color(1, 1, 1, 0.3), 1.0)
	draw_rect(area, Color(1, 1, 1, 0.35), false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(0, 14), "%s  %d" % [Balance.NAMES[balance.state()], balance.value],
		HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color.WHITE)
