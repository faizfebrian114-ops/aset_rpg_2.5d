class_name ProceduralCombatComponent
extends Node3D
## Modular Procedural Combat & VFX Controller for KayKit Rig_Medium skeletons.
## Drop onto any Player or Skeleton enemy character:
##  - Overrides upper-body bones (spine, chest, upperarm.r/l, lowerarm.r/l, wrist.r/l, hand.r/l)
##    using Godot Tweens with sharp non-linear easing curves while lower-body animations continue playing.
##  - Supports continuous procedural Aim / Guard / Draw / Charge stances while holding Aim (RMB)
##    and seamless transition into attacks/shots without breaking Skeleton enemy AI calls.
##  - Auto-manages BoneAttachment3D weapon slots for `handslot.r` (Main-hand) and `handslot.l` (Off-hand).

signal attack_started(profile: AttackProfile)
signal phase_changed(profile: AttackProfile, phase: AttackPhase, phase_index: int)
signal attack_finished(profile: AttackProfile)
signal aim_state_changed(is_aiming: bool, profile: AttackProfile)
signal hit_landed(target: Node3D, damage: float, hit_pos: Vector3)

const RIG_MEDIUM_UPPER_BONES: PackedStringArray = [
	"spine",
	"chest",
	"upperarm.r",
	"lowerarm.r",
	"wrist.r",
	"hand.r",
	"upperarm.l",
	"lowerarm.l",
	"wrist.l",
	"hand.l",
]

const MAIN_HAND_BONE: StringName = &"handslot.r"
const OFF_HAND_BONE: StringName = &"handslot.l"

## Procedural Shield-Guard Aim Stance for Melee weapons (lowers left arm to chest-belly height,
## keeps spine/chest upright so the helmet visor clears the top edge of the shield, and uses
## pure forearm-axis pronation on wrist.l so the wrist never folds through the shield).
const MELEE_GUARD_BONES_DEG: Dictionary = {
	"spine": Vector3(-2.0, -10.0, 0.0),
	"chest": Vector3(-2.0, -14.0, 0.0),
	"upperarm.l": Vector3(-24.0, 56.0, -70.0),
	"lowerarm.l": Vector3(-24.0, 0.0, -64.0),
	"wrist.l": Vector3(0.0, -32.0, 0.0),
	"hand.l": Vector3.ZERO,
	"upperarm.r": Vector3(-16.0, 28.0, 10.0),
	"lowerarm.r": Vector3(0.0, 0.0, 58.0),
	"wrist.r": Vector3(-8.0, 0.0, -14.0),
}

## Sharp forward shield deflection bash pose on Perfect Parry (keeps shield below helmet line and flat forward).
const MELEE_PARRY_BASH_BONES_DEG: Dictionary = {
	"spine": Vector3(-1.0, -14.0, 0.0),
	"chest": Vector3(-2.0, -18.0, 0.0),
	"upperarm.l": Vector3(-24.0, 58.0, -80.0),
	"lowerarm.l": Vector3(-26.0, 0.0, -48.0),
	"wrist.l": Vector3(0.0, -36.0, 0.0),
	"hand.l": Vector3.ZERO,
	"upperarm.r": Vector3(-26.0, 40.0, 20.0),
	"lowerarm.r": Vector3(0.0, 0.0, 70.0),
	"wrist.r": Vector3(-12.0, 0.0, -18.0),
}

## Subtle braced recoil pose when absorbing a hit in Normal Guard (keeps shield below helmet visor without wrist clipping).
const MELEE_GUARD_RECOIL_BONES_DEG: Dictionary = {
	"spine": Vector3(-3.0, -8.0, 0.0),
	"chest": Vector3(-3.0, -12.0, 0.0),
	"upperarm.l": Vector3(-26.0, 60.0, -66.0),
	"lowerarm.l": Vector3(-28.0, 0.0, -68.0),
	"wrist.l": Vector3(0.0, -30.0, 0.0),
	"hand.l": Vector3.ZERO,
	"upperarm.r": Vector3(-14.0, 26.0, 10.0),
	"lowerarm.r": Vector3(0.0, 0.0, 60.0),
	"wrist.r": Vector3(-8.0, 0.0, -14.0),
}

## Barbarian RMB Heavy Cleave procedural windup & mighty smash poses.
const HEAVY_CLEAVE_WINDUP_BONES_DEG: Dictionary = {
	"spine": Vector3(-14.0, -36.0, -5.0),
	"chest": Vector3(-22.0, -50.0, -10.0),
	"upperarm.l": Vector3(24.0, 32.0, -32.0),
	"lowerarm.l": Vector3(0.0, 0.0, -76.0),
	"upperarm.r": Vector3(-44.0, 68.0, 54.0),
	"lowerarm.r": Vector3(0.0, 0.0, 88.0),
	"wrist.r": Vector3(-22.0, 0.0, -32.0),
}

const HEAVY_CLEAVE_SMASH_BONES_DEG: Dictionary = {
	"spine": Vector3(18.0, 38.0, 4.0),
	"chest": Vector3(28.0, 56.0, 10.0),
	"upperarm.l": Vector3(54.0, -28.0, 30.0),
	"lowerarm.l": Vector3(0.0, 0.0, -28.0),
	"upperarm.r": Vector3(-70.0, 42.0, 74.0),
	"lowerarm.r": Vector3(0.0, 0.0, 14.0),
	"wrist.r": Vector3(34.0, 0.0, -38.0),
}

## Rogue RMB Smoke Bomb agile underhand throw pose.
const SMOKE_BOMB_TOSS_BONES_DEG: Dictionary = {
	"spine": Vector3(12.0, 20.0, 0.0),
	"chest": Vector3(18.0, 28.0, 4.0),
	"upperarm.l": Vector3(-58.0, -18.0, -20.0),
	"lowerarm.l": Vector3(0.0, 0.0, -24.0),
	"wrist.l": Vector3(18.0, 0.0, 16.0),
	"upperarm.r": Vector3(24.0, 36.0, 34.0),
	"lowerarm.r": Vector3(0.0, 0.0, 72.0),
	"wrist.r": Vector3(-12.0, 0.0, -18.0),
}

## Procedural forward dash/tumble tuck pose for Dodge / Roll (positive X bends torso forward on 180-deg Rig_Medium).
const DODGE_TUCK_BONES_DEG: Dictionary = {
	"spine": Vector3(16.0, 0.0, 0.0),
	"chest": Vector3(22.0, 0.0, 0.0),
	"upperarm.l": Vector3(28.0, 14.0, -34.0),
	"lowerarm.l": Vector3(0.0, 0.0, -78.0),
	"upperarm.r": Vector3(28.0, -14.0, 34.0),
	"lowerarm.r": Vector3(0.0, 0.0, 78.0),
}

@export var character_body: CharacterBody3D
@export var model_root: Node3D
@export var faction: StringName = &"player"
@export var auto_equip_profile_weapons: bool = true
@export var default_profile: AttackProfile
@export var bonus_damage: float = 0.0
@export var crit_chance_bonus: float = 0.0

var _skeleton: Skeleton3D
var _anim_player: AnimationPlayer
var _manual_anim_advance: bool = false

var _bone_indices: Dictionary = {}
var _rest_quats: Dictionary = {}
var _phase_start_quats: Dictionary = {}
var _phase_target_quats: Dictionary = {}
var _current_proc_quats: Dictionary = {}

var _start_blend_weight: float = 0.0
var _target_blend_weight: float = 0.0
var _current_blend_weight: float = 0.0

var _main_hand_attachment: BoneAttachment3D
var _off_hand_attachment: BoneAttachment3D
var _equipped_main_scene: PackedScene
var _equipped_off_scene: PackedScene
var _equipped_main_node: Node3D
var _equipped_off_node: Node3D

var _active_profile: AttackProfile
var _active_phase_index: int = -1
var _active_tween: Tween
var _active_charge_vfx: Node3D
var _active_parry_glint: Node3D
var _cooldown_timers: Dictionary = {}
var _aim_direction_override: Vector3 = Vector3.ZERO
var _aim_target_world: Vector3 = Vector3.ZERO
var _has_aim_target_world: bool = false

var _is_aiming: bool = false
var _aim_profile: AttackProfile
var _aim_pose_ready: bool = false
var _is_dead: bool = false


@export var auto_bind_rig_on_ready: bool = true


func _ready() -> void:
	if character_body == null and get_parent() is CharacterBody3D:
		character_body = get_parent() as CharacterBody3D
	if auto_bind_rig_on_ready:
		if model_root != null:
			bind_rig(model_root)
		elif character_body != null:
			bind_rig(character_body)

	if default_profile != null and auto_equip_profile_weapons:
		equip_from_profile(default_profile)


## Binds this component to any Node3D hierarchy containing a KayKit Rig_Medium Skeleton3D.
func bind_rig(search_root: Node3D) -> void:
	cancel_attack()
	_clear_active_charge_vfx()
	_clear_parry_glint()
	_main_hand_attachment = null
	_off_hand_attachment = null
	_equipped_main_scene = null
	_equipped_off_scene = null
	_equipped_main_node = null
	_equipped_off_node = null

	_skeleton = KayKitRigHelper.find_skeleton(search_root)
	if _skeleton == null:
		push_warning("ProceduralCombatComponent: Could not find Skeleton3D under %s" % search_root.name)
		return

	_anim_player = KayKitRigHelper.find_animation_player(search_root)
	if _anim_player != null:
		# Switch AnimationPlayer to manual advance so base locomotion updates BEFORE our bone overrides
		# every frame with zero 1-frame flicker across all Godot 4.x versions.
		if "callback_mode_process" in _anim_player:
			_anim_player.set("callback_mode_process", 2) # AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			_manual_anim_advance = true
		elif "playback_process_mode" in _anim_player:
			_anim_player.set("playback_process_mode", 2)
			_manual_anim_advance = true

	_cache_bones()
	_setup_hand_slots()


func _cache_bones() -> void:
	_bone_indices.clear()
	_rest_quats.clear()
	_current_proc_quats.clear()

	for bone_name: String in RIG_MEDIUM_UPPER_BONES:
		var idx: int = _skeleton.find_bone(bone_name)
		if idx == -1:
			push_warning("ProceduralCombatComponent: Missing expected Rig_Medium bone '%s'" % bone_name)
			continue
		_bone_indices[bone_name] = idx
		var rest_q: Quaternion = _skeleton.get_bone_rest(idx).basis.get_rotation_quaternion().normalized()
		_rest_quats[bone_name] = rest_q
		_current_proc_quats[bone_name] = rest_q


func _setup_hand_slots() -> void:
	_main_hand_attachment = _find_or_create_bone_attachment("MainHandSlot", String(MAIN_HAND_BONE))
	_off_hand_attachment = _find_or_create_bone_attachment("OffHandSlot", String(OFF_HAND_BONE))


func _find_or_create_bone_attachment(node_name: String, bone_name: String) -> BoneAttachment3D:
	for child: Node in _skeleton.get_children():
		if child is BoneAttachment3D and (child as BoneAttachment3D).bone_name == bone_name:
			return child as BoneAttachment3D

	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.name = node_name
	var b_idx: int = _skeleton.find_bone(bone_name)
	if b_idx != -1:
		attachment.bone_name = bone_name
		attachment.bone_idx = b_idx
	else:
		push_warning("ProceduralCombatComponent: Weapon slot bone '%s' not found!" % bone_name)
	_skeleton.add_child(attachment)
	return attachment


func get_slot_attachment(slot_bone: StringName) -> BoneAttachment3D:
	if slot_bone == OFF_HAND_BONE:
		return _off_hand_attachment
	return _main_hand_attachment


func get_off_hand_world_position() -> Vector3:
	if is_instance_valid(_equipped_off_node) and _equipped_off_node.is_inside_tree():
		return _equipped_off_node.global_position
	if _off_hand_attachment != null and _off_hand_attachment.is_inside_tree():
		return _off_hand_attachment.global_position
	return _get_actor_origin() + Vector3(0.0, 1.05, 0.0) + get_forward_direction() * 0.42


func equip_main_hand(
	weapon_scene: PackedScene,
	rot_deg: Vector3 = Vector3.ZERO,
	pos_offset: Vector3 = Vector3.ZERO
) -> Node3D:
	if _main_hand_attachment == null:
		return null
	if weapon_scene == _equipped_main_scene and is_instance_valid(_equipped_main_node):
		_equipped_main_node.position = pos_offset
		_equipped_main_node.rotation_degrees = rot_deg
		return _equipped_main_node

	_clear_active_charge_vfx()
	if is_instance_valid(_equipped_main_node):
		_equipped_main_node.queue_free()
		_equipped_main_node = null
	_equipped_main_scene = weapon_scene

	if weapon_scene != null:
		_equipped_main_node = weapon_scene.instantiate() as Node3D
		_equipped_main_node.position = pos_offset
		_equipped_main_node.rotation_degrees = rot_deg
		_main_hand_attachment.add_child(_equipped_main_node)
	return _equipped_main_node


func equip_off_hand(
	weapon_scene: PackedScene,
	rot_deg: Vector3 = Vector3.ZERO,
	pos_offset: Vector3 = Vector3.ZERO
) -> Node3D:
	if _off_hand_attachment == null:
		return null
	if weapon_scene == _equipped_off_scene and is_instance_valid(_equipped_off_node):
		_equipped_off_node.position = pos_offset
		_equipped_off_node.rotation_degrees = rot_deg
		return _equipped_off_node

	if is_instance_valid(_equipped_off_node):
		_clear_parry_glint()
		_equipped_off_node.queue_free()
		_equipped_off_node = null
	_equipped_off_scene = weapon_scene

	if weapon_scene != null:
		_equipped_off_node = weapon_scene.instantiate() as Node3D
		_equipped_off_node.position = pos_offset
		_equipped_off_node.rotation_degrees = rot_deg
		_off_hand_attachment.add_child(_equipped_off_node)
	return _equipped_off_node


func equip_shield(shield: ShieldProfile) -> Node3D:
	if shield == null:
		return equip_off_hand(null)
	var mesh_scene: PackedScene = shield.get_mesh_scene()
	if mesh_scene == null:
		return null
	return equip_off_hand(mesh_scene, shield.attach_rotation_degrees, shield.attach_position)


func equip_from_profile(profile: AttackProfile) -> void:
	if profile == null:
		return
	equip_main_hand(profile.main_hand_weapon, profile.main_hand_rotation_deg, profile.main_hand_position)
	equip_off_hand(profile.off_hand_weapon, profile.off_hand_rotation_deg, profile.off_hand_position)


func is_attacking() -> bool:
	return _active_profile != null


func is_aiming() -> bool:
	return _is_aiming


func set_dead(dead: bool) -> void:
	_is_dead = dead
	if dead:
		_is_aiming = false
		_aim_profile = null
		_aim_pose_ready = false
		_clear_parry_glint()
		cancel_attack()


func can_execute(profile: AttackProfile) -> bool:
	if _is_dead or profile == null or _skeleton == null:
		return false
	if is_attacking():
		return false
	var cd_left: float = _cooldown_timers.get(profile.profile_id, 0.0)
	return cd_left <= 0.0


## Enables or disables continuous procedural Aiming / Guard / Bow Draw / Staff Charge stance.
func set_aiming(enabled: bool, profile: AttackProfile = null) -> void:
	if _is_dead or _skeleton == null:
		enabled = false

	if enabled and profile != null:
		var switched_profile: bool = (_aim_profile != profile)
		var was_aiming: bool = _is_aiming
		_is_aiming = true
		_aim_profile = profile

		if not is_attacking() and (not was_aiming or switched_profile):
			_enter_aim_stance(profile)
		if not was_aiming or switched_profile:
			aim_state_changed.emit(true, profile)
	else:
		var was_aiming: bool = _is_aiming
		_is_aiming = false
		_aim_profile = null
		_aim_pose_ready = false
		_has_aim_target_world = false
		_clear_parry_glint()
		if not is_attacking():
			_clear_active_charge_vfx()
			_exit_aim_stance()
		if was_aiming:
			aim_state_changed.emit(false, null)


## Updates the live 3D cursor aim point while holding Aim (used for pinpoint projectile trajectories).
func set_aim_target(world_point: Vector3, aim_dir: Vector3) -> void:
	_aim_target_world = world_point
	_has_aim_target_world = true
	if aim_dir.length_squared() > 0.001:
		_aim_direction_override = Vector3(aim_dir.x, 0.0, aim_dir.z).normalized()


## Starts executing a procedural AttackProfile along `aim_direction` (world-space horizontal vector).
## Compatible with both Player (aimed/quick-shot) and SkeletonEnemy calls.
## Optional `aim_target_world` lets projectiles aim directly through the exact floor reticle point.
func execute_attack(
	profile: AttackProfile,
	aim_direction: Vector3 = Vector3.ZERO,
	aim_target_world: Vector3 = Vector3.INF
) -> bool:
	if not can_execute(profile):
		return false
	if profile.phases.is_empty():
		push_warning("ProceduralCombatComponent: AttackProfile '%s' has no phases." % profile.display_name)
		return false

	if auto_equip_profile_weapons:
		equip_from_profile(profile)

	_aim_direction_override = aim_direction
	_aim_direction_override.y = 0.0
	if _aim_direction_override.length_squared() > 0.001:
		_aim_direction_override = _aim_direction_override.normalized()

	if aim_target_world.is_finite():
		_aim_target_world = aim_target_world
		_has_aim_target_world = true
	else:
		_has_aim_target_world = false

	# If Player is already holding Aim (RMB) in Bow Draw or Magic Charge pose, skip the redundant
	# phase 0 windup/charge and fire immediately from phase 1 (recoil/cast)!
	var start_phase_idx: int = 0
	if (
		_is_aiming
		and _aim_profile == profile
		and profile.attack_kind != AttackProfile.AttackKind.MELEE
		and profile.phases.size() >= 2
	):
		start_phase_idx = 1

	_active_profile = profile
	_cooldown_timers[profile.profile_id] = profile.cooldown
	_active_phase_index = start_phase_idx - 1
	_aim_pose_ready = false

	attack_started.emit(profile)
	_advance_to_next_phase()
	return true


func cancel_attack() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	_active_tween = null
	_clear_active_charge_vfx()
	_clear_parry_glint()
	_active_profile = null
	_active_phase_index = -1
	if not _is_aiming:
		_current_blend_weight = 0.0
		_has_aim_target_world = false


## Shows or hides the brief shield light glint on `handslot.l` during the 0.22s Perfect Parry Window.
func set_parry_window_glint(enabled: bool) -> void:
	if not enabled or _is_dead or _off_hand_attachment == null:
		_clear_parry_glint()
		return
	_clear_parry_glint()
	var glint: ShieldParryGlintVFX = ShieldParryGlintVFX.new()
	glint.add_to_group("combat_vfx")
	_off_hand_attachment.add_child(glint)
	glint.position = Vector3(0.0, 0.04, 0.26)
	_active_parry_glint = glint


func _clear_parry_glint() -> void:
	if is_instance_valid(_active_parry_glint):
		if _active_parry_glint.has_method("fade_and_free"):
			_active_parry_glint.call("fade_and_free")
		else:
			_active_parry_glint.queue_free()
	_active_parry_glint = null


## Plays a sharp procedural shield thrust forward on upperarm.l, lowerarm.l, and chest, then returns.
func play_procedural_parry_bash() -> void:
	if _is_dead or _skeleton == null or is_attacking():
		return
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()

	_prepare_bone_tween_targets(MELEE_PARRY_BASH_BONES_DEG, 1.0)
	# Snap partially into the thrust immediately so the impact frame during 0.08s hitstop looks punchy
	_on_tween_step(0.42)

	_active_tween = create_tween()
	_active_tween.set_trans(Tween.TRANS_BACK)
	_active_tween.set_ease(Tween.EASE_OUT)
	_active_tween.tween_method(_on_tween_step, 0.42, 1.0, 0.065)
	_active_tween.tween_callback(func() -> void:
		if _is_dead or is_attacking():
			return
		if _is_aiming and _aim_profile != null:
			_prepare_bone_tween_targets(_get_aim_bones_for_profile(_aim_profile), 1.0)
			_active_tween = create_tween()
			_active_tween.set_trans(Tween.TRANS_CUBIC)
			_active_tween.set_ease(Tween.EASE_OUT)
			_active_tween.tween_method(_on_tween_step, 0.0, 1.0, 0.14)
		else:
			_exit_aim_stance()
	)


## Plays a brief braced shield absorb recoil when blocking an attack in Normal Guard.
func play_procedural_guard_recoil() -> void:
	if _is_dead or _skeleton == null or is_attacking():
		return
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()

	_prepare_bone_tween_targets(MELEE_GUARD_RECOIL_BONES_DEG, 1.0)
	_active_tween = create_tween()
	_active_tween.set_trans(Tween.TRANS_QUAD)
	_active_tween.set_ease(Tween.EASE_OUT)
	_active_tween.tween_method(_on_tween_step, 0.0, 1.0, 0.05)
	_active_tween.tween_callback(func() -> void:
		if _is_dead or is_attacking():
			return
		if _is_aiming and _aim_profile != null:
			_prepare_bone_tween_targets(_get_aim_bones_for_profile(_aim_profile), 1.0)
			_active_tween = create_tween()
			_active_tween.set_trans(Tween.TRANS_CUBIC)
			_active_tween.set_ease(Tween.EASE_OUT)
			_active_tween.tween_method(_on_tween_step, 0.0, 1.0, 0.11)
		else:
			_exit_aim_stance()
	)


## Plays procedural upper-body bone motion for class RMB specials (`&"heavy_cleave"` or `&"smoke_bomb"`).
func play_procedural_special_ability(ability_id: StringName) -> void:
	if _is_dead or _skeleton == null:
		return
	if is_attacking():
		cancel_attack()
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()

	if ability_id == &"heavy_cleave":
		_prepare_bone_tween_targets(HEAVY_CLEAVE_WINDUP_BONES_DEG, 1.0)
		_active_tween = create_tween()
		_active_tween.set_trans(Tween.TRANS_QUAD)
		_active_tween.set_ease(Tween.EASE_OUT)
		_active_tween.tween_method(_on_tween_step, 0.0, 1.0, 0.075)
		_active_tween.tween_callback(func() -> void:
			if _is_dead or is_attacking():
				return
			_prepare_bone_tween_targets(HEAVY_CLEAVE_SMASH_BONES_DEG, 1.0)
			_active_tween = create_tween()
			_active_tween.set_trans(Tween.TRANS_BACK)
			_active_tween.set_ease(Tween.EASE_OUT)
			_active_tween.tween_method(_on_tween_step, 0.0, 1.0, 0.095)
			_active_tween.tween_callback(func() -> void:
				if _is_dead or is_attacking():
					return
				_exit_aim_stance()
			)
		)
	elif ability_id == &"smoke_bomb":
		_prepare_bone_tween_targets(SMOKE_BOMB_TOSS_BONES_DEG, 1.0)
		_on_tween_step(0.30)
		_active_tween = create_tween()
		_active_tween.set_trans(Tween.TRANS_BACK)
		_active_tween.set_ease(Tween.EASE_OUT)
		_active_tween.tween_method(_on_tween_step, 0.30, 1.0, 0.085)
		_active_tween.tween_callback(func() -> void:
			if _is_dead or is_attacking():
				return
			_exit_aim_stance()
		)


## Plays a snappy forward torso tuck pose during Dodge / Roll when no native Dodge animation clip is present.
func play_procedural_dodge_tuck(duration: float = 0.32) -> void:
	if _is_dead or _skeleton == null:
		return
	if is_attacking():
		cancel_attack()
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()

	var safe_dur: float = maxf(0.16, duration)
	var tuck_in: float = minf(0.09, safe_dur * 0.32)
	var hold_sec: float = maxf(0.04, safe_dur * 0.36)

	_prepare_bone_tween_targets(DODGE_TUCK_BONES_DEG, 1.0)
	_active_tween = create_tween()
	_active_tween.set_trans(Tween.TRANS_QUAD)
	_active_tween.set_ease(Tween.EASE_OUT)
	_active_tween.tween_method(_on_tween_step, 0.0, 1.0, tuck_in)
	_active_tween.tween_interval(hold_sec)
	_active_tween.tween_callback(func() -> void:
		if _is_dead or is_attacking():
			return
		if _is_aiming and _aim_profile != null:
			_enter_aim_stance(_aim_profile)
		else:
			_exit_aim_stance()
	)


func _get_aim_bones_for_profile(profile: AttackProfile) -> Dictionary:
	if profile == null:
		return {}
	match profile.attack_kind:
		AttackProfile.AttackKind.RANGED:
			if not profile.phases.is_empty():
				var p0: AttackPhase = profile.phases[0] as AttackPhase
				if p0 != null:
					return p0.bone_rotations_deg
		AttackProfile.AttackKind.MAGIC:
			if not profile.phases.is_empty():
				var p0: AttackPhase = profile.phases[0] as AttackPhase
				if p0 != null:
					return p0.bone_rotations_deg
		AttackProfile.AttackKind.MELEE:
			return MELEE_GUARD_BONES_DEG
	return {}


func _enter_aim_stance(profile: AttackProfile) -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()

	var target_bones: Dictionary = _get_aim_bones_for_profile(profile)
	var dur: float = 0.16
	var trans: Tween.TransitionType = Tween.TRANS_CUBIC
	var ease_t: Tween.EaseType = Tween.EASE_OUT

	match profile.attack_kind:
		AttackProfile.AttackKind.RANGED:
			dur = 0.18
			trans = Tween.TRANS_QUINT
			_clear_active_charge_vfx()
		AttackProfile.AttackKind.MAGIC:
			dur = 0.20
			trans = Tween.TRANS_CUBIC
			_spawn_charge_vfx(profile)
		AttackProfile.AttackKind.MELEE:
			dur = 0.15
			trans = Tween.TRANS_CUBIC
			_clear_active_charge_vfx()

	_prepare_bone_tween_targets(target_bones, 1.0)
	_aim_pose_ready = false

	_active_tween = create_tween()
	_active_tween.set_trans(trans)
	_active_tween.set_ease(ease_t)
	_active_tween.tween_method(_on_tween_step, 0.0, 1.0, dur)
	_active_tween.tween_callback(func() -> void:
		if _is_aiming and not is_attacking():
			_aim_pose_ready = true
	)


func _exit_aim_stance() -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()
	if _current_blend_weight <= 0.001:
		_current_blend_weight = 0.0
		return

	_prepare_bone_tween_targets({}, 0.0)
	_active_tween = create_tween()
	_active_tween.set_trans(Tween.TRANS_CUBIC)
	_active_tween.set_ease(Tween.EASE_OUT)
	_active_tween.tween_method(_on_tween_step, 0.0, 1.0, 0.16)


func _advance_to_next_phase() -> void:
	if _active_profile == null:
		return

	_active_phase_index += 1
	if _active_phase_index >= _active_profile.phases.size():
		var finished_profile: AttackProfile = _active_profile
		_active_profile = null
		_active_phase_index = -1
		if _is_aiming and _aim_profile != null and not _is_dead:
			# Seamlessly resume aim stance (re-draw bow / re-charge staff / hold guard)
			_enter_aim_stance(_aim_profile)
		else:
			_clear_active_charge_vfx()
			_current_blend_weight = 0.0
			_has_aim_target_world = false
		attack_finished.emit(finished_profile)
		return

	var phase: AttackPhase = _active_profile.phases[_active_phase_index] as AttackPhase
	_begin_phase(phase)
	phase_changed.emit(_active_profile, phase, _active_phase_index)


func _prepare_bone_tween_targets(bone_rotations_deg: Dictionary, target_weight: float) -> void:
	_start_blend_weight = _current_blend_weight
	_target_blend_weight = target_weight
	_phase_start_quats.clear()
	_phase_target_quats.clear()

	for bone_name: String in _bone_indices.keys():
		var b_idx: int = _bone_indices[bone_name]
		var live_anim_q: Quaternion = _skeleton.get_bone_pose_rotation(b_idx).normalized()
		var start_q: Quaternion
		if _current_blend_weight <= 0.01:
			start_q = live_anim_q
		else:
			start_q = (_current_proc_quats.get(bone_name, live_anim_q) as Quaternion).normalized()
		_phase_start_quats[bone_name] = start_q

		if bone_rotations_deg.has(bone_name):
			var deg_vec: Vector3 = bone_rotations_deg[bone_name]
			var rad_vec: Vector3 = Vector3(deg_to_rad(deg_vec.x), deg_to_rad(deg_vec.y), deg_to_rad(deg_vec.z))
			var rest_q: Quaternion = _rest_quats[bone_name]
			_phase_target_quats[bone_name] = (rest_q * Quaternion.from_euler(rad_vec)).normalized()
		elif target_weight <= 0.001:
			# Recovery phase: hold last procedural pose while blend_weight eases sharply down to 0.0
			_phase_target_quats[bone_name] = start_q
		else:
			_phase_target_quats[bone_name] = start_q


func _begin_phase(phase: AttackPhase) -> void:
	if _active_tween != null and _active_tween.is_valid():
		_active_tween.kill()

	# If this is a recovery phase (blend_weight == 0) AND Player is still holding Aim with the same weapon,
	# blend directly into the weapon's aim stance instead of dipping to idle!
	var is_recovery_to_aim: bool = (
		phase.blend_weight <= 0.001
		and _is_aiming
		and _aim_profile == _active_profile
		and not _is_dead
	)

	if is_recovery_to_aim:
		_prepare_bone_tween_targets(_get_aim_bones_for_profile(_aim_profile), 1.0)
	else:
		_prepare_bone_tween_targets(phase.bone_rotations_deg, phase.blend_weight)

	# Trigger phase actions
	if phase.start_charge_vfx:
		_spawn_charge_vfx(_active_profile)
	if phase.stop_charge_vfx:
		_clear_active_charge_vfx()
	if phase.apply_lunge:
		_apply_character_lunge(_active_profile)
	if phase.spawn_slash_vfx:
		_spawn_slash_arc_vfx(_active_profile)
		AudioManager.play_sfx(&"slash")
	if phase.trigger_melee_hit:
		# Trigger hit slightly into the 0.08s swing so the blade is mid-arc
		var hit_delay: float = minf(phase.duration * 0.35, 0.03)
		var profile_ref: AttackProfile = _active_profile
		get_tree().create_timer(hit_delay).timeout.connect(func() -> void:
			if is_inside_tree() and not _is_dead and _active_profile == profile_ref:
				_perform_melee_hit_check(profile_ref)
		)
	if phase.fire_projectile:
		_clear_active_charge_vfx()
		_spawn_projectile(_active_profile)

	# Drive bone quaternions via Tween with sharp non-linear easing curve
	_active_tween = create_tween()
	_active_tween.set_trans(phase.trans_type)
	_active_tween.set_ease(phase.ease_type)
	_active_tween.tween_method(_on_tween_step, 0.0, 1.0, maxf(phase.duration, 0.01))
	_active_tween.tween_callback(_advance_to_next_phase)


func _on_tween_step(eased_t: float) -> void:
	_current_blend_weight = clampf(lerpf(_start_blend_weight, _target_blend_weight, eased_t), 0.0, 1.0)
	for bone_name: String in _bone_indices.keys():
		var q_from: Quaternion = _phase_start_quats[bone_name]
		var q_to: Quaternion = _phase_target_quats[bone_name]
		_current_proc_quats[bone_name] = _slerp_allow_overshoot(q_from, q_to, eased_t)


## Supports sharp TRANS_BACK easing curves where eased_t slightly overshoots 1.0 or dips < 0.0.
func _slerp_allow_overshoot(q_a: Quaternion, q_b: Quaternion, t: float) -> Quaternion:
	var a: Quaternion = q_a.normalized()
	var b: Quaternion = q_b.normalized()
	if a.dot(b) < 0.0:
		b = -b
	if t >= 0.0 and t <= 1.0:
		return a.slerp(b, t).normalized()
	var delta_q: Quaternion = a.inverse() * b
	var axis: Vector3 = delta_q.get_axis()
	var angle: float = delta_q.get_angle()
	if axis.length_squared() < 0.0001 or absf(angle) < 0.0001:
		return b
	if angle > PI:
		angle -= TAU
	return (a * Quaternion(axis.normalized(), angle * t)).normalized()


func _process(delta: float) -> void:
	# Tick cooldowns
	for key: StringName in _cooldown_timers.keys():
		var left: float = _cooldown_timers[key]
		if left > 0.0:
			_cooldown_timers[key] = maxf(0.0, left - delta)

	if _skeleton == null:
		return

	# Step 1: Advance base AnimationPlayer (Idle / Walk / Run / Jump / Hit / Death)
	if _manual_anim_advance and _anim_player != null:
		_anim_player.advance(delta)

	# Step 2: Layer procedural upper-body bone pose overrides right on top of Skeleton3D
	if _current_blend_weight > 0.001 and not _is_dead:
		var w: float = clampf(_current_blend_weight, 0.0, 1.0)
		for bone_name: String in _bone_indices.keys():
			var b_idx: int = _bone_indices[bone_name]
			var base_q: Quaternion = _skeleton.get_bone_pose_rotation(b_idx).normalized()
			var proc_q: Quaternion = _current_proc_quats.get(bone_name, base_q)
			_skeleton.set_bone_pose_rotation(b_idx, base_q.slerp(proc_q, w))


func get_forward_direction() -> Vector3:
	if _aim_direction_override.length_squared() > 0.001:
		return _aim_direction_override
	var ref_node: Node3D = character_body if character_body != null else self
	var fwd: Vector3 = -ref_node.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.001:
		return Vector3.FORWARD
	return fwd.normalized()


func _get_actor_origin() -> Vector3:
	if character_body != null:
		return character_body.global_position
	return global_position


func _apply_character_lunge(profile: AttackProfile) -> void:
	if character_body == null or profile.lunge_speed <= 0.0:
		return
	if character_body.has_method("apply_combat_impulse"):
		character_body.call("apply_combat_impulse", get_forward_direction() * profile.lunge_speed)


func _spawn_slash_arc_vfx(profile: AttackProfile) -> void:
	if profile.slash_vfx_scene == null:
		return
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		return

	var vfx: Node3D = profile.slash_vfx_scene.instantiate() as Node3D
	vfx.add_to_group("combat_vfx")
	scene_root.add_child(vfx)

	var fwd: Vector3 = get_forward_direction()
	var basis_look: Basis = Basis.looking_at(fwd, Vector3.UP)
	var origin: Vector3 = _get_actor_origin() + basis_look * Vector3(profile.slash_offset.x, profile.slash_offset.y, -profile.slash_offset.z)
	vfx.global_transform = Transform3D(basis_look, origin)
	vfx.rotate_object_local(Vector3.RIGHT, deg_to_rad(profile.slash_tilt_deg.x))
	vfx.rotate_object_local(Vector3.UP, deg_to_rad(profile.slash_tilt_deg.y))
	vfx.rotate_object_local(Vector3.FORWARD, deg_to_rad(profile.slash_tilt_deg.z))
	vfx.scale = profile.slash_scale

	if vfx.has_method("setup"):
		vfx.call("setup", profile.slash_color, profile.slash_edge_color)


func _spawn_charge_vfx(profile: AttackProfile) -> void:
	_clear_active_charge_vfx()
	if profile.charge_vfx_scene == null:
		return
	var slot: BoneAttachment3D = get_slot_attachment(profile.charge_slot_bone)
	if slot == null:
		return

	_active_charge_vfx = profile.charge_vfx_scene.instantiate() as Node3D
	_active_charge_vfx.add_to_group("combat_vfx")
	slot.add_child(_active_charge_vfx)
	# If no staff/weapon is equipped in handslot.r, place charge right at palm; otherwise use profile offset (e.g. staff crystal tip)
	if slot == _main_hand_attachment and _equipped_main_node == null:
		_active_charge_vfx.position = Vector3(0.0, 0.14, 0.0)
	else:
		_active_charge_vfx.position = profile.charge_local_offset

	if _active_charge_vfx.has_method("setup"):
		_active_charge_vfx.call("setup", profile.projectile_color)


func _clear_active_charge_vfx() -> void:
	if is_instance_valid(_active_charge_vfx):
		if _active_charge_vfx.has_method("stop_and_fade"):
			_active_charge_vfx.call("stop_and_fade")
		else:
			_active_charge_vfx.queue_free()
	_active_charge_vfx = null


func _spawn_projectile(profile: AttackProfile) -> void:
	if profile.projectile_scene == null:
		return
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		return

	var slot: BoneAttachment3D = get_slot_attachment(profile.projectile_spawn_bone)
	var fwd: Vector3 = get_forward_direction()
	var spawn_pos: Vector3 = _get_actor_origin() + Vector3(0.0, 1.15, 0.0) + fwd * 0.65
	if slot != null:
		spawn_pos = slot.global_position + fwd * profile.projectile_spawn_offset.z + Vector3(0.0, profile.projectile_spawn_offset.y, 0.0)
		# Keep projectile on consistent 2.5D combat chest plane so hits feel reliable
		spawn_pos.y = clampf(spawn_pos.y, _get_actor_origin().y + 0.85, _get_actor_origin().y + 1.45)

	# Aim directly from projectile spawn toward the exact 3D cursor aim point when aiming
	var launch_dir: Vector3 = fwd
	if _has_aim_target_world:
		var to_reticle: Vector3 = Vector3(_aim_target_world.x - spawn_pos.x, 0.0, _aim_target_world.z - spawn_pos.z)
		if to_reticle.length_squared() > 1.0:
			launch_dir = to_reticle.normalized()

	var proj: Node3D = profile.projectile_scene.instantiate() as Node3D
	scene_root.add_child(proj)
	proj.global_position = spawn_pos

	if proj.has_method("launch"):
		var actor_node: Node = character_body if character_body != null else self
		var eff_crit_bonus: float = maxf(crit_chance_bonus, HitFeedback.get_actor_crit_chance_bonus(actor_node))
		proj.call(
			"launch",
			{
				"shooter": actor_node,
				"faction": faction,
				"direction": launch_dir,
				"speed": profile.projectile_speed,
				"damage": maxf(0.0, profile.damage + bonus_damage),
				"knockback": profile.knockback_force,
				"crit_chance_bonus": eff_crit_bonus,
				"model_scene": profile.projectile_model_scene,
				"color": profile.projectile_color,
				"hitstop": profile.hitstop_duration,
				"shake_intensity": profile.camera_shake_intensity,
				"shake_duration": profile.camera_shake_duration,
				"spark_color": profile.hit_spark_color,
			}
		)


func _perform_melee_hit_check(profile: AttackProfile) -> void:
	var origin: Vector3 = _get_actor_origin()
	var fwd: Vector3 = get_forward_direction()
	var cos_limit: float = cos(deg_to_rad(profile.melee_half_angle_deg))
	var candidates: Array[Node] = get_tree().get_nodes_in_group("damageable")

	for node: Node in candidates:
		if not (node is Node3D) or node == character_body or node == self:
			continue
		if not is_instance_valid(node):
			continue
		if node.has_method("get_faction") and node.call("get_faction") == faction:
			continue
		if node.has_method("is_dead") and bool(node.call("is_dead")):
			continue

		var target_3d: Node3D = node as Node3D
		var to_target: Vector3 = target_3d.global_position - origin
		to_target.y = 0.0
		var dist: float = to_target.length()
		if dist > profile.melee_range:
			continue

		# Allow point-blank overlap hits (dist < 0.55) or targets inside the slash arc cone
		if dist >= 0.55:
			var dir_to: Vector3 = to_target / dist
			if fwd.dot(dir_to) < cos_limit:
				continue

		var hit_pos: Vector3 = target_3d.global_position + Vector3(0.0, 1.0, 0.0) - fwd * 0.25
		var kb_vec: Vector3 = fwd * profile.knockback_force
		var raw_attack_damage: float = maxf(0.0, profile.damage + bonus_damage)
		var attacker_node: Node3D = character_body if character_body != null else self

		# Check target invulnerability frames (Dodge / Roll i-frames) before guard/parry & damage
		if target_3d.has_method("is_invulnerable") and bool(target_3d.call("is_invulnerable")):
			HitFeedback.trigger_dodge_feedback(target_3d, attacker_node)
			continue

		# Allow target (e.g. Player with Shield raised) to Perfect Parry or Normal Guard melee attacks
		if target_3d.has_method("try_defend_melee"):
			var defense: Dictionary = target_3d.call(
				"try_defend_melee",
				raw_attack_damage,
				kb_vec,
				attacker_node,
				origin,
				fwd,
				ShieldProfile.DamageType.PHYSICAL
			)
			var def_state: String = String(defense.get("state", "none"))
			if def_state == "parry":
				return
			elif def_state == "dodge":
				continue
			elif def_state == "guard":
				var guard_dmg: float = float(defense.get("damage_taken", 1.0))
				hit_landed.emit(target_3d, guard_dmg, hit_pos)
				continue

		var actor_ref: Node = character_body if character_body != null else self
		var eff_crit_bonus: float = maxf(crit_chance_bonus, HitFeedback.get_actor_crit_chance_bonus(actor_ref))
		var dmg_eval: Dictionary = HitFeedback.evaluate_attack_damage(
			raw_attack_damage,
			target_3d,
			faction == &"player",
			false,
			eff_crit_bonus
		)
		var final_damage: float = float(dmg_eval["damage"])
		var is_crit: bool = bool(dmg_eval["is_crit"])

		if target_3d.has_method("take_damage"):
			target_3d.call("take_damage", final_damage, kb_vec * (1.2 if is_crit else 1.0), character_body)

		var hitstop_dur: float = maxf(profile.hitstop_duration, 0.065) if is_crit else profile.hitstop_duration
		var shake_amt: float = profile.camera_shake_intensity * (1.25 if is_crit else 1.0)
		var spark_col: Color = Color(1.0, 0.85, 0.25, 1.0) if is_crit else profile.hit_spark_color

		HitFeedback.trigger_hit(
			target_3d,
			hit_pos,
			hitstop_dur,
			shake_amt,
			profile.camera_shake_duration,
			spark_col
		)
		AudioManager.play_sfx(
			&"heavy_slash" if (is_crit or final_damage >= 34.0) else &"hit_impact",
			-1.5
		)
		HitFeedback.spawn_damage_number(final_damage, hit_pos + Vector3(0.0, 0.45, 0.0), target_3d, is_crit)
		hit_landed.emit(target_3d, final_damage, hit_pos)


## Brief gleaming star-flare & halo glint attached to `handslot.l` while Perfect Parry Window is active.
class ShieldParryGlintVFX extends Node3D:
	var _star_root: Node3D
	var _ring_mesh: MeshInstance3D
	var _light: OmniLight3D
	var _flare_mat: StandardMaterial3D
	var _ring_mat: StandardMaterial3D
	var _elapsed: float = 0.0
	var _fading: bool = false

	func _ready() -> void:
		_build_glint()

	func fade_and_free() -> void:
		if _fading:
			return
		_fading = true
		if not is_inside_tree():
			queue_free()
			return
		var tw: Tween = create_tween()
		tw.set_parallel(true)
		if _star_root:
			tw.tween_property(_star_root, "scale", Vector3.ZERO, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if _ring_mesh:
			tw.tween_property(_ring_mesh, "scale", Vector3.ONE * 1.45, 0.09)
		if _ring_mat:
			tw.tween_property(_ring_mat, "albedo_color:a", 0.0, 0.09)
		if _light:
			tw.tween_property(_light, "light_energy", 0.0, 0.09)
		tw.chain().tween_callback(queue_free)

	func _build_glint() -> void:
		_star_root = Node3D.new()
		add_child(_star_root)

		_flare_mat = StandardMaterial3D.new()
		_flare_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flare_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flare_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_flare_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_flare_mat.no_depth_test = true
		_flare_mat.albedo_color = Color(1.0, 0.95, 0.62, 0.94)

		var beam_sizes: Array[Array] = [
			[Vector3(0.62, 0.048, 0.048), 0.0],
			[Vector3(0.048, 0.62, 0.048), 0.0],
			[Vector3(0.36, 0.032, 0.032), 45.0],
			[Vector3(0.032, 0.36, 0.032), 45.0],
		]
		for spec: Array in beam_sizes:
			var mi: MeshInstance3D = MeshInstance3D.new()
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var bm: BoxMesh = BoxMesh.new()
			bm.size = spec[0]
			bm.material = _flare_mat
			mi.mesh = bm
			mi.rotation_degrees.z = float(spec[1])
			_star_root.add_child(mi)

		_ring_mesh = MeshInstance3D.new()
		_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 0.20
		torus.outer_radius = 0.245
		torus.rings = 24
		torus.ring_segments = 6
		_ring_mat = StandardMaterial3D.new()
		_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_ring_mat.albedo_color = Color(0.48, 0.96, 1.0, 0.85)
		torus.material = _ring_mat
		_ring_mesh.mesh = torus
		_ring_mesh.rotation_degrees.x = 90.0
		add_child(_ring_mesh)

		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.92, 0.48)
		_light.light_energy = 3.2
		_light.omni_range = 2.8
		add_child(_light)

	func _process(delta: float) -> void:
		if _fading:
			return
		_elapsed += delta
		var norm: float = clampf(_elapsed / 0.22, 0.0, 1.0)
		var pop: float = sin(norm * PI)
		if _star_root:
			_star_root.rotate_z(delta * 8.5)
			_star_root.scale = Vector3.ONE * (0.55 + 0.72 * pop)
		if _ring_mesh:
			_ring_mesh.scale = Vector3.ONE * lerpf(0.55, 1.18, norm)
		if _light:
			_light.light_energy = 1.6 + 2.2 * pop
