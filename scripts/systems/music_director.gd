class_name MusicDirector
extends RefCounted
## Which music layers should be heard for a given game state (KAN-95). No nodes.

enum Mode { MENU, RUN, ENDED }

const LAYERS: Array[StringName] = [&"house", &"drone", &"drums", &"tension", &"boss"]
const DRUMS_FROM_SECONDS := 420.0
const FADE_SECONDS := 1.5
const DUCK := 0.35


## layer -> target volume, 0 or 1.
static func targets(mode: Mode, run_time: float, blood_moon: bool, boss: bool) -> Dictionary:
	var result := {}
	for layer in LAYERS:
		result[layer] = 0.0
	match mode:
		Mode.MENU:
			result[&"house"] = 1.0
		Mode.RUN:
			if boss:
				result[&"boss"] = 1.0
			else:
				result[&"drone"] = 1.0
				result[&"drums"] = 1.0 if run_time >= DRUMS_FROM_SECONDS else 0.0
				result[&"tension"] = 1.0 if blood_moon else 0.0
	return result


static func fade(current: float, target: float, delta: float) -> float:
	return move_toward(current, target, delta / FADE_SECONDS)
