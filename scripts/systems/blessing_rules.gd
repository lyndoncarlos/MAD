class_name BlessingRules
extends RefCounted
## When a mound appears and how it ends (KAN-91). No nodes and no effects.

enum Outcome { NONE, BLESSED, TRAMPLED, IGNORED }
enum Blessing { LUNAS, BIYAYA, DAAN }

var data: BlessingData
## True while a mound is standing and unanswered.
var active: bool = false
## Seconds of asking so far; drains while the hero moves or steps away.
var asked: float = 0.0
var age: float = 0.0
## For the run log.
var blessed: int = 0
var trampled: int = 0
var ignored: int = 0

var _next: int = 0


func _init(blessing_data: BlessingData) -> void:
	data = blessing_data


## Drops the appearances a run that starts late has already missed.
func skip_before(run_time: float) -> void:
	while _next < data.minutes.size() and data.minutes[_next] * 60.0 < run_time:
		_next += 1


## True once when the next mound should appear. Waits for a standing mound or a boss fight to end.
func take_due(run_time: float, boss_fight: bool) -> bool:
	if active or boss_fight or _next >= data.minutes.size() or run_time < data.minutes[_next] * 60.0:
		return false
	_next += 1
	begin()
	return true


func begin() -> void:
	active = true
	asked = 0.0
	age = 0.0


## Takes the standing mound away without an outcome (a boss arrived); it returns afterwards.
func postpone() -> void:
	if active:
		active = false
		_next = maxi(_next - 1, 0)


func tick(delta: float, distance: float, standing_still: bool) -> Outcome:
	if not active:
		return Outcome.NONE
	age += delta
	if distance <= data.trample_radius:
		active = false
		trampled += 1
		return Outcome.TRAMPLED
	if distance <= data.ask_radius and standing_still:
		asked += delta
		if asked >= data.ask_seconds:
			active = false
			blessed += 1
			return Outcome.BLESSED
	else:
		asked = maxf(0.0, asked - delta)
	if age >= data.lifetime and asked <= 0.0:  # never sinks in the middle of being asked
		active = false
		ignored += 1
		return Outcome.IGNORED
	return Outcome.NONE


func progress() -> float:
	return clampf(asked / data.ask_seconds, 0.0, 1.0)


## `roll` is a random number in [0, 1).
static func pick(roll: float) -> Blessing:
	return clampi(int(roll * Blessing.size()), 0, Blessing.size() - 1) as Blessing


func log_counts() -> Dictionary:
	return {"blessed": blessed, "trampled": trampled, "ignored": ignored}
