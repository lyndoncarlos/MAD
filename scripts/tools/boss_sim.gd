extends SceneTree
## Rough boss-fight simulator for tuning (KAN-82). A bot circles the boss with a fixed build and
## cannot die; it reports how long the boss takes to beat and the damage the bot soaked.
## It does not dodge or salt, so treat damage as an upper bound.
##   godot --headless --fixed-fps 60 --script res://scripts/tools/boss_sim.gd
## Optional, after `--`: --builds=weak,max  --minutes=10,18  to run a subset.

const BUILDS: Dictionary = {
	"weak": {"spirit_staff": 5, "bawang": 3},
	"middle": {"spirit_staff": 8, "bawang": 5, "kampilan": 5},
	"strong": {"spirit_staff": 8, "bawang": 8, "kampilan": 8, "bamboo_spear": 8},
	# Evolved late-game build (about 350 estimated DPS). Real Tala runs have reached 500+ (KAN-82).
	"max": {"tungkod_ng_babaylan": 8, "usok_ng_ninuno": 8, "kampilan_ng_kidlat": 8,
		"bamboo_spear": 8, "sulo": 8, "shadow_kris": 8},
}
const MINUTES: Array = [10.0, 14.0, 18.0]
const ORBIT_DISTANCE := 110.0
const LIMIT_SECONDS := 600.0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var builds: Array = BUILDS.keys()
	var minutes: Array = MINUTES
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--builds="):
			builds = Array(arg.trim_prefix("--builds=").split(","))
		elif arg.begins_with("--minutes="):
			minutes = Array(arg.trim_prefix("--minutes=").split(",")).map(func(m) -> float: return float(m))
	for minute in minutes:
		for build in builds:
			await _fight(minute, build)
	quit()


func _fight(minute: float, build: String) -> void:
	paused = false
	var world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	for id in BUILDS[build]:
		world._grant_weapon(StringName(id), BUILDS[build][id])
	world.run_time = minute * 60.0
	world.director._elites_spawned = 4  # no pile of earlier elites
	await physics_frame
	await physics_frame
	for child in world.get_children():
		if child is BossIntro:
			child.finish()
	var seconds := 0.0
	var hp_mult: float = world._boss_fights[0]["hp_mult"]
	while seconds < LIMIT_SECONDS and world.encounter != null:
		var living: Array = world.encounter.living()
		var targets: Array = living.filter(func(b) -> bool: return not b.is_kneeling())
		if targets.is_empty():
			break
		world._menu_open = true  # no level-ups or choices: the build stays fixed
		paused = false
		world.hero.current_hp = world.hero.data.max_hp
		var away: Vector2 = world.hero.position - targets[0].position
		var spot: Vector2 = targets[0].position + away.normalized().rotated(0.35) * ORBIT_DISTANCE
		world.hero.position = world.hero.position.move_toward(spot, world.hero.data.move_speed / 60.0)
		await physics_frame
		seconds += 1.0 / 60.0
	var fight: Dictionary = world._boss_fights[0]
	print("SIM minute %d %-6s dps %.0f hp x%.2f: %.0f s, damage %.0f" % [
		minute, build, fight["dps"], hp_mult, fight["seconds"], fight["damage_taken"]])
	world.free()
