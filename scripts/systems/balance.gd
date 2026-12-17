class_name Balance
extends RefCounted
## The Balance meter (KAN-92): how the player has treated the spirits this run. No nodes.

enum State { UNREST, EVEN, PEACE }

## However calm it is, some spirits still have to be fought.
const MAX_CHANCE := 0.9
const NAMES: Array[String] = ["Unrest", "Even", "Peace"]

var data: BalanceData
var value: int = 50
## For the run log.
var pacified: int = 0


func _init(balance_data: BalanceData) -> void:
	data = balance_data
	value = data.start


func change(points: int) -> void:
	value = clampi(value + points, 0, 100)


func state() -> State:
	if value < data.unrest_below:
		return State.UNREST
	return State.PEACE if value >= data.peace_from else State.EVEN


## `bonus` is what Calm adds for this enemy (KAN-93).
func pacify_chance(bonus: float = 0.0) -> float:
	var base := 0.0
	if value >= data.deep_peace_from:
		base = data.deep_pacify_chance
	elif value >= data.peace_from:
		base = data.pacify_chance
	return minf(base + bonus, MAX_CHANCE)


## Speed multiplier for pacifiable enemies.
func speed_mult() -> float:
	return data.unrest_speed if state() == State.UNREST else 1.0


static func announcement(new_state: State) -> String:
	match new_state:
		State.UNREST:
			return "Unrest: the spirits are restless"
		State.PEACE:
			return "Peace: some spirits will leave in peace"
	return "Even: the night is calm again"
