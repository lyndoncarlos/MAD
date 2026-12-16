class_name BossEnemy
extends Enemy
## Base for bosses. Weapons treat it like any enemy, but it is never pooled or recycled,
## ignores knockback and slows, and kneels instead of dying (unless it was
## enraged afterwards). Subclasses add the attacks in
## `_fight()`.

## Raised once, when HP reaches the kneel share. The run decides what happens next.
signal knelt(boss: BossEnemy)

## Attacks come this much more often (set by the encounter).
var haste: float = 1.0
## False: no kneeling, the boss simply fights down to 0.
var can_kneel: bool = true
## Optional Callable() -> bool: lets the encounter hold an attack back.
var may_attack: Callable = Callable()

var _kneeling: bool = false
var _enraged: bool = false


func boss_data() -> BossData:
	return data as BossData


func reset(enemy_data: EnemyData, target: Hero) -> void:
	super(enemy_data, target)
	_kneeling = false
	_enraged = false
	haste = 1.0
	can_kneel = true


## Sets max HP (and HP) to `mult` times the authored value. Call before the fight starts.
func scale_hp(mult: float) -> void:
	var scaled := data.duplicate() as BossData  # never edit the shared resource
	scaled.max_hp *= mult
	data = scaled
	hp = scaled.max_hp


## Override: true while an attack is being telegraphed.
func is_winding_up() -> bool:
	return false


## Override: the data fields multiplied when enraged.
func _enraged_properties() -> Array[StringName]:
	return [&"move_speed", &"contact_damage", &"wail_damage", &"wail_speed",
		&"lunge_damage", &"lunge_speed", &"petal_damage"]


func is_enraged() -> bool:
	return _enraged


## Gets up from kneeling with the HP she had left, damage and speeds multiplied by
## `enrage_mult` (max HP is unchanged), and now fights to the death. Telegraph times are unchanged so every attack can still be read.
func enrage() -> void:
	var stronger := data.duplicate() as BossData  # never edit the shared resource
	var mult: float = stronger.enrage_mult
	for property in _enraged_properties():
		stronger.set(property, float(stronger.get(property)) * mult)
	data = stronger
	hp = minf(hp * mult, data.max_hp)
	_kneeling = false
	_enraged = true
	queue_redraw()


func is_kneeling() -> bool:
	return _kneeling


## 0..1, for the health bar.
func hp_share() -> float:
	return clampf(hp / data.max_hp, 0.0, 1.0)


func is_targetable() -> bool:
	return not _kneeling and super()


func take_damage(amount: float) -> void:
	if _kneeling:
		return
	if _enraged or not can_kneel:
		super(amount)
		return
	var floor_hp: float = data.max_hp * boss_data().kneel_hp_share
	super(minf(amount, hp - floor_hp))
	if not is_dying and hp <= floor_hp + 0.001:
		_kneeling = true
		_on_knelt()
		queue_redraw()
		knelt.emit(self)


func apply_knockback(_velocity: Vector2) -> void:
	pass


func apply_slow(_factor: float, _seconds: float) -> void:
	pass


func step(delta: float) -> void:
	if is_dying or _kneeling or hero == null or not is_instance_valid(hero):
		return
	if _flash_left > 0.0:
		_flash_left -= delta
	_fight(delta)
	queue_redraw()


## Override: move and attack for one tick.
func _fight(_delta: float) -> void:
	pass


## Override: drop any attack in progress.
func _on_knelt() -> void:
	pass
