class_name CompanionAlly
extends CharacterBody3D
## Pure AI Party Companion (KayKit Rig_Medium) driven by `ClassProfile` and `PartyManager.command_mode`:
##  - Faction `&"player"`: immune to friendly fire from Player/allies, targetable by SkeletonEnemies.
##  - FOLLOW mode: holds tactical flank formation behind/beside Player with personal-space separation.
##  - ATTACK mode: engages nearest alive SkeletonEnemy:
##      * Knight: closes in to slash + probability-based shield parry/block.
##      * Barbarian: charges aggressively to frontline and periodically executes `heavy_cleave` at close range.
##      * Rogue: darts nimbly toward enemies, detonates `smoke_bomb` to Stagger (1.5s), and shreds with Guaranteed Crits.
##      * Ranger / Mage: kite at `preferred_range` and fire aimed arrows / arcane orbs.
##  - Downed state at 0 HP (`Death_A`), reviving to full HP when arena resets (`[R]`).

signal health_changed(current_hp: float, max_hp: float)
signal downed_changed(is_downed: bool)

const FALLBACK_MODEL: PackedScene = preload("res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Characters/gltf/Ranger.glb")
const ARENA_CLAMP_X: float = 10.8
const ARENA_CLAMP_Z: float = 8.8
const AI_DEFENSE_CONE_HALF_ANGLE_DEG: float = 80.0 # ~160 deg frontal defense cone
const AI_PARRY_COOLDOWN_SEC: float = 1.2
const AI_GUARD_POSE_DURATION_SEC: float = 0.35
const AI_IFRAME_MESH_TRANSPARENCY: float = 0.36
const AI_DODGE_CLIP_CANDIDATES: Array[StringName] = [&"Dodge_Forward", &"Roll_Forward", &"Dodge_A"]

@export var class_profile: ClassProfile
@export var slot_index: int = 0
@export var gravity: float = 20.0
@export var combat_engage_radius: float = 13.5
@export var movement_bounds_min: Vector2 = Vector2(-ARENA_CLAMP_X, -ARENA_CLAMP_Z)
@export var movement_bounds_max: Vector2 = Vector2(ARENA_CLAMP_X, ARENA_CLAMP_Z)

var leader: Node3D
var max_hp: float = 100.0
var current_hp: float = 100.0
var move_speed: float = 4.6
var preferred_range: float = 2.0

var _downed: bool = false
var _knockback_vel: Vector3 = Vector3.ZERO
var _combat_impulse: Vector3 = Vector3.ZERO
var _hit_flinch_timer: float = 0.0
var _stun_timer: float = 0.0
var _ai_parry_cooldown_timer: float = 0.0
var _ai_guard_pose_timer: float = 0.0
var _ai_attack_cooldown: float = 0.35
var _ai_special_cooldown: float = 0.65
var _ai_is_dodging: bool = false
var _ai_dodge_elapsed: float = 0.0
var _ai_dodge_duration: float = 0.30
var _ai_dodge_speed: float = 10.6
var _ai_dodge_dir: Vector3 = Vector3.FORWARD
var _ai_iframe_timer: float = 0.0
var _ai_dodge_cooldown_timer: float = 1.5
var _ai_using_dodge_clip: bool = false
var _character_meshes: Array[MeshInstance3D] = []
var _iframe_transparency_active: bool = false
var _current_base_anim: StringName = &""

var _visual_pivot: Node3D
var _model_instance: Node3D
var _anim_player: AnimationPlayer
var _combat: ProceduralCombatComponent
var _nav_agent: NavigationAgent3D
var _attack_profile: AttackProfile

var _hp_bar_root: Node3D
var _hp_fill_mesh: MeshInstance3D


func _ready() -> void:
	add_to_group("damageable")
	add_to_group("companions")
	add_to_group("player_faction")

	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.45
	col.shape = cap
	col.position = Vector3(0.0, 0.725, 0.0)
	add_child(col)

	_nav_agent = NavigationAgent3D.new()
	_nav_agent.name = "NavigationAgent3D"
	_nav_agent.path_desired_distance = 0.52
	_nav_agent.target_desired_distance = 0.55
	_nav_agent.path_max_distance = 3.0
	_nav_agent.radius = 0.42
	_nav_agent.height = 1.60
	_nav_agent.avoidance_enabled = false
	add_child(_nav_agent)

	_visual_pivot = Node3D.new()
	_visual_pivot.name = "VisualPivot"
	add_child(_visual_pivot)

	_combat = ProceduralCombatComponent.new()
	_combat.name = "ProceduralCombatComponent"
	_combat.character_body = self
	_combat.faction = &"player"
	_combat.auto_equip_profile_weapons = false
	_combat.auto_bind_rig_on_ready = false
	add_child(_combat)

	_build_floating_ally_bar()

	if class_profile != null:
		apply_class_profile(class_profile)


func setup_companion(profile: ClassProfile, party_slot: int, party_leader: Node3D) -> void:
	slot_index = party_slot
	leader = party_leader
	class_profile = profile
	if is_inside_tree() and _combat != null and profile != null:
		apply_class_profile(profile)


func apply_class_profile(profile: ClassProfile) -> void:
	if profile == null:
		return
	class_profile = profile
	max_hp = maxf(1.0, profile.max_hp)
	current_hp = max_hp
	move_speed = profile.move_speed
	preferred_range = maxf(1.4, profile.preferred_range)
	_downed = false
	_cancel_ai_dodge()
	_stun_timer = 0.0
	_ai_parry_cooldown_timer = 0.0
	_ai_guard_pose_timer = 0.0
	_ai_special_cooldown = randf_range(0.35, 0.85)
	_ai_dodge_cooldown_timer = randf_range(1.0, 2.2)
	set_collision_layer_value(1, true)

	if is_instance_valid(_model_instance):
		_visual_pivot.remove_child(_model_instance)
		_model_instance.queue_free()
		_model_instance = null

	var model_packed: PackedScene = profile.get_model_scene()
	if model_packed == null:
		model_packed = FALLBACK_MODEL
	_model_instance = model_packed.instantiate() as Node3D
	_model_instance.rotation_degrees.y = 180.0
	_visual_pivot.add_child(_model_instance)

	DodgeRollVFX.collect_character_meshes(_model_instance, _character_meshes)
	_iframe_transparency_active = false

	_anim_player = KayKitRigHelper.setup_rig_medium_animations(_model_instance)
	_current_base_anim = &""

	_combat.model_root = _model_instance
	_combat.crit_chance_bonus = profile.crit_chance_bonus
	_combat.set_dead(false)
	_combat.bind_rig(_model_instance)

	if profile.attack_profile != null:
		_attack_profile = profile.attack_profile.duplicate(true) as AttackProfile
		# Soften screen-wide hitstop & camera shake on AI companion hits so Player camera stays steady
		_attack_profile.hitstop_duration = minf(_attack_profile.hitstop_duration, 0.02)
		_attack_profile.camera_shake_intensity *= 0.42
	else:
		_attack_profile = null

	_equip_class_gear()
	_play_base_anim(&"Idle_A", 0.08)
	_update_hp_bar_visual()
	health_changed.emit(current_hp, max_hp)
	downed_changed.emit(false)


func _equip_class_gear() -> void:
	if _combat == null or _attack_profile == null:
		return
	_combat.equip_from_profile(_attack_profile)
	if class_profile != null and class_profile.default_shield != null:
		_combat.equip_shield(class_profile.default_shield)


func _build_floating_ally_bar() -> void:
	_hp_bar_root = Node3D.new()
	_hp_bar_root.position = Vector3(0.0, 2.05, 0.0)
	add_child(_hp_bar_root)

	var bg: MeshInstance3D = MeshInstance3D.new()
	var bg_quad: QuadMesh = QuadMesh.new()
	bg_quad.size = Vector2(0.84, 0.095)
	var bg_mat: StandardMaterial3D = StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.albedo_color = Color(0.05, 0.09, 0.12, 0.88)
	bg.mesh = bg_quad
	bg.material_override = bg_mat
	bg.add_to_group("combat_vfx")
	_hp_bar_root.add_child(bg)

	_hp_fill_mesh = MeshInstance3D.new()
	var fill_quad: QuadMesh = QuadMesh.new()
	fill_quad.size = Vector2(0.78, 0.06)
	var fill_mat: StandardMaterial3D = StandardMaterial3D.new()
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_mat.albedo_color = Color(0.24, 0.90, 0.68, 1.0)
	_hp_fill_mesh.mesh = fill_quad
	_hp_fill_mesh.material_override = fill_mat
	_hp_fill_mesh.position = Vector3(0.0, 0.0, 0.01)
	_hp_fill_mesh.add_to_group("combat_vfx")
	_hp_bar_root.add_child(_hp_fill_mesh)


func _update_hp_bar_visual() -> void:
	if _hp_fill_mesh == null or _hp_bar_root == null:
		return
	var ratio: float = clampf(current_hp / maxf(max_hp, 1.0), 0.0, 1.0)
	_hp_fill_mesh.scale.x = maxf(ratio, 0.001)
	_hp_fill_mesh.position.x = -0.39 * (1.0 - ratio)
	_hp_bar_root.visible = not _downed


func get_faction() -> StringName:
	return &"player"


func is_dead() -> bool:
	return _downed


func is_downed() -> bool:
	return _downed


func is_invulnerable() -> bool:
	return (not _downed) and _ai_iframe_timer > 0.0


func on_evaded_attack(_source: Object = null) -> void:
	pass


func is_stunned() -> bool:
	return not _downed and _stun_timer > 0.0


func get_active_shield() -> ShieldProfile:
	if class_profile != null:
		return class_profile.default_shield
	return null


func can_ai_defend() -> bool:
	if _downed or is_stunned():
		return false
	return class_profile != null and class_profile.can_parry


func get_guard_facing_direction() -> Vector3:
	var fwd: Vector3 = -global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.001:
		return Vector3.FORWARD
	return fwd.normalized()


func is_within_defense_cone(incoming_from_dir: Vector3) -> bool:
	var flat: Vector3 = Vector3(incoming_from_dir.x, 0.0, incoming_from_dir.z)
	if flat.length_squared() < 0.0001:
		return true
	var guard_dir: Vector3 = get_guard_facing_direction()
	var cos_limit: float = cos(deg_to_rad(AI_DEFENSE_CONE_HALF_ANGLE_DEG))
	return guard_dir.dot(flat.normalized()) >= cos_limit


func get_shield_world_position() -> Vector3:
	var guard_dir: Vector3 = get_guard_facing_direction()
	if _combat != null:
		return _combat.get_off_hand_world_position() + guard_dir * 0.14
	return global_position + Vector3(0.0, 1.05, 0.0) + guard_dir * 0.45


func _roll_ai_defense() -> StringName:
	if class_profile == null:
		return &"none"
	var parry_chance: float = clampf(class_profile.ai_parry_chance, 0.0, 1.0)
	var block_chance: float = clampf(class_profile.ai_block_chance, 0.0, 1.0)
	var roll: float = randf()
	if roll < parry_chance and _ai_parry_cooldown_timer <= 0.0:
		return &"parry"
	elif roll < parry_chance + block_chance:
		return &"guard"
	return &"none"


func get_class_profile() -> ClassProfile:
	return class_profile


func _get_display_name() -> String:
	return class_profile.display_name if class_profile != null else "Companion"


func apply_combat_impulse(impulse: Vector3) -> void:
	_combat_impulse = impulse


func get_formation_world_position() -> Vector3:
	var ref_leader: Node3D = _resolve_leader()
	if ref_leader == null:
		return global_position

	var back: Vector3 = ref_leader.global_transform.basis.z
	back.y = 0.0
	if back.length_squared() < 0.001:
		back = Vector3.BACK
	else:
		back = back.normalized()

	var right: Vector3 = ref_leader.global_transform.basis.x
	right.y = 0.0
	if right.length_squared() < 0.001:
		right = Vector3.RIGHT
	else:
		right = right.normalized()

	var side_sign: float = -1.0 if (slot_index % 2 == 0) else 1.0
	var row_depth: float = 1.85 + floorf(float(slot_index) * 0.5) * 1.15
	var raw_target: Vector3 = ref_leader.global_position + back * row_depth + right * (side_sign * 1.45)
	var clamped: Vector3 = Vector3(
		clampf(raw_target.x, movement_bounds_min.x, movement_bounds_max.x),
		global_position.y,
		clampf(raw_target.z, movement_bounds_min.y, movement_bounds_max.y)
	)
	if _has_active_navmesh():
		var nav_map: RID = _nav_agent.get_navigation_map()
		var nav_pt: Vector3 = NavigationServer3D.map_get_closest_point(nav_map, clamped)
		return Vector3(nav_pt.x, global_position.y, nav_pt.z)
	return clamped


func _resolve_leader() -> Node3D:
	if is_instance_valid(leader):
		return leader
	var p: Node = get_tree().get_first_node_in_group("player")
	if p is Node3D:
		leader = p as Node3D
	return leader


func _physics_process(delta: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null and _hp_bar_root != null and _hp_bar_root.visible:
		_hp_bar_root.global_rotation = cam.global_rotation

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1

	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 24.0 * delta)
	_combat_impulse = _combat_impulse.move_toward(Vector3.ZERO, 26.0 * delta)

	if _downed:
		_cancel_ai_dodge()
		velocity.x = _knockback_vel.x
		velocity.z = _knockback_vel.z
		move_and_slide()
		return

	if _hit_flinch_timer > 0.0:
		_hit_flinch_timer = maxf(0.0, _hit_flinch_timer - delta)
	if _stun_timer > 0.0:
		_stun_timer = maxf(0.0, _stun_timer - delta)
	if _ai_parry_cooldown_timer > 0.0:
		_ai_parry_cooldown_timer = maxf(0.0, _ai_parry_cooldown_timer - delta)
	if _ai_guard_pose_timer > 0.0:
		_ai_guard_pose_timer = maxf(0.0, _ai_guard_pose_timer - delta)
		if _ai_guard_pose_timer <= 0.0 and _combat != null and _combat.is_aiming():
			_combat.set_aiming(false)
	if _ai_attack_cooldown > 0.0:
		_ai_attack_cooldown = maxf(0.0, _ai_attack_cooldown - delta)
	if _ai_special_cooldown > 0.0:
		_ai_special_cooldown = maxf(0.0, _ai_special_cooldown - delta)
	if _ai_dodge_cooldown_timer > 0.0:
		_ai_dodge_cooldown_timer = maxf(0.0, _ai_dodge_cooldown_timer - delta)
	if _ai_iframe_timer > 0.0:
		_ai_iframe_timer = maxf(0.0, _ai_iframe_timer - delta)
		if _ai_iframe_timer <= 0.0 and _iframe_transparency_active:
			DodgeRollVFX.set_meshes_transparency(_character_meshes, 0.0)
			_iframe_transparency_active = false

	if _ai_is_dodging:
		if is_stunned():
			_cancel_ai_dodge()
		else:
			_update_ai_dodge_motion(delta)
			move_and_slide()
			return

	if not is_stunned() and _try_trigger_tactical_evade():
		_update_ai_dodge_motion(delta)
		move_and_slide()
		return

	var is_sprinting_catchup: bool = false
	var move_vel: Vector3 = Vector3.ZERO
	if not is_stunned():
		if PartyManager.is_attack_command():
			var atk_res: Dictionary = _compute_attack_ai(delta)
			move_vel = atk_res["vel"] as Vector3
			is_sprinting_catchup = bool(atk_res["sprint"])
		else:
			var fol_res: Dictionary = _compute_follow_ai(delta)
			move_vel = fol_res["vel"] as Vector3
			is_sprinting_catchup = bool(fol_res["sprint"])

	velocity.x = move_vel.x + _knockback_vel.x + _combat_impulse.x
	velocity.z = move_vel.z + _knockback_vel.z + _combat_impulse.z
	move_and_slide()

	if _hit_flinch_timer <= 0.0:
		var horiz_speed: float = Vector2(move_vel.x, move_vel.z).length()
		if horiz_speed > 0.20:
			if is_sprinting_catchup:
				_play_base_anim(&"Running_A", 0.14)
			else:
				_play_base_anim(&"Walking_A", 0.14)
		else:
			_play_base_anim(&"Idle_A", 0.16)


func _compute_follow_ai(delta: float) -> Dictionary:
	var form_pos: Vector3 = get_formation_world_position()
	var to_slot: Vector3 = form_pos - global_position
	to_slot.y = 0.0
	var dist: float = to_slot.length()
	var sep: Vector3 = _compute_ally_separation(1.42)

	if _combat.is_attacking():
		return {"vel": Vector3.ZERO, "sprint": false}

	var desired_vel: Vector3 = Vector3.ZERO
	var should_sprint: bool = false
	if dist > 0.48:
		var nav_dir: Vector3 = _compute_nav_direction(form_pos)
		should_sprint = dist > 3.2
		var spd: float = move_speed * (1.46 if should_sprint else 1.0)
		if dist < 1.1:
			spd *= clampf(dist / 1.1, 0.35, 1.0)
		desired_vel = nav_dir * spd

	desired_vel += sep * move_speed * 0.80
	if desired_vel.length() > move_speed * 1.50:
		desired_vel = desired_vel.normalized() * (move_speed * 1.50)

	if desired_vel.length_squared() > 0.06:
		var move_yaw: float = atan2(-desired_vel.x, -desired_vel.z)
		rotation.y = lerp_angle(rotation.y, move_yaw, 1.0 - exp(-13.0 * delta))
	else:
		var ref_leader: Node3D = _resolve_leader()
		if ref_leader != null:
			rotation.y = lerp_angle(rotation.y, ref_leader.rotation.y, 1.0 - exp(-8.0 * delta))

	return {"vel": desired_vel, "sprint": should_sprint}


func _compute_attack_ai(delta: float) -> Dictionary:
	var enemy: Node3D = _find_nearest_engageable_enemy()
	if enemy == null:
		# No engageable Skeletons nearby -> smoothly regroup into formation with Player
		return _compute_follow_ai(delta)

	var to_enemy: Vector3 = enemy.global_position - global_position
	to_enemy.y = 0.0
	var dist: float = to_enemy.length()
	if dist < 0.001:
		return {"vel": Vector3.ZERO, "sprint": false}
	var dir: Vector3 = to_enemy / dist

	if _combat.is_attacking():
		return {"vel": Vector3.ZERO, "sprint": false}

	var special_id: StringName = class_profile.special_ability_id if class_profile != null else &""
	var is_barbarian_ai: bool = (special_id == &"heavy_cleave")
	var is_rogue_ai: bool = (special_id == &"smoke_bomb")
	var sep_radius: float = 0.98 if is_barbarian_ai else (1.06 if is_rogue_ai else 1.22)
	var sep: Vector3 = _compute_ally_separation(sep_radius)
	var is_melee: bool = class_profile == null or class_profile.is_melee_class()

	if is_melee:
		# Rogue AI: deploy Smoke Bomb when enemies are in 2.95m range & cooldown is ready (zero hitstop/camera shake)
		if (
			is_rogue_ai
			and dist <= 2.95
			and _ai_special_cooldown <= 0.0
			and _ai_guard_pose_timer <= 0.0
		):
			var smoke_yaw: float = atan2(-dir.x, -dir.z)
			rotation.y = smoke_yaw
			var bomb_pos: Vector3 = global_position + dir * minf(dist, 2.2)
			var base_dmg_r: float = _attack_profile.damage if _attack_profile != null else 19.0
			var crit_bon_r: float = class_profile.crit_chance_bonus if class_profile != null else 0.0
			_combat.play_procedural_special_ability(&"smoke_bomb")
			ClassSpecialVFX.execute_smoke_bomb(self, get_faction(), bomb_pos, base_dmg_r, crit_bon_r, false)
			_ai_special_cooldown = ClassSpecialVFX.SMOKE_BOMB_COOLDOWN + randf_range(0.40, 0.85)
			_ai_attack_cooldown = 0.16
			return {"vel": sep * (move_speed * 0.45), "sprint": false}

		# Barbarian AI: periodically unleash Heavy Cleave at close frontline range (zero hitstop/camera shake)
		if (
			is_barbarian_ai
			and dist <= 2.85
			and _ai_special_cooldown <= 0.0
			and _ai_guard_pose_timer <= 0.0
		):
			var smash_yaw: float = atan2(-dir.x, -dir.z)
			rotation.y = smash_yaw
			var base_dmg_b: float = _attack_profile.damage if _attack_profile != null else 36.0
			var crit_bon_b: float = class_profile.crit_chance_bonus if class_profile != null else 0.0
			_combat.play_procedural_special_ability(&"heavy_cleave")
			apply_combat_impulse(dir * (ClassSpecialVFX.HEAVY_CLEAVE_LUNGE_SPEED * 0.88))
			ClassSpecialVFX.execute_heavy_cleave(self, get_faction(), dir, base_dmg_b, crit_bon_b, false)
			_ai_special_cooldown = ClassSpecialVFX.HEAVY_CLEAVE_COOLDOWN + randf_range(0.35, 0.75)
			_ai_attack_cooldown = 0.54
			return {"vel": sep * (move_speed * 0.40), "sprint": false}

		# Melee AI (Knight / Barbarian / Rogue): navigate around trees/rocks into preferred_range, then attack
		if dist > preferred_range + 0.20:
			var sprint_threshold: float = 2.9 if is_barbarian_ai else (2.4 if is_rogue_ai else 4.5)
			var sprint_mult: float = 1.38 if is_barbarian_ai else (1.42 if is_rogue_ai else 1.30)
			var turn_rate: float = 18.0 if is_rogue_ai else (15.5 if is_barbarian_ai else 14.0)
			var chase_sprint: bool = dist > sprint_threshold
			var spd: float = move_speed * (sprint_mult if chase_sprint else 1.08 if (is_barbarian_ai or is_rogue_ai) else 1.0)
			var nav_dir: Vector3 = _compute_nav_direction(enemy.global_position)
			var vel: Vector3 = nav_dir * spd + sep * (move_speed * 0.60)
			if vel.length_squared() > 0.04:
				var move_yaw: float = atan2(-vel.x, -vel.z)
				rotation.y = lerp_angle(rotation.y, move_yaw, 1.0 - exp(-turn_rate * delta))
			return {"vel": vel, "sprint": chase_sprint}
		else:
			var turn_rate_close: float = 18.0 if is_rogue_ai else 14.0
			var target_yaw: float = atan2(-dir.x, -dir.z)
			rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-turn_rate_close * delta))
			if (
				_ai_guard_pose_timer <= 0.0
				and _ai_attack_cooldown <= 0.0
				and _attack_profile != null
				and _combat.can_execute(_attack_profile)
			):
				rotation.y = target_yaw
				_combat.execute_attack(_attack_profile, dir)
				var extra_cd: float = randf_range(0.05, 0.14) if is_rogue_ai else randf_range(0.16, 0.36)
				_ai_attack_cooldown = _attack_profile.cooldown + extra_cd
			return {"vel": sep * (move_speed * 0.55), "sprint": false}
	else:
		# Ranged / Magic AI (Ranger / Mage): navigate for clear line-of-sight & ideal preferred_range, kite smoothly
		var has_los: bool = _has_clear_shot_to(enemy)
		var vel: Vector3 = sep * (move_speed * 0.72)
		var should_sprint: bool = false
		if dist > preferred_range + 0.45 or not has_los:
			should_sprint = dist > preferred_range + 3.8
			var spd: float = move_speed * (1.28 if should_sprint else 1.0)
			var nav_dir: Vector3 = _compute_nav_direction(enemy.global_position)
			vel += nav_dir * spd
			if vel.length_squared() > 0.04:
				var move_yaw: float = atan2(-vel.x, -vel.z)
				rotation.y = lerp_angle(rotation.y, move_yaw, 1.0 - exp(-13.0 * delta))
		elif dist < preferred_range * 0.52:
			var face_yaw: float = atan2(-dir.x, -dir.z)
			rotation.y = lerp_angle(rotation.y, face_yaw, 1.0 - exp(-14.0 * delta))
			var retreat_dir: Vector3 = _steer_around_static_obstacles(-dir, 1.08)
			var retreat: Vector3 = retreat_dir * (move_speed * 0.80)
			var next_x: float = global_position.x + retreat.x * 0.35
			var next_z: float = global_position.z + retreat.z * 0.35
			if next_x < movement_bounds_min.x or next_x > movement_bounds_max.x:
				retreat.x = 0.0
			if next_z < movement_bounds_min.y or next_z > movement_bounds_max.y:
				retreat.z = 0.0
			vel += retreat
		else:
			var aim_yaw: float = atan2(-dir.x, -dir.z)
			rotation.y = lerp_angle(rotation.y, aim_yaw, 1.0 - exp(-14.0 * delta))

		if (
			has_los
			and dist <= preferred_range + 1.35
			and _ai_attack_cooldown <= 0.0
			and _attack_profile != null
			and _combat.can_execute(_attack_profile)
		):
			rotation.y = atan2(-dir.x, -dir.z)
			_combat.execute_attack(_attack_profile, dir, enemy.global_position)
			_ai_attack_cooldown = _attack_profile.cooldown + randf_range(0.22, 0.50)

		return {"vel": vel, "sprint": should_sprint}


func _find_nearest_engageable_enemy() -> Node3D:
	var ref_leader: Node3D = _resolve_leader()
	var max_r2: float = combat_engage_radius * combat_engage_radius
	var best: Node3D = null
	var best_d2: float = INF
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		if node.has_method("is_dead") and bool(node.call("is_dead")):
			continue
		var enemy: Node3D = node as Node3D
		var dx_self: float = enemy.global_position.x - global_position.x
		var dz_self: float = enemy.global_position.z - global_position.z
		var d2_self: float = dx_self * dx_self + dz_self * dz_self

		var enemy_aggroed: bool = enemy.has_method("is_aggroed") and bool(enemy.call("is_aggroed"))
		var within_range: bool = (d2_self <= max_r2) or enemy_aggroed
		if not within_range and ref_leader != null:
			var dx_lead: float = enemy.global_position.x - ref_leader.global_position.x
			var dz_lead: float = enemy.global_position.z - ref_leader.global_position.z
			if (dx_lead * dx_lead + dz_lead * dz_lead) <= max_r2:
				within_range = true
		if not within_range:
			continue

		if d2_self < best_d2:
			best_d2 = d2_self
			best = enemy
	return best


func _has_active_navmesh() -> bool:
	if _nav_agent == null:
		return false
	var nav_map: RID = _nav_agent.get_navigation_map()
	if not nav_map.is_valid():
		return false
	if NavigationServer3D.map_get_iteration_id(nav_map) <= 0:
		return false
	return not NavigationServer3D.map_get_regions(nav_map).is_empty()


func _compute_nav_direction(goal_pos: Vector3) -> Vector3:
	var direct: Vector3 = Vector3(goal_pos.x - global_position.x, 0.0, goal_pos.z - global_position.z)
	if direct.length_squared() < 0.0004:
		return Vector3.ZERO
	var desired_dir: Vector3 = direct.normalized()

	if _has_active_navmesh():
		_nav_agent.target_position = goal_pos
		if not _nav_agent.is_navigation_finished():
			var next_pt: Vector3 = _nav_agent.get_next_path_position()
			var step_vec: Vector3 = Vector3(next_pt.x - global_position.x, 0.0, next_pt.z - global_position.z)
			if step_vec.length_squared() > 0.0025:
				desired_dir = step_vec.normalized()

	return _steer_around_static_obstacles(desired_dir, 1.12)


func _steer_around_static_obstacles(desired_dir: Vector3, probe_dist: float = 1.12) -> Vector3:
	var flat_dir: Vector3 = Vector3(desired_dir.x, 0.0, desired_dir.z)
	if flat_dir.length_squared() < 0.0001:
		return Vector3.ZERO
	flat_dir = flat_dir.normalized()

	var world: World3D = get_world_3d()
	if world == null:
		return flat_dir
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	var origin: Vector3 = global_position + Vector3(0.0, 0.55, 0.0)

	if not _ray_hits_static_obstacle(space, origin, origin + flat_dir * probe_dist):
		return flat_dir

	var angles_deg: Array[float] = [36.0, -36.0, 70.0, -70.0, 105.0, -105.0]
	for ang: float in angles_deg:
		var cand: Vector3 = flat_dir.rotated(Vector3.UP, deg_to_rad(ang))
		if not _ray_hits_static_obstacle(space, origin, origin + cand * probe_dist):
			return (flat_dir * 0.22 + cand * 0.95).normalized()
	return flat_dir


func _ray_hits_static_obstacle(space: PhysicsDirectSpaceState3D, from_pt: Vector3, to_pt: Vector3) -> bool:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_pt, to_pt)
	query.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return false
	var collider: Object = hit.get("collider")
	if collider is Node3D and (collider as Node3D).is_in_group("damageable"):
		return false
	return true


func _has_clear_shot_to(target: Node3D) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var world: World3D = get_world_3d()
	if world == null:
		return true
	var space: PhysicsDirectSpaceState3D = world.direct_space_state
	var from_pt: Vector3 = global_position + Vector3(0.0, 1.05, 0.0)
	var to_pt: Vector3 = target.global_position + Vector3(0.0, 1.05, 0.0)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from_pt, to_pt)
	var exclude_rids: Array[RID] = [get_rid()]
	if target is CollisionObject3D:
		exclude_rids.append((target as CollisionObject3D).get_rid())
	query.exclude = exclude_rids
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return true
	var collider: Object = hit.get("collider")
	if collider is Node3D and (collider as Node3D).is_in_group("damageable"):
		return true
	return false


func _find_nearest_enemy() -> Node3D:
	var best: Node3D = null
	var best_d2: float = INF
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if not (node is Node3D) or not is_instance_valid(node):
			continue
		if node.has_method("is_dead") and bool(node.call("is_dead")):
			continue
		var enemy: Node3D = node as Node3D
		var dx: float = enemy.global_position.x - global_position.x
		var dz: float = enemy.global_position.z - global_position.z
		var d2: float = dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best = enemy
	return best


func _compute_ally_separation(radius: float) -> Vector3:
	var push: Vector3 = Vector3.ZERO
	for node: Node in get_tree().get_nodes_in_group("player_faction"):
		if node == self or not (node is Node3D) or not is_instance_valid(node):
			continue
		if node.has_method("is_dead") and bool(node.call("is_dead")):
			continue
		var other: Node3D = node as Node3D
		var diff: Vector3 = global_position - other.global_position
		diff.y = 0.0
		var d: float = diff.length()
		if d < radius:
			if d < 0.001:
				var fallback_ang: float = float(slot_index + 1) * 2.1
				push += Vector3(cos(fallback_ang), 0.0, sin(fallback_ang))
			else:
				push += (diff / d) * ((radius - d) / radius)
	return push


func _is_agile_evader() -> bool:
	if class_profile == null:
		return false
	var cid: StringName = class_profile.class_id
	return cid == &"ranger" or cid == &"mage" or cid == &"rogue"


func _find_ai_dodge_clip() -> StringName:
	if _anim_player == null:
		return &""
	for candidate: StringName in AI_DODGE_CLIP_CANDIDATES:
		if _anim_player.has_animation(candidate):
			return candidate
	return &""


func _try_trigger_tactical_evade() -> bool:
	if _downed or _ai_is_dodging or _ai_dodge_cooldown_timer > 0.0:
		return false
	if class_profile == null:
		return false

	var agile: bool = _is_agile_evader()
	var cid: StringName = class_profile.class_id
	var evade_dir: Vector3 = Vector3.ZERO

	# 1. Check approaching hostile projectiles first (lateral sidestep perpendicular to trajectory)
	var proj_detect_dist: float = 3.8 if agile else 2.9
	for proj_node: Node in get_tree().get_nodes_in_group("projectiles"):
		if not (proj_node is Node3D) or not is_instance_valid(proj_node):
			continue
		if proj_node.has_method("is_impacted") and bool(proj_node.call("is_impacted")):
			continue
		if proj_node.has_method("get_faction") and proj_node.call("get_faction") == get_faction():
			continue
		var p3d: Node3D = proj_node as Node3D
		var to_self: Vector3 = global_position - p3d.global_position
		to_self.y = 0.0
		var dist: float = to_self.length()
		if dist < 0.25 or dist > proj_detect_dist:
			continue
		var p_dir_var: Variant = p3d.call("get_direction") if p3d.has_method("get_direction") else -p3d.global_transform.basis.z
		var p_dir: Vector3 = Vector3.FORWARD
		if p_dir_var is Vector3:
			var raw_d: Vector3 = p_dir_var as Vector3
			p_dir = Vector3(raw_d.x, 0.0, raw_d.z)
		if p_dir.length_squared() < 0.001:
			continue
		p_dir = p_dir.normalized()
		var forward_proj: float = to_self.dot(p_dir)
		if forward_proj <= 0.0:
			continue
		if p_dir.dot(to_self / dist) < 0.72:
			continue
		var closest_pt: Vector3 = p_dir * forward_proj
		var lateral_vec: Vector3 = to_self - closest_pt
		if lateral_vec.length() > 1.15:
			continue
		if lateral_vec.length_squared() > 0.005:
			evade_dir = lateral_vec.normalized()
		else:
			var side_sign: float = 1.0 if randf() >= 0.5 else -1.0
			evade_dir = Vector3(-p_dir.z * side_sign, 0.0, p_dir.x * side_sign)
		break

	# 2. Check close-range Skeleton melee threats if no projectile triggered evade
	if evade_dir.length_squared() < 0.001:
		for node: Node in get_tree().get_nodes_in_group("enemies"):
			if not (node is Node3D) or not is_instance_valid(node):
				continue
			if node.has_method("is_dead") and bool(node.call("is_dead")):
				continue
			var enemy: Node3D = node as Node3D
			var away: Vector3 = global_position - enemy.global_position
			away.y = 0.0
			var dist_e: float = away.length()
			if dist_e > 2.75 or dist_e < 0.01:
				continue
			var away_dir: Vector3 = away / dist_e
			var enemy_attacking: bool = enemy.has_method("is_attacking") and bool(enemy.call("is_attacking"))
			var enemy_is_melee: bool = enemy.has_method("is_melee_archetype") and bool(enemy.call("is_melee_archetype"))
			var enemy_aggroed: bool = enemy.has_method("is_aggroed") and bool(enemy.call("is_aggroed"))

			if cid == &"ranger" or cid == &"mage":
				if (enemy_attacking and dist_e <= 2.65) or (enemy_aggroed and enemy_is_melee and dist_e <= 2.15):
					var side_sign_r: float = 1.0 if randf() >= 0.5 else -1.0
					var perp_r: Vector3 = Vector3(-away_dir.z * side_sign_r, 0.0, away_dir.x * side_sign_r)
					evade_dir = (away_dir * 0.80 + perp_r * 0.55).normalized()
					break
			elif cid == &"rogue":
				if enemy_attacking and dist_e <= 2.55:
					var flank_sign: float = 1.0 if randf() >= 0.5 else -1.0
					var perp_rg: Vector3 = Vector3(-away_dir.z * flank_sign, 0.0, away_dir.x * flank_sign)
					evade_dir = (perp_rg * 0.85 + away_dir * 0.35).normalized()
					break
			else:
				# Knight & Barbarian: lighter evade priority so shields/brawling remain iconic
				if _ai_guard_pose_timer <= 0.0 and enemy_attacking and dist_e <= 2.15 and randf() < 0.45:
					var side_h: float = 1.0 if randf() >= 0.5 else -1.0
					var perp_h: Vector3 = Vector3(-away_dir.z * side_h, 0.0, away_dir.x * side_h)
					evade_dir = (away_dir * 0.58 + perp_h * 0.72).normalized()
					break

	if evade_dir.length_squared() < 0.001:
		return false

	# Keep evade inside map bounds and steer clear of static obstacles
	var steered_dir: Vector3 = _steer_around_static_obstacles(evade_dir, 1.45)
	var predicted_x: float = global_position.x + steered_dir.x * 2.1
	var predicted_z: float = global_position.z + steered_dir.z * 2.1
	if predicted_x < movement_bounds_min.x or predicted_x > movement_bounds_max.x:
		steered_dir.x = -steered_dir.x
	if predicted_z < movement_bounds_min.y or predicted_z > movement_bounds_max.y:
		steered_dir.z = -steered_dir.z
	if steered_dir.length_squared() < 0.001:
		return false
	steered_dir = steered_dir.normalized()

	_start_ai_dodge(steered_dir)
	return true


func _start_ai_dodge(dodge_dir: Vector3) -> void:
	if _combat != null:
		if _combat.is_attacking():
			_combat.cancel_attack()
		if _combat.is_aiming():
			_combat.set_aiming(false)
	_ai_guard_pose_timer = 0.0
	_combat_impulse = Vector3.ZERO
	_hit_flinch_timer = 0.0

	var agile: bool = _is_agile_evader()
	_ai_is_dodging = true
	_ai_dodge_elapsed = 0.0
	_ai_dodge_duration = clampf(class_profile.dodge_duration * 0.92, 0.26, 0.34) if class_profile != null else 0.30
	_ai_dodge_speed = clampf(class_profile.dodge_speed * 0.88, 8.8, 12.2) if class_profile != null else 10.2
	_ai_iframe_timer = clampf(class_profile.dodge_iframe_duration, 0.22, 0.30) if class_profile != null else 0.25
	_ai_dodge_cooldown_timer = randf_range(4.5, 5.4) if agile else randf_range(5.3, 6.0)
	_ai_dodge_dir = dodge_dir
	rotation.y = atan2(-_ai_dodge_dir.x, -_ai_dodge_dir.z)

	var dodge_clip: StringName = _find_ai_dodge_clip()
	if dodge_clip != &"":
		_ai_using_dodge_clip = true
		if _anim_player != null:
			_anim_player.speed_scale = 1.0
		_current_base_anim = &""
		_play_base_anim(dodge_clip, 0.05)
	else:
		_ai_using_dodge_clip = false
		if _anim_player != null:
			_anim_player.speed_scale = 1.42
		_current_base_anim = &""
		if _anim_player != null and _anim_player.has_animation(&"Running_B"):
			_play_base_anim(&"Running_B", 0.05)
		else:
			_play_base_anim(&"Running_A", 0.05)
		if _combat != null:
			_combat.play_procedural_dodge_tuck(_ai_dodge_duration)

	DodgeRollVFX.set_meshes_transparency(_character_meshes, AI_IFRAME_MESH_TRANSPARENCY)
	_iframe_transparency_active = true
	DodgeRollVFX.spawn_foot_dust_trail(self, _ai_dodge_dir, _ai_dodge_duration)
	DodgeRollVFX.spawn_afterimage_burst(self, _ai_dodge_dir, _ai_iframe_timer, Color(0.56, 0.96, 1.0, 0.72), 2)
	AudioManager.play_sfx(&"dodge", -4.5)


func _update_ai_dodge_motion(delta: float) -> void:
	_ai_dodge_elapsed += delta
	var t: float = clampf(_ai_dodge_elapsed / maxf(_ai_dodge_duration, 0.01), 0.0, 1.0)
	var speed_mult: float = 1.0
	if t <= 0.18:
		speed_mult = lerpf(1.12, 1.28, t / 0.18)
	else:
		speed_mult = lerpf(1.28, 0.34, pow((t - 0.18) / 0.82, 1.35))

	var horiz: Vector3 = _ai_dodge_dir * (_ai_dodge_speed * speed_mult) + _knockback_vel
	velocity.x = horiz.x
	velocity.z = horiz.z

	if not _ai_using_dodge_clip and _visual_pivot != null:
		var arc: float = sin(t * PI)
		_visual_pivot.rotation.x = -deg_to_rad(25.0 * arc)
		_visual_pivot.position.y = -0.12 * arc
		_visual_pivot.scale = Vector3(1.0 + 0.05 * arc, 1.0 - 0.08 * arc, 1.0 + 0.10 * arc)

	if _ai_dodge_elapsed >= _ai_dodge_duration:
		_finish_ai_dodge()


func _finish_ai_dodge() -> void:
	_ai_is_dodging = false
	_ai_dodge_elapsed = 0.0
	_ai_using_dodge_clip = false
	if _visual_pivot != null:
		_visual_pivot.rotation.x = 0.0
		_visual_pivot.position.y = 0.0
		_visual_pivot.scale = Vector3.ONE
	if _anim_player != null:
		_anim_player.speed_scale = 1.0
	if _iframe_transparency_active and _ai_iframe_timer <= 0.0:
		DodgeRollVFX.set_meshes_transparency(_character_meshes, 0.0)
		_iframe_transparency_active = false


func _cancel_ai_dodge() -> void:
	_ai_is_dodging = false
	_ai_dodge_elapsed = 0.0
	_ai_iframe_timer = 0.0
	_ai_using_dodge_clip = false
	if _visual_pivot != null:
		_visual_pivot.rotation.x = 0.0
		_visual_pivot.position.y = 0.0
		_visual_pivot.scale = Vector3.ONE
	if _anim_player != null:
		_anim_player.speed_scale = 1.0
	if _iframe_transparency_active:
		DodgeRollVFX.set_meshes_transparency(_character_meshes, 0.0)
		_iframe_transparency_active = false


func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO, attacker: Node = null) -> void:
	if _downed:
		return
	if is_invulnerable():
		HitFeedback.trigger_dodge_feedback(self, attacker)
		return
	_apply_hp_loss_and_knockback(amount, knockback, true)


func _apply_hp_loss_and_knockback(amount: float, knockback: Vector3, allow_flinch: bool) -> void:
	if _downed:
		return
	if amount > 0.0:
		current_hp = maxf(0.0, current_hp - amount)
		_update_hp_bar_visual()
		health_changed.emit(current_hp, max_hp)
	_knockback_vel = Vector3(knockback.x, 0.0, knockback.z)

	if current_hp <= 0.0:
		_downed = true
		_cancel_ai_dodge()
		_stun_timer = 0.0
		_ai_guard_pose_timer = 0.0
		_combat.set_dead(true)
		set_collision_layer_value(1, false)
		_current_base_anim = &""
		_play_base_anim(&"Death_A", 0.08)
		_update_hp_bar_visual()
		HitFeedback.spawn_floating_text(
			"%s DOWN!" % _get_display_name().to_upper(),
			global_position + Vector3(0.0, 2.20, 0.0),
			HitFeedback.FloatingTextType.PLAYER_DAMAGE
		)
		downed_changed.emit(true)
	elif allow_flinch and not _combat.is_attacking() and _ai_guard_pose_timer <= 0.0:
		_hit_flinch_timer = 0.24
		_current_base_anim = &""
		_play_base_anim(&"Hit_A", 0.05)


## Evaluates probability-based AI Perfect Parry / Deflect vs Normal Block against incoming projectiles.
func try_defend_projectile(
	proj_pos: Vector3,
	proj_dir: Vector3,
	shooter: Node,
	raw_damage: float,
	raw_knockback: float,
	damage_type: ShieldProfile.DamageType = ShieldProfile.DamageType.PHYSICAL
) -> Dictionary:
	if is_invulnerable():
		HitFeedback.trigger_dodge_feedback(self, shooter)
		return {"state": "dodge", "damage_taken": 0.0}
	if not can_ai_defend():
		return {"state": "none"}

	var incoming_from: Vector3 = Vector3(-proj_dir.x, 0.0, -proj_dir.z)
	if incoming_from.length_squared() < 0.0001:
		incoming_from = Vector3(proj_pos.x - global_position.x, 0.0, proj_pos.z - global_position.z)
	if not is_within_defense_cone(incoming_from):
		return {"state": "none"}

	var outcome: StringName = _roll_ai_defense()
	if outcome == &"none":
		return {"state": "none"}

	var face_dir: Vector3 = incoming_from.normalized() if incoming_from.length_squared() > 0.0001 else get_guard_facing_direction()
	rotation.y = atan2(-face_dir.x, -face_dir.z)
	var shield_pos: Vector3 = get_shield_world_position()

	if outcome == &"parry":
		_ai_parry_cooldown_timer = AI_PARRY_COOLDOWN_SEC
		if _combat != null and _combat.is_attacking():
			_combat.cancel_attack()

		# Deflect back at original shooter if alive, otherwise nearest alive enemy, otherwise forward
		var deflect_dir: Vector3 = face_dir
		var shooter_valid: bool = false
		if shooter != null and is_instance_valid(shooter) and shooter is Node3D:
			var shooter_dead: bool = shooter.has_method("is_dead") and bool(shooter.call("is_dead"))
			if not shooter_dead:
				var shooter_pos: Vector3 = (shooter as Node3D).global_position
				var to_shooter: Vector3 = Vector3(shooter_pos.x - shield_pos.x, 0.0, shooter_pos.z - shield_pos.z)
				if to_shooter.length_squared() > 0.001:
					deflect_dir = to_shooter.normalized()
					shooter_valid = true
		if not shooter_valid:
			var fallback_enemy: Node3D = _find_nearest_enemy()
			if fallback_enemy != null:
				var to_enemy: Vector3 = Vector3(fallback_enemy.global_position.x - shield_pos.x, 0.0, fallback_enemy.global_position.z - shield_pos.z)
				if to_enemy.length_squared() > 0.001:
					deflect_dir = to_enemy.normalized()

		# AI Parry: VFX shockwave + procedural bash + callout, WITHOUT full hitstop or heavy camera shake
		HitFeedback.trigger_parry(self, shield_pos, face_dir, false)
		HitFeedback.spawn_floating_text("DEFLECT!", shield_pos + Vector3(0.0, 0.62, 0.0), HitFeedback.FloatingTextType.DEFLECT)

		var spawn_y: float = clampf(shield_pos.y, global_position.y + 0.95, global_position.y + 1.25)
		var reflect_origin: Vector3 = Vector3(shield_pos.x, spawn_y, shield_pos.z) + deflect_dir * 0.28
		return {
			"state": "parry",
			"new_shooter": self,
			"new_faction": get_faction(),
			"deflect_dir": deflect_dir,
			"spawn_pos": reflect_origin,
		}

	# AI Normal Block -> Destroy projectile, apply ShieldProfile chip damage, raise guard pose for 0.35s
	var shield: ShieldProfile = get_active_shield()
	var chip_damage: float = (
		shield.calculate_chip_damage(raw_damage, damage_type)
		if shield != null
		else float(maxi(1, roundi(raw_damage * 0.35)))
	)
	var kb_mult: float = shield.guard_knockback_mult if shield != null else 0.35
	var push_dir: Vector3 = Vector3(proj_dir.x, 0.0, proj_dir.z)
	if push_dir.length_squared() < 0.001:
		push_dir = -face_dir
	else:
		push_dir = push_dir.normalized()

	_enter_ai_guard_pose()
	_apply_hp_loss_and_knockback(chip_damage, push_dir * maxf(raw_knockback * kb_mult, 1.4), false)
	HitFeedback.trigger_guard_block(self, shield_pos, face_dir, false)
	HitFeedback.spawn_floating_text("BLOCKED", shield_pos + Vector3(0.0, 0.58, 0.0), HitFeedback.FloatingTextType.BLOCKED)
	HitFeedback.spawn_damage_number(chip_damage, global_position + Vector3(0.0, 1.15, 0.0), self, false)
	return {
		"state": "guard",
		"shield_pos": shield_pos,
		"damage_taken": chip_damage,
	}


## Evaluates probability-based AI Perfect Parry vs Normal Block against incoming melee swings.
func try_defend_melee(
	raw_damage: float,
	raw_knockback_vec: Vector3,
	attacker: Node,
	attacker_origin: Vector3,
	attack_fwd: Vector3,
	damage_type: ShieldProfile.DamageType = ShieldProfile.DamageType.PHYSICAL
) -> Dictionary:
	if is_invulnerable():
		HitFeedback.trigger_dodge_feedback(self, attacker)
		return {"state": "dodge", "damage_taken": 0.0}
	if not can_ai_defend():
		return {"state": "none"}

	var incoming_from: Vector3 = Vector3(attacker_origin.x - global_position.x, 0.0, attacker_origin.z - global_position.z)
	if incoming_from.length_squared() < 0.0001:
		incoming_from = Vector3(-attack_fwd.x, 0.0, -attack_fwd.z)
	if not is_within_defense_cone(incoming_from):
		return {"state": "none"}

	var outcome: StringName = _roll_ai_defense()
	if outcome == &"none":
		return {"state": "none"}

	var face_dir: Vector3 = incoming_from.normalized() if incoming_from.length_squared() > 0.0001 else get_guard_facing_direction()
	rotation.y = atan2(-face_dir.x, -face_dir.z)
	var shield_pos: Vector3 = get_shield_world_position()

	if outcome == &"parry":
		_ai_parry_cooldown_timer = AI_PARRY_COOLDOWN_SEC
		if _combat != null and _combat.is_attacking():
			_combat.cancel_attack()

		# AI Perfect Parry (Melee): 0 damage, cancel & Stagger Skeleton (1.2s), bash anim + gold ring VFX, NO full hitstop/shake
		HitFeedback.trigger_parry(self, shield_pos, face_dir, false)
		HitFeedback.spawn_floating_text("PARRY!", shield_pos + Vector3(0.0, 0.62, 0.0), HitFeedback.FloatingTextType.PARRY)
		if attacker != null and is_instance_valid(attacker) and attacker.has_method("on_parried"):
			attacker.call("on_parried", self, face_dir)
		return {
			"state": "parry",
			"damage_taken": 0.0,
		}

	# AI Normal Block (Melee): ShieldProfile chip damage + 0.35s guard pose + spark + optional Thorns skill
	var shield: ShieldProfile = get_active_shield()
	var chip_damage: float = (
		shield.calculate_chip_damage(raw_damage, damage_type)
		if shield != null
		else float(maxi(1, roundi(raw_damage * 0.35)))
	)
	var kb_mult: float = shield.guard_knockback_mult if shield != null else 0.35
	var light_kb: Vector3 = Vector3(raw_knockback_vec.x, 0.0, raw_knockback_vec.z) * kb_mult

	_enter_ai_guard_pose()
	_apply_hp_loss_and_knockback(chip_damage, light_kb, false)
	HitFeedback.trigger_guard_block(self, shield_pos, face_dir, false)
	HitFeedback.spawn_floating_text("BLOCKED", shield_pos + Vector3(0.0, 0.58, 0.0), HitFeedback.FloatingTextType.BLOCKED)
	HitFeedback.spawn_damage_number(chip_damage, global_position + Vector3(0.0, 1.15, 0.0), self, false)

	_trigger_shield_melee_guard_skill(shield, raw_damage, attacker, face_dir)
	return {
		"state": "guard",
		"damage_taken": chip_damage,
	}


func _enter_ai_guard_pose() -> void:
	if _combat == null or _attack_profile == null:
		return
	if _combat.is_attacking():
		_combat.cancel_attack()
	_ai_guard_pose_timer = AI_GUARD_POSE_DURATION_SEC
	_combat.set_aiming(true, _attack_profile)


func _trigger_shield_melee_guard_skill(
	shield: ShieldProfile,
	incoming_damage: float,
	attacker: Node,
	guard_dir: Vector3
) -> void:
	if shield == null or shield.skill_id == &"" or shield.skill_id == &"none":
		return
	match shield.skill_id:
		&"thorns":
			if shield.skill_value <= 0.0:
				return
			if attacker == null or not is_instance_valid(attacker) or not (attacker is Node3D):
				return
			var enemy: Node3D = attacker as Node3D
			var enemy_dead: bool = enemy.has_method("is_dead") and bool(enemy.call("is_dead"))
			if enemy_dead:
				return
			var thorns_damage: float = float(maxi(1, roundi(incoming_damage * shield.skill_value)))
			var away_dir: Vector3 = enemy.global_position - global_position
			away_dir.y = 0.0
			var kb_dir: Vector3 = away_dir.normalized() if away_dir.length_squared() > 0.001 else guard_dir
			if enemy.has_method("take_damage"):
				enemy.call("take_damage", thorns_damage, kb_dir * 3.0, self)
			var impact_pos: Vector3 = enemy.global_position + Vector3(0.0, 1.15, 0.0)
			HitFeedback.flash_target_color(enemy, Color(1.0, 0.72, 0.25, 0.85), 0.08)
			HitFeedback.spawn_hit_spark(impact_pos, Color(1.0, 0.65, 0.22, 1.0))
			HitFeedback.spawn_damage_number(thorns_damage, impact_pos + Vector3(0.0, 0.40, 0.0), enemy, false)


func heal(amount: float) -> void:
	if _downed or amount <= 0.0:
		return
	current_hp = minf(max_hp, current_hp + amount)
	_update_hp_bar_visual()
	health_changed.emit(current_hp, max_hp)
	if is_inside_tree():
		HitFeedback.flash_target_color(self, Color(0.32, 1.0, 0.56, 0.78), 0.14)
		HitFeedback.spawn_floating_text(
			"+%d HP" % roundi(amount),
			global_position + Vector3(0.0, 2.15, 0.0),
			HitFeedback.FloatingTextType.HEAL
		)


func revive_full() -> void:
	_downed = false
	_cancel_ai_dodge()
	_ai_dodge_cooldown_timer = randf_range(0.8, 1.8)
	_stun_timer = 0.0
	_ai_parry_cooldown_timer = 0.0
	_ai_guard_pose_timer = 0.0
	_ai_special_cooldown = 0.0
	current_hp = max_hp
	set_collision_layer_value(1, true)
	if _combat != null:
		_combat.set_dead(false)
		_combat.set_aiming(false)
		_equip_class_gear()
	_current_base_anim = &""
	_play_base_anim(&"Idle_A", 0.12)
	_update_hp_bar_visual()
	health_changed.emit(current_hp, max_hp)
	downed_changed.emit(false)


func _play_base_anim(anim_name: StringName, blend_sec: float = 0.14) -> void:
	if _anim_player == null or _current_base_anim == anim_name:
		return
	if _anim_player.has_animation(anim_name):
		_current_base_anim = anim_name
		_anim_player.play(anim_name, blend_sec)
