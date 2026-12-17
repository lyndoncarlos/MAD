class_name DataValidator
extends RefCounted
## Checks loaded data against the naming rules and cross-references.
## Returns a list of human-readable problems; an empty list means all good.

const ID_PATTERN := "^[a-z][a-z0-9_]*$"


static func validate(entries: Array) -> Array[String]:
	var problems: Array[String] = []
	var id_regex := RegEx.create_from_string(ID_PATTERN)

	# Pass 1: index ids per category and check each entry on its own.
	var ids: Dictionary = {}
	for category in DataLoader.CATEGORIES:
		ids[category] = {}

	for entry in entries:
		var category: StringName = entry["category"]
		var path: String = entry["path"]
		var resource: Resource = entry["resource"]

		if not (resource is BaseData):
			problems.append("%s: not a BaseData resource" % path)
			continue
		var data: BaseData = resource
		var id_text := str(data.id)

		if not _type_matches_category(category, data):
			problems.append("%s: wrong data type for folder '%s'" % [path, str(category)])
		if id_text.is_empty():
			problems.append("%s: id is empty" % path)
		elif id_regex.search(id_text) == null:
			problems.append("%s: id '%s' is not snake_case ASCII" % [path, id_text])
		if id_text != path.get_file().get_basename():
			problems.append("%s: id '%s' does not match the file name" % [path, id_text])
		if data.display_name.strip_edges().is_empty():
			problems.append("%s: display_name is empty" % path)
		if data.schema_version < 1:
			problems.append("%s: schema_version must be >= 1" % path)

		if ids.has(category):
			if (ids[category] as Dictionary).has(data.id):
				problems.append("%s: duplicate id '%s' in %s" % [path, id_text, str(category)])
			(ids[category] as Dictionary)[data.id] = true

	# Pass 2: value ranges and cross-references.
	for entry in entries:
		var path: String = entry["path"]
		var resource: Resource = entry["resource"]
		if resource is HeroData:
			_check_hero(resource, path, ids, problems)
		elif resource is WeaponData:
			_check_weapon(resource, path, ids, problems)
		elif resource is EnemyData:
			_check_enemy(resource, path, problems)
			if resource is BossData:
				_check_boss(resource, path, problems)
			if resource is SisterData:
				_check_sister(resource, path, problems)
			if resource is ManananggalData:
				_check_manananggal(resource, path, problems)
		elif resource is UpgradeData:
			_check_upgrade(resource, path, problems)
		elif resource is SpawnCurveData:
			_check_curve(resource, path, ids, problems)
		elif resource is LevelCurveData:
			_check_level_curve(resource, path, problems)
		elif resource is EssenceData:
			_check_essence(resource, path, problems)
		elif resource is AwakeningData:
			_check_awakening(resource, path, problems)
		elif resource is SfxData:
			if resource.min_gap < 0.0 or resource.max_voices < 1 or resource.pitch_jitter < 0.0 or resource.pitch_jitter >= 1.0 or not resource.bus in [&"SFX", &"Music"]:
				problems.append("%s: min_gap >= 0, max_voices >= 1, pitch_jitter in 0..1, bus SFX or Music" % path)
		elif resource is BlessingData:
			_check_blessing(resource, path, ids, problems)
		elif resource is BalanceData:
			_check_balance(resource, path, problems)
		elif resource is KalampagData:
			_check_kalampag(resource, path, problems)
	return problems


static func _check_blessing(data: BlessingData, path: String, ids: Dictionary, problems: Array[String]) -> void:
	for i in data.minutes.size():
		if data.minutes[i] < 0.0 or (i > 0 and data.minutes[i] <= data.minutes[i - 1]):
			problems.append("%s: minutes must be ascending and >= 0" % path)
			break
	if data.lifetime <= 0.0 or data.ask_seconds <= 0.0 or data.trample_radius <= 0.0 or data.ask_radius <= data.trample_radius:
		problems.append("%s: lifetime and ask_seconds must be > 0, and ask_radius > trample_radius > 0" % path)
	if data.min_distance <= data.ask_radius or data.max_distance < data.min_distance:
		problems.append("%s: need ask_radius < min_distance <= max_distance" % path)
	for share in [data.heal_share, data.passage_speed, data.curse_speed]:
		if share <= 0.0 or share > 1.0:
			problems.append("%s: heal_share, passage_speed and curse_speed must be in (0, 1]" % path)
			break
	if not _has_id(ids, &"enemies", data.curse_enemy_id):
		problems.append("%s: curse_enemy_id '%s' not found in enemies" % [path, str(data.curse_enemy_id)])


static func _check_balance(data: BalanceData, path: String, problems: Array[String]) -> void:
	if not (0 < data.unrest_below and data.unrest_below < data.peace_from and data.peace_from < data.deep_peace_from and data.deep_peace_from <= 100):
		problems.append("%s: need 0 < unrest_below < peace_from < deep_peace_from <= 100" % path)
	if data.start < 0 or data.start > 100 or data.unrest_speed <= 0.0 or data.pacified_sinag_mult < 0.0:
		problems.append("%s: start in 0..100, unrest_speed > 0, pacified_sinag_mult >= 0" % path)
	for chance in [data.pacify_chance, data.deep_pacify_chance]:
		if chance < 0.0 or chance > 1.0:
			problems.append("%s: pacify chances must be in 0..1" % path)
			break


static func _check_kalampag(data: KalampagData, path: String, problems: Array[String]) -> void:
	if data.cooldown_seconds <= 0.0 or data.beat_interval <= 0.0 or data.slow_seconds < 0.0:
		problems.append("%s: cooldown_seconds and beat_interval must be > 0, slow_seconds >= 0" % path)
	if data.hit_window <= 0.0 or data.hit_window >= data.beat_interval * 0.5:
		problems.append("%s: hit_window must be > 0 and under half of beat_interval" % path)
	var arrays: Array = [data.hit_radius, data.hit_push, data.hit_damage, data.hit_slow, data.miss_radius, data.miss_push]
	if data.beats() < 1 or arrays.any(func(a: PackedFloat32Array) -> bool: return a.size() != data.beats()):
		problems.append("%s: every per-beat array needs one entry per beat" % path)


static func _check_awakening(data: AwakeningData, path: String, problems: Array[String]) -> void:
	if not data.stat in AwakeningData.STATS:
		problems.append("%s: unknown stat '%s' (see AwakeningData.STATS)" % [path, str(data.stat)])
	if data.value_per_level <= 0.0:
		problems.append("%s: value_per_level must be > 0" % path)
	if data.prices.is_empty() or data.prices.any(func(p: int) -> bool: return p <= 0):
		problems.append("%s: prices needs one price > 0 per level" % path)


static func _check_essence(data: EssenceData, path: String, problems: Array[String]) -> void:
	if data.kills_per_essence < 1:
		problems.append("%s: kills_per_essence must be >= 1" % path)
	for value in [data.per_minute, data.time_cap, data.kills_cap, data.white_lady, data.sisters, data.manananggal]:
		if value < 0:
			problems.append("%s: rates, caps and boss values must be >= 0" % path)
			return


static func _type_matches_category(category: StringName, data: BaseData) -> bool:
	match category:
		&"heroes":
			return data is HeroData
		&"weapons":
			return data is WeaponData
		&"enemies":
			return data is EnemyData
		&"upgrades":
			return data is UpgradeData
		&"spawn_curves":
			return data is SpawnCurveData
		&"level_curves":
			return data is LevelCurveData
		&"rewards":
			return data is EssenceData
		&"awakenings":
			return data is AwakeningData
		&"kalampag":
			return data is KalampagData
		&"audio":
			return data is SfxData
		&"blessings":
			return data is BlessingData
		&"balance":
			return data is BalanceData
	return false


static func _check_boss(boss: BossData, path: String, problems: Array[String]) -> void:
	if boss.kneel_hp_share <= 0.0 or boss.kneel_hp_share >= 1.0:
		problems.append("%s: kneel_hp_share must be between 0 and 1" % path)
	if boss.rest_seconds <= 0.0 or boss.wail_speed <= 0.0 or boss.petal_count < 1:
		problems.append("%s: rest_seconds, wail_speed and petal_count must be > 0" % path)
	if boss.enrage_mult < 1.0 or boss.spare_clear_radius < 0.0:
		problems.append("%s: enrage_mult must be >= 1 and spare_clear_radius >= 0" % path)
	if boss.reference_dps < 0.0 or boss.hp_scaling_power <= 0.0:
		problems.append("%s: reference_dps must be >= 0 and hp_scaling_power > 0" % path)


static func _check_sister(sister: SisterData, path: String, problems: Array[String]) -> void:
	if sister.windup_seconds <= 0.0 or sister.attack_damage <= 0.0 or sister.attack_radius <= 0.0:
		problems.append("%s: windup_seconds, attack_damage and attack_radius must be > 0" % path)
	if sister.element != SisterData.Element.SHADOW and sister.hazard_seconds <= 0.0:
		problems.append("%s: this sister needs hazard_seconds > 0" % path)


static func _check_manananggal(boss: ManananggalData, path: String, problems: Array[String]) -> void:
	if not (boss.kneel_hp_share < boss.desperate_hp_share and boss.desperate_hp_share < boss.split_hp_share and boss.split_hp_share < 1.0):
		problems.append("%s: need kneel < desperate < split < 1 HP shares" % path)
	if boss.swoop_speed <= 0.0 or boss.salt_seconds <= 0.0 or boss.salt_radius <= 0.0:
		problems.append("%s: swoop_speed, salt_seconds and salt_radius must be > 0" % path)


static func _has_id(ids: Dictionary, category: StringName, id: StringName) -> bool:
	return (ids[category] as Dictionary).has(id)


static func _check_hero(hero: HeroData, path: String, ids: Dictionary, problems: Array[String]) -> void:
	if hero.hero_trait != HeroData.Trait.NONE and hero.trait_cooldown <= 0.0:
		problems.append("%s: trait_cooldown must be > 0" % path)
	if hero.hero_trait in [HeroData.Trait.SPIRIT_SUMMON, HeroData.Trait.LIGHTNING] and (hero.trait_damage <= 0.0 or hero.trait_range <= 0.0):
		problems.append("%s: this trait needs trait_damage and trait_range > 0" % path)
	if hero.hero_trait == HeroData.Trait.SHADOW_STEP and (hero.trait_duration <= 0.0 or hero.trait_speed_mult < 1.0):
		problems.append("%s: shadow step needs trait_duration > 0 and trait_speed_mult >= 1" % path)
	if hero.max_hp <= 0.0:
		problems.append("%s: max_hp must be > 0" % path)
	if hero.move_speed <= 0.0:
		problems.append("%s: move_speed must be > 0" % path)
	if not _has_id(ids, &"weapons", hero.starting_weapon_id):
		problems.append("%s: starting_weapon_id '%s' not found in weapons" % [path, str(hero.starting_weapon_id)])


static func _check_weapon(weapon: WeaponData, path: String, ids: Dictionary, problems: Array[String]) -> void:
	if weapon.cooldown <= 0.0:
		problems.append("%s: cooldown must be > 0" % path)
	if weapon.base_damage < 0.0:
		problems.append("%s: base_damage must be >= 0" % path)
	if weapon.max_level < 1:
		problems.append("%s: max_level must be >= 1" % path)
	if weapon.projectile_count < 1:
		problems.append("%s: projectile_count must be >= 1" % path)
	if weapon.hit_radius <= 0.0:
		problems.append("%s: hit_radius must be > 0" % path)
	if weapon.extra_projectile_every_levels < 0:
		problems.append("%s: extra_projectile_every_levels must be >= 0" % path)
	if weapon.pierce < 0:
		problems.append("%s: pierce must be >= 0" % path)
	if weapon.knockback < 0.0:
		problems.append("%s: knockback must be >= 0" % path)
	if weapon.shot_length < 0.0:
		problems.append("%s: shot_length must be >= 0" % path)
	if weapon.area_per_level < 0.0:
		problems.append("%s: area_per_level must be >= 0" % path)
	if weapon.slow_factor <= 0.0 or weapon.slow_factor > 1.0:
		problems.append("%s: slow_factor must be in (0, 1] (1 = no slow)" % path)
	if weapon.slow_seconds < 0.0:
		problems.append("%s: slow_seconds must be >= 0" % path)
	if weapon.slow_factor < 1.0 and weapon.slow_seconds <= 0.0:
		problems.append("%s: a slow needs slow_seconds > 0" % path)
	if weapon.calm_bonus < 0.0 or weapon.calm_bonus > 1.0 or (weapon.calm_bonus > 0.0 and weapon.calm_seconds <= 0.0):
		problems.append("%s: calm_bonus must be in 0..1, with calm_seconds > 0" % path)
	var area_pattern: bool = weapon.pattern in [WeaponData.Pattern.AURA, WeaponData.Pattern.ZONE, WeaponData.Pattern.ZONE_TRAIL]
	if area_pattern:
		if weapon.reach <= 0.0:
			problems.append("%s: reach (the radius) must be > 0 for AURA/ZONE/ZONE_TRAIL weapons" % path)
		if weapon.tick_interval <= 0.0:
			problems.append("%s: tick_interval must be > 0 for AURA/ZONE/ZONE_TRAIL weapons" % path)
		if weapon.area <= 0.0:
			problems.append("%s: area must be > 0" % path)
	if weapon.pattern == WeaponData.Pattern.ZONE or weapon.pattern == WeaponData.Pattern.ZONE_TRAIL:
		if weapon.duration <= 0.0:
			problems.append("%s: duration (patch life) must be > 0" % path)
	if weapon.pattern == WeaponData.Pattern.ZONE and weapon.target_range <= 0.0:
		problems.append("%s: target_range must be > 0 for ZONE weapons" % path)
	if weapon.pattern == WeaponData.Pattern.ZONE_TRAIL and weapon.trail_spacing < 0.0:
		problems.append("%s: trail_spacing must be >= 0" % path)
	if weapon.pattern == WeaponData.Pattern.ARC:
		if weapon.reach <= 0.0:
			problems.append("%s: reach must be > 0 for ARC weapons" % path)
		if weapon.arc_degrees <= 0.0 or weapon.arc_degrees > 360.0:
			problems.append("%s: arc_degrees must be in (0, 360] for ARC weapons" % path)
		if weapon.area <= 0.0:
			problems.append("%s: area must be > 0" % path)
	if weapon.pattern == WeaponData.Pattern.PROJECTILE or weapon.pattern == WeaponData.Pattern.THROWN:
		if weapon.projectile_speed <= 0.0:
			problems.append("%s: projectile_speed must be > 0" % path)
		if weapon.duration <= 0.0:
			problems.append("%s: duration must be > 0" % path)
		if weapon.target_range <= 0.0:
			problems.append("%s: target_range must be > 0" % path)
	if weapon.pattern == WeaponData.Pattern.ORBIT:
		if weapon.orbit_radius <= 0.0:
			problems.append("%s: orbit_radius must be > 0" % path)
		if weapon.area <= 0.0:
			problems.append("%s: area must be > 0" % path)
	if weapon.chain_count < 0 or weapon.chain_range < 0.0 or weapon.chain_damage_mult < 0.0:
		problems.append("%s: chain_count, chain_range and chain_damage_mult must be >= 0" % path)
	if (weapon.evolved_weapon_id == &"") != (weapon.evolves_with_passive_id == &""):
		problems.append("%s: an evolution recipe needs both evolves_with_passive_id and evolved_weapon_id" % path)
	if weapon.is_evolution and weapon.evolved_weapon_id != &"":
		problems.append("%s: an evolved weapon cannot evolve again" % path)
	if weapon.evolves_with_passive_id != &"" and not _has_id(ids, &"upgrades", weapon.evolves_with_passive_id):
		problems.append("%s: evolves_with_passive_id '%s' not found in upgrades" % [path, str(weapon.evolves_with_passive_id)])
	if weapon.evolved_weapon_id != &"" and not _has_id(ids, &"weapons", weapon.evolved_weapon_id):
		problems.append("%s: evolved_weapon_id '%s' not found in weapons" % [path, str(weapon.evolved_weapon_id)])


static func _check_enemy(enemy: EnemyData, path: String, problems: Array[String]) -> void:
	if enemy.ranged_range > 0.0 and (enemy.ranged_cooldown <= 0.0 or enemy.shot_speed <= 0.0 or enemy.shot_damage < 0.0 or enemy.shot_radius <= 0.0):
		problems.append("%s: a ranged enemy needs ranged_cooldown, shot_speed and shot_radius > 0" % path)
	if enemy.fade_interval > 0.0 and enemy.fade_seconds <= 0.0:
		problems.append("%s: fade_seconds must be > 0 when the enemy fades" % path)
	if enemy.blink_interval > 0.0 and enemy.blink_distance <= 0.0:
		problems.append("%s: blink_distance must be > 0 when the enemy blinks" % path)
	if enemy.steals_sinag and enemy.steal_radius <= 0.0:
		problems.append("%s: steal_radius must be > 0 for a Sinag thief" % path)
	if enemy.max_hp <= 0.0:
		problems.append("%s: max_hp must be > 0" % path)
	if enemy.move_speed < 0.0:
		problems.append("%s: move_speed must be >= 0" % path)
	if enemy.contact_damage < 0.0:
		problems.append("%s: contact_damage must be >= 0" % path)
	if enemy.radius <= 0.0 or enemy.radius > EnemyData.MAX_RADIUS:
		problems.append("%s: radius must be > 0 and <= %s" % [path, EnemyData.MAX_RADIUS])
	if enemy.xp_value < 0.0:
		problems.append("%s: xp_value must be >= 0" % path)
	if enemy.spawn_style == EnemyData.SpawnStyle.BURROW:
		if enemy.burrow_min_distance <= 0.0:
			problems.append("%s: burrow_min_distance must be > 0" % path)
		if enemy.burrow_max_distance < enemy.burrow_min_distance:
			problems.append("%s: burrow_max_distance must be >= burrow_min_distance" % path)
		if enemy.burrow_telegraph_seconds < 0.0:
			problems.append("%s: burrow_telegraph_seconds must be >= 0" % path)
	if enemy.emerge_burst_seconds < 0.0:
		problems.append("%s: emerge_burst_seconds must be >= 0" % path)
	if enemy.emerge_speed_mult < 0.0:
		problems.append("%s: emerge_speed_mult must be >= 0" % path)


static func _check_upgrade(upgrade: UpgradeData, path: String, problems: Array[String]) -> void:
	if upgrade.max_level < 1:
		problems.append("%s: max_level must be >= 1" % path)
	if upgrade.kind == UpgradeData.Kind.PASSIVE_STAT:
		if upgrade.stat == &"":
			problems.append("%s: a passive needs a stat" % path)
		elif not (upgrade.stat in UpgradeData.MULT_STATS or upgrade.stat in UpgradeData.FLAT_STATS):
			problems.append("%s: unknown stat '%s' (see UpgradeData.MULT_STATS / FLAT_STATS)" % [path, str(upgrade.stat)])
		elif upgrade.stat == &"damage_taken_mult" and upgrade.value_per_level >= 0.0:
			problems.append("%s: damage_taken_mult needs a negative value_per_level (less damage)" % path)
		elif upgrade.stat != &"damage_taken_mult" and upgrade.value_per_level <= 0.0:
			problems.append("%s: value_per_level must be > 0 for %s" % [path, str(upgrade.stat)])


static func _check_curve(curve: SpawnCurveData, path: String, ids: Dictionary, problems: Array[String]) -> void:
	if curve.duration_minutes <= 0.0:
		problems.append("%s: duration_minutes must be > 0" % path)
	if curve.level_bonus_per_level < 0.0:
		problems.append("%s: level_bonus_per_level must be >= 0" % path)
	if curve.power_bonus < 0.0:
		problems.append("%s: power_bonus must be >= 0" % path)
	if curve.min_pressure <= 0.0:
		problems.append("%s: min_pressure must be > 0" % path)
	if curve.max_pressure < curve.min_pressure:
		problems.append("%s: max_pressure must be >= min_pressure" % path)
	if curve.waves.is_empty():
		problems.append("%s: spawn curve has no waves" % path)
	for i in curve.waves.size():
		var wave: SpawnWave = curve.waves[i]
		if wave == null:
			problems.append("%s: wave %d is empty" % [path, i])
			continue
		if wave.end_minute <= wave.start_minute:
			problems.append("%s: wave %d end_minute must be after start_minute" % [path, i])
		if wave.end_minute > curve.duration_minutes:
			problems.append("%s: wave %d ends after the curve duration" % [path, i])
		if wave.spawns_per_second <= 0.0:
			problems.append("%s: wave %d spawns_per_second must be > 0" % [path, i])
		if wave.max_alive < 1:
			problems.append("%s: wave %d max_alive must be >= 1" % [path, i])
		if wave.end_spawns_per_second != -1.0 and wave.end_spawns_per_second <= 0.0:
			problems.append("%s: wave %d end_spawns_per_second must be > 0 (or -1 for 'same')" % [path, i])
		if wave.end_max_alive != -1 and wave.end_max_alive < 1:
			problems.append("%s: wave %d end_max_alive must be >= 1 (or -1 for 'same')" % [path, i])
		if wave.pack_size < 1:
			problems.append("%s: wave %d pack_size must be >= 1" % [path, i])
		if wave.end_pack_size != -1 and wave.end_pack_size < 1:
			problems.append("%s: wave %d end_pack_size must be >= 1 (or -1 for 'same')" % [path, i])
		if not _has_id(ids, &"enemies", wave.enemy_id):
			problems.append("%s: wave %d enemy_id '%s' not found in enemies" % [path, i, str(wave.enemy_id)])


static func _check_level_curve(curve: LevelCurveData, path: String, problems: Array[String]) -> void:
	if curve.base_xp <= 0.0:
		problems.append("%s: base_xp must be > 0" % path)
	if curve.linear_per_level < 0.0:
		problems.append("%s: linear_per_level must be >= 0" % path)
	if curve.quad_per_level < 0.0:
		problems.append("%s: quad_per_level must be >= 0" % path)
