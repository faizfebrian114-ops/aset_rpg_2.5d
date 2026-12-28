extends Node
## Global Save / Load Manager Singleton (Autoload: SaveManager)
## Strictly typed for Godot 4.8 (zero Variant `:=` inference).
## Persists versioned JSON to `user://savegame.json` with safe fallback validation.
## Handles:
##  - Economy & Inventory (`InventoryManager`): gold, backpack slots (item_id + qty + slot),
##    active equipped weapon/shield, and per-class equipment preferences
##  - Party & Progress (`PartyManager`): active player class, unlocked companions,
##    active party lineup, command mode, and highest_tower_floor
##  - Auto-save triggers: entering Oakvale Village, clearing a Tower floor, and closing
##    Shop/Guild overlays after party/inventory/gold changes
##  - Non-intrusive corner toast indicator ("Game Tersimpan") suppressed in diorama mode

signal game_saved(reason: String, saved_at: String)
signal game_loaded()
signal save_deleted()

const SAVE_FILE_PATH: String = "user://savegame.json"
const SAVE_FILE_NAME: String = "savegame.json"
const SAVE_VERSION: int = 1

const TEMP_PATH: String = "user://savegame.tmp"
const BACKUP_PATH: String = "user://savegame.bak"
var _is_saving: bool = false
var _load_failed: bool = false
var _inventory_dirty: bool = false
var _save_timer: Timer = Timer.new()
var _diorama_mode_active: bool = false
var _is_restoring_or_resetting: bool = false
var _watched_modals: Array[Dictionary] = []

var _toast_layer: CanvasLayer = null
var _toast_panel: PanelContainer = null
var _toast_label: Label = null
var _toast_tween: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_save_timer.one_shot = true
	_save_timer.ignore_time_scale = true
	add_child(_save_timer)
	_save_timer.timeout.connect(flush_inventory_save)
	_build_saved_toast_indicator()

	PartyManager.tower_floor_cleared.connect(_on_tower_floor_cleared)

	PartyManager.player_class_changed.connect(_on_party_class_mutated)
	PartyManager.companions_changed.connect(_on_party_companions_mutated)
	PartyManager.unlocked_companions_changed.connect(_on_party_unlocked_mutated)
	InventoryManager.gold_changed.connect(_on_inventory_gold_mutated)
	InventoryManager.inventory_changed.connect(_mark_open_modals_dirty)
	InventoryManager.equipment_changed.connect(_mark_open_modals_dirty)


func set_diorama_mode(active: bool) -> void:
	_diorama_mode_active = active
	if _diorama_mode_active:
		_hide_toast_immediately()


func is_diorama_mode() -> bool:
	return _diorama_mode_active


func has_save_file() -> bool:
	var data: Dictionary = _read_and_validate_save_data()
	return not data.is_empty()


func get_save_summary() -> Dictionary:
	var data: Dictionary = _read_and_validate_save_data()
	if data.is_empty():
		return {
			"has_save": false,
			"version": SAVE_VERSION,
			"saved_at": "",
			"class_id": "knight",
			"class_name": "Knight",
			"gold": 0,
			"highest_tower_floor": 0,
			"party_size": 0,
			"summary_text": "Belum ada data simpanan",
		}

	var party_data: Dictionary = data.get("party", {}) as Dictionary
	var inv_data: Dictionary = data.get("inventory", {}) as Dictionary
	var class_id_str: String = String(party_data.get("player_class_id", "knight"))
	var cls_profile: ClassProfile = PartyManager.get_class_by_id(StringName(class_id_str))
	var cls_name: String = cls_profile.display_name if cls_profile != null else "Knight"
	var gold_val: int = maxi(0, int(inv_data.get("gold", 0)))
	var highest_floor: int = clampi(int(party_data.get("highest_tower_floor", 0)), 0, PartyManager.MAX_TOWER_FLOOR)
	var raw_recruited: Variant = party_data.get("recruited_companions", [])
	var party_size: int = (raw_recruited as Array).size() if raw_recruited is Array else 0
	var saved_at_str: String = String(data.get("saved_at", ""))
	var version_val: int = int(data.get("version", SAVE_VERSION))

	return {
		"has_save": true,
		"version": version_val,
		"saved_at": saved_at_str,
		"class_id": class_id_str,
		"class_name": cls_name,
		"gold": gold_val,
		"highest_tower_floor": highest_floor,
		"party_size": party_size,
		"summary_text": "%s • %dG • Rekor Lt. %d" % [cls_name, gold_val, highest_floor],
	}


func mark_inventory_dirty() -> void:
	if _diorama_mode_active or _is_restoring_or_resetting:
		return
	_inventory_dirty = true
	_save_timer.start(0.4)


func flush_inventory_save() -> void:
	if _inventory_dirty and not _load_failed:
		save_game("auto")


func save_game(reason: String = "") -> bool:
	if _is_saving or _is_restoring_or_resetting or _diorama_mode_active:
		return false
	if _load_failed and reason != "manual":
		return false
	_is_saving = true
	var timestamp: String = Time.get_datetime_string_from_system(false, true)
	var payload: Dictionary = {
		"version": SAVE_VERSION,
		"saved_at": timestamp,
		"reason": reason,
		"party": PartyManager.serialize_state(),
		"inventory": InventoryManager.serialize_state(),
	}

	var success: bool = _commit_save(JSON.stringify(payload, "\t"))
	if success:
		_inventory_dirty = false
		_save_timer.stop()
		_show_saved_toast()
		AudioManager.play_sfx(&"save_chime", -2.5, 0.99, 1.02)
		game_saved.emit(reason, timestamp)
	else:
		push_warning("SaveManager: Gagal menyimpan data.")
	_is_saving = false
	return success


func _commit_save(json_text: String) -> bool:
	var file: FileAccess = FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		return false
	var written: bool = file.store_string(json_text)
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if not written or write_error != OK:
		return false
	if FileAccess.get_file_as_string(TEMP_PATH) != json_text or _read_and_validate_save_data(TEMP_PATH).is_empty():
		return false

	# Keep the primary in place until the atomic replacement succeeds.
	var had_save: bool = FileAccess.file_exists(SAVE_FILE_PATH)
	if had_save:
		var staged_backup: String = BACKUP_PATH + ".tmp"
		if DirAccess.copy_absolute(SAVE_FILE_PATH, staged_backup) != OK:
			return false
		if DirAccess.rename_absolute(staged_backup, BACKUP_PATH) != OK:
			return false
	if DirAccess.rename_absolute(TEMP_PATH, SAVE_FILE_PATH) == OK:
		return true
	if had_save and not FileAccess.file_exists(SAVE_FILE_PATH):
		if DirAccess.copy_absolute(BACKUP_PATH, SAVE_FILE_PATH) != OK:
			push_error("SaveManager: Restore gagal, backup tersedia di " + BACKUP_PATH)
	return false


func load_game() -> bool:
	var validated: Dictionary = _read_and_validate_save_data()
	_load_failed = validated.is_empty()
	if _load_failed:
		_save_timer.stop()
		push_warning("SaveManager: File save tidak ditemukan atau korup, batal memuat.")
		return false

	var party_data: Dictionary = validated.get("party", {}) as Dictionary
	var inv_data: Dictionary = validated.get("inventory", {}) as Dictionary

	var saved_class_id: StringName = StringName(String(party_data.get("player_class_id", "knight")))
	var saved_unlocked: Array[StringName] = []
	var raw_unlocked: Variant = party_data.get("unlocked_companions", [])
	if raw_unlocked is Array:
		for u_elem: Variant in (raw_unlocked as Array):
			if u_elem is String:
				saved_unlocked.append(StringName(u_elem as String))

	var saved_recruited: Array[StringName] = []
	var raw_recruited: Variant = party_data.get("recruited_companions", [])
	if raw_recruited is Array:
		for r_elem: Variant in (raw_recruited as Array):
			if r_elem is String:
				saved_recruited.append(StringName(r_elem as String))

	var saved_cmd_mode: int = int(party_data.get("command_mode", 0))
	var saved_highest_floor: int = clampi(int(party_data.get("highest_tower_floor", 0)), 0, PartyManager.MAX_TOWER_FLOOR)

	var saved_gold: int = maxi(0, int(inv_data.get("gold", 0)))
	var saved_weapon_id: StringName = StringName(String(inv_data.get("equipped_weapon_id", "")))
	var saved_shield_id: StringName = StringName(String(inv_data.get("equipped_shield_id", "")))
	var saved_class_prefs: Dictionary = {}
	var raw_prefs: Variant = inv_data.get("class_equipment", {})
	if raw_prefs is Dictionary:
		saved_class_prefs = (raw_prefs as Dictionary).duplicate(true)

	var saved_backpack: Array[Dictionary] = []
	var raw_backpack: Variant = inv_data.get("backpack", [])
	if raw_backpack is Array:
		for b_elem: Variant in (raw_backpack as Array):
			if b_elem is Dictionary:
				saved_backpack.append(b_elem as Dictionary)

	_is_restoring_or_resetting = true
	InventoryManager.set_class_sync_suppressed(true)

	PartyManager.apply_saved_state(
		saved_class_id,
		saved_unlocked,
		saved_recruited,
		saved_cmd_mode,
		saved_highest_floor
	)

	InventoryManager.set_class_sync_suppressed(false)
	InventoryManager.apply_saved_state(
		saved_gold,
		saved_backpack,
		saved_weapon_id,
		saved_shield_id,
		saved_class_prefs,
		PartyManager.player_class
	)

	_is_restoring_or_resetting = false
	_inventory_dirty = false
	_save_timer.stop()
	_clear_all_modal_dirty_flags()
	game_loaded.emit()
	return true


func delete_save_and_reset_state() -> void:
	_is_restoring_or_resetting = true
	InventoryManager.set_class_sync_suppressed(true)

	if FileAccess.file_exists(SAVE_FILE_PATH):
		var user_dir: DirAccess = DirAccess.open("user://")
		if user_dir != null:
			var rm_err: Error = user_dir.remove(SAVE_FILE_NAME)
			if rm_err != OK:
				push_warning("SaveManager: Gagal menghapus %s (error %d)." % [SAVE_FILE_PATH, int(rm_err)])

	_load_failed = false
	for path: String in [BACKUP_PATH, TEMP_PATH, BACKUP_PATH + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	PartyManager.reset_to_default_state()
	InventoryManager.set_class_sync_suppressed(false)
	InventoryManager.reset_starter_loadout()

	_is_restoring_or_resetting = false
	_inventory_dirty = false
	_save_timer.stop()
	_clear_all_modal_dirty_flags()
	save_deleted.emit()


## Watches a Shop or Guild overlay Control and auto-saves when closed after a mutation occurred.
func register_shop_or_guild_modal(modal: Control) -> void:
	if modal == null or not is_instance_valid(modal):
		return
	_prune_stale_watched_modals()

	for entry: Dictionary in _watched_modals:
		var wr: WeakRef = entry.get("ref", null) as WeakRef
		if wr != null and wr.get_ref() == modal:
			return

	var modal_entry: Dictionary = {
		"ref": weakref(modal),
		"was_visible": modal.visible,
		"dirty": false,
	}
	_watched_modals.append(modal_entry)
	var modal_ref: WeakRef = modal_entry["ref"] as WeakRef
	modal.visibility_changed.connect(func() -> void:
		_on_watched_modal_visibility_changed(modal_ref)
	)


func _on_watched_modal_visibility_changed(modal_ref: WeakRef) -> void:
	_prune_stale_watched_modals()
	var target_obj: Object = modal_ref.get_ref()
	if target_obj == null or not (target_obj is Control):
		return
	var ctrl: Control = target_obj as Control
	for entry: Dictionary in _watched_modals:
		var wr: WeakRef = entry.get("ref", null) as WeakRef
		if wr == null or wr.get_ref() != ctrl:
			continue
		var was_vis: bool = bool(entry.get("was_visible", false))
		var now_vis: bool = ctrl.visible
		entry["was_visible"] = now_vis
		if now_vis and not was_vis:
			entry["dirty"] = false
		elif was_vis and not now_vis:
			var is_dirty: bool = bool(entry.get("dirty", false))
			entry["dirty"] = false
			if is_dirty and ctrl.is_inside_tree() and not _diorama_mode_active and not _is_restoring_or_resetting:
				save_game("auto")
		return


func _mark_open_modals_dirty() -> void:
	if _is_restoring_or_resetting or _diorama_mode_active:
		return
	_prune_stale_watched_modals()
	for entry: Dictionary in _watched_modals:
		var wr: WeakRef = entry.get("ref", null) as WeakRef
		if wr == null:
			continue
		var obj: Object = wr.get_ref()
		if obj is Control and (obj as Control).visible:
			entry["dirty"] = true


func _clear_all_modal_dirty_flags() -> void:
	_prune_stale_watched_modals()
	for entry: Dictionary in _watched_modals:
		entry["dirty"] = false


func _prune_stale_watched_modals() -> void:
	for i: int in range(_watched_modals.size() - 1, -1, -1):
		var wr: WeakRef = _watched_modals[i].get("ref", null) as WeakRef
		if wr == null or wr.get_ref() == null:
			_watched_modals.remove_at(i)


func _on_tower_floor_cleared(_floor_number: int, _highest_floor: int) -> void:
	if _diorama_mode_active or _is_restoring_or_resetting:
		return
	save_game("auto")


func _on_party_class_mutated(_cls: ClassProfile) -> void:
	_mark_open_modals_dirty()


func _on_party_companions_mutated(_comps: Array[ClassProfile]) -> void:
	_mark_open_modals_dirty()


func _on_party_unlocked_mutated(_ids: Array[StringName]) -> void:
	_mark_open_modals_dirty()


func _on_inventory_gold_mutated(_new_gold: int) -> void:
	_mark_open_modals_dirty()


# =============================================================================
# SAFE JSON PARSING & VALIDATION (GODOT 4 FLOAT-INT & ARRAY SAFE)
# =============================================================================
func _has_required_sections(data: Dictionary) -> bool:
	if not (data.get("party") is Dictionary) or not (data.get("inventory") is Dictionary):
		return false
	var inventory: Dictionary = data["inventory"] as Dictionary
	var gold: Variant = inventory.get("gold")
	var version: Variant = data.get("version", SAVE_VERSION)
	if not (version is int or version is float) or float(version) != SAVE_VERSION:
		return false
	return (gold is int or gold is float) and is_finite(float(gold)) and inventory.get("backpack") is Array


func _read_and_validate_save_data(path: String = SAVE_FILE_PATH) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var raw_text: String = file.get_as_text()
	file.close()
	if raw_text.strip_edges().is_empty():
		return {}

	var json: JSON = JSON.new()
	var parse_err: Error = json.parse(raw_text)
	if parse_err != OK:
		push_warning("SaveManager: JSON save korup (baris %d): %s" % [json.get_error_line(), json.get_error_message()])
		return {}

	var raw_root: Variant = json.data
	if not (raw_root is Dictionary):
		push_warning("SaveManager: Struktur root savegame.json bukan Dictionary.")
		return {}

	var root_dict: Dictionary = raw_root as Dictionary
	if not _has_required_sections(root_dict):
		return {}
	var version_val: int = _extract_int(root_dict, "version", SAVE_VERSION, 1)
	var saved_at_str: String = _extract_string(root_dict, "saved_at", "")

	# Validate Party section
	var party_raw: Variant = root_dict.get("party", {})
	var party_in: Dictionary = party_raw as Dictionary if party_raw is Dictionary else {}
	var raw_class_str: String = _extract_string(party_in, "player_class_id", "knight")
	var valid_class_id: StringName = StringName(raw_class_str)
	if not PartyManager.is_valid_class_id(valid_class_id):
		valid_class_id = &"knight"

	var unlocked_clean: Array[String] = ["knight"]
	var raw_unlocked: Variant = party_in.get("unlocked_companions", [])
	if raw_unlocked is Array:
		for u_elem: Variant in (raw_unlocked as Array):
			if not (u_elem is String):
				continue
			var u_str: String = String(u_elem as String).strip_edges()
			if u_str.is_empty():
				continue
			if PartyManager.is_valid_class_id(StringName(u_str)) and not unlocked_clean.has(u_str):
				unlocked_clean.append(u_str)

	var recruited_clean: Array[String] = []
	var raw_recruited: Variant = party_in.get("recruited_companions", [])
	if raw_recruited is Array:
		for r_elem: Variant in (raw_recruited as Array):
			if recruited_clean.size() >= PartyManager.MAX_COMPANIONS:
				break
			if not (r_elem is String):
				continue
			var r_str: String = String(r_elem as String).strip_edges()
			if r_str.is_empty():
				continue
			if not PartyManager.is_valid_class_id(StringName(r_str)):
				continue
			recruited_clean.append(r_str)
			if not unlocked_clean.has(r_str):
				unlocked_clean.append(r_str)

	var cmd_mode_raw: int = _extract_int(party_in, "command_mode", 0, 0)
	var cmd_mode_clean: int = 1 if cmd_mode_raw == 1 else 0
	var highest_floor_clean: int = clampi(_extract_int(party_in, "highest_tower_floor", 0, 0), 0, PartyManager.MAX_TOWER_FLOOR)

	# Validate Inventory section
	var inv_raw: Variant = root_dict.get("inventory", {})
	var inv_in: Dictionary = inv_raw as Dictionary if inv_raw is Dictionary else {}
	var gold_clean: int = _extract_int(inv_in, "gold", 0, 0)
	var equipped_weapon_clean: String = _extract_string(inv_in, "equipped_weapon_id", "")
	var equipped_shield_clean: String = _extract_string(inv_in, "equipped_shield_id", "")

	var class_prefs_clean: Dictionary = {}
	var raw_prefs: Variant = inv_in.get("class_equipment", {})
	if raw_prefs is Dictionary:
		var prefs_dict: Dictionary = raw_prefs as Dictionary
		for key_var: Variant in prefs_dict.keys():
			if not (key_var is String):
				continue
			var cid_key: String = key_var as String
			if not PartyManager.is_valid_class_id(StringName(cid_key)):
				continue
			var pref_val: Variant = prefs_dict.get(cid_key, null)
			if not (pref_val is Dictionary):
				continue
			var pref_in: Dictionary = pref_val as Dictionary
			var p_weapon: String = _extract_string(pref_in, "weapon_id", "")
			var p_shield: String = _extract_string(pref_in, "shield_id", "")
			class_prefs_clean[cid_key] = {
				"weapon_id": p_weapon,
				"shield_id": p_shield,
			}

	var backpack_clean: Array[Dictionary] = []
	var raw_backpack: Variant = inv_in.get("backpack", [])
	if raw_backpack is Array:
		for b_elem: Variant in (raw_backpack as Array):
			if not (b_elem is Dictionary):
				continue
			var b_dict: Dictionary = b_elem as Dictionary
			var item_id_str: String = _extract_string(b_dict, "item_id", "")
			if item_id_str.is_empty():
				continue
			var item_res: ItemData = InventoryManager.get_item_by_id(StringName(item_id_str))
			if item_res == null:
				continue
			var qty_val: int = _extract_int(b_dict, "qty", 1, 1)
			var slot_val: int = _extract_int(b_dict, "slot", -1, -1)
			backpack_clean.append({
				"slot": slot_val,
				"item_id": item_id_str,
				"qty": qty_val,
			})

	return {
		"version": version_val,
		"saved_at": saved_at_str,
		"party": {
			"player_class_id": String(valid_class_id),
			"unlocked_companions": unlocked_clean,
			"recruited_companions": recruited_clean,
			"command_mode": cmd_mode_clean,
			"highest_tower_floor": highest_floor_clean,
		},
		"inventory": {
			"gold": gold_clean,
			"equipped_weapon_id": equipped_weapon_clean,
			"equipped_shield_id": equipped_shield_clean,
			"class_equipment": class_prefs_clean,
			"backpack": backpack_clean,
		},
	}


func _extract_int(dict: Dictionary, key: String, fallback: int, min_val: int) -> int:
	if not dict.has(key):
		return fallback
	var val: Variant = dict.get(key)
	if val is int:
		return maxi(min_val, val as int)
	if val is float:
		var fval: float = val as float
		if is_nan(fval) or is_inf(fval):
			return fallback
		return maxi(min_val, roundi(fval))
	return fallback


func _extract_string(dict: Dictionary, key: String, fallback: String) -> String:
	if not dict.has(key):
		return fallback
	var val: Variant = dict.get(key)
	if val is String:
		return val as String
	return fallback


# =============================================================================
# NON-INTRUSIVE CORNER SAVE INDICATOR ("Game Tersimpan")
# =============================================================================
func _build_saved_toast_indicator() -> void:
	_toast_layer = CanvasLayer.new()
	_toast_layer.name = "SaveToastLayer"
	_toast_layer.layer = 96
	_toast_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_toast_layer)

	var anchor: Control = Control.new()
	anchor.name = "SaveToastAnchor"
	anchor.set_anchors_preset(Control.PRESET_FULL_RECT)
	anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_layer.add_child(anchor)

	_toast_panel = PanelContainer.new()
	_toast_panel.name = "SaveToastPanel"
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_toast_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toast_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast_panel.offset_right = -18.0
	_toast_panel.offset_bottom = -16.0
	_toast_panel.visible = false
	_toast_panel.modulate = Color(1.0, 1.0, 1.0, 0.0)

	var pstyle: StyleBoxFlat = StyleBoxFlat.new()
	pstyle.bg_color = Color(0.06, 0.08, 0.14, 0.90)
	pstyle.border_color = Color(0.94, 0.78, 0.32, 0.95)
	pstyle.border_width_left = 3
	pstyle.border_width_top = 1
	pstyle.border_width_right = 1
	pstyle.border_width_bottom = 1
	pstyle.set_corner_radius_all(6)
	pstyle.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	pstyle.shadow_size = 5
	pstyle.content_margin_left = 10.0
	pstyle.content_margin_right = 12.0
	pstyle.content_margin_top = 5.0
	pstyle.content_margin_bottom = 5.0
	_toast_panel.add_theme_stylebox_override("panel", pstyle)
	anchor.add_child(_toast_panel)

	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 6)
	_toast_panel.add_child(row)

	var icon_lbl: Label = Label.new()
	icon_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_lbl.text = "◆"
	icon_lbl.add_theme_font_size_override("font_size", 11)
	icon_lbl.add_theme_color_override("font_color", Color(0.46, 0.98, 0.70))
	row.add_child(icon_lbl)

	_toast_label = Label.new()
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label.text = "Game Tersimpan"
	_toast_label.add_theme_font_size_override("font_size", 12)
	_toast_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.48))
	_toast_label.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.95))
	_toast_label.add_theme_constant_override("outline_size", 3)
	row.add_child(_toast_label)


func _show_saved_toast() -> void:
	if _diorama_mode_active or _toast_panel == null or not is_inside_tree():
		return
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_panel.visible = true
	_toast_panel.modulate.a = 0.0
	_toast_tween = create_tween()
	_toast_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_toast_tween.tween_interval(1.35)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_toast_tween.tween_callback(func() -> void:
		if _toast_panel != null:
			_toast_panel.visible = false
	)


func _hide_toast_immediately() -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
		_toast_tween = null
	if _toast_panel != null:
		_toast_panel.modulate.a = 0.0
		_toast_panel.visible = false
