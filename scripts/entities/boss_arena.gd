class_name BossArena
extends Node2D
## The ring around a boss fight (KAN-81). The run keeps the hero and the bosses inside it.

const RADIUS := 600.0


## The nearest point to `point` that is at least `margin` inside the ring.
func keep_inside(point: Vector2, margin: float = 0.0) -> Vector2:
	var offset: Vector2 = point - position
	var limit: float = RADIUS - margin
	if offset.length() <= limit:
		return point
	return position + offset.normalized() * limit


func _draw() -> void:
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 128, Color(0.9, 0.25, 0.3, 0.8), 6.0)
	draw_arc(Vector2.ZERO, RADIUS + 12.0, 0.0, TAU, 128, Color(0.9, 0.25, 0.3, 0.25), 14.0)
