class_name DebtCrushSound
extends Node

const SAMPLE_RATE := 22050.0
const MUSIC_PATH := "res://assets/audio/music.ogg"

var muted: bool = false
var music_muted: bool = false

var _music_player: AudioStreamPlayer


func _ready() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = -6.0
	var stream := load(MUSIC_PATH) as AudioStream
	if stream != null:
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		_music_player.stream = stream
	_music_player.finished.connect(_on_music_finished)
	add_child(_music_player)
	if not OS.has_feature("web"):
		start_music_if_ready()


func start_music_if_ready() -> void:
	if music_muted or _music_player == null or _music_player.stream == null:
		return
	if not _music_player.playing:
		_music_player.play()


func set_music_muted(val: bool) -> void:
	music_muted = val
	if _music_player == null or _music_player.stream == null:
		return
	if music_muted:
		_music_player.stop()
	elif not _music_player.playing:
		_music_player.play()


func _on_music_finished() -> void:
	if not music_muted and _music_player != null and _music_player.stream != null:
		_music_player.play()


func play_swap() -> void:
	_play_tone(340.0, 480.0, 0.08, 0.14, "sine")


func play_invalid() -> void:
	_play_tone(210.0, 145.0, 0.14, 0.18, "triangle")


func play_match(combo_step: int) -> void:
	var base := 420.0 * pow(1.12, clampi(combo_step - 1, 0, 8))
	_play_chord([base, base * 1.25], 0.13, 0.16)


func play_power_created() -> void:
	_play_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.055, 0.18)


func play_snowball() -> void:
	_play_tone(880.0, 260.0, 0.24, 0.20, "triangle")


func play_bomb() -> void:
	_play_tone(170.0, 48.0, 0.28, 0.25, "noise_mix")


func play_avalanche() -> void:
	_play_arpeggio([440.0, 554.37, 659.25, 880.0, 1108.73], 0.06, 0.20)


func play_super_combo() -> void:
	_play_arpeggio([392.0, 523.25, 659.25, 783.99, 1046.5, 1318.5], 0.045, 0.24)


func play_win() -> void:
	_play_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.09, 0.20)


func play_lose() -> void:
	_play_arpeggio([392.0, 349.23, 311.13, 261.63], 0.12, 0.18)


func play_ice_crack() -> void:
	_play_chord([1180.0, 1560.0], 0.11, 0.16)


func play_unlock() -> void:
	_play_arpeggio([620.0, 930.0], 0.045, 0.16)


func play_crate_hit() -> void:
	_play_tone(220.0, 95.0, 0.14, 0.22, "noise_mix")


func play_hammer() -> void:
	_play_tone(260.0, 72.0, 0.20, 0.26, "noise_mix")
	_play_chord([587.33, 880.0], 0.12, 0.16)


func play_booster() -> void:
	_play_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.05, 0.20)


func play_hustle_activate() -> void:
	_play_arpeggio([523.25, 659.25, 783.99, 987.77, 1174.66, 1567.98], 0.045, 0.24)


func _play_tone(
	freq_start: float,
	freq_end: float,
	duration: float,
	volume: float,
	wave: String,
) -> void:
	if muted:
		return
	var samples := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var phase := 0.0
	for i in range(samples):
		var t := float(i) / float(maxi(samples - 1, 1))
		var freq := lerpf(freq_start, freq_end, t)
		phase += TAU * freq / SAMPLE_RATE
		var env := sin(PI * minf(t * 6.0, 1.0)) * (1.0 - t)
		var sample := 0.0
		if wave == "triangle":
			sample = 2.0 * absf(2.0 * (phase / TAU - floorf(phase / TAU + 0.5))) - 1.0
		elif wave == "noise_mix":
			sample = sin(phase) * 0.65 + randf_range(-1.0, 1.0) * 0.35
		else:
			sample = sin(phase)
		var pcm := clampi(int(sample * env * volume * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, pcm)
	_emit_pcm(data)


func _play_chord(freqs: Array, duration: float, volume: float) -> void:
	if muted or freqs.is_empty():
		return
	var samples := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var count := float(freqs.size())
	for i in range(samples):
		var t := float(i) / float(maxi(samples - 1, 1))
		var env := minf(t * 14.0, 1.0) * pow(1.0 - t, 1.4)
		var acc := 0.0
		for f in freqs:
			acc += sin(TAU * float(f) * float(i) / SAMPLE_RATE)
		var sample := (acc / count) * env * volume
		var pcm := clampi(int(sample * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, pcm)
	_emit_pcm(data)


func _play_arpeggio(notes: Array, step_dur: float, volume: float) -> void:
	if muted or notes.is_empty():
		return
	var total_dur := step_dur * float(notes.size()) + 0.10
	var samples := int(SAMPLE_RATE * total_dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var time_sec := float(i) / SAMPLE_RATE
		var acc := 0.0
		for n_idx in range(notes.size()):
			var local_t := time_sec - float(n_idx) * step_dur
			if local_t >= 0.0 and local_t < step_dur * 2.2:
				var norm := local_t / (step_dur * 2.2)
				var env := minf(norm * 12.0, 1.0) * pow(1.0 - norm, 1.6)
				acc += sin(TAU * float(notes[n_idx]) * local_t) * env * 0.65
		var pcm := clampi(int(clampf(acc * volume, -1.0, 1.0) * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, pcm)
	_emit_pcm(data)


func _emit_pcm(data: PackedByteArray) -> void:
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = int(SAMPLE_RATE)
	stream.stereo = false
	stream.data = data
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
