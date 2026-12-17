extends Node
## Autoload: plays sound effects and the layered music, and owns the volume settings (KAN-95).
## Game code calls Sfx.play(id); the run and the menus call set_music().

const VOICES := 24
## Sinag picked up in quick succession rises in pitch.
const STREAK_ID := &"pickup_sinag"
const STREAK_SECONDS := 0.6
const STREAK_STEP := 0.04
const STREAK_MAX := 12

var _sounds: Dictionary = {}  # id -> {"data": SfxData, "stream": AudioStream}
var _players: Array[AudioStreamPlayer] = []
var _gate := SfxGate.new()
var _rng := RandomNumberGenerator.new()  # its own: audio must never touch the seeded run RNG
var _streak: int = 0
var _streak_at: float = -10.0

var _music: AudioStreamPlayer
var _layers: AudioStreamSynchronized
var _layer_volume: Dictionary = {}
var _layer_target: Dictionary = {}
var _duck: float = 1.0
var _duck_target: float = 1.0
var _toast: Label
var _toast_left: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		set_process(false)
		set_process_input(false)
		return
	for bus in [&"Music", &"SFX"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for id in DataRegistry.ids(&"audio"):
		var data := DataRegistry.get_data(&"audio", id) as SfxData
		var stream: AudioStream = Sfx.find_stream("res://audio/sfx/sfx_%s" % id)
		if stream == null:
			push_warning("[AudioService] no file for sound '%s'" % id)
			continue
		_sounds[id] = {"data": data, "stream": stream}
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)
	_build_music()
	_build_toast()
	apply_settings()
	get_tree().node_added.connect(_on_node_added)
	Sfx.service = self


func play(id: StringName) -> void:
	var sound: Dictionary = _sounds.get(id, {})
	if sound.is_empty():
		return
	var data: SfxData = sound["data"]
	var playing: int = 0
	var free_player: AudioStreamPlayer = null
	for player in _players:
		if not player.playing:
			if free_player == null:
				free_player = player
		elif player.get_meta(&"sfx", &"") == id:
			playing += 1
	var now: float = Time.get_ticks_msec() / 1000.0
	if free_player == null or not _gate.allow(data, now, playing):
		return
	var pitch: float = 1.0 + _rng.randf_range(-data.pitch_jitter, data.pitch_jitter)
	if id == STREAK_ID:
		_streak = mini(_streak + 1, STREAK_MAX) if now - _streak_at < STREAK_SECONDS else 0
		_streak_at = now
		pitch += STREAK_STEP * _streak
	free_player.stream = sound["stream"]
	free_player.bus = data.bus
	free_player.volume_db = data.volume_db
	free_player.pitch_scale = pitch
	free_player.set_meta(&"sfx", id)
	free_player.play()


func set_music(mode: MusicDirector.Mode, run_time: float = 0.0, blood_moon: bool = false, boss: bool = false, ducked: bool = false) -> void:
	_layer_target = MusicDirector.targets(mode, run_time, blood_moon, boss)
	_duck_target = MusicDirector.DUCK if ducked else 1.0


func apply_settings() -> void:
	var save: SaveData = SaveService.data
	_set_bus(&"Music", save.music_volume)
	_set_bus(&"SFX", save.sfx_volume)
	AudioServer.set_bus_mute(0, save.muted)


func _set_bus(bus: StringName, volume: float) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	if index >= 0:
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.0001)))


func _build_music() -> void:
	_layers = AudioStreamSynchronized.new()
	_layers.stream_count = MusicDirector.LAYERS.size()
	for i in MusicDirector.LAYERS.size():
		var layer: StringName = MusicDirector.LAYERS[i]
		var stream: AudioStream = Sfx.find_stream("res://audio/music/mus_ch1_%s" % layer)
		if stream is AudioStreamWAV:
			var wav := stream as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
		elif stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		if stream != null:
			_layers.set_sync_stream(i, stream)
		_layers.set_sync_stream_volume(i, -60.0)
		_layer_volume[layer] = 0.0
	_music = AudioStreamPlayer.new()
	_music.stream = _layers
	_music.bus = &"Music"
	add_child(_music)
	_music.play()


func _build_toast() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_toast = Label.new()
	_toast.visible = false
	_toast.position = Vector2(12, 686)
	layer.add_child(_toast)


func _process(delta: float) -> void:
	_duck = move_toward(_duck, _duck_target, delta * 3.0)
	for i in MusicDirector.LAYERS.size():
		var layer: StringName = MusicDirector.LAYERS[i]
		var volume: float = MusicDirector.fade(_layer_volume[layer], _layer_target.get(layer, 0.0), delta)
		_layer_volume[layer] = volume
		_layers.set_sync_stream_volume(i, linear_to_db(maxf(volume * _duck, 0.001)))
	if _toast_left > 0.0:
		_toast_left -= delta
		_toast.visible = _toast_left > 0.0


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_M:
		return
	var save: SaveData = SaveService.data
	SaveService.set_audio(save.music_volume, save.sfx_volume, not save.muted)
	apply_settings()
	_toast.text = "Sound off (M)" if save.muted else "Sound on (M)"
	_toast_left = 1.5
	_toast.visible = true


## Every button in the game gets the same move / confirm / back sounds.
func _on_node_added(node: Node) -> void:
	var button := node as Button
	if button == null:
		return
	button.focus_entered.connect(play.bind(&"ui_move"))
	button.pressed.connect(func() -> void: play(&"ui_back" if "Back" in button.text else &"ui_confirm"))
