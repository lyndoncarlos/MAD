extends SceneTree
## Writes the placeholder sounds and music loops (KAN-95):
##   godot --headless --script res://scripts/tools/make_placeholder_audio.gd
## then `godot --headless --import`. Overwrites the .wav files; a real .ogg with the same
## name always wins over them.

const RATE := 22050
const BPM := 96.0
const BEAT := 60.0 / BPM
const LOOP_SECONDS := BEAT * 32.0  # 8 bars, 20 s; every layer is exactly this long

var _buf := PackedFloat32Array()
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	_rng.seed = 95
	DirAccess.make_dir_recursive_absolute("res://audio/sfx")
	DirAccess.make_dir_recursive_absolute("res://audio/music")
	_sfx()
	_music()
	_sfx_blessings()  # after the music, so adding these does not change its noise
	quit()


func _begin(seconds: float) -> void:
	_buf = PackedFloat32Array()
	_buf.resize(int(seconds * RATE))


## A sine (with optional pitch glide) with a short attack and exponential decay.
func _tone(at: float, length: float, freq: float, amp: float, decay: float, end_freq: float = -1.0, attack: float = 0.004) -> void:
	if end_freq < 0.0:
		end_freq = freq
	var start: int = int(at * RATE)
	var count: int = mini(int(length * RATE), _buf.size() - start)
	var phase := 0.0
	for n in count:
		var t: float = float(n) / RATE
		phase += TAU * lerpf(freq, end_freq, t / length) / RATE
		var env: float = minf(1.0, t / attack) * exp(-decay * t) * minf(1.0, (length - t) / 0.01)
		_buf[start + n] += sin(phase) * amp * env


func _noise(at: float, length: float, amp: float, decay: float, smooth: float = 0.0) -> void:
	var start: int = int(at * RATE)
	var count: int = mini(int(length * RATE), _buf.size() - start)
	var last := 0.0
	for n in count:
		var t: float = float(n) / RATE
		last = lerpf(_rng.randf_range(-1.0, 1.0), last, smooth)
		_buf[start + n] += last * amp * exp(-decay * t) * minf(1.0, (length - t) / 0.01)


func _notes(freqs: Array, step: float, length: float, amp: float, decay: float) -> void:
	for i in freqs.size():
		_tone(step * i, length, freqs[i], amp, decay)


func _save(path: String) -> void:
	var bytes := PackedByteArray()
	bytes.resize(_buf.size() * 2)
	for n in _buf.size():
		bytes.encode_s16(n * 2, int(clampf(_buf[n], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	wav.save_to_wav(path)
	print("wrote ", path)


func _sfx_out(id: String) -> void:
	_save("res://audio/sfx/sfx_%s.wav" % id)


func _gong(base: float, amp: float, decay: float) -> void:
	for p: Array in [[1.0, 0.5, 1.0], [1.59, 0.28, 1.4], [2.38, 0.16, 1.8], [3.17, 0.09, 2.3]]:
		_tone(0.0, _buf.size() / float(RATE), base * p[0], amp * p[1], decay * p[2])


func _sfx() -> void:
	_begin(0.09); _noise(0, 0.09, 0.35, 55, 0.3); _tone(0, 0.09, 320, 0.3, 45, 160); _sfx_out("enemy_hit")
	_begin(0.28); _noise(0, 0.28, 0.3, 18, 0.6); _tone(0, 0.28, 260, 0.35, 14, 70); _sfx_out("enemy_death")
	_begin(0.8); _noise(0, 0.8, 0.35, 6, 0.8); _tone(0, 0.8, 180, 0.5, 5, 40); _sfx_out("elite_death")
	_begin(0.3); _noise(0, 0.3, 0.3, 25, 0.5); _tone(0, 0.3, 190, 0.55, 14, 90); _sfx_out("hero_hurt")
	_begin(0.16); _tone(0, 0.16, 880, 0.35, 28); _tone(0.03, 0.13, 1320, 0.25, 32); _sfx_out("pickup_sinag")
	_begin(0.5); _notes([523, 659, 784], 0.09, 0.3, 0.35, 10); _sfx_out("pickup_herb")
	_begin(0.6); _tone(0, 0.6, 250, 0.4, 3, 1000); _sfx_out("pickup_magnet")
	_begin(0.9); _notes([392, 523, 659, 784, 1047], 0.1, 0.45, 0.3, 7); _sfx_out("pickup_chest")
	_begin(0.6); _notes([659, 988, 1319], 0.07, 0.42, 0.3, 8); _sfx_out("pickup_big_sinag")
	_begin(0.9); _notes([523, 659, 784, 1047], 0.12, 0.5, 0.35, 6); _sfx_out("level_up")
	_begin(1.6); _notes([330, 415, 494, 659, 831, 988], 0.16, 0.75, 0.28, 3.5); _sfx_out("evolution")
	_begin(1.0); _tone(0, 1.0, 110, 0.5, 2.5, 82, 0.08); _tone(0, 1.0, 116, 0.35, 2.5, 87, 0.08); _sfx_out("elite_arrive")
	_begin(2.0); _gong(98, 0.9, 1.6); _noise(0, 2.0, 0.12, 2, 0.96); _sfx_out("blood_moon")
	_begin(2.2); _tone(0, 2.2, 73, 0.55, 1.3, 55, 0.3); _tone(0, 2.2, 77.8, 0.4, 1.3, 58, 0.3); _noise(0, 2.2, 0.15, 1.5, 0.97); _sfx_out("boss_intro")
	_begin(1.4); _notes([440, 349, 294], 0.28, 0.8, 0.35, 3); _sfx_out("boss_kneel")
	_begin(0.55); _tone(0, 0.2, 62, 0.8, 16, 42); _tone(0.24, 0.25, 55, 0.6, 16, 38); _sfx_out("heartbeat")
	_begin(0.9); _gong(196, 1.0, 4.0); _sfx_out("kalampag_strike")
	_begin(1.2); _gong(262, 1.0, 3.0); _tone(0, 1.2, 1568, 0.1, 6); _sfx_out("kalampag_hit")
	_begin(0.7); _notes([784, 1175], 0.14, 0.5, 0.25, 7); _sfx_out("kalampag_ready")
	_begin(0.06); _tone(0, 0.06, 620, 0.2, 60); _sfx_out("ui_move")
	_begin(0.18); _tone(0, 0.18, 660, 0.25, 25); _tone(0.05, 0.13, 990, 0.2, 28); _sfx_out("ui_confirm")
	_begin(0.18); _tone(0, 0.18, 660, 0.25, 25); _tone(0.05, 0.13, 440, 0.2, 28); _sfx_out("ui_back")
	_begin(0.55); _notes([988, 1319, 1760], 0.08, 0.35, 0.25, 12); _sfx_out("ui_buy")
	_begin(2.6); _notes([392, 494, 587, 784], 0.28, 1.6, 0.3, 1.8); _sfx_out("sting_win")
	_begin(2.6); _notes([330, 294, 262, 196], 0.38, 1.4, 0.33, 2.0); _sfx_out("sting_death")


func _sfx_blessings() -> void:
	_begin(1.3); _notes([587, 740, 880, 1175], 0.15, 0.8, 0.28, 3.5); _sfx_out("blessing")
	_begin(1.3); _tone(0, 1.3, 196, 0.4, 2.2, 98, 0.03); _tone(0, 1.3, 207, 0.3, 2.2, 104, 0.03); _noise(0, 1.3, 0.12, 3, 0.9); _sfx_out("curse")
	_begin(0.7); _notes([880, 1109, 1319], 0.09, 0.45, 0.22, 7); _sfx_out("pacify")


func _layer_out(layer: String) -> void:
	_save("res://audio/music/mus_ch1_%s.wav" % layer)


func _music() -> void:
	# House: a slow plucked pentatonic melody over soft bass notes.
	_begin(LOOP_SECONDS)
	var melody := [392, 440, 523, 587, 523, 440, 392, 330, 392, 523, 587, 659, 587, 523, 440, 392]
	for i in melody.size():
		_tone(i * BEAT * 2, BEAT * 1.9, melody[i], 0.17, 2.6, -1.0, 0.01)
	for bar in 8:
		_tone(bar * BEAT * 4, BEAT * 3.8, [131, 110, 98, 131][bar % 4], 0.14, 0.8, -1.0, 0.05)
	_layer_out("house")

	# Drone: whole-bar low chords that swell and fade, so the loop point is silent.
	_begin(LOOP_SECONDS)
	for half in 4:
		var root: float = [55.0, 49.0, 55.0, 41.2][half]
		for p: Array in [[1.0, 0.17], [1.5, 0.08], [2.0, 0.06], [2.01, 0.05]]:
			_tone(half * BEAT * 8, BEAT * 8, root * p[0], p[1], 0.12, -1.0, 1.2)
	_layer_out("drone")

	# Drums: kick on 1 and 3, a low tom on 4-and, shaker eighths.
	_begin(LOOP_SECONDS)
	for bar in 8:
		var at: float = bar * BEAT * 4
		_tone(at, 0.3, 105, 0.38, 14, 45)
		_tone(at + BEAT * 2, 0.3, 105, 0.32, 14, 45)
		_tone(at + BEAT * 3.5, 0.25, 160, 0.22, 16, 95)
		for e in 8:
			_noise(at + BEAT * 0.5 * e, 0.07, 0.06 if e % 2 else 0.1, 55, 0.1)
	_layer_out("drums")

	# Tension: a fast, quiet minor-second figure.
	_begin(LOOP_SECONDS)
	for i in 128:
		_tone(i * BEAT * 0.25, BEAT * 0.24, [659.0, 698.0, 659.0, 622.0][i % 4], 0.07 if i % 4 else 0.11, 14)
	_layer_out("tension")

	# Boss: driving drums with a dark ostinato.
	_begin(LOOP_SECONDS)
	var riff := [110.0, 110.0, 131.0, 110.0, 117.0, 110.0, 98.0, 104.0]
	for i in 64:
		_tone(i * BEAT * 0.5, BEAT * 0.48, riff[i % 8], 0.2, 5)
		_tone(i * BEAT * 0.5, BEAT * 0.48, riff[i % 8] * 2.0, 0.07, 7)
	for beat in 32:
		_tone(beat * BEAT, 0.28, 110, 0.36, 15, 42)
		_noise(beat * BEAT + BEAT * 0.5, 0.1, 0.12, 40, 0.2)
	_layer_out("boss")
