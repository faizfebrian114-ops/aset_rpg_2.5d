class_name BackpackUI
extends Control
## Minimalist RPG Backpack & Equipment Overlay ([I] / [B])
## Styled consistently with the Top-Left HUD & [G] Guild Test Menu (dark translucent panels + gold accents).
## Strictly typed for Godot 4.8 (zero Variant `:=` inference).

signal closed_requested

const ICON_COIN: Texture2D = preload("res://assets/ui/icon_coin.svg")
const ICON_FALLBACK: Texture2D = preload("res://assets/ui/icon_melee.svg")

const GRID_COLUMNS: int = 4
const SLOT_COUNT: int = 20

enum SelectionSource {
	NONE = 0,
	BAG_SLOT = 1,
	EQUIPPED_WEAPON = 2,
	EQUIPPED_SHIELD = 3,
}

var _selection_source: int = SelectionSource.NONE
var _selected_slot_index: int = -1

var _modal_panel: PanelContainer = null
var _header_bag_label: Label = null
var _header_gold_label: Label = null

var _slot_panels: Array[PanelContainer] = []
var _slot_styles: Array[StyleBoxFlat] = []
var _slot_icons: Array[TextureRect] = []
var _slot_qty_labels: Array[Label] = []
var _slot_select_highlights: Array[Panel] = []

var _eq_class_label: Label = null
var _eq_weapon_panel: PanelContainer = null
var _eq_weapon_style: StyleBoxFlat = null
var _eq_weapon_icon: TextureRect = null
var _eq_weapon_name_lbl: Label = null
var _eq_weapon_stat_lbl: Label = null

var _eq_shield_panel: PanelContainer = null
var _eq_shield_style: StyleBoxFlat = null
var _eq_shield_icon: TextureRect = null
var _eq_shield_name_lbl: Label = null
var _eq_shield_stat_lbl: Label = null

var _detail_icon_frame: PanelContainer = null
var _detail_icon_style: StyleBoxFlat = null
var _detail_icon_rect: TextureRect = null
var _detail_name_lbl: Label = null
var _detail_rarity_lbl: Label = null
var _detail_desc_lbl: Label = null
var _detail_stats_lbl: Label = null
var _detail_gold_row: HBoxContainer = null
var _detail_gold_lbl: Label = null
var _class_warn_lbl: Label = null

var _primary_action_btn: Button = null
var _discard_action_btn: Button = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_overlay_ui()

	InventoryManager.inventory_changed.connect(refresh_ui)
	InventoryManager.equipment_changed.connect(refresh_ui)
	InventoryManager.gold_changed.connect(_on_gold_changed)
	PartyManager.player_class_changed.connect(_on_player_class_changed)
	resized.connect(_update_responsive_modal_size)
	if get_viewport() != null:
		get_viewport().size_changed.connect(_update_responsive_modal_size)

	_update_responsive_modal_size()
	refresh_ui()
	AudioManager.bind_all_buttons_in(self)


func _on_gold_changed(_new_gold: int) -> void:
	if visible:
		refresh_ui()


func _on_player_class_changed(_new_cls: ClassProfile) -> void:
	if visible:
		refresh_ui()


func _build_overlay_ui() -> void:
	# Dimmed translucent backdrop (click outside modal to close)
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.06, 0.64)
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mbev: InputEventMouseButton = ev as InputEventMouseButton
			if mbev.pressed and mbev.button_index == MOUSE_BUTTON_LEFT:
				closed_requested.emit()
	)
	add_child(backdrop)

	var safe_margin: MarginContainer = MarginContainer.new()
	safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_margin.add_theme_constant_override("margin_left", 14)
	safe_margin.add_theme_constant_override("margin_right", 14)
	safe_margin.add_theme_constant_override("margin_top", 12)
	safe_margin.add_theme_constant_override("margin_bottom", 12)
	add_child(safe_margin)

	var modal: PanelContainer = PanelContainer.new()
	_modal_panel = modal
	modal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	modal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	modal.custom_minimum_size = Vector2(684.0, 444.0)
	var mstyle: StyleBoxFlat = StyleBoxFlat.new()
	mstyle.bg_color = Color(0.07, 0.09, 0.15, 0.96)
	mstyle.border_color = Color(0.84, 0.66, 0.32, 0.96)
	mstyle.set_border_width_all(2)
	mstyle.set_corner_radius_all(12)
	mstyle.shadow_color = Color(0.0, 0.0, 0.0, 0.68)
	mstyle.shadow_size = 14
	mstyle.content_margin_left = 16.0
	mstyle.content_margin_right = 16.0
	mstyle.content_margin_top = 12.0
	mstyle.content_margin_bottom = 12.0
	modal.add_theme_stylebox_override("panel", mstyle)
	safe_margin.add_child(modal)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 8)
	modal.add_child(root_vbox)

	# --- Top Header Row ---
	var header_row: HBoxContainer = HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 12)
	root_vbox.add_child(header_row)

	var title_lbl: Label = Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.text = "BACKPACK & EQUIPMENT"
	title_lbl.add_theme_font_size_override("font_size", 17)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	header_row.add_child(title_lbl)

	var gold_chip: PanelContainer = PanelContainer.new()
	var gstyle: StyleBoxFlat = StyleBoxFlat.new()
	gstyle.bg_color = Color(0.14, 0.11, 0.04, 0.92)
	gstyle.border_color = Color(0.95, 0.76, 0.28, 0.90)
	gstyle.set_border_width_all(1)
	gstyle.set_corner_radius_all(6)
	gstyle.content_margin_left = 9.0
	gstyle.content_margin_right = 10.0
	gstyle.content_margin_top = 3.0
	gstyle.content_margin_bottom = 3.0
	gold_chip.add_theme_stylebox_override("panel", gstyle)
	header_row.add_child(gold_chip)

	var gold_hbox: HBoxContainer = HBoxContainer.new()
	gold_hbox.add_theme_constant_override("separation", 6)
	gold_chip.add_child(gold_hbox)

	var coin_tex: TextureRect = TextureRect.new()
	coin_tex.custom_minimum_size = Vector2(18.0, 18.0)
	coin_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_tex.texture = ICON_COIN
	gold_hbox.add_child(coin_tex)

	_header_gold_label = Label.new()
	_header_gold_label.text = "0 Gold"
	_header_gold_label.add_theme_font_size_override("font_size", 13)
	_header_gold_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45))
	gold_hbox.add_child(_header_gold_label)

	var close_btn: Button = Button.new()
	close_btn.text = "Close [I / B]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func() -> void: closed_requested.emit())
	header_row.add_child(close_btn)

	var top_sep: HSeparator = HSeparator.new()
	root_vbox.add_child(top_sep)

	# --- Scrollable Two-Column Body (prevents header clipping on small Embedded Game windows) ---
	var body_scroll: ScrollContainer = ScrollContainer.new()
	body_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	body_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	root_vbox.add_child(body_scroll)

	var body_hbox: HBoxContainer = HBoxContainer.new()
	body_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_theme_constant_override("separation", 16)
	body_scroll.add_child(body_hbox)

	_build_left_grid_column(body_hbox)
	_build_right_inspector_column(body_hbox)

	var footer_lbl: Label = Label.new()
	footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer_lbl.text = "Garis Tepi Rarity: Putih = Common  •  Hijau = Uncommon  •  Emas = Rare   |   Klik 2x slot untuk Equip / Use cepat"
	footer_lbl.add_theme_font_size_override("font_size", 11)
	footer_lbl.add_theme_color_override("font_color", Color(0.70, 0.76, 0.85))
	root_vbox.add_child(footer_lbl)


func _update_responsive_modal_size() -> void:
	if _modal_panel == null or not is_inside_tree():
		return
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var avail_w: float = maxf(340.0, vp_size.x - 28.0)
	var avail_h: float = maxf(230.0, vp_size.y - 24.0)
	_modal_panel.custom_minimum_size = Vector2(
		minf(684.0, avail_w),
		minf(448.0, avail_h)
	)


func _build_left_grid_column(parent_hbox: HBoxContainer) -> void:
	var left_vbox: VBoxContainer = VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 8)
	parent_hbox.add_child(left_vbox)

	_header_bag_label = Label.new()
	_header_bag_label.text = "ISI TAS (0 / 20 Slot)"
	_header_bag_label.add_theme_font_size_override("font_size", 13)
	_header_bag_label.add_theme_color_override("font_color", Color(0.62, 0.90, 1.0))
	left_vbox.add_child(_header_bag_label)

	var grid_panel: PanelContainer = PanelContainer.new()
	var gp_style: StyleBoxFlat = StyleBoxFlat.new()
	gp_style.bg_color = Color(0.05, 0.06, 0.10, 0.90)
	gp_style.border_color = Color(0.32, 0.38, 0.50, 0.68)
	gp_style.set_border_width_all(1)
	gp_style.set_corner_radius_all(8)
	gp_style.content_margin_left = 8.0
	gp_style.content_margin_right = 8.0
	gp_style.content_margin_top = 8.0
	gp_style.content_margin_bottom = 8.0
	grid_panel.add_theme_stylebox_override("panel", gp_style)
	left_vbox.add_child(grid_panel)

	var grid: GridContainer = GridContainer.new()
	grid.columns = GRID_COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid_panel.add_child(grid)

	_slot_panels.clear()
	_slot_styles.clear()
	_slot_icons.clear()
	_slot_qty_labels.clear()
	_slot_select_highlights.clear()

	for idx: int in range(SLOT_COUNT):
		var spanel: PanelContainer = PanelContainer.new()
		spanel.custom_minimum_size = Vector2(52.0, 52.0)
		spanel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

		var sstyle: StyleBoxFlat = StyleBoxFlat.new()
		sstyle.bg_color = Color(0.08, 0.10, 0.16, 0.88)
		sstyle.border_color = Color(0.24, 0.28, 0.38, 0.72)
		sstyle.set_border_width_all(2)
		sstyle.set_corner_radius_all(7)
		sstyle.content_margin_left = 4.0
		sstyle.content_margin_right = 4.0
		sstyle.content_margin_top = 4.0
		sstyle.content_margin_bottom = 4.0
		spanel.add_theme_stylebox_override("panel", sstyle)

		var inner: Control = Control.new()
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spanel.add_child(inner)

		var icon_rect: TextureRect = TextureRect.new()
		icon_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon_rect.offset_left = 4.0
		icon_rect.offset_top = 4.0
		icon_rect.offset_right = -4.0
		icon_rect.offset_bottom = -4.0
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(icon_rect)

		var qty_lbl: Label = Label.new()
		qty_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		qty_lbl.offset_left = -28.0
		qty_lbl.offset_top = -18.0
		qty_lbl.offset_right = -1.0
		qty_lbl.offset_bottom = 1.0
		qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		qty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		qty_lbl.add_theme_font_size_override("font_size", 12)
		qty_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.90))
		qty_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.98))
		qty_lbl.add_theme_constant_override("outline_size", 4)
		qty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(qty_lbl)

		var sel_ring: Panel = Panel.new()
		sel_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
		sel_ring.offset_left = -2.0
		sel_ring.offset_top = -2.0
		sel_ring.offset_right = 2.0
		sel_ring.offset_bottom = 2.0
		sel_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sel_ring.visible = false
		var sel_style: StyleBoxFlat = StyleBoxFlat.new()
		sel_style.bg_color = Color(1.0, 0.92, 0.50, 0.12)
		sel_style.border_color = Color(0.48, 0.96, 1.0, 1.0)
		sel_style.set_border_width_all(2)
		sel_style.set_corner_radius_all(6)
		sel_ring.add_theme_stylebox_override("panel", sel_style)
		inner.add_child(sel_ring)

		var slot_capture: int = idx
		spanel.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mbev: InputEventMouseButton = ev as InputEventMouseButton
				if mbev.pressed and mbev.button_index == MOUSE_BUTTON_LEFT:
					_select_bag_slot(slot_capture)
					if mbev.double_click:
						_on_primary_action_pressed()
		)

		grid.add_child(spanel)
		_slot_panels.append(spanel)
		_slot_styles.append(sstyle)
		_slot_icons.append(icon_rect)
		_slot_qty_labels.append(qty_lbl)
		_slot_select_highlights.append(sel_ring)


func _build_right_inspector_column(parent_hbox: HBoxContainer) -> void:
	var right_vbox: VBoxContainer = VBoxContainer.new()
	right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_theme_constant_override("separation", 10)
	parent_hbox.add_child(right_vbox)

	# --- 1. Equipped Section ---
	_eq_class_label = Label.new()
	_eq_class_label.text = "EQUIPPED LOADOUT (KNIGHT)"
	_eq_class_label.add_theme_font_size_override("font_size", 13)
	_eq_class_label.add_theme_color_override("font_color", Color(0.52, 0.96, 0.78))
	right_vbox.add_child(_eq_class_label)

	var eq_row: HBoxContainer = HBoxContainer.new()
	eq_row.add_theme_constant_override("separation", 10)
	right_vbox.add_child(eq_row)

	# Weapon Card
	_eq_weapon_panel = PanelContainer.new()
	_eq_weapon_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eq_weapon_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_eq_weapon_style = StyleBoxFlat.new()
	_eq_weapon_style.bg_color = Color(0.09, 0.11, 0.18, 0.92)
	_eq_weapon_style.border_color = Color(0.78, 0.60, 0.28, 0.92)
	_eq_weapon_style.set_border_width_all(2)
	_eq_weapon_style.set_corner_radius_all(8)
	_eq_weapon_style.content_margin_left = 8.0
	_eq_weapon_style.content_margin_right = 8.0
	_eq_weapon_style.content_margin_top = 7.0
	_eq_weapon_style.content_margin_bottom = 7.0
	_eq_weapon_panel.add_theme_stylebox_override("panel", _eq_weapon_style)
	_eq_weapon_panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mbev: InputEventMouseButton = ev as InputEventMouseButton
			if mbev.pressed and mbev.button_index == MOUSE_BUTTON_LEFT:
				_selection_source = SelectionSource.EQUIPPED_WEAPON
				_selected_slot_index = -1
				refresh_ui()
	)
	eq_row.add_child(_eq_weapon_panel)

	var whbox: HBoxContainer = HBoxContainer.new()
	whbox.add_theme_constant_override("separation", 8)
	whbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eq_weapon_panel.add_child(whbox)

	_eq_weapon_icon = TextureRect.new()
	_eq_weapon_icon.custom_minimum_size = Vector2(36.0, 36.0)
	_eq_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_eq_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_eq_weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	whbox.add_child(_eq_weapon_icon)

	var wcol: VBoxContainer = VBoxContainer.new()
	wcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wcol.add_theme_constant_override("separation", 1)
	wcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	whbox.add_child(wcol)

	_eq_weapon_name_lbl = Label.new()
	_eq_weapon_name_lbl.text = "Iron Sword"
	_eq_weapon_name_lbl.add_theme_font_size_override("font_size", 12)
	_eq_weapon_name_lbl.clip_text = true
	wcol.add_child(_eq_weapon_name_lbl)

	_eq_weapon_stat_lbl = Label.new()
	_eq_weapon_stat_lbl.text = "Weapon"
	_eq_weapon_stat_lbl.add_theme_font_size_override("font_size", 10)
	_eq_weapon_stat_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.92))
	_eq_weapon_stat_lbl.clip_text = true
	wcol.add_child(_eq_weapon_stat_lbl)

	# Shield Card
	_eq_shield_panel = PanelContainer.new()
	_eq_shield_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eq_shield_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_eq_shield_style = StyleBoxFlat.new()
	_eq_shield_style.bg_color = Color(0.09, 0.11, 0.18, 0.92)
	_eq_shield_style.border_color = Color(0.45, 0.50, 0.62, 0.82)
	_eq_shield_style.set_border_width_all(2)
	_eq_shield_style.set_corner_radius_all(8)
	_eq_shield_style.content_margin_left = 8.0
	_eq_shield_style.content_margin_right = 8.0
	_eq_shield_style.content_margin_top = 7.0
	_eq_shield_style.content_margin_bottom = 7.0
	_eq_shield_panel.add_theme_stylebox_override("panel", _eq_shield_style)
	_eq_shield_panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mbev: InputEventMouseButton = ev as InputEventMouseButton
			if mbev.pressed and mbev.button_index == MOUSE_BUTTON_LEFT and InventoryManager.equipped_shield != null:
				_selection_source = SelectionSource.EQUIPPED_SHIELD
				_selected_slot_index = -1
				refresh_ui()
	)
	eq_row.add_child(_eq_shield_panel)

	var shbox: HBoxContainer = HBoxContainer.new()
	shbox.add_theme_constant_override("separation", 8)
	shbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_eq_shield_panel.add_child(shbox)

	_eq_shield_icon = TextureRect.new()
	_eq_shield_icon.custom_minimum_size = Vector2(36.0, 36.0)
	_eq_shield_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_eq_shield_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_eq_shield_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shbox.add_child(_eq_shield_icon)

	var scol: VBoxContainer = VBoxContainer.new()
	scol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scol.add_theme_constant_override("separation", 1)
	scol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shbox.add_child(scol)

	_eq_shield_name_lbl = Label.new()
	_eq_shield_name_lbl.text = "Badge Shield"
	_eq_shield_name_lbl.add_theme_font_size_override("font_size", 12)
	_eq_shield_name_lbl.clip_text = true
	scol.add_child(_eq_shield_name_lbl)

	_eq_shield_stat_lbl = Label.new()
	_eq_shield_stat_lbl.text = "Shield [E]"
	_eq_shield_stat_lbl.add_theme_font_size_override("font_size", 10)
	_eq_shield_stat_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.92))
	_eq_shield_stat_lbl.clip_text = true
	scol.add_child(_eq_shield_stat_lbl)

	# --- 2. Selected Item Detail Panel ---
	var detail_panel: PanelContainer = PanelContainer.new()
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var dstyle: StyleBoxFlat = StyleBoxFlat.new()
	dstyle.bg_color = Color(0.05, 0.07, 0.11, 0.94)
	dstyle.border_color = Color(0.38, 0.44, 0.58, 0.75)
	dstyle.set_border_width_all(1)
	dstyle.set_corner_radius_all(8)
	dstyle.content_margin_left = 12.0
	dstyle.content_margin_right = 12.0
	dstyle.content_margin_top = 10.0
	dstyle.content_margin_bottom = 10.0
	detail_panel.add_theme_stylebox_override("panel", dstyle)
	right_vbox.add_child(detail_panel)

	var dvbox: VBoxContainer = VBoxContainer.new()
	dvbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dvbox.add_theme_constant_override("separation", 7)
	detail_panel.add_child(dvbox)

	var dtop_row: HBoxContainer = HBoxContainer.new()
	dtop_row.add_theme_constant_override("separation", 10)
	dvbox.add_child(dtop_row)

	_detail_icon_frame = PanelContainer.new()
	_detail_icon_frame.custom_minimum_size = Vector2(52.0, 52.0)
	_detail_icon_style = StyleBoxFlat.new()
	_detail_icon_style.bg_color = Color(0.09, 0.11, 0.17, 0.95)
	_detail_icon_style.border_color = Color(0.78, 0.60, 0.28, 0.92)
	_detail_icon_style.set_border_width_all(2)
	_detail_icon_style.set_corner_radius_all(8)
	_detail_icon_style.content_margin_left = 5.0
	_detail_icon_style.content_margin_right = 5.0
	_detail_icon_style.content_margin_top = 5.0
	_detail_icon_style.content_margin_bottom = 5.0
	_detail_icon_frame.add_theme_stylebox_override("panel", _detail_icon_style)
	dtop_row.add_child(_detail_icon_frame)

	_detail_icon_rect = TextureRect.new()
	_detail_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_icon_frame.add_child(_detail_icon_rect)

	var dtitle_col: VBoxContainer = VBoxContainer.new()
	dtitle_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dtitle_col.alignment = BoxContainer.ALIGNMENT_CENTER
	dtitle_col.add_theme_constant_override("separation", 2)
	dtop_row.add_child(dtitle_col)

	_detail_name_lbl = Label.new()
	_detail_name_lbl.text = "Pilih Item"
	_detail_name_lbl.add_theme_font_size_override("font_size", 15)
	_detail_name_lbl.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	dtitle_col.add_child(_detail_name_lbl)

	_detail_rarity_lbl = Label.new()
	_detail_rarity_lbl.text = ""
	_detail_rarity_lbl.add_theme_font_size_override("font_size", 11)
	dtitle_col.add_child(_detail_rarity_lbl)

	_detail_stats_lbl = Label.new()
	_detail_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_stats_lbl.add_theme_font_size_override("font_size", 12)
	_detail_stats_lbl.add_theme_color_override("font_color", Color(0.62, 0.92, 1.0))
	dvbox.add_child(_detail_stats_lbl)

	_detail_desc_lbl = Label.new()
	_detail_desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc_lbl.add_theme_font_size_override("font_size", 12)
	_detail_desc_lbl.add_theme_color_override("font_color", Color(0.82, 0.86, 0.93))
	dvbox.add_child(_detail_desc_lbl)

	_detail_gold_row = HBoxContainer.new()
	_detail_gold_row.add_theme_constant_override("separation", 6)
	dvbox.add_child(_detail_gold_row)

	var dcoin: TextureRect = TextureRect.new()
	dcoin.custom_minimum_size = Vector2(15.0, 15.0)
	dcoin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dcoin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dcoin.texture = ICON_COIN
	_detail_gold_row.add_child(dcoin)

	_detail_gold_lbl = Label.new()
	_detail_gold_lbl.add_theme_font_size_override("font_size", 12)
	_detail_gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	_detail_gold_row.add_child(_detail_gold_lbl)

	_class_warn_lbl = Label.new()
	_class_warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_class_warn_lbl.add_theme_font_size_override("font_size", 11)
	_class_warn_lbl.add_theme_color_override("font_color", Color(1.0, 0.50, 0.46))
	_class_warn_lbl.visible = false
	dvbox.add_child(_class_warn_lbl)

	# --- 3. Action Buttons Row ---
	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	dvbox.add_child(btn_row)

	_primary_action_btn = Button.new()
	_primary_action_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_primary_action_btn.custom_minimum_size = Vector2(0.0, 34.0)
	_primary_action_btn.text = "Equip / Use"
	_primary_action_btn.focus_mode = Control.FOCUS_NONE
	_primary_action_btn.pressed.connect(_on_primary_action_pressed)
	btn_row.add_child(_primary_action_btn)

	_discard_action_btn = Button.new()
	_discard_action_btn.custom_minimum_size = Vector2(110.0, 34.0)
	_discard_action_btn.text = "Buang"
	_discard_action_btn.focus_mode = Control.FOCUS_NONE
	_discard_action_btn.pressed.connect(_on_discard_action_pressed)
	btn_row.add_child(_discard_action_btn)


func _select_bag_slot(slot_idx: int) -> void:
	_selection_source = SelectionSource.BAG_SLOT
	_selected_slot_index = clampi(slot_idx, 0, SLOT_COUNT - 1)
	refresh_ui()


func _ensure_default_selection() -> void:
	if _selection_source == SelectionSource.BAG_SLOT:
		if _selected_slot_index >= 0 and InventoryManager.get_slot_item(_selected_slot_index) != null:
			return
	elif _selection_source == SelectionSource.EQUIPPED_WEAPON and InventoryManager.equipped_weapon != null:
		return
	elif _selection_source == SelectionSource.EQUIPPED_SHIELD and InventoryManager.equipped_shield != null:
		return

	# Auto-select first occupied slot if nothing valid is currently selected
	for i: int in range(SLOT_COUNT):
		if InventoryManager.get_slot_item(i) != null and InventoryManager.get_slot_qty(i) > 0:
			_selection_source = SelectionSource.BAG_SLOT
			_selected_slot_index = i
			return

	if InventoryManager.equipped_weapon != null:
		_selection_source = SelectionSource.EQUIPPED_WEAPON
		_selected_slot_index = -1
	else:
		_selection_source = SelectionSource.NONE
		_selected_slot_index = -1


func refresh_ui() -> void:
	if _slot_panels.is_empty():
		return
	_update_responsive_modal_size()

	_ensure_default_selection()

	var used_slots: int = InventoryManager.get_used_slot_count()
	if _header_bag_label != null:
		_header_bag_label.text = "ISI TAS (%d / %d Slot)" % [used_slots, InventoryManager.max_slots]
	if _header_gold_label != null:
		_header_gold_label.text = "%d Gold" % InventoryManager.gold

	# 1. Refresh 20 Grid Slots (4x5)
	for i: int in range(SLOT_COUNT):
		var item: ItemData = InventoryManager.get_slot_item(i)
		var qty: int = InventoryManager.get_slot_qty(i)
		var sstyle: StyleBoxFlat = _slot_styles[i]
		var icon_rect: TextureRect = _slot_icons[i]
		var qty_lbl: Label = _slot_qty_labels[i]
		var sel_ring: Panel = _slot_select_highlights[i]

		var is_sel: bool = (_selection_source == SelectionSource.BAG_SLOT and _selected_slot_index == i)
		sel_ring.visible = is_sel

		if item != null and qty > 0:
			var r_col: Color = item.get_rarity_color()
			sstyle.border_color = r_col
			sstyle.bg_color = item.get_rarity_bg_color()
			sstyle.set_border_width_all(2)
			var tex: Texture2D = item.get_icon()
			icon_rect.texture = tex if tex != null else ICON_FALLBACK
			icon_rect.visible = true
			qty_lbl.text = str(qty) if (qty > 1 or item.max_stack > 1) else ""
		else:
			sstyle.border_color = Color(0.24, 0.28, 0.38, 0.65)
			sstyle.bg_color = Color(0.06, 0.08, 0.13, 0.80)
			sstyle.set_border_width_all(1)
			icon_rect.texture = null
			icon_rect.visible = false
			qty_lbl.text = ""

	# 2. Refresh Equipped Cards (Weapon & Shield)
	var active_cls: ClassProfile = PartyManager.player_class
	var cls_name: String = active_cls.display_name if active_cls != null else "Knight"
	var can_parry: bool = active_cls == null or active_cls.can_parry

	if _eq_class_label != null:
		_eq_class_label.text = "EQUIPPED LOADOUT — %s" % cls_name.to_upper()

	var eq_w: ItemData = InventoryManager.equipped_weapon
	if eq_w != null:
		var w_col: Color = eq_w.get_rarity_color()
		_eq_weapon_style.border_color = Color(0.48, 0.96, 1.0, 1.0) if _selection_source == SelectionSource.EQUIPPED_WEAPON else w_col
		_eq_weapon_style.bg_color = eq_w.get_rarity_bg_color()
		var w_tex: Texture2D = eq_w.get_icon()
		_eq_weapon_icon.texture = w_tex if w_tex != null else ICON_FALLBACK
		_eq_weapon_icon.visible = true
		_eq_weapon_name_lbl.text = eq_w.display_name
		_eq_weapon_name_lbl.add_theme_color_override("font_color", w_col)
		var base_dmg: float = eq_w.attack_profile.damage if eq_w.attack_profile != null else 0.0
		_eq_weapon_stat_lbl.text = "ATK %d%s" % [
			roundi(base_dmg + eq_w.bonus_damage),
			(" (+%d)" % roundi(eq_w.bonus_damage)) if eq_w.bonus_damage > 0.0 else "",
		]
	else:
		_eq_weapon_style.border_color = Color(0.28, 0.32, 0.42, 0.65)
		_eq_weapon_style.bg_color = Color(0.07, 0.08, 0.12, 0.80)
		_eq_weapon_icon.visible = false
		_eq_weapon_name_lbl.text = "(Kosong)"
		_eq_weapon_name_lbl.add_theme_color_override("font_color", Color(0.6, 0.65, 0.72))
		_eq_weapon_stat_lbl.text = "Weapon"

	var eq_s: ItemData = InventoryManager.equipped_shield
	if can_parry and eq_s != null:
		var s_col: Color = eq_s.get_rarity_color()
		_eq_shield_style.border_color = Color(0.48, 0.96, 1.0, 1.0) if _selection_source == SelectionSource.EQUIPPED_SHIELD else s_col
		_eq_shield_style.bg_color = eq_s.get_rarity_bg_color()
		var s_tex: Texture2D = eq_s.get_icon()
		_eq_shield_icon.texture = s_tex if s_tex != null else ICON_FALLBACK
		_eq_shield_icon.visible = true
		_eq_shield_name_lbl.text = eq_s.display_name
		_eq_shield_name_lbl.add_theme_color_override("font_color", s_col)
		if eq_s.shield_profile != null:
			_eq_shield_stat_lbl.text = "Block %d%% | [E] Ganti" % roundi(eq_s.shield_profile.physical_block_ratio * 100.0)
		else:
			_eq_shield_stat_lbl.text = "Shield [E]"
	else:
		_eq_shield_style.border_color = Color(0.24, 0.28, 0.36, 0.55)
		_eq_shield_style.bg_color = Color(0.06, 0.07, 0.11, 0.72)
		_eq_shield_icon.visible = false
		_eq_shield_name_lbl.text = "Tanpa Shield" if not can_parry else "(Kosong)"
		_eq_shield_name_lbl.add_theme_color_override("font_color", Color(0.54, 0.60, 0.68))
		if not can_parry and active_cls != null:
			if active_cls.special_ability_id == &"heavy_cleave":
				_eq_shield_stat_lbl.text = "RMB: Heavy Cleave"
			elif active_cls.special_ability_id == &"smoke_bomb":
				_eq_shield_stat_lbl.text = "RMB: Smoke Bomb"
			else:
				_eq_shield_stat_lbl.text = "%s: Aim / Charge" % cls_name
		else:
			_eq_shield_stat_lbl.text = "Khusus Knight"

	# 3. Refresh Selected Item Detail & Action Buttons
	_refresh_detail_panel(active_cls)


func _refresh_detail_panel(active_cls: ClassProfile) -> void:
	var inspect_item: ItemData = null
	var inspect_qty: int = 0
	var is_equipped_inspection: bool = false

	if _selection_source == SelectionSource.BAG_SLOT and _selected_slot_index >= 0:
		inspect_item = InventoryManager.get_slot_item(_selected_slot_index)
		inspect_qty = InventoryManager.get_slot_qty(_selected_slot_index)
	elif _selection_source == SelectionSource.EQUIPPED_WEAPON:
		inspect_item = InventoryManager.equipped_weapon
		inspect_qty = 1 if inspect_item != null else 0
		is_equipped_inspection = true
	elif _selection_source == SelectionSource.EQUIPPED_SHIELD:
		inspect_item = InventoryManager.equipped_shield
		inspect_qty = 1 if inspect_item != null else 0
		is_equipped_inspection = true

	if inspect_item == null or inspect_qty <= 0:
		_detail_icon_frame.visible = false
		_detail_name_lbl.text = "Slot Kosong"
		_detail_name_lbl.add_theme_color_override("font_color", Color(0.70, 0.75, 0.84))
		_detail_rarity_lbl.text = "Pilih item di grid kiri untuk melihat detail"
		_detail_rarity_lbl.add_theme_color_override("font_color", Color(0.56, 0.62, 0.72))
		_detail_stats_lbl.text = ""
		_detail_desc_lbl.text = "Kalahkan Skeleton atau buka Peti Harta Karun Emas di altar Zona 3 menggunakan tombol [F] untuk mendapatkan peralatan & jarahan."
		_detail_gold_row.visible = false
		_class_warn_lbl.visible = false
		_primary_action_btn.text = "Equip / Use"
		_primary_action_btn.disabled = true
		_discard_action_btn.disabled = true
		return

	var r_col: Color = inspect_item.get_rarity_color()
	_detail_icon_frame.visible = true
	_detail_icon_style.border_color = r_col
	_detail_icon_style.bg_color = inspect_item.get_rarity_bg_color()
	var tex: Texture2D = inspect_item.get_icon()
	_detail_icon_rect.texture = tex if tex != null else ICON_FALLBACK

	_detail_name_lbl.text = (
		"%s (x%d)" % [inspect_item.display_name, inspect_qty]
		if inspect_qty > 1
		else inspect_item.display_name
	)
	_detail_name_lbl.add_theme_color_override("font_color", r_col)

	var eq_tag: String = "  •  [SEDANG DIPAKAI]" if is_equipped_inspection else ""
	_detail_rarity_lbl.text = "%s  •  %s%s" % [inspect_item.rarity, inspect_item.get_type_label(), eq_tag]
	_detail_rarity_lbl.add_theme_color_override("font_color", r_col)

	_detail_stats_lbl.text = inspect_item.format_stats_summary()
	_detail_desc_lbl.text = inspect_item.description

	_detail_gold_row.visible = true
	if inspect_qty > 1:
		_detail_gold_lbl.text = "Nilai Jual: %d Gold / pcs (Total %d Gold)" % [
			inspect_item.gold_value,
			inspect_item.gold_value * inspect_qty,
		]
	else:
		_detail_gold_lbl.text = "Nilai Jual: %d Gold" % inspect_item.gold_value

	# Configure Action Buttons & Class Compatibility Feedback
	var active_cid: StringName = active_cls.class_id if active_cls != null else &"knight"
	var cls_name: String = active_cls.display_name if active_cls != null else "Knight"
	var can_parry: bool = active_cls == null or active_cls.can_parry

	_class_warn_lbl.visible = false

	if is_equipped_inspection:
		_primary_action_btn.text = "Sedang Dipakai"
		_primary_action_btn.disabled = true
		_discard_action_btn.disabled = true
		return

	_discard_action_btn.disabled = false
	_discard_action_btn.text = "Buang (1)" if inspect_qty > 1 else "Buang"

	match inspect_item.item_type:
		ItemData.ItemType.WEAPON:
			if inspect_item.is_usable_by_class(active_cid):
				_primary_action_btn.text = "Equip Weapon"
				_primary_action_btn.disabled = false
			else:
				var req_txt: String = inspect_item.get_allowed_classes_text()
				_primary_action_btn.text = "Equip (Khusus %s)" % req_txt
				_primary_action_btn.disabled = true
				_class_warn_lbl.text = "Tidak dapat di-equip: class aktif adalah %s (Syarat: %s)." % [cls_name, req_txt]
				_class_warn_lbl.visible = true

		ItemData.ItemType.SHIELD:
			if can_parry and inspect_item.is_usable_by_class(active_cid):
				_primary_action_btn.text = "Equip Shield"
				_primary_action_btn.disabled = false
			else:
				var req_txt: String = inspect_item.get_allowed_classes_text()
				_primary_action_btn.text = "Equip (Khusus %s)" % req_txt
				_primary_action_btn.disabled = true
				_class_warn_lbl.text = "Tidak dapat di-equip: class %s tidak memakai Shield (Syarat: %s)." % [cls_name, req_txt]
				_class_warn_lbl.visible = true

		ItemData.ItemType.CONSUMABLE:
			_primary_action_btn.text = "Use (+%d HP)" % roundi(inspect_item.heal_amount)
			_primary_action_btn.disabled = false

		_:
			_primary_action_btn.text = "Item Jarahan"
			_primary_action_btn.disabled = true


func _on_primary_action_pressed() -> void:
	if _selection_source != SelectionSource.BAG_SLOT or _selected_slot_index < 0:
		return
	var item: ItemData = InventoryManager.get_slot_item(_selected_slot_index)
	if item == null:
		return
	if item.item_type == ItemData.ItemType.LOOT:
		return
	InventoryManager.use_or_equip_slot(_selected_slot_index)
	refresh_ui()


func _on_discard_action_pressed() -> void:
	if _selection_source != SelectionSource.BAG_SLOT or _selected_slot_index < 0:
		return
	var item: ItemData = InventoryManager.get_slot_item(_selected_slot_index)
	if item == null:
		return
	var discarded_name: String = item.display_name
	if InventoryManager.remove_item_at(_selected_slot_index, 1):
		InventoryManager.loot_notified.emit("Dibuang: 1x %s" % discarded_name, Color(0.75, 0.78, 0.85))
	refresh_ui()
