class_name BlessingMound
extends Node2D
signal answered(outcome: BlessingRules.Outcome)
## Puts the Nuno's mound into the run (KAN-91): places and draws it, and applies the blessing or
## the curse. Its parent must be the run, at the world origin. Pausable.

const STILL_SPEED := 5.0
const FADE_SECONDS := 1.5
## Kept this far inside the map edge.
const EDGE_MARGIN := 160.0
## With --mound, the first one appears this close.
const TEST_DISTANCE := 230.0

var rules: BlessingRules
var _world: RunWorld
var _fade_left: float = 0.0
var _broken: bool = false
var _passage_left: float = 0.0
var _curse_left: float = 0.0
var _clock: float = 0.0


func setup(world: RunWorld, data: BlessingData) -> void:
	_world = world
	rules = BlessingRules.new(data)
	Enemy.world_speed_mult = 1.0


## True while there is a mound the player can still answer (for the HUD arrow).
func is_waiting() -> bool:
	return rules.active


## Testing aid.
func place_now() -> void:
	rules.begin()
	_place(TEST_DISTANCE, TEST_DISTANCE)


func _place(min_distance: float, max_distance: float) -> void:
	var angle: float = RngService.float_range(0.0, TAU, RunRng.MISC)
	var distance: float = RngService.float_range(min_distance, max_distance, RunRng.MISC)
	var limit := Vector2.ONE * (RunWorld.MAP_HALF_SIZE - EDGE_MARGIN)
	var hero_at: Vector2 = _world.hero.position
	position = hero_at + Vector2.RIGHT.rotated(angle) * distance
	if position != position.clamp(-limit, limit):  # off the map: use the inward side instead
		var inward: Vector2 = -hero_at.normalized() if hero_at != Vector2.ZERO else Vector2.RIGHT
		position = (hero_at + inward * distance).clamp(-limit, limit)
	_broken = false
	_fade_left = 0.0


func _physics_process(delta: float) -> void:
	if _world == null or _world.is_over():
		return
	_clock += delta
	_tick_effects(delta)
	var boss_fight: bool = _world.encounter != null
	if boss_fight:
		rules.postpone()
	if rules.take_due(_world.run_time, boss_fight):
		_place(rules.data.min_distance, rules.data.max_distance)
		_world.show_banner("A Nuno's mound has risen. Ask before you pass", 4.0)
	var hero: Hero = _world.hero
	var still: bool = hero.velocity.length() < STILL_SPEED
	match rules.tick(delta, hero.position.distance_to(position), still):
		BlessingRules.Outcome.BLESSED:
			_fade_left = FADE_SECONDS
			apply_blessing(BlessingRules.pick(RngService.next_float(RunRng.MISC)))
			answered.emit(BlessingRules.Outcome.BLESSED)
		BlessingRules.Outcome.TRAMPLED:
			_fade_left = FADE_SECONDS
			_broken = true
			apply_curse()
			answered.emit(BlessingRules.Outcome.TRAMPLED)
		BlessingRules.Outcome.IGNORED:
			_fade_left = FADE_SECONDS
			_world.show_banner("The mound sinks back into the earth", 2.0)
	_fade_left = maxf(0.0, _fade_left - delta)
	queue_redraw()


func _tick_effects(delta: float) -> void:
	_passage_left = maxf(0.0, _passage_left - delta)
	_curse_left = maxf(0.0, _curse_left - delta)
	Enemy.world_speed_mult = rules.data.passage_speed if _passage_left > 0.0 else 1.0
	_world.hero.curse_mult = rules.data.curse_speed if _curse_left > 0.0 else 1.0


func apply_blessing(blessing: BlessingRules.Blessing) -> void:
	Sfx.play(&"blessing")
	var hero: Hero = _world.hero
	match blessing:
		BlessingRules.Blessing.LUNAS:
			hero.heal(hero.max_hp() * rules.data.heal_share)
			_world.show_banner("Lunas: the Nuno heals you", 3.0)
		BlessingRules.Blessing.BIYAYA:
			for node in get_tree().get_nodes_in_group(&"pickups"):
				if node is SinagPickup or node is ItemPickup:
					node.attract()
			_world.kalampag.kalampag.recharge()
			_world.show_banner("Biyaya: your Sinag comes to you and Kalampag is ready", 3.0)
		BlessingRules.Blessing.DAAN:
			_passage_left = rules.data.passage_seconds
			_world.show_banner("Daan: the Nuno grants you safe passage", 3.0)


func apply_curse() -> void:
	Sfx.play(&"curse")
	_curse_left = rules.data.curse_seconds
	var enemy_data := DataRegistry.get_data(&"enemies", rules.data.curse_enemy_id) as EnemyData
	if enemy_data != null:
		var half := Vector2.ONE * RunWorld.MAP_HALF_SIZE
		for i in rules.data.curse_enemy_count:
			var offset := Vector2.RIGHT.rotated(TAU * i / rules.data.curse_enemy_count) * rules.data.curse_enemy_distance
			_world.enemies.spawn(enemy_data, (position + offset).clamp(-half, half))
	_world.show_banner("You stepped on the Nuno's home. You are cursed!", 4.0)


func _draw() -> void:
	if rules == null:
		return
	var font: Font = ThemeDB.fallback_font
	if _world.hero != null:
		var above: Vector2 = _world.hero.position - position + Vector2(-100.0, -46.0)
		var status := ""
		var tint := Color(1.0, 0.95, 0.6)
		if rules.active and rules.asked > 0.0:
			status = "Tabi-tabi po..."
		elif _curse_left > 0.0:
			status = "Cursed %d" % ceili(_curse_left)
			tint = Color(0.85, 0.55, 1.0)
		elif _passage_left > 0.0:
			status = "Safe passage %d" % ceili(_passage_left)
		if status != "":
			draw_string(font, above, status, HORIZONTAL_ALIGNMENT_CENTER, 200.0, 16, tint)
	if not rules.active and _fade_left <= 0.0:
		return
	var alpha: float = 1.0 if rules.active else _fade_left / FADE_SECONDS
	var earth := Color(0.42, 0.29, 0.17, alpha)
	var dark := Color(0.2, 0.13, 0.07, alpha)
	var height: float = 18.0 if _broken else 42.0
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2(0, 40.0), 48.0, Color(0, 0, 0, 0.3 * alpha))
	draw_set_transform(Vector2.ZERO)
	var hill := PackedVector2Array()
	for i in 17:
		var a: float = PI + PI * i / 16.0
		hill.append(Vector2(cos(a) * 42.0, 14.0 + sin(a) * height))
	draw_colored_polygon(hill, earth)
	hill.append(hill[0])
	draw_polyline(hill, dark, 2.0)
	if _broken:
		draw_line(Vector2(-18, 14), Vector2(4, -2), dark, 2.0)
		draw_line(Vector2(4, -2), Vector2(22, 12), dark, 2.0)
	else:
		draw_circle(Vector2(0, 4), 9.0, dark)  # the Nuno's doorway
		var glow: float = 0.55 + 0.45 * sin(_clock * 2.5)
		draw_circle(Vector2(-3, 3), 2.0, Color(1.0, 0.85, 0.4, glow * alpha))
		draw_circle(Vector2(3, 3), 2.0, Color(1.0, 0.85, 0.4, glow * alpha))
	if rules.active:
		draw_arc(Vector2.ZERO, rules.data.ask_radius, 0.0, TAU, 72, Color(1.0, 0.9, 0.55, 0.28), 1.5)
		if rules.asked > 0.0:
			draw_arc(Vector2.ZERO, rules.data.ask_radius, -PI / 2.0, -PI / 2.0 + TAU * rules.progress(), 72, Color(1.0, 0.9, 0.5, 0.9), 4.0)
