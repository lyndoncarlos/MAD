class_name RunAudio
extends Node
## Watches a run and drives the music from it, plus the sounds that depend on state rather
## than on one event: Blood Moon starting and the low-HP heartbeat (KAN-95).

const LOW_HP_SHARE := 0.25
const HEARTBEAT_SECONDS := 0.95

var _world: RunWorld
var _was_blood_moon: bool = false
var _heartbeat_left: float = 0.0


func setup(world: RunWorld) -> void:
	_world = world
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(delta: float) -> void:
	if Sfx.service == null:
		return
	var over: bool = _world.is_over()
	var paused: bool = get_tree().paused
	var blood_moon: bool = _world.director.is_blood_moon()
	Sfx.service.set_music(
		MusicDirector.Mode.ENDED if over else MusicDirector.Mode.RUN,
		_world.run_time, blood_moon, _world.encounter != null, paused and not over
	)
	if blood_moon and not _was_blood_moon:
		Sfx.play(&"blood_moon")
	_was_blood_moon = blood_moon
	var hero: Hero = _world.hero
	if over or paused or hero.current_hp > hero.max_hp() * LOW_HP_SHARE:
		_heartbeat_left = 0.0
		return
	_heartbeat_left -= delta
	if _heartbeat_left <= 0.0:
		_heartbeat_left = HEARTBEAT_SECONDS
		Sfx.play(&"heartbeat")
