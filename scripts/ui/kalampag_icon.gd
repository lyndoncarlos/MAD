class_name KalampagIcon
extends Control
## HUD gong: fills up as Kalampag recharges and pulses when it is ready.

var kalampag: Kalampag

const RADIUS := 34.0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if kalampag == null:
		return
	var center: Vector2 = size / 2.0
	var ready: bool = kalampag.state == Kalampag.State.READY
	var pulse: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) / 220.0) if ready else 0.0
	var body: Color = KalampagCaster.BRONZE if ready else KalampagCaster.BRONZE.darkened(0.65)
	draw_circle(center, RADIUS, body)
	draw_arc(center, RADIUS * 0.7, 0.0, TAU, 40, body.darkened(0.3), 2.0)
	draw_circle(center, RADIUS * 0.28, body.lightened(0.25))
	draw_arc(center, RADIUS + 3.0, 0.0, TAU, 48, Color(0, 0, 0, 0.6), 4.0)
	draw_arc(center, RADIUS + 3.0, -PI / 2.0, -PI / 2.0 + TAU * kalampag.charge(), 48,
		Color(KalampagCaster.BRIGHT, 0.6 + 0.4 * pulse) if ready else KalampagCaster.BRONZE, 4.0 + 2.0 * pulse)
	var text: String = "SPACE" if ready else ""
	if kalampag.state == Kalampag.State.COOLDOWN:
		text = "%ds" % ceili(kalampag.cooldown_left)
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(0.0, center.y + RADIUS + 26.0), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 15)
	draw_string(font, Vector2(0.0, center.y - RADIUS - 12.0), "Kalampag", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, UiTheme.BONE)
	draw_string(Baybayin.font(), Vector2(0.0, center.y - RADIUS - 31.0), Baybayin.WORDS[&"kalampag"], HORIZONTAL_ALIGNMENT_CENTER, size.x, 17, UiTheme.BRASS)
