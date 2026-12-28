class_name ItemData
extends Resource
## Modular RPG Item Resource (Godot 4.8, Strict Typing)
## Supports Equipment (Weapons & Shields), Consumables (Potions), and Loot / Valuables.

enum ItemType {
	WEAPON = 0,
	SHIELD = 1,
	CONSUMABLE = 2,
	LOOT = 3,
}

@export var item_id: StringName = &""
@export var display_name: String = ""
@export_enum("Weapon", "Shield", "Consumable", "Loot") var item_type: int = ItemType.LOOT
@export var allowed_classes: Array[StringName] = []
@export_multiline var description: String = ""
@export_enum("Common", "Uncommon", "Rare") var rarity: String = "Common"
@export var max_stack: int = 1
@export_file("*.svg", "*.png", "*.webp") var icon_path: String = ""

@export_group("Combat & Consumable Effects")
@export var attack_profile: AttackProfile
@export var shield_profile: ShieldProfile
@export var bonus_damage: float = 0.0
@export var heal_amount: float = 0.0
@export var companion_heal_amount: float = 30.0
@export var gold_value: int = 0

var _cached_icon: Texture2D


func get_icon() -> Texture2D:
	if _cached_icon != null:
		return _cached_icon
	if not icon_path.is_empty() and ResourceLoader.exists(icon_path):
		_cached_icon = load(icon_path) as Texture2D
	if _cached_icon == null and not icon_path.is_empty() and icon_path.ends_with(".svg") and FileAccess.file_exists(icon_path):
		var svg_text: String = FileAccess.get_file_as_string(icon_path)
		if not svg_text.is_empty():
			var img: Image = Image.new()
			if img.load_svg_from_string(svg_text) == OK:
				_cached_icon = ImageTexture.create_from_image(img)
	return _cached_icon


func is_equippable() -> bool:
	return item_type == ItemType.WEAPON or item_type == ItemType.SHIELD


func is_consumable() -> bool:
	return item_type == ItemType.CONSUMABLE


func is_usable_by_class(cid: StringName) -> bool:
	if allowed_classes.is_empty():
		return true
	return allowed_classes.has(cid)


func get_allowed_classes_text() -> String:
	if allowed_classes.is_empty():
		return "Semua Class"
	var names: PackedStringArray = PackedStringArray()
	for cid: StringName in allowed_classes:
		names.append(String(cid).capitalize())
	return ", ".join(names)


func get_type_label() -> String:
	match item_type:
		ItemType.WEAPON:
			return "Weapon"
		ItemType.SHIELD:
			return "Shield"
		ItemType.CONSUMABLE:
			return "Consumable"
		_:
			return "Loot"


func get_rarity_color() -> Color:
	match rarity:
		"Rare":
			return Color(1.0, 0.80, 0.24, 1.0)
		"Uncommon":
			return Color(0.32, 0.90, 0.54, 1.0)
		_:
			return Color(0.86, 0.89, 0.94, 0.95)


func get_rarity_bg_color() -> Color:
	match rarity:
		"Rare":
			return Color(0.20, 0.15, 0.05, 0.92)
		"Uncommon":
			return Color(0.06, 0.17, 0.11, 0.92)
		_:
			return Color(0.09, 0.11, 0.17, 0.90)


func format_stats_summary() -> String:
	match item_type:
		ItemType.WEAPON:
			var base_dmg: float = attack_profile.damage if attack_profile != null else 0.0
			var total_dmg: float = base_dmg + bonus_damage
			if bonus_damage > 0.0:
				return "ATK: %d (%d + %d Bonus)  |  Class: %s" % [
					roundi(total_dmg),
					roundi(base_dmg),
					roundi(bonus_damage),
					get_allowed_classes_text(),
				]
			return "ATK: %d  |  Class: %s" % [roundi(total_dmg), get_allowed_classes_text()]
		ItemType.SHIELD:
			if shield_profile != null:
				return "%s\nClass: %s" % [shield_profile.format_summary(), get_allowed_classes_text()]
			return "Shield  |  Class: %s" % get_allowed_classes_text()
		ItemType.CONSUMABLE:
			var comp_heal: float = companion_heal_amount if companion_heal_amount > 0.0 else roundf(heal_amount * 0.6)
			return "Pulihkan +%d HP Player & +%d HP Companion Aktif" % [
				roundi(heal_amount),
				roundi(comp_heal),
			]
		_:
			return "Barang Jarahan (Dapat disimpan & dijual ke Merchant)"
