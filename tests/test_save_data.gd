extends RefCounted
## Save and load (KAN-87): round trip, migration, damaged files and which runs count.

const Service := preload("res://scripts/core/save_service.gd")
const DIR := "user://save_unit_test"
const PATH := DIR + "/profile.json"


func _clean() -> void:
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for file_name in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute("%s/%s" % [DIR, file_name])
	DirAccess.remove_absolute(DIR)


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func run() -> Array:
	var failures: Array = []
	_clean()
	var service := Service.new()

	service.open(PATH, true)
	service.record_run(&"tala", true, 1200.0, 900, 500)
	service.record_run(&"hassan", false, 300.0, 100, 40)
	service.set_last_hero(&"hassan")
	service.open(PATH, true)
	var d: SaveData = service.data
	if d.runs != 2 or d.wins != 1 or d.best_time != 1200.0 or d.total_kills != 1000 or d.last_hero != &"hassan":
		failures.append("totals should survive a save and reload")
	if d.heroes.get("tala") != {"runs": 1, "wins": 1} or d.heroes.get("hassan") != {"runs": 1, "wins": 0}:
		failures.append("per-hero counts should survive a save and reload")

	if d.essence != 540:
		failures.append("Essence should add up and survive a save and reload")
	var from_v1 := SaveData.from_dict({"version": 1, "stats": {"runs": 5, "wins": 1, "total_kills": 800}, "last_hero": "tala"})
	if from_v1.essence != 0 or from_v1.runs != 5 or from_v1.total_kills != 800 or from_v1.last_hero != &"tala":
		failures.append("a v1 save should migrate to v2 with its stats intact and no Essence")

	var partial := SaveData.from_dict({"version": 1, "stats": {"runs": 4, "wins": "nonsense"}})
	if partial.runs != 4 or partial.wins != 0 or partial.last_hero != &"":
		failures.append("missing or mistyped values should get defaults")

	var migrated := SaveData.from_dict({"runs": 7, "wins": 2, "last_hero": "datu_kidlat"})
	if migrated.runs != 7 or migrated.wins != 2 or migrated.last_hero != &"datu_kidlat":
		failures.append("an unversioned v0 save should migrate to the current version")

	# The backup holds the state before the last write (2 runs, last hero not yet changed).
	_write(PATH, "{ this is not json")
	service.open(PATH, true)
	if service.data.runs != 2:
		failures.append("a corrupt profile should fall back to the backup")
	if not FileAccess.file_exists(PATH + ".bad"):
		failures.append("the corrupt profile should be kept aside")

	_clean()
	var newer := JSON.stringify({"version": SaveData.VERSION + 1, "stats": {"runs": 99}})
	_write(PATH, newer)
	service.open(PATH, true)
	service.record_run(&"tala", true, 10.0, 1)
	if FileAccess.get_file_as_string(PATH) != newer:
		failures.append("a profile from a newer version must not be overwritten")

	_clean()
	service.open(PATH, false)
	service.record_run(&"tala", true, 10.0, 1)
	if FileAccess.file_exists(PATH):
		failures.append("nothing should be written when saving is off")

	if not Service.may_save(PackedStringArray(["--hero=tala"]), false):
		failures.append("a normal run should save")
	for flag in ["--start-minute=17.9", "--weapons=sulo:8", "--passives=passive_banig:5", "--fragments=2"]:
		if Service.may_save(PackedStringArray([flag]), false):
			failures.append("a run with %s should not save" % flag)
	if Service.may_save(PackedStringArray(), true):
		failures.append("headless runs should not save")
	if Service.path_for(PackedStringArray(["--save-test"])) == Service.PROFILE_PATH:
		failures.append("--save-test should use a separate profile")

	service.free()
	_clean()
	return failures
