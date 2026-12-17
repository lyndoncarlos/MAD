class_name SpriteSet
extends RefCounted
## Four-direction character art: a standing frame and a movement cycle per direction.
## Folder layout: <dir>/idle/<south|east|north|west>.png and <dir>/walk/<direction>/frame_000.png...
## Purely visual; hitboxes come from the data's radius.

const DIRECTIONS: Array[StringName] = [&"south", &"east", &"north", &"west"]
const FPS := 10.0
## Multiplies the texture while a hit flash shows.
const FLASH_TINT := Color(2.2, 2.2, 2.2)

static var _cache: Dictionary = {}  # folder -> SpriteSet, or null if it could not be loaded

var _idle: Dictionary = {}  # direction -> Texture2D
var _walk: Dictionary = {}  # direction -> Array[Texture2D]


## The art in `folder`, or null if there is none (callers then draw their grey-box shape).
static func get_for(folder: String) -> SpriteSet:
	if folder.is_empty():
		return null
	if not _cache.has(folder):
		_cache[folder] = _load(folder)
	return _cache[folder]


static func _load(folder: String) -> SpriteSet:
	var sprites := SpriteSet.new()
	for direction in DIRECTIONS:
		var idle_path := "%s/idle/%s.png" % [folder, direction]
		if not ResourceLoader.exists(idle_path):
			push_warning("SpriteSet: missing %s" % idle_path)
			return null
		sprites._idle[direction] = load(idle_path)
		var frames: Array[Texture2D] = []
		while true:
			var path := "%s/walk/%s/frame_%03d.png" % [folder, direction, frames.size()]
			if not ResourceLoader.exists(path):
				break
			frames.append(load(path))
		sprites._walk[direction] = frames
	return sprites


## The closest of the four directions. Exact diagonals use the side view.
static func direction_for(facing: Vector2) -> StringName:
	if absf(facing.x) >= absf(facing.y):
		return &"west" if facing.x < 0.0 else &"east"
	return &"north" if facing.y < 0.0 else &"south"


func frame_count(direction: StringName) -> int:
	return (_walk[direction] as Array).size()


## `frame` < 0 gives the standing frame.
func texture(direction: StringName, frame: int) -> Texture2D:
	var frames: Array = _walk[direction]
	if frame < 0 or frames.is_empty():
		return _idle[direction]
	return frames[frame % frames.size()]


## Draws centred on `offset` in the canvas item's own coordinates.
func draw(item: CanvasItem, direction: StringName, frame: int, offset: Vector2 = Vector2.ZERO, tint: Color = Color.WHITE, scale: float = 1.0) -> void:
	var tex: Texture2D = texture(direction, frame)
	var size: Vector2 = tex.get_size() * scale
	item.draw_texture_rect(tex, Rect2((offset - size * 0.5).round(), size), false, tint)
