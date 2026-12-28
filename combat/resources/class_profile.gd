class_name ClassProfile
extends Resource
## Data-driven RPG Class Resource for KayKit Rig_Medium characters (Player & Companion AI).
## Binds a specific 3D character `.glb`, base stats, primary `AttackProfile`, optional `ShieldProfile`,
## parry capability, crit bonus, special RMB ability, AI combat range, HUD icon, and guild recruitment cost.

@export var class_id: StringName = &"knight"
@export var display_name: String = "Knight"
@export_file("*.glb", "*.gltf", "*.tscn") var model_path: String = ""
@export_file("*.glb", "*.gltf", "*.tscn") var fallback_model_path: String = ""

@export_group("Base Stats")
@export var max_hp: float = 140.0
@export var move_speed: float = 4.6
@export var crit_chance_bonus: float = 0.0

@export_group("Stamina & Dodge / Roll")
@export var max_stamina: float = 100.0
@export var stamina_regen_rate: float = 28.0
@export var stamina_regen_delay: float = 0.65
@export var sprint_stamina_cost_per_sec: float = 16.0
@export var dodge_stamina_cost: float = 26.0
@export var dodge_speed: float = 11.5
@export var dodge_duration: float = 0.34
@export var dodge_iframe_duration: float = 0.26
@export var dodge_cooldown: float = 0.55

@export_group("Combat & Defense Loadout")
@export var attack_profile: AttackProfile
@export var default_shield: ShieldProfile
@export var can_parry: bool = false
@export var special_ability_id: StringName = &""
## Ideal combat engagement distance (meters) used by Companion AI.
@export var preferred_range: float = 2.0

@export_group("AI Defense Chances")
## Probability (0.0 - 1.0) that a parry-capable Companion AI executes a Perfect Parry / Deflect.
@export_range(0.0, 1.0, 0.01) var ai_parry_chance: float = 0.0
## Probability (0.0 - 1.0) that a parry-capable Companion AI executes a Normal Block if parry does not roll.
@export_range(0.0, 1.0, 0.01) var ai_block_chance: float = 0.0

@export_group("UI & Guild Recruitment")
@export_file("*.svg", "*.png", "*.webp") var hud_icon_path: String = ""
@export var recruit_cost: int = 100

var _cached_model_scene: PackedScene
var _cached_hud_icon: Texture2D


func get_model_scene() -> PackedScene:
	if _cached_model_scene != null:
		return _cached_model_scene
	if not model_path.is_empty() and ResourceLoader.exists(model_path):
		_cached_model_scene = load(model_path) as PackedScene
	if _cached_model_scene == null and not fallback_model_path.is_empty() and ResourceLoader.exists(fallback_model_path):
		_cached_model_scene = load(fallback_model_path) as PackedScene
	return _cached_model_scene


func get_hud_icon() -> Texture2D:
	if _cached_hud_icon != null:
		return _cached_hud_icon
	if not hud_icon_path.is_empty() and ResourceLoader.exists(hud_icon_path):
		_cached_hud_icon = load(hud_icon_path) as Texture2D
	if _cached_hud_icon == null and not hud_icon_path.is_empty() and hud_icon_path.ends_with(".svg") and FileAccess.file_exists(hud_icon_path):
		var svg_text: String = FileAccess.get_file_as_string(hud_icon_path)
		if not svg_text.is_empty():
			var img: Image = Image.new()
			if img.load_svg_from_string(svg_text) == OK:
				_cached_hud_icon = ImageTexture.create_from_image(img)
	return _cached_hud_icon


func is_melee_class() -> bool:
	if attack_profile == null:
		return true
	return attack_profile.attack_kind == AttackProfile.AttackKind.MELEE


func has_special_ability() -> bool:
	return special_ability_id != &"" and special_ability_id != &"none"
