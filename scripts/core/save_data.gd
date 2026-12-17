class_name SaveData
extends RefCounted
## What is kept between runs (KAN-87). Plain data and migrations; SaveService does the file work.
##
## To change the format: raise VERSION, add a step to _migrations() that turns the previous
## version's dictionary into the new one, and add a test with an old file.

const VERSION := 4

## Anito Essence held (KAN-84).
var essence: int = 0
## Owned Spirit Awakening levels: upgrade id -> level (KAN-85).
var awakenings: Dictionary = {}
var runs: int = 0
var wins: int = 0
var best_time: float = 0.0
var total_kills: int = 0
## hero id -> {"runs": int, "wins": int}
var heroes: Dictionary = {}
var last_hero: StringName = &""
## Volumes from 0 to 1, and the M key's mute (KAN-95).
var music_volume: float = 0.7
var sfx_volume: float = 0.8
var muted: bool = false


func record_run(hero_id: StringName, won: bool, seconds: float, kills: int, earned: int = 0) -> void:
	essence += maxi(earned, 0)
	runs += 1
	wins += 1 if won else 0
	best_time = maxf(best_time, seconds)
	total_kills += kills
	var hero: Dictionary = heroes.get(str(hero_id), {"runs": 0, "wins": 0})
	hero["runs"] += 1
	hero["wins"] += 1 if won else 0
	heroes[str(hero_id)] = hero


func to_dict() -> Dictionary:
	return {
		"version": VERSION,
		"stats": {
			"runs": runs, "wins": wins, "best_time": best_time, "total_kills": total_kills,
			"heroes": heroes.duplicate(true),
		},
		"last_hero": str(last_hero),
		"essence": essence,
		"awakenings": awakenings.duplicate(),
		"audio": {"music": music_volume, "sfx": sfx_volume, "muted": muted},
	}


## The version a saved dictionary was written as. Files from before versioning count as 0.
static func version_of(raw: Dictionary) -> int:
	return int(_number(raw, "version"))


## Reads a dictionary of this version or older. Missing or mistyped values get defaults.
static func from_dict(raw: Dictionary) -> SaveData:
	var current: Dictionary = raw.duplicate(true)
	var steps: Array[Callable] = _migrations()
	for from in range(maxi(version_of(raw), 0), VERSION):
		current = steps[from].call(current)
	var data := SaveData.new()
	var audio: Dictionary = _dict(current, "audio")
	if audio.get("music") is float or audio.get("music") is int:
		data.music_volume = clampf(float(audio["music"]), 0.0, 1.0)
	if audio.get("sfx") is float or audio.get("sfx") is int:
		data.sfx_volume = clampf(float(audio["sfx"]), 0.0, 1.0)
	data.muted = audio.get("muted") is bool and audio["muted"]
	var stats: Dictionary = _dict(current, "stats")
	data.essence = int(_number(current, "essence"))
	var owned: Dictionary = _dict(current, "awakenings")
	for id in owned:
		data.awakenings[str(id)] = maxi(int(_number(owned, id)), 0)
	data.runs = int(_number(stats, "runs"))
	data.wins = int(_number(stats, "wins"))
	data.best_time = _number(stats, "best_time")
	data.total_kills = int(_number(stats, "total_kills"))
	var saved_heroes: Dictionary = _dict(stats, "heroes")
	for id in saved_heroes:
		var hero: Dictionary = _dict(saved_heroes, id)
		data.heroes[str(id)] = {"runs": int(_number(hero, "runs")), "wins": int(_number(hero, "wins"))}
	var hero_id: Variant = current.get("last_hero", "")
	if hero_id is String:
		data.last_hero = StringName(hero_id)
	return data


## Step i turns version i into version i + 1.
static func _migrations() -> Array[Callable]:
	return [_v0_to_v1, _v1_to_v2, _v2_to_v3, _v3_to_v4]


## v0 (unversioned) kept the counters at the top level.
static func _v0_to_v1(old: Dictionary) -> Dictionary:
	return {
		"version": 1,
		"stats": {"runs": old.get("runs", 0), "wins": old.get("wins", 0)},
		"last_hero": old.get("last_hero", ""),
	}


## v2 added Anito Essence; older profiles start with none.
static func _v1_to_v2(old: Dictionary) -> Dictionary:
	var upgraded: Dictionary = old.duplicate(true)
	upgraded["version"] = 2
	upgraded["essence"] = 0
	return upgraded


## v3 added Spirit Awakening levels; older profiles own none.
static func _v2_to_v3(old: Dictionary) -> Dictionary:
	var upgraded: Dictionary = old.duplicate(true)
	upgraded["version"] = 3
	upgraded["awakenings"] = {}
	return upgraded


## v4 added audio settings; older profiles get the default volumes.
static func _v3_to_v4(old: Dictionary) -> Dictionary:
	var upgraded: Dictionary = old.duplicate(true)
	upgraded["version"] = 4
	upgraded["audio"] = {}
	return upgraded


static func _number(from: Dictionary, key: Variant) -> float:
	var value: Variant = from.get(key, 0)
	return float(value) if value is int or value is float else 0.0


static func _dict(from: Dictionary, key: Variant) -> Dictionary:
	var value: Variant = from.get(key, {})
	return value if value is Dictionary else {}
