class_name AttackPhase
extends Resource
## Single phase of a data-driven procedural attack (e.g. wind-up, swing, aim, recoil, charge, recovery).
## Uses Godot Tween non-linear easing curves for snappy combat feel.

@export var phase_name: StringName = &"phase"
@export_range(0.01, 3.0, 0.01) var duration: float = 0.10
@export var trans_type: Tween.TransitionType = Tween.TRANS_EXPO
@export var ease_type: Tween.EaseType = Tween.EASE_OUT

## Target upper-body override blend weight at the end of this phase (1.0 = full override, 0.0 = return to base animation).
@export_range(0.0, 1.0, 0.01) var blend_weight: float = 1.0

## Dictionary mapping Rig_Medium bone names (String) -> Vector3 Euler degrees relative to bone rest pose.
## Supported bones: spine, chest, upperarm.r, lowerarm.r, wrist.r, hand.r, upperarm.l, lowerarm.l, wrist.l, hand.l
@export var bone_rotations_deg: Dictionary = {}

@export_group("Phase Actions")
@export var spawn_slash_vfx: bool = false
@export var trigger_melee_hit: bool = false
@export var start_charge_vfx: bool = false
@export var stop_charge_vfx: bool = false
@export var fire_projectile: bool = false
@export var apply_lunge: bool = false
