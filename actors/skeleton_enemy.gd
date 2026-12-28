class_name SkeletonEnemy
extends CharacterBody3D
## Modular KayKit Skeleton Enemy (Rig_Medium) sharing the EXACT SAME ProceduralCombatComponent
## and AttackProfile resources as the Player!
## Supports 5 archetypes (strictly typed for Godot 4.8):
##  - 0: Skeleton Warrior (Melee Slash with Skeleton_Blade + Skeleton_Shield_Small_A)
##  - 1: Skeleton Rogue   (Ranged Bow or Skeleton_Crossbow firing arrow_bow.gltf + trail)
##  - 2: Skeleton Mage    (Magic Cast with charge VFX at handslot.r + necro orb)
##  - 3: Skeleton Minion  (Agile, fragile melee skirmisher using Skeleton_Minion.glb)
##  - 4: Skeleton Captain / Tower Gatekeeper / Boss (configurable model, weapons, scaling & 3 Boss skills)

signal died(enemy: SkeletonEnemy)
signal boss_health_changed(enemy: SkeletonEnemy, current_hp: float, max_hp: float)
signal boss_status_changed(enemy: SkeletonEnemy, status_text: String, status_color: Color)
signal boss_summon_minions_requested(boss: SkeletonEnemy, count: int)

enum Archetype {
	WARRIOR_MELEE = 0,
	ROGUE_RANGED = 1,
	MAGE_MAGIC = 2,
	MINION_MELEE = 3,
	CAPTAIN_BOSS = 4,
}

enum BossSkillState {
	NONE = 0,
	SLAM_TELEGRAPH = 1,
	CHARGE_TELEGRAPH = 2,
	CHARGE_DASH = 3,
}

const MODEL_WARRIOR: PackedScene = preload("res://KayKit_Skeletons_1.1_FREE/KayKit_Skeletons_1.1_FREE/characters/gltf/Skeleton_Warrior.glb")
const MODEL_ROGUE: PackedScene = preload("res://KayKit_Skeletons_1.1_FREE/KayKit_Skeletons_1.1_FREE/characters/gltf/Skeleton_Rogue.glb")
const MODEL_MAGE: PackedScene = preload("res://KayKit_Skeletons_1.1_FREE/KayKit_Skeletons_1.1_FREE/characters/gltf/Skeleton_Mage.glb")
const MODEL_MINION: PackedScene = preload("res://KayKit_Skeletons_1.1_FREE/KayKit_Skeletons_1.1_FREE/characters/gltf/Skeleton_Minion.glb")

const WEAPON_SKEL_BLADE: PackedScene = preload("res://KayKit_Skeletons_1.1_FREE/KayKit_Skeletons_1.1_FREE/assets/gltf/Skeleton_Blade.gltf")
const WEAPON_SKEL_SHIELD: PackedScene = preload("res://KayKit_Skeletons_1.1_FREE/KayKit_Skeletons_1.1_FREE/assets/gltf/Skeleton_Shield_Small_A.gltf")
const WEAPON_SKEL_AXE: PackedScene = preload("res://KayKit_Skeletons_1.1_FREE/KayKit_Skeletons_1.1_FREE/assets/gltf/Skeleton_Axe.gltf")
const WEAPON_SKEL_SHIELD_LARGE: PackedScene = preload("res://KayKit_Skeletons_1.1_FREE/KayKit_Skeletons_1.1_FREE/assets/gltf/Skeleton_Shield_Large_A.gltf")
const WEAPON_SKEL_SHIELD_LARGE_B: PackedScene = preload("res://KayKit_Skeletons_1.1_FREE/KayKit_Skeletons_1.1_FREE/assets/gltf/Skeleton_Shield_Large_B.gltf")
const WEAPON_SKEL_CROSSBOW: PackedScene = preload("res://KayKit_Skeletons_1.1_FREE/KayKit_Skeletons_1.1_FREE/assets/gltf/Skeleton_Crossbow.gltf")
const WEAPON_BOW: PackedScene = preload("res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Assets/gltf/bow_withString.gltf")
const WEAPON_SKEL_STAFF: PackedScene = preload("res://KayKit_Skeletons_1.1_FREE/KayKit_Skeletons_1.1_FREE/assets/gltf/Skeleton_Staff.gltf")

const BASE_MELEE_PROFILE: AttackProfile = preload("res://combat/profiles/melee_slash.tres")
const BASE_RANGED_PROFILE: AttackProfile = preload("res://combat/profiles/ranged_bow.tres")
const BASE_MAGIC_PROFILE: AttackProfile = preload("res://combat/profiles/magic_cast.tres")
const HIT_FLASH_SHADER: Shader = preload("res://combat/shaders/hit_flash.gdshader")

const STAGGER_DURATION: float = 1.2
const PARRY_PUSHBACK_SPEED: float = 6.2
const LOOT_DROP_CHANCE: float = 0.60

const BOSS_SLAM_TELEGRAPH_SEC: float = 0.85
const BOSS_CHARGE_TELEGRAPH_SEC: float = 0.75
const BOSS_CHARGE_DASH_SEC: float = 0.64
const BOSS_CHARGE_SPEED: float = 13.8
const BOSS_CHARGE_HIT_RADIUS: float = 1.28
const BOSS_WALL_STAGGER_SEC: float = 1.60
const BOSS_SKILL_BASE_COOLDOWN: float = 5.4

@export var archetype: Archetype = Archetype.WARRIOR_MELEE
@export var ai_enabled: bool = true
@export var aggro_radius: float = 11.0
@export var max_hp: float = 80.0
@export var move_speed: float = 3.1
@export var gravity: float = 20.0
@export var use_crossbow: bool = false
@export var dormant_aggro_locked: bool = false
@export var room_id: StringName = &""
@export var boss_display_name: String = "SKELETON CAPTAIN"
@export var hp_multiplier: float = 1.0
@export var damage_multiplier: float = 1.0
@export var custom_max_hp: float = 0.0
@export var custom_scale: float = 0.0
@export var boss_model_variant: StringName = &"warrior"
@export var boss_main_weapon: StringName = &"axe"
@export var boss_off_weapon: StringName = &"shield_large_a"
@export var boss_attack_kind: StringName = &"melee"
@export var warcry_summon_count: int = 2

var current_hp: float = 80.0
var _dead: bool = false
var _is_aggroed: bool = false
var _knockback_vel: Vector3 = Vector3.ZERO
var _combat_impulse: Vector3 = Vector3.ZERO
var _hit_flinch_timer: float = 0.0
var _stagger_timer: float = 0.0
var _stagger_elapsed: float = 0.0
var _ai_think_cooldown: float = 0.8
var _current_base_anim: StringName = &""

var _model_instance: Node3D = null
var _anim_player: AnimationPlayer = null
var _combat: ProceduralCombatComponent = null
var _nav_agent: NavigationAgent3D = null
var _attack_profile: AttackProfile = null
var _preferred_range: float = 2.0

var _hp_bar_root: Node3D = null
var _hp_fill_mesh: MeshInstance3D = null
var _hp_bar_half_span: float = 0.43
var _stagger_indicator_root: Node3D = null
var _stagger_overlay_mat: ShaderMaterial = null
var _stagger_meshes: Array[MeshInstance3D] = []
var _boss_aura_ring: MeshInstance3D = null
var _boss_enrage_ring: MeshInstance3D = null
var _effective_scale: float = 1.0

# Boss skill state machine
var _boss_skill_state: BossSkillState = BossSkillState.NONE
var _boss_skill_timer: float = 0.0
var _boss_skill_duration: float = 1.0
var _boss_skill_cooldown: float = 2.8
var _boss_cooldown_mult: float = 1.0
var _boss_next_skill_is_charge: bool = false
var _warcry_triggered: bool = false
var _boss_enraged: bool = false
var _charge_dir: Vector3 = Vector3.FORWARD
var _charge_hit_ids: Dictionary = {}
var _slam_radius: float = 3.45
var _active_telegraph_node: Node3D = null
var _telegraph_fill_node: Node3D = null


func _ready() -> void:
	add_to_group("damageable")
	add_to_group("enemies")
	current_hp = max_hp

	var is_boss: bool = (archetype == Archetype.CAPTAIN_BOSS)
	var sc: float = (custom_scale if custom_scale > 0.0 else 1.25) if is_boss else (custom_scale if custom_scale > 0.0 else 1.0)
	_effective_scale = sc

	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = (0.38 * sc) if is_boss else (0.34 if archetype == Archetype.MINION_MELEE else 0.38)
	cap.height = (1.46 * sc) if is_boss else 1.45
	col.shape = cap
	col.position = Vector3(0.0, cap.height * 0.5, 0.0)
	add_child(col)

	_nav_agent = NavigationAgent3D.new()
	_nav_agent.name = "NavigationAgent3D"
	_nav_agent.path_desired_distance = 0.55
	_nav_agent.target_desired_distance = 0.65
	_nav_agent.path_max_distance = 3.0
	_nav_agent.radius = (0.42 * sc) if is_boss else 0.44
	_nav_agent.height = (1.56 * sc) if is_boss else 1.60
	_nav_agent.avoidance_enabled = false
	add_child(_nav_agent)

	_setup_archetype_visuals_and_profile()
	_build_floating_hp_bar()
	_build_stagger_visuals()
	_play_base_anim(&"Idle_A")


func _exit_tree() -> void:
	_clear_telegraph_node()


func _setup_archetype_visuals_and_profile() -> void:
	var model_packed: PackedScene = MODEL_WARRIOR
	var model_scale: Vector3 = Vector3.ONE
	var safe_hp_mult: float = maxf(0.1, hp_multiplier)
	var safe_dmg_mult: float = maxf(0.1, damage_multiplier)

	match archetype:
		Archetype.WARRIOR_MELEE:
			model_packed = MODEL_WARRIOR
			_attack_profile = BASE_MELEE_PROFILE.duplicate(true) as AttackProfile
			_attack_profile.damage = 14.0 * safe_dmg_mult
			_attack_profile.cooldown = 1.45
			_attack_profile.lunge_speed = 4.0
			_attack_profile.slash_color = Color(1.0, 0.92, 0.82, 1.0)
			_attack_profile.slash_edge_color = Color(1.0, 0.34, 0.16, 1.0)
			_attack_profile.hit_spark_color = Color(1.0, 0.45, 0.2, 1.0)
			_preferred_range = 1.95
			max_hp = 90.0 * safe_hp_mult
			move_speed = 3.1
		Archetype.ROGUE_RANGED:
			model_packed = MODEL_ROGUE
			_attack_profile = BASE_RANGED_PROFILE.duplicate(true) as AttackProfile
			_attack_profile.damage = 12.0 * safe_dmg_mult
			_attack_profile.cooldown = 2.1
			_attack_profile.projectile_speed = 19.0
			_attack_profile.projectile_color = Color(0.55, 1.0, 0.42, 0.88)
			_attack_profile.hit_spark_color = Color(0.65, 1.0, 0.45, 1.0)
			_preferred_range = 6.8
			max_hp = 65.0 * safe_hp_mult
			move_speed = 3.25
		Archetype.MAGE_MAGIC:
			model_packed = MODEL_MAGE
			_attack_profile = BASE_MAGIC_PROFILE.duplicate(true) as AttackProfile
			_attack_profile.damage = 16.0 * safe_dmg_mult
			_attack_profile.cooldown = 2.4
			_attack_profile.projectile_speed = 14.0
			_attack_profile.projectile_color = Color(0.78, 0.32, 1.0, 1.0)
			_attack_profile.hit_spark_color = Color(0.82, 0.42, 1.0, 1.0)
			_preferred_range = 7.4
			max_hp = 70.0 * safe_hp_mult
			move_speed = 2.95
		Archetype.MINION_MELEE:
			model_packed = MODEL_MINION
			_attack_profile = BASE_MELEE_PROFILE.duplicate(true) as AttackProfile
			_attack_profile.damage = 10.0 * safe_dmg_mult
			_attack_profile.cooldown = 1.05
			_attack_profile.lunge_speed = 4.8
			_attack_profile.melee_range = 2.15
			_attack_profile.slash_scale = Vector3(1.15, 1.15, 1.15)
			_attack_profile.slash_color = Color(0.92, 0.96, 1.0, 1.0)
			_attack_profile.slash_edge_color = Color(0.55, 0.85, 1.0, 1.0)
			_attack_profile.hit_spark_color = Color(0.85, 0.92, 1.0, 1.0)
			_preferred_range = 1.75
			max_hp = 48.0 * safe_hp_mult
			move_speed = 4.25
		Archetype.CAPTAIN_BOSS:
			var sc: float = custom_scale if custom_scale > 0.0 else 1.25
			_effective_scale = sc
			model_scale = Vector3(sc, sc, sc)
			_slam_radius = 3.85 if sc >= 1.40 else 3.45

			match boss_model_variant:
				&"mage":
					model_packed = MODEL_MAGE
				&"rogue":
					model_packed = MODEL_ROGUE
				_:
					model_packed = MODEL_WARRIOR

			if boss_attack_kind == &"magic":
				_attack_profile = BASE_MAGIC_PROFILE.duplicate(true) as AttackProfile
				_attack_profile.damage = 21.0 * safe_dmg_mult
				_attack_profile.cooldown = 1.85
				_attack_profile.projectile_speed = 16.5
				_attack_profile.projectile_color = Color(0.36, 0.78, 1.0, 1.0)
				_attack_profile.hit_spark_color = Color(0.45, 0.88, 1.0, 1.0)
				_preferred_range = 6.6
			else:
				_attack_profile = BASE_MELEE_PROFILE.duplicate(true) as AttackProfile
				_attack_profile.damage = 22.0 * safe_dmg_mult
				_attack_profile.cooldown = 1.50
				_attack_profile.melee_range = 2.40 * sc
				_attack_profile.knockback_force = 9.5
				_attack_profile.lunge_speed = 4.6
				_attack_profile.slash_scale = Vector3(1.50 * sc, 1.50 * sc, 1.50 * sc)
				_attack_profile.slash_color = Color(1.0, 0.90, 0.56, 1.0)
				_attack_profile.slash_edge_color = Color(0.98, 0.24, 0.16, 1.0)
				_attack_profile.hit_spark_color = Color(1.0, 0.62, 0.20, 1.0)
				_preferred_range = 1.85 * sc

			max_hp = (custom_max_hp if custom_max_hp > 0.0 else (200.0 * safe_hp_mult))
			move_speed = 3.25 if boss_attack_kind != &"magic" else 2.95

	if archetype != Archetype.CAPTAIN_BOSS:
		if custom_max_hp > 0.0:
			max_hp = custom_max_hp
		if custom_scale > 0.0:
			model_scale = Vector3(custom_scale, custom_scale, custom_scale)
			_effective_scale = custom_scale

	current_hp = max_hp

	_model_instance = model_packed.instantiate() as Node3D
	_model_instance.rotation_degrees.y = 180.0
	_model_instance.scale = model_scale
	add_child(_model_instance)

	_anim_player = KayKitRigHelper.setup_rig_medium_animations(_model_instance)

	_combat = ProceduralCombatComponent.new()
	_combat.name = "ProceduralCombatComponent"
	_combat.character_body = self
	_combat.model_root = _model_instance
	_combat.faction = &"enemy"
	_combat.auto_equip_profile_weapons = false
	add_child(_combat)

	# Equip Skeleton-specific KayKit weapons into handslot.r and handslot.l
	match archetype:
		Archetype.WARRIOR_MELEE:
			_combat.equip_main_hand(WEAPON_SKEL_BLADE)
			_combat.equip_off_hand(WEAPON_SKEL_SHIELD)
		Archetype.ROGUE_RANGED:
			if use_crossbow:
				_combat.equip_off_hand(
					WEAPON_SKEL_CROSSBOW,
					Vector3(0.0, -102.0, -90.0),
					Vector3(0.06, 0.02, 0.04)
				)
			else:
				_combat.equip_off_hand(
					WEAPON_BOW,
					_attack_profile.off_hand_rotation_deg,
					_attack_profile.off_hand_position
				)
		Archetype.MAGE_MAGIC:
			_combat.equip_main_hand(WEAPON_SKEL_STAFF)
		Archetype.MINION_MELEE:
			var blade_node: Node3D = _combat.equip_main_hand(WEAPON_SKEL_BLADE)
			if blade_node != null:
				blade_node.scale = Vector3(0.82, 0.82, 0.82)
		Archetype.CAPTAIN_BOSS:
			match boss_main_weapon:
				&"blade":
					_combat.equip_main_hand(WEAPON_SKEL_BLADE)
				&"staff":
					_combat.equip_main_hand(WEAPON_SKEL_STAFF)
				&"none":
					_combat.equip_main_hand(null)
				_:
					_combat.equip_main_hand(WEAPON_SKEL_AXE)

			match boss_off_weapon:
				&"shield_large_b":
					_combat.equip_off_hand(WEAPON_SKEL_SHIELD_LARGE_B, Vector3.ZERO, Vector3(0.0, 0.0, 0.18))
				&"shield_small":
					_combat.equip_off_hand(WEAPON_SKEL_SHIELD, Vector3.ZERO, Vector3(0.0, 0.0, 0.14))
				&"none":
					_combat.equip_off_hand(null)
				_:
					_combat.equip_off_hand(WEAPON_SKEL_SHIELD_LARGE, Vector3.ZERO, Vector3(0.0, 0.0, 0.18))
			_build_boss_aura_ring()


func _build_boss_aura_ring() -> void:
	_boss_aura_ring = MeshInstance3D.new()
	_boss_aura_ring.name = "BossAuraRing"
	_boss_aura_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.68 * _effective_scale
	torus.outer_radius = 0.80 * _effective_scale
	torus.rings = 32
	torus.ring_segments = 6
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rmat.albedo_color = Color(0.95, 0.34, 0.24, 0.56)
	torus.material = rmat
	_boss_aura_ring.mesh = torus
	_boss_aura_ring.position = Vector3(0.0, 0.04, 0.0)
	_boss_aura_ring.scale = Vector3(1.0, 0.22, 1.0)
	_boss_aura_ring.add_to_group("combat_vfx")
	add_child(_boss_aura_ring)

	_boss_enrage_ring = MeshInstance3D.new()
	_boss_enrage_ring.name = "BossEnrageRing"
	_boss_enrage_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var e_torus: TorusMesh = TorusMesh.new()
	e_torus.inner_radius = 0.90 * _effective_scale
	e_torus.outer_radius = 1.05 * _effective_scale
	e_torus.rings = 32
	e_torus.ring_segments = 6
	var e_mat: StandardMaterial3D = StandardMaterial3D.new()
	e_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	e_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	e_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	e_mat.albedo_color = Color(1.30, 0.20, 0.92, 0.72)
	e_torus.material = e_mat
	_boss_enrage_ring.mesh = e_torus
	_boss_enrage_ring.position = Vector3(0.0, 0.06, 0.0)
	_boss_enrage_ring.scale = Vector3(1.0, 0.22, 1.0)
	_boss_enrage_ring.visible = false
	_boss_enrage_ring.add_to_group("combat_vfx")
	add_child(_boss_enrage_ring)


func _build_floating_hp_bar() -> void:
	var is_boss: bool = (archetype == Archetype.CAPTAIN_BOSS)
	var bar_w: float = 1.68 if is_boss else 0.92
	var bar_h: float = 0.16 if is_boss else 0.11
	var fill_w: float = 1.56 if is_boss else 0.86
	var fill_h: float = 0.10 if is_boss else 0.07
	_hp_bar_half_span = fill_w * 0.5

	_hp_bar_root = Node3D.new()
	_hp_bar_root.position = Vector3(0.0, (2.15 * _effective_scale) if is_boss else 2.05, 0.0)
	add_child(_hp_bar_root)

	if is_boss:
		var border: MeshInstance3D = MeshInstance3D.new()
		var border_quad: QuadMesh = QuadMesh.new()
		border_quad.size = Vector2(bar_w + 0.08, bar_h + 0.07)
		var border_mat: StandardMaterial3D = StandardMaterial3D.new()
		border_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		border_mat.albedo_color = Color(0.96, 0.74, 0.24, 0.95)
		border.mesh = border_quad
		border.material_override = border_mat
		border.position = Vector3(0.0, 0.0, -0.008)
		border.add_to_group("combat_vfx")
		_hp_bar_root.add_child(border)

		var title_lbl: Label3D = Label3D.new()
		title_lbl.text = boss_display_name
		title_lbl.position = Vector3(0.0, 0.24, 0.0)
		title_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		title_lbl.no_depth_test = true
		title_lbl.shaded = false
		title_lbl.pixel_size = 0.0040
		title_lbl.font_size = 36
		title_lbl.outline_size = 10
		title_lbl.modulate = Color(1.0, 0.84, 0.34, 1.0)
		title_lbl.outline_modulate = Color(0.10, 0.03, 0.02, 0.96)
		title_lbl.add_to_group("combat_vfx")
		_hp_bar_root.add_child(title_lbl)

	var bg: MeshInstance3D = MeshInstance3D.new()
	var bg_quad: QuadMesh = QuadMesh.new()
	bg_quad.size = Vector2(bar_w, bar_h)
	var bg_mat: StandardMaterial3D = StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.albedo_color = Color(0.08, 0.08, 0.10, 0.92)
	bg.mesh = bg_quad
	bg.material_override = bg_mat
	bg.add_to_group("combat_vfx")
	_hp_bar_root.add_child(bg)

	_hp_fill_mesh = MeshInstance3D.new()
	var fill_quad: QuadMesh = QuadMesh.new()
	fill_quad.size = Vector2(fill_w, fill_h)
	var fill_mat: StandardMaterial3D = StandardMaterial3D.new()
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_mat.albedo_color = Color(0.98, 0.30, 0.18, 1.0) if is_boss else Color(0.92, 0.24, 0.26, 1.0)
	_hp_fill_mesh.mesh = fill_quad
	_hp_fill_mesh.material_override = fill_mat
	_hp_fill_mesh.position = Vector3(0.0, 0.0, 0.01)
	_hp_fill_mesh.add_to_group("combat_vfx")
	_hp_bar_root.add_child(_hp_fill_mesh)


func _update_hp_bar_visual() -> void:
	if _hp_fill_mesh == null:
		return
	var ratio: float = clampf(current_hp / maxf(max_hp, 1.0), 0.0, 1.0)
	_hp_fill_mesh.scale.x = maxf(ratio, 0.001)
	_hp_fill_mesh.position.x = -_hp_bar_half_span * (1.0 - ratio)
	_hp_bar_root.visible = not _dead


func get_faction() -> StringName:
	return &"enemy"


func is_dead() -> bool:
	return _dead


func is_boss_enemy() -> bool:
	return archetype == Archetype.CAPTAIN_BOSS


func is_enraged() -> bool:
	return _boss_enraged


func is_invulnerable() -> bool:
	return false


func is_attacking() -> bool:
	return (not _dead) and ((_combat != null and _combat.is_attacking()) or _boss_skill_state != BossSkillState.NONE)


func is_melee_archetype() -> bool:
	if archetype == Archetype.CAPTAIN_BOSS:
		return boss_attack_kind != &"magic"
	return archetype == Archetype.WARRIOR_MELEE or archetype == Archetype.MINION_MELEE


func is_staggered() -> bool:
	return not _dead and _stagger_timer > 0.0


func is_aggroed() -> bool:
	return not _dead and _is_aggroed


func alert_aggro() -> void:
	if not _dead:
		dormant_aggro_locked = false
		_is_aggroed = true


func _build_stagger_visuals() -> void:
	var is_boss: bool = (archetype == Archetype.CAPTAIN_BOSS)
	var stagger_y: float = (2.45 * _effective_scale) if is_boss else 2.34

	_stagger_indicator_root = Node3D.new()
	_stagger_indicator_root.name = "StaggerIndicator"
	_stagger_indicator_root.position = Vector3(0.0, stagger_y, 0.0)
	_stagger_indicator_root.visible = false
	add_child(_stagger_indicator_root)

	var halo_mi: MeshInstance3D = MeshInstance3D.new()
	halo_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = (0.28 * _effective_scale) if is_boss else 0.27
	torus.outer_radius = (0.33 * _effective_scale) if is_boss else 0.31
	torus.rings = 24
	torus.ring_segments = 6
	var halo_mat: StandardMaterial3D = StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	halo_mat.albedo_color = Color(1.0, 0.84, 0.22, 0.88)
	torus.material = halo_mat
	halo_mi.mesh = torus
	halo_mi.add_to_group("combat_vfx")
	_stagger_indicator_root.add_child(halo_mi)

	var star_mat: StandardMaterial3D = StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.albedo_color = Color(1.0, 0.94, 0.38, 1.0)
	var orbit_r: float = (0.31 * _effective_scale) if is_boss else 0.31
	for i: int in range(3):
		var ang: float = TAU * float(i) / 3.0
		var star_mi: MeshInstance3D = MeshInstance3D.new()
		star_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var diamond: BoxMesh = BoxMesh.new()
		diamond.size = Vector3(0.11, 0.11, 0.11)
		diamond.material = star_mat
		star_mi.mesh = diamond
		star_mi.position = Vector3(cos(ang) * orbit_r, 0.04, sin(ang) * orbit_r)
		star_mi.rotation_degrees = Vector3(45.0, rad_to_deg(-ang), 45.0)
		star_mi.add_to_group("combat_vfx")
		_stagger_indicator_root.add_child(star_mi)

	_stagger_overlay_mat = ShaderMaterial.new()
	_stagger_overlay_mat.shader = HIT_FLASH_SHADER
	_stagger_overlay_mat.set_shader_parameter("flash_color", Color(1.0, 0.78, 0.20, 1.0))
	_stagger_overlay_mat.set_shader_parameter("intensity", 0.24)

	_stagger_meshes.clear()
	_collect_body_meshes(_model_instance, _stagger_meshes)


func _collect_body_meshes(node: Node, out_list: Array[MeshInstance3D]) -> void:
	if node == null or node.is_in_group("combat_vfx"):
		return
	if node is MeshInstance3D:
		out_list.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect_body_meshes(child, out_list)


func apply_stagger(
	duration: float = STAGGER_DURATION,
	push_velocity: Vector3 = Vector3.ZERO,
	show_stagger_callout: bool = true
) -> void:
	if _dead or duration <= 0.0:
		return

	dormant_aggro_locked = false
	_cancel_boss_skill()
	_activate_aggro_with_nearby_squad()
	if _combat != null:
		_combat.cancel_attack()
	_combat_impulse = Vector3.ZERO

	if push_velocity.length_squared() > 0.0001:
		_knockback_vel = Vector3(push_velocity.x, 0.0, push_velocity.z)

	_stagger_timer = maxf(_stagger_timer, duration)
	_stagger_elapsed = 0.0
	_ai_think_cooldown = maxf(_ai_think_cooldown, _stagger_timer + 0.30)

	_current_base_anim = &""
	_play_base_anim(&"Hit_A", 0.03)
	HitFeedback.flash_target_color(self, Color(1.0, 0.88, 0.30, 0.92), 0.14)
	if show_stagger_callout:
		var callout_y: float = (2.48 * _effective_scale) if is_boss_enemy() else 2.42
		HitFeedback.spawn_floating_text(
			"STAGGERED!",
			global_position + Vector3(0.0, callout_y, 0.0),
			HitFeedback.FloatingTextType.STAGGERED
		)

	if _stagger_indicator_root != null:
		_stagger_indicator_root.visible = true


func on_parried(parrier: Node3D = null, fallback_push_dir: Vector3 = Vector3.BACK) -> void:
	if _dead:
		return

	var push_dir: Vector3 = Vector3(fallback_push_dir.x, 0.0, fallback_push_dir.z)
	if parrier != null and is_instance_valid(parrier):
		var away: Vector3 = global_position - parrier.global_position
		away.y = 0.0
		if away.length_squared() > 0.001:
			push_dir = away.normalized()
	if push_dir.length_squared() < 0.001:
		push_dir = global_transform.basis.z
		push_dir.y = 0.0
	apply_stagger(STAGGER_DURATION, push_dir.normalized() * PARRY_PUSHBACK_SPEED, true)


func _update_stagger_state(delta: float) -> void:
	if _stagger_timer <= 0.0:
		return
	_stagger_timer = maxf(0.0, _stagger_timer - delta)
	_stagger_elapsed += delta

	if _stagger_timer > 0.0:
		if _stagger_indicator_root != null:
			var base_y: float = (2.45 * _effective_scale) if is_boss_enemy() else 2.34
			_stagger_indicator_root.visible = true
			_stagger_indicator_root.rotate_y(delta * 6.5)
			_stagger_indicator_root.position.y = base_y + 0.045 * sin(_stagger_elapsed * 11.0)
		if _model_instance != null:
			_model_instance.rotation_degrees.z = sin(_stagger_elapsed * 15.0) * 3.5
		if _stagger_overlay_mat != null:
			var pulse: float = 0.14 + 0.14 * (0.5 + 0.5 * sin(_stagger_elapsed * 16.0))
			_stagger_overlay_mat.set_shader_parameter("intensity", pulse)
			for m: MeshInstance3D in _stagger_meshes:
				if is_instance_valid(m) and (m.material_overlay == null or m.material_overlay == _stagger_overlay_mat):
					m.material_overlay = _stagger_overlay_mat
	else:
		_clear_stagger_visuals()
		if is_boss_enemy() and not _dead:
			var recover_txt: String = "ENRAGE" if _boss_enraged else "READY"
			var recover_col: Color = Color(0.96, 0.42, 1.0) if _boss_enraged else Color(0.84, 0.88, 0.96)
			boss_status_changed.emit(self, recover_txt, recover_col)


func _clear_stagger_visuals() -> void:
	_stagger_timer = 0.0
	if _stagger_indicator_root != null:
		_stagger_indicator_root.visible = false
	if _model_instance != null:
		_model_instance.rotation_degrees.z = 0.0
	for m: MeshInstance3D in _stagger_meshes:
		if is_instance_valid(m) and m.material_overlay == _stagger_overlay_mat:
			m.material_overlay = null


func apply_combat_impulse(impulse: Vector3) -> void:
	_combat_impulse = impulse


func _physics_process(delta: float) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null and _hp_bar_root != null and _hp_bar_root.visible:
		_hp_bar_root.global_rotation = cam.global_rotation

	if _boss_aura_ring != null and _boss_aura_ring.visible:
		var pulse_speed: float = 0.011 if _boss_enraged else 0.005
		var pulse_s: float = 1.0 + (0.09 if _boss_enraged else 0.06) * sin(float(Time.get_ticks_msec()) * pulse_speed)
		_boss_aura_ring.scale = Vector3(pulse_s, 0.22, pulse_s)
	if _boss_enrage_ring != null and _boss_enrage_ring.visible:
		var epulse: float = 1.0 + 0.12 * cos(float(Time.get_ticks_msec()) * 0.010)
		_boss_enrage_ring.scale = Vector3(epulse, 0.22, epulse)

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = -0.1

	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, 22.0 * delta)
	_combat_impulse = _combat_impulse.move_toward(Vector3.ZERO, 24.0 * delta)

	if _dead:
		velocity.x = _knockback_vel.x
		velocity.z = _knockback_vel.z
		move_and_slide()
		return

	if _hit_flinch_timer > 0.0:
		_hit_flinch_timer = maxf(0.0, _hit_flinch_timer - delta)

	var was_staggered: bool = (_stagger_timer > 0.0)
	if was_staggered:
		_update_stagger_state(delta)

	if _ai_think_cooldown > 0.0:
		_ai_think_cooldown = maxf(0.0, _ai_think_cooldown - delta)
	if is_boss_enemy() and _is_aggroed and _boss_skill_state == BossSkillState.NONE and _boss_skill_cooldown > 0.0:
		_boss_skill_cooldown = maxf(0.0, _boss_skill_cooldown - delta)

	var move_vel: Vector3 = Vector3.ZERO
	if ai_enabled and _stagger_timer <= 0.0:
		if _boss_skill_state != BossSkillState.NONE:
			move_vel = _update_active_boss_skill(delta)
		else:
			move_vel = _compute_ai_behavior(delta)

	var was_charging: bool = (_boss_skill_state == BossSkillState.CHARGE_DASH)
	velocity.x = move_vel.x + _knockback_vel.x + _combat_impulse.x
	velocity.z = move_vel.z + _knockback_vel.z + _combat_impulse.z
	move_and_slide()

	# Check Shield Charge wall/pillar crash -> 1.6s Stagger (STUNNED!)
	if was_charging and _boss_skill_state == BossSkillState.CHARGE_DASH and is_on_wall():
		for i: int in range(get_slide_collision_count()):
			var col: KinematicCollision3D = get_slide_collision(i)
			if col == null:
				continue
			var n: Vector3 = col.get_normal()
			var flat_n: Vector3 = Vector3(n.x, 0.0, n.z)
			if flat_n.length_squared() > 0.01 and flat_n.normalized().dot(_charge_dir) < -0.35:
				_handle_charge_wall_crash()
				break

	if _stagger_timer <= 0.0 and _hit_flinch_timer <= 0.0:
		if _boss_skill_state == BossSkillState.CHARGE_DASH:
			if _anim_player != null and _anim_player.has_animation(&"Running_A"):
				_play_base_anim(&"Running_A", 0.08)
			else:
				_play_base_anim(&"Walking_A", 0.10)
		elif _boss_skill_state != BossSkillState.NONE:
			_play_base_anim(&"Idle_A", 0.12)
		elif move_vel.length_squared() > 0.15:
			if archetype == Archetype.MINION_MELEE and _anim_player != null and _anim_player.has_animation(&"Running_A"):
				_play_base_anim(&"Running_A", 0.14)
			else:
				_play_base_anim(&"Walking_A", 0.16)
		else:
			_play_base_anim(&"Idle_A", 0.16)


func _compute_ai_behavior(delta: float) -> Vector3:
	if dormant_aggro_locked:
		_is_aggroed = false
		return Vector3.ZERO

	var target: Node3D = _find_nearest_player_faction_target()
	if target == null:
		_is_aggroed = false
		return Vector3.ZERO

	var to_target: Vector3 = target.global_position - global_position
	to_target.y = 0.0
	var dist: float = to_target.length()
	if dist < 0.01:
		return Vector3.ZERO

	var effective_aggro: float = maxf(aggro_radius, 0.5)
	var leash_dist: float = maxf(effective_aggro * 1.80, 19.0)
	if not _is_aggroed:
		if dist > effective_aggro:
			return Vector3.ZERO
		_activate_aggro_with_nearby_squad()
	elif dist > leash_dist:
		_is_aggroed = false
		return Vector3.ZERO

	var dir: Vector3 = to_target / dist
	var sep: Vector3 = _compute_enemy_separation(1.12)
	var is_melee: bool = is_melee_archetype()
	var has_los: bool = is_melee or _has_clear_shot_to(target)

	if _combat.is_attacking():
		return Vector3.ZERO

	# Boss / Gatekeeper telegraphed skills (Crimson Slam / Shield Charge)
	if is_boss_enemy() and _boss_skill_cooldown <= 0.0:
		if _try_start_boss_skill(target, dir, dist):
			return Vector3.ZERO

	var need_advance: bool = (dist > _preferred_range + 0.25) or (not has_los)
	if need_advance:
		var nav_dir: Vector3 = _compute_nav_direction(target.global_position)
		var move_vec: Vector3 = nav_dir * move_speed + sep * (move_speed * 0.55)
		if move_vec.length() > move_speed * 1.15:
			move_vec = move_vec.normalized() * (move_speed * 1.15)
		if move_vec.length_squared() > 0.04:
			var move_yaw: float = atan2(-move_vec.x, -move_vec.z)
			rotation.y = lerp_angle(rotation.y, move_yaw, 1.0 - exp(-11.0 * delta))
		else:
			var face_yaw: float = atan2(-dir.x, -dir.z)
			rotation.y = lerp_angle(rotation.y, face_yaw, 1.0 - exp(-10.0 * delta))
		return move_vec
	elif not is_melee and dist < _preferred_range * 0.48:
		var desired_yaw: float = atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, desired_yaw, 1.0 - exp(-10.0 * delta))
		var retreat_dir: Vector3 = _steer_around_static_obstacles(-dir, 1.05)
		return retreat_dir * (move_speed * 0.68) + sep * (move_speed * 0.45)
	else:
		var aim_yaw: float = atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, aim_yaw, 1.0 - exp(-12.0 * delta))
		if _ai_think_cooldown <= 0.0 and _combat.can_execute(_attack_profile):
			rotation.y = aim_yaw
			_combat.execute_attack(_attack_profile, dir, target.global_position)
			_ai_think_cooldown = _attack_profile.cooldown + randf_range(0.25, 0.65)
		return sep * (move_speed * 0.40)


# =============================================================================
# BOSS / GATEKEEPER TELEGRAPHED SKILLS
# =============================================================================
func _try_start_boss_skill(_target: Node3D, dir: Vector3, dist: float) -> bool:
	if _boss_skill_state != BossSkillState.NONE:
		return false
	if dist > 9.6:
		return false

	var choose_charge: bool = _boss_next_skill_is_charge
	if dist > 4.9:
		choose_charge = true
	elif dist < 2.2:
		choose_charge = false

	_boss_next_skill_is_charge = not choose_charge
	_boss_skill_cooldown = BOSS_SKILL_BASE_COOLDOWN * _boss_cooldown_mult

	if choose_charge:
		_start_shield_charge_telegraph(dir)
	else:
		_start_crimson_slam_telegraph()
	return true


func _start_crimson_slam_telegraph() -> void:
	_clear_telegraph_node()
	_boss_skill_state = BossSkillState.SLAM_TELEGRAPH
	_boss_skill_duration = BOSS_SLAM_TELEGRAPH_SEC
	_boss_skill_timer = BOSS_SLAM_TELEGRAPH_SEC

	var root: Node3D = Node3D.new()
	root.name = "CrimsonSlamTelegraph"
	root.top_level = true
	root.add_to_group("combat_vfx")
	var tree_root: Node = get_tree().current_scene
	if tree_root != null:
		tree_root.add_child(root)
	else:
		add_child(root)
	root.global_position = Vector3(global_position.x, 0.045, global_position.z)

	var ring_mi: MeshInstance3D = MeshInstance3D.new()
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = _slam_radius - 0.14
	torus.outer_radius = _slam_radius
	torus.rings = 36
	torus.ring_segments = 6
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rmat.albedo_color = Color(1.65, 0.20, 0.12, 0.92)
	torus.material = rmat
	ring_mi.mesh = torus
	ring_mi.scale = Vector3(1.0, 0.25, 1.0)
	root.add_child(ring_mi)

	var fill_mi: MeshInstance3D = MeshInstance3D.new()
	fill_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = _slam_radius
	disc.bottom_radius = _slam_radius
	disc.height = 0.02
	disc.radial_segments = 32
	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fmat.albedo_color = Color(0.95, 0.14, 0.10, 0.30)
	disc.material = fmat
	fill_mi.mesh = disc
	fill_mi.scale = Vector3(0.12, 1.0, 0.12)
	root.add_child(fill_mi)

	_active_telegraph_node = root
	_telegraph_fill_node = fill_mi

	boss_status_changed.emit(self, "CRIMSON SLAM!", Color(1.0, 0.36, 0.28))
	HitFeedback.spawn_floating_text(
		"CRIMSON SLAM!",
		global_position + Vector3(0.0, 2.55 * _effective_scale, 0.0),
		HitFeedback.FloatingTextType.SMASH_CALLOUT
	)


func _start_shield_charge_telegraph(dir: Vector3) -> void:
	_clear_telegraph_node()
	_charge_dir = Vector3(dir.x, 0.0, dir.z)
	if _charge_dir.length_squared() < 0.001:
		_charge_dir = -global_transform.basis.z
		_charge_dir.y = 0.0
	_charge_dir = _charge_dir.normalized()
	rotation.y = atan2(-_charge_dir.x, -_charge_dir.z)

	_boss_skill_state = BossSkillState.CHARGE_TELEGRAPH
	_boss_skill_duration = BOSS_CHARGE_TELEGRAPH_SEC
	_boss_skill_timer = BOSS_CHARGE_TELEGRAPH_SEC

	var lane_len: float = 9.0
	var lane_w: float = 1.95

	var root: Node3D = Node3D.new()
	root.name = "ShieldChargeTelegraph"
	root.top_level = true
	root.add_to_group("combat_vfx")
	var tree_root: Node = get_tree().current_scene
	if tree_root != null:
		tree_root.add_child(root)
	else:
		add_child(root)
	var origin: Vector3 = Vector3(global_position.x, 0.045, global_position.z)
	root.global_position = origin
	root.look_at(origin + _charge_dir, Vector3.UP)

	var base_mi: MeshInstance3D = MeshInstance3D.new()
	base_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var base_q: QuadMesh = QuadMesh.new()
	base_q.size = Vector2(lane_w, lane_len)
	var bmat: StandardMaterial3D = StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bmat.albedo_color = Color(1.0, 0.16, 0.10, 0.24)
	base_q.material = bmat
	base_mi.mesh = base_q
	base_mi.position = Vector3(0.0, 0.0, -lane_len * 0.5)
	base_mi.rotation_degrees.x = -90.0
	root.add_child(base_mi)

	# Side bright borders
	var edge_mat: StandardMaterial3D = StandardMaterial3D.new()
	edge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	edge_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	edge_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	edge_mat.albedo_color = Color(1.75, 0.32, 0.14, 0.90)
	for side_s: float in [-1.0, 1.0]:
		var edge_mi: MeshInstance3D = MeshInstance3D.new()
		edge_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var e_box: BoxMesh = BoxMesh.new()
		e_box.size = Vector3(0.11, 0.02, lane_len)
		e_box.material = edge_mat
		edge_mi.mesh = e_box
		edge_mi.position = Vector3(side_s * (lane_w * 0.5), 0.01, -lane_len * 0.5)
		root.add_child(edge_mi)

	# Advancing fill pivot anchored at Boss position (Z=0) expanding toward -Z
	var fill_pivot: Node3D = Node3D.new()
	root.add_child(fill_pivot)
	var fill_mi: MeshInstance3D = MeshInstance3D.new()
	fill_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fill_q: QuadMesh = QuadMesh.new()
	fill_q.size = Vector2(lane_w - 0.18, lane_len)
	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	fmat.albedo_color = Color(1.30, 0.22, 0.10, 0.36)
	fill_q.material = fmat
	fill_mi.mesh = fill_q
	fill_mi.position = Vector3(0.0, 0.012, -lane_len * 0.5)
	fill_mi.rotation_degrees.x = -90.0
	fill_pivot.add_child(fill_mi)
	fill_pivot.scale = Vector3(1.0, 1.0, 0.08)

	_active_telegraph_node = root
	_telegraph_fill_node = fill_pivot

	boss_status_changed.emit(self, "SHIELD CHARGE!", Color(1.0, 0.56, 0.20))
	AudioManager.play_sfx(&"boss_roar", -2.5, 1.06, 1.15)
	HitFeedback.spawn_floating_text(
		"SHIELD CHARGE!",
		global_position + Vector3(0.0, 2.55 * _effective_scale, 0.0),
		HitFeedback.FloatingTextType.PARTY_ORDER_ATTACK
	)


func _update_active_boss_skill(delta: float) -> Vector3:
	_boss_skill_timer -= delta
	match _boss_skill_state:
		BossSkillState.SLAM_TELEGRAPH:
			var t_slam: float = clampf(1.0 - (_boss_skill_timer / maxf(_boss_skill_duration, 0.01)), 0.0, 1.0)
			if _telegraph_fill_node != null and is_instance_valid(_telegraph_fill_node):
				var sc_f: float = lerpf(0.12, 1.0, t_slam)
				_telegraph_fill_node.scale = Vector3(sc_f, 1.0, sc_f)
			if _boss_skill_timer <= 0.0:
				_execute_crimson_slam()
			return Vector3.ZERO

		BossSkillState.CHARGE_TELEGRAPH:
			var t_chg: float = clampf(1.0 - (_boss_skill_timer / maxf(_boss_skill_duration, 0.01)), 0.0, 1.0)
			if _telegraph_fill_node != null and is_instance_valid(_telegraph_fill_node):
				_telegraph_fill_node.scale = Vector3(1.0, 1.0, lerpf(0.08, 1.0, t_chg))
			if _boss_skill_timer <= 0.0:
				_clear_telegraph_node()
				_charge_hit_ids.clear()
				_boss_skill_state = BossSkillState.CHARGE_DASH
				_boss_skill_timer = BOSS_CHARGE_DASH_SEC
			return Vector3.ZERO

		BossSkillState.CHARGE_DASH:
			rotation.y = atan2(-_charge_dir.x, -_charge_dir.z)
			_evaluate_charge_hits()
			if _boss_skill_timer <= 0.0:
				_cancel_boss_skill()
				if is_boss_enemy() and not _dead:
					boss_status_changed.emit(
						self,
						"ENRAGE" if _boss_enraged else "READY",
						Color(0.96, 0.42, 1.0) if _boss_enraged else Color(0.84, 0.88, 0.96)
					)
				return Vector3.ZERO
			return _charge_dir * BOSS_CHARGE_SPEED

	return Vector3.ZERO


func _execute_crimson_slam() -> void:
	_clear_telegraph_node()
	_boss_skill_state = BossSkillState.NONE
	if _combat != null:
		_combat.play_procedural_special_ability(&"heavy_cleave")

	_spawn_shockwave_ring(global_position + Vector3(0.0, 0.12, 0.0), _slam_radius, Color(1.75, 0.24, 0.12, 0.92), 0.36)
	HitFeedback.request_camera_shake(0.28, 0.22)
	AudioManager.play_sfx(&"heavy_slash", 1.0, 0.82, 0.92)

	var base_dmg: float = roundf((_attack_profile.damage if _attack_profile != null else 22.0) * 1.40)
	for node: Node in get_tree().get_nodes_in_group("damageable"):
		if not (node is Node3D) or node == self or not is_instance_valid(node):
			continue
		if node.has_method("get_faction") and node.call("get_faction") == get_faction():
			continue
		if node.has_method("is_dead") and bool(node.call("is_dead")):
			continue
		var target: Node3D = node as Node3D
		var diff: Vector3 = target.global_position - global_position
		diff.y = 0.0
		var dist: float = diff.length()
		if dist > _slam_radius:
			continue

		if target.has_method("is_invulnerable") and bool(target.call("is_invulnerable")):
			HitFeedback.trigger_dodge_feedback(target, self)
			continue

		var kb_dir: Vector3 = (diff / dist) if dist > 0.05 else Vector3.BACK
		var final_dmg: float = roundf(base_dmg * (0.40 if target.is_in_group("companions") else 1.0))
		if target.has_method("take_damage"):
			target.call("take_damage", final_dmg, kb_dir * 10.2, self)
		HitFeedback.trigger_hit(target, target.global_position + Vector3(0.0, 0.95, 0.0), 0.05, 0.16, 0.16, Color(1.0, 0.30, 0.16))
		HitFeedback.spawn_damage_number(final_dmg, target.global_position + Vector3(0.0, 1.35, 0.0), target, false)

	boss_status_changed.emit(
		self,
		"ENRAGE" if _boss_enraged else "READY",
		Color(0.96, 0.42, 1.0) if _boss_enraged else Color(0.84, 0.88, 0.96)
	)


func _evaluate_charge_hits() -> void:
	var base_dmg: float = roundf((_attack_profile.damage if _attack_profile != null else 22.0) * 1.28)
	for node: Node in get_tree().get_nodes_in_group("damageable"):
		if not (node is Node3D) or node == self or not is_instance_valid(node):
			continue
		if node.has_method("get_faction") and node.call("get_faction") == get_faction():
			continue
		if node.has_method("is_dead") and bool(node.call("is_dead")):
			continue
		var target: Node3D = node as Node3D
		var tid: int = target.get_instance_id()
		if _charge_hit_ids.has(tid):
			continue
		var diff: Vector3 = target.global_position - global_position
		diff.y = 0.0
		if diff.length() > BOSS_CHARGE_HIT_RADIUS:
			continue

		if target.has_method("is_invulnerable") and bool(target.call("is_invulnerable")):
			_charge_hit_ids[tid] = true
			HitFeedback.trigger_dodge_feedback(target, self)
			continue

		# Knight Perfect Parry can stop the charge!
		if target.has_method("is_parry_window_active") and bool(target.call("is_parry_window_active")):
			var incoming_from: Vector3 = (global_position - target.global_position)
			incoming_from.y = 0.0
			if not target.has_method("is_within_guard_cone") or bool(target.call("is_within_guard_cone", incoming_from)):
				_charge_hit_ids[tid] = true
				var s_pos: Vector3 = target.global_position + Vector3(0.0, 1.05, 0.0)
				if target.has_method("get_shield_world_position"):
					s_pos = target.call("get_shield_world_position") as Vector3
				HitFeedback.trigger_parry(target, s_pos, -_charge_dir)
				HitFeedback.spawn_floating_text("PARRY!", s_pos + Vector3(0.0, 0.62, 0.0), HitFeedback.FloatingTextType.PARRY)
				_cancel_boss_skill()
				on_parried(target, -_charge_dir)
				return

		_charge_hit_ids[tid] = true
		var final_dmg: float = roundf(base_dmg * (0.45 if target.is_in_group("companions") else 1.0))
		if target.has_method("take_damage"):
			target.call("take_damage", final_dmg, _charge_dir * 11.5, self)
		HitFeedback.trigger_hit(target, target.global_position + Vector3(0.0, 0.95, 0.0), 0.05, 0.20, 0.16, Color(1.0, 0.50, 0.18))
		HitFeedback.spawn_damage_number(final_dmg, target.global_position + Vector3(0.0, 1.35, 0.0), target, false)


func _handle_charge_wall_crash() -> void:
	var crash_dir: Vector3 = _charge_dir
	_cancel_boss_skill()
	HitFeedback.request_camera_shake(0.26, 0.22)
	HitFeedback.spawn_hit_spark(global_position + Vector3(0.0, 1.1, 0.0), Color(1.0, 0.85, 0.30))
	HitFeedback.spawn_floating_text(
		"STUNNED!",
		global_position + Vector3(0.0, 2.55 * _effective_scale, 0.0),
		HitFeedback.FloatingTextType.STAGGERED
	)
	boss_status_changed.emit(self, "STUNNED! (1.6s)", Color(1.0, 0.88, 0.30))
	apply_stagger(BOSS_WALL_STAGGER_SEC, -crash_dir * 5.0, false)


func _trigger_crypt_warcry() -> void:
	_warcry_triggered = true
	_boss_enraged = true
	_boss_cooldown_mult = 0.80
	if _attack_profile != null:
		_attack_profile.cooldown *= 0.80

	if _boss_aura_ring != null and _boss_aura_ring.mesh != null:
		var mat: StandardMaterial3D = _boss_aura_ring.mesh.surface_get_material(0) as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(1.45, 0.22, 0.88, 0.82)
	if _boss_enrage_ring != null:
		_boss_enrage_ring.visible = true

	_spawn_shockwave_ring(global_position + Vector3(0.0, 0.22, 0.0), 4.6, Color(1.45, 0.28, 1.0, 0.90), 0.45)
	HitFeedback.request_camera_shake(0.24, 0.24)
	AudioManager.play_sfx(&"boss_roar", 1.5, 0.95, 1.04)
	HitFeedback.spawn_floating_text(
		"CRYPT WARCRY!",
		global_position + Vector3(0.0, 2.75 * _effective_scale, 0.0),
		HitFeedback.FloatingTextType.SMOKE_CALLOUT
	)
	boss_status_changed.emit(self, "ENRAGE — CRYPT WARCRY!", Color(0.96, 0.42, 1.0))
	boss_summon_minions_requested.emit(self, warcry_summon_count)


func _spawn_shockwave_ring(world_pos: Vector3, target_radius: float, col: Color, dur: float) -> void:
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		return
	var ring_mi: MeshInstance3D = MeshInstance3D.new()
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.95
	torus.rings = 32
	torus.ring_segments = 6
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rmat.albedo_color = col
	torus.material = rmat
	ring_mi.mesh = torus
	ring_mi.add_to_group("combat_vfx")
	scene_root.add_child(ring_mi)
	ring_mi.global_position = world_pos
	ring_mi.scale = Vector3(0.35, 0.25, 0.35)

	var tw: Tween = ring_mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring_mi, "scale", Vector3(target_radius, 0.25, target_radius), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(rmat, "albedo_color:a", 0.0, dur)
	tw.chain().tween_callback(ring_mi.queue_free)


func _cancel_boss_skill() -> void:
	_boss_skill_state = BossSkillState.NONE
	_boss_skill_timer = 0.0
	_charge_hit_ids.clear()
	_clear_telegraph_node()


func _clear_telegraph_node() -> void:
	if _active_telegraph_node != null and is_instance_valid(_active_telegraph_node):
		_active_telegraph_node.queue_free()
	_active_telegraph_node = null
	_telegraph_fill_node = null


func _activate_aggro_with_nearby_squad() -> void:
	_is_aggroed = true
	var squad_alert_r2: float = 7.2 * 7.2
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if node == self or not (node is SkeletonEnemy) or not is_instance_valid(node):
			continue
		var ally_skel: SkeletonEnemy = node as SkeletonEnemy
		if ally_skel.is_dead() or ally_skel.dormant_aggro_locked:
			continue
		if room_id != &"" and ally_skel.room_id != &"" and ally_skel.room_id != room_id:
			continue
		var dx: float = ally_skel.global_position.x - global_position.x
		var dz: float = ally_skel.global_position.z - global_position.z
		if (dx * dx + dz * dz) <= squad_alert_r2:
			ally_skel.alert_aggro()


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
	var collider: Object = hit.get("collider", null) as Object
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
	var collider: Object = hit.get("collider", null) as Object
	if collider is Node3D and (collider as Node3D).is_in_group("damageable"):
		return true
	return false


func _compute_enemy_separation(radius: float) -> Vector3:
	var push: Vector3 = Vector3.ZERO
	for node: Node in get_tree().get_nodes_in_group("enemies"):
		if node == self or not (node is Node3D) or not is_instance_valid(node):
			continue
		if node.has_method("is_dead") and bool(node.call("is_dead")):
			continue
		var other: Node3D = node as Node3D
		var diff: Vector3 = global_position - other.global_position
		diff.y = 0.0
		var d: float = diff.length()
		if d < radius and d > 0.001:
			push += (diff / d) * ((radius - d) / radius)
	return push


func _find_nearest_player_faction_target() -> Node3D:
	var best: Node3D = null
	var best_d2: float = INF
	for node: Node in get_tree().get_nodes_in_group("damageable"):
		if not (node is Node3D) or node == self or not is_instance_valid(node):
			continue
		var is_player_side: bool = node.is_in_group("player") or (
			node.has_method("get_faction") and bool(node.call("get_faction") == &"player")
		)
		if not is_player_side:
			continue
		if node.has_method("is_dead") and bool(node.call("is_dead")):
			continue
		var candidate: Node3D = node as Node3D
		var dx: float = candidate.global_position.x - global_position.x
		var dz: float = candidate.global_position.z - global_position.z
		var d2: float = dx * dx + dz * dz
		if d2 < best_d2:
			best_d2 = d2
			best = candidate
	return best


func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO, _attacker: Node = null) -> void:
	if _dead or is_invulnerable():
		return
	dormant_aggro_locked = false
	_activate_aggro_with_nearby_squad()
	current_hp = maxf(0.0, current_hp - amount)
	_knockback_vel = Vector3(knockback.x, 0.0, knockback.z)
	_update_hp_bar_visual()

	if is_boss_enemy():
		boss_health_changed.emit(self, current_hp, max_hp)

	if current_hp <= 0.0:
		_dead = true
		_cancel_boss_skill()
		if _boss_aura_ring != null:
			_boss_aura_ring.visible = false
		if _boss_enrage_ring != null:
			_boss_enrage_ring.visible = false
		_clear_stagger_visuals()
		_combat.set_dead(true)
		_current_base_anim = &""
		_play_base_anim(&"Death_A", 0.06)
		set_collision_layer_value(1, false)
		_try_spawn_loot_drops()
		died.emit(self)
	else:
		if is_boss_enemy() and (not _warcry_triggered) and current_hp <= max_hp * 0.50:
			_trigger_crypt_warcry()
		if (not _combat.is_attacking()) and _boss_skill_state == BossSkillState.NONE:
			_hit_flinch_timer = 0.26
			_current_base_anim = &""
			_play_base_anim(&"Hit_A", 0.04)


func _try_spawn_loot_drops() -> void:
	if not is_inside_tree():
		return
	var is_boss: bool = is_boss_enemy()
	if not is_boss and randf() > LOOT_DROP_CHANCE:
		return
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		return

	var drop_count: int = 3 if is_boss else (2 if randf() < 0.45 else 1)
	var base_angle: float = randf() * TAU
	var spawn_origin: Vector3 = global_position + Vector3(0.0, 0.78, 0.0)
	var floor_y: float = maxf(0.02, global_position.y)

	for i: int in range(drop_count):
		var ang: float = base_angle + float(i) * (TAU / float(drop_count)) + randf_range(-0.35, 0.35)
		var dist: float = randf_range(0.55, 1.15) if is_boss else randf_range(0.48, 0.96)
		var land_pos: Vector3 = Vector3(
			global_position.x + cos(ang) * dist,
			floor_y,
			global_position.z + sin(ang) * dist
		)
		if is_boss:
			if i == 0:
				LootPickup.spawn_gold_drop(scene_root, spawn_origin, land_pos, randi_range(35, 55))
			elif i == 1:
				LootPickup.spawn_item_drop(scene_root, spawn_origin, land_pos, InventoryManager.ITEM_HEALTH_POTION, 1)
			else:
				LootPickup.spawn_item_drop(scene_root, spawn_origin, land_pos, InventoryManager.ITEM_SKELETON_BONE, 2)
		else:
			var roll: float = randf()
			if roll < 0.45:
				var gold_amt: int = randi_range(12, 25)
				LootPickup.spawn_gold_drop(scene_root, spawn_origin, land_pos, gold_amt)
			elif roll < 0.84:
				LootPickup.spawn_item_drop(scene_root, spawn_origin, land_pos, InventoryManager.ITEM_SKELETON_BONE, 1)
			else:
				LootPickup.spawn_item_drop(scene_root, spawn_origin, land_pos, InventoryManager.ITEM_HEALTH_POTION, 1)


func _play_base_anim(anim_name: StringName, blend_sec: float = 0.14) -> void:
	if _anim_player == null or _current_base_anim == anim_name:
		return
	if _anim_player.has_animation(anim_name):
		_current_base_anim = anim_name
		_anim_player.play(anim_name, blend_sec)
