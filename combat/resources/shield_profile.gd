class_name ShieldProfile
extends Resource
## Data-driven Shield Resource for KayKit Rig_Medium (`handslot.l`).
## Defines Physical vs Magic block absorption ratios (chip damage on Normal Guard),
## Perfect Parry window & cooldown, knockback dampening, visual .gltf mesh,
## and modular passive/active skill hooks (e.g. &"thorns", &"mana_guard", &"wide_parry").

enum DamageType {
	PHYSICAL,
	MAGIC,
}

@export var shield_name: String = "Badge Shield"
@export_file("*.gltf", "*.glb", "*.tscn") var mesh_path: String = ""

@export_group("Attachment Transform (handslot.l)")
## Local offset under `handslot.l` along the shield's front normal (+Z) so the fist stays behind the shield plate.
@export var attach_position: Vector3 = Vector3(0.0, 0.0, 0.18)
## Local Euler rotation (degrees) under `handslot.l` so the back/handle (-Z) faces the fist and front (+Z) faces outward.
@export var attach_rotation_degrees: Vector3 = Vector3.ZERO

@export_group("Defense & Parry Stats")
## Fraction of incoming PHYSICAL (melee & arrow) damage absorbed on Normal Guard (0.65 = 65% blocked, 35% chip).
@export_range(0.0, 0.99, 0.01) var physical_block_ratio: float = 0.65
## Fraction of incoming MAGIC (spell projectile) damage absorbed on Normal Guard (0.45 = 45% blocked, 55% chip).
@export_range(0.0, 0.99, 0.01) var magic_block_ratio: float = 0.45
## Duration of Perfect Parry / Deflect window (0 damage) when raising the shield.
@export_range(0.05, 0.60, 0.01) var parry_window: float = 0.22
## Cooldown after lowering guard before Perfect Parry window can trigger again.
@export_range(0.05, 1.50, 0.01) var parry_cooldown: float = 0.35
## Multiplier applied to knockback impulse when blocking in Normal Guard.
@export_range(0.0, 1.0, 0.05) var guard_knockback_mult: float = 0.35

@export_group("Modular Shield Skill")
## Skill identifier hook for future/passive shield perks (e.g. &"none", &"thorns", &"mana_guard", &"wide_parry").
@export var skill_id: StringName = &"none"
@export var skill_value: float = 0.0

var _cached_mesh_scene: PackedScene


func get_block_ratio(damage_type: DamageType) -> float:
	if damage_type == DamageType.MAGIC:
		return clampf(magic_block_ratio, 0.0, 0.99)
	return clampf(physical_block_ratio, 0.0, 0.99)


func calculate_chip_damage(incoming_damage: float, damage_type: DamageType) -> float:
	var block_ratio := get_block_ratio(damage_type)
	return float(maxi(1, roundi(incoming_damage * (1.0 - block_ratio))))


func get_mesh_scene() -> PackedScene:
	if _cached_mesh_scene != null:
		return _cached_mesh_scene
	if not mesh_path.is_empty() and ResourceLoader.exists(mesh_path):
		_cached_mesh_scene = load(mesh_path) as PackedScene
	return _cached_mesh_scene


func format_summary() -> String:
	var base := "%s (Phys %d%% | Mag %d%% | Parry %.2fs)" % [
		shield_name,
		roundi(physical_block_ratio * 100.0),
		roundi(magic_block_ratio * 100.0),
		parry_window,
	]
	if skill_id != &"" and skill_id != &"none":
		base += " [%s %d%%]" % [String(skill_id).capitalize(), roundi(skill_value * 100.0)]
	return base
