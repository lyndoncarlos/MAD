extends SceneTree
## Prints a Markdown table of estimated single-target DPS by level for every shipped weapon.
## Paste the output into docs/WEAPON_DPS.md after changing weapon numbers.
##
##   godot --headless --script res://scripts/tools/weapon_dps_table.gd

const WEAPON_DIR := "res://data/weapons"


func _init() -> void:
	var files: PackedStringArray = DirAccess.get_files_at(WEAPON_DIR)
	files.sort()
	var weapons: Array[WeaponData] = []
	for file_name in files:
		var clean_name: String = file_name.trim_suffix(".remap")
		if not clean_name.ends_with(".tres"):
			continue
		var data := load("%s/%s" % [WEAPON_DIR, clean_name]) as WeaponData
		if data != null:
			weapons.append(data)

	var max_level := 1
	for data in weapons:
		max_level = maxi(max_level, data.max_level)

	var header := "| Weapon | Pattern |"
	var rule := "|---|---|"
	for level in range(1, max_level + 1):
		header += " L%d |" % level
		rule += "---:|"
	print(header)
	print(rule)
	for data in weapons:
		var row := "| %s | %s |" % [data.display_name, WeaponData.Pattern.keys()[data.pattern]]
		for level in range(1, max_level + 1):
			if level > data.max_level:
				row += " |"
			else:
				row += " %.1f |" % WeaponMath.estimated_dps(data, level)
		print(row)
	quit(0)
