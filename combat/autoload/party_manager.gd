extends Node
## Global Party & Class Manager Singleton (Autoload: PartyManager)
## Manages:
##  - Active Single-Class loadout for Player (`player_class`, default `class_knight.tres`)
##  - Full 5-class guild roster: Knight, Barbarian, Ranger, Mage, Rogue
##  - Recruited AI Companions (`recruited_companions`, max 2 active in arena)
##  - Tactical Party Command Mode (`ATTACK` vs `FOLLOW`) toggled via [Q]

signal player_class_changed(new_class: ClassProfile)
signal companions_changed(companions: Array[ClassProfile])
signal unlocked_companions_changed(unlocked_ids: Array[StringName])
signal command_mode_changed(new_mode: int, mode_name: String)
signal tower_floor_cleared(floor_number: int, highest_floor: int)

enum CommandMode {
	ATTACK = 0,
	FOLLOW = 1,
}

const MAX_TOWER_FLOOR: int = 5
const MAX_COMPANIONS: int = 2

const CLASS_KNIGHT: ClassProfile = preload("res://combat/classes/class_knight.tres")
const CLASS_BARBARIAN: ClassProfile = preload("res://combat/classes/class_barbarian.tres")
const CLASS_RANGER: ClassProfile = preload("res://combat/classes/class_ranger.tres")
const CLASS_MAGE: ClassProfile = preload("res://combat/classes/class_mage.tres")
const CLASS_ROGUE: ClassProfile = preload("res://combat/classes/class_rogue.tres")

var player_class: ClassProfile = CLASS_KNIGHT
var recruited_companions: Array[ClassProfile] = []
var unlocked_companions: Array[StringName] = [&"knight"]
var command_mode: CommandMode = CommandMode.ATTACK
var pending_spawn_tag: StringName = &""
var next_spawn_point: StringName = &""
var highest_tower_floor: int = 0

var _all_classes: Array[ClassProfile] = []


func _ready() -> void:
	_all_classes = [
		CLASS_KNIGHT,
		CLASS_BARBARIAN,
		CLASS_RANGER,
		CLASS_MAGE,
		CLASS_ROGUE,
	]
	if player_class == null:
		player_class = CLASS_KNIGHT
	if not unlocked_companions.has(&"knight"):
		unlocked_companions.append(&"knight")


func get_all_classes() -> Array[ClassProfile]:
	if _all_classes.is_empty():
		_all_classes = [
			CLASS_KNIGHT,
			CLASS_BARBARIAN,
			CLASS_RANGER,
			CLASS_MAGE,
			CLASS_ROGUE,
		]
	return _all_classes


func get_class_by_id(cid: StringName) -> ClassProfile:
	for cls: ClassProfile in get_all_classes():
		if cls != null and cls.class_id == cid:
			return cls
	return CLASS_KNIGHT


func set_player_class(new_class: ClassProfile) -> void:
	if new_class == null or player_class == new_class:
		return
	player_class = new_class
	player_class_changed.emit(player_class)


func can_recruit() -> bool:
	return recruited_companions.size() < MAX_COMPANIONS


func is_companion_unlocked(cid: StringName) -> bool:
	return unlocked_companions.has(cid)


func unlock_companion(cid: StringName) -> bool:
	if cid == &"" or unlocked_companions.has(cid):
		return false
	unlocked_companions.append(cid)
	unlocked_companions_changed.emit(unlocked_companions)
	return true


func purchase_companion_unlock(profile: ClassProfile) -> bool:
	if profile == null:
		return false
	if is_companion_unlocked(profile.class_id):
		if can_recruit():
			return recruit_companion(profile)
		return true
	var cost: int = maxi(0, profile.recruit_cost)
	if InventoryManager.gold < cost:
		InventoryManager.notify_message(
			"Gold tidak cukup untuk merekrut %s! (Butuh %d Gold)" % [profile.display_name, cost],
			Color(1.0, 0.45, 0.42)
		)
		return false
	if cost > 0 and not InventoryManager.spend_gold(cost, false):
		return false
	unlock_companion(profile.class_id)
	var added_to_party: bool = false
	if can_recruit():
		added_to_party = recruit_companion(profile)
	if added_to_party:
		InventoryManager.notify_message(
			"Direkrut & Masuk Party: %s (-%d Gold)" % [profile.display_name, cost],
			Color(0.42, 0.98, 0.68)
		)
	else:
		InventoryManager.notify_message(
			"Companion Terbuka: %s (-%d Gold)" % [profile.display_name, cost],
			Color(0.42, 0.98, 0.68)
		)
	return true


func consume_pending_spawn_tag() -> StringName:
	var tag: StringName = pending_spawn_tag
	pending_spawn_tag = &""
	return tag


func consume_next_spawn_point(default_point: StringName = &"plaza") -> StringName:
	var point: StringName = next_spawn_point
	next_spawn_point = &""
	if point == &"" and pending_spawn_tag != &"":
		point = pending_spawn_tag
	pending_spawn_tag = &""
	if point == &"":
		return default_point
	return point


func get_recruited_count_for_class(cid: StringName) -> int:
	var count: int = 0
	for comp: ClassProfile in recruited_companions:
		if comp != null and comp.class_id == cid:
			count += 1
	return count


func recruit_companion(profile: ClassProfile) -> bool:
	if profile == null or not can_recruit():
		return false
	recruited_companions.append(profile)
	companions_changed.emit(recruited_companions)
	return true


func dismiss_companion_at(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= recruited_companions.size():
		return false
	recruited_companions.remove_at(slot_index)
	companions_changed.emit(recruited_companions)
	return true


func dismiss_companion_by_class(cid: StringName) -> bool:
	for i: int in range(recruited_companions.size() - 1, -1, -1):
		var comp: ClassProfile = recruited_companions[i]
		if comp != null and comp.class_id == cid:
			recruited_companions.remove_at(i)
			companions_changed.emit(recruited_companions)
			return true
	return false


func clear_companions() -> void:
	if recruited_companions.is_empty():
		return
	recruited_companions.clear()
	companions_changed.emit(recruited_companions)


func set_command_mode(new_mode: CommandMode) -> void:
	if command_mode == new_mode:
		return
	command_mode = new_mode
	command_mode_changed.emit(int(command_mode), get_command_mode_name())


func toggle_command_mode() -> CommandMode:
	var next_mode: CommandMode = CommandMode.FOLLOW if command_mode == CommandMode.ATTACK else CommandMode.ATTACK
	set_command_mode(next_mode)
	return command_mode


func is_attack_command() -> bool:
	return command_mode == CommandMode.ATTACK


func get_command_mode_name() -> String:
	return "ATTACK" if command_mode == CommandMode.ATTACK else "FOLLOW"


func record_tower_floor_clear(floor_number: int) -> bool:
	if floor_number <= 0 or floor_number > MAX_TOWER_FLOOR:
		return false
	var is_new_record: bool = floor_number > highest_tower_floor
	if is_new_record:
		highest_tower_floor = floor_number
	tower_floor_cleared.emit(floor_number, highest_tower_floor)
	return is_new_record


func is_valid_class_id(cid: StringName) -> bool:
	for cls: ClassProfile in get_all_classes():
		if cls != null and cls.class_id == cid:
			return true
	return false


func serialize_state() -> Dictionary:
	var unlocked_list: Array[String] = []
	for uid: StringName in unlocked_companions:
		if uid != &"":
			unlocked_list.append(String(uid))
	var recruited_list: Array[String] = []
	for comp: ClassProfile in recruited_companions:
		if comp != null:
			recruited_list.append(String(comp.class_id))
	var active_cid: String = String(player_class.class_id) if player_class != null else "knight"
	return {
		"player_class_id": active_cid,
		"unlocked_companions": unlocked_list,
		"recruited_companions": recruited_list,
		"command_mode": int(command_mode),
		"highest_tower_floor": clampi(highest_tower_floor, 0, MAX_TOWER_FLOOR),
	}


func reset_to_default_state() -> void:
	player_class = CLASS_KNIGHT
	unlocked_companions.clear()
	unlocked_companions.append(&"knight")
	recruited_companions.clear()
	command_mode = CommandMode.ATTACK
	highest_tower_floor = 0
	pending_spawn_tag = &""
	next_spawn_point = &""

	player_class_changed.emit(player_class)
	unlocked_companions_changed.emit(unlocked_companions)
	companions_changed.emit(recruited_companions)
	command_mode_changed.emit(int(command_mode), get_command_mode_name())


func apply_saved_state(
	saved_class_id: StringName,
	saved_unlocked_ids: Array[StringName],
	saved_recruited_ids: Array[StringName],
	saved_command_mode: int,
	saved_highest_floor: int
) -> void:
	player_class = get_class_by_id(saved_class_id) if is_valid_class_id(saved_class_id) else CLASS_KNIGHT

	unlocked_companions.clear()
	unlocked_companions.append(&"knight")
	for uid: StringName in saved_unlocked_ids:
		if is_valid_class_id(uid) and not unlocked_companions.has(uid):
			unlocked_companions.append(uid)

	recruited_companions.clear()
	for rid: StringName in saved_recruited_ids:
		if recruited_companions.size() >= MAX_COMPANIONS:
			break
		if not is_valid_class_id(rid):
			continue
		if not unlocked_companions.has(rid):
			unlocked_companions.append(rid)
		recruited_companions.append(get_class_by_id(rid))

	command_mode = (
		CommandMode.FOLLOW
		if saved_command_mode == int(CommandMode.FOLLOW)
		else CommandMode.ATTACK
	)
	highest_tower_floor = clampi(saved_highest_floor, 0, MAX_TOWER_FLOOR)

	player_class_changed.emit(player_class)
	unlocked_companions_changed.emit(unlocked_companions)
	companions_changed.emit(recruited_companions)
	command_mode_changed.emit(int(command_mode), get_command_mode_name())
