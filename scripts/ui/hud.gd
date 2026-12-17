class_name Hud
extends CanvasLayer
## In-run display: XP bar, level, timer, HP bar, kills, seed and FPS.
## Built in code so M1 needs no hand-edited UI scenes (real UI art comes in M6).

## F3 shows the tuning numbers. Kept between runs.
static var show_debug: bool = false

var _world: RunWorld
var _xp_bar: ProgressBar
var _hp_bar: ProgressBar
var _regen_label: Label
var _markers: ThiefMarkers
var _level_label: Label
var _timer_label: Label
var _info_label: Label
var _phase_label: Label
var _moon_bar: ProgressBar
var _banner_label: Label
var _build_label: Label
var _boss_label: Label
var _kalampag_icon: KalampagIcon
var _balance_bar: BalanceBar
var _boss_box: HBoxContainer
## One segment per boss in the fight.
var _boss_bars: Array[ProgressBar] = []


func _init() -> void:
	layer = 10


func _ready() -> void:
	_markers = ThiefMarkers.new()
	add_child(_markers)
	_markers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_xp_bar = ProgressBar.new()
	_xp_bar.show_percentage = false
	_xp_bar.min_value = 0.0
	_xp_bar.max_value = 1.0
	_xp_bar.custom_minimum_size = Vector2(0, 14)
	_xp_bar.modulate = UiTheme.TEAL
	add_child(_xp_bar)
	_xp_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_xp_bar.offset_bottom = 14.0

	_level_label = Label.new()
	_level_label.position = Vector2(12, 18)
	_level_label.add_theme_font_size_override(&"font_size", 20)
	add_child(_level_label)

	_timer_label = Label.new()
	_timer_label.custom_minimum_size = Vector2(160, 0)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.add_theme_font_size_override(&"font_size", 28)
	add_child(_timer_label)
	_timer_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_timer_label.offset_top = 18.0
	_timer_label.offset_left = -80.0
	_timer_label.offset_right = 80.0

	_hp_bar = ProgressBar.new()
	_hp_bar.show_percentage = false
	_hp_bar.custom_minimum_size = Vector2(220, 16)
	_hp_bar.position = Vector2(12, 48)
	_hp_bar.modulate = UiTheme.BLOOD
	add_child(_hp_bar)

	_regen_label = Label.new()
	_regen_label.position = Vector2(240, 46)
	_regen_label.add_theme_color_override(&"font_color", Hero.REGEN_COLOR)
	add_child(_regen_label)

	_info_label = Label.new()
	_info_label.position = Vector2(12, 92)
	add_child(_info_label)

	_balance_bar = BalanceBar.new()
	_balance_bar.position = Vector2(12, 70)
	add_child(_balance_bar)


	_phase_label = Label.new()
	_phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_label.custom_minimum_size = Vector2(240, 0)
	add_child(_phase_label)
	_phase_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_phase_label.offset_top = 52.0
	_phase_label.offset_left = -120.0
	_phase_label.offset_right = 120.0

	_moon_bar = ProgressBar.new()
	_moon_bar.show_percentage = false
	_moon_bar.min_value = 0.0
	_moon_bar.max_value = 1.0
	_moon_bar.custom_minimum_size = Vector2(240, 10)
	add_child(_moon_bar)
	_moon_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_moon_bar.offset_top = 80.0
	_moon_bar.offset_left = -120.0
	_moon_bar.offset_right = 120.0
	_moon_bar.offset_bottom = 90.0

	_banner_label = Label.new()
	_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_label.add_theme_font_size_override(&"font_size", 26)
	_banner_label.custom_minimum_size = Vector2(700, 0)
	add_child(_banner_label)
	_banner_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner_label.offset_top = 110.0
	_banner_label.offset_left = -350.0
	_banner_label.offset_right = 350.0

	_boss_label = Label.new()
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.custom_minimum_size = Vector2(500, 0)
	add_child(_boss_label)
	_boss_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss_label.offset_top = 146.0
	_boss_label.offset_left = -250.0
	_boss_label.offset_right = 250.0

	_boss_box = HBoxContainer.new()
	_boss_box.add_theme_constant_override(&"separation", 4)
	add_child(_boss_box)
	_boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss_box.offset_top = 170.0
	_boss_box.offset_left = -250.0
	_boss_box.offset_right = 250.0
	_boss_box.offset_bottom = 188.0

	_kalampag_icon = KalampagIcon.new()
	_kalampag_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_kalampag_icon)
	_kalampag_icon.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_kalampag_icon.offset_left = -140.0
	_kalampag_icon.offset_top = -160.0
	_kalampag_icon.offset_right = -10.0
	_kalampag_icon.offset_bottom = -10.0

	_build_label = Label.new()
	_build_label.position = Vector2(12, 122)
	add_child(_build_label)


func _unhandled_input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if key_event != null and key_event.pressed and not key_event.echo and key_event.keycode == KEY_F3:
		show_debug = not show_debug


func setup(world: RunWorld) -> void:
	_world = world
	_kalampag_icon.kalampag = world.kalampag.kalampag
	_balance_bar.balance = world.balance


func _process(_delta: float) -> void:
	if _world == null or _world.hero == null or _world.run_state == null:
		return
	var state: RunState = _world.run_state
	var hero: Hero = _world.hero

	_xp_bar.value = clampf(state.xp / state.xp_needed(), 0.0, 1.0)
	_level_label.text = "LV %d" % state.level
	var total_seconds: int = int(_world.run_time)
	_timer_label.text = "%02d:%02d" % [floori(total_seconds / 60.0), total_seconds % 60]
	_hp_bar.max_value = hero.max_hp()
	_hp_bar.value = hero.current_hp
	_regen_label.visible = hero.hp_regen > 0.0
	_regen_label.text = "+%.1f HP/s" % (hero.hp_regen * hero.regen_mult)
	_info_label.text = UiTheme.info_text(state.kills, _world.enemies.alive_count(), _world.pressure,
		RngService.current_seed, Engine.get_frames_per_second(), show_debug)

	var director: RunDirector = _world.director
	_phase_label.text = "%s   (%s)" % [
		director.phase_name(_world.run_time),
		"BLOOD MOON %ds" % ceili(director.blood_moon_left) if director.is_blood_moon() else "Blood Moon meter",
	]
	_moon_bar.value = 1.0 if director.is_blood_moon() else director.meter
	_moon_bar.modulate = Color(1.0, 0.2, 0.2) if director.is_blood_moon() else Color(0.7, 0.3, 0.4)
	_banner_label.text = _world.banner()
	_build_label.text = state.build_summary()
	_markers.show_for(_world.enemies.thieves(), _lower_half_spot() + _mound_spot())
	_show_boss(_world.encounter)


func _mound_spot() -> Array:
	if not _world.mound.is_waiting():
		return []
	return [[_world.mound.get_global_transform_with_canvas().origin, "Nuno", Color(0.85, 0.65, 0.4)]]


## The hidden lower half, once the chapter boss has split and come back.
func _lower_half_spot() -> Array:
	if _world.encounter == null:
		return []
	for boss in _world.encounter.living():
		var split := boss as Manananggal
		if split != null and split.stage >= 2 and not split.is_away() and not split.is_kneeling():
			return [[_world.get_global_transform_with_canvas() * split.lower_half, "Half", ThiefMarkers.LOWER_HALF_COLOR]]
	return []


func _show_boss(encounter: BossEncounter) -> void:
	_boss_label.visible = encounter != null
	_boss_box.visible = encounter != null
	if encounter == null:
		return
	if _boss_bars.size() != encounter.members.size():
		_build_boss_bars(encounter.members.size())
	var hp: float = 0.0
	var max_hp: float = 0.0
	for i in encounter.members.size():
		var member: Variant = encounter.members[i]
		var alive: bool = is_instance_valid(member) and not member.is_dying
		_boss_bars[i].value = member.hp_share() if alive else 0.0
		(_boss_bars[i].get_child(0) as ColorRect).visible = alive and member.can_kneel and not member.is_enraged()
		if alive:
			hp += member.hp
			max_hp = member.data.max_hp
			(_boss_bars[i].get_theme_stylebox(&"fill") as StyleBoxFlat).bg_color = (
				member.data.body_color if encounter.members.size() > 1 else Color(0.85, 0.15, 0.25))
			(_boss_bars[i].get_child(0) as ColorRect).position.x = _boss_bars[i].size.x * member.boss_data().kneel_hp_share
	_boss_label.text = "%s%s   %d / %d" % [
		encounter.title, " (enraged)" if encounter.is_enraged() else "",
		ceili(hp), roundi(max_hp * encounter.members.size())
	]


func _build_boss_bars(count: int) -> void:
	for bar in _boss_bars:
		_boss_box.remove_child(bar)
		bar.queue_free()
	_boss_bars.clear()
	for i in count:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = 1.0
		bar.custom_minimum_size = Vector2(0, 18)
		bar.step = 0.001
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Own styles: the default theme's fill and track look alike.
		var track := StyleBoxFlat.new()
		track.bg_color = UiTheme.INDIGO_DARK
		track.border_color = UiTheme.BRASS
		track.set_border_width_all(2)
		var fill := track.duplicate() as StyleBoxFlat
		bar.add_theme_stylebox_override(&"background", track)
		bar.add_theme_stylebox_override(&"fill", fill)
		var mark := ColorRect.new()  # where this one gives in
		mark.color = Color(1.0, 0.9, 0.3)
		mark.size = Vector2(2, 18)
		bar.add_child(mark)
		_boss_box.add_child(bar)
		_boss_bars.append(bar)
