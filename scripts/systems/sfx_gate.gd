class_name SfxGate
extends RefCounted
## Decides whether a sound may start now, so a horde dying at once does not stack into noise.

var _last: Dictionary = {}  # id -> seconds


func allow(data: SfxData, now: float, voices_playing: int) -> bool:
	if voices_playing >= data.max_voices:
		return false
	if _last.has(data.id) and now - float(_last[data.id]) < data.min_gap:
		return false
	_last[data.id] = now
	return true
