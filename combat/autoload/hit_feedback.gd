extends Node
## Global Hit Feedback Singleton (Autoload: HitFeedback)
## Provides modular:
##  1. Hitstop (default 0.05s real-time frame freeze)
##  2. Brief White Flash overlay on hit target's MeshInstance3D nodes
##  3. Hit Spark particle burst at impact point
##  4. Subtle 2.5D Camera Shake

signal camera_shake_requested(intensity: float, duration: float)

enum FloatingTextType {
	NORMAL_DAMAGE,
	CRIT_DAMAGE,
	PLAYER_DAMAGE,
	PARRY,
	DEFLECT,
	BLOCKED,
	STAGGERED,
	SHIELD_EQUIP,
	PARTY_ORDER_ATTACK,
	PARTY_ORDER_FOLLOW,
	HEAL,
	SMASH_CALLOUT,
	SMOKE_CALLOUT,
	DODGE,
}

const DEFAULT_HITSTOP_SEC: float = 0.05
const DEFAULT_FLASH_SEC: float = 0.09
const HITSTOP_TIME_SCALE: float = 0.03

const PLAYER_BASE_CRIT_CHANCE: float = 0.15
const CRIT_DAMAGE_MULTIPLIER: float = 1.75

const PARRY_HITSTOP_SEC: float = 0.08
const PARRY_SHAKE_INTENSITY: float = 0.30
const PARRY_SHAKE_DURATION: float = 0.22
const PARRY_SPARK_COLOR: Color = Color(1.0, 0.86, 0.26, 1.0)

const HIT_FLASH_SHADER := preload("res://combat/shaders/hit_flash.gdshader")
const HIT_SPARK_SCENE := preload("res://combat/vfx/hit_spark_vfx.tscn")

const DODGE_TARGET_MIN_INTERVAL_USEC: int = 240_000
const DODGE_SOURCE_MIN_INTERVAL_USEC: int = 500_000

var _hitstop_end_usec: int = 0
var _is_in_hitstop: bool = false
var _active_flashes: Array[Dictionary] = []
var _dodge_callout_timestamps: Dictionary = {}
var _registered_camera: Node = null
var screen_shake_enabled: bool = true


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_default_input_actions()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func register_camera(cam: Node) -> void:
	_registered_camera = cam


## Trigger complete hit feedback package from any weapon, projectile, or enemy attack.
func trigger_hit(
	target: Node3D,
	hit_world_pos: Vector3,
	hitstop_duration: float = DEFAULT_HITSTOP_SEC,
	shake_intensity: float = 0.14,
	shake_duration: float = 0.14,
	spark_color: Color = Color(1.0, 0.86, 0.38, 1.0),
	flash_duration: float = DEFAULT_FLASH_SEC
) -> void:
	if hitstop_duration > 0.0:
		apply_hitstop(hitstop_duration)
	if is_instance_valid(target) and flash_duration > 0.0:
		flash_target_white(target, flash_duration)
	spawn_hit_spark(hit_world_pos, spark_color)
	if shake_intensity > 0.0:
		request_camera_shake(shake_intensity, shake_duration)


func apply_hitstop(duration_sec: float = DEFAULT_HITSTOP_SEC) -> void:
	var now_usec := Time.get_ticks_usec()
	var target_end := now_usec + int(duration_sec * 1_000_000.0)
	if target_end > _hitstop_end_usec:
		_hitstop_end_usec = target_end
	if not _is_in_hitstop:
		_is_in_hitstop = true
		Engine.time_scale = HITSTOP_TIME_SCALE


func flash_target_white(target: Node, duration_sec: float = DEFAULT_FLASH_SEC) -> void:
	flash_target_color(target, Color(1.0, 1.0, 1.0, 0.92), duration_sec)


func flash_target_color(target: Node, color: Color, duration_sec: float = DEFAULT_FLASH_SEC) -> void:
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(target, meshes)
	if meshes.is_empty():
		return

	# Clean up any existing flash on this same target first
	for i in range(_active_flashes.size() - 1, -1, -1):
		if _active_flashes[i].get("target") == target:
			_clear_flash_entry(_active_flashes[i])
			_active_flashes.remove_at(i)

	var mat := ShaderMaterial.new()
	mat.shader = HIT_FLASH_SHADER
	mat.set_shader_parameter("flash_color", color)
	mat.set_shader_parameter("intensity", 1.0)

	for m in meshes:
		if is_instance_valid(m):
			m.material_overlay = mat

	var now_usec := Time.get_ticks_usec()
	_active_flashes.append({
		"target": target,
		"meshes": meshes,
		"material": mat,
		"start_usec": now_usec,
		"duration_usec": max(1, int(duration_sec * 1_000_000.0)),
	})


## Trigger complete Perfect Parry feedback:
##  - Procedural shield bash on upperarm.l, lowerarm.l, and chest
##  - Pronounced 0.08s real-time Hitstop & sharp camera shake (only when `apply_screen_feel` is true)
##  - Shockwave ring + golden spark burst at `handslot.l` world position
func trigger_parry(
	parrier: Node3D,
	shield_world_pos: Vector3,
	forward_dir: Vector3 = Vector3.FORWARD,
	apply_screen_feel: bool = true
) -> void:
	if is_instance_valid(parrier):
		var combat_comp: Node = parrier.get_node_or_null("ProceduralCombatComponent")
		if combat_comp != null and combat_comp.has_method("play_procedural_parry_bash"):
			combat_comp.call("play_procedural_parry_bash")
		elif parrier.has_method("play_procedural_parry_bash"):
			parrier.call("play_procedural_parry_bash")
		flash_target_color(parrier, Color(1.0, 0.92, 0.45, 0.80), 0.12)

	if apply_screen_feel:
		apply_hitstop(PARRY_HITSTOP_SEC)
		request_camera_shake(PARRY_SHAKE_INTENSITY, PARRY_SHAKE_DURATION)
	AudioManager.play_sfx(&"parry_clang", 0.5 if apply_screen_feel else -3.5)
	spawn_parry_vfx(shield_world_pos, forward_dir)


## Trigger subtle Normal Guard / Shield Block feedback (small spark + light recoil).
func trigger_guard_block(
	blocker: Node3D,
	shield_world_pos: Vector3,
	forward_dir: Vector3 = Vector3.FORWARD,
	apply_screen_feel: bool = true
) -> void:
	if is_instance_valid(blocker):
		var combat_comp: Node = blocker.get_node_or_null("ProceduralCombatComponent")
		if combat_comp != null and combat_comp.has_method("play_procedural_guard_recoil"):
			combat_comp.call("play_procedural_guard_recoil")
	if apply_screen_feel:
		request_camera_shake(0.08, 0.09)
	AudioManager.play_sfx(&"guard_block", -1.5 if apply_screen_feel else -4.5)
	spawn_guard_spark(shield_world_pos, forward_dir)


## Trigger soft cyan-white DODGE! evade feedback with brief anti-spam per target and per attack source.
## Never applies hitstop or camera shake.
func trigger_dodge_feedback(target: Node3D, attack_source: Object = null) -> void:
	if target == null or not is_instance_valid(target):
		return
	var now_usec: int = Time.get_ticks_usec()
	var target_id: int = target.get_instance_id()
	var target_key: String = "t:%d" % target_id
	var last_target_usec: int = int(_dodge_callout_timestamps.get(target_key, 0))
	if last_target_usec > 0 and (now_usec - last_target_usec) < DODGE_TARGET_MIN_INTERVAL_USEC:
		return

	if attack_source != null and is_instance_valid(attack_source):
		var pair_key: String = "p:%d:%d" % [target_id, attack_source.get_instance_id()]
		var last_pair_usec: int = int(_dodge_callout_timestamps.get(pair_key, 0))
		if last_pair_usec > 0 and (now_usec - last_pair_usec) < DODGE_SOURCE_MIN_INTERVAL_USEC:
			return
		_dodge_callout_timestamps[pair_key] = now_usec

	_dodge_callout_timestamps[target_key] = now_usec
	if _dodge_callout_timestamps.size() > 48:
		var stale_keys: Array[String] = []
		for k: Variant in _dodge_callout_timestamps.keys():
			var ks: String = String(k)
			var ts: int = int(_dodge_callout_timestamps.get(ks, 0))
			if (now_usec - ts) > 1_500_000:
				stale_keys.append(ks)
		for sk: String in stale_keys:
			_dodge_callout_timestamps.erase(sk)

	flash_target_color(target, Color(0.72, 0.98, 1.0, 0.62), 0.10)
	spawn_floating_text("DODGE!", target.global_position + Vector3(0.0, 2.18, 0.0), FloatingTextType.DODGE)
	if target.has_method("on_evaded_attack"):
		target.call("on_evaded_attack", attack_source)


func spawn_parry_vfx(world_pos: Vector3, forward_dir: Vector3 = Vector3.FORWARD) -> void:
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return
	var vfx := ParryShockwaveVFX.new()
	vfx.add_to_group("combat_vfx")
	scene_root.add_child(vfx)
	vfx.setup_and_place(world_pos, forward_dir)


func spawn_guard_spark(world_pos: Vector3, forward_dir: Vector3 = Vector3.FORWARD) -> void:
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return
	var vfx := GuardBlockSparkVFX.new()
	vfx.add_to_group("combat_vfx")
	scene_root.add_child(vfx)
	vfx.setup_and_place(world_pos, forward_dir)


func spawn_hit_spark(world_pos: Vector3, spark_color: Color = Color(1.0, 0.86, 0.38, 1.0)) -> void:
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return
	var spark := HIT_SPARK_SCENE.instantiate() as Node3D
	scene_root.add_child(spark)
	spark.global_position = world_pos
	if spark.has_method("setup"):
		spark.call("setup", spark_color)


func get_actor_crit_chance_bonus(actor: Node) -> float:
	if actor != null and is_instance_valid(actor) and actor.has_method("get_class_profile"):
		var cls_val: Variant = actor.call("get_class_profile")
		if cls_val is ClassProfile:
			return maxf(0.0, (cls_val as ClassProfile).crit_chance_bonus)
	return 0.0


## Evaluates Critical Hit rules:
##  - Deflected projectiles (force_crit = true) count as CRIT_DAMAGE (keeping their 2x deflected damage).
##  - Player/Companion attacking a Staggered enemy gets 100% Guaranteed Crit (1.75x damage).
##  - Player/Companion attacking normally gets 15% base Crit chance + ClassProfile.crit_chance_bonus (1.75x damage).
func evaluate_attack_damage(
	base_damage: float,
	target: Node3D,
	is_player_attacker: bool,
	force_crit: bool = false,
	crit_chance_bonus: float = 0.0
) -> Dictionary:
	if force_crit:
		return {
			"damage": base_damage,
			"is_crit": true,
			"is_stagger_crit": false,
		}
	if is_player_attacker:
		var target_staggered: bool = (
			is_instance_valid(target)
			and target.has_method("is_staggered")
			and bool(target.call("is_staggered"))
		)
		if target_staggered:
			return {
				"damage": base_damage * CRIT_DAMAGE_MULTIPLIER,
				"is_crit": true,
				"is_stagger_crit": true,
			}
		var effective_crit_chance: float = clampf(PLAYER_BASE_CRIT_CHANCE + maxf(0.0, crit_chance_bonus), 0.0, 1.0)
		if randf() < effective_crit_chance:
			return {
				"damage": base_damage * CRIT_DAMAGE_MULTIPLIER,
				"is_crit": true,
				"is_stagger_crit": false,
			}
	return {
		"damage": base_damage,
		"is_crit": false,
		"is_stagger_crit": false,
	}


## Spawns a styled 3D FloatingTextVFX (damage numbers or PARRY/DEFLECT/BLOCKED/STAGGERED callouts).
func spawn_floating_text(
	text: String,
	world_pos: Vector3,
	text_type: FloatingTextType = FloatingTextType.NORMAL_DAMAGE
) -> void:
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return

	var cfg := {
		"text": text,
		"world_pos": world_pos,
		"color": Color("#FFFFFF"),
		"outline_color": Color(0.04, 0.04, 0.06, 1.0),
		"font_size": 34,
		"outline_size": 11,
		"peak_scale": 1.15,
		"duration": 0.70,
		"rise_velocity": 2.7,
		"gravity": 4.8,
		"jitter_x": 0.32,
		"jitter_z": 0.16,
		"jitter_y": 0.12,
		"is_callout": false,
	}

	match text_type:
		FloatingTextType.NORMAL_DAMAGE:
			cfg["color"] = Color("#FFFFFF")
			cfg["font_size"] = 34
			cfg["outline_size"] = 11
			cfg["peak_scale"] = 1.14
			cfg["duration"] = 0.68
		FloatingTextType.CRIT_DAMAGE:
			cfg["color"] = Color("#FFD23F")
			cfg["outline_color"] = Color(0.14, 0.06, 0.0, 1.0)
			cfg["font_size"] = 48 # ~1.4x normal size
			cfg["outline_size"] = 15
			cfg["peak_scale"] = 1.36
			cfg["duration"] = 0.84
			cfg["rise_velocity"] = 3.25
			cfg["gravity"] = 4.5
		FloatingTextType.PLAYER_DAMAGE:
			cfg["color"] = Color("#FF4D4D")
			cfg["outline_color"] = Color(0.14, 0.02, 0.02, 1.0)
			cfg["font_size"] = 36
			cfg["outline_size"] = 12
			cfg["peak_scale"] = 1.22
			cfg["duration"] = 0.72
			cfg["rise_velocity"] = 2.65
			cfg["gravity"] = 5.0
		FloatingTextType.PARRY:
			cfg["color"] = Color("#FFE44D")
			cfg["outline_color"] = Color(0.06, 0.22, 0.28, 1.0)
			cfg["font_size"] = 46
			cfg["outline_size"] = 14
			cfg["peak_scale"] = 1.38
			cfg["duration"] = 0.82
			cfg["rise_velocity"] = 2.55
			cfg["jitter_x"] = 0.08
			cfg["jitter_z"] = 0.05
			cfg["jitter_y"] = 0.04
			cfg["is_callout"] = true
		FloatingTextType.DEFLECT:
			cfg["color"] = Color("#66F7FF")
			cfg["outline_color"] = Color(0.24, 0.16, 0.02, 1.0)
			cfg["font_size"] = 46
			cfg["outline_size"] = 14
			cfg["peak_scale"] = 1.38
			cfg["duration"] = 0.82
			cfg["rise_velocity"] = 2.65
			cfg["jitter_x"] = 0.08
			cfg["jitter_z"] = 0.05
			cfg["jitter_y"] = 0.04
			cfg["is_callout"] = true
		FloatingTextType.BLOCKED:
			cfg["color"] = Color("#A8DADC")
			cfg["outline_color"] = Color(0.05, 0.09, 0.14, 1.0)
			cfg["font_size"] = 32
			cfg["outline_size"] = 10
			cfg["peak_scale"] = 1.16
			cfg["duration"] = 0.68
			cfg["rise_velocity"] = 2.0
			cfg["jitter_x"] = 0.10
			cfg["jitter_z"] = 0.06
			cfg["jitter_y"] = 0.04
			cfg["is_callout"] = true
		FloatingTextType.STAGGERED:
			cfg["color"] = Color("#FFB02E")
			cfg["outline_color"] = Color(0.18, 0.06, 0.0, 1.0)
			cfg["font_size"] = 40
			cfg["outline_size"] = 13
			cfg["peak_scale"] = 1.30
			cfg["duration"] = 0.85
			cfg["rise_velocity"] = 2.25
			cfg["jitter_x"] = 0.08
			cfg["jitter_z"] = 0.05
			cfg["jitter_y"] = 0.04
			cfg["is_callout"] = true
		FloatingTextType.SHIELD_EQUIP:
			cfg["color"] = Color("#F5D076")
			cfg["outline_color"] = Color(0.08, 0.06, 0.03, 1.0)
			cfg["font_size"] = 30
			cfg["outline_size"] = 10
			cfg["peak_scale"] = 1.18
			cfg["duration"] = 0.85
			cfg["rise_velocity"] = 1.75
			cfg["jitter_x"] = 0.02
			cfg["jitter_z"] = 0.02
			cfg["jitter_y"] = 0.0
			cfg["is_callout"] = true
		FloatingTextType.PARTY_ORDER_ATTACK:
			cfg["color"] = Color("#FFB84D")
			cfg["outline_color"] = Color(0.16, 0.05, 0.02, 1.0)
			cfg["font_size"] = 34
			cfg["outline_size"] = 11
			cfg["peak_scale"] = 1.24
			cfg["duration"] = 0.82
			cfg["rise_velocity"] = 1.95
			cfg["jitter_x"] = 0.02
			cfg["jitter_z"] = 0.02
			cfg["jitter_y"] = 0.0
			cfg["is_callout"] = true
		FloatingTextType.PARTY_ORDER_FOLLOW:
			cfg["color"] = Color("#63F5E8")
			cfg["outline_color"] = Color(0.03, 0.12, 0.16, 1.0)
			cfg["font_size"] = 34
			cfg["outline_size"] = 11
			cfg["peak_scale"] = 1.24
			cfg["duration"] = 0.82
			cfg["rise_velocity"] = 1.95
			cfg["jitter_x"] = 0.02
			cfg["jitter_z"] = 0.02
			cfg["jitter_y"] = 0.0
			cfg["is_callout"] = true
		FloatingTextType.HEAL:
			cfg["color"] = Color("#4DFF88")
			cfg["outline_color"] = Color(0.03, 0.16, 0.07, 1.0)
			cfg["font_size"] = 36
			cfg["outline_size"] = 12
			cfg["peak_scale"] = 1.26
			cfg["duration"] = 0.88
			cfg["rise_velocity"] = 2.10
			cfg["jitter_x"] = 0.10
			cfg["jitter_z"] = 0.06
			cfg["jitter_y"] = 0.04
			cfg["is_callout"] = true
		FloatingTextType.SMASH_CALLOUT:
			cfg["color"] = Color("#FF6A2B")
			cfg["outline_color"] = Color(0.20, 0.04, 0.01, 1.0)
			cfg["font_size"] = 46
			cfg["outline_size"] = 14
			cfg["peak_scale"] = 1.38
			cfg["duration"] = 0.86
			cfg["rise_velocity"] = 2.45
			cfg["jitter_x"] = 0.06
			cfg["jitter_z"] = 0.04
			cfg["jitter_y"] = 0.03
			cfg["is_callout"] = true
		FloatingTextType.SMOKE_CALLOUT:
			cfg["color"] = Color("#D6A8FF")
			cfg["outline_color"] = Color(0.11, 0.05, 0.18, 1.0)
			cfg["font_size"] = 44
			cfg["outline_size"] = 13
			cfg["peak_scale"] = 1.32
			cfg["duration"] = 0.86
			cfg["rise_velocity"] = 2.30
			cfg["jitter_x"] = 0.06
			cfg["jitter_z"] = 0.04
			cfg["jitter_y"] = 0.03
			cfg["is_callout"] = true
		FloatingTextType.DODGE:
			cfg["color"] = Color("#7AF8FF")
			cfg["outline_color"] = Color(0.03, 0.13, 0.18, 1.0)
			cfg["font_size"] = 42
			cfg["outline_size"] = 13
			cfg["peak_scale"] = 1.32
			cfg["duration"] = 0.78
			cfg["rise_velocity"] = 2.45
			cfg["jitter_x"] = 0.08
			cfg["jitter_z"] = 0.04
			cfg["jitter_y"] = 0.03
			cfg["is_callout"] = true

	var floating: FloatingTextVFX = FloatingTextVFX.new()
	scene_root.add_child(floating)
	floating.setup(cfg)


## Spawns a custom-colored 3D callout text (used for Loot Pickups & Treasure Chest rewards).
func spawn_loot_callout(text: String, world_pos: Vector3, text_color: Color) -> void:
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		return
	var cfg: Dictionary = {
		"text": text,
		"world_pos": world_pos,
		"color": text_color,
		"outline_color": Color(0.04, 0.04, 0.06, 1.0),
		"font_size": 31,
		"outline_size": 10,
		"peak_scale": 1.22,
		"duration": 0.96,
		"rise_velocity": 1.85,
		"gravity": 4.2,
		"jitter_x": 0.16,
		"jitter_z": 0.10,
		"jitter_y": 0.06,
		"is_callout": true,
	}
	var floating: FloatingTextVFX = FloatingTextVFX.new()
	scene_root.add_child(floating)
	floating.setup(cfg)


## Formats and spawns a rounded damage number with automatic Player / Crit / Normal styling.
func spawn_damage_number(
	damage_amount: float,
	world_pos: Vector3,
	target: Node3D,
	is_crit: bool = false
) -> void:
	var dmg_int := maxi(1, roundi(damage_amount))
	var is_ally_target: bool = is_instance_valid(target) and (
		target.is_in_group("player")
		or (target.has_method("get_faction") and bool(target.call("get_faction") == &"player"))
	)
	if is_ally_target:
		spawn_floating_text("-%d" % dmg_int, world_pos, FloatingTextType.PLAYER_DAMAGE)
	elif is_crit:
		spawn_floating_text("%d!" % dmg_int, world_pos, FloatingTextType.CRIT_DAMAGE)
	else:
		spawn_floating_text("%d" % dmg_int, world_pos, FloatingTextType.NORMAL_DAMAGE)


func request_camera_shake(intensity: float = 0.14, duration: float = 0.14) -> void:
	if not screen_shake_enabled:
		return
	camera_shake_requested.emit(intensity, duration)
	if is_instance_valid(_registered_camera) and _registered_camera.has_method("add_shake"):
		_registered_camera.call("add_shake", intensity, duration)


func _process(_delta: float) -> void:
	var now_usec := Time.get_ticks_usec()

	# 1. Real-time hitstop recovery (immune to Engine.time_scale)
	if _is_in_hitstop and now_usec >= _hitstop_end_usec:
		_is_in_hitstop = false
		Engine.time_scale = 1.0

	# 2. Real-time white flash fade-out so flash stays crisp even right through hitstop
	for i in range(_active_flashes.size() - 1, -1, -1):
		var entry: Dictionary = _active_flashes[i]
		var elapsed := float(now_usec - int(entry["start_usec"]))
		var dur := float(entry["duration_usec"])
		var t := clampf(elapsed / dur, 0.0, 1.0)
		var mat := entry["material"] as ShaderMaterial
		if mat:
			# Sharp cubic decay after bright initial hold
			var alpha := 1.0 - pow(t, 2.4)
			mat.set_shader_parameter("intensity", alpha)
		if t >= 1.0:
			_clear_flash_entry(entry)
			_active_flashes.remove_at(i)


func _clear_flash_entry(entry: Dictionary) -> void:
	var meshes: Array = entry.get("meshes", [])
	var mat: Material = entry.get("material")
	for m in meshes:
		if is_instance_valid(m) and m.material_overlay == mat:
			m.material_overlay = null


func _collect_meshes(node: Node, out_meshes: Array[MeshInstance3D]) -> void:
	# Skip weapon attachments if desired? Keeping character + gear flashing together looks punchy,
	# while skipping active transient VFX nodes tagged in group "combat_vfx".
	if node.is_in_group("combat_vfx"):
		return
	if node is MeshInstance3D:
		out_meshes.append(node as MeshInstance3D)
	for child in node.get_children():
		_collect_meshes(child, out_meshes)


func _ensure_default_input_actions() -> void:
	_bind_keys(&"move_left", [KEY_A, KEY_LEFT])
	_bind_keys(&"move_right", [KEY_D, KEY_RIGHT])
	_bind_keys(&"move_up", [KEY_W, KEY_UP])
	_bind_keys(&"move_down", [KEY_S, KEY_DOWN])
	_bind_keys(&"jump", [KEY_SPACE])
	_bind_keys(&"sprint", [KEY_SHIFT])
	# Single-Class Combat + Party Tactics & Guild Controls
	_bind_keys(&"attack", [], [MOUSE_BUTTON_LEFT])
	_bind_keys(&"aim", [], [MOUSE_BUTTON_RIGHT])
	_bind_keys(&"companion_command", [KEY_Q])
	_bind_keys(&"shield_next", [KEY_E])
	_bind_keys(&"toggle_guild_menu", [KEY_G])
	_bind_keys(&"interact", [KEY_F])
	_bind_keys(&"toggle_inventory", [KEY_I, KEY_B])
	_bind_keys(&"toggle_ai", [KEY_T])
	_bind_keys(&"respawn_enemies", [KEY_R])


func _bind_keys(action: StringName, keys: Array, mouse_buttons: Array = []) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for k in keys:
		var ev: InputEventKey = InputEventKey.new()
		ev.physical_keycode = int(k) as Key
		if not InputMap.action_has_event(action, ev):
			InputMap.action_add_event(action, ev)
	for mb in mouse_buttons:
		var mev: InputEventMouseButton = InputEventMouseButton.new()
		mev.button_index = int(mb) as MouseButton
		if not InputMap.action_has_event(action, mev):
			InputMap.action_add_event(action, mev)


## Self-contained Perfect Parry Shockwave Ring + Golden Spark Burst VFX spawned at `handslot.l`.
class ParryShockwaveVFX extends Node3D:
	const LIFETIME: float = 0.46
	var _front_ring: MeshInstance3D
	var _radial_ring: MeshInstance3D
	var _core_flash: MeshInstance3D
	var _gold_sparks: CPUParticles3D
	var _flash_light: OmniLight3D
	var _elapsed: float = 0.0

	func setup_and_place(world_pos: Vector3, forward_dir: Vector3) -> void:
		global_position = world_pos
		var fwd := Vector3(forward_dir.x, 0.0, forward_dir.z)
		if fwd.length_squared() < 0.001:
			fwd = Vector3.FORWARD
		else:
			fwd = fwd.normalized()
		look_at(world_pos + fwd, Vector3.UP)
		_build_vfx()

	func _build_vfx() -> void:
		# 1. Primary directional shockwave ring facing incoming attack (perpendicular to local -Z)
		_front_ring = MeshInstance3D.new()
		_front_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var torus_a := TorusMesh.new()
		torus_a.inner_radius = 0.27
		torus_a.outer_radius = 0.35
		torus_a.rings = 28
		torus_a.ring_segments = 8
		var mat_a := StandardMaterial3D.new()
		mat_a.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_a.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_a.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat_a.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat_a.albedo_color = Color(1.0, 0.90, 0.38, 0.96)
		torus_a.material = mat_a
		_front_ring.mesh = torus_a
		_front_ring.rotation_degrees.x = 90.0
		_front_ring.scale = Vector3.ONE * 0.45
		add_child(_front_ring)

		# 2. Secondary horizontal shockwave ripple ring (gold-cyan accent)
		_radial_ring = MeshInstance3D.new()
		_radial_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var torus_b := TorusMesh.new()
		torus_b.inner_radius = 0.30
		torus_b.outer_radius = 0.36
		torus_b.rings = 28
		torus_b.ring_segments = 8
		var mat_b := StandardMaterial3D.new()
		mat_b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat_b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat_b.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat_b.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat_b.albedo_color = Color(0.55, 0.96, 1.0, 0.82)
		torus_b.material = mat_b
		_radial_ring.mesh = torus_b
		_radial_ring.scale = Vector3.ONE * 0.38
		add_child(_radial_ring)

		# 3. White-gold core impact flash at shield center
		_core_flash = MeshInstance3D.new()
		_core_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sphere := SphereMesh.new()
		sphere.radius = 0.22
		sphere.height = 0.44
		var cmat := StandardMaterial3D.new()
		cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		cmat.albedo_color = Color(1.0, 0.97, 0.80, 0.95)
		sphere.material = cmat
		_core_flash.mesh = sphere
		add_child(_core_flash)

		# 4. Explosive golden spark burst spraying forward + radially from shield face
		_gold_sparks = CPUParticles3D.new()
		_gold_sparks.emitting = false
		_gold_sparks.one_shot = true
		_gold_sparks.amount = 38
		_gold_sparks.lifetime = 0.34
		_gold_sparks.explosiveness = 0.97
		_gold_sparks.local_coords = false
		_gold_sparks.particle_flag_align_y = true
		_gold_sparks.direction = Vector3(0.0, 0.30, -1.0)
		_gold_sparks.spread = 115.0
		_gold_sparks.gravity = Vector3(0.0, -14.0, 0.0)
		_gold_sparks.initial_velocity_min = 7.0
		_gold_sparks.initial_velocity_max = 15.5
		_gold_sparks.damping_min = 12.0
		_gold_sparks.damping_max = 22.0
		_gold_sparks.scale_amount_min = 0.75
		_gold_sparks.scale_amount_max = 1.65

		var sc := Curve.new()
		sc.add_point(Vector2(0.0, 1.0))
		sc.add_point(Vector2(0.4, 0.85))
		sc.add_point(Vector2(1.0, 0.0))
		_gold_sparks.scale_amount_curve = sc

		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 1.0, 0.92, 1.0))
		grad.add_point(0.22, Color(1.0, 0.86, 0.24, 1.0))
		grad.add_point(0.68, Color(1.0, 0.62, 0.12, 0.85))
		grad.set_color(1, Color(0.95, 0.40, 0.05, 0.0))
		_gold_sparks.color_ramp = grad

		var streak := BoxMesh.new()
		streak.size = Vector3(0.042, 0.34, 0.042)
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.vertex_color_use_as_albedo = true
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		streak.material = smat
		_gold_sparks.mesh = streak
		add_child(_gold_sparks)
		_gold_sparks.emitting = true

		# 5. Intense golden parry light pop
		_flash_light = OmniLight3D.new()
		_flash_light.light_color = Color(1.0, 0.88, 0.34)
		_flash_light.light_energy = 5.4
		_flash_light.omni_range = 5.0
		add_child(_flash_light)

	func _process(delta: float) -> void:
		_elapsed += delta
		var t := clampf(_elapsed / 0.20, 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - t, 3.0)
		if _front_ring:
			_front_ring.scale = Vector3.ONE * lerpf(0.45, 2.45, eased)
			var m1 := _front_ring.mesh.surface_get_material(0) as StandardMaterial3D
			if m1:
				m1.albedo_color.a = (1.0 - eased) * 0.96
		if _radial_ring:
			_radial_ring.scale = Vector3.ONE * lerpf(0.38, 2.10, eased)
			var m2 := _radial_ring.mesh.surface_get_material(0) as StandardMaterial3D
			if m2:
				m2.albedo_color.a = (1.0 - eased) * 0.82
		if _core_flash:
			var ct := clampf(_elapsed / 0.10, 0.0, 1.0)
			_core_flash.scale = Vector3.ONE * lerpf(1.15, 0.05, ct)
			var mc := _core_flash.mesh.surface_get_material(0) as StandardMaterial3D
			if mc:
				mc.albedo_color.a = (1.0 - ct) * 0.95
		if _flash_light:
			_flash_light.light_energy = lerpf(5.4, 0.0, t)
		if _elapsed >= LIFETIME:
			queue_free()


## Compact spark pop for Normal Guard blocks (projectiles or reduced-damage melee blocks).
class GuardBlockSparkVFX extends Node3D:
	const LIFETIME: float = 0.28
	var _sparks: CPUParticles3D
	var _mini_ring: MeshInstance3D
	var _light: OmniLight3D
	var _elapsed: float = 0.0

	func setup_and_place(world_pos: Vector3, forward_dir: Vector3) -> void:
		global_position = world_pos
		var fwd := Vector3(forward_dir.x, 0.0, forward_dir.z)
		if fwd.length_squared() < 0.001:
			fwd = Vector3.FORWARD
		else:
			fwd = fwd.normalized()
		look_at(world_pos + fwd, Vector3.UP)
		_build_vfx()

	func _build_vfx() -> void:
		_sparks = CPUParticles3D.new()
		_sparks.emitting = false
		_sparks.one_shot = true
		_sparks.amount = 11
		_sparks.lifetime = 0.19
		_sparks.explosiveness = 0.95
		_sparks.local_coords = false
		_sparks.particle_flag_align_y = true
		_sparks.direction = Vector3(0.0, 0.25, -1.0)
		_sparks.spread = 85.0
		_sparks.gravity = Vector3(0.0, -14.0, 0.0)
		_sparks.initial_velocity_min = 3.2
		_sparks.initial_velocity_max = 6.8
		_sparks.damping_min = 12.0
		_sparks.damping_max = 18.0

		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 0.96, 0.84, 0.95))
		grad.add_point(0.35, Color(0.85, 0.88, 1.0, 0.85))
		grad.set_color(1, Color(0.55, 0.65, 0.85, 0.0))
		_sparks.color_ramp = grad

		var streak := BoxMesh.new()
		streak.size = Vector3(0.026, 0.16, 0.026)
		var smat := StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.vertex_color_use_as_albedo = true
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		streak.material = smat
		_sparks.mesh = streak
		add_child(_sparks)
		_sparks.emitting = true

		_mini_ring = MeshInstance3D.new()
		_mini_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var torus := TorusMesh.new()
		torus.inner_radius = 0.14
		torus.outer_radius = 0.18
		torus.rings = 18
		torus.ring_segments = 6
		var rmat := StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		rmat.albedo_color = Color(0.85, 0.92, 1.0, 0.78)
		torus.material = rmat
		_mini_ring.mesh = torus
		_mini_ring.rotation_degrees.x = 90.0
		_mini_ring.scale = Vector3.ONE * 0.35
		add_child(_mini_ring)

		_light = OmniLight3D.new()
		_light.light_color = Color(0.85, 0.92, 1.0)
		_light.light_energy = 1.8
		_light.omni_range = 2.4
		add_child(_light)

	func _process(delta: float) -> void:
		_elapsed += delta
		var t := clampf(_elapsed / 0.13, 0.0, 1.0)
		if _mini_ring:
			_mini_ring.scale = Vector3.ONE * lerpf(0.35, 1.15, t)
			var rm := _mini_ring.mesh.surface_get_material(0) as StandardMaterial3D
			if rm:
				rm.albedo_color.a = (1.0 - t) * 0.78
		if _light:
			_light.light_energy = lerpf(1.8, 0.0, t)
		if _elapsed >= LIFETIME:
			queue_free()
