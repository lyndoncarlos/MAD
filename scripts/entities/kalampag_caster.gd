class_name KalampagCaster
extends Node2D
## Puts Kalampag into the run: reads the button, applies each beat to the enemies around the
## hero, draws the rings and plays the gong. Its parent must sit at the world origin.
## Pausable, so it freezes (and ignores the button) in menus.

const RING_SECONDS := 0.45
const BRONZE := Color(0.86, 0.62, 0.25)
const BRIGHT := Color(1.0, 0.9, 0.5)

var kalampag: Kalampag
var hero: Hero
var enemies: EnemyManager

## Expanding rings on screen: {"radius": float, "hit": bool, "age": float}.
var _rings: Array[Dictionary] = []
var _found: Array = []
var _player: AudioStreamPlayer


func setup(data: KalampagData, run_hero: Hero, manager: EnemyManager) -> void:
	kalampag = Kalampag.new(data)
	hero = run_hero
	enemies = manager


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.stream = make_gong()
	_player.max_polyphony = 3
	_player.volume_db = -8.0
	add_child(_player)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"kalampag"):
		for beat in kalampag.press():
			apply(beat)


func _physics_process(delta: float) -> void:
	for beat in kalampag.tick(delta):
		apply(beat)
	position = hero.position
	for i in range(_rings.size() - 1, -1, -1):
		_rings[i]["age"] += delta
		if _rings[i]["age"] >= RING_SECONDS:
			_rings.remove_at(i)
	queue_redraw()


## One beat's effect. Public so tests can drive it without a scene tree.
func apply(beat: Dictionary) -> void:
	var data: KalampagData = kalampag.data
	var i: int = beat["index"]
	var hit: bool = beat["hit"]
	var radius: float = data.hit_radius[i] if hit else data.miss_radius[i]
	var push: float = data.hit_push[i] if hit else data.miss_push[i]
	var damage: float = data.hit_damage[i] if hit else 0.0
	var slow: float = data.hit_slow[i] if hit else 1.0
	var center: Vector2 = hero.position
	enemies.grid.query_circle(center, radius + EnemyData.MAX_RADIUS, _found)
	for enemy: Enemy in _found:
		if enemy is BossEnemy or not enemy.is_targetable():
			continue
		var offset: Vector2 = enemy.position - center
		if offset.length() > radius + enemy.data.radius:
			continue
		var away: Vector2 = offset.normalized() if offset.length() > 0.01 else Vector2.RIGHT
		enemy.apply_knockback(away * push)
		if slow < 1.0:
			enemy.apply_slow(slow, data.slow_seconds)
		if damage > 0.0:
			enemy.take_damage(damage)
	if i == 0:
		for child in enemies.get_children():
			if child is EnemyShot:
				child.queue_free()
	_rings.append({"radius": radius, "hit": hit, "age": 0.0})
	if _player != null:
		_player.pitch_scale = 1.0 + 0.12 * float(i)
		_player.play()


func _draw() -> void:
	for ring in _rings:
		var t: float = float(ring["age"]) / RING_SECONDS
		var color: Color = BRIGHT if ring["hit"] else BRONZE
		var radius: float = float(ring["radius"]) * (1.0 - pow(1.0 - t, 2.0))
		color.a = (1.0 - t) * 0.18
		draw_circle(Vector2.ZERO, radius, color)
		color.a = 1.0 - t
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, color, 6.0 if ring["hit"] else 3.0)
		if ring["hit"]:
			draw_string(ThemeDB.fallback_font, Vector2(-5.0, -44.0 - 20.0 * t), "!",
				HORIZONTAL_ALIGNMENT_LEFT, -1, 38, color)
	# The timing cue: a ring that closes on the hero exactly on the beat.
	if kalampag.state == Kalampag.State.ACTIVE and kalampag.next_beat > 0:
		var until: float = kalampag.beat_time(kalampag.next_beat) - kalampag.time
		var share: float = clampf(until / kalampag.data.beat_interval, 0.0, 1.0)
		var close: bool = absf(until) <= kalampag.data.hit_window
		draw_arc(Vector2.ZERO, 30.0, 0.0, TAU, 40, Color(BRIGHT if close else BRONZE, 0.9), 3.0)
		draw_arc(Vector2.ZERO, 30.0 + 110.0 * share, 0.0, TAU, 56, Color(BRIGHT, 0.75), 2.5)


## Placeholder gong until KAN-95: a few inharmonic partials with a fast decay.
static func make_gong() -> AudioStreamWAV:
	const RATE := 22050
	const SECONDS := 0.9
	var samples: int = int(RATE * SECONDS)
	var bytes := PackedByteArray()
	bytes.resize(samples * 2)
	var partials := [[196.0, 0.5, 4.0], [311.0, 0.28, 5.5], [467.0, 0.16, 7.0], [622.0, 0.09, 9.0]]
	for n in samples:
		var t: float = float(n) / RATE
		var value: float = 0.0
		for p: Array in partials:
			value += sin(TAU * p[0] * t) * p[1] * exp(-p[2] * t)
		value *= minf(1.0, t / 0.003)
		bytes.encode_s16(n * 2, int(clampf(value, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav
