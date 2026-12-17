class_name Kalampag
extends RefCounted
## Cooldown and rhythm state for the panic button (KAN-90). No nodes and no effects: `press` and
## `tick` return the beats that fire, as {"index": int, "hit": bool}, and the caller applies them.
##
## The first press fires beat 0. Each later beat fires on time if it was pressed early (inside
## the window), at once if pressed late (inside the window), and as a miss when the window
## closes. A press outside the window spoils the next beat, so mashing does not work.

enum State { READY, ACTIVE, COOLDOWN }

var data: KalampagData
var state: State = State.READY
var cooldown_left: float = 0.0
## Seconds since the first strike, while ACTIVE.
var time: float = 0.0
## The next beat to fire, while ACTIVE.
var next_beat: int = 0
## For the run log.
var uses: int = 0
var beats_hit: int = 0

var _armed: bool = false
## A recharge arrived mid-rhythm: the cooldown that would follow is skipped.
var _skip_cooldown: bool = false
var _spoiled: bool = false


func _init(kalampag_data: KalampagData) -> void:
	data = kalampag_data


func press() -> Array[Dictionary]:
	var fired: Array[Dictionary] = []
	match state:
		State.READY:
			state = State.ACTIVE
			time = 0.0
			next_beat = 0
			uses += 1
			fired.append(_fire(true))
		State.ACTIVE:
			if _armed or _spoiled:
				_spoiled = _spoiled or not _armed
				return fired
			var offset: float = time - beat_time(next_beat)
			if absf(offset) > data.hit_window:
				_spoiled = true
			elif offset >= 0.0:
				fired.append(_fire(true))
			else:
				_armed = true
	return fired


func tick(delta: float) -> Array[Dictionary]:
	var fired: Array[Dictionary] = []
	match state:
		State.COOLDOWN:
			cooldown_left = maxf(0.0, cooldown_left - delta)
			if cooldown_left <= 0.0:
				state = State.READY
		State.ACTIVE:
			time += delta
			while state == State.ACTIVE:
				var due: float = beat_time(next_beat)
				if _armed and time >= due:
					fired.append(_fire(true))
				elif time > due + data.hit_window:
					fired.append(_fire(false))
				else:
					break
	return fired


func beat_time(index: int) -> float:
	return data.beat_interval * float(index)


## Ends the cooldown at once. During a rhythm, the rhythm plays out and ends ready.
func recharge() -> void:
	if state == State.ACTIVE:
		_skip_cooldown = true
	elif state == State.COOLDOWN:
		state = State.READY
		cooldown_left = 0.0


## 0 right after use, 1 when ready.
func charge() -> float:
	match state:
		State.READY:
			return 1.0
		State.COOLDOWN:
			return 1.0 - cooldown_left / data.cooldown_seconds
	return 0.0


func _fire(hit: bool) -> Dictionary:
	var beat := {"index": next_beat, "hit": hit}
	if hit and next_beat > 0:
		beats_hit += 1
	next_beat += 1
	_armed = false
	_spoiled = false
	if next_beat >= data.beats():
		state = State.READY if _skip_cooldown else State.COOLDOWN
		cooldown_left = 0.0 if _skip_cooldown else data.cooldown_seconds
		_skip_cooldown = false
	return beat
