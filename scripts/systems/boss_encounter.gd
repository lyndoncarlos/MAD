class_name BossEncounter
extends RefCounted
## One boss fight: the White Lady alone, or the three sisters together. Tracks who has knelt or
## fallen; the run scene decides what the player's choice does.

signal one_knelt(boss: BossEnemy)
## Every member has knelt: time for the player's choice.
signal all_knelt
## Every enraged member has died.
signal defeated

## At most this many members wind up an attack at the same time.
const MAX_WINDING := 2
## Each kneeling member makes the rest attack this much more often.
const HASTE_PER_KNELT := 0.2

var id: StringName
var title: String
## Everyone who started the fight, in bar order. Fallen members become freed instances.
var members: Array = []
var _fallen: int = 0


func _init(encounter_id: StringName = &"", encounter_title: String = "") -> void:
	id = encounter_id
	title = encounter_title


func add(boss: BossEnemy) -> void:
	members.append(boss)
	boss.may_attack = _may_attack
	boss.knelt.connect(_on_knelt)
	boss.died.connect(_on_died)


## Members still in play.
func living() -> Array[BossEnemy]:
	var result: Array[BossEnemy] = []
	for member in members:
		if is_instance_valid(member) and not member.is_dying:
			result.append(member)
	return result


func is_enraged() -> bool:
	return living().any(func(boss: BossEnemy) -> bool: return boss.is_enraged())


func enrage() -> void:
	for boss in living():
		boss.haste = 1.0
		boss.enrage()


func _may_attack() -> bool:
	var winding := 0
	for boss in living():
		if boss.is_winding_up():
			winding += 1
	return winding < MAX_WINDING


func _on_knelt(boss: BossEnemy) -> void:
	one_knelt.emit(boss)
	var knelt: int = living().filter(func(b: BossEnemy) -> bool: return b.is_kneeling()).size()
	for other in living():
		other.haste = 1.0 + HASTE_PER_KNELT * knelt
	if knelt == living().size():
		all_knelt.emit()


func _on_died(_boss: Enemy) -> void:
	_fallen += 1
	if _fallen == members.size():
		defeated.emit()
