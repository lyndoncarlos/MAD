extends RefCounted
## Boss arena (KAN-81): points are kept inside the ring.


func run() -> Array:
	var failures: Array = []
	var arena := BossArena.new()
	arena.position = Vector2(100.0, 0.0)
	if arena.keep_inside(Vector2(300.0, 0.0)) != Vector2(300.0, 0.0):
		failures.append("a point inside should not move")
	if not arena.keep_inside(Vector2(5000.0, 0.0), 20.0).is_equal_approx(Vector2(680.0, 0.0)):
		failures.append("a point outside should be pulled to the ring, less the margin")
	arena.free()
	return failures
