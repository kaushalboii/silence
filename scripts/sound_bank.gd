extends Node
class_name SoundBank

const SAMPLE_RATE := 22050

var _sea_stream: AudioStreamWAV
var _hiss_stream: AudioStreamWAV
var _crack_stream: AudioStreamWAV
var _whoosh_stream: AudioStreamWAV
var _thump_stream: AudioStreamWAV
var _crumble_stream: AudioStreamWAV
var _break_stream: AudioStreamWAV
var _roar_stream: AudioStreamWAV
var _tink_stream: AudioStreamWAV
var _thunder_stream: AudioStreamWAV
var _slither_stream: AudioStreamWAV
var _flutter_stream: AudioStreamWAV
var _bubbling_stream: AudioStreamWAV
var _foghorn_stream: AudioStreamWAV
var _shriek_stream: AudioStreamWAV
var _dawn_chord_stream: AudioStreamWAV
var _gull_stream: AudioStreamWAV
var _kraken_rumble_stream: AudioStreamWAV
var _kraken_death_roar_stream: AudioStreamWAV
var _dread_rumble_stream: AudioStreamWAV
var _steam_hiss_stream: AudioStreamWAV

var _sea_player: AudioStreamPlayer
var _hiss_player: AudioStreamPlayer
var _slither_player: AudioStreamPlayer
var _flutter_player: AudioStreamPlayer
var _bubbling_player: AudioStreamPlayer
var _dread_rumble_player: AudioStreamPlayer
var _dawn_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_index := 0

var _sea_target_db := -12.0
var _sea_dawn_calm := 0.0
var _sea_kraken_calm := 0.0
var _hiss_target_db := -60.0
var _slither_target_db := -60.0
var _flutter_target_db := -60.0
var _bubbling_target_db := -60.0
var _dread_rumble_target_db := -60.0
var _unlocked := false
var _build_step := 0


func _ready() -> void:
	_sea_player = AudioStreamPlayer.new()
	_sea_player.volume_db = -14.0
	add_child(_sea_player)

	_hiss_player = AudioStreamPlayer.new()
	_hiss_player.volume_db = -60.0
	add_child(_hiss_player)

	_slither_player = AudioStreamPlayer.new()
	_slither_player.volume_db = -60.0
	add_child(_slither_player)

	_flutter_player = AudioStreamPlayer.new()
	_flutter_player.volume_db = -60.0
	add_child(_flutter_player)

	_bubbling_player = AudioStreamPlayer.new()
	_bubbling_player.volume_db = -60.0
	add_child(_bubbling_player)

	_dread_rumble_player = AudioStreamPlayer.new()
	_dread_rumble_player.volume_db = -60.0
	add_child(_dread_rumble_player)

	_dawn_player = AudioStreamPlayer.new()
	_dawn_player.volume_db = -5.5
	add_child(_dawn_player)

	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_sfx_players.append(p)


func _process(delta: float) -> void:
	if _build_step < 21:
		_build_next_sound()

	_update_loop_player(_hiss_player, _hiss_stream, _hiss_target_db, delta, 14.0)
	_update_loop_player(_slither_player, _slither_stream, _slither_target_db, delta, 8.5)
	_update_loop_player(_flutter_player, _flutter_stream, _flutter_target_db, delta, 8.5)
	_update_loop_player(_bubbling_player, _bubbling_stream, _bubbling_target_db, delta, 8.5)
	_update_loop_player(_dread_rumble_player, _dread_rumble_stream, _dread_rumble_target_db, delta, 4.5)

	if _sea_player and _sea_stream:
		var calm_db := maxf(_sea_dawn_calm * 5.5, _sea_kraken_calm * 4.0)
		var effective_sea_db := _sea_target_db - calm_db
		_sea_player.volume_db = lerpf(_sea_player.volume_db, effective_sea_db, clampf(delta * 3.0, 0.0, 1.0))


func _update_loop_player(player: AudioStreamPlayer, stream: AudioStreamWAV, target_db: float, delta: float, rate: float) -> void:
	if not player or not stream:
		return
	if target_db > -55.0:
		if not player.playing and _unlocked:
			player.play()
	player.volume_db = lerpf(player.volume_db, target_db, clampf(delta * rate, 0.0, 1.0))
	if player.volume_db < -54.0 and player.playing:
		player.stop()


func unlock_audio() -> void:
	_unlocked = true
	if _sea_stream and not _sea_player.playing:
		_sea_player.play()


func set_burning_hiss(active_strength: float) -> void:
	if active_strength > 0.01:
		_hiss_target_db = lerpf(-22.0, -9.0, clampf(active_strength, 0.0, 1.0))
	else:
		_hiss_target_db = -60.0


func set_approach_levels(drifter_strength: float, moth_strength: float, lurker_strength: float) -> void:
	var d := clampf(drifter_strength, 0.0, 1.0)
	var m := clampf(moth_strength, 0.0, 1.0)
	var l := clampf(lurker_strength, 0.0, 1.0)
	# Gentle headroom trim when multiple creature types approach at once so mix stays balanced and never clips
	var total := d + m + l
	var mix_trim_db := -3.5 * clampf((total - 1.0) / 2.0, 0.0, 1.0)
	_slither_target_db = lerpf(-42.0, -15.0, d) + mix_trim_db if d > 0.01 else -60.0
	_flutter_target_db = lerpf(-42.0, -15.5, m) + mix_trim_db if m > 0.01 else -60.0
	_bubbling_target_db = lerpf(-42.0, -14.5, l) + mix_trim_db if l > 0.01 else -60.0


func set_proximity_dread(dread_01: float) -> void:
	var d := clampf(dread_01, 0.0, 1.0)
	if d > 0.03:
		_dread_rumble_target_db = lerpf(-44.0, -10.5, pow(d, 0.85))
	else:
		_dread_rumble_target_db = -60.0


func set_sea_level(side_t: float) -> void:
	# Slightly deeper muffled ambience underwater/side view
	_sea_target_db = lerpf(-12.5, -15.0, side_t)


func set_dawn_calm(dawn_t: float) -> void:
	_sea_dawn_calm = clampf(dawn_t, 0.0, 1.0)


func set_kraken_calm(calm_t: float) -> void:
	_sea_kraken_calm = clampf(calm_t, 0.0, 1.0)


func play_kraken_rumble() -> void:
	if not _kraken_rumble_stream:
		_kraken_rumble_stream = _make_kraken_rumble()
	_play_sfx(_kraken_rumble_stream, -2.0, 1.0)


func play_kraken_death_roar() -> void:
	if not _kraken_death_roar_stream:
		_kraken_death_roar_stream = _make_kraken_death_roar()
	_play_sfx(_kraken_death_roar_stream, -1.5, 1.0)


func play_thump() -> void:
	_play_sfx(_thump_stream, -5.0, randf_range(0.95, 1.05))


func play_whoosh() -> void:
	_play_sfx(_whoosh_stream, -8.5, randf_range(0.96, 1.04))


func play_crack() -> void:
	_play_sfx(_crack_stream, -3.0, randf_range(0.95, 1.05))


func play_crumble(size_scale: float = 1.0) -> void:
	var norm := clampf((size_scale - 0.55) / 2.85, 0.0, 1.0)
	var db := lerpf(-11.0, -4.5, norm)
	var base_pitch := lerpf(1.18, 0.68, norm)
	_play_sfx(_crumble_stream, db, base_pitch * randf_range(0.92, 1.08))


func play_steam_hiss(size_scale: float = 1.0) -> void:
	if not _steam_hiss_stream:
		_steam_hiss_stream = _make_steam_hiss()
	var norm := clampf((size_scale - 0.55) / 2.25, 0.0, 1.0)
	var db := lerpf(-17.5, -9.5, norm)
	var pitch := lerpf(1.20, 0.76, norm) * randf_range(0.94, 1.06)
	_play_sfx(_steam_hiss_stream, db, pitch)


func play_flotsam_break() -> void:
	_play_sfx(_break_stream, -6.5, randf_range(0.94, 1.08))


func play_roar() -> void:
	_play_sfx(_roar_stream, -4.5, randf_range(0.92, 1.06))


func play_tink() -> void:
	_play_sfx(_tink_stream, -8.0, randf_range(0.94, 1.07))


func play_thunder() -> void:
	_play_sfx(_thunder_stream, -4.5, randf_range(0.90, 1.04))


func play_foghorn() -> void:
	_play_sfx(_foghorn_stream, -4.5, randf_range(0.96, 1.03))


func play_dawn_shriek(pitch_mult: float = 1.0, db_offset: float = 0.0) -> void:
	if not _shriek_stream:
		_shriek_stream = _make_shriek()
	_play_sfx(_shriek_stream, -6.5 + db_offset, clampf(pitch_mult * randf_range(0.94, 1.08), 0.72, 1.38))


func play_dawn_chord() -> void:
	if not _dawn_chord_stream:
		_dawn_chord_stream = _make_dawn_chord()
	if not _dawn_player or not _dawn_chord_stream:
		return
	_unlocked = true
	_dawn_player.stream = _dawn_chord_stream
	_dawn_player.volume_db = -5.0
	_dawn_player.play()


func stop_dawn_chord() -> void:
	if _dawn_player and _dawn_player.playing:
		_dawn_player.stop()


func play_gull_call() -> void:
	if not _gull_stream:
		_gull_stream = _make_gull_call()
	_play_sfx(_gull_stream, -12.5, randf_range(0.92, 1.12))


func _play_sfx(stream: AudioStreamWAV, db: float, pitch: float) -> void:
	if not stream:
		return
	_unlocked = true
	var p := _sfx_players[_sfx_index]
	_sfx_index = (_sfx_index + 1) % _sfx_players.size()
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


func _build_next_sound() -> void:
	match _build_step:
		0:
			_thump_stream = _make_thump()
		1:
			_whoosh_stream = _make_whoosh()
		2:
			_crack_stream = _make_crack()
		3:
			_crumble_stream = _make_crumble()
		4:
			_break_stream = _make_flotsam_break()
		5:
			_roar_stream = _make_roar()
		6:
			_hiss_stream = _make_hiss_loop()
			_hiss_player.stream = _hiss_stream
		7:
			_sea_stream = _make_sea_loop()
			_sea_player.stream = _sea_stream
			if _unlocked:
				_sea_player.play()
		8:
			_tink_stream = _make_tink()
		9:
			_thunder_stream = _make_thunder()
		10:
			_slither_stream = _make_slither_loop()
			_slither_player.stream = _slither_stream
		11:
			_flutter_stream = _make_flutter_loop()
			_flutter_player.stream = _flutter_stream
		12:
			_bubbling_stream = _make_bubbling_hum_loop()
			_bubbling_player.stream = _bubbling_stream
		13:
			_foghorn_stream = _make_foghorn()
		14:
			if not _shriek_stream:
				_shriek_stream = _make_shriek()
		15:
			if not _dawn_chord_stream:
				_dawn_chord_stream = _make_dawn_chord()
		16:
			if not _gull_stream:
				_gull_stream = _make_gull_call()
		17:
			if not _kraken_rumble_stream:
				_kraken_rumble_stream = _make_kraken_rumble()
		18:
			_dread_rumble_stream = _make_dread_rumble_loop()
			_dread_rumble_player.stream = _dread_rumble_stream
		19:
			if not _steam_hiss_stream:
				_steam_hiss_stream = _make_steam_hiss()
		20:
			if not _kraken_death_roar_stream:
				_kraken_death_roar_stream = _make_kraken_death_roar()
	_build_step += 1


func _encode_samples(samples: PackedFloat32Array, mix_rate: int, loop: bool) -> AudioStreamWAV:
	var n := samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var s := clampf(samples[i], -1.0, 1.0)
		bytes.encode_s16(i * 2, int(s * 32767.0))

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = mix_rate
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav


func _make_thump() -> AudioStreamWAV:
	var dur := 0.24
	var n := int(SAMPLE_RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 15.0) * minf(t / 0.008, 1.0)
		var freq := lerpf(92.0, 34.0, clampf(t / 0.16, 0.0, 1.0))
		phase += TAU * freq / float(SAMPLE_RATE)
		var body := sin(phase) * 0.85 + sin(phase * 2.0) * 0.18
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.12)
		out[i] = (body + lp * 0.25) * env * 0.9
	return _encode_samples(out, SAMPLE_RATE, false)


func _make_whoosh() -> AudioStreamWAV:
	var dur := 0.52
	var n := int(SAMPLE_RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var hp := 0.0
	var prev := 0.0
	for i in n:
		var u := float(i) / float(n)
		var env := sin(PI * u)
		env = env * env
		var raw := randf_range(-1.0, 1.0)
		# Sweep cutoff up then down
		var cutoff := lerpf(0.05, 0.28, sin(PI * u))
		lp = lerpf(lp, raw, cutoff)
		hp = lp - prev * 0.85
		prev = lp
		out[i] = clampf(hp * env * 0.85, -1.0, 1.0)
	return _encode_samples(out, SAMPLE_RATE, false)


func _make_crack() -> AudioStreamWAV:
	var dur := 0.36
	var n := int(SAMPLE_RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	for i in n:
		var t := float(i) / float(SAMPLE_RATE)
		var noise := randf_range(-1.0, 1.0)
		var hp := noise - prev * 0.92
		prev = noise
		# Sharp initial snap + 2 secondary fracture ticks + crystal ring
		var snap := exp(-t * 48.0) * 0.9
		var snap2 := exp(-absf(t - 0.042) * 70.0) * 0.55 if t > 0.035 else 0.0
		var snap3 := exp(-absf(t - 0.095) * 55.0) * 0.35 if t > 0.088 else 0.0
		var ring := (sin(TAU * 1850.0 * t) * 0.22 + sin(TAU * 2740.0 * t) * 0.16) * exp(-t * 14.0)
		var thud := sin(TAU * 110.0 * t * exp(-t * 6.0)) * exp(-t * 22.0) * 0.45
		out[i] = clampf(hp * (snap + snap2 + snap3) + ring + thud, -1.0, 1.0)
	return _encode_samples(out, SAMPLE_RATE, false)


func _make_crumble() -> AudioStreamWAV:
	var dur := 0.38
	var n := int(SAMPLE_RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 7.5) * minf(t / 0.015, 1.0)
		var crackle := 1.0 if randf() < 0.08 else 0.22
		lp = lerpf(lp, randf_range(-1.0, 1.0) * crackle, 0.22)
		var hiss := randf_range(-0.2, 0.2) * exp(-t * 11.0)
		out[i] = clampf((lp * 1.1 + hiss) * env, -1.0, 1.0)
	return _encode_samples(out, SAMPLE_RATE, false)


func _make_flotsam_break() -> AudioStreamWAV:
	var dur := 0.30
	var n := int(SAMPLE_RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / float(SAMPLE_RATE)
		var env := exp(-t * 12.0)
		var wood := sin(TAU * 220.0 * t * exp(-t * 5.0)) * 0.45 + sin(TAU * 390.0 * t) * 0.25
		var chime := sin(TAU * 680.0 * t) * exp(-t * 9.0) * 0.22
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.35)
		out[i] = clampf((wood + lp * 0.55) * env + chime, -1.0, 1.0)
	return _encode_samples(out, SAMPLE_RATE, false)


func _make_hiss_loop() -> AudioStreamWAV:
	var dur := 1.0
	var n := int(SAMPLE_RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	var lp := 0.0
	var pop_env := 0.0
	for i in n:
		var raw := randf_range(-1.0, 1.0)
		var hp := raw - prev * 0.72
		prev = raw
		lp = lerpf(lp, hp, 0.45)
		if randf() < 0.008:
			pop_env = 0.75
		pop_env *= 0.94
		# Gentle sizzle modulation + micro ember crackles
		var t := float(i) / float(n)
		var mod := 0.8 + 0.2 * sin(TAU * t * 7.0)
		out[i] = clampf((lp * 0.62 + hp * pop_env * 0.48) * mod, -1.0, 1.0)
	# Crossfade edges for seamless loop
	var fade := 400
	for i in fade:
		var w := float(i) / float(fade)
		out[i] = lerpf(out[n - fade + i], out[i], w)
	return _encode_samples(out, SAMPLE_RATE, true)


func _make_sea_loop() -> AudioStreamWAV:
	# 2.5s seamless low surf / ocean ambience at 11025 Hz for fast generation
	var rate := 11025
	var dur := 2.5
	var n := int(rate * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp1 := 0.0
	var lp2 := 0.0
	for i in n:
		var u := float(i) / float(n)
		var raw := randf_range(-1.0, 1.0)
		lp1 = lerpf(lp1, raw, 0.035)
		lp2 = lerpf(lp2, lp1, 0.08)
		var swell := 0.65 + 0.35 * sin(TAU * u * 1.0)
		var wash := 0.75 + 0.25 * sin(TAU * u * 2.0 + 1.2)
		out[i] = clampf((lp2 * 2.8 * swell + lp1 * 0.6 * wash), -1.0, 1.0)
	var fade := 1200
	for i in fade:
		var w := float(i) / float(fade)
		out[i] = lerpf(out[n - fade + i], out[i], w)
	return _encode_samples(out, rate, true)


func _make_roar() -> AudioStreamWAV:
	var rate := 11025
	var dur := 0.85
	var n := int(rate * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / float(rate)
		var u := t / dur
		var env := sin(PI * u) * exp(-t * 1.6)
		var freq := lerpf(78.0, 36.0, u) + sin(t * 28.0) * 4.0
		phase += TAU * freq / float(rate)
		var growl := sin(phase) * 0.6 + sin(phase * 1.5) * 0.25
		lp = lerpf(lp, randf_range(-1.0, 1.0), 0.08)
		out[i] = clampf((growl + lp * 0.45) * env * 0.95, -1.0, 1.0)
	return _encode_samples(out, rate, false)


func _make_tink() -> AudioStreamWAV:
	# Dull glassy "tink": muted inharmonic glass partials + soft short tap
	var dur := 0.14
	var n := int(SAMPLE_RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / float(SAMPLE_RATE)
		var att := minf(t / 0.0025, 1.0)
		var ring := (
			sin(TAU * 1340.0 * t) * exp(-t * 32.0) * 0.52
			+ sin(TAU * 2270.0 * t) * exp(-t * 48.0) * 0.26
			+ sin(TAU * 3190.0 * t) * exp(-t * 74.0) * 0.12
		)
		var body := sin(TAU * 430.0 * t) * exp(-t * 68.0) * 0.16
		var tap := randf_range(-1.0, 1.0) * exp(-t * 150.0) * 0.18
		var raw := (ring + body + tap) * att
		lp = lerpf(lp, raw, 0.55)
		out[i] = clampf(lp, -1.0, 1.0)
	return _encode_samples(out, SAMPLE_RATE, false)


func _make_thunder() -> AudioStreamWAV:
	# Deep rolling distant thunder rumble (~2.8s at 11025 Hz)
	var rate := 11025
	var dur := 2.8
	var n := int(rate * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp1 := 0.0
	var lp2 := 0.0
	var lp_mid := 0.0
	var phase := 0.0
	for i in n:
		var t := float(i) / float(rate)
		var raw := randf_range(-1.0, 1.0)
		lp1 = lerpf(lp1, raw, 0.028)
		lp2 = lerpf(lp2, lp1, 0.055)
		lp_mid = lerpf(lp_mid, raw, 0.14)

		var att := minf(t / 0.10, 1.0)
		var end_fade := clampf((dur - t) / 0.55, 0.0, 1.0)
		var swell1 := exp(-pow((t - 0.24) / 0.28, 2.0)) * 0.92
		var swell2 := exp(-pow((t - 0.88) / 0.38, 2.0)) * 0.58
		var swell3 := exp(-pow((t - 1.58) / 0.52, 2.0)) * 0.38
		var env := att * end_fade * (swell1 + swell2 + swell3 + 0.12 * exp(-t * 1.1))

		var sub_f := lerpf(46.0, 32.0, clampf(t / dur, 0.0, 1.0))
		phase += TAU * sub_f / float(rate)
		var sub := sin(phase) * 0.22 * exp(-t * 1.2)
		var mid_crack := lp_mid * 0.45 * exp(-t * 3.8)
		var deep_roll := lp2 * 4.2 + sub + mid_crack
		out[i] = clampf(tanh(deep_roll * env * 0.85), -1.0, 1.0)
	return _encode_samples(out, rate, false)


func _make_burn_pop() -> AudioStreamWAV:
	# Short, satisfying creature destruction burn/pop: snappy organic pop + warm sear fizzle
	var dur := 0.27
	var n := int(SAMPLE_RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var prev := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / float(SAMPLE_RATE)
		var att := minf(t / 0.003, 1.0)

		# Snappy pitch-dropping hollow pop in first 45ms
		var pop_f := lerpf(270.0, 72.0, clampf(t / 0.045, 0.0, 1.0))
		phase += TAU * pop_f / float(SAMPLE_RATE)
		var pop_env := exp(-t * 44.0) * att
		var pop := (sin(phase) * 0.85 + sin(phase * 1.9) * 0.22) * pop_env

		# Crisp sear-whoosh & sizzling ember crackle tail
		var raw := randf_range(-1.0, 1.0)
		var hp := raw - prev * 0.78
		prev = raw
		lp = lerpf(lp, hp, 0.38)
		var crackle := 1.0 if randf() < 0.055 else 0.34
		var sear_env := exp(-t * 13.5) * att
		var sear := lp * crackle * sear_env * 0.95

		# Tiny secondary ember snap at ~48ms
		var snap2 := hp * exp(-absf(t - 0.048) * 95.0) * 0.45 if t > 0.040 else 0.0

		out[i] = clampf(tanh((pop * 0.95 + sear + snap2) * 1.15), -1.0, 1.0)
	return _encode_samples(out, SAMPLE_RATE, false)


func _make_slither_loop() -> AudioStreamWAV:
	# Drifter approach: rhythmic wet, slick water slither (~2.4s seamless loop)
	var rate := SAMPLE_RATE
	var dur := 2.4
	var n := int(rate * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21107

	var lp1 := 0.0
	var lp2 := 0.0
	var prev := 0.0
	var body_lp := 0.0
	var drop_t := 1.0
	var drop_dur := 0.025
	var drop_f0 := 620.0
	var drop_phase := 0.0

	for i in n:
		var u := float(i) / float(n)
		# 3 undulating slither strokes per 2.4s loop (~1.25 Hz)
		var stroke := pow(0.5 + 0.5 * sin(TAU * u * 3.0), 1.45)
		var stroke2 := pow(0.5 + 0.5 * sin(TAU * u * 6.0 + 0.9), 2.0)
		var raw := rng.randf_range(-1.0, 1.0)

		# Wet sweeping bandpass character
		var cutoff := lerpf(0.06, 0.34, stroke)
		lp1 = lerpf(lp1, raw, cutoff)
		var hp := lp1 - prev * 0.76
		prev = lp1
		lp2 = lerpf(lp2, hp, 0.48)

		# Low wet body displacement surge
		body_lp = lerpf(body_lp, raw, 0.025)
		var body := body_lp * (0.45 + 0.55 * stroke) * 0.85

		# Slick liquid droplet squelches during peak stroke velocity
		if drop_t >= drop_dur and stroke > 0.52 and rng.randf() < 0.0028:
			drop_t = 0.0
			drop_dur = rng.randf_range(0.016, 0.032)
			drop_f0 = rng.randf_range(440.0, 920.0)
			drop_phase = 0.0

		var squelch := 0.0
		if drop_t < drop_dur:
			var du := drop_t / drop_dur
			var df := lerpf(drop_f0, drop_f0 * 0.52, du)
			drop_phase += TAU * df / float(rate)
			squelch = sin(drop_phase) * sin(PI * du) * 0.32
			drop_t += 1.0 / float(rate)

		var wet_swish := lp2 * (0.35 + 0.85 * stroke + 0.25 * stroke2)
		out[i] = clampf(tanh((wet_swish * 1.15 + body + squelch) * 0.85), -0.82, 0.82)

	var fade := 1200
	for i in fade:
		var w := float(i) / float(fade)
		out[i] = lerpf(out[n - fade + i], out[i], w)
	return _encode_samples(out, rate, true)


func _make_flutter_loop() -> AudioStreamWAV:
	# Moth approach: dry, papery erratic wing flutter (~2.0s seamless loop)
	var rate := SAMPLE_RATE
	var dur := 2.0
	var n := int(rate * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 48291

	var prev1 := 0.0
	var prev2 := 0.0
	var lp := 0.0
	var thrum_phase := 0.0

	for i in n:
		var u := float(i) / float(n)
		# Rapid ~12.5 Hz wingbeats modulated by slower erratic 2.5 Hz hover swell (integer cycles for seamless loop)
		var beat_raw := 0.5 + 0.5 * sin(TAU * u * 25.0)
		var beat_sub := 0.5 + 0.5 * sin(TAU * u * 13.0 + 0.7)
		var beat := pow(beat_raw * 0.75 + beat_sub * 0.25, 1.8)
		var swell := 0.55 + 0.45 * sin(TAU * u * 5.0 + 0.4 * sin(TAU * u * 2.0))

		var raw := rng.randf_range(-1.0, 1.0)
		# Dry papery high-pass + mid-band shaping (no heavy bass)
		var hp1 := raw - prev1 * 0.86
		prev1 = raw
		var hp2 := hp1 - prev2 * 0.65
		prev2 = hp1
		lp = lerpf(lp, hp2, 0.36)

		# Subtle papery air puff thump on downstroke (96 Hz -> 48 integer cycles per 2s)
		thrum_phase += TAU * 96.0 / float(rate)
		var air_puff := sin(thrum_phase) * 0.14 * beat

		var papery := lp * (0.18 + 0.92 * beat) * swell
		out[i] = clampf(tanh((papery * 1.25 + air_puff) * 0.88), -0.82, 0.82)

	var fade := 1000
	for i in fade:
		var w := float(i) / float(fade)
		out[i] = lerpf(out[n - fade + i], out[i], w)
	return _encode_samples(out, rate, true)


func _make_bubbling_hum_loop() -> AudioStreamWAV:
	# Lurker approach: deep abyssal bubbling hum (~3.0s seamless loop)
	var rate := 11025
	var dur := 3.0
	var n := int(rate * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77913

	# Two overlapping bubble voice slots
	var b_t := [1.0, 1.0]
	var b_dur := [0.06, 0.08]
	var b_f0 := [180.0, 260.0]
	var b_phase := [0.0, 0.0]
	var b_amp := [0.0, 0.0]
	var lp_hum := 0.0

	for i in n:
		var t := float(i) / float(rate)
		var u := float(i) / float(n)

		# Integer cycles in 3.0s: 54 Hz (162 cycles), 81 Hz (243 cycles), 108 Hz (324 cycles)
		var lfo := 0.68 + 0.32 * sin(TAU * u * 2.0)
		var hum := (
			sin(TAU * 54.0 * t) * 0.56
			+ sin(TAU * 81.0 * t) * 0.24
			+ sin(TAU * 108.0 * t) * 0.16
		) * lfo
		# Subtle dark abyssal water noise undercurrent
		lp_hum = lerpf(lp_hum, rng.randf_range(-1.0, 1.0), 0.045)

		var bubbles := 0.0
		for v in 2:
			if b_t[v] >= b_dur[v]:
				if rng.randf() < 0.0014:
					b_t[v] = 0.0
					b_dur[v] = rng.randf_range(0.045, 0.095)
					b_f0[v] = rng.randf_range(155.0, 340.0)
					b_phase[v] = 0.0
					b_amp[v] = rng.randf_range(0.24, 0.42)
			if b_t[v] < b_dur[v]:
				var bu: float = b_t[v] / b_dur[v]
				var bf: float = lerpf(b_f0[v], b_f0[v] * 1.92, bu * bu)
				b_phase[v] += TAU * bf / float(rate)
				var benv := sin(PI * bu) * exp(-bu * 1.4)
				bubbles += sin(b_phase[v]) * benv * b_amp[v]
				b_t[v] += 1.0 / float(rate)

		out[i] = clampf(tanh((hum * 0.72 + lp_hum * 0.65 + bubbles) * 0.90), -0.82, 0.82)

	var fade := 1200
	for i in fade:
		var w := float(i) / float(fade)
		out[i] = lerpf(out[n - fade + i], out[i], w)
	return _encode_samples(out, rate, true)


func _make_foghorn() -> AudioStreamWAV:
	# 60s surge announcement: distant mournful foghorn-like groan over water (~3.6s)
	var rate := 11025
	var dur := 3.6
	var n := int(rate * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 90512

	var ph1 := 0.0
	var ph2 := 0.0
	var lp := 0.0
	var breath_lp := 0.0

	for i in n:
		var t := float(i) / float(rate)

		# Slow foghorn swell-in, sustained mournful groan, and long distant decay
		var att := minf(t / 0.55, 1.0)
		att = att * att * (3.0 - 2.0 * att)
		var rel := 1.0 - smoothstep_f(1.85, dur, t)
		var env := att * rel

		# Slight ominous pitch sag toward the end of the groan
		var pitch_sag := lerpf(1.0, 0.91, smoothstep_f(1.4, dur, t))
		var vib := 1.0 + 0.008 * sin(t * 9.5)
		var f1 := 68.0 * pitch_sag * vib
		var f2 := 68.55 * pitch_sag * vib
		ph1 += TAU * f1 / float(rate)
		ph2 += TAU * f2 / float(rate)

		# Brassy horn harmonics softened by distance
		var horn1 := sin(ph1) * 0.65 + sin(ph1 * 2.0) * 0.34 + sin(ph1 * 3.0) * 0.22 + sin(ph1 * 4.0) * 0.10
		var horn2 := sin(ph2) * 0.45 + sin(ph2 * 1.5) * 0.20 + sin(ph2 * 3.0) * 0.14
		var raw_horn := tanh((horn1 + horn2) * 0.85)

		# Distance fog low-pass damping
		lp = lerpf(lp, raw_horn, 0.16)
		breath_lp = lerpf(breath_lp, rng.randf_range(-1.0, 1.0), 0.06)

		out[i] = clampf((lp * 0.92 + breath_lp * 0.16) * env * 0.85, -0.88, 0.88)

	return _encode_samples(out, rate, false)


func _make_shriek() -> AudioStreamWAV:
	# Eerie fleeing creature shriek: descending multi-harmonic wail + breathy rasp (~0.85s)
	var rate := SAMPLE_RATE
	var dur := 0.85
	var n := int(rate * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 66123
	var ph1 := 0.0
	var ph2 := 0.0
	var lp := 0.0
	var prev := 0.0
	for i in n:
		var t := float(i) / float(rate)
		var u := t / dur
		var att := minf(t / 0.025, 1.0)
		var rel := pow(clampf(1.0 - u, 0.0, 1.0), 1.4)
		var env := att * rel
		var rasp := 1.0 + 0.04 * sin(t * 95.0) + 0.025 * sin(t * 147.0)
		var f1 := lerpf(980.0, 290.0, pow(u, 0.72)) * rasp
		var f2 := f1 * 1.46
		ph1 += TAU * f1 / float(rate)
		ph2 += TAU * f2 / float(rate)
		var screech := sin(ph1) * 0.52 + sin(ph1 * 2.0) * 0.24 + sin(ph2) * 0.34
		var raw_n := rng.randf_range(-1.0, 1.0)
		var hp := raw_n - prev * 0.75
		prev = raw_n
		lp = lerpf(lp, screech * 0.8 + hp * 0.32, 0.38)
		out[i] = clampf(tanh(lp * 1.25) * env * 0.82, -0.88, 0.88)
	return _encode_samples(out, rate, false)


func _make_dawn_chord() -> AudioStreamWAV:
	# Warm, hopeful dawn resolution (~5.8s): gentle suspended tension resolving into a luminous Cmaj9 chord
	var rate := 11025
	var dur := 5.8
	var n := int(rate * dur)
	var out := PackedFloat32Array()
	out.resize(n)

	# Voice frequencies (Hz)
	# Bass C2 (65.41), C3 (130.81), G3 (196.00), Sus4 F4->E4 glide, D4/D5 (293.66/587.33), G4 (392.00), B4 (493.88)
	var ph_b := 0.0
	var ph_c3 := 0.0
	var ph_g3 := 0.0
	var ph_43 := 0.0
	var ph_43_b := 0.0
	var ph_g4 := 0.0
	var ph_b4 := 0.0
	var ph_d5 := 0.0
	var lp := 0.0

	for i in n:
		var t := float(i) / float(rate)
		var swell_in := smoothstep_f(0.0, 0.85, t)
		var resolve_t := smoothstep_f(0.65, 1.75, t)
		var tail_fade := 1.0 - smoothstep_f(3.6, dur, t)
		var env := swell_in * tail_fade

		# Gentle chorus drift
		var det1 := 1.0 + 0.0018 * sin(t * 1.7)
		var det2 := 1.0 - 0.0018 * cos(t * 2.1)

		# 4->3 resolution: F4 (349.23 Hz) settles warmly to E4 (329.63 Hz)
		var f_43 := lerpf(349.23, 329.63, resolve_t)

		ph_b += TAU * 65.41 / float(rate)
		ph_c3 += TAU * (130.81 * det1) / float(rate)
		ph_g3 += TAU * (196.00 * det2) / float(rate)
		ph_43 += TAU * (f_43 * det1) / float(rate)
		ph_43_b += TAU * (f_43 * det2) / float(rate)
		ph_g4 += TAU * (392.00 * det1) / float(rate)
		ph_b4 += TAU * (493.88 * det2) / float(rate)
		ph_d5 += TAU * (587.33 * det1) / float(rate)

		var pad_low := sin(ph_b) * 0.28 + sin(ph_c3) * 0.34 + sin(ph_c3 * 2.0) * 0.06 + sin(ph_g3) * 0.28
		var pad_mid := (sin(ph_43) + sin(ph_43_b)) * 0.22 + sin(ph_g4) * 0.20 * (0.45 + 0.55 * resolve_t)
		var pad_high := (sin(ph_b4) * 0.14 + sin(ph_d5) * 0.12) * smoothstep_f(0.95, 2.2, t)

		# Soft warm chime/bell shimmer as the sun breaks the horizon (~1.35s & ~2.1s)
		var bell := 0.0
		if t >= 1.25:
			var bt1 := t - 1.25
			bell += sin(TAU * 659.25 * bt1) * exp(-bt1 * 1.55) * minf(bt1 / 0.02, 1.0) * 0.14 # E5
		if t >= 1.95:
			var bt2 := t - 1.95
			bell += sin(TAU * 783.99 * bt2) * exp(-bt2 * 1.45) * minf(bt2 / 0.02, 1.0) * 0.11 # G5

		var raw := pad_low + pad_mid + pad_high + bell
		lp = lerpf(lp, raw, 0.32)
		out[i] = clampf(tanh(lp * 0.92) * env * 0.85, -0.88, 0.88)

	return _encode_samples(out, rate, false)


func _make_gull_call() -> AudioStreamWAV:
	# Soft distant seabird gull cries (two airy arched calls, ~0.62s)
	var rate := SAMPLE_RATE
	var dur := 0.62
	var n := int(rate * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / float(rate)
		var env := 0.0
		var freq := 1200.0
		if t < 0.22:
			var u1 := t / 0.22
			env = sin(PI * u1)
			freq = lerpf(1180.0, 1520.0, sin(PI * u1 * 0.85)) - u1 * 240.0
		elif t > 0.32 and t < 0.58:
			var u2 := (t - 0.32) / 0.26
			env = sin(PI * u2) * 0.82
			freq = lerpf(1120.0, 1440.0, sin(PI * u2 * 0.85)) - u2 * 260.0
		ph += TAU * freq / float(rate)
		var tone := (sin(ph) * 0.72 + sin(ph * 2.0) * 0.18) * env
		lp = lerpf(lp, tone, 0.30)
		out[i] = clampf(lp * 0.75, -0.85, 0.85)
	return _encode_samples(out, rate, false)


func _make_kraken_rumble() -> AudioStreamWAV:
	# Deep abyssal low rumble that builds over ~2.2s and swells out (~4.2s at 11025 Hz)
	var rate := 11025
	var dur := 4.2
	var n := int(rate * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 33901
	var lp1 := 0.0
	var lp2 := 0.0
	var ph_sub := 0.0
	var ph_fifth := 0.0
	for i in n:
		var t := float(i) / float(rate)
		var raw := rng.randf_range(-1.0, 1.0)
		lp1 = lerpf(lp1, raw, 0.032)
		lp2 = lerpf(lp2, lp1, 0.055)

		# Smooth crescendo from quiet murmur (0..2.1s), heavy tremor hold (2.1..3.1s), fade out (3.1..4.2s)
		var build_t := smoothstep_f(0.0, 2.15, t)
		var decay_t := 1.0 - smoothstep_f(3.0, dur, t)
		var tremor := 0.84 + 0.16 * sin(t * 14.0) + 0.08 * sin(t * 23.0)
		var env := (0.10 + 0.90 * build_t) * decay_t * tremor

		var f_sub := lerpf(28.0, 42.0, build_t) + sin(t * 4.5) * 1.6
		ph_sub += TAU * f_sub / float(rate)
		ph_fifth += TAU * (f_sub * 1.498) / float(rate)
		var sub := sin(ph_sub) * 0.56 + sin(ph_fifth) * 0.24
		var noise_body := lp2 * 3.8
		out[i] = clampf(tanh((sub + noise_body) * env * 0.92), -0.90, 0.90)
	return _encode_samples(out, rate, false)


func _make_kraken_death_roar() -> AudioStreamWAV:
	# Deep, agonized final Kraken roar sinking beneath the waves (~3.4s at 11025 Hz)
	var rate := 11025
	var dur := 3.4
	var n := int(rate * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 81207
	var ph := 0.0
	var ph_sub := 0.0
	var lp_voice := 0.0
	var lp_noise := 0.0
	for i in n:
		var t := float(i) / float(rate)
		var u := t / dur

		# Sharp initial bellow attack, heavy sustained roar, then fading underwater sink
		var att := smoothstep_f(0.0, 0.22, t)
		var rel := 1.0 - smoothstep_f(1.45, dur, t)
		var guttural := 0.82 + 0.18 * sin(t * 24.0 + sin(t * 9.0) * 1.6)
		var env := att * rel * guttural

		# Pitch drops dramatically as the beast sinks into the dark water
		var pitch_drop := lerpf(92.0, 26.0, pow(u, 0.78))
		var warble := sin(t * 17.5) * 3.2 * (1.0 - u * 0.6)
		var f := pitch_drop + warble
		ph += TAU * f / float(rate)
		ph_sub += TAU * (f * 0.5) / float(rate)

		var voice := (
			sin(ph) * 0.54
			+ sin(ph * 1.5) * 0.24
			+ sin(ph * 2.0) * 0.16
			+ sin(ph_sub) * 0.38
		)
		# Muffled low-pass sweep as it submerges
		var voice_cut := lerpf(0.45, 0.11, smoothstep_f(0.8, dur, t))
		lp_voice = lerpf(lp_voice, voice, voice_cut)

		var raw := rng.randf_range(-1.0, 1.0)
		var noise_cut := lerpf(0.14, 0.032, smoothstep_f(0.7, dur, t))
		lp_noise = lerpf(lp_noise, raw, noise_cut)

		var roar := tanh((lp_voice * 1.15 + lp_noise * 1.45) * 1.1)
		out[i] = clampf(roar * env * 0.92, -0.92, 0.92)
	return _encode_samples(out, rate, false)


func _make_dread_rumble_loop() -> AudioStreamWAV:
	# Continuous low pulsing sub-bass dread rumble (~3.2s seamless loop at 11025 Hz)
	var rate := 11025
	var dur := 3.2
	var n := int(rate * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 44719
	var lp1 := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / float(rate)
		var u := float(i) / float(n)
		# Integer cycle counts over 3.2s: 32.5 Hz -> 104 cycles, 48.75 Hz -> 156 cycles, 65 Hz -> 208 cycles
		var beat := 0.72 + 0.28 * sin(TAU * u * 2.0) + 0.10 * sin(TAU * u * 5.0 + 0.8)
		var sub := (
			sin(TAU * 32.5 * t) * 0.56
			+ sin(TAU * 48.75 * t) * 0.30
			+ sin(TAU * 65.0 * t) * 0.14
		) * beat
		var raw := rng.randf_range(-1.0, 1.0)
		lp1 = lerpf(lp1, raw, 0.024)
		lp2 = lerpf(lp2, lp1, 0.048)
		var dark_roll := lp2 * 3.4 * (0.78 + 0.22 * sin(TAU * u * 3.0))
		out[i] = clampf(tanh((sub + dark_roll) * 0.90), -0.88, 0.88)

	var fade := 1200
	for i in fade:
		var w := float(i) / float(fade)
		out[i] = lerpf(out[n - fade + i], out[i], w)
	return _encode_samples(out, rate, true)


func _make_steam_hiss() -> AudioStreamWAV:
	# Crisp pressurized steam hiss when beam sears wet creature skin (~0.24s)
	var dur := 0.24
	var n := int(SAMPLE_RATE * dur)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev1 := 0.0
	var prev2 := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / float(SAMPLE_RATE)
		var att := minf(t / 0.008, 1.0)
		var env := att * exp(-t * 11.5)
		var raw := randf_range(-1.0, 1.0)
		var hp1 := raw - prev1 * 0.78
		prev1 = raw
		var hp2 := hp1 - prev2 * 0.42
		prev2 = hp1
		lp = lerpf(lp, hp2, 0.46)
		var crackle := 1.0 + (0.45 if randf() < 0.015 else 0.0)
		out[i] = clampf(tanh(lp * crackle * 1.25) * env * 0.85, -0.88, 0.88)
	return _encode_samples(out, SAMPLE_RATE, false)


func smoothstep_f(edge0: float, edge1: float, x: float) -> float:
	var t := clampf((x - edge0) / maxf(0.0001, edge1 - edge0), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)
