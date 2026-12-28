class_name AttackProfile
extends Resource
## Data/Resource-driven Procedural Attack Profile compatible with any KayKit Rig_Medium character
## (Player Adventurers as well as Skeleton enemies).

enum AttackKind {
	MELEE,
	RANGED,
	MAGIC,
}

@export var profile_id: StringName = &"melee_slash"
@export var display_name: String = "Melee Slash"
@export var attack_kind: AttackKind = AttackKind.MELEE

@export_group("Combat Stats")
@export var damage: float = 25.0
@export var knockback_force: float = 6.5
@export var cooldown: float = 0.40
@export var lunge_speed: float = 5.0

@export_group("Hit Feedback")
@export var hitstop_duration: float = 0.05
@export var camera_shake_intensity: float = 0.15
@export var camera_shake_duration: float = 0.14
@export var hit_spark_color: Color = Color(1.0, 0.86, 0.38, 1.0)

@export_group("Optional Weapon Loadout")
@export var main_hand_weapon: PackedScene
@export var main_hand_position: Vector3 = Vector3.ZERO
@export var main_hand_rotation_deg: Vector3 = Vector3.ZERO
@export var off_hand_weapon: PackedScene
@export var off_hand_position: Vector3 = Vector3.ZERO
@export var off_hand_rotation_deg: Vector3 = Vector3.ZERO

@export_group("Melee Slash & VFX")
@export var melee_range: float = 2.45
@export var melee_half_angle_deg: float = 72.0
@export var slash_vfx_scene: PackedScene
@export var slash_offset: Vector3 = Vector3(0.0, 1.08, 0.25)
@export var slash_tilt_deg: Vector3 = Vector3(0.0, 0.0, -24.0)
@export var slash_scale: Vector3 = Vector3(1.45, 1.45, 1.45)
@export var slash_color: Color = Color(0.95, 0.99, 1.0, 1.0)
@export var slash_edge_color: Color = Color(0.30, 0.82, 1.0, 1.0)

@export_group("Charge & Projectile")
@export var charge_vfx_scene: PackedScene
@export var charge_slot_bone: StringName = &"handslot.r"
@export var charge_local_offset: Vector3 = Vector3(0.0, 1.05, 0.0)
@export var projectile_scene: PackedScene
@export var projectile_model_scene: PackedScene
@export var projectile_spawn_bone: StringName = &"handslot.l"
@export var projectile_spawn_offset: Vector3 = Vector3(0.0, 0.05, 0.25)
@export var projectile_speed: float = 22.0
@export var projectile_color: Color = Color(0.42, 0.86, 1.0, 1.0)

@export_group("Procedural Phases")
## Ordered array of AttackPhase resources defining wind-up, active swing/shot/cast, and recovery.
@export var phases: Array = []
