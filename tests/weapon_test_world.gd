extends RefCounted
## A tiny world for weapon tests, with no scene tree: a hero at the origin, an enemy manager
## and a parent node that collects the shots weapons fire. Not a test suite itself
## (run_tests.gd only runs files named test_*.gd). Load with preload() and call free_all() at the end.

const STEP := 1.0 / 60.0

var world := Node2D.new()
var hero := Hero.new()
var manager := EnemyManager.new()
var run_state := RunState.new(LevelCurveData.new())


func _init() -> void:
	world.add_child(hero)  # weapons add shots to hero.get_parent()
	world.add_child(manager)
	manager.setup(hero)
	hero.enemies = manager


## A harmless, motionless dummy with lots of HP, so hits can be counted from lost HP.
static func dummy(radius: float = 10.0, elite: bool = false, burrow: bool = false) -> EnemyData:
	var d := EnemyData.new()
	d.id = &"dummy"
	d.display_name = "Dummy"
	d.max_hp = 100000.0
	d.move_speed = 0.0
	d.contact_damage = 0.0
	d.radius = radius
	d.is_elite = elite
	d.spawn_style = EnemyData.SpawnStyle.BURROW if burrow else EnemyData.SpawnStyle.RING
	return d


## `count` positions inside a square of half-size `half_extent` around the origin,
## drawn from a fixed seed so the layout is identical on every run.
static func seeded_positions(seed: int, count: int, half_extent: float) -> Array[Vector2]:
	var rng := RunRng.new()
	rng.start(seed)
	var result: Array[Vector2] = []
	for i in count:
		result.append(Vector2(
			rng.float_range(-half_extent, half_extent),
			rng.float_range(-half_extent, half_extent)
		))
	return result


func spawn(data: EnemyData, where: Vector2) -> Enemy:
	var enemy: Enemy = manager.spawn(data, where)
	refresh_grid()
	return enemy


func refresh_grid() -> void:
	manager._rebuild_grid()


func weapon(script_class: GDScript, data: WeaponData, level: int) -> WeaponBase:
	var w: WeaponBase = script_class.new()
	w.setup(data, hero, run_state)
	w.set_level(level)
	world.add_child(w)
	return w


func shots() -> Array[Projectile]:
	var result: Array[Projectile] = []
	for child in world.get_children():
		if child is Projectile and not child.is_queued_for_deletion():
			result.append(child)
	return result


func zones() -> Array[DamageZone]:
	var result: Array[DamageZone] = []
	for child in world.get_children():
		if child is DamageZone and not child.is_queued_for_deletion():
			result.append(child)
	return result


## Moves every live shot, zone and enemy forward for `seconds`, rebuilding the grid each tick.
func simulate(seconds: float) -> void:
	var ticks: int = ceili(seconds / STEP)
	for t in ticks:
		for shot in shots():
			shot._physics_process(STEP)
		for zone in zones():
			zone.step(STEP)
		for child in manager.get_children():
			var enemy := child as Enemy
			if enemy != null:
				enemy.step(STEP)
		refresh_grid()


static func damage_taken(enemy: Enemy) -> float:
	return enemy.data.max_hp - enemy.hp


func free_all() -> void:
	world.free()
