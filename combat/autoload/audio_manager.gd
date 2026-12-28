extends Node
## Global Hybrid Audio & SFX Manager Singleton (Autoload: AudioManager)
## Strictly typed for Godot 4.8.
## Features:
##  - Automatically ensures Master, BGM, and SFX audio buses exist on AudioServer
##  - Hybrid loader: loads real files from res://audio/ if present, otherwise falls back
##    to clean synthesized procedural 16-bit PCM AudioStreamWAV streams
##  - 2 alternating AudioStreamPlayers for smooth equal-power BGM crossfade (default 0.8s)
##  - 10-channel SFX player pool with subtle random pitch variation (0.94..1.06)
##  - Persistent volume and mute settings stored in user://settings.cfg

signal audio_settings_changed()

const SETTINGS_FILE_PATH: String = "user://settings.cfg"
const SETTINGS_SECTION: String = "audio"

const BUS_MASTER: StringName = &"Master"
const BUS_BGM: StringName = &"BGM"
const BUS_SFX: StringName = &"SFX"

const DEFAULT_CROSSFADE_SEC: float = 0.8
const SFX_POOL_SIZE: int = 10
const SAMPLE_RATE: int = 22050
const DEFAULT_SFX_THROTTLE_USEC: int = 30_000
const HOVER_SFX_THROTTLE_USEC: int = 45_000

const BGM_EXTENSIONS: Array[String] = ["ogg", "mp3", "wav"]
const SFX_EXTENSIONS: Array[String] = ["wav", "ogg", "mp3"]

const PREWARM_SFX_IDS: Array[StringName] = [
	&"slash",
	&"heavy_slash",
	&"hit_impact",
	&"parry_clang",
	&"guard_block",
	&"dodge",
	&"arrow_shot",
	&"magic_cast",
	&"spike_warn",
	&"spike_trigger",
	&"ui_hover",
	&"ui_click",
	&"chest_open",
	&"save_chime",
	&"boss_roar",
	&"victory_fanfare",
]

var _bus_volumes: Dictionary = {
	&"Master": 100.0,
	&"BGM": 80.0,
	&"SFX": 90.0,
}

var _bus_mutes: Dictionary = {
	&"Master": false,
	&"BGM": false,
	&"SFX": false,
}

var _bgm_tasks: Dictionary[StringName, int] = {}
var _requested_bgm: StringName = &""
var _requested_fade: float = DEFAULT_CROSSFADE_SEC
var _bgm_cache: Dictionary = {}
var _sfx_cache: Dictionary = {}
var _last_sfx_usec: Dictionary = {}

var _bgm_player_a: AudioStreamPlayer = null
var _bgm_player_b: AudioStreamPlayer = null
var _using_bgm_a: bool = true
var _active_bgm_id: StringName = &""
var _bgm_crossfade_tween: Tween = null

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_cursor: int = 0


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	load_audio_settings()


func _ready() -> void:
	_ensure_audio_buses()
	_setup_players()
	_apply_all_buses_to_server()
	for sfx_id: StringName in PREWARM_SFX_IDS:
		_resolve_sfx_stream(sfx_id)
	for track_id: StringName in [&"village", &"forest", &"dungeon", &"boss"]:
		_resolve_bgm_stream(track_id)


func _ensure_audio_buses() -> void:
	if AudioServer.get_bus_index(BUS_MASTER) < 0:
		AudioServer.add_bus(0)
		AudioServer.set_bus_name(0, String(BUS_MASTER))

	_ensure_single_bus(BUS_BGM, BUS_MASTER)
	_ensure_single_bus(BUS_SFX, BUS_MASTER)


func _ensure_single_bus(bus_name: StringName, send_target: StringName) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		idx = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, String(bus_name))
	if AudioServer.get_bus_index(send_target) >= 0:
		AudioServer.set_bus_send(idx, String(send_target))


func _setup_players() -> void:
	if _bgm_player_a == null:
		_bgm_player_a = AudioStreamPlayer.new()
		_bgm_player_a.name = "BGMPlayerA"
		_bgm_player_a.bus = BUS_BGM
		_bgm_player_a.process_mode = Node.PROCESS_MODE_ALWAYS
		_bgm_player_a.finished.connect(func() -> void:
			_on_bgm_player_finished(_bgm_player_a)
		)
		add_child(_bgm_player_a)

	if _bgm_player_b == null:
		_bgm_player_b = AudioStreamPlayer.new()
		_bgm_player_b.name = "BGMPlayerB"
		_bgm_player_b.bus = BUS_BGM
		_bgm_player_b.process_mode = Node.PROCESS_MODE_ALWAYS
		_bgm_player_b.finished.connect(func() -> void:
			_on_bgm_player_finished(_bgm_player_b)
		)
		add_child(_bgm_player_b)

	if _sfx_pool.is_empty():
		for i: int in range(SFX_POOL_SIZE):
			var player: AudioStreamPlayer = AudioStreamPlayer.new()
			player.name = "SFXChannel%d" % i
			player.bus = BUS_SFX
			player.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(player)
			_sfx_pool.append(player)


func _on_bgm_player_finished(player: AudioStreamPlayer) -> void:
	if player == null or _active_bgm_id == &"":
		return
	if player == _get_current_bgm_player():
		player.play()


func _get_current_bgm_player() -> AudioStreamPlayer:
	return _bgm_player_a if _using_bgm_a else _bgm_player_b


# =============================================================================
# PUBLIC VOLUME & MUTE SETTINGS API (user://settings.cfg)
# =============================================================================
func set_bus_volume_percent(bus_name: StringName, percent: float, save_now: bool = true) -> void:
	var clamped: float = clampf(percent, 0.0, 100.0)
	_bus_volumes[bus_name] = clamped
	if clamped > 0.5 and is_bus_muted(bus_name):
		_bus_mutes[bus_name] = false
	_apply_bus_to_server(bus_name)
	audio_settings_changed.emit()
	if save_now:
		save_audio_settings()


func get_bus_volume_percent(bus_name: StringName) -> float:
	var raw: Variant = _bus_volumes.get(bus_name, 100.0)
	if raw is float:
		return clampf(raw as float, 0.0, 100.0)
	if raw is int:
		return clampf(float(raw as int), 0.0, 100.0)
	return 100.0


func set_bus_muted(bus_name: StringName, muted: bool, save_now: bool = true) -> void:
	_bus_mutes[bus_name] = muted
	_apply_bus_to_server(bus_name)
	audio_settings_changed.emit()
	if save_now:
		save_audio_settings()


func is_bus_muted(bus_name: StringName) -> bool:
	var raw: Variant = _bus_mutes.get(bus_name, false)
	if raw is bool:
		return raw as bool
	return false


func _apply_all_buses_to_server() -> void:
	_apply_bus_to_server(BUS_MASTER)
	_apply_bus_to_server(BUS_BGM)
	_apply_bus_to_server(BUS_SFX)


func _apply_bus_to_server(bus_name: StringName) -> void:
	var idx: int = AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var pct: float = get_bus_volume_percent(bus_name)
	var muted: bool = is_bus_muted(bus_name) or (pct <= 0.5)
	AudioServer.set_bus_mute(idx, muted)
	if not muted:
		var linear_gain: float = maxf(0.0001, pct / 100.0)
		AudioServer.set_bus_volume_db(idx, linear_to_db(linear_gain))


func save_audio_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if FileAccess.file_exists(SETTINGS_FILE_PATH):
		cfg.load(SETTINGS_FILE_PATH)

	cfg.set_value(SETTINGS_SECTION, "master_volume", get_bus_volume_percent(BUS_MASTER))
	cfg.set_value(SETTINGS_SECTION, "bgm_volume", get_bus_volume_percent(BUS_BGM))
	cfg.set_value(SETTINGS_SECTION, "sfx_volume", get_bus_volume_percent(BUS_SFX))
	cfg.set_value(SETTINGS_SECTION, "master_muted", is_bus_muted(BUS_MASTER))
	cfg.set_value(SETTINGS_SECTION, "bgm_muted", is_bus_muted(BUS_BGM))
	cfg.set_value(SETTINGS_SECTION, "sfx_muted", is_bus_muted(BUS_SFX))

	var save_err: Error = cfg.save(SETTINGS_FILE_PATH)
	if save_err != OK:
		push_warning("AudioManager: Gagal menyimpan %s (error %d)." % [SETTINGS_FILE_PATH, int(save_err)])


func load_audio_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_FILE_PATH):
		_apply_all_buses_to_server()
		return

	var cfg: ConfigFile = ConfigFile.new()
	var load_err: Error = cfg.load(SETTINGS_FILE_PATH)
	if load_err != OK:
		push_warning("AudioManager: %s korup atau gagal dimuat, menggunakan default." % SETTINGS_FILE_PATH)
		_apply_all_buses_to_server()
		return

	_bus_volumes[BUS_MASTER] = _read_cfg_float(cfg, "master_volume", 100.0, 0.0, 100.0)
	_bus_volumes[BUS_BGM] = _read_cfg_float(cfg, "bgm_volume", 80.0, 0.0, 100.0)
	_bus_volumes[BUS_SFX] = _read_cfg_float(cfg, "sfx_volume", 90.0, 0.0, 100.0)
	_bus_mutes[BUS_MASTER] = _read_cfg_bool(cfg, "master_muted", false)
	_bus_mutes[BUS_BGM] = _read_cfg_bool(cfg, "bgm_muted", false)
	_bus_mutes[BUS_SFX] = _read_cfg_bool(cfg, "sfx_muted", false)
	_apply_all_buses_to_server()


func _read_cfg_float(cfg: ConfigFile, key: String, fallback: float, min_val: float, max_val: float) -> float:
	if not cfg.has_section_key(SETTINGS_SECTION, key):
		return fallback
	var raw: Variant = cfg.get_value(SETTINGS_SECTION, key, fallback)
	if raw is float:
		var fval: float = raw as float
		if is_nan(fval) or is_inf(fval):
			return fallback
		return clampf(fval, min_val, max_val)
	if raw is int:
		return clampf(float(raw as int), min_val, max_val)
	return fallback


func _read_cfg_bool(cfg: ConfigFile, key: String, fallback: bool) -> bool:
	if not cfg.has_section_key(SETTINGS_SECTION, key):
		return fallback
	var raw: Variant = cfg.get_value(SETTINGS_SECTION, key, fallback)
	if raw is bool:
		return raw as bool
	return fallback


# =============================================================================
# PUBLIC BGM CROSSFADE API
# =============================================================================
func get_active_bgm() -> StringName:
	return _active_bgm_id


func play_bgm(track_id: StringName, crossfade_sec: float = DEFAULT_CROSSFADE_SEC) -> void:
	if track_id == &"":
		stop_bgm(crossfade_sec)
		return
	if _bgm_player_a == null or _bgm_player_b == null:
		_setup_players()

	_requested_bgm = track_id
	_requested_fade = crossfade_sec
	var cur_player: AudioStreamPlayer = _get_current_bgm_player()
	if _active_bgm_id == track_id and cur_player != null and cur_player.playing:
		return

	var next_stream: AudioStream = _resolve_bgm_stream(track_id)
	if next_stream == null:
		return

	var prev_player: AudioStreamPlayer = cur_player
	_using_bgm_a = not _using_bgm_a
	var next_player: AudioStreamPlayer = _get_current_bgm_player()
	_active_bgm_id = track_id

	if _bgm_crossfade_tween != null and _bgm_crossfade_tween.is_valid():
		_bgm_crossfade_tween.kill()
		_bgm_crossfade_tween = null

	var fade_dur: float = maxf(0.05, crossfade_sec)
	var prev_was_playing: bool = (prev_player != null and prev_player.playing)
	var prev_start_lin: float = db_to_linear(prev_player.volume_db) if prev_was_playing else 0.0

	next_player.stream = next_stream
	next_player.volume_db = -48.0
	next_player.play()

	_bgm_crossfade_tween = create_tween()
	_bgm_crossfade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_bgm_crossfade_tween.tween_method(
		func(t: float) -> void:
			var clamped_t: float = clampf(t, 0.0, 1.0)
			var in_gain: float = sin(clamped_t * PI * 0.5)
			if is_instance_valid(next_player):
				next_player.volume_db = linear_to_db(maxf(0.0001, in_gain))
			if prev_was_playing and is_instance_valid(prev_player):
				var out_gain: float = prev_start_lin * cos(clamped_t * PI * 0.5)
				prev_player.volume_db = linear_to_db(maxf(0.0001, out_gain)),
		0.0,
		1.0,
		fade_dur
	)
	_bgm_crossfade_tween.tween_callback(func() -> void:
		if is_instance_valid(next_player):
			next_player.volume_db = 0.0
		if is_instance_valid(prev_player) and prev_player != _get_current_bgm_player():
			prev_player.stop()
	)


func stop_bgm(fade_sec: float = DEFAULT_CROSSFADE_SEC) -> void:
	_requested_bgm = &""
	_active_bgm_id = &""
	if _bgm_crossfade_tween != null and _bgm_crossfade_tween.is_valid():
		_bgm_crossfade_tween.kill()
		_bgm_crossfade_tween = null

	var p_a: AudioStreamPlayer = _bgm_player_a
	var p_b: AudioStreamPlayer = _bgm_player_b
	var start_a: float = db_to_linear(p_a.volume_db) if (p_a != null and p_a.playing) else 0.0
	var start_b: float = db_to_linear(p_b.volume_db) if (p_b != null and p_b.playing) else 0.0
	if start_a <= 0.0 and start_b <= 0.0:
		return

	_bgm_crossfade_tween = create_tween()
	_bgm_crossfade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_bgm_crossfade_tween.tween_method(
		func(t: float) -> void:
			var remain: float = maxf(0.0, 1.0 - clampf(t, 0.0, 1.0))
			if start_a > 0.0 and is_instance_valid(p_a):
				p_a.volume_db = linear_to_db(maxf(0.0001, start_a * remain))
			if start_b > 0.0 and is_instance_valid(p_b):
				p_b.volume_db = linear_to_db(maxf(0.0001, start_b * remain)),
		0.0,
		1.0,
		maxf(0.05, fade_sec)
	)
	_bgm_crossfade_tween.tween_callback(func() -> void:
		if is_instance_valid(p_a):
			p_a.stop()
		if is_instance_valid(p_b):
			p_b.stop()
	)


# =============================================================================
# PUBLIC SFX POOL API (10 Channels, Pitch Variation 0.94..1.06)
# =============================================================================
func play_sfx(
	sfx_id: StringName,
	volume_db_offset: float = 0.0,
	pitch_min: float = 0.94,
	pitch_max: float = 1.06
) -> void:
	if sfx_id == &"":
		return
	if _sfx_pool.is_empty():
		_setup_players()

	var now_usec: int = Time.get_ticks_usec()
	var throttle_usec: int = HOVER_SFX_THROTTLE_USEC if sfx_id == &"ui_hover" else DEFAULT_SFX_THROTTLE_USEC
	var last_raw: Variant = _last_sfx_usec.get(sfx_id, 0)
	var last_usec: int = last_raw as int if last_raw is int else 0
	if last_usec > 0 and (now_usec - last_usec) < throttle_usec:
		return
	_last_sfx_usec[sfx_id] = now_usec

	var stream: AudioStream = _resolve_sfx_stream(sfx_id)
	if stream == null:
		return

	var player: AudioStreamPlayer = _acquire_sfx_player()
	if player == null:
		return

	var p_lo: float = maxf(0.4, minf(pitch_min, pitch_max))
	var p_hi: float = maxf(p_lo, maxf(pitch_min, pitch_max))
	player.stream = stream
	player.volume_db = volume_db_offset
	player.pitch_scale = randf_range(p_lo, p_hi)
	player.play()


func _acquire_sfx_player() -> AudioStreamPlayer:
	if _sfx_pool.is_empty():
		return null
	for i: int in range(_sfx_pool.size()):
		var idx: int = (_sfx_pool_cursor + i) % _sfx_pool.size()
		var cand: AudioStreamPlayer = _sfx_pool[idx]
		if is_instance_valid(cand) and not cand.playing:
			_sfx_pool_cursor = (idx + 1) % _sfx_pool.size()
			return cand
	var fallback: AudioStreamPlayer = _sfx_pool[_sfx_pool_cursor % _sfx_pool.size()]
	_sfx_pool_cursor = (_sfx_pool_cursor + 1) % _sfx_pool.size()
	return fallback


func bind_button_sfx(btn: BaseButton) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	if btn.has_meta(&"audio_sfx_bound"):
		return
	btn.set_meta(&"audio_sfx_bound", true)
	btn.mouse_entered.connect(func() -> void:
		if is_instance_valid(btn) and not btn.disabled:
			play_sfx(&"ui_hover", -5.5, 0.98, 1.03)
	)
	btn.pressed.connect(func() -> void:
		play_sfx(&"ui_click", -2.0, 0.97, 1.04)
	)


func bind_all_buttons_in(root: Node) -> void:
	if root == null:
		return
	if root is BaseButton:
		bind_button_sfx(root as BaseButton)
	for child: Node in root.get_children():
		bind_all_buttons_in(child)


# =============================================================================
# HYBRID RESOURCE LOADER (res://audio/ FIRST, PROCEDURAL WAV FALLBACK)
# =============================================================================
func _resolve_bgm_stream(track_id: StringName) -> AudioStream:
	if _bgm_cache.has(track_id):
		return _bgm_cache.get(track_id, null) as AudioStream

	if _bgm_tasks.has(track_id):
		return null
	var id_str: String = String(track_id)
	var stream: AudioStream = _try_load_external_bgm(id_str)
	if stream == null:
		_bgm_tasks[track_id] = WorkerThreadPool.add_task(_generate_bgm.bind(track_id))
		return null

	_bgm_cache[track_id] = stream
	return stream


func _generate_bgm(track_id: StringName) -> void:
	# Only local sample buffers and a new, unpublished resource are used here.
	var stream: AudioStreamWAV = _synthesize_bgm_track(track_id)
	_finish_bgm.call_deferred(track_id, stream)


func _finish_bgm(track_id: StringName, stream: AudioStreamWAV) -> void:
	if not _bgm_tasks.has(track_id):
		return
	WorkerThreadPool.wait_for_task_completion(_bgm_tasks[track_id])
	_bgm_tasks.erase(track_id)
	_bgm_cache[track_id] = stream
	if _requested_bgm == track_id:
		play_bgm(track_id, _requested_fade)


func _exit_tree() -> void:
	_requested_bgm = &""
	if _bgm_crossfade_tween != null and _bgm_crossfade_tween.is_valid():
		_bgm_crossfade_tween.kill()
	_bgm_crossfade_tween = null
	var players: Array[AudioStreamPlayer] = _sfx_pool.duplicate()
	players.append(_bgm_player_a)
	players.append(_bgm_player_b)
	var had_stream: bool = false
	for player: AudioStreamPlayer in players:
		if is_instance_valid(player):
			had_stream = had_stream or player.stream != null
			player.stop()
			player.stream = null
	# stop() queues playback removal. Allow the mixer to retire references
	# before shutdown, with a deadline for suspended audio drivers.
	var deadline: int = Time.get_ticks_msec() + 120
	var previous: float = AudioServer.get_time_since_last_mix()
	var mixes: int = 0
	while had_stream and mixes < 3 and Time.get_ticks_msec() < deadline:
		OS.delay_msec(1)
		var elapsed: float = AudioServer.get_time_since_last_mix()
		if elapsed < previous:
			mixes += 1
		previous = elapsed
	for task_id: int in _bgm_tasks.values():
		WorkerThreadPool.wait_for_task_completion(task_id)
	_bgm_tasks.clear()
	_bgm_cache.clear()
	_sfx_cache.clear()
	_last_sfx_usec.clear()


func _resolve_sfx_stream(sfx_id: StringName) -> AudioStream:
	if _sfx_cache.has(sfx_id):
		return _sfx_cache.get(sfx_id, null) as AudioStream

	var id_str: String = String(sfx_id)
	var stream: AudioStream = _try_load_external_sfx(id_str)
	if stream == null:
		stream = _synthesize_sfx_clip(sfx_id)

	if stream != null:
		_sfx_cache[sfx_id] = stream
	return stream


func _try_load_external_bgm(id_str: String) -> AudioStream:
	var prefixes: Array[String] = [
		"res://audio/bgm/%s." % id_str,
		"res://audio/bgm_%s." % id_str,
		"res://audio/%s." % id_str,
	]
	for prefix: String in prefixes:
		for ext: String in BGM_EXTENSIONS:
			var candidate: String = prefix + ext
			if ResourceLoader.exists(candidate):
				var res: Resource = load(candidate)
				if res is AudioStream:
					var stream: AudioStream = res as AudioStream
					_enable_stream_looping(stream)
					return stream
	return null


func _try_load_external_sfx(id_str: String) -> AudioStream:
	var prefixes: Array[String] = [
		"res://audio/sfx/%s." % id_str,
		"res://audio/%s." % id_str,
	]
	for prefix: String in prefixes:
		for ext: String in SFX_EXTENSIONS:
			var candidate: String = prefix + ext
			if ResourceLoader.exists(candidate):
				var res: Resource = load(candidate)
				if res is AudioStream:
					return res as AudioStream
	return null


func _enable_stream_looping(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		var frame_bytes: int = 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
		if wav.stereo:
			frame_bytes *= 2
		if frame_bytes > 0:
			wav.loop_end = wav.data.size() / frame_bytes
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true


# =============================================================================
# LOW-LEVEL 16-BIT MONO PCM BUFFER HELPERS
# =============================================================================
func _create_float_buffer(duration_sec: float) -> PackedFloat32Array:
	var total_samples: int = maxi(1, int(round(duration_sec * float(SAMPLE_RATE))))
	var buf: PackedFloat32Array = PackedFloat32Array()
	buf.resize(total_samples)
	return buf


func _finalize_wav(samples: PackedFloat32Array, loop_audio: bool, target_peak: float = 0.78) -> AudioStreamWAV:
	var total_samples: int = samples.size()
	var max_abs: float = 0.0001
	for i: int in range(total_samples):
		var a: float = absf(samples[i])
		if a > max_abs:
			max_abs = a

	var gain: float = target_peak / max_abs if max_abs > target_peak else 1.0
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(total_samples * 2)

	for i: int in range(total_samples):
		var v: float = clampf(samples[i] * gain, -0.99, 0.99)
		var s16: int = int(round(v * 32767.0))
		pcm.encode_s16(i * 2, s16)

	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = pcm
	if loop_audio:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = total_samples
	else:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return wav


func _midi_to_hz(midi_note: float) -> float:
	return 440.0 * pow(2.0, (midi_note - 69.0) / 12.0)


func _noise_hash(seed_idx: int) -> float:
	var x: int = (seed_idx * 1103515245 + 12345) & 0x7FFFFFFF
	x = (x ^ (x >> 13)) * 1274126177
	x = x & 0x7FFFFFFF
	return (float(x) / 1073741823.5) - 1.0


func _mix_harp_note(
	buf: PackedFloat32Array,
	start_sec: float,
	dur_sec: float,
	freq_hz: float,
	amp: float,
	wrap_loop: bool
) -> void:
	var total: int = buf.size()
	var start_i: int = int(round(start_sec * float(SAMPLE_RATE)))
	var count: int = maxi(1, int(round(dur_sec * float(SAMPLE_RATE))))
	var attack_s: int = maxi(1, int(round(0.008 * float(SAMPLE_RATE))))
	for s: int in range(count):
		var idx: int = (start_i + s) % total if wrap_loop else (start_i + s)
		if idx < 0 or idx >= total:
			continue
		var t: float = float(s) / float(SAMPLE_RATE)
		var env: float = (float(s) / float(attack_s)) if s < attack_s else exp(-t * (2.6 / maxf(0.18, dur_sec)))
		var w1: float = sin(TAU * freq_hz * t)
		var w2: float = 0.36 * sin(TAU * freq_hz * 2.0 * t) * exp(-t * 4.8)
		var w3: float = 0.14 * sin(TAU * freq_hz * 3.0 * t) * exp(-t * 7.2)
		buf[idx] += (w1 + w2 + w3) * env * amp


func _mix_flute_note(
	buf: PackedFloat32Array,
	start_sec: float,
	dur_sec: float,
	freq_hz: float,
	amp: float,
	wrap_loop: bool
) -> void:
	var total: int = buf.size()
	var start_i: int = int(round(start_sec * float(SAMPLE_RATE)))
	var count: int = maxi(1, int(round(dur_sec * float(SAMPLE_RATE))))
	var att_end: float = minf(0.08, dur_sec * 0.25)
	var rel_start: float = maxf(att_end, dur_sec - minf(0.14, dur_sec * 0.35))
	for s: int in range(count):
		var idx: int = (start_i + s) % total if wrap_loop else (start_i + s)
		if idx < 0 or idx >= total:
			continue
		var t: float = float(s) / float(SAMPLE_RATE)
		var env: float = 1.0
		if t < att_end:
			env = sin((t / maxf(0.001, att_end)) * PI * 0.5)
		elif t > rel_start:
			env = cos(((t - rel_start) / maxf(0.001, dur_sec - rel_start)) * PI * 0.5)
		var vib: float = 1.0 + 0.004 * sin(TAU * 5.2 * t)
		var tone: float = sin(TAU * freq_hz * vib * t) + 0.18 * sin(TAU * freq_hz * 2.0 * vib * t)
		var breath: float = _noise_hash(idx + 911) * 0.035 * env
		buf[idx] += (tone * 0.85 + breath) * env * amp


func _mix_pad_note(
	buf: PackedFloat32Array,
	start_sec: float,
	dur_sec: float,
	freq_hz: float,
	amp: float,
	wrap_loop: bool
) -> void:
	var total: int = buf.size()
	var start_i: int = int(round(start_sec * float(SAMPLE_RATE)))
	var count: int = maxi(1, int(round(dur_sec * float(SAMPLE_RATE))))
	var fade_sec: float = minf(0.32, dur_sec * 0.32)
	for s: int in range(count):
		var idx: int = (start_i + s) % total if wrap_loop else (start_i + s)
		if idx < 0 or idx >= total:
			continue
		var t: float = float(s) / float(SAMPLE_RATE)
		var env: float = 1.0
		if t < fade_sec:
			env = t / maxf(0.001, fade_sec)
		elif t > dur_sec - fade_sec:
			env = (dur_sec - t) / maxf(0.001, fade_sec)
		env = clampf(env, 0.0, 1.0)
		var slow_lfo: float = 0.88 + 0.12 * sin(TAU * 0.8 * t)
		var sig: float = sin(TAU * freq_hz * t) + 0.25 * sin(TAU * freq_hz * 2.003 * t)
		buf[idx] += sig * env * slow_lfo * amp


func _mix_bass_note(
	buf: PackedFloat32Array,
	start_sec: float,
	dur_sec: float,
	freq_hz: float,
	amp: float,
	grit: float,
	wrap_loop: bool
) -> void:
	var total: int = buf.size()
	var start_i: int = int(round(start_sec * float(SAMPLE_RATE)))
	var count: int = maxi(1, int(round(dur_sec * float(SAMPLE_RATE))))
	var att_s: int = maxi(1, int(round(0.010 * float(SAMPLE_RATE))))
	for s: int in range(count):
		var idx: int = (start_i + s) % total if wrap_loop else (start_i + s)
		if idx < 0 or idx >= total:
			continue
		var t: float = float(s) / float(SAMPLE_RATE)
		var env: float = (float(s) / float(att_s)) if s < att_s else exp(-t * (2.4 / maxf(0.12, dur_sec)))
		var base: float = sin(TAU * freq_hz * t)
		var h2: float = (0.30 + grit * 0.35) * sin(TAU * freq_hz * 2.0 * t)
		var h3: float = (0.10 + grit * 0.28) * sin(TAU * freq_hz * 3.0 * t)
		var sig: float = base + h2 + h3
		if grit > 0.0:
			sig = tanh(sig * (1.0 + grit * 1.4))
		buf[idx] += sig * env * amp


func _mix_drum_hit(
	buf: PackedFloat32Array,
	start_sec: float,
	amp: float,
	is_kick: bool,
	wrap_loop: bool
) -> void:
	var total: int = buf.size()
	var start_i: int = int(round(start_sec * float(SAMPLE_RATE)))
	var dur_sec: float = 0.22 if is_kick else 0.11
	var count: int = maxi(1, int(round(dur_sec * float(SAMPLE_RATE))))
	var phase: float = 0.0
	for s: int in range(count):
		var idx: int = (start_i + s) % total if wrap_loop else (start_i + s)
		if idx < 0 or idx >= total:
			continue
		var t: float = float(s) / float(SAMPLE_RATE)
		if is_kick:
			var f: float = lerpf(135.0, 46.0, clampf(t / 0.12, 0.0, 1.0))
			phase += TAU * f / float(SAMPLE_RATE)
			var env: float = exp(-t * 16.0)
			buf[idx] += sin(phase) * env * amp
		else:
			var env_s: float = exp(-t * 32.0)
			var body: float = sin(TAU * 185.0 * t) * 0.28
			var snap: float = _noise_hash(s * 7 + start_i) * 0.72
			buf[idx] += (body + snap) * env_s * amp


# =============================================================================
# 4 DISTINCT SEAMLESS-LOOPING PROCEDURAL BGM THEMES
# =============================================================================
func _synthesize_bgm_track(track_id: StringName) -> AudioStreamWAV:
	match track_id:
		&"forest":
			return _gen_bgm_forest()
		&"dungeon":
			return _gen_bgm_dungeon()
		&"boss":
			return _gen_bgm_boss()
		_:
			return _gen_bgm_village()


func _gen_bgm_village() -> AudioStreamWAV:
	var bpm: float = 92.0
	var beat: float = 60.0 / bpm
	var total_beats: int = 16
	var buf: PackedFloat32Array = _create_float_buffer(float(total_beats) * beat)

	# Gmaj7 -> Dadd9 -> Em7 -> Cmaj7 warm acoustic harp arpeggios & flute
	var chords: Array[Array] = [
		[55.0, 59.0, 62.0, 66.0], # Gmaj7
		[50.0, 57.0, 62.0, 64.0], # Dadd9
		[52.0, 55.0, 59.0, 62.0], # Em7
		[48.0, 55.0, 59.0, 64.0], # Cmaj7
	]
	var pattern: Array[int] = [0, 1, 2, 3, 2, 1, 3, 2]
	for bar: int in range(4):
		var chord: Array = chords[bar]
		var bar_t: float = float(bar) * 4.0 * beat
		var root_midi: float = float(chord[0])
		_mix_pad_note(buf, bar_t, 4.15 * beat, _midi_to_hz(root_midi - 12.0), 0.14, true)
		_mix_pad_note(buf, bar_t, 4.15 * beat, _midi_to_hz(root_midi - 5.0), 0.10, true)
		for step: int in range(8):
			var midi_n: float = float(chord[pattern[step]])
			var t_off: float = bar_t + float(step) * 0.5 * beat
			_mix_harp_note(buf, t_off, 1.45 * beat, _midi_to_hz(midi_n), 0.22 if (step % 4 == 0) else 0.15, true)

	# Gentle warm flute melody floating over the harp
	var melody: Array[Array] = [
		[0.0, 1.5, 74.0], [1.5, 0.5, 78.0], [2.0, 2.0, 79.0],
		[4.0, 1.5, 76.0], [5.5, 0.5, 74.0], [6.0, 2.0, 69.0],
		[8.0, 1.5, 71.0], [9.5, 0.5, 74.0], [10.0, 2.0, 76.0],
		[12.0, 1.5, 74.0], [13.5, 0.5, 71.0], [14.0, 2.0, 67.0],
	]
	for note_spec: Array in melody:
		_mix_flute_note(
			buf,
			float(note_spec[0]) * beat,
			float(note_spec[1]) * beat,
			_midi_to_hz(float(note_spec[2])),
			0.17,
			true
		)

	return _finalize_wav(buf, true, 0.58)


func _gen_bgm_forest() -> AudioStreamWAV:
	var bpm: float = 112.0
	var beat: float = 60.0 / bpm
	var total_beats: int = 16
	var buf: PackedFloat32Array = _create_float_buffer(float(total_beats) * beat)

	# Dm -> C -> G -> Am rhythmic woodland adventure
	var chords: Array[Array] = [
		[50.0, 57.0, 62.0, 65.0], # Dm
		[48.0, 55.0, 60.0, 64.0], # C
		[43.0, 50.0, 55.0, 59.0], # G
		[45.0, 52.0, 57.0, 60.0], # Am
	]
	for bar: int in range(4):
		var bar_t: float = float(bar) * 4.0 * beat
		var chord: Array = chords[bar]
		var root_m: float = float(chord[0])
		_mix_bass_note(buf, bar_t, 1.4 * beat, _midi_to_hz(root_m - 12.0), 0.24, 0.08, true)
		_mix_bass_note(buf, bar_t + 2.0 * beat, 1.2 * beat, _midi_to_hz(root_m - 5.0), 0.20, 0.08, true)
		_mix_drum_hit(buf, bar_t, 0.22, true, true)
		_mix_drum_hit(buf, bar_t + 1.5 * beat, 0.14, true, true)
		_mix_drum_hit(buf, bar_t + 1.0 * beat, 0.08, false, true)
		_mix_drum_hit(buf, bar_t + 3.0 * beat, 0.09, false, true)
		for step: int in range(8):
			var c_note: float = float(chord[step % 4]) + (12.0 if step >= 4 else 0.0)
			_mix_harp_note(buf, bar_t + float(step) * 0.5 * beat, 0.85 * beat, _midi_to_hz(c_note), 0.13, true)

	var lead: Array[Array] = [
		[0.0, 0.75, 74.0], [0.75, 0.75, 77.0], [1.5, 0.5, 79.0], [2.0, 1.5, 81.0],
		[4.0, 1.0, 79.0], [5.0, 0.5, 76.0], [5.5, 0.5, 74.0], [6.0, 2.0, 72.0],
		[8.0, 0.75, 71.0], [8.75, 0.75, 74.0], [9.5, 0.5, 76.0], [10.0, 1.5, 79.0],
		[12.0, 1.0, 76.0], [13.0, 1.0, 74.0], [14.0, 2.0, 72.0],
	]
	for note_spec: Array in lead:
		_mix_flute_note(
			buf,
			float(note_spec[0]) * beat,
			float(note_spec[1]) * beat,
			_midi_to_hz(float(note_spec[2])),
			0.19,
			true
		)

	return _finalize_wav(buf, true, 0.62)


func _gen_bgm_dungeon() -> AudioStreamWAV:
	var bpm: float = 76.0
	var beat: float = 60.0 / bpm
	var total_beats: int = 16
	var buf: PackedFloat32Array = _create_float_buffer(float(total_beats) * beat)

	# Cm -> Db -> Cm -> G7b9 brooding sub-bass & eerie crypt chimes
	var roots: Array[float] = [36.0, 37.0, 36.0, 31.0]
	for bar: int in range(4):
		var bar_t: float = float(bar) * 4.0 * beat
		var r: float = roots[bar]
		_mix_pad_note(buf, bar_t, 4.25 * beat, _midi_to_hz(r), 0.28, true)
		_mix_pad_note(buf, bar_t, 4.25 * beat, _midi_to_hz(r + 7.0), 0.14, true)
		_mix_bass_note(buf, bar_t, 1.6 * beat, _midi_to_hz(r), 0.22, 0.18, true)
		_mix_drum_hit(buf, bar_t, 0.26, true, true)
		_mix_drum_hit(buf, bar_t + 0.42 * beat, 0.15, true, true)

	var chimes: Array[Array] = [
		[1.0, 2.4, 72.0], [3.0, 1.8, 75.0],
		[5.0, 2.6, 73.0], [7.0, 1.6, 72.0],
		[9.5, 2.2, 67.0], [11.5, 2.0, 70.0],
		[13.0, 1.6, 68.0], [14.5, 2.2, 67.0],
	]
	for chime_spec: Array in chimes:
		var freq: float = _midi_to_hz(float(chime_spec[2]))
		_mix_harp_note(buf, float(chime_spec[0]) * beat, float(chime_spec[1]) * beat, freq, 0.16, true)
		_mix_harp_note(buf, float(chime_spec[0]) * beat, float(chime_spec[1]) * 0.7 * beat, freq * 2.005, 0.06, true)

	return _finalize_wav(buf, true, 0.60)


func _gen_bgm_boss() -> AudioStreamWAV:
	var bpm: float = 148.0
	var beat: float = 60.0 / bpm
	var total_beats: int = 32
	var buf: PackedFloat32Array = _create_float_buffer(float(total_beats) * beat)

	# Dm -> Bb -> Gm -> A7 driving fast boss battle ostinato
	var bar_roots: Array[float] = [38.0, 38.0, 34.0, 34.0, 31.0, 31.0, 33.0, 33.0]
	var ostinato_offsets: Array[float] = [0.0, 0.0, 7.0, 0.0, 10.0, 7.0, 3.0, 5.0]
	for bar: int in range(8):
		var bar_t: float = float(bar) * 4.0 * beat
		var root_m: float = bar_roots[bar]
		_mix_pad_note(buf, bar_t, 4.05 * beat, _midi_to_hz(root_m + 12.0), 0.14, true)
		_mix_drum_hit(buf, bar_t, 0.42, true, true)
		_mix_drum_hit(buf, bar_t + 1.0 * beat, 0.24, false, true)
		_mix_drum_hit(buf, bar_t + 1.5 * beat, 0.30, true, true)
		_mix_drum_hit(buf, bar_t + 2.0 * beat, 0.40, true, true)
		_mix_drum_hit(buf, bar_t + 3.0 * beat, 0.26, false, true)
		_mix_drum_hit(buf, bar_t + 3.5 * beat, 0.22, false, true)
		for step: int in range(8):
			var note_m: float = root_m + ostinato_offsets[step]
			var step_t: float = bar_t + float(step) * 0.5 * beat
			_mix_bass_note(buf, step_t, 0.48 * beat, _midi_to_hz(note_m), 0.28, 0.48, true)

	# Intense dramatic minor combat melody
	var motif: Array[Array] = [
		[0.0, 1.5, 69.0], [1.5, 0.5, 70.0], [2.0, 1.5, 74.0], [3.5, 0.5, 72.0],
		[4.0, 2.0, 69.0], [6.0, 1.0, 65.0], [7.0, 1.0, 67.0],
		[8.0, 1.5, 70.0], [9.5, 0.5, 72.0], [10.0, 2.0, 74.0],
		[12.0, 1.5, 72.0], [13.5, 0.5, 70.0], [14.0, 2.0, 69.0],
		[16.0, 1.5, 74.0], [17.5, 0.5, 77.0], [18.0, 2.0, 79.0],
		[20.0, 1.5, 77.0], [21.5, 0.5, 74.0], [22.0, 2.0, 70.0],
		[24.0, 1.5, 73.0], [25.5, 0.5, 76.0], [26.0, 1.5, 79.0], [27.5, 0.5, 77.0],
		[28.0, 1.5, 76.0], [29.5, 0.5, 73.0], [30.0, 2.0, 69.0],
	]
	for n_spec: Array in motif:
		_mix_flute_note(
			buf,
			float(n_spec[0]) * beat,
			float(n_spec[1]) * beat,
			_midi_to_hz(float(n_spec[2])),
			0.20,
			true
		)

	return _finalize_wav(buf, true, 0.68)


# =============================================================================
# 16 CLEAN PROCEDURAL SFX GENERATORS (16-BIT PCM FALLBACK)
# =============================================================================
func _synthesize_sfx_clip(sfx_id: StringName) -> AudioStreamWAV:
	match sfx_id:
		&"slash":
			return _gen_sfx_slash()
		&"heavy_slash":
			return _gen_sfx_heavy_slash()
		&"hit_impact":
			return _gen_sfx_hit_impact()
		&"parry_clang":
			return _gen_sfx_parry_clang()
		&"guard_block":
			return _gen_sfx_guard_block()
		&"dodge":
			return _gen_sfx_dodge()
		&"arrow_shot":
			return _gen_sfx_arrow_shot()
		&"magic_cast":
			return _gen_sfx_magic_cast()
		&"spike_warn":
			return _gen_sfx_spike_warn()
		&"spike_trigger":
			return _gen_sfx_spike_trigger()
		&"ui_hover":
			return _gen_sfx_ui_hover()
		&"ui_click":
			return _gen_sfx_ui_click()
		&"chest_open":
			return _gen_sfx_chest_open()
		&"save_chime":
			return _gen_sfx_save_chime()
		&"boss_roar":
			return _gen_sfx_boss_roar()
		&"victory_fanfare":
			return _gen_sfx_victory_fanfare()
		_:
			return _gen_sfx_ui_click()


func _gen_sfx_slash() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(0.17)
	var lp: float = 0.0
	var phase: float = 0.0
	for i: int in range(buf.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		var norm: float = clampf(t / 0.17, 0.0, 1.0)
		var env: float = sin(norm * PI) * exp(-t * 8.0)
		var noise: float = _noise_hash(i + 17)
		var cutoff: float = lerpf(0.55, 0.12, norm)
		lp += (noise - lp) * cutoff
		var high: float = noise - lp
		var freq: float = lerpf(640.0, 170.0, norm)
		phase += TAU * freq / float(SAMPLE_RATE)
		buf[i] = (high * 0.72 + lp * 0.35 + sin(phase) * 0.24) * env
	return _finalize_wav(buf, false, 0.72)


func _gen_sfx_heavy_slash() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(0.28)
	var lp: float = 0.0
	var phase: float = 0.0
	for i: int in range(buf.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		var norm: float = clampf(t / 0.28, 0.0, 1.0)
		var whoosh_env: float = sin(minf(1.0, t / 0.22) * PI) * exp(-t * 5.2)
		var noise: float = _noise_hash(i + 71)
		lp += (noise - lp) * lerpf(0.42, 0.08, norm)
		var sub_f: float = lerpf(165.0, 46.0, clampf(t / 0.18, 0.0, 1.0))
		phase += TAU * sub_f / float(SAMPLE_RATE)
		var thud: float = sin(phase) * exp(-t * 11.0)
		buf[i] = tanh((lp * whoosh_env * 1.15 + thud * 0.95) * 1.35)
	return _finalize_wav(buf, false, 0.80)


func _gen_sfx_hit_impact() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(0.13)
	var phase: float = 0.0
	for i: int in range(buf.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		var f: float = lerpf(210.0, 62.0, clampf(t / 0.09, 0.0, 1.0))
		phase += TAU * f / float(SAMPLE_RATE)
		var body: float = sin(phase) * exp(-t * 24.0)
		var crack: float = _noise_hash(i + 201) * exp(-t * 55.0) * 0.55
		buf[i] = tanh((body * 0.95 + crack) * 1.25)
	return _finalize_wav(buf, false, 0.74)


func _gen_sfx_parry_clang() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(0.38)
	var freqs: Array[float] = [1320.0, 2048.0, 2890.0, 3910.0]
	var amps: Array[float] = [0.42, 0.34, 0.24, 0.16]
	for i: int in range(buf.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		var ring: float = 0.0
		for h: int in range(freqs.size()):
			var decay: float = 8.5 + float(h) * 3.8
			ring += sin(TAU * freqs[h] * t) * amps[h] * exp(-t * decay)
		var snap: float = _noise_hash(i + 409) * exp(-t * 68.0) * 0.52
		buf[i] = ring + snap
	return _finalize_wav(buf, false, 0.80)


func _gen_sfx_guard_block() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(0.15)
	var phase: float = 0.0
	for i: int in range(buf.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		phase += TAU * lerpf(280.0, 95.0, clampf(t / 0.10, 0.0, 1.0)) / float(SAMPLE_RATE)
		var clunk: float = (sin(phase) * 0.75 + sin(TAU * 690.0 * t) * 0.28) * exp(-t * 22.0)
		var grit: float = _noise_hash(i + 513) * exp(-t * 48.0) * 0.36
		buf[i] = clunk + grit
	return _finalize_wav(buf, false, 0.72)


func _gen_sfx_dodge() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(0.21)
	var lp: float = 0.0
	for i: int in range(buf.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		var norm: float = clampf(t / 0.21, 0.0, 1.0)
		var env: float = sin(norm * PI)
		var noise: float = _noise_hash(i + 701)
		var alpha: float = lerpf(0.08, 0.42, sin(norm * PI))
		lp += (noise - lp) * alpha
		buf[i] = lp * env * 1.15
	return _finalize_wav(buf, false, 0.65)


func _gen_sfx_arrow_shot() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(0.18)
	var lp: float = 0.0
	var twang_phase: float = 0.0
	for i: int in range(buf.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		var norm: float = clampf(t / 0.18, 0.0, 1.0)
		var f_twang: float = lerpf(320.0, 165.0, clampf(t / 0.12, 0.0, 1.0))
		twang_phase += TAU * f_twang / float(SAMPLE_RATE)
		var twang: float = sin(twang_phase) * exp(-t * 24.0) * 0.58
		var noise: float = _noise_hash(i + 881)
		lp += (noise - lp) * 0.38
		var zip: float = (noise - lp) * sin(norm * PI) * 0.55
		buf[i] = twang + zip
	return _finalize_wav(buf, false, 0.72)


func _gen_sfx_magic_cast() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(0.30)
	var phase: float = 0.0
	for i: int in range(buf.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		var norm: float = clampf(t / 0.30, 0.0, 1.0)
		var f: float = lerpf(420.0, 1180.0, pow(norm, 0.65))
		phase += TAU * f / float(SAMPLE_RATE)
		var env: float = sin(minf(1.0, t / 0.04) * PI * 0.5) * exp(-t * 7.2)
		var shimmer: float = sin(TAU * 1560.0 * t) * 0.25 + sin(TAU * 2340.0 * t) * 0.14
		var burst: float = _noise_hash(i + 977) * exp(-t * 20.0) * 0.28
		buf[i] = (sin(phase) * 0.62 + shimmer + burst) * env
	return _finalize_wav(buf, false, 0.72)


func _gen_sfx_spike_warn() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(0.13)
	var clicks: Array[float] = [0.0, 0.058]
	for c_time: float in clicks:
		var start_i: int = int(round(c_time * float(SAMPLE_RATE)))
		var click_len: int = int(round(0.032 * float(SAMPLE_RATE)))
		for s: int in range(click_len):
			var idx: int = start_i + s
			if idx >= buf.size():
				break
			var t: float = float(s) / float(SAMPLE_RATE)
			var env: float = exp(-t * 110.0)
			buf[idx] += (sin(TAU * 1680.0 * t) * 0.55 + _noise_hash(idx + 33) * 0.45) * env
	return _finalize_wav(buf, false, 0.64)


func _gen_sfx_spike_trigger() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(0.24)
	var phase: float = 0.0
	for i: int in range(buf.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		phase += TAU * lerpf(980.0, 260.0, clampf(t / 0.10, 0.0, 1.0)) / float(SAMPLE_RATE)
		var stab: float = sin(phase) * exp(-t * 18.0) * 0.58
		var clang: float = sin(TAU * 2260.0 * t) * exp(-t * 14.0) * 0.28
		var scrape: float = _noise_hash(i + 1231) * exp(-t * 28.0) * 0.42
		buf[i] = tanh((stab + clang + scrape) * 1.25)
	return _finalize_wav(buf, false, 0.74)


func _gen_sfx_ui_hover() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(0.05)
	for i: int in range(buf.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		var env: float = sin(clampf(t / 0.05, 0.0, 1.0) * PI) * exp(-t * 36.0)
		buf[i] = sin(TAU * 980.0 * t) * env * 0.42
	return _finalize_wav(buf, false, 0.42)


func _gen_sfx_ui_click() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(0.09)
	_mix_harp_note(buf, 0.0, 0.05, _midi_to_hz(74.0), 0.36, false)
	_mix_harp_note(buf, 0.025, 0.06, _midi_to_hz(81.0), 0.28, false)
	return _finalize_wav(buf, false, 0.56)


func _gen_sfx_chest_open() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(0.58)
	_mix_drum_hit(buf, 0.0, 0.35, true, false)
	var notes: Array[float] = [79.0, 83.0, 86.0, 91.0] # G5, B5, D6, G6
	for n_idx: int in range(notes.size()):
		_mix_harp_note(buf, 0.06 + float(n_idx) * 0.075, 0.34, _midi_to_hz(notes[n_idx]), 0.34, false)
	return _finalize_wav(buf, false, 0.72)


func _gen_sfx_save_chime() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(0.42)
	var notes: Array[float] = [74.0, 78.0, 81.0, 86.0] # D5, F#5, A5, D6
	for n_idx: int in range(notes.size()):
		_mix_harp_note(buf, float(n_idx) * 0.05, 0.28, _midi_to_hz(notes[n_idx]), 0.25, false)
	return _finalize_wav(buf, false, 0.58)


func _gen_sfx_boss_roar() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(0.70)
	var phase_a: float = 0.0
	var phase_b: float = 0.0
	var lp: float = 0.0
	for i: int in range(buf.size()):
		var t: float = float(i) / float(SAMPLE_RATE)
		var norm: float = clampf(t / 0.70, 0.0, 1.0)
		var env: float = sin(minf(1.0, t / 0.08) * PI * 0.5) * pow(1.0 - norm, 1.35)
		var pitch_drop: float = lerpf(132.0, 58.0, pow(norm, 0.7))
		var wob: float = 1.0 + 0.06 * sin(TAU * 18.0 * t)
		phase_a += TAU * pitch_drop * wob / float(SAMPLE_RATE)
		phase_b += TAU * (pitch_drop * 1.498) * wob / float(SAMPLE_RATE)
		var noise: float = _noise_hash(i + 1777)
		lp += (noise - lp) * 0.20
		var growl: float = sin(phase_a) * 0.65 + sin(phase_b) * 0.35 + lp * 0.55
		buf[i] = tanh(growl * 1.8) * env
	return _finalize_wav(buf, false, 0.78)


func _gen_sfx_victory_fanfare() -> AudioStreamWAV:
	var buf: PackedFloat32Array = _create_float_buffer(1.40)
	var arp: Array[Array] = [
		[0.00, 0.22, 62.0], # D4
		[0.14, 0.22, 66.0], # F#4
		[0.28, 0.22, 69.0], # A4
		[0.42, 0.92, 74.0], # D5
	]
	for spec: Array in arp:
		var t0: float = float(spec[0])
		var dur: float = float(spec[1])
		var f: float = _midi_to_hz(float(spec[2]))
		_mix_flute_note(buf, t0, dur, f, 0.30, false)
		_mix_harp_note(buf, t0, dur, f, 0.28, false)
	# Triumphant final D Major chord
	_mix_pad_note(buf, 0.42, 0.96, _midi_to_hz(62.0), 0.20, false)
	_mix_pad_note(buf, 0.42, 0.96, _midi_to_hz(66.0), 0.16, false)
	_mix_pad_note(buf, 0.42, 0.96, _midi_to_hz(69.0), 0.18, false)
	_mix_pad_note(buf, 0.42, 0.96, _midi_to_hz(74.0), 0.22, false)
	return _finalize_wav(buf, false, 0.78)
