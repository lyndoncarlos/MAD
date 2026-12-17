class_name RunWorld
extends Node2D
## M1 run controller: owns the hero, spawner, pickups and UI, and wires the core loop:
## kill -> Sinag drops -> pick up -> level up -> choose upgrade -> repeat -> die -> restart.
##
## Fixed seed:  godot --path . -- --seed=12345
## Jump ahead (testing): godot --path . -- --start-minute=19.9
## Try weapons (testing):  godot --path . -- --weapons=kampilan:8,bamboo_spear:4  (id or id:level)
## Pick a hero (skips the select screen): godot --path . -- --hero=datu_kidlat
## Try the Nuno's mound (testing): godot --path . -- --mound
## Set the Balance meter (testing): godot --path . -- --balance=90
## Try passives (testing): godot --path . -- --passives=passive_salakot:5,passive_banig
## The world root must stay at the origin (projectiles use world coordinates).

const HERO_SCENE: PackedScene = preload("res://scenes/heroes/hero.tscn")
const MAP_SCENE: PackedScene = preload("res://scenes/maps/test_map.tscn")
const MAP_HALF_SIZE := 2048.0
const SPAWN_RING_RADIUS := 760.0
## How far pack members may scatter from the pack's anchor point (pixels).
const PACK_SPREAD := 70.0
const REST_HEAL := 30.0
const LEVEL_CURVE_ID := &"level_curve_default"
const SPAWN_CURVE_ID := &"chapter_01"
const ELITE_ID := &"tiyanak_alpha"
const HERB_HEAL := 25.0
const BOSS_ID := &"white_lady"
const SISTERS_ID := &"mangkukulam_sisters"
const SISTER_IDS: Array[StringName] = [&"mangkukulam_fire", &"mangkukulam_shadow", &"mangkukulam_poison"]
## Seconds to read the last sister's words before the choice opens.
const SISTERS_CHOICE_DELAY := 2.5
const CHAPTER_BOSS_ID := &"manananggal"
## Regular enemies this close vanish when a boss arrives.
const ARRIVAL_CLEAR_RADIUS := 450.0
const BOSS_LINES: Dictionary = {
	&"white_lady": "She still waits on Balete Drive.",
	&"mangkukulam_sisters": "Three healers, one accusation.",
	&"manananggal": "She once stood guard over this town.",
}
## Seal Fragments needed before the chapter boss can be restored.
const FRAGMENTS_TO_RESTORE := 2
const BOSS_SPAWN_DISTANCE := 300.0
## Big Sinag jackpot: this fraction of the current level's XP requirement (at least the minimum).
const BIG_XP_FRACTION := 0.5
const BIG_XP_MINIMUM := 10.0

@export var hero_id: StringName = &"tala"

## The hero picked on the select screen; kept for "retry", cleared for "new run".
static var chosen_hero: StringName = &""
## Menu routing that has to survive a scene reload (see ScreenRouter).
static var _selecting: bool = false
static var _went_home: bool = false
const HERO_ORDER: Array[StringName] = [&"tala", &"datu_kidlat", &"hassan"]

var run_time: float = 0.0
## Current spawn pressure multiplier (1.0 = as authored). Shown on the HUD for tuning.
var pressure: float = 1.0
var hero: Hero
var enemies: EnemyManager
var run_state: RunState
var director: RunDirector = RunDirector.new()
var chests_opened: int = 0
## The mini-boss fight in progress, else null.
var encounter: BossEncounter
## The ring holding the current fight, else null.
var arena: BossArena
var seal_fragments: int = 0
## The panic button (KAN-90).
var kalampag: KalampagCaster
## The Nuno's mound (KAN-91).
var mound: BlessingMound
## How the player has treated the spirits this run (KAN-92).
var balance: Balance
var _queued_banner: String = ""

var _planner: SpawnPlanner
var _spawn_curve: SpawnCurveData
var _baseline_dps: float = 1.0
var _peak_alive: int = 0
var _hud: Hud
var _level_up_menu: LevelUpMenu
var _game_over_screen: GameOverScreen
var _weapon_pool: Array = []  # weapons offered by level-ups (no evolutions)
var _all_weapons: Array = []  # every weapon, evolutions included (for chest evolution offers)
var _passive_pool: Array = []
var _menu_open: bool = false
var _game_over: bool = false
var _chests_pending: int = 0
var _rerolls_left: int = 0  # Lucky Talisman
var _boss_choice_pending: bool = false
var _boss_outcomes: Dictionary = {}  # encounter id -> "enraged", "banished" or "spared"
var _choice_delay: float = 0.0
var _boss_fights: Array[Dictionary] = []  # one entry per boss fight, for the run log
var _victory_title: String = "You survived the night"
var _banner_text: String = ""
var _banner_left: float = 0.0


func _ready() -> void:
	InputSetup.ensure_actions()
	UiTheme.install()
	var route: Dictionary = _resolve_screen()
	if route["screen"] != ScreenRouter.Screen.RUN and Sfx.service != null:
		Sfx.service.set_music(MusicDirector.Mode.MENU)
	match route["screen"]:
		ScreenRouter.Screen.HUB:
			_show_hub()
			return  # the scene reloads once a run is started
		ScreenRouter.Screen.HERO_SELECT:
			_show_hero_select()
			return
	hero_id = route["hero"]

	var run_seed: int = RngService.start_run(_resolve_seed())
	Enemy.combat_rng = RngService.rng()
	var hero_data := DataRegistry.get_data(&"heroes", hero_id) as HeroData
	var level_curve := DataRegistry.get_data(&"level_curves", LEVEL_CURVE_ID) as LevelCurveData
	var spawn_curve := DataRegistry.get_data(&"spawn_curves", SPAWN_CURVE_ID) as SpawnCurveData
	if hero_data == null or level_curve == null or spawn_curve == null:
		push_error("[RunWorld] missing required data; cannot start the run")
		return

	run_state = RunState.new(level_curve)
	_planner = SpawnPlanner.new(spawn_curve)
	_spawn_curve = spawn_curve
	_all_weapons = _all_weapon_data()
	_weapon_pool = _weapons_for_pool()
	_passive_pool = _passives_for_pool()
	RunLogger.start_run(hero_id, run_seed)

	add_child(MAP_SCENE.instantiate())
	enemies = EnemyManager.new()
	add_child(enemies)  # before the hero, so enemies move first each frame
	hero = HERO_SCENE.instantiate() as Hero
	var awakening: Dictionary = _awakening_bonuses()
	run_state.base_stats = awakening
	_rerolls_left = roundi(awakening.get(&"rerolls", 0.0))
	hero.max_hp_mult = 1.0 + float(awakening.get(&"max_hp_mult", 0.0))
	hero.setup(hero_data)
	_apply_passive_stats()
	hero.enemies = enemies
	add_child(hero)
	enemies.setup(hero)
	enemies.recycle_picker = _recycle_position
	enemies.enemy_died.connect(_on_enemy_died)
	enemies.enemy_escaped.connect(_on_enemy_escaped)
	hero.died.connect(_on_hero_died)
	hero.start_trait(run_state)
	_grant_weapon(hero_data.starting_weapon_id, 1)
	_baseline_dps = maxf(1.0, run_state.estimated_dps())
	kalampag = KalampagCaster.new()
	kalampag.setup(DataRegistry.get_data(&"kalampag", &"kalampag_default") as KalampagData, hero, enemies)
	add_child(kalampag)
	mound = BlessingMound.new()
	mound.setup(self, DataRegistry.get_data(&"blessings", &"nuno_mound") as BlessingData)
	add_child(mound)
	move_child(mound, 1)  # above the ground, under everything in play
	mound.answered.connect(_on_mound_answered)
	balance = Balance.new(DataRegistry.get_data(&"balance", &"balance_default") as BalanceData)
	var run_balance: Balance = balance
	Enemy.pacify_check = func(bonus: float) -> bool:
		var chance: float = run_balance.pacify_chance(bonus)
		return chance > 0.0 and RngService.next_float(&"balance") < chance
	var audio := RunAudio.new()
	audio.setup(self)
	add_child(audio)

	_build_ui()
	hero.damaged.connect(_on_hero_damaged)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--start-minute="):
			run_time = arg.trim_prefix("--start-minute=").to_float() * 60.0  # testing aid
		elif arg.begins_with("--weapons="):
			_grant_test_weapons(arg.trim_prefix("--weapons="))  # testing aid
		elif arg.begins_with("--passives="):
			_grant_test_passives(arg.trim_prefix("--passives="))  # testing aid
		elif arg.begins_with("--fragments="):
			seal_fragments = arg.trim_prefix("--fragments=").to_int()  # testing aid
		elif arg.begins_with("--balance="):
			balance.value = clampi(arg.trim_prefix("--balance=").to_int(), 0, 100)  # testing aid
		elif arg == "--mound":
			mound.place_now.call_deferred()  # testing aid
	mound.rules.skip_before(run_time)


func is_over() -> bool:
	return _game_over


func _physics_process(delta: float) -> void:
	if hero == null or _game_over:
		return
	# The clock holds at 20:00: the chapter ends with the chapter boss, not the timer.
	run_time = minf(run_time + delta, RunDirector.DURATION_SECONDS)
	if director.tick(delta):
		_show_banner("The Blood Moon sets", 2.0)
	hero.position = hero.position.clamp(
		Vector2(-MAP_HALF_SIZE, -MAP_HALF_SIZE), Vector2(MAP_HALF_SIZE, MAP_HALF_SIZE)
	)
	_hold_arena()
	if encounter != null:
		_boss_fights.back()["seconds"] += delta
	var alive: Dictionary = _alive_counts()
	var total_alive := 0
	for count in alive.values():
		total_alive += count
	_peak_alive = maxi(_peak_alive, total_alive)
	pressure = SpawnPressure.compute(run_state.level, run_state.estimated_dps(), _baseline_dps, _spawn_curve)
	pressure *= director.spawn_mult()
	hero.regen_mult = RunDirector.BOSS_REGEN_MULT if encounter != null else 1.0
	if encounter != null:
		pressure *= RunDirector.boss_spawn_mult(encounter.id)
	enemies.spawn_hp_mult = _spawn_curve.enemy_hp_mult(run_time / 60.0, run_state.evolution_count())
	enemies.spawn_damage_mult = _spawn_curve.enemy_damage_mult(run_time / 60.0)
	Enemy.burrow_speed_mult = director.burrow_speed_mult(run_time)
	Enemy.unrest_speed_mult = balance.speed_mult()
	for order in _planner.plan(delta, RunDirector.spawn_time(run_time), alive, pressure):
		_spawn_order(order)
	_let_thieves_steal()
	for i in director.take_due_elites(run_time):
		_spawn_elite()
	if encounter == null:  # a fight still going delays the next one
		var due: StringName = director.take_due_boss(run_time)
		if due != &"":
			_spawn_boss(due)
	if _choice_delay > 0.0:
		_choice_delay -= delta
		if _choice_delay <= 0.0:
			_boss_choice_pending = true
			_try_open_level_up.call_deferred()
	if _banner_left > 0.0:
		_banner_left -= delta
	elif _queued_banner != "":
		_show_banner(_queued_banner, 3.0)
		_queued_banner = ""


# ---------------------------------------------------------------- spawning

func _alive_counts() -> Dictionary:
	return enemies.alive_counts()


func _spawn_order(order: SpawnOrder) -> void:
	var enemy_data := DataRegistry.get_data(&"enemies", order.enemy_id) as EnemyData
	if enemy_data == null:
		return
	# One anchor point per pack; members are scattered around it.
	var angle: float = RngService.float_range(0.0, TAU, RunRng.SPAWN)
	var distance: float = SPAWN_RING_RADIUS
	if enemy_data.spawn_style == EnemyData.SpawnStyle.BURROW:
		distance = RngService.float_range(
			enemy_data.burrow_min_distance, enemy_data.burrow_max_distance, RunRng.SPAWN
		)
	var anchor: Vector2 = hero.global_position + SpawnPlanner.ring_offset(angle, distance)
	for i in order.count:
		var offset := Vector2.ZERO
		if order.count > 1:
			offset = Vector2(
				RngService.float_range(-PACK_SPREAD, PACK_SPREAD, RunRng.SPAWN),
				RngService.float_range(-PACK_SPREAD, PACK_SPREAD, RunRng.SPAWN)
			)
		_spawn_enemy(enemy_data, anchor + offset)


## Where a far-off enemy is re-placed: the same ring (or burrow distance) a fresh spawn would use,
## drawn from the seeded spawn stream so recycling stays reproducible.
func _recycle_position(enemy_data: EnemyData) -> Vector2:
	var angle: float = RngService.float_range(0.0, TAU, RunRng.SPAWN)
	var distance: float = SPAWN_RING_RADIUS
	if enemy_data.spawn_style == EnemyData.SpawnStyle.BURROW:
		distance = RngService.float_range(
			enemy_data.burrow_min_distance, enemy_data.burrow_max_distance, RunRng.SPAWN
		)
	return hero.global_position + SpawnPlanner.ring_offset(angle, distance)


## Gatui snatches loose Sinag near it. Runs a few times a second; thieves are rare.
func _let_thieves_steal() -> void:
	if Engine.get_physics_frames() % 10 != 0:
		return
	var thieves: Array[Enemy] = enemies.thieves()
	if thieves.is_empty():
		return
	var pickups: Array = get_tree().get_nodes_in_group(&"pickups")
	for thief in thieves:
		var was_fleeing: bool = thief.is_fleeing()
		SinagThief.steal(thief, pickups)
		if thief.is_fleeing() and not was_fleeing:
			_show_banner("A %s is escaping with your Sinag! Catch it!" % thief.data.display_name, 4.0)


func _spawn_elite() -> void:
	var elite_data := DataRegistry.get_data(&"enemies", ELITE_ID) as EnemyData
	if elite_data == null:
		return
	var angle: float = RngService.float_range(0.0, TAU, RunRng.SPAWN)
	var elite: Enemy = enemies.spawn(elite_data, (
		hero.global_position + SpawnPlanner.ring_offset(angle, SPAWN_RING_RADIUS)
	).clamp(Vector2(-MAP_HALF_SIZE, -MAP_HALF_SIZE), Vector2(MAP_HALF_SIZE, MAP_HALF_SIZE)))
	Sfx.play(&"elite_arrive")
	elite.hp *= RunDirector.elite_hp_mult(director.elites_spawned())
	_show_banner("An elite approaches: %s" % elite_data.display_name, 3.0)


func _spawn_boss(encounter_id: StringName) -> void:
	var sisters: bool = encounter_id == SISTERS_ID
	var ids: Array[StringName] = [BOSS_ID]
	if sisters:
		ids = SISTER_IDS
	var title: String = "White Lady of Balete"
	if sisters:
		title = "Mangkukulam Sisters"
	elif encounter_id == CHAPTER_BOSS_ID:
		ids = [CHAPTER_BOSS_ID]
		title = "Mother Manananggal"
	var angle: float = RngService.float_range(0.0, TAU, RunRng.SPAWN)
	encounter = BossEncounter.new(encounter_id, title)
	for i in ids.size():
		var data := DataRegistry.get_data(&"enemies", ids[i]) as BossData
		var where: Vector2 = (hero.global_position + SpawnPlanner.ring_offset(angle + TAU * i / ids.size(), BOSS_SPAWN_DISTANCE)).clamp(
			Vector2(-MAP_HALF_SIZE, -MAP_HALF_SIZE), Vector2(MAP_HALF_SIZE, MAP_HALF_SIZE)
		)
		var member: BossEnemy
		if sisters:
			member = Sister.new()
		elif encounter_id == CHAPTER_BOSS_ID:
			member = Manananggal.new()
		else:
			member = WhiteLady.new()
		encounter.add(enemies.add_boss(member, data, where))
		if member is Manananggal:
			_prepare_chapter_boss(member)
	encounter.one_knelt.connect(_on_boss_knelt)
	encounter.all_knelt.connect(_on_all_knelt)
	encounter.defeated.connect(_on_boss_slain)
	_scale_and_record()
	_open_arena()
	_play_intro()


## Fits boss HP to the build, and starts this fight's log entry.
func _scale_and_record() -> void:
	var dps: float = run_state.estimated_dps()
	var mult: float = 1.0
	for member in encounter.living():
		mult = BossScaling.hp_mult(dps, member.boss_data().reference_dps, member.boss_data().hp_scaling_power)
		member.scale_hp(mult)
	_boss_fights.append({
		"boss": str(encounter.id), "minute": snappedf(run_time / 60.0, 0.1), "level": run_state.level,
		"dps": snappedf(dps, 0.1), "hp_mult": snappedf(mult, 0.01),
		"seconds": 0.0, "damage_taken": 0.0, "outcome": "unfinished",
	})


func _on_hero_damaged(amount: float) -> void:
	Sfx.play(&"hero_hurt")
	if encounter != null:
		_boss_fights.back()["damage_taken"] += amount


## The log entries, with the final outcomes filled in.
func _boss_fight_log() -> Array:
	for fight in _boss_fights:
		var outcome: String = _boss_outcomes.get(StringName(fight["boss"]), "")
		fight["outcome"] = outcome if outcome != "" else "unfinished"
		fight["seconds"] = snappedf(fight["seconds"], 0.1)
	return _boss_fights


## Clears the nearby crowd and raises the ring around where the hero stands.
func _open_arena() -> void:
	enemies.clear_around(hero.global_position, ARRIVAL_CLEAR_RADIUS)
	_close_arena()
	arena = BossArena.new()
	arena.position = hero.position
	add_child(arena)
	move_child(arena, 0)  # drawn under everything in play


func _close_arena() -> void:
	if arena != null:
		arena.queue_free()
		arena = null


func _hold_arena() -> void:
	if arena == null:
		return
	if encounter == null:
		_close_arena()
		return
	hero.position = arena.keep_inside(hero.position, Hero.DRAW_RADIUS)
	for member in encounter.living():
		member.position = arena.keep_inside(member.position, member.data.radius)


func _play_intro() -> void:
	Sfx.play(&"boss_intro")
	var members: Array[BossEnemy] = encounter.living()
	var middle := Vector2.ZERO
	for member in members:
		middle += member.position / members.size()
	var intro := BossIntro.new()
	add_child(intro)
	# Three sisters stand around the hero, so there is nowhere in particular to pan to.
	var pan: Vector2 = middle - hero.position if members.size() == 1 else Vector2.ZERO
	intro.setup(encounter.title, BOSS_LINES[encounter.id], hero.get_node_or_null(^"Camera2D") as Camera2D, pan)
	intro.finished.connect(func() -> void:
		if _game_over:
			return  # the hero died under the name card; the results screen owns the pause
		_menu_open = false
		get_tree().paused = false
		_try_open_level_up.call_deferred()
	)
	_menu_open = true  # holds back level-up menus until the intro ends
	get_tree().paused = true


func _prepare_chapter_boss(boss: Manananggal) -> void:
	boss.can_kneel = seal_fragments >= FRAGMENTS_TO_RESTORE
	boss.map_half = MAP_HALF_SIZE
	boss.called.connect(func(points: PackedVector2Array) -> void:
		var tiyanak := DataRegistry.get_data(&"enemies", &"tiyanak") as EnemyData
		for point in points:
			_spawn_enemy.call_deferred(tiyanak, point)
	)
	boss.phase_changed.connect(func(stage: int) -> void:
		_close_arena()  # the hunt for her lower half needs the whole map
		_show_banner("She flies off to split! Find her lower half and salt it" if stage == 2 else "She grows desperate", 4.0)
	)
	boss.salted.connect(func() -> void: _show_banner("Salted! She falls", 3.0))


func _on_boss_knelt(boss: BossEnemy) -> void:
	Sfx.play(&"boss_kneel")
	if boss is Sister:
		_show_banner("\"%s\"" % (boss as Sister).sister_data().kneel_line, 4.0)


func _on_all_knelt() -> void:
	if encounter.id == SISTERS_ID:
		_choice_delay = SISTERS_CHOICE_DELAY
		return
	_boss_choice_pending = true
	_try_open_level_up.call_deferred()  # let the hit that did it finish first


func _present_boss_choice() -> void:
	var sisters: bool = encounter.id == SISTERS_ID
	var options: Array[Dictionary] = [
		{"kind": "boss_banish", "id": str(encounter.id), "level": 0,
			"title": "Banish them" if sisters else "Banish her", "subtitle": "End the haunting",
			"description": "They rise x2 stronger. Defeat all three for two chests" if sisters
				else "She rises x3 stronger. Defeat her for a chest"},
		{"kind": "boss_spare", "id": str(encounter.id), "level": 0,
			"title": "Hear them" if sisters else "Spare her",
			"subtitle": "They were wrongly accused" if sisters else "Hear her out",
			"description": "Seal Fragment, full heal, nearby enemies vanish. No chest"},
	]
	if encounter.id == CHAPTER_BOSS_ID:
		options[0]["title"] = "End her"
		options[0]["description"] = "She rises x2 stronger and fights to the death"
		options[1]["title"] = "Restore her"
		options[1]["subtitle"] = "Use the two Seal Fragments"
		options[1]["description"] = "Maria is freed. The chapter is won"
	_menu_open = true
	get_tree().paused = true
	_level_up_menu.present(options, 0, "%s %s" % [encounter.title, "kneel" if sisters else "kneels"])


## `spare`: Seal Fragment, full heal and a cleared area. Otherwise they get up enraged and the
## chests come only when all are defeated.
func _resolve_boss(spare: bool) -> void:
	_boss_outcomes[encounter.id] = "spared" if spare else "enraged"
	if encounter.id != CHAPTER_BOSS_ID:
		_change_balance(balance.data.spare if spare else balance.data.banish)
	RunLogger.record_build_choice(&"boss", StringName("%s_%s" % [encounter.id, "spared" if spare else "banished"]), 1)
	if not spare:
		encounter.enrage()
		_show_banner("%s %s enraged!" % [encounter.title, "are" if encounter.id == SISTERS_ID else "is"], 3.0)
		return
	if encounter.id == CHAPTER_BOSS_ID:
		_victory_title = "Maria is free"
		for member in encounter.living():
			enemies.remove(member)
		encounter = null
		_on_run_won.call_deferred()  # after the menu has closed
		return
	seal_fragments += 1
	hero.heal(hero.max_hp())
	var members: Array[BossEnemy] = encounter.living()
	enemies.clear_around(hero.global_position, members[0].boss_data().spare_clear_radius)
	for member in members:
		enemies.remove(member)
	_show_banner("You receive a Seal Fragment", 3.0)
	encounter = null


func _on_boss_slain() -> void:
	if encounter.id == CHAPTER_BOSS_ID:
		_boss_outcomes[encounter.id] = "defeated"
		encounter = null
		_on_run_won.call_deferred()
		return
	var chests: int = 2 if encounter.id == SISTERS_ID else 1
	_boss_outcomes[encounter.id] = "banished"
	chests_opened += chests
	_chests_pending += chests
	_show_banner("%s %s banished" % [encounter.title, "are" if encounter.id == SISTERS_ID else "is"], 3.0)
	encounter = null
	_try_open_level_up.call_deferred()


func _on_mound_answered(outcome: BlessingRules.Outcome) -> void:
	var blessed: bool = outcome == BlessingRules.Outcome.BLESSED
	_change_balance(balance.data.blessing if blessed else balance.data.trample)


## A new state is announced once whatever the banner is saying now has been read.
func _change_balance(points: int) -> void:
	var before: Balance.State = balance.state()
	balance.change(points)
	if balance.state() != before:
		_queued_banner = Balance.announcement(balance.state())


func show_banner(text: String, seconds: float) -> void:
	_show_banner(text, seconds)


func _show_banner(text: String, seconds: float) -> void:
	_banner_text = text
	_banner_left = seconds


## Text for the HUD banner ("" when nothing to say).
func banner() -> String:
	if _banner_left <= 0.0:
		return ""
	return _banner_text


func _spawn_enemy(enemy_data: EnemyData, where: Vector2) -> void:
	enemies.spawn(enemy_data, where.clamp(
		Vector2(-MAP_HALF_SIZE, -MAP_HALF_SIZE), Vector2(MAP_HALF_SIZE, MAP_HALF_SIZE)
	))


func _on_enemy_escaped(enemy: Enemy) -> void:
	_show_banner("The %s got away with %d Sinag" % [enemy.data.display_name, roundi(enemy.stolen_xp)], 3.0)


func _on_enemy_died(enemy: Enemy) -> void:
	run_state.kills += 1  # a pacified spirit still counts towards Anito Essence
	if enemy.pacified:
		balance.pacified += 1
		var spirit := PacifiedSpirit.new()
		spirit.setup(enemy)
		add_child(spirit)
	elif director.add_kills(1):
		_show_banner("BLOOD MOON! Faster hordes, double Sinag", 3.0)
	if enemy is BossEnemy:
		return  # the encounter's reward replaces the usual drops
	var pickup := SinagPickup.new()
	var sinag_mult: float = balance.data.pacified_sinag_mult if enemy.pacified else 1.0
	pickup.value = enemy.data.xp_value * director.xp_mult() * sinag_mult + enemy.stolen_xp
	pickup.hero = hero
	# Drop scatter uses the LOOT stream so it never disturbs the spawn sequence.
	pickup.position = enemy.position + Vector2(
		RngService.float_range(-6.0, 6.0, RunRng.LOOT),
		RngService.float_range(-6.0, 6.0, RunRng.LOOT)
	)
	pickup.collected.connect(_on_sinag_collected)
	add_child(pickup)
	var drop: int = RunDirector.drop_for(enemy.data.is_elite, RngService.next_float(RunRng.LOOT), run_time)
	if drop != RunDirector.Drop.NONE:
		var item := ItemPickup.new()
		item.drop = drop
		item.hero = hero
		item.position = enemy.position
		item.collected.connect(_on_item_collected)
		add_child(item)


func _on_item_collected(drop: int) -> void:
	match drop:
		RunDirector.Drop.HERB:
			Sfx.play(&"pickup_herb")
			hero.heal(HERB_HEAL)
		RunDirector.Drop.MAGNET:
			Sfx.play(&"pickup_magnet")
			for node in get_tree().get_nodes_in_group(&"pickups"):
				if node is SinagPickup or node is ItemPickup:
					node.attract()
			_show_banner("Sinag magnet!", 1.5)
		RunDirector.Drop.BIG_XP:
			Sfx.play(&"pickup_big_sinag")
			run_state.add_xp(maxf(BIG_XP_MINIMUM, run_state.xp_needed() * BIG_XP_FRACTION))
			_show_banner("Big Sinag!", 1.5)
			_try_open_level_up()
		RunDirector.Drop.CHEST:
			Sfx.play(&"pickup_chest")
			chests_opened += 1
			_chests_pending += 1
			_try_open_level_up()


# ---------------------------------------------------------------- levelling

func _on_sinag_collected(amount: float) -> void:
	if _game_over:
		return
	Sfx.play(&"pickup_sinag")
	run_state.add_xp(amount)
	_try_open_level_up()


func _try_open_level_up() -> void:
	if _menu_open or _game_over:
		return
	if _boss_choice_pending:
		_boss_choice_pending = false
		_present_boss_choice()
		return
	var from_chest := false
	if run_state.pending_level_ups > 0:
		run_state.pending_level_ups -= 1
		Sfx.play(&"level_up")
	elif _chests_pending > 0:
		_chests_pending -= 1
		from_chest = true
	else:
		return
	_menu_open = true
	var options: Array[Dictionary]
	if from_chest:
		options = LevelUpPool.build_chest_options(
			run_state, _all_weapons, _weapon_pool, _passive_pool, RngService.rng(), 3
		)
	else:
		options = LevelUpPool.build_options(run_state, _weapon_pool, _passive_pool, RngService.rng(), 3)
	get_tree().paused = true
	if from_chest:
		_level_up_menu.present(options, run_state.level, "Chest reward! Choose one")
	else:
		_present_level_up(options)


func _present_level_up(options: Array[Dictionary]) -> void:
	_level_up_menu.present(options, run_state.level - run_state.pending_level_ups, "", 0, _rerolls_left)


## Only the level-up menu shows the button; chests and boss choices are presented without it.
func _on_reroll_requested() -> void:
	if _rerolls_left <= 0 or not _menu_open or _game_over:
		return
	_rerolls_left -= 1
	_present_level_up(LevelUpPool.build_options(run_state, _weapon_pool, _passive_pool, RngService.rng(), 3))


## Owned Spirit Awakening bonuses, read once at run start. "--awakening=vitality:5" replaces them
## for testing; headless runs (benchmarks, simulations) get none unless the flag is given.
func _awakening_bonuses() -> Dictionary:
	var all: Array = []
	for id in _sorted_ids(&"awakenings"):
		all.append(DataRegistry.get_data(&"awakenings", id))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--awakening="):
			return Awakenings.bonuses(all, Awakenings.parse_levels(arg.trim_prefix("--awakening="), all))
	if DisplayServer.get_name() == "headless":
		return {}
	return Awakenings.bonuses(all, SaveService.data.awakenings)


func _on_option_chosen(option: Dictionary) -> void:
	if _game_over:
		return
	var kind: String = option["kind"]
	var id := StringName(option["id"])
	var new_level: int = option["level"]
	match kind:
		"weapon":
			_grant_weapon(id, new_level)
		"evolution":
			_evolve_weapon(StringName(option["replaces"]), id)
		"passive":
			var passive := DataRegistry.get_data(&"upgrades", id) as UpgradeData
			if passive != null:
				run_state.set_passive(passive, new_level)
				_apply_passive_stats()
				RunLogger.record_build_choice(&"passive", id, new_level)
		"heal":
			hero.heal(REST_HEAL)
		"boss_banish":
			_resolve_boss(false)
		"boss_spare":
			_resolve_boss(true)
	_menu_open = false
	get_tree().paused = false
	_try_open_level_up.call_deferred()  # several level-ups may be queued


func _grant_weapon(weapon_id: StringName, level: int) -> void:
	var weapon_data := DataRegistry.get_data(&"weapons", weapon_id) as WeaponData
	if weapon_data == null:
		return
	run_state.set_weapon(weapon_data, level)
	hero.set_weapon(weapon_data, level, run_state)
	RunLogger.record_build_choice(&"weapon", weapon_id, level)


## Replaces an owned weapon with its evolution, in the same slot.
func _evolve_weapon(old_id: StringName, new_id: StringName) -> void:
	var evolved := DataRegistry.get_data(&"weapons", new_id) as WeaponData
	if evolved == null:
		return
	run_state.replace_weapon(old_id, evolved, 1)
	hero.remove_weapon(old_id)
	hero.set_weapon(evolved, 1, run_state)
	RunLogger.record_build_choice(&"evolution", new_id, 1)
	Sfx.play(&"evolution")
	_show_banner("%s awakens!" % evolved.display_name, 2.5)


## Pushes passive stats onto the hero. Weapons read damage and area from run_state themselves.
func _apply_passive_stats() -> void:
	hero.speed_mult = run_state.stat_mult(&"move_speed_mult")
	hero.pickup_mult = run_state.stat_mult(&"pickup_radius_mult")
	hero.damage_taken_mult = run_state.stat_mult(&"damage_taken_mult")
	hero.hp_regen = run_state.stat_total(&"hp_regen")


## Testing aid: "kampilan:8,bamboo_spear" grants each weapon at that level (default 1).
## Granted after the baseline DPS is taken, so spawn pressure rises as it would in a real run.
func _grant_test_weapons(spec: String) -> void:
	for entry in spec.split(",", false):
		var parts: PackedStringArray = entry.strip_edges().split(":")
		var weapon_id := StringName(parts[0])
		var weapon_data := DataRegistry.get_data(&"weapons", weapon_id) as WeaponData
		if weapon_data == null:
			push_warning("[RunWorld] --weapons: unknown weapon '%s'" % parts[0])
			continue
		var level: int = parts[1].to_int() if parts.size() > 1 else 1
		_grant_weapon(weapon_id, clampi(level, 1, weapon_data.max_level))


## Testing aid: "passive_salakot:5,passive_banig" grants each passive at that level (default 1).
func _grant_test_passives(spec: String) -> void:
	for entry in spec.split(",", false):
		var parts: PackedStringArray = entry.strip_edges().split(":")
		var passive := DataRegistry.get_data(&"upgrades", StringName(parts[0])) as UpgradeData
		if passive == null:
			push_warning("[RunWorld] --passives: unknown passive '%s'" % parts[0])
			continue
		var level: int = parts[1].to_int() if parts.size() > 1 else 1
		run_state.set_passive(passive, clampi(level, 1, passive.max_level))
		RunLogger.record_build_choice(&"passive", passive.id, level)
	_apply_passive_stats()


func _all_weapon_data() -> Array:
	var result: Array = []
	for id in _sorted_ids(&"weapons"):
		result.append(DataRegistry.get_data(&"weapons", id))
	return result


## Weapons level-ups can offer: everything except evolutions (those come from chests).
func _weapons_for_pool() -> Array:
	var result: Array = []
	for weapon in _all_weapon_data():
		if not (weapon as WeaponData).is_evolution:
			result.append(weapon)
	return result


func _passives_for_pool() -> Array:
	var result: Array = []
	for id in _sorted_ids(&"upgrades"):
		var upgrade := DataRegistry.get_data(&"upgrades", id) as UpgradeData
		if upgrade != null and upgrade.kind == UpgradeData.Kind.PASSIVE_STAT:
			result.append(upgrade)
	return result


## Sorted so the pool order (and therefore a seeded run) never depends on file order.
func _sorted_ids(category: StringName) -> Array:
	var ids: Array = DataRegistry.ids(category)
	ids.sort()
	return ids


# ---------------------------------------------------------------- game over

func _on_hero_died() -> void:
	if _game_over:
		return
	_game_over = true
	_level_up_menu.visible = false  # it may have opened on the same frame
	Sfx.play(&"sting_death")
	var cause: String = str(hero.last_damage_source)
	if cause.is_empty():
		cause = "unknown"
	var essence: Dictionary = _pay_out(false)
	RunLogger.end_run(cause, run_state.level, run_state.kills, {
		"peak_alive": _peak_alive,
		"final_pressure": snappedf(pressure, 0.01),
		"blood_moons": director.blood_moons_triggered,
		"chests_opened": chests_opened,
		"white_lady": _boss_outcomes.get(BOSS_ID, ""),
		"sisters": _boss_outcomes.get(SISTERS_ID, ""),
		"manananggal": _boss_outcomes.get(CHAPTER_BOSS_ID, ""),
		"boss_fights": _boss_fight_log(),
		"seal_fragments": seal_fragments,
		"kalampag": {"uses": kalampag.kalampag.uses, "beats_hit": kalampag.kalampag.beats_hit},
		"mounds": mound.rules.log_counts(),
		"balance": {"final": balance.value, "pacified": balance.pacified},
		"estimated_dps": snappedf(run_state.estimated_dps(), 0.1),
		"baseline_dps": snappedf(_baseline_dps, 0.1),
	})
	get_tree().paused = true
	_game_over_screen.present({
		"cause": cause,
		"essence": essence,
		"time": run_time,
		"level": run_state.level,
		"kills": run_state.kills,
		"seed": RngService.current_seed,
		"seal_fragments": seal_fragments,
	})


func _on_run_won() -> void:
	if _game_over:
		return
	_game_over = true
	_level_up_menu.visible = false
	Sfx.play(&"sting_win")
	var essence: Dictionary = _pay_out(true)
	RunLogger.end_run("victory", run_state.level, run_state.kills, {
		"peak_alive": _peak_alive,
		"blood_moons": director.blood_moons_triggered,
		"chests_opened": chests_opened,
		"white_lady": _boss_outcomes.get(BOSS_ID, ""),
		"sisters": _boss_outcomes.get(SISTERS_ID, ""),
		"manananggal": _boss_outcomes.get(CHAPTER_BOSS_ID, ""),
		"boss_fights": _boss_fight_log(),
		"seal_fragments": seal_fragments,
		"kalampag": {"uses": kalampag.kalampag.uses, "beats_hit": kalampag.kalampag.beats_hit},
		"mounds": mound.rules.log_counts(),
		"balance": {"final": balance.value, "pacified": balance.pacified},
		"estimated_dps": snappedf(run_state.estimated_dps(), 0.1),
		"baseline_dps": snappedf(_baseline_dps, 0.1),
	})
	get_tree().paused = true
	_game_over_screen.present({
		"title": _victory_title,
		"cause": "",
		"won": true,
		"essence": essence,
		"time": run_time,
		"level": run_state.level,
		"kills": run_state.kills,
		"seed": RngService.current_seed,
		"seal_fragments": seal_fragments,
	})


## Works out the run's Anito Essence and saves it together with the run's stats.
func _pay_out(won: bool) -> Dictionary:
	var rates := DataRegistry.get_data(&"rewards", &"essence_default") as EssenceData
	var reward: Dictionary = EssenceReward.compute(rates, run_time, run_state.kills, _boss_outcomes)
	SaveService.record_run(hero_id, won, run_time, run_state.kills, reward["total"])
	reward["balance"] = SaveService.data.essence
	reward["saved"] = SaveService.enabled
	return reward


func _on_restart_requested(same_seed: bool) -> void:
	RngService.queued_seed = RngService.current_seed if same_seed else RngService.FORCE_RANDOM
	if not same_seed:
		chosen_hero = &""  # back to the Bahay Kubo
		_selecting = false
		_went_home = true
	get_tree().paused = false
	get_tree().reload_current_scene()


# ---------------------------------------------------------------- setup helpers

func _build_ui() -> void:
	_hud = Hud.new()
	add_child(_hud)
	_hud.setup(self)

	_level_up_menu = LevelUpMenu.new()
	add_child(_level_up_menu)
	_level_up_menu.option_chosen.connect(_on_option_chosen)
	_level_up_menu.reroll_requested.connect(_on_reroll_requested)

	_game_over_screen = GameOverScreen.new()
	add_child(_game_over_screen)
	_game_over_screen.restart_requested.connect(_on_restart_requested)


func _resolve_screen() -> Dictionary:
	var flag_hero: StringName = &""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--hero="):
			var wanted := StringName(arg.trim_prefix("--hero="))
			if DataRegistry.get_data(&"heroes", wanted) != null:
				flag_hero = wanted
			else:
				push_warning("[RunWorld] unknown hero '%s'" % wanted)
	return ScreenRouter.resolve(flag_hero, chosen_hero, _selecting, _went_home, DisplayServer.get_name() == "headless", hero_id)


func _show_hub() -> void:
	var names: Dictionary = {}
	for id in HERO_ORDER:
		names[id] = (DataRegistry.get_data(&"heroes", id) as HeroData).display_name
	var hub := HubScreen.new()
	hub.setup(SaveService.data, names)
	hub.enter_night.connect(func() -> void:
		_selecting = true
		get_tree().reload_current_scene.call_deferred()
	)
	hub.open_store.connect(_open_store.bind(hub))
	hub.audio_changed.connect(func(music: float, sfx: float, muted: bool) -> void:
		SaveService.set_audio(music, sfx, muted)
		if Sfx.service != null:
			Sfx.service.apply_settings()
	)
	hub.quit_requested.connect(func() -> void: get_tree().quit())
	add_child(hub)


func _show_hero_select() -> void:
	var options: Array[Dictionary] = []
	for id in HERO_ORDER:
		var data := DataRegistry.get_data(&"heroes", id) as HeroData
		var weapon := DataRegistry.get_data(&"weapons", data.starting_weapon_id) as WeaponData
		options.append({
			"id": str(id),
			"title": data.display_name,
			"subtitle": "%s - %s" % [data.regional_title, weapon.display_name],
			"description": "%s\n%s" % [data.trait_description, Awakenings.hero_stats_text(data, _awakening_bonuses())],
		})
	var menu := LevelUpMenu.new()
	add_child(menu)
	menu.option_chosen.connect(func(option: Dictionary) -> void:
		chosen_hero = StringName(option["id"])
		SaveService.set_last_hero(chosen_hero)
		get_tree().reload_current_scene.call_deferred()
	)
	menu.present(options, 0, "Choose your hero", maxi(HERO_ORDER.find(SaveService.data.last_hero), 0))
	menu.enable_back()
	menu.back_requested.connect(func() -> void:
		_selecting = false
		get_tree().reload_current_scene.call_deferred()
	)


func _open_store(hub: HubScreen) -> void:
	hub.visible = false
	var upgrades: Array = []
	for id in _sorted_ids(&"awakenings"):
		upgrades.append(DataRegistry.get_data(&"awakenings", id))
	var store := StoreScreen.new()
	store.setup(SaveService, upgrades)
	store.closed.connect(func() -> void: get_tree().reload_current_scene.call_deferred())
	add_child(store)


## Seed priority: a queued restart request, then "--seed=N" on the command line, else random.
func _resolve_seed() -> int:
	var queued: int = RngService.queued_seed
	RngService.queued_seed = RngService.NO_QUEUED
	if queued >= 0:
		return queued
	if queued == RngService.FORCE_RANDOM:
		return -1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			var value: String = arg.trim_prefix("--seed=")
			if value.is_valid_int():
				return value.to_int()
			push_warning("[RunWorld] ignoring invalid seed '%s'" % value)
	return -1
