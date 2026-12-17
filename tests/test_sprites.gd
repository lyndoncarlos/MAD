extends RefCounted
## Character art: every data file that points at a sprite folder has a complete set in it.


func run() -> Array:
	var failures: Array = []
	var expected: Array[String] = [
		"res://data/heroes/tala.tres", "res://data/heroes/datu_kidlat.tres",
		"res://data/heroes/hassan.tres", "res://data/enemies/tiyanak.tres",
	]
	for path in expected:
		var data: Resource = load(path)
		var sprites: SpriteSet = SpriteSet.get_for(data.sprite_dir)
		if sprites == null:
			failures.append("%s: no sprites at '%s'" % [path, data.sprite_dir])
			continue
		for direction in SpriteSet.DIRECTIONS:
			if sprites.frame_count(direction) != 8:
				failures.append("%s: %s has %d frames, expected 8" % [path, direction, sprites.frame_count(direction)])

	if SpriteSet.get_for("") != null:
		failures.append("an empty folder should mean no sprites")
	var cases := {
		Vector2.DOWN: &"south", Vector2.UP: &"north", Vector2.LEFT: &"west", Vector2.RIGHT: &"east",
		Vector2(1, 1): &"east", Vector2(-1, -1): &"west", Vector2(0.2, -1): &"north",
	}
	for facing: Vector2 in cases:
		if SpriteSet.direction_for(facing) != cases[facing]:
			failures.append("facing %s gave %s, expected %s" % [facing, SpriteSet.direction_for(facing), cases[facing]])
	return failures
