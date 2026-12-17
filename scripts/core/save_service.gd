extends Node
## Autoload: loads and writes the player's profile (KAN-87). See SaveData for what is in it.
## Test runs never touch the real profile; "--save-test" uses a throwaway one instead.

const PROFILE_PATH := "user://save/profile.json"
const TEST_PROFILE_PATH := "user://save_test/profile.json"
## Runs started with any of these are not real runs.
const TESTING_FLAGS: Array[String] = ["--start-minute=", "--weapons=", "--passives=", "--fragments=", "--awakening=", "--mound", "--balance="]

var data: SaveData = SaveData.new()
## False for test runs: progress is kept in memory only.
var enabled: bool = false
var path: String = PROFILE_PATH


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var headless: bool = DisplayServer.get_name() == "headless"
	open(path_for(args), may_save(args, headless))


static func path_for(args: PackedStringArray) -> String:
	return TEST_PROFILE_PATH if args.has("--save-test") else PROFILE_PATH


static func may_save(args: PackedStringArray, headless: bool) -> bool:
	if args.has("--save-test"):
		return true
	if headless:
		return false
	for arg in args:
		for flag in TESTING_FLAGS:
			if arg.begins_with(flag):
				return false
	return true


func open(profile_path: String, can_save: bool) -> void:
	path = profile_path
	enabled = can_save
	data = SaveData.new()
	for candidate in [path, _backup_path()]:
		if not FileAccess.file_exists(candidate):
			continue
		var raw: Variant = _read(candidate)
		if raw is Dictionary:
			if SaveData.version_of(raw) > SaveData.VERSION:
				push_warning("[SaveService] %s is from a newer version of the game; not saving" % candidate)
				enabled = false
			else:
				data = SaveData.from_dict(raw)
			return
		push_warning("[SaveService] %s is unreadable" % candidate)
		if enabled:
			DirAccess.rename_absolute(candidate, candidate + ".bad")  # kept for a look later


func record_run(hero_id: StringName, won: bool, seconds: float, kills: int, earned: int = 0) -> void:
	data.record_run(hero_id, won, seconds, kills, earned)
	save()


## Buys the next level of an upgrade and saves. A purchase that cannot be written is undone.
func buy_awakening(upgrade: AwakeningData) -> bool:
	var before: Dictionary = data.to_dict()
	if not Awakenings.buy(data, upgrade):
		return false
	if enabled and not save():
		data = SaveData.from_dict(before)
		return false
	return true


## Refunds every upgrade and saves. A refund that cannot be written is undone.
func refund_awakenings(upgrades: Array) -> bool:
	var before: Dictionary = data.to_dict()
	if Awakenings.refund_all(data, upgrades) == 0:
		return false
	if enabled and not save():
		data = SaveData.from_dict(before)
		return false
	return true


func set_last_hero(hero_id: StringName) -> void:
	data.last_hero = hero_id
	save()


func set_audio(music: float, sfx: float, muted: bool) -> void:
	data.music_volume = clampf(music, 0.0, 1.0)
	data.sfx_volume = clampf(sfx, 0.0, 1.0)
	data.muted = muted
	save()


## Writes to a temporary file first, so a crash mid-write cannot leave half a profile.
func save() -> bool:
	if not enabled:
		return false
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var temp: String = path.get_basename() + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		push_error("[SaveService] could not write %s (error %d)" % [temp, FileAccess.get_open_error()])
		return false
	file.store_string(JSON.stringify(data.to_dict(), "\t"))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, _backup_path())
	var error: Error = DirAccess.rename_absolute(temp, path)
	if error != OK:
		push_error("[SaveService] could not replace %s (error %d)" % [path, error])
	return error == OK


func _backup_path() -> String:
	return path.get_basename() + ".bak"


func _read(file_path: String) -> Variant:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file_path)) != OK:
		return null
	return json.data
