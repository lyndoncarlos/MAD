class_name ThiefMarkers
extends Control
## The cue for a thief running off with your Sinag: when it is off screen, a flashing arrow at
## the screen edge points to it and shows how much it holds. The same arrow, in another colour,
## points to Mother Manananggal's hidden lower half (KAN-80).

const EDGE_MARGIN := 36.0
## The top-left area the HUD already uses.
const HUD_CORNER := Rect2(0, 0, 500, 150)
const COLOR := Color(1.0, 0.9, 0.2)
const LOWER_HALF_COLOR := Color(1.0, 0.45, 0.7)

var _targets: Array = []  # [screen position, label, colour]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `spots`: extra points to show, as [screen position, label, colour].
func show_for(thieves: Array[Enemy], spots: Array = []) -> void:
	_targets.clear()
	for thief in thieves:
		if thief.is_fleeing() and thief.is_inside_tree():
			_targets.append([thief.get_global_transform_with_canvas().origin, str(roundi(thief.stolen_xp)), COLOR])
	_targets.append_array(spots)
	queue_redraw()


## Where on the screen edge to draw the arrow for an off-screen point.
static func edge_point(target: Vector2, view: Vector2, margin: float) -> Vector2:
	return target.clamp(Vector2(margin, margin), view - Vector2(margin, margin))


func _draw() -> void:
	var view: Vector2 = get_viewport_rect().size
	var flash: float = 0.6 + 0.4 * sin(float(Time.get_ticks_msec()) / 100.0)
	for entry in _targets:
		var target: Vector2 = entry[0]
		if Rect2(Vector2.ZERO, view).has_point(target):
			continue  # on screen: its own pulsing ring is enough
		var at: Vector2 = edge_point(target, view, EDGE_MARGIN)
		if HUD_CORNER.has_point(at):
			at.y = HUD_CORNER.end.y  # keep clear of level, HP and build text
		var direction: Vector2 = (target - at).normalized()
		var side: Vector2 = direction.orthogonal() * 11.0
		var tint := Color(entry[2] as Color, flash)
		draw_colored_polygon(PackedVector2Array([at + direction * 18.0, at + side, at - side]), tint)
		draw_string(ThemeDB.fallback_font, at - direction * 26.0 + Vector2(-14.0, 5.0), entry[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, tint)
