extends Node
## Autoload: writes one JSON summary per run to user://run_logs/.
## Used for balance analysis and for reproducing bug reports (the seed is logged).
## Keeps only the newest MAX_LOGS files. Test runs (the flags that stop a run from saving,
## and --save-test) log to their own folder, so they never push real runs out.

const LOG_DIR := "user://run_logs"
const TEST_LOG_DIR := "user://run_logs_test"
const SaveRules := preload("res://scripts/core/save_service.gd")
const MAX_LOGS := 50
const GAME_VERSION := "0.0.1-m0"

var active: bool = false
var _run: Dictionary = {}
## Seconds of play so far. Paused time (level-up menus, boss intros) does not count.
var _played: float = 0.0


static func dir_for(args: PackedStringArray, headless: bool) -> String:
	var real: bool = SaveRules.may_save(args, headless) and not args.has("--save-test")
	return LOG_DIR if real else TEST_LOG_DIR


func _physics_process(delta: float) -> void:
	advance(delta, get_tree().paused)


## Public so tests can drive it.
func advance(delta: float, paused: bool) -> void:
	if active and not paused:
		_played += delta


func start_run(hero_id: StringName, run_seed: int, chapter_id: StringName = &"chapter_01") -> void:
	_run = {
		"game_version": GAME_VERSION,
		"hero_id": str(hero_id),
		"chapter_id": str(chapter_id),
		"seed": run_seed,
		"started_unix": int(Time.get_unix_time_from_system()),
		"build": [],
	}
	_played = 0.0
	active = true


## Call whenever the player gains a weapon/passive/level (M1+).
func record_build_choice(kind: StringName, item_id: StringName, level: int) -> void:
	if not active:
		return
	(_run["build"] as Array).append({
		"kind": str(kind),
		"id": str(item_id),
		"level": level,
		"at_seconds": snappedf(_played, 0.1),
	})


## Ends the run and writes the log. Returns the file path ("" if nothing was written).
func end_run(cause_of_death: String, level: int = 1, kills: int = 0, extra: Dictionary = {}) -> String:
	if not active:
		return ""
	active = false
	_run["cause_of_death"] = cause_of_death
	_run["level"] = level
	_run["kills"] = kills
	_run.merge(extra, true)
	_run["time_survived_seconds"] = snappedf(_played, 0.1)
	return _write_log()


func _write_log() -> String:
	var dir: String = dir_for(OS.get_cmdline_user_args(), DisplayServer.get_name() == "headless")
	DirAccess.make_dir_recursive_absolute(dir)
	# Zero-padded timestamp first, so alphabetical order is chronological order.
	var file_name := "run_%010d_%d.json" % [_run["started_unix"], _run["seed"]]
	var path := "%s/%s" % [dir, file_name]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("[RunLogger] could not write %s (error %d)" % [path, FileAccess.get_open_error()])
		return ""
	file.store_string(JSON.stringify(_run, "\t"))
	file.close()
	_rotate_logs(dir)
	print("[RunLogger] wrote %s" % ProjectSettings.globalize_path(path))
	return path


func _rotate_logs(dir: String) -> void:
	var files: PackedStringArray = DirAccess.get_files_at(dir)
	files.sort()
	var excess: int = files.size() - MAX_LOGS
	for i in maxi(excess, 0):
		DirAccess.remove_absolute("%s/%s" % [dir, files[i]])


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and active:
		end_run("quit")
