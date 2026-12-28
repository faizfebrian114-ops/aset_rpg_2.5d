extends Node
## Global Inventory, Equipment & Gold Manager Singleton (Autoload: InventoryManager)
## Strictly typed for Godot 4.8.
## Manages:
##  - Player Gold (`gold`), 20-slot Backpack (`slots` of `{"item": ItemData, "qty": int}`)
##  - Player active `equipped_weapon` and `equipped_shield`
##  - Automatic stacking, full-bag rejection ("Backpack Penuh!"), potion healing for Player + Companions,
##    seamless class-switch weapon/shield alignment with `PartyManager`, and Knight [E] shield cycling.

signal inventory_changed
signal equipment_changed
signal gold_changed(new_gold: int)
signal loot_notified(message: String, color: Color)

const ITEM_IRON_SWORD: ItemData = preload("res://inventory/items/item_iron_sword.tres")
const ITEM_ROYAL_BLADE: ItemData = preload("res://inventory/items/item_royal_blade.tres")
const ITEM_BATTLE_AXE: ItemData = preload("res://inventory/items/item_battle_axe.tres")
const ITEM_BERSERKER_GREATAXE: ItemData = preload("res://inventory/items/item_berserker_greataxe.tres")
const ITEM_HUNTER_BOW: ItemData = preload("res://inventory/items/item_hunter_bow.tres")
const ITEM_ELVEN_BOW: ItemData = preload("res://inventory/items/item_elven_bow.tres")
const ITEM_ARCANE_STAFF: ItemData = preload("res://inventory/items/item_arcane_staff.tres")
const ITEM_ELDER_STAFF: ItemData = preload("res://inventory/items/item_elder_staff.tres")
const ITEM_IRON_DAGGER: ItemData = preload("res://inventory/items/item_iron_dagger.tres")
const ITEM_SHADOW_FANG: ItemData = preload("res://inventory/items/item_shadow_fang.tres")

const ITEM_SHIELD_ROUND: ItemData = preload("res://inventory/items/item_shield_round.tres")
const ITEM_SHIELD_BADGE: ItemData = preload("res://inventory/items/item_shield_badge.tres")
const ITEM_SHIELD_SPIKES: ItemData = preload("res://inventory/items/item_shield_spikes.tres")

const ITEM_HEALTH_POTION: ItemData = preload("res://inventory/items/item_health_potion.tres")
const ITEM_SKELETON_BONE: ItemData = preload("res://inventory/items/item_skeleton_bone.tres")
const ITEM_ANCIENT_RUBY: ItemData = preload("res://inventory/items/item_ancient_ruby.tres")

const KNIGHT_SHIELD_ITEMS: Array[ItemData] = [
	ITEM_SHIELD_ROUND,
	ITEM_SHIELD_BADGE,
	ITEM_SHIELD_SPIKES,
]

var gold: int = 0
var max_slots: int = 20
var slots: Array[Dictionary] = []
var equipped_weapon: ItemData = null
var equipped_shield: ItemData = null

var _items_by_id: Dictionary = {}
var _class_equipment_prefs: Dictionary = {}
var _suppress_class_sync: bool = false


func _ready() -> void:
	_ensure_item_catalog()
	reset_starter_loadout()
	PartyManager.player_class_changed.connect(_on_party_player_class_changed)


func set_class_sync_suppressed(suppressed: bool) -> void:
	_suppress_class_sync = suppressed


func _ensure_item_catalog() -> void:
	if not _items_by_id.is_empty():
		return
	var catalog: Array[ItemData] = [
		ITEM_IRON_SWORD,
		ITEM_ROYAL_BLADE,
		ITEM_BATTLE_AXE,
		ITEM_BERSERKER_GREATAXE,
		ITEM_HUNTER_BOW,
		ITEM_ELVEN_BOW,
		ITEM_ARCANE_STAFF,
		ITEM_ELDER_STAFF,
		ITEM_IRON_DAGGER,
		ITEM_SHADOW_FANG,
		ITEM_SHIELD_ROUND,
		ITEM_SHIELD_BADGE,
		ITEM_SHIELD_SPIKES,
		ITEM_HEALTH_POTION,
		ITEM_SKELETON_BONE,
		ITEM_ANCIENT_RUBY,
	]
	for item_res: ItemData in catalog:
		if item_res != null and item_res.item_id != &"":
			_items_by_id[item_res.item_id] = item_res


func get_item_by_id(target_id: StringName) -> ItemData:
	_ensure_item_catalog()
	return _items_by_id.get(target_id, null) as ItemData


func _record_active_class_equipment_pref() -> void:
	var cls: ClassProfile = PartyManager.player_class
	var cid_str: String = String(cls.class_id) if cls != null else "knight"
	var w_id: String = String(equipped_weapon.item_id) if equipped_weapon != null else ""
	var s_id: String = String(equipped_shield.item_id) if equipped_shield != null else ""
	_class_equipment_prefs[cid_str] = {
		"weapon_id": w_id,
		"shield_id": s_id,
	}


func _init_empty_slots() -> void:
	slots.clear()
	for _i: int in range(max_slots):
		slots.append({"item": null, "qty": 0})


func reset_starter_loadout() -> void:
	_ensure_item_catalog()
	gold = 0
	_class_equipment_prefs.clear()
	_init_empty_slots()

	var cls: ClassProfile = PartyManager.player_class
	var cid: StringName = cls.class_id if cls != null else &"knight"
	equipped_weapon = get_starter_weapon_for_class(cid)
	if cls == null or cls.can_parry:
		equipped_shield = ITEM_SHIELD_BADGE
	else:
		equipped_shield = null

	# Starter supplies: 2x Health Potion + alternate Knight shields for immediate testing
	_place_item_silent(ITEM_HEALTH_POTION, 2)
	_place_item_silent(ITEM_SHIELD_ROUND, 1)
	_place_item_silent(ITEM_SHIELD_SPIKES, 1)

	_record_active_class_equipment_pref()
	gold_changed.emit(gold)
	equipment_changed.emit()
	inventory_changed.emit()


func _place_item_silent(item: ItemData, qty: int) -> void:
	if item == null or qty <= 0:
		return
	add_item(item, qty, false)


func get_starter_weapon_for_class(cid: StringName) -> ItemData:
	match cid:
		&"barbarian":
			return ITEM_BATTLE_AXE
		&"ranger":
			return ITEM_HUNTER_BOW
		&"mage":
			return ITEM_ARCANE_STAFF
		&"rogue":
			return ITEM_IRON_DAGGER
		_:
			return ITEM_IRON_SWORD


func get_rare_weapon_for_class(cid: StringName) -> ItemData:
	match cid:
		&"barbarian":
			return ITEM_BERSERKER_GREATAXE
		&"ranger":
			return ITEM_ELVEN_BOW
		&"mage":
			return ITEM_ELDER_STAFF
		&"rogue":
			return ITEM_SHADOW_FANG
		_:
			return ITEM_ROYAL_BLADE


func is_starter_common_weapon(item: ItemData) -> bool:
	if item == null:
		return false
	return (
		item.item_id == &"iron_sword"
		or item.item_id == &"battle_axe"
		or item.item_id == &"hunter_bow"
		or item.item_id == &"arcane_staff"
		or item.item_id == &"iron_dagger"
	)


func get_used_slot_count() -> int:
	var used: int = 0
	for entry: Dictionary in slots:
		var slot_item: ItemData = entry.get("item", null) as ItemData
		var slot_qty: int = int(entry.get("qty", 0))
		if slot_item != null and slot_qty > 0:
			used += 1
	return used


func get_slot_item(slot_index: int) -> ItemData:
	if slot_index < 0 or slot_index >= slots.size():
		return null
	var entry: Dictionary = slots[slot_index]
	return entry.get("item", null) as ItemData


func get_slot_qty(slot_index: int) -> int:
	if slot_index < 0 or slot_index >= slots.size():
		return 0
	var entry: Dictionary = slots[slot_index]
	var slot_item: ItemData = entry.get("item", null) as ItemData
	if slot_item == null:
		return 0
	return int(entry.get("qty", 0))


func can_fit_item(item: ItemData, qty: int) -> bool:
	if item == null or qty <= 0:
		return false
	var stack_cap: int = maxi(1, item.max_stack)
	var available: int = 0
	for entry: Dictionary in slots:
		var slot_item: ItemData = entry.get("item", null) as ItemData
		var slot_qty: int = int(entry.get("qty", 0))
		if slot_item == null or slot_qty <= 0:
			available += stack_cap
		elif stack_cap > 1 and slot_item.item_id == item.item_id and slot_qty < stack_cap:
			available += (stack_cap - slot_qty)
		if available >= qty:
			return true
	return available >= qty


func add_item(item: ItemData, qty: int = 1, notify: bool = true) -> bool:
	if item == null or qty <= 0:
		return false
	if slots.size() != max_slots:
		_init_empty_slots()

	if not can_fit_item(item, qty):
		loot_notified.emit("Backpack Penuh!", Color(1.0, 0.42, 0.42))
		return false

	var stack_cap: int = maxi(1, item.max_stack)
	var remaining: int = qty

	# 1. Fill existing non-full stacks first
	if stack_cap > 1:
		for i: int in range(slots.size()):
			if remaining <= 0:
				break
			var entry: Dictionary = slots[i]
			var slot_item: ItemData = entry.get("item", null) as ItemData
			var slot_qty: int = int(entry.get("qty", 0))
			if slot_item != null and slot_item.item_id == item.item_id and slot_qty < stack_cap:
				var add_now: int = mini(remaining, stack_cap - slot_qty)
				slots[i] = {"item": slot_item, "qty": slot_qty + add_now}
				remaining -= add_now

	# 2. Place remaining quantity into empty slots
	for i: int in range(slots.size()):
		if remaining <= 0:
			break
		var entry: Dictionary = slots[i]
		var slot_item: ItemData = entry.get("item", null) as ItemData
		var slot_qty: int = int(entry.get("qty", 0))
		if slot_item == null or slot_qty <= 0:
			var add_now: int = mini(remaining, stack_cap)
			slots[i] = {"item": item, "qty": add_now}
			remaining -= add_now

	inventory_changed.emit()
	if notify:
		var msg: String = "+%d %s" % [qty, item.display_name] if qty > 1 else ("+1 %s" % item.display_name)
		loot_notified.emit(msg, item.get_rarity_color())
	return true


func remove_item_at(slot_index: int, qty: int = 1) -> bool:
	if slot_index < 0 or slot_index >= slots.size() or qty <= 0:
		return false
	var entry: Dictionary = slots[slot_index]
	var slot_item: ItemData = entry.get("item", null) as ItemData
	var slot_qty: int = int(entry.get("qty", 0))
	if slot_item == null or slot_qty <= 0:
		return false

	var next_qty: int = slot_qty - qty
	if next_qty <= 0:
		slots[slot_index] = {"item": null, "qty": 0}
	else:
		slots[slot_index] = {"item": slot_item, "qty": next_qty}
	inventory_changed.emit()
	return true


func add_gold(amount: int, notify: bool = true) -> void:
	if amount == 0:
		return
	gold = maxi(0, gold + amount)
	gold_changed.emit(gold)
	if notify and amount > 0:
		loot_notified.emit("+%d Gold" % amount, Color(1.0, 0.86, 0.32))


func spend_gold(amount: int, notify: bool = false) -> bool:
	if amount <= 0:
		return true
	if gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold)
	if notify:
		loot_notified.emit("-%d Gold" % amount, Color(1.0, 0.72, 0.36))
	return true


func notify_message(message: String, color: Color = Color(0.95, 0.92, 0.80)) -> void:
	if not message.is_empty():
		loot_notified.emit(message, color)


func buy_shop_item(item: ItemData, buy_price: int, qty: int = 1) -> bool:
	if item == null or qty <= 0 or buy_price < 0:
		return false
	var total_cost: int = buy_price * qty
	if gold < total_cost:
		loot_notified.emit("Gold tidak cukup! (Butuh %d Gold)" % total_cost, Color(1.0, 0.45, 0.42))
		return false
	if not can_fit_item(item, qty):
		loot_notified.emit("Backpack Penuh!", Color(1.0, 0.42, 0.42))
		return false
	if total_cost > 0 and not spend_gold(total_cost, false):
		return false
	add_item(item, qty, false)
	var msg: String = (
		"Dibeli: %dx %s (-%d Gold)" % [qty, item.display_name, total_cost]
		if qty > 1
		else "Dibeli: %s (-%d Gold)" % [item.display_name, total_cost]
	)
	loot_notified.emit(msg, item.get_rarity_color())
	return true


func sell_slot_item(slot_index: int, qty: int = 1) -> int:
	var item: ItemData = get_slot_item(slot_index)
	var cur_qty: int = get_slot_qty(slot_index)
	if item == null or cur_qty <= 0 or qty <= 0:
		return 0
	var sell_qty: int = mini(qty, cur_qty)
	var unit_val: int = maxi(1, item.gold_value)
	var earned: int = unit_val * sell_qty
	if not remove_item_at(slot_index, sell_qty):
		return 0
	add_gold(earned, false)
	var msg: String = (
		"Terjual: %dx %s (+%d Gold)" % [sell_qty, item.display_name, earned]
		if sell_qty > 1
		else "Terjual: %s (+%d Gold)" % [item.display_name, earned]
	)
	loot_notified.emit(msg, Color(1.0, 0.88, 0.34))
	return earned


func get_total_loot_sell_info() -> Dictionary:
	var total_items: int = 0
	var total_gold: int = 0
	for i: int in range(slots.size()):
		var slot_item: ItemData = get_slot_item(i)
		var slot_qty: int = get_slot_qty(i)
		if slot_item == null or slot_qty <= 0:
			continue
		if slot_item.item_type == ItemData.ItemType.LOOT:
			total_items += slot_qty
			total_gold += maxi(1, slot_item.gold_value) * slot_qty
	return {
		"count": total_items,
		"gold": total_gold,
	}


func sell_all_loot_items() -> int:
	var sold_items: int = 0
	var earned_gold: int = 0
	for i: int in range(slots.size()):
		var slot_item: ItemData = get_slot_item(i)
		var slot_qty: int = get_slot_qty(i)
		if slot_item == null or slot_qty <= 0:
			continue
		if slot_item.item_type == ItemData.ItemType.LOOT:
			sold_items += slot_qty
			earned_gold += maxi(1, slot_item.gold_value) * slot_qty
			slots[i] = {"item": null, "qty": 0}
	if sold_items <= 0:
		return 0
	inventory_changed.emit()
	add_gold(earned_gold, false)
	loot_notified.emit(
		"Semua Jarahan Terjual (%d item): +%d Gold!" % [sold_items, earned_gold],
		Color(1.0, 0.90, 0.32)
	)
	return earned_gold


func use_or_equip_slot(slot_index: int) -> bool:
	var item: ItemData = get_slot_item(slot_index)
	var qty: int = get_slot_qty(slot_index)
	if item == null or qty <= 0:
		return false

	var active_cls: ClassProfile = PartyManager.player_class
	var active_cid: StringName = active_cls.class_id if active_cls != null else &"knight"
	var cls_name: String = active_cls.display_name if active_cls != null else "Knight"

	match item.item_type:
		ItemData.ItemType.WEAPON:
			if not item.is_usable_by_class(active_cid):
				loot_notified.emit("%s khusus untuk %s!" % [item.display_name, item.get_allowed_classes_text()], Color(1.0, 0.45, 0.45))
				return false
			var prev_weapon: ItemData = equipped_weapon
			equipped_weapon = item
			if prev_weapon != null:
				slots[slot_index] = {"item": prev_weapon, "qty": 1}
			else:
				slots[slot_index] = {"item": null, "qty": 0}
			_record_active_class_equipment_pref()
			equipment_changed.emit()
			inventory_changed.emit()
			loot_notified.emit("Equipped: %s" % item.display_name, item.get_rarity_color())
			return true

		ItemData.ItemType.SHIELD:
			var can_shield: bool = (active_cls == null or active_cls.can_parry) and item.is_usable_by_class(active_cid)
			if not can_shield:
				loot_notified.emit("%s tidak dapat memakai Shield!" % cls_name, Color(1.0, 0.45, 0.45))
				return false
			var prev_shield: ItemData = equipped_shield
			equipped_shield = item
			if prev_shield != null:
				slots[slot_index] = {"item": prev_shield, "qty": 1}
			else:
				slots[slot_index] = {"item": null, "qty": 0}
			_record_active_class_equipment_pref()
			equipment_changed.emit()
			inventory_changed.emit()
			loot_notified.emit("Equipped: %s" % item.display_name, item.get_rarity_color())
			return true

		ItemData.ItemType.CONSUMABLE:
			return _consume_potion_at_slot(slot_index, item)

		_:
			return false


func _consume_potion_at_slot(slot_index: int, item: ItemData) -> bool:
	var tree: SceneTree = get_tree()
	if tree == null:
		return false

	var player_node: Node = tree.get_first_node_in_group("player")
	if player_node != null and player_node.has_method("is_dead") and bool(player_node.call("is_dead")):
		loot_notified.emit("Tidak dapat memakai item saat tumbang!", Color(1.0, 0.45, 0.45))
		return false

	var player_heal: float = maxf(0.0, item.heal_amount)
	var comp_heal: float = item.companion_heal_amount if item.companion_heal_amount > 0.0 else roundf(player_heal * 0.6)

	if player_node != null and is_instance_valid(player_node) and player_heal > 0.0:
		if player_node.has_method("heal"):
			player_node.call("heal", player_heal)

	if comp_heal > 0.0:
		for comp_node: Node in tree.get_nodes_in_group("companions"):
			if comp_node == null or not is_instance_valid(comp_node):
				continue
			if comp_node.has_method("is_dead") and bool(comp_node.call("is_dead")):
				continue
			if comp_node.has_method("heal"):
				comp_node.call("heal", comp_heal)

	remove_item_at(slot_index, 1)
	loot_notified.emit(
		"Used %s (+%d HP)" % [item.display_name, roundi(player_heal)],
		Color(0.38, 0.98, 0.58)
	)
	return true


## Cycles Knight's active shield via [E] key while keeping `equipped_shield` and Backpack slots synchronized.
func cycle_knight_shield(step: int = 1) -> ShieldProfile:
	var active_cls: ClassProfile = PartyManager.player_class
	if active_cls != null and not active_cls.can_parry:
		return null

	var current_idx: int = 1
	if equipped_shield != null:
		for i: int in range(KNIGHT_SHIELD_ITEMS.size()):
			if KNIGHT_SHIELD_ITEMS[i].item_id == equipped_shield.item_id:
				current_idx = i
				break

	var next_idx: int = posmod(current_idx + step, KNIGHT_SHIELD_ITEMS.size())
	var target_item: ItemData = KNIGHT_SHIELD_ITEMS[next_idx]

	# If target shield is sitting in a Backpack slot, swap it cleanly with current equipped_shield
	var found_slot: int = _find_first_slot_by_item_id(target_item.item_id)
	if found_slot >= 0:
		var prev_shield: ItemData = equipped_shield
		equipped_shield = target_item
		if prev_shield != null:
			slots[found_slot] = {"item": prev_shield, "qty": 1}
		else:
			slots[found_slot] = {"item": null, "qty": 0}
		inventory_changed.emit()
	else:
		equipped_shield = target_item

	_record_active_class_equipment_pref()
	equipment_changed.emit()
	return equipped_shield.shield_profile if equipped_shield != null else null


func _find_first_slot_by_item_id(target_id: StringName) -> int:
	for i: int in range(slots.size()):
		var slot_item: ItemData = get_slot_item(i)
		if slot_item != null and slot_item.item_id == target_id and get_slot_qty(i) > 0:
			return i
	return -1


func _find_best_weapon_slot_for_class(cid: StringName) -> int:
	var best_slot: int = -1
	var best_score: float = -9999.0
	for i: int in range(slots.size()):
		var slot_item: ItemData = get_slot_item(i)
		if slot_item == null or get_slot_qty(i) <= 0:
			continue
		if slot_item.item_type != ItemData.ItemType.WEAPON:
			continue
		if not slot_item.is_usable_by_class(cid):
			continue
		var score: float = slot_item.bonus_damage + (100.0 if slot_item.rarity == "Rare" else 0.0)
		if score > best_score:
			best_score = score
			best_slot = i
	return best_slot


func _find_first_shield_slot_for_class(cid: StringName) -> int:
	# Prefer Badge Shield as default when switching back to Knight if available
	var badge_slot: int = _find_first_slot_by_item_id(&"shield_badge")
	if badge_slot >= 0:
		return badge_slot
	for i: int in range(slots.size()):
		var slot_item: ItemData = get_slot_item(i)
		if slot_item == null or get_slot_qty(i) <= 0:
			continue
		if slot_item.item_type == ItemData.ItemType.SHIELD and slot_item.is_usable_by_class(cid):
			return i
	return -1


## Keeps `equipped_weapon` and `equipped_shield` neatly aligned when switching Player class in [G] Guild Menu.
func _on_party_player_class_changed(new_class: ClassProfile) -> void:
	if _suppress_class_sync or new_class == null:
		return
	var cid: StringName = new_class.class_id
	var cid_str: String = String(cid)
	var pref_weapon_id: StringName = &""
	var pref_shield_id: StringName = &""
	var raw_pref: Variant = _class_equipment_prefs.get(cid_str, null)
	if raw_pref is Dictionary:
		var pref_dict: Dictionary = raw_pref as Dictionary
		pref_weapon_id = StringName(String(pref_dict.get("weapon_id", "")))
		pref_shield_id = StringName(String(pref_dict.get("shield_id", "")))

	var inv_dirty: bool = false

	# 1. Align Weapon for the new class (never lose non-starter/Rare weapons!)
	if equipped_weapon == null or not equipped_weapon.is_usable_by_class(cid):
		var old_weapon: ItemData = equipped_weapon
		var target_slot: int = -1
		if pref_weapon_id != &"":
			var pref_slot: int = _find_first_slot_by_item_id(pref_weapon_id)
			if pref_slot >= 0:
				var pref_item: ItemData = get_slot_item(pref_slot)
				if pref_item != null and pref_item.item_type == ItemData.ItemType.WEAPON and pref_item.is_usable_by_class(cid):
					target_slot = pref_slot
		if target_slot < 0:
			target_slot = _find_best_weapon_slot_for_class(cid)
		if target_slot >= 0:
			var next_weapon: ItemData = get_slot_item(target_slot)
			equipped_weapon = next_weapon
			if old_weapon != null and not is_starter_common_weapon(old_weapon):
				slots[target_slot] = {"item": old_weapon, "qty": 1}
			else:
				slots[target_slot] = {"item": null, "qty": 0}
			inv_dirty = true
		else:
			if old_weapon != null and not is_starter_common_weapon(old_weapon):
				if can_fit_item(old_weapon, 1):
					add_item(old_weapon, 1, false)
					inv_dirty = true
			equipped_weapon = get_starter_weapon_for_class(cid)

	# 2. Align Shield for the new class
	if new_class.can_parry:
		if equipped_shield == null or not equipped_shield.is_usable_by_class(cid):
			var shield_slot: int = -1
			if pref_shield_id != &"":
				var pref_s_slot: int = _find_first_slot_by_item_id(pref_shield_id)
				if pref_s_slot >= 0:
					var pref_s_item: ItemData = get_slot_item(pref_s_slot)
					if pref_s_item != null and pref_s_item.item_type == ItemData.ItemType.SHIELD and pref_s_item.is_usable_by_class(cid):
						shield_slot = pref_s_slot
			if shield_slot < 0:
				shield_slot = _find_first_shield_slot_for_class(cid)
			if shield_slot >= 0:
				equipped_shield = get_slot_item(shield_slot)
				slots[shield_slot] = {"item": null, "qty": 0}
				inv_dirty = true
			else:
				equipped_shield = ITEM_SHIELD_BADGE
	else:
		if equipped_shield != null:
			# Preserve current Knight shield in Backpack if space is free and not already owned in bag
			if _find_first_slot_by_item_id(equipped_shield.item_id) < 0 and can_fit_item(equipped_shield, 1):
				add_item(equipped_shield, 1, false)
				inv_dirty = true
			equipped_shield = null

	_record_active_class_equipment_pref()
	if inv_dirty:
		inventory_changed.emit()
	equipment_changed.emit()


func serialize_state() -> Dictionary:
	_record_active_class_equipment_pref()
	var backpack_entries: Array[Dictionary] = []
	for i: int in range(slots.size()):
		var slot_item: ItemData = get_slot_item(i)
		var slot_qty: int = get_slot_qty(i)
		if slot_item != null and slot_qty > 0 and slot_item.item_id != &"":
			backpack_entries.append({
				"slot": i,
				"item_id": String(slot_item.item_id),
				"qty": slot_qty,
			})
	return {
		"gold": maxi(0, gold),
		"equipped_weapon_id": String(equipped_weapon.item_id) if equipped_weapon != null else "",
		"equipped_shield_id": String(equipped_shield.item_id) if equipped_shield != null else "",
		"class_equipment": _class_equipment_prefs.duplicate(true),
		"backpack": backpack_entries,
	}


func apply_saved_state(
	saved_gold: int,
	saved_backpack: Array[Dictionary],
	saved_weapon_id: StringName,
	saved_shield_id: StringName,
	saved_class_prefs: Dictionary,
	active_cls: ClassProfile
) -> void:
	_ensure_item_catalog()
	gold = maxi(0, saved_gold)
	_init_empty_slots()
	_class_equipment_prefs = saved_class_prefs.duplicate(true)

	var overflow_entries: Array[Dictionary] = []
	for entry: Dictionary in saved_backpack:
		var item_id_str: String = String(entry.get("item_id", ""))
		if item_id_str.is_empty():
			continue
		var item_res: ItemData = get_item_by_id(StringName(item_id_str))
		if item_res == null:
			continue
		var raw_qty: int = maxi(1, int(entry.get("qty", 1)))
		var target_slot: int = int(entry.get("slot", -1))
		var stack_cap: int = maxi(1, item_res.max_stack)
		if target_slot >= 0 and target_slot < max_slots and get_slot_item(target_slot) == null:
			var place_qty: int = mini(raw_qty, stack_cap)
			slots[target_slot] = {"item": item_res, "qty": place_qty}
			var leftover: int = raw_qty - place_qty
			if leftover > 0:
				overflow_entries.append({"item": item_res, "qty": leftover})
		else:
			overflow_entries.append({"item": item_res, "qty": raw_qty})

	for ov: Dictionary in overflow_entries:
		var ov_item: ItemData = ov.get("item", null) as ItemData
		var ov_qty: int = int(ov.get("qty", 0))
		if ov_item != null and ov_qty > 0:
			add_item(ov_item, ov_qty, false)

	var cid: StringName = active_cls.class_id if active_cls != null else &"knight"
	var w_item: ItemData = get_item_by_id(saved_weapon_id) if saved_weapon_id != &"" else null
	if w_item != null and w_item.item_type == ItemData.ItemType.WEAPON and w_item.is_usable_by_class(cid):
		equipped_weapon = w_item
	else:
		equipped_weapon = get_starter_weapon_for_class(cid)

	if active_cls == null or active_cls.can_parry:
		var s_item: ItemData = get_item_by_id(saved_shield_id) if saved_shield_id != &"" else null
		if s_item != null and s_item.item_type == ItemData.ItemType.SHIELD and s_item.is_usable_by_class(cid):
			equipped_shield = s_item
		else:
			equipped_shield = ITEM_SHIELD_BADGE
	else:
		equipped_shield = null

	_record_active_class_equipment_pref()
	gold_changed.emit(gold)
	inventory_changed.emit()
	equipment_changed.emit()
