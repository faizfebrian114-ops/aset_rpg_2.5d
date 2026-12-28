class_name Player25D
extends CharacterBody3D
## Playable 2.5D Single-Class RPG Hero driven by `PartyManager.player_class` (`ClassProfile`):
##  - Loads character `.glb` (Knight / Barbarian / Ranger / Mage / Rogue), HP, move speed, AttackProfile, and ShieldProfile.
##  - Knight (`can_parry = true`): [E] cycles Shield presets (Round / Badge / Spiked), [RMB] Parry & Guard.
##  - Barbarian (`special_ability_id = &"heavy_cleave"`): [RMB] Heavy Cleave smash (2.5s CD, 1.6x DMG, 1.2s Stagger).
##  - Rogue (`special_ability_id = &"smoke_bomb"`): [RMB] Smoke Bomb (3.5s CD, 3.2m AoE 1.5s Stagger -> Guaranteed Crits).
##  - Ranger & Mage (`can_parry = false`): [RMB] Aim / Charge + 3D floor reticle, [LMB] Shoot / Cast.
##  - [Q]: Toggles Companion AI tactical command (`ATTACK` vs `FOLLOW`) with floating callout.

signal health_changed(current_hp: float, max_hp: float)
signal stamina_changed(current_stamina: float, max_stamina: float)
signal stamina_insufficient(required_stamina: float, current_stamina: float)
signal class_changed(class_profile: ClassProfile)
signal active_shield_changed(shield_profile: ShieldProfile)
signal aim_mode_changed(is_aiming: bool)
signal defense_state_changed(state: StringName)
signal hud_badge_changed(badge_text: String, badge_color: Color)
signal profile_changed(profile_name: String)
signal phase_telemetry_changed(text: String)

const GUARD_CONE_HALF_ANGLE_DEG: float = 75.0 # ~150 deg frontal defense cone
const SHIFT_TAP_THRESHOLD_SEC: float = 0.22
const IFRAME_MESH_TRANSPARENCY: float = 0.38
const DODGE_CLIP_CANDIDATES: Array[StringName] = [&"Dodge_Forward", &"Roll_Forward", &"Dodge_A"]

const FALLBACK_KNIGHT_MODEL: PackedScene = preload("res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Characters/gltf/Knight.glb")
const FALLBACK_MELEE_PROFILE: AttackProfile = preload("res://combat/profiles/melee_slash.tres")

const SHIELD_ROUND: ShieldProfile = preload("res://combat/shields/shield_round.tres")
const SHIELD_BADGE: ShieldProfile = preload("res://combat/shields/shield_badge.tres")
const SHIELD_SPIKES: ShieldProfile = preload("res://combat/shields/shield_spikes.tres")

@export var walk_speed: float = 4.6
@export var sprint_speed: float = 7.2
@export var aim_move_speed: float = 2.65
@export var jump_velocity: float = 6.8
@export var gravity: float = 20.0
@export var max_hp: float = 140.0
@export var max_stamina: float = 100.0

var current_hp: float = 140.0
var current_stamina: float = 100.0
var bonus_damage: float = 0.0

var _stamina_regen_rate: float = 28.0
var _stamina_regen_delay: float = 0.65
var _sprint_stamina_cost_per_sec: float = 16.0
var _dodge_stamina_cost: float = 26.0
var _dodge_speed: float = 11.5
var _dodge_duration: float = 0.34
var _dodge_iframe_duration: float = 0.26
var _dodge_cooldown: float = 0.55

var _shift_press_active: bool = false
var _shift_hold_elapsed: float = 0.0
var _sprint_exhausted_lock: bool = false
var _stamina_regen_delay_timer: float = 0.0
var _is_dodging: bool = false
var _dodge_elapsed: float = 0.0
var _dodge_active_duration: float = 0.34
var _iframe_timer: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _dodge_direction: Vector3 = Vector3.FORWARD
var _using_dodge_clip: bool = false
var _character_meshes: Array[MeshInstance3D] = []
var _iframe_transparency_active: bool = false
var _dodge_badge_timer: float = 0.0
var _dead: bool = false
var _ui_input_blocked: bool = false
var _knockback_vel: Vector3 = Vector3.ZERO
var _combat_impulse: Vector3 = Vector3.ZERO
var _hit_flinch_timer: float = 0.0
var _current_base_anim: StringName = &""

var _class_profile: ClassProfile
var _equipped_attack_profile: AttackProfile = null
var _shield_profiles: Array[ShieldProfile] = []
var _active_shield_index: int = 1 # Default: Badge Shield
var _is_aiming_held: bool = false
var _is_melee_guarding: bool = false
var _defense_state: StringName = &"none"
var _parry_window_timer: float = 0.0
var _parry_cooldown_timer: float = 0.0
var _special_cooldown_timer: float = 0.0
var _special_badge_timer: float = 0.0
var _last_aim_point: Vector3 = Vector3.ZERO
var _last_aim_dir: Vector3 = Vector3.FORWARD
var _has_valid_aim_point: bool = false

var _visual_pivot: Node3D
var _model_instance: Node3D
var _anim_player: AnimationPlayer
var _combat: ProceduralCombatComponent
var _aim_indicator: AimIndicator


func _ready() -> void:
	add_to_group("damageable")
	add_to_group("player")
	add_to_group("player_faction")

	_shield_profiles = [SHIELD_ROUND, SHIELD_BADGE, SHIELD_SPIKES]
	_active_shield_index = 1

	# Build collision capsule
	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.45
	col.shape = cap
	col.position = Vector3(0.0, 0.725, 0.0)
	add_child(col)

	_visual_pivot = Node3D.new()
	_visual_pivot.name = "VisualPivot"
	add_child(_visual_pivot)

	# Attach modular ProceduralCombatComponent
	_combat = ProceduralCombatComponent.new()
	_combat.name = "ProceduralCombatComponent"
	_combat.character_body = self
	_combat.faction = &"player"
	_combat.auto_equip_profile_weapons = false
	_combat.auto_bind_rig_on_ready = false
	add_child(_combat)

	_combat.attack_started.connect(_on_attack_started)
	_combat.phase_changed.connect(_on_phase_changed)
	_combat.attack_finished.connect(_on_attack_finished)

	# Ground-plane 3D Aim Indicator (shown while holding RMB)
	_aim_indicator = AimIndicator.new()
	_aim_indicator.name = "AimIndicator"
	add_child(_aim_indicator)

	PartyManager.player_class_changed.connect(_on_party_player_class_changed)
	InventoryManager.equipment_changed.connect(_on_inventory_equipment_changed)
	apply_class_profile(PartyManager.player_class, false)


func get_faction() -> StringName:
	return &"player"


func is_dead() -> bool:
	return _dead


func is_invulnerable() -> bool:
	return (not _dead) and _iframe_timer > 0.0


func is_dodging() -> bool:
	return (not _dead) and _is_dodging


func on_evaded_attack(_source: Object = null) -> void:
	phase_telemetry_changed.emit("DODGE! Evaded Attack via I-Frame (0 DMG)")


func get_class_profile() -> ClassProfile:
	return _class_profile


func get_active_profile() -> AttackProfile:
	if _equipped_attack_profile != null:
		return _equipped_attack_profile
	if _class_profile != null and _class_profile.attack_profile != null:
		return _class_profile.attack_profile
	return FALLBACK_MELEE_PROFILE


func can_use_parry_and_shield() -> bool:
	return _class_profile != null and _class_profile.can_parry


func has_special_rmb_ability() -> bool:
	return _class_profile != null and _class_profile.has_special_ability()


func get_special_ability_id() -> StringName:
	return _class_profile.special_ability_id if _class_profile != null else &""


func get_special_cooldown_remaining() -> float:
	return _special_cooldown_timer


func get_active_shield() -> ShieldProfile:
	if not can_use_parry_and_shield():
		return null
	if _shield_profiles.is_empty():
		return _class_profile.default_shield if _class_profile != null else SHIELD_BADGE
	return _shield_profiles[_active_shield_index]


func get_defense_state() -> StringName:
	return _defense_state


func set_ui_input_blocked(blocked: bool) -> void:
	_ui_input_blocked = blocked
	if _ui_input_blocked:
		_shift_press_active = false
		_shift_hold_elapsed = 0.0
		if _is_aiming_held:
			_stop_aiming()


func is_ui_input_blocked() -> bool:
	return _ui_input_blocked


func _set_defense_state(new_state: StringName) -> void:
	if _defense_state == new_state:
		return
	_defense_state = new_state
	defense_state_changed.emit(_defense_state)


func apply_combat_impulse(impulse: Vector3) -> void:
	_combat_impulse = impulse


func _on_party_player_class_changed(new_class: ClassProfile) -> void:
	apply_class_profile(new_class, true)


## Loads or hot-swaps the full character `.glb`, stats, weapon, and shield from a `ClassProfile`.
func apply_class_profile(cls: ClassProfile, show_callout: bool = false) -> void:
	if cls == null:
		return
	if _is_aiming_held:
		_stop_aiming()
	if _combat != null and _combat.is_attacking():
		_combat.cancel_attack()

	_class_profile = cls
	_dead = false
	_cancel_dodge_state()
	_dodge_cooldown_timer = 0.0
	_dodge_badge_timer = 0.0
	_shift_press_active = false
	_shift_hold_elapsed = 0.0
	_sprint_exhausted_lock = false
	_stamina_regen_delay_timer = 0.0
	_parry_window_timer = 0.0
	_parry_cooldown_timer = 0.0
	_special_cooldown_timer = 0.0
	_special_badge_timer = 0.0
	_set_defense_state(&"none")

	max_hp = maxf(1.0, cls.max_hp)
	current_hp = max_hp
	walk_speed = cls.move_speed
	sprint_speed = cls.move_speed * 1.56
	aim_move_speed = cls.move_speed * 0.58

	max_stamina = maxf(1.0, cls.max_stamina)
	current_stamina = max_stamina
	_stamina_regen_rate = maxf(0.0, cls.stamina_regen_rate)
	_stamina_regen_delay = maxf(0.0, cls.stamina_regen_delay)
	_sprint_stamina_cost_per_sec = maxf(0.0, cls.sprint_stamina_cost_per_sec)
	_dodge_stamina_cost = maxf(0.0, cls.dodge_stamina_cost)
	_dodge_speed = maxf(1.0, cls.dodge_speed)
	_dodge_duration = maxf(0.16, cls.dodge_duration)
	_dodge_iframe_duration = clampf(cls.dodge_iframe_duration, 0.0, _dodge_duration)
	_dodge_cooldown = maxf(0.0, cls.dodge_cooldown)

	# Swap 3D Rig_Medium model inside _visual_pivot
	if is_instance_valid(_model_instance):
		_visual_pivot.remove_child(_model_instance)
		_model_instance.queue_free()
		_model_instance = null

	var model_packed: PackedScene = cls.get_model_scene()
	if model_packed == null:
		model_packed = FALLBACK_KNIGHT_MODEL
	_model_instance = model_packed.instantiate() as Node3D
	_model_instance.rotation_degrees.y = 180.0
	_visual_pivot.add_child(_model_instance)

	DodgeRollVFX.collect_character_meshes(_model_instance, _character_meshes)
	_iframe_transparency_active = false

	_anim_player = KayKitRigHelper.setup_rig_medium_animations(_model_instance)
	_current_base_anim = &""

	_combat.model_root = _model_instance
	_combat.set_dead(false)
	_combat.bind_rig(_model_instance)

	_sync_equipment_from_inventory()
	var atk_prof: AttackProfile = get_active_profile()

	_play_base_anim(&"Idle_A", 0.05)

	class_changed.emit(_class_profile)
	profile_changed.emit(atk_prof.display_name)
	health_changed.emit(current_hp, max_hp)
	stamina_changed.emit(current_stamina, max_stamina)
	phase_telemetry_changed.emit("Class Ready: %s (%s +%.0f DMG)" % [cls.display_name, atk_prof.display_name, bonus_damage])

	if show_callout and is_inside_tree():
		HitFeedback.spawn_floating_text(
			"CLASS: %s" % cls.display_name.to_upper(),
			global_position + Vector3(0.0, 2.30, 0.0),
			HitFeedback.FloatingTextType.SHIELD_EQUIP
		)


func _on_inventory_equipment_changed() -> void:
	_sync_equipment_from_inventory()


func _sync_equipment_from_inventory() -> void:
	if _combat == null:
		return
	var cid: StringName = _class_profile.class_id if _class_profile != null else &"knight"
	var eq_weapon: ItemData = InventoryManager.equipped_weapon
	if eq_weapon != null and eq_weapon.attack_profile != null and eq_weapon.is_usable_by_class(cid):
		_equipped_attack_profile = eq_weapon.attack_profile
		bonus_damage = maxf(0.0, eq_weapon.bonus_damage)
	else:
		_equipped_attack_profile = _class_profile.attack_profile if _class_profile != null else FALLBACK_MELEE_PROFILE
		bonus_damage = 0.0

	var atk_prof: AttackProfile = get_active_profile()
	_combat.bonus_damage = bonus_damage
	_combat.crit_chance_bonus = _class_profile.crit_chance_bonus if _class_profile != null else 0.0
	_combat.default_profile = atk_prof
	_combat.equip_from_profile(atk_prof)

	if can_use_parry_and_shield():
		var eq_shield: ItemData = InventoryManager.equipped_shield
		var target_shield: ShieldProfile = null
		if eq_shield != null and eq_shield.shield_profile != null and eq_shield.is_usable_by_class(cid):
			target_shield = eq_shield.shield_profile
		elif _class_profile != null:
			target_shield = _class_profile.default_shield
		_sync_default_shield_index(target_shield)
		_apply_active_shield_mesh()
		active_shield_changed.emit(get_active_shield())
	else:
		if atk_prof != null and atk_prof.off_hand_weapon == null:
			_combat.equip_off_hand(null)
		active_shield_changed.emit(null)

	if _is_aiming_held and not _dead:
		_combat.set_aiming(true, atk_prof)

	if atk_prof != null:
		profile_changed.emit(atk_prof.display_name)


func _sync_default_shield_index(target_shield: ShieldProfile) -> void:
	if target_shield == null:
		_active_shield_index = 1
		return
	for i: int in range(_shield_profiles.size()):
		if _shield_profiles[i] == target_shield or _shield_profiles[i].shield_name == target_shield.shield_name:
			_active_shield_index = i
			return
	_shield_profiles.append(target_shield)
	_active_shield_index = _shield_profiles.size() - 1


func _unhandled_input(event: InputEvent) -> void:
	if _dead or _ui_input_blocked:
		return
	if event.is_action_pressed(&"companion_command"):
		_toggle_party_command()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"shield_next"):
		if can_use_parry_and_shield():
			_cycle_shield(1)
			get_viewport().set_input_as_handled()


func _toggle_party_command() -> void:
	var new_mode: PartyManager.CommandMode = PartyManager.toggle_command_mode()
	var mode_str: String = PartyManager.get_command_mode_name()
	AudioManager.play_sfx(&"ui_click", -2.0)
	var ft_type: HitFeedback.FloatingTextType = (
		HitFeedback.FloatingTextType.PARTY_ORDER_ATTACK
		if new_mode == PartyManager.CommandMode.ATTACK
		else HitFeedback.FloatingTextType.PARTY_ORDER_FOLLOW
	)
	HitFeedback.spawn_floating_text(
		"ORDER: %s!" % mode_str,
		global_position + Vector3(0.0, 2.32, 0.0),
		ft_type
	)
	phase_telemetry_changed.emit("Companion Order -> %s" % mode_str)


func _cycle_shield(step: int) -> void:
	if not can_use_parry_and_shield() or _shield_profiles.is_empty():
		return
	var synced_shield: ShieldProfile = InventoryManager.cycle_knight_shield(step)
	AudioManager.play_sfx(&"ui_click", -2.0)
	if synced_shield != null:
		HitFeedback.spawn_floating_text(
			synced_shield.shield_name,
			global_position + Vector3(0.0, 2.25, 0.0),
			HitFeedback.FloatingTextType.SHIELD_EQUIP
		)
		phase_telemetry_changed.emit("Equipped: %s" % synced_shield.format_summary())
	else:
		var next_idx: int = posmod(_active_shield_index + step, _shield_profiles.size())
		_select_shield(next_idx, true)


func _select_shield(index: int, show_callout: bool = false) -> void:
	if not can_use_parry_and_shield() or _shield_profiles.is_empty():
		return
	_active_shield_index = clampi(index, 0, _shield_profiles.size() - 1)
	var shield: ShieldProfile = get_active_shield()
	_apply_active_shield_mesh()
	active_shield_changed.emit(shield)
	if show_callout and shield != null:
		HitFeedback.spawn_floating_text(
			shield.shield_name,
			global_position + Vector3(0.0, 2.25, 0.0),
			HitFeedback.FloatingTextType.SHIELD_EQUIP
		)
		phase_telemetry_changed.emit("Equipped: %s" % shield.format_summary())


func _apply_active_shield_mesh() -> void:
	if _combat == null or not can_use_parry_and_shield():
		return
	var shield: ShieldProfile = get_active_shield()
	if shield != null:
		_combat.equip_shield(shield)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1

	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 24.0 * delta)
	_combat_impulse = _combat_impulse.move_toward(Vector3.ZERO, 26.0 * delta)

	if _dead:
		_cancel_dodge_state()
		if _is_aiming_held:
			_stop_aiming()
		velocity.x = _knockback_vel.x
		velocity.z = _knockback_vel.z
		move_and_slide()
		return

	if _hit_flinch_timer > 0.0:
		_hit_flinch_timer = maxf(0.0, _hit_flinch_timer - delta)

	if _dodge_cooldown_timer > 0.0:
		_dodge_cooldown_timer = maxf(0.0, _dodge_cooldown_timer - delta)

	if _iframe_timer > 0.0:
		_iframe_timer = maxf(0.0, _iframe_timer - delta)
		if _iframe_timer <= 0.0 and _iframe_transparency_active:
			DodgeRollVFX.set_meshes_transparency(_character_meshes, 0.0)
			_iframe_transparency_active = false

	if not _is_melee_guarding and _parry_cooldown_timer > 0.0:
		_parry_cooldown_timer = maxf(0.0, _parry_cooldown_timer - delta)
	if _special_cooldown_timer > 0.0:
		_special_cooldown_timer = maxf(0.0, _special_cooldown_timer - delta)
	if _special_badge_timer > 0.0:
		_special_badge_timer = maxf(0.0, _special_badge_timer - delta)
		if _special_badge_timer <= 0.0 and _dodge_badge_timer <= 0.0 and not _is_aiming_held:
			hud_badge_changed.emit("", Color.WHITE)
	if _dodge_badge_timer > 0.0:
		_dodge_badge_timer = maxf(0.0, _dodge_badge_timer - delta)
		if _dodge_badge_timer <= 0.0 and _special_badge_timer <= 0.0 and not _is_aiming_held:
			hud_badge_changed.emit("", Color.WHITE)

	# 1. Read 2.5D movement input on XZ ground plane
	var input_vec: Vector2 = Vector2.ZERO
	if not _ui_input_blocked:
		input_vec = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var move_dir: Vector3 = Vector3(input_vec.x, 0.0, input_vec.y)
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	# 2. Tap Shift (< 0.22s) = Dodge/Roll | Hold Shift (>= 0.22s while moving) = Sprint
	_process_shift_input(move_dir, delta)

	# 3. If currently mid Dodge/Roll: smooth burst->deceleration slide, cancel Guard/Aim, block attacks
	if _is_dodging:
		if _is_aiming_held:
			_stop_aiming()
		_update_dodge_motion(delta)
		move_and_slide()
		return

	# 4. Process Right Click: Special Skill (Barbarian / Rogue) vs Hold Aim/Parry (Knight / Ranger / Mage)
	if has_special_rmb_ability():
		if _is_aiming_held:
			_stop_aiming()
		if (not _ui_input_blocked) and Input.is_action_just_pressed(&"aim"):
			_trigger_special_ability()
	else:
		var want_aim: bool = (not _ui_input_blocked) and Input.is_action_pressed(&"aim")
		_update_aim_state(want_aim, delta)

	var shift_held: bool = (not _ui_input_blocked) and Input.is_action_pressed(&"sprint")
	var is_sprinting: bool = (
		shift_held
		and _shift_hold_elapsed >= SHIFT_TAP_THRESHOLD_SEC
		and (not _is_aiming_held)
		and move_dir.length_squared() > 0.01
		and (not _sprint_exhausted_lock)
		and current_stamina > 0.0
	)
	if is_sprinting:
		_consume_stamina(_sprint_stamina_cost_per_sec * delta)
		if current_stamina <= 0.0:
			_sprint_exhausted_lock = true
			is_sprinting = false
	else:
		_regen_stamina(delta)

	var target_speed: float = walk_speed
	if _is_aiming_held:
		target_speed = aim_move_speed
	elif is_sprinting:
		target_speed = sprint_speed
	if _combat.is_attacking():
		target_speed *= 0.60

	var desired_horiz: Vector3 = move_dir * target_speed + _knockback_vel + _combat_impulse
	velocity.x = desired_horiz.x
	velocity.z = desired_horiz.z

	if (not _ui_input_blocked) and Input.is_action_just_pressed(&"jump") and is_on_floor():
		velocity.y = jump_velocity
		_play_base_anim(&"Jump_Start", 0.08)

	# 5. Process Left Click (Attack / Shoot / Cast with class weapon)
	if (not _ui_input_blocked) and Input.is_action_just_pressed(&"attack"):
		_trigger_active_attack()

	# 6. Character rotation: face cursor smoothly while aiming; otherwise face movement direction
	if _is_aiming_held and _has_valid_aim_point:
		var target_yaw: float = atan2(-_last_aim_dir.x, -_last_aim_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-18.0 * delta))
	elif not _combat.is_attacking() and move_dir.length_squared() > 0.01:
		var move_yaw: float = atan2(-move_dir.x, -move_dir.z)
		rotation.y = lerp_angle(rotation.y, move_yaw, 1.0 - exp(-16.0 * delta))

	move_and_slide()
	_update_locomotion_animation(move_dir.length(), is_sprinting)


func _process_shift_input(move_dir: Vector3, delta: float) -> void:
	if _ui_input_blocked:
		_shift_press_active = false
		_shift_hold_elapsed = 0.0
		return

	if Input.is_action_just_pressed(&"sprint"):
		_shift_press_active = true
		_shift_hold_elapsed = 0.0

	if _shift_press_active:
		if Input.is_action_pressed(&"sprint"):
			_shift_hold_elapsed += delta
		else:
			if _shift_hold_elapsed < SHIFT_TAP_THRESHOLD_SEC:
				_try_start_dodge(move_dir)
			_shift_press_active = false
			_shift_hold_elapsed = 0.0


func _consume_stamina(amount: float) -> void:
	if amount <= 0.0:
		return
	var prev: float = current_stamina
	current_stamina = maxf(0.0, current_stamina - amount)
	_stamina_regen_delay_timer = _stamina_regen_delay
	if not is_equal_approx(prev, current_stamina):
		stamina_changed.emit(current_stamina, max_stamina)


func _regen_stamina(delta: float) -> void:
	if _stamina_regen_delay_timer > 0.0:
		_stamina_regen_delay_timer = maxf(0.0, _stamina_regen_delay_timer - delta)
		return
	if current_stamina >= max_stamina:
		_sprint_exhausted_lock = false
		return
	var prev: float = current_stamina
	current_stamina = minf(max_stamina, current_stamina + _stamina_regen_rate * delta)
	var unlock_threshold: float = minf(20.0, max_stamina * 0.22)
	if _sprint_exhausted_lock and current_stamina >= unlock_threshold:
		_sprint_exhausted_lock = false
	if not is_equal_approx(prev, current_stamina):
		stamina_changed.emit(current_stamina, max_stamina)


func _find_dodge_anim_clip() -> StringName:
	if _anim_player == null:
		return &""
	for candidate: StringName in DODGE_CLIP_CANDIDATES:
		if _anim_player.has_animation(candidate):
			return candidate
	return &""


func _try_start_dodge(move_dir: Vector3) -> bool:
	if _dead or _ui_input_blocked or _is_dodging or _dodge_cooldown_timer > 0.0:
		return false

	if current_stamina < _dodge_stamina_cost:
		stamina_insufficient.emit(_dodge_stamina_cost, current_stamina)
		phase_telemetry_changed.emit("Stamina Tidak Cukup untuk Dodge! (Butuh %.0f)" % _dodge_stamina_cost)
		return false

	var dodge_dir: Vector3 = Vector3(move_dir.x, 0.0, move_dir.z)
	if dodge_dir.length_squared() < 0.01:
		dodge_dir = -global_transform.basis.z
		dodge_dir.y = 0.0
	if dodge_dir.length_squared() < 0.001:
		dodge_dir = Vector3.FORWARD
	else:
		dodge_dir = dodge_dir.normalized()

	# Cancel active Guard / Aim and ongoing attack cleanly
	if _is_aiming_held:
		_stop_aiming()
	if _combat != null and _combat.is_attacking():
		_combat.cancel_attack()
	_combat_impulse = Vector3.ZERO
	_hit_flinch_timer = 0.0

	_consume_stamina(_dodge_stamina_cost)
	_is_dodging = true
	_dodge_elapsed = 0.0
	_dodge_active_duration = maxf(0.16, _dodge_duration)
	_iframe_timer = minf(_dodge_iframe_duration, _dodge_active_duration)
	_dodge_cooldown_timer = _dodge_cooldown
	_dodge_direction = dodge_dir
	_dodge_badge_timer = _dodge_active_duration
	rotation.y = atan2(-_dodge_direction.x, -_dodge_direction.z)

	var dodge_clip: StringName = _find_dodge_anim_clip()
	if dodge_clip != &"":
		_using_dodge_clip = true
		if _anim_player != null:
			_anim_player.speed_scale = 1.0
		_current_base_anim = &""
		_play_base_anim(dodge_clip, 0.05)
	else:
		_using_dodge_clip = false
		if _anim_player != null:
			_anim_player.speed_scale = 1.45
		_current_base_anim = &""
		if _anim_player != null and _anim_player.has_animation(&"Running_B"):
			_play_base_anim(&"Running_B", 0.05)
		else:
			_play_base_anim(&"Running_A", 0.05)
		if _combat != null:
			_combat.play_procedural_dodge_tuck(_dodge_active_duration)

	if _iframe_timer > 0.0:
		DodgeRollVFX.set_meshes_transparency(_character_meshes, IFRAME_MESH_TRANSPARENCY)
		_iframe_transparency_active = true
		DodgeRollVFX.spawn_afterimage_burst(self, _dodge_direction, _iframe_timer, Color(0.56, 0.96, 1.0, 0.85), 3)
	DodgeRollVFX.spawn_foot_dust_trail(self, _dodge_direction, _dodge_active_duration)

	hud_badge_changed.emit("[DODGE]", Color(0.48, 0.97, 1.0))
	AudioManager.play_sfx(&"dodge")
	phase_telemetry_changed.emit("DODGE / ROLL (I-Frame %.2fs | Cost %.0f)" % [_iframe_timer, _dodge_stamina_cost])
	return true


func _update_dodge_motion(delta: float) -> void:
	_dodge_elapsed += delta
	var t: float = clampf(_dodge_elapsed / maxf(_dodge_active_duration, 0.01), 0.0, 1.0)

	# Smooth burst -> deceleration velocity curve
	var speed_mult: float = 1.0
	if t <= 0.18:
		speed_mult = lerpf(1.15, 1.34, t / 0.18)
	else:
		speed_mult = lerpf(1.34, 0.34, pow((t - 0.18) / 0.82, 1.35))

	var horiz: Vector3 = _dodge_direction * (_dodge_speed * speed_mult) + _knockback_vel
	velocity.x = horiz.x
	velocity.z = horiz.z

	# Procedural forward dash/tumble lean on _visual_pivot when no native Dodge clip exists
	if not _using_dodge_clip and _visual_pivot != null:
		var arc: float = sin(t * PI)
		_visual_pivot.rotation.x = -deg_to_rad(28.0 * arc)
		_visual_pivot.position.y = -0.14 * arc
		_visual_pivot.scale = Vector3(1.0 + 0.06 * arc, 1.0 - 0.10 * arc, 1.0 + 0.12 * arc)

	if _dodge_elapsed >= _dodge_active_duration:
		_finish_dodge_state()


func _finish_dodge_state() -> void:
	_is_dodging = false
	_dodge_elapsed = 0.0
	_using_dodge_clip = false
	if _visual_pivot != null:
		_visual_pivot.rotation.x = 0.0
		_visual_pivot.position.y = 0.0
		_visual_pivot.scale = Vector3.ONE
	if _anim_player != null:
		_anim_player.speed_scale = 1.0
	if _iframe_transparency_active and _iframe_timer <= 0.0:
		DodgeRollVFX.set_meshes_transparency(_character_meshes, 0.0)
		_iframe_transparency_active = false


func _cancel_dodge_state() -> void:
	_is_dodging = false
	_dodge_elapsed = 0.0
	_iframe_timer = 0.0
	_using_dodge_clip = false
	if _visual_pivot != null:
		_visual_pivot.rotation.x = 0.0
		_visual_pivot.position.y = 0.0
		_visual_pivot.scale = Vector3.ONE
	if _anim_player != null:
		_anim_player.speed_scale = 1.0
	if _iframe_transparency_active:
		DodgeRollVFX.set_meshes_transparency(_character_meshes, 0.0)
		_iframe_transparency_active = false


func _update_aim_state(want_aim: bool, delta: float) -> void:
	var active_profile: AttackProfile = get_active_profile()
	var has_parry: bool = can_use_parry_and_shield()

	if want_aim:
		var ray_res: Dictionary = _raycast_cursor_to_player_plane()
		if bool(ray_res["hit"]):
			_last_aim_point = ray_res["point"] as Vector3
			var dir: Vector3 = _last_aim_point - global_position
			dir.y = 0.0
			if dir.length_squared() > 0.002:
				_last_aim_dir = dir.normalized()
				_has_valid_aim_point = true
			else:
				_last_aim_dir = -global_transform.basis.z
				_has_valid_aim_point = true

		if not _is_aiming_held:
			_is_aiming_held = true
			_combat.set_aiming(true, active_profile)
			aim_mode_changed.emit(true)

			if has_parry and active_profile != null and active_profile.attack_kind == AttackProfile.AttackKind.MELEE:
				_is_melee_guarding = true
				# Snap facing toward aimed cursor immediately so shield aligns with incoming threat
				if _has_valid_aim_point:
					rotation.y = atan2(-_last_aim_dir.x, -_last_aim_dir.z)

				var shield: ShieldProfile = get_active_shield()
				var p_win: float = shield.parry_window if shield != null else 0.22
				var s_name: String = shield.shield_name if shield != null else "Shield"
				if _parry_cooldown_timer <= 0.0 and not _combat.is_attacking():
					_parry_window_timer = p_win
					_combat.set_parry_window_glint(true)
					_set_defense_state(&"parry")
					hud_badge_changed.emit("[PARRY WINDOW]", Color(1.0, 0.88, 0.25))
					phase_telemetry_changed.emit("%s: PERFECT PARRY WINDOW (%.2fs)" % [s_name, p_win])
				else:
					_parry_window_timer = 0.0
					_combat.set_parry_window_glint(false)
					_set_defense_state(&"guard")
					hud_badge_changed.emit("[GUARD]", Color(0.56, 0.82, 1.0))
					if not _combat.is_attacking():
						phase_telemetry_changed.emit(_format_aim_telemetry(active_profile))
			else:
				# Ranger & Mage: Pure Aim / Charge + floor reticle without Parry or Guard
				_is_melee_guarding = false
				_parry_window_timer = 0.0
				_combat.set_parry_window_glint(false)
				_set_defense_state(&"aim")
				hud_badge_changed.emit("[AIMING]", Color(1.0, 0.90, 0.35))
				if not _combat.is_attacking():
					phase_telemetry_changed.emit(_format_aim_telemetry(active_profile))
		else:
			# Tick active Perfect Parry Window -> transition into Normal Guard after window elapses
			if _parry_window_timer > 0.0:
				_parry_window_timer = maxf(0.0, _parry_window_timer - delta)
				if _parry_window_timer <= 0.0:
					_combat.set_parry_window_glint(false)
					if _is_melee_guarding:
						_set_defense_state(&"guard")
						hud_badge_changed.emit("[GUARD]", Color(0.56, 0.82, 1.0))
						if not _combat.is_attacking():
							phase_telemetry_changed.emit(_format_aim_telemetry(active_profile))

		if _has_valid_aim_point:
			_combat.set_aim_target(_last_aim_point, _last_aim_dir)
			_aim_indicator.update_aim(global_position, _last_aim_point, active_profile)
	else:
		if _is_aiming_held:
			_stop_aiming()


func _stop_aiming() -> void:
	var was_melee_guard: bool = _is_melee_guarding
	_is_aiming_held = false
	_is_melee_guarding = false
	_has_valid_aim_point = false
	_parry_window_timer = 0.0
	if was_melee_guard:
		var shield: ShieldProfile = get_active_shield()
		_parry_cooldown_timer = shield.parry_cooldown if shield != null else 0.35
	_combat.set_parry_window_glint(false)
	_combat.set_aiming(false)
	_aim_indicator.hide_indicator()
	_set_defense_state(&"none")
	aim_mode_changed.emit(false)
	hud_badge_changed.emit("", Color.WHITE)
	if not _combat.is_attacking():
		phase_telemetry_changed.emit("Idle / Ready")


func _trigger_active_attack() -> void:
	if _is_dodging:
		return
	var profile: AttackProfile = get_active_profile()
	if not _combat.can_execute(profile):
		return

	var attack_dir: Vector3 = -global_transform.basis.z
	attack_dir.y = 0.0
	if attack_dir.length_squared() < 0.001:
		attack_dir = Vector3.FORWARD
	else:
		attack_dir = attack_dir.normalized()

	var target_world: Vector3 = Vector3.INF
	if _is_aiming_held and _has_valid_aim_point:
		attack_dir = _last_aim_dir
		target_world = _last_aim_point
		# Snap facing cleanly into the aimed direction at the moment of attack
		rotation.y = atan2(-attack_dir.x, -attack_dir.z)

	if _parry_window_timer > 0.0:
		_parry_window_timer = 0.0
		_combat.set_parry_window_glint(false)
		if _is_melee_guarding:
			_set_defense_state(&"none")
			hud_badge_changed.emit("[GUARD]", Color(0.56, 0.82, 1.0))
	elif _is_melee_guarding:
		_set_defense_state(&"none")

	_combat.execute_attack(profile, attack_dir, target_world)


func _trigger_special_ability() -> void:
	var ability_id: StringName = get_special_ability_id()
	if ability_id == &"" or _dead:
		return

	if _special_cooldown_timer > 0.0:
		var skill_title: String = "Heavy Cleave" if ability_id == &"heavy_cleave" else "Smoke Bomb"
		phase_telemetry_changed.emit("%s Cooldown (%.1fs)" % [skill_title, _special_cooldown_timer])
		return

	# Resolve cursor aim direction & target point on ground plane
	var aim_dir: Vector3 = -global_transform.basis.z
	aim_dir.y = 0.0
	if aim_dir.length_squared() < 0.001:
		aim_dir = Vector3.FORWARD
	else:
		aim_dir = aim_dir.normalized()

	var target_point: Vector3 = global_position + aim_dir * 1.85
	var ray_res: Dictionary = _raycast_cursor_to_player_plane()
	if bool(ray_res.get("hit", false)):
		var pt: Vector3 = ray_res["point"] as Vector3
		var to_pt: Vector3 = Vector3(pt.x - global_position.x, 0.0, pt.z - global_position.z)
		var raw_dist: float = to_pt.length()
		if raw_dist > 0.05:
			aim_dir = to_pt / raw_dist
		var clamped_dist: float = clampf(raw_dist, 1.15, ClassSpecialVFX.SMOKE_BOMB_MAX_THROW_DIST)
		target_point = global_position + aim_dir * clamped_dist

	rotation.y = atan2(-aim_dir.x, -aim_dir.z)

	var active_prof: AttackProfile = get_active_profile()
	var base_w_dmg: float = (active_prof.damage if active_prof != null else 25.0) + bonus_damage
	var crit_bonus: float = _class_profile.crit_chance_bonus if _class_profile != null else 0.0

	if ability_id == &"heavy_cleave":
		_special_cooldown_timer = ClassSpecialVFX.HEAVY_CLEAVE_COOLDOWN
		_special_badge_timer = 0.45
		_combat.play_procedural_special_ability(&"heavy_cleave")
		apply_combat_impulse(aim_dir * ClassSpecialVFX.HEAVY_CLEAVE_LUNGE_SPEED)
		var hits: int = ClassSpecialVFX.execute_heavy_cleave(
			self,
			get_faction(),
			aim_dir,
			base_w_dmg,
			crit_bonus,
			true
		)
		hud_badge_changed.emit("[HEAVY CLEAVE]", Color(1.0, 0.44, 0.16))
		phase_telemetry_changed.emit("RMB Heavy Cleave (1.6x DMG + 1.2s Stagger) -> %d Hit" % hits)
	elif ability_id == &"smoke_bomb":
		_special_cooldown_timer = ClassSpecialVFX.SMOKE_BOMB_COOLDOWN
		_special_badge_timer = 0.48
		_combat.play_procedural_special_ability(&"smoke_bomb")
		var hits_smoke: int = ClassSpecialVFX.execute_smoke_bomb(
			self,
			get_faction(),
			target_point,
			base_w_dmg,
			crit_bonus,
			true
		)
		hud_badge_changed.emit("[SMOKE BOMB]", Color(0.84, 0.62, 1.0))
		phase_telemetry_changed.emit("RMB Smoke Bomb (3.2m AoE + 1.5s Stagger) -> %d Staggered" % hits_smoke)


func _raycast_cursor_to_player_plane() -> Dictionary:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null:
		return {"hit": false, "point": Vector3.ZERO}
	if cam is Camera25D:
		return (cam as Camera25D).get_cursor_aim_point(global_position.y)

	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var ray_origin: Vector3 = cam.project_ray_origin(mouse_pos)
	var ray_dir: Vector3 = cam.project_ray_normal(mouse_pos)
	var aim_plane: Plane = Plane(Vector3.UP, global_position.y)
	var hit_pt: Variant = aim_plane.intersects_ray(ray_origin, ray_dir)
	if hit_pt is Vector3:
		return {"hit": true, "point": hit_pt as Vector3}
	return {"hit": false, "point": Vector3.ZERO}


func _format_aim_telemetry(profile: AttackProfile) -> String:
	match profile.attack_kind:
		AttackProfile.AttackKind.RANGED:
			return "Aiming: Bow Draw (aim_draw) -> LMB to Fire"
		AttackProfile.AttackKind.MAGIC:
			return "Aiming: Arcane Charge (handslot.r VFX) -> LMB to Cast"
		AttackProfile.AttackKind.MELEE:
			if can_use_parry_and_shield():
				return "Aiming: Shield Guard Stance -> LMB to Slash"
			return "Aiming: Melee Stance -> LMB to Slash"
	return "Aiming"


func _update_locomotion_animation(move_mag: float, is_sprinting: bool) -> void:
	if _dead or _hit_flinch_timer > 0.0:
		return
	if not is_on_floor():
		if _current_base_anim != &"Jump_Start" and _current_base_anim != &"Jump_Idle":
			_play_base_anim(&"Jump_Idle", 0.12)
		return
	if move_mag > 0.12:
		if is_sprinting:
			_play_base_anim(&"Running_A", 0.14)
		else:
			_play_base_anim(&"Walking_A", 0.14)
	else:
		_play_base_anim(&"Idle_A", 0.16)


func _play_base_anim(anim_name: StringName, blend_sec: float = 0.14) -> void:
	if _anim_player == null or _current_base_anim == anim_name:
		return
	if _anim_player.has_animation(anim_name):
		_current_base_anim = anim_name
		_anim_player.play(anim_name, blend_sec)


func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO, attacker: Node = null) -> void:
	if _dead:
		return
	if is_invulnerable():
		HitFeedback.trigger_dodge_feedback(self, attacker)
		return
	_apply_hp_loss_and_knockback(amount, knockback, true)


func _apply_hp_loss_and_knockback(amount: float, knockback: Vector3, allow_flinch: bool) -> void:
	if _dead:
		return
	if amount > 0.0:
		current_hp = maxf(0.0, current_hp - amount)
		health_changed.emit(current_hp, max_hp)
	_knockback_vel = Vector3(knockback.x, 0.0, knockback.z)

	if current_hp <= 0.0:
		_dead = true
		_cancel_dodge_state()
		_stop_aiming()
		_combat.set_dead(true)
		_current_base_anim = &""
		_play_base_anim(&"Death_A", 0.08)
		phase_telemetry_changed.emit("Player Down - Auto Reviving...")
		get_tree().create_timer(2.2).timeout.connect(_revive)
	elif allow_flinch and not _combat.is_attacking() and not _is_aiming_held:
		_hit_flinch_timer = 0.28
		_current_base_anim = &""
		_play_base_anim(&"Hit_A", 0.05)


## Returns true only for parry-capable classes (Knight) actively holding shield guard and not mid-swing.
func can_melee_defend() -> bool:
	if _dead or not can_use_parry_and_shield():
		return false
	if not _is_aiming_held or not _is_melee_guarding:
		return false
	var prof: AttackProfile = get_active_profile()
	if prof == null or prof.attack_kind != AttackProfile.AttackKind.MELEE:
		return false
	if _combat != null and _combat.is_attacking():
		return false
	return true


func is_parry_window_active() -> bool:
	return can_melee_defend() and _parry_window_timer > 0.0


func get_guard_facing_direction() -> Vector3:
	if _is_aiming_held and _has_valid_aim_point and _last_aim_dir.length_squared() > 0.001:
		return Vector3(_last_aim_dir.x, 0.0, _last_aim_dir.z).normalized()
	var fwd: Vector3 = -global_transform.basis.z
	fwd.y = 0.0
	if fwd.length_squared() < 0.001:
		return Vector3.FORWARD
	return fwd.normalized()


## Checks whether an incoming threat direction (vector FROM Player TOWARD threat source) is inside ~150 deg front cone.
func is_within_guard_cone(incoming_from_dir: Vector3) -> bool:
	var flat: Vector3 = Vector3(incoming_from_dir.x, 0.0, incoming_from_dir.z)
	if flat.length_squared() < 0.0001:
		return true
	var guard_dir: Vector3 = get_guard_facing_direction()
	var cos_limit: float = cos(deg_to_rad(GUARD_CONE_HALF_ANGLE_DEG))
	return guard_dir.dot(flat.normalized()) >= cos_limit


func get_shield_world_position() -> Vector3:
	var guard_dir: Vector3 = get_guard_facing_direction()
	if _combat != null:
		return _combat.get_off_hand_world_position() + guard_dir * 0.14
	return global_position + Vector3(0.0, 1.05, 0.0) + guard_dir * 0.45


## Evaluates Parry / Projectile Deflect (0 DMG) vs Normal Guard (ShieldProfile chip damage)
## against incoming enemy projectiles (PHYSICAL for arrows, MAGIC for spells).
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
	if not can_melee_defend():
		return {"state": "none"}

	var incoming_from: Vector3 = Vector3(-proj_dir.x, 0.0, -proj_dir.z)
	if incoming_from.length_squared() < 0.0001:
		incoming_from = Vector3(proj_pos.x - global_position.x, 0.0, proj_pos.z - global_position.z)
	if not is_within_guard_cone(incoming_from):
		return {"state": "none"}

	var guard_dir: Vector3 = get_guard_facing_direction()
	var shield_pos: Vector3 = get_shield_world_position()

	if _parry_window_timer > 0.0:
		# Perfect Parry Deflect -> 0 damage, reflect back at original shooter (or cursor aim if shooter is dead)
		var deflect_dir: Vector3 = guard_dir
		if shooter != null and is_instance_valid(shooter) and shooter is Node3D:
			var shooter_dead: bool = shooter.has_method("is_dead") and bool(shooter.call("is_dead"))
			if not shooter_dead:
				var shooter_pos: Vector3 = (shooter as Node3D).global_position
				var to_shooter: Vector3 = Vector3(shooter_pos.x - shield_pos.x, 0.0, shooter_pos.z - shield_pos.z)
				if to_shooter.length_squared() > 0.001:
					deflect_dir = to_shooter.normalized()

		HitFeedback.trigger_parry(self, shield_pos, guard_dir)
		HitFeedback.spawn_floating_text("DEFLECT!", shield_pos + Vector3(0.0, 0.62, 0.0), HitFeedback.FloatingTextType.DEFLECT)
		phase_telemetry_changed.emit("PERFECT PARRY! Projectile Deflected (1.5x SPD / 2x DMG)")

		var spawn_y: float = clampf(shield_pos.y, global_position.y + 0.95, global_position.y + 1.25)
		var reflect_origin: Vector3 = Vector3(shield_pos.x, spawn_y, shield_pos.z) + deflect_dir * 0.28
		return {
			"state": "parry",
			"new_shooter": self,
			"new_faction": get_faction(),
			"deflect_dir": deflect_dir,
			"spawn_pos": reflect_origin,
		}

	# Normal Guard -> Destroy projectile at shield, apply data-driven Physical/Magic chip damage + damped knockback
	var shield: ShieldProfile = get_active_shield()
	if shield == null:
		return {"state": "none"}
	var chip_damage: float = shield.calculate_chip_damage(raw_damage, damage_type)
	var push_dir: Vector3 = Vector3(proj_dir.x, 0.0, proj_dir.z)
	if push_dir.length_squared() < 0.001:
		push_dir = -guard_dir
	else:
		push_dir = push_dir.normalized()
	_apply_hp_loss_and_knockback(chip_damage, push_dir * maxf(raw_knockback * shield.guard_knockback_mult, 1.4), false)
	HitFeedback.trigger_guard_block(self, shield_pos, guard_dir)
	HitFeedback.spawn_floating_text("BLOCKED", shield_pos + Vector3(0.0, 0.58, 0.0), HitFeedback.FloatingTextType.BLOCKED)
	HitFeedback.spawn_damage_number(chip_damage, global_position + Vector3(0.0, 1.15, 0.0), self, false)
	var dtype_str: String = "Magic" if damage_type == ShieldProfile.DamageType.MAGIC else "Physical"
	phase_telemetry_changed.emit("%s Guard (%s): -%d%% (%d Chip DMG)" % [
		shield.shield_name,
		dtype_str,
		roundi(shield.get_block_ratio(damage_type) * 100.0),
		roundi(chip_damage),
	])
	return {
		"state": "guard",
		"shield_pos": shield_pos,
		"damage_taken": chip_damage,
	}


## Evaluates Perfect Parry (0 DMG + Stagger) vs Normal Guard (ShieldProfile chip damage + shield skill hook)
## against incoming enemy melee swings.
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
	if not can_melee_defend():
		return {"state": "none"}

	var incoming_from: Vector3 = Vector3(attacker_origin.x - global_position.x, 0.0, attacker_origin.z - global_position.z)
	if incoming_from.length_squared() < 0.0001:
		incoming_from = Vector3(-attack_fwd.x, 0.0, -attack_fwd.z)
	if not is_within_guard_cone(incoming_from):
		return {"state": "none"}

	var guard_dir: Vector3 = get_guard_facing_direction()
	var shield_pos: Vector3 = get_shield_world_position()

	if _parry_window_timer > 0.0:
		# Perfect Parry -> 0 damage, cancel enemy swing, push back & Stagger enemy for 1.2s
		HitFeedback.trigger_parry(self, shield_pos, guard_dir)
		HitFeedback.spawn_floating_text("PARRY!", shield_pos + Vector3(0.0, 0.62, 0.0), HitFeedback.FloatingTextType.PARRY)
		if attacker != null and is_instance_valid(attacker) and attacker.has_method("on_parried"):
			attacker.call("on_parried", self, guard_dir)
		phase_telemetry_changed.emit("PERFECT PARRY! Skeleton Staggered (1.2s)")
		return {
			"state": "parry",
			"damage_taken": 0.0,
		}

	# Normal Guard -> Data-driven chip damage from ShieldProfile + modular shield skill hook (e.g. Thorns)
	var shield: ShieldProfile = get_active_shield()
	if shield == null:
		return {"state": "none"}
	var chip_damage: float = shield.calculate_chip_damage(raw_damage, damage_type)
	var light_kb: Vector3 = Vector3(raw_knockback_vec.x, 0.0, raw_knockback_vec.z) * shield.guard_knockback_mult
	_apply_hp_loss_and_knockback(chip_damage, light_kb, false)
	HitFeedback.trigger_guard_block(self, shield_pos, guard_dir)
	HitFeedback.spawn_floating_text("BLOCKED", shield_pos + Vector3(0.0, 0.58, 0.0), HitFeedback.FloatingTextType.BLOCKED)
	HitFeedback.spawn_damage_number(chip_damage, global_position + Vector3(0.0, 1.15, 0.0), self, false)

	_trigger_shield_melee_guard_skill(shield, raw_damage, attacker, guard_dir)

	phase_telemetry_changed.emit("%s Guard: -%d%% (%d Chip DMG)" % [
		shield.shield_name,
		roundi(shield.get_block_ratio(damage_type) * 100.0),
		roundi(chip_damage),
	])
	return {
		"state": "guard",
		"damage_taken": chip_damage,
	}


## Modular Shield Skill Hook executed on Normal Guard against melee attacks (e.g. &"thorns").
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
			if enemy.has_method("is_dead") and bool(enemy.call("is_dead")):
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
	if _dead or amount <= 0.0:
		return
	current_hp = minf(max_hp, current_hp + amount)
	health_changed.emit(current_hp, max_hp)
	if is_inside_tree():
		HitFeedback.flash_target_color(self, Color(0.32, 1.0, 0.56, 0.78), 0.14)
		HitFeedback.spawn_floating_text(
			"+%d HP" % roundi(amount),
			global_position + Vector3(0.0, 2.22, 0.0),
			HitFeedback.FloatingTextType.HEAL
		)


func revive_full() -> void:
	_revive()


func _revive() -> void:
	_dead = false
	_cancel_dodge_state()
	_dodge_cooldown_timer = 0.0
	_dodge_badge_timer = 0.0
	_sprint_exhausted_lock = false
	_stamina_regen_delay_timer = 0.0
	current_stamina = max_stamina
	_special_cooldown_timer = 0.0
	_special_badge_timer = 0.0
	current_hp = max_hp
	_combat.set_dead(false)
	_sync_equipment_from_inventory()
	_current_base_anim = &""
	_play_base_anim(&"Idle_A", 0.15)
	health_changed.emit(current_hp, max_hp)
	stamina_changed.emit(current_stamina, max_stamina)
	phase_telemetry_changed.emit("Ready")


func _on_attack_started(profile: AttackProfile) -> void:
	phase_telemetry_changed.emit("%s -> starting" % profile.profile_id)


func _on_phase_changed(profile: AttackProfile, phase: AttackPhase, idx: int) -> void:
	phase_telemetry_changed.emit(
		"%s | Phase %d: %s (%.2fs)" % [profile.profile_id, idx + 1, phase.phase_name, phase.duration]
	)


func _on_attack_finished(_profile: AttackProfile) -> void:
	if _is_aiming_held:
		if _is_melee_guarding and _parry_window_timer <= 0.0:
			_set_defense_state(&"guard")
			hud_badge_changed.emit("[GUARD]", Color(0.56, 0.82, 1.0))
		phase_telemetry_changed.emit(_format_aim_telemetry(get_active_profile()))
	else:
		_set_defense_state(&"none")
		phase_telemetry_changed.emit("Idle / Ready")
