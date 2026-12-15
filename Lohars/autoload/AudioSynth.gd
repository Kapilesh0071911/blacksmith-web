extends Node

var sample_rate: float = 44100.0

func play_anvil_strike(temp_c: float, power: float, timing_grade: String, flow_combo: int = 0) -> void:
	if timing_grade == "MISS":
		_play_synth_tone(1420.0, 0.42, 0.22, true)
		return
	var cold_ratio: float = clampf((920.0 - temp_c) / 700.0, 0.0, 1.0)
	var base_freq: float = lerpf(215.0, 910.0, cold_ratio) + (power * 60.0)
	var decay: float = lerpf(0.16, 0.54, cold_ratio)
	_play_synth_tone(base_freq, decay, 0.24 + power * 0.14, true)
	_play_noise_burst(0.06, 0.14 * power, 3.0)
	if timing_grade == "GREAT":
		var chime: float = 880.0 * pow(1.059463, minf(float(flow_combo), 12.0))
		_play_synth_tone(chime, 0.26, 0.12, false)
	elif timing_grade == "GOOD":
		_play_synth_tone(740.0, 0.20, 0.09, false)

func play_molten_pour() -> void:
	_play_noise_burst(0.28, 0.14, 1.4)
	_play_synth_tone(150.0, 0.24, 0.10, false)

func play_fold_thud() -> void:
	_play_synth_tone(120.0, 0.35, 0.28, true)
	_play_noise_burst(0.20, 0.16, 2.2)

func play_bellows_whoosh() -> void:
	_play_noise_burst(0.38, 0.14, 1.8)

func play_grind_spark() -> void:
	_play_noise_burst(0.14, 0.11, 1.5)
	_play_synth_tone(2650.0 + randf() * 400.0, 0.10, 0.05, false)

func play_handle_fit(is_peen: bool = false) -> void:
	if is_peen:
		_play_synth_tone(640.0, 0.18, 0.18, true)
	else:
		_play_synth_tone(290.0, 0.14, 0.16, false)
		_play_noise_burst(0.08, 0.10, 2.5)

func play_crack_snap() -> void:
	_play_synth_tone(3280.0, 0.28, 0.22, false)
	_play_synth_tone(2190.0, 0.24, 0.16, false)

func play_quench_hiss() -> void:
	_play_noise_burst(2.1, 0.30, 1.4)

func play_legendary_chime() -> void:
	var notes: Array[float] = [523.25, 659.25, 783.99, 1046.50]
	for f: float in notes:
		_play_synth_tone(f, 0.45, 0.12, false)
		await get_tree().create_timer(0.08).timeout

func _play_noise_burst(dur: float, vol: float, curve: float) -> void:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = sample_rate
	gen.buffer_length = dur + 0.1
	player.stream = gen
	add_child(player)
	player.play()
	var playback: AudioStreamGeneratorPlayback = player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		player.queue_free()
		return
	var frames: int = int(sample_rate * dur)
	for i: int in range(frames):
		var env: float = pow(1.0 - float(i) / float(frames), curve)
		var sample: float = (randf() * 2.0 - 1.0) * env * vol
		playback.push_frame(Vector2(sample, sample))
	get_tree().create_timer(dur + 0.12).timeout.connect(player.queue_free)

func _play_synth_tone(freq: float, dur: float, vol: float, metallic: bool) -> void:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	var gen: AudioStreamGenerator = AudioStreamGenerator.new()
	gen.mix_rate = sample_rate
	gen.buffer_length = dur + 0.05
	player.stream = gen
	add_child(player)
	player.play()
	var playback: AudioStreamGeneratorPlayback = player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		player.queue_free()
		return
	var frames: int = int(sample_rate * dur)
	for i: int in range(frames):
		var t: float = float(i) / sample_rate
		var env: float = exp(-t * (5.2 / dur))
		var wave: float = sin(TAU * freq * t)
		if metallic:
			wave = wave * 0.60 + sin(TAU * freq * 2.756 * t) * 0.28 + sin(TAU * freq * 5.404 * t) * 0.12
		var s: float = wave * env * vol
		playback.push_frame(Vector2(s, s))
	get_tree().create_timer(dur + 0.08).timeout.connect(player.queue_free)
