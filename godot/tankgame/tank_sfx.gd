class_name TankSfx
extends Node

const SAMPLE_RATE := 22050

var muted := false
var engine_player: AudioStreamPlayer
var cannon_stream: AudioStreamWAV
var impact_stream: AudioStreamWAV
var explosion_stream: AudioStreamWAV
var sfx_players: Array[AudioStreamPlayer] = []
var next_sfx_index := 0


func _ready() -> void:
	cannon_stream = _build_cannon_wav()
	impact_stream = _build_impact_wav()
	explosion_stream = _build_explosion_wav()

	engine_player = AudioStreamPlayer.new()
	engine_player.stream = _build_engine_loop_wav()
	engine_player.volume_db = -24.0
	engine_player.pitch_scale = 0.9
	add_child(engine_player)

	for _i in range(6):
		var player := AudioStreamPlayer.new()
		add_child(player)
		sfx_players.append(player)


func set_engine_load(active: bool, load_amount: float) -> void:
	if muted or not active:
		if engine_player.playing:
			engine_player.stop()
		return
	if not engine_player.playing:
		engine_player.play()
	var clamped := clampf(load_amount, 0.0, 1.0)
	engine_player.pitch_scale = lerpf(0.85, 1.38, clamped)
	engine_player.volume_db = lerpf(-23.0, -13.0, clamped)


func play_cannon() -> void:
	_play_one_shot(cannon_stream, -6.0, randf_range(0.95, 1.06))


func play_impact() -> void:
	_play_one_shot(impact_stream, -10.0, randf_range(0.90, 1.12))


func play_explosion() -> void:
	_play_one_shot(explosion_stream, -4.0, randf_range(0.92, 1.05))


func toggle_mute() -> void:
	muted = not muted
	if muted and engine_player.playing:
		engine_player.stop()


func _play_one_shot(stream: AudioStreamWAV, volume_db: float, pitch: float) -> void:
	if muted or stream == null or sfx_players.is_empty():
		return
	var player := sfx_players[next_sfx_index]
	next_sfx_index = (next_sfx_index + 1) % sfx_players.size()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


func _build_engine_loop_wav() -> AudioStreamWAV:
	# Seamless 0.5-second low diesel engine thrum (exact integer cycles for click-free loop)
	var sample_count := int(SAMPLE_RATE * 0.5)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var t := float(i) / float(SAMPLE_RATE)
		var base := sin(TAU * 42.0 * t) * 0.42
		var harmonic := sin(TAU * 84.0 * t) * 0.25
		var pulse := sin(TAU * 14.0 * t) * 0.20 + 0.80
		var clatter := sin(TAU * 126.0 * t) * 0.12
		var sample := clampf((base + harmonic + clatter) * pulse * 0.65, -1.0, 1.0)
		_write_pcm16(data, i, sample)
	var wav := _make_wav(data)
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = sample_count
	return wav


func _build_cannon_wav() -> AudioStreamWAV:
	var duration := 0.28
	var sample_count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var phase := 0.0
	var noise_lp := 0.0
	for i in range(sample_count):
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 13.5)
		var freq := lerpf(165.0, 38.0, clampf(t / 0.18, 0.0, 1.0))
		phase += TAU * freq / float(SAMPLE_RATE)
		var raw_noise := rng.randf_range(-1.0, 1.0)
		noise_lp = lerpf(noise_lp, raw_noise, 0.28)
		var crack := noise_lp * exp(-t * 20.0) * 0.85
		var thump := sin(phase) * env * 0.90
		_write_pcm16(data, i, clampf((thump + crack) * 0.85, -1.0, 1.0))
	return _make_wav(data)


func _build_impact_wav() -> AudioStreamWAV:
	var duration := 0.14
	var sample_count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 505
	for i in range(sample_count):
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 28.0)
		var ping := sin(TAU * 310.0 * t) * 0.45 + sin(TAU * 520.0 * t) * 0.25
		var grit := rng.randf_range(-1.0, 1.0) * 0.40
		_write_pcm16(data, i, clampf((ping + grit) * env * 0.80, -1.0, 1.0))
	return _make_wav(data)


func _build_explosion_wav() -> AudioStreamWAV:
	var duration := 0.65
	var sample_count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 606
	var phase := 0.0
	var rumble := 0.0
	for i in range(sample_count):
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 4.8)
		var freq := lerpf(92.0, 24.0, clampf(t / 0.45, 0.0, 1.0))
		phase += TAU * freq / float(SAMPLE_RATE)
		rumble = lerpf(rumble, rng.randf_range(-1.0, 1.0), 0.16)
		var sub := sin(phase) * 0.70
		var blast := rumble * 0.95
		_write_pcm16(data, i, clampf((sub + blast) * env * 0.90, -1.0, 1.0))
	return _make_wav(data)


func _make_wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _write_pcm16(data: PackedByteArray, index: int, sample: float) -> void:
	var value := clampi(int(sample * 32767.0), -32768, 32767)
	var offset := index * 2
	data[offset] = value & 0xFF
	data[offset + 1] = (value >> 8) & 0xFF
