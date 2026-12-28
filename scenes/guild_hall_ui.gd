class_name GuildHallUI
extends Control
## Organic Guild Hall NPC Overlay (`res://scenes/guild_hall_ui.gd`)
## Strictly typed for Godot 4.8 (zero Variant `:=` inference).
## Features 2 Tabs:
##  - Tab 1 (Ganti Class Player): Switch among Knight, Barbarian, Ranger, Mage, Rogue for free.
##  - Tab 2 (Rekrut & Party Companion, Max 2 Slots): Shows all 5 classes with stats & `recruit_cost`.
##    Locked classes show `Rekrut (X Gold)` deducting from `InventoryManager.gold` and saving unlock
##    status in `PartyManager.unlocked_companions` across scenes (`Knight` starts unlocked for free).

signal closed_requested

const ICON_COIN: Texture2D = preload("res://assets/ui/icon_coin.svg")
const ICON_FALLBACK: Texture2D = preload("res://assets/ui/icon_melee.svg")

enum GuildTab {
	PLAYER_CLASS = 0,
	COMPANION_PARTY = 1,
}

var _active_tab: int = GuildTab.PLAYER_CLASS

var _modal_panel: PanelContainer = null
var _header_gold_label: Label = null
var _tab_class_btn: Button = null
var _tab_party_btn: Button = null
var _tab_class_container: VBoxContainer = null
var _tab_party_container: VBoxContainer = null

var _class_grid: GridContainer = null
var _class_card_styles: Dictionary = {}
var _class_select_btns: Dictionary = {}

var _party_header_label: Label = null
var _party_order_btn: Button = null
var _party_clear_btn: Button = null
var _slot_title_labels: Array[Label] = []
var _slot_sub_labels: Array[Label] = []
var _slot_icons: Array[TextureRect] = []
var _slot_dismiss_btns: Array[Button] = []

var _roster_status_labels: Dictionary = {}
var _roster_unlock_btns: Dictionary = {}
var _roster_add_btns: Dictionary = {}
var _roster_remove_btns: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()

	PartyManager.player_class_changed.connect(_on_party_state_changed_cls)
	PartyManager.companions_changed.connect(_on_party_companions_changed)
	PartyManager.unlocked_companions_changed.connect(_on_unlocked_companions_changed)
	PartyManager.command_mode_changed.connect(_on_command_mode_changed)
	InventoryManager.gold_changed.connect(_on_gold_changed)
	resized.connect(_update_responsive_size)
	if get_viewport() != null:
		get_viewport().size_changed.connect(_update_responsive_size)

	_update_responsive_size()
	_switch_tab(GuildTab.PLAYER_CLASS)
	refresh_ui()
	SaveManager.register_shop_or_guild_modal(self)
	AudioManager.bind_all_buttons_in(self)


func open_to_tab(tab_index: int = GuildTab.PLAYER_CLASS) -> void:
	_switch_tab(tab_index)
	_update_responsive_size()
	refresh_ui()


func _on_party_state_changed_cls(_cls: ClassProfile) -> void:
	if visible:
		refresh_ui()


func _on_party_companions_changed(_comps: Array[ClassProfile]) -> void:
	if visible:
		refresh_ui()


func _on_unlocked_companions_changed(_ids: Array[StringName]) -> void:
	if visible:
		refresh_ui()


func _on_command_mode_changed(_mode: int, _mode_name: String) -> void:
	if visible:
		refresh_ui()


func _on_gold_changed(_new_gold: int) -> void:
	if visible:
		refresh_ui()


func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.06, 0.68)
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

	_modal_panel = PanelContainer.new()
	_modal_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_modal_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_modal_panel.custom_minimum_size = Vector2(760.0, 488.0)
	var mstyle: StyleBoxFlat = StyleBoxFlat.new()
	mstyle.bg_color = Color(0.07, 0.09, 0.15, 0.96)
	mstyle.border_color = Color(0.86, 0.68, 0.32, 0.96)
	mstyle.set_border_width_all(2)
	mstyle.set_corner_radius_all(12)
	mstyle.shadow_color = Color(0.0, 0.0, 0.0, 0.68)
	mstyle.shadow_size = 14
	mstyle.content_margin_left = 16.0
	mstyle.content_margin_right = 16.0
	mstyle.content_margin_top = 12.0
	mstyle.content_margin_bottom = 12.0
	_modal_panel.add_theme_stylebox_override("panel", mstyle)
	safe_margin.add_child(_modal_panel)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 8)
	_modal_panel.add_child(root_vbox)

	# --- Pinned Top Header ---
	var header_row: HBoxContainer = HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 10)
	root_vbox.add_child(header_row)

	var title_col: VBoxContainer = VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 1)
	header_row.add_child(title_col)

	var title_lbl: Label = Label.new()
	title_lbl.text = "AULA GUILD PETUALANG — GUILD MASTER ALDRIC"
	title_lbl.add_theme_font_size_override("font_size", 16)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	title_col.add_child(title_lbl)

	var subtitle_lbl: Label = Label.new()
	subtitle_lbl.text = "\"Pilih spesialisasi bertarungmu atau rekrut rekan seperjuangan untuk ekspedisi hutan.\""
	subtitle_lbl.add_theme_font_size_override("font_size", 11)
	subtitle_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.92))
	title_col.add_child(subtitle_lbl)

	var gold_chip: PanelContainer = PanelContainer.new()
	gold_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var gstyle: StyleBoxFlat = StyleBoxFlat.new()
	gstyle.bg_color = Color(0.14, 0.11, 0.04, 0.92)
	gstyle.border_color = Color(0.95, 0.76, 0.28, 0.92)
	gstyle.set_border_width_all(1)
	gstyle.set_corner_radius_all(6)
	gstyle.content_margin_left = 9.0
	gstyle.content_margin_right = 10.0
	gstyle.content_margin_top = 4.0
	gstyle.content_margin_bottom = 4.0
	gold_chip.add_theme_stylebox_override("panel", gstyle)
	header_row.add_child(gold_chip)

	var gold_hbox: HBoxContainer = HBoxContainer.new()
	gold_hbox.add_theme_constant_override("separation", 6)
	gold_chip.add_child(gold_hbox)

	var coin_tex: TextureRect = TextureRect.new()
	coin_tex.custom_minimum_size = Vector2(17.0, 17.0)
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
	close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_btn.text = "Tutup [Esc]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func() -> void: closed_requested.emit())
	header_row.add_child(close_btn)

	# --- Pinned 2-Tab Bar ---
	var tab_row: HBoxContainer = HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	root_vbox.add_child(tab_row)

	_tab_class_btn = Button.new()
	_tab_class_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_class_btn.custom_minimum_size = Vector2(0.0, 34.0)
	_tab_class_btn.text = "1. Ganti Class Player (Gratis)"
	_tab_class_btn.focus_mode = Control.FOCUS_NONE
	_tab_class_btn.pressed.connect(func() -> void: _switch_tab(GuildTab.PLAYER_CLASS))
	tab_row.add_child(_tab_class_btn)

	_tab_party_btn = Button.new()
	_tab_party_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_party_btn.custom_minimum_size = Vector2(0.0, 34.0)
	_tab_party_btn.text = "2. Rekrut & Party Companion (Maks. 2 Slot)"
	_tab_party_btn.focus_mode = Control.FOCUS_NONE
	_tab_party_btn.pressed.connect(func() -> void: _switch_tab(GuildTab.COMPANION_PARTY))
	tab_row.add_child(_tab_party_btn)

	var sep: HSeparator = HSeparator.new()
	root_vbox.add_child(sep)

	# --- Scrollable Content Body ---
	var body_scroll: ScrollContainer = ScrollContainer.new()
	body_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	body_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	root_vbox.add_child(body_scroll)

	var scroll_inner: VBoxContainer = VBoxContainer.new()
	scroll_inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.add_child(scroll_inner)

	_build_player_class_tab(scroll_inner)
	_build_companion_party_tab(scroll_inner)

	var footer_lbl: Label = Label.new()
	footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer_lbl.text = "Companion yang sudah direkrut tetap TERBUKA selama sesi permainan lintas scene • Tekan [Q] untuk taktik ATTACK / FOLLOW"
	footer_lbl.add_theme_font_size_override("font_size", 11)
	footer_lbl.add_theme_color_override("font_color", Color(0.70, 0.76, 0.85))
	root_vbox.add_child(footer_lbl)


func _build_player_class_tab(parent_vbox: VBoxContainer) -> void:
	_tab_class_container = VBoxContainer.new()
	_tab_class_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_class_container.add_theme_constant_override("separation", 10)
	parent_vbox.add_child(_tab_class_container)

	var desc_lbl: Label = Label.new()
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.text = "Pilih Class utama Player secara GRATIS. Senjata & Tameng di Backpack otomatis disesuaikan dengan Class pilihanmu:"
	desc_lbl.add_theme_font_size_override("font_size", 12)
	desc_lbl.add_theme_color_override("font_color", Color(0.64, 0.90, 1.0))
	_tab_class_container.add_child(desc_lbl)

	_class_grid = GridContainer.new()
	_class_grid.columns = 5
	_class_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_class_grid.add_theme_constant_override("h_separation", 8)
	_class_grid.add_theme_constant_override("v_separation", 8)
	_tab_class_container.add_child(_class_grid)

	_class_card_styles.clear()
	_class_select_btns.clear()

	for cls: ClassProfile in PartyManager.get_all_classes():
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cstyle: StyleBoxFlat = StyleBoxFlat.new()
		cstyle.bg_color = Color(0.09, 0.12, 0.19, 0.94)
		cstyle.border_color = Color(0.40, 0.46, 0.60, 0.78)
		cstyle.set_border_width_all(2)
		cstyle.set_corner_radius_all(8)
		cstyle.content_margin_left = 10.0
		cstyle.content_margin_right = 10.0
		cstyle.content_margin_top = 10.0
		cstyle.content_margin_bottom = 10.0
		card.add_theme_stylebox_override("panel", cstyle)
		_class_grid.add_child(card)
		_class_card_styles[cls.class_id] = cstyle

		var cv: VBoxContainer = VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		var icon_frame: PanelContainer = PanelContainer.new()
		icon_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon_frame.custom_minimum_size = Vector2(46.0, 46.0)
		var if_style: StyleBoxFlat = StyleBoxFlat.new()
		if_style.bg_color = Color(0.06, 0.08, 0.13, 0.95)
		if_style.border_color = Color(0.82, 0.64, 0.30, 0.90)
		if_style.set_border_width_all(1)
		if_style.set_corner_radius_all(8)
		if_style.content_margin_left = 6.0
		if_style.content_margin_right = 6.0
		if_style.content_margin_top = 6.0
		if_style.content_margin_bottom = 6.0
		icon_frame.add_theme_stylebox_override("panel", if_style)
		cv.add_child(icon_frame)

		var ic: TextureRect = TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = cls.get_hud_icon() if cls.get_hud_icon() != null else ICON_FALLBACK
		icon_frame.add_child(ic)

		var cname: Label = Label.new()
		cname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cname.text = cls.display_name.to_upper()
		cname.add_theme_font_size_override("font_size", 14)
		cname.add_theme_color_override("font_color", Color(1.0, 0.93, 0.72))
		cv.add_child(cname)

		var base_dmg: int = roundi(cls.attack_profile.damage) if cls.attack_profile != null else 25
		var stats_lbl: Label = Label.new()
		stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stats_lbl.text = "HP: %d\nATK Dasar: %d\nSpeed: %.2f" % [
			roundi(cls.max_hp),
			base_dmg,
			cls.move_speed,
		]
		stats_lbl.add_theme_font_size_override("font_size", 11)
		stats_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
		cv.add_child(stats_lbl)

		var perk_lbl: Label = Label.new()
		perk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		perk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		perk_lbl.custom_minimum_size = Vector2(0.0, 32.0)
		perk_lbl.text = _format_class_perk(cls)
		perk_lbl.add_theme_font_size_override("font_size", 10)
		perk_lbl.add_theme_color_override("font_color", Color(0.55, 0.94, 0.80))
		cv.add_child(perk_lbl)

		var sel_btn: Button = Button.new()
		sel_btn.custom_minimum_size = Vector2(0.0, 30.0)
		sel_btn.focus_mode = Control.FOCUS_NONE
		sel_btn.add_theme_font_size_override("font_size", 11)
		var cls_capture: ClassProfile = cls
		sel_btn.pressed.connect(func() -> void:
			PartyManager.set_player_class(cls_capture)
			InventoryManager.notify_message(
				"Class Aktif: %s (Gratis)" % cls_capture.display_name,
				Color(1.0, 0.88, 0.42)
			)
			refresh_ui()
		)
		cv.add_child(sel_btn)
		_class_select_btns[cls.class_id] = sel_btn


func _build_companion_party_tab(parent_vbox: VBoxContainer) -> void:
	_tab_party_container = VBoxContainer.new()
	_tab_party_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_party_container.add_theme_constant_override("separation", 9)
	parent_vbox.add_child(_tab_party_container)

	# --- Active Party Slots Header & Controls ---
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 8)
	_tab_party_container.add_child(top_bar)

	_party_header_label = Label.new()
	_party_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_party_header_label.text = "FORMASI PARTY AKTIF (0 / 2 Slot)"
	_party_header_label.add_theme_font_size_override("font_size", 13)
	_party_header_label.add_theme_color_override("font_color", Color(0.52, 0.96, 0.78))
	top_bar.add_child(_party_header_label)

	_party_order_btn = Button.new()
	_party_order_btn.focus_mode = Control.FOCUS_NONE
	_party_order_btn.add_theme_font_size_override("font_size", 11)
	_party_order_btn.pressed.connect(func() -> void:
		PartyManager.toggle_command_mode()
		refresh_ui()
	)
	top_bar.add_child(_party_order_btn)

	_party_clear_btn = Button.new()
	_party_clear_btn.text = "Kosongkan Party"
	_party_clear_btn.focus_mode = Control.FOCUS_NONE
	_party_clear_btn.add_theme_font_size_override("font_size", 11)
	_party_clear_btn.pressed.connect(func() -> void:
		PartyManager.clear_companions()
		refresh_ui()
	)
	top_bar.add_child(_party_clear_btn)

	# --- 2 Active Party Slot Cards ---
	var slots_hbox: HBoxContainer = HBoxContainer.new()
	slots_hbox.add_theme_constant_override("separation", 10)
	_tab_party_container.add_child(slots_hbox)

	_slot_title_labels.clear()
	_slot_sub_labels.clear()
	_slot_icons.clear()
	_slot_dismiss_btns.clear()

	for s_idx: int in range(PartyManager.MAX_COMPANIONS):
		var spanel: PanelContainer = PanelContainer.new()
		spanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sstyle: StyleBoxFlat = StyleBoxFlat.new()
		sstyle.bg_color = Color(0.06, 0.09, 0.14, 0.92)
		sstyle.border_color = Color(0.38, 0.62, 0.54, 0.82)
		sstyle.set_border_width_all(1)
		sstyle.set_corner_radius_all(8)
		sstyle.content_margin_left = 10.0
		sstyle.content_margin_right = 10.0
		sstyle.content_margin_top = 6.0
		sstyle.content_margin_bottom = 6.0
		spanel.add_theme_stylebox_override("panel", sstyle)
		slots_hbox.add_child(spanel)

		var srow: HBoxContainer = HBoxContainer.new()
		srow.add_theme_constant_override("separation", 8)
		spanel.add_child(srow)

		var sic: TextureRect = TextureRect.new()
		sic.custom_minimum_size = Vector2(28.0, 28.0)
		sic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		srow.add_child(sic)
		_slot_icons.append(sic)

		var scol: VBoxContainer = VBoxContainer.new()
		scol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scol.add_theme_constant_override("separation", 1)
		srow.add_child(scol)

		var stitle: Label = Label.new()
		stitle.add_theme_font_size_override("font_size", 12)
		scol.add_child(stitle)
		_slot_title_labels.append(stitle)

		var ssub: Label = Label.new()
		ssub.add_theme_font_size_override("font_size", 10)
		ssub.add_theme_color_override("font_color", Color(0.70, 0.78, 0.88))
		scol.add_child(ssub)
		_slot_sub_labels.append(ssub)

		var dbtn: Button = Button.new()
		dbtn.text = "Keluarkan"
		dbtn.focus_mode = Control.FOCUS_NONE
		dbtn.add_theme_font_size_override("font_size", 11)
		var slot_capture: int = s_idx
		dbtn.pressed.connect(func() -> void:
			PartyManager.dismiss_companion_at(slot_capture)
			refresh_ui()
		)
		srow.add_child(dbtn)
		_slot_dismiss_btns.append(dbtn)

	# --- 5-Class Guild Companion Roster ---
	var roster_title: Label = Label.new()
	roster_title.text = "DAFTAR ANGGOTA GUILD (Rekrut 1x dengan Gold -> Bebas Keluar-Masuk Party):"
	roster_title.add_theme_font_size_override("font_size", 12)
	roster_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	_tab_party_container.add_child(roster_title)

	var roster_vbox: VBoxContainer = VBoxContainer.new()
	roster_vbox.add_theme_constant_override("separation", 6)
	_tab_party_container.add_child(roster_vbox)

	_roster_status_labels.clear()
	_roster_unlock_btns.clear()
	_roster_add_btns.clear()
	_roster_remove_btns.clear()

	for cls: ClassProfile in PartyManager.get_all_classes():
		var rpanel: PanelContainer = PanelContainer.new()
		var rstyle: StyleBoxFlat = StyleBoxFlat.new()
		rstyle.bg_color = Color(0.09, 0.12, 0.19, 0.90)
		rstyle.border_color = Color(0.34, 0.40, 0.54, 0.72)
		rstyle.set_border_width_all(1)
		rstyle.set_corner_radius_all(7)
		rstyle.content_margin_left = 10.0
		rstyle.content_margin_right = 10.0
		rstyle.content_margin_top = 6.0
		rstyle.content_margin_bottom = 6.0
		rpanel.add_theme_stylebox_override("panel", rstyle)
		roster_vbox.add_child(rpanel)

		var rrow: HBoxContainer = HBoxContainer.new()
		rrow.add_theme_constant_override("separation", 10)
		rpanel.add_child(rrow)

		var ric: TextureRect = TextureRect.new()
		ric.custom_minimum_size = Vector2(28.0, 28.0)
		ric.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ric.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ric.texture = cls.get_hud_icon() if cls.get_hud_icon() != null else ICON_FALLBACK
		rrow.add_child(ric)

		var info_col: VBoxContainer = VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.add_theme_constant_override("separation", 1)
		rrow.add_child(info_col)

		var base_dmg: int = roundi(cls.attack_profile.damage) if cls.attack_profile != null else 25
		var name_line: Label = Label.new()
		name_line.text = "%s   •   HP %d  |  ATK %d  |  Spd %.2f  |  Jarak AI %.1fm" % [
			cls.display_name,
			roundi(cls.max_hp),
			base_dmg,
			cls.move_speed,
			cls.preferred_range,
		]
		name_line.add_theme_font_size_override("font_size", 12)
		name_line.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
		info_col.add_child(name_line)

		var perk_line: Label = Label.new()
		perk_line.text = "Spesialisasi AI: %s" % _format_class_perk(cls)
		perk_line.add_theme_font_size_override("font_size", 10)
		perk_line.add_theme_color_override("font_color", Color(0.68, 0.84, 0.95))
		info_col.add_child(perk_line)

		var status_lbl: Label = Label.new()
		status_lbl.add_theme_font_size_override("font_size", 11)
		rrow.add_child(status_lbl)
		_roster_status_labels[cls.class_id] = status_lbl

		var cls_capture: ClassProfile = cls

		var unlock_btn: Button = Button.new()
		unlock_btn.custom_minimum_size = Vector2(142.0, 28.0)
		unlock_btn.text = "Rekrut (%d Gold)" % cls.recruit_cost
		unlock_btn.focus_mode = Control.FOCUS_NONE
		unlock_btn.add_theme_font_size_override("font_size", 11)
		unlock_btn.pressed.connect(func() -> void:
			PartyManager.purchase_companion_unlock(cls_capture)
			refresh_ui()
		)
		rrow.add_child(unlock_btn)
		_roster_unlock_btns[cls.class_id] = unlock_btn

		var add_btn: Button = Button.new()
		add_btn.custom_minimum_size = Vector2(114.0, 28.0)
		add_btn.text = "+ Masuk Party"
		add_btn.focus_mode = Control.FOCUS_NONE
		add_btn.add_theme_font_size_override("font_size", 11)
		add_btn.pressed.connect(func() -> void:
			PartyManager.recruit_companion(cls_capture)
			refresh_ui()
		)
		rrow.add_child(add_btn)
		_roster_add_btns[cls.class_id] = add_btn

		var rem_btn: Button = Button.new()
		rem_btn.custom_minimum_size = Vector2(78.0, 28.0)
		rem_btn.text = "- Keluar"
		rem_btn.focus_mode = Control.FOCUS_NONE
		rem_btn.add_theme_font_size_override("font_size", 11)
		rem_btn.pressed.connect(func() -> void:
			PartyManager.dismiss_companion_by_class(cls_capture.class_id)
			refresh_ui()
		)
		rrow.add_child(rem_btn)
		_roster_remove_btns[cls.class_id] = rem_btn


func _switch_tab(tab_idx: int) -> void:
	_active_tab = tab_idx
	if _tab_class_container != null:
		_tab_class_container.visible = (_active_tab == GuildTab.PLAYER_CLASS)
	if _tab_party_container != null:
		_tab_party_container.visible = (_active_tab == GuildTab.COMPANION_PARTY)
	_refresh_tab_button_styles()


func _refresh_tab_button_styles() -> void:
	if _tab_class_btn != null:
		var is_cls: bool = (_active_tab == GuildTab.PLAYER_CLASS)
		_tab_class_btn.add_theme_color_override(
			"font_color",
			Color(1.0, 0.92, 0.48) if is_cls else Color(0.75, 0.80, 0.88)
		)
	if _tab_party_btn != null:
		var is_pty: bool = (_active_tab == GuildTab.COMPANION_PARTY)
		_tab_party_btn.add_theme_color_override(
			"font_color",
			Color(0.52, 0.98, 0.80) if is_pty else Color(0.75, 0.80, 0.88)
		)


func _update_responsive_size() -> void:
	if _modal_panel == null or not is_inside_tree():
		return
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var avail_w: float = maxf(360.0, vp_size.x - 28.0)
	var avail_h: float = maxf(240.0, vp_size.y - 24.0)
	_modal_panel.custom_minimum_size = Vector2(
		minf(780.0, avail_w),
		minf(496.0, avail_h)
	)
	if _class_grid != null:
		_class_grid.columns = 5 if avail_w >= 690.0 else 3


func _format_class_perk(cls: ClassProfile) -> String:
	if cls == null:
		return ""
	if cls.can_parry:
		return "Tank Frontline • Shield Block & Parry"
	if cls.special_ability_id == &"heavy_cleave":
		return "Bruiser • Heavy Cleave (1.6x DMG + Stagger)"
	if cls.special_ability_id == &"smoke_bomb":
		return "Assassin • Smoke Bomb AoE + %d%% Bonus Crit" % roundi(cls.crit_chance_bonus * 100.0)
	if cls.class_id == &"mage":
		return "Caster • Arcane Orb Magic Jarak Jauh"
	return "Marksman • Busur Panah Presisi Jarak Jauh"


func refresh_ui() -> void:
	if _modal_panel == null:
		return
	_update_responsive_size()
	_refresh_tab_button_styles()

	if _header_gold_label != null:
		_header_gold_label.text = "%d Gold" % InventoryManager.gold

	# 1. Refresh Tab 1 (Player Class Cards)
	var active_cls: ClassProfile = PartyManager.player_class
	for cls: ClassProfile in PartyManager.get_all_classes():
		var is_current: bool = (active_cls != null and active_cls.class_id == cls.class_id)
		var cstyle: StyleBoxFlat = _class_card_styles.get(cls.class_id) as StyleBoxFlat
		if cstyle != null:
			if is_current:
				cstyle.border_color = Color(1.0, 0.84, 0.30, 1.0)
				cstyle.bg_color = Color(0.17, 0.14, 0.06, 0.95)
			else:
				cstyle.border_color = Color(0.38, 0.44, 0.58, 0.76)
				cstyle.bg_color = Color(0.09, 0.12, 0.19, 0.92)
		var sbtn: Button = _class_select_btns.get(cls.class_id) as Button
		if sbtn != null:
			sbtn.text = "SEDANG AKTIF" if is_current else "Pilih (Gratis)"
			sbtn.disabled = is_current

	# 2. Refresh Tab 2 (Active Party Slots & Companion Roster)
	var comps: Array[ClassProfile] = PartyManager.recruited_companions
	if _party_header_label != null:
		_party_header_label.text = "FORMASI PARTY AKTIF (%d / %d Slot)" % [
			comps.size(),
			PartyManager.MAX_COMPANIONS,
		]
	if _party_order_btn != null:
		_party_order_btn.text = "Taktik: %s [Q]" % PartyManager.get_command_mode_name()
	if _party_clear_btn != null:
		_party_clear_btn.disabled = comps.is_empty()

	for s_idx: int in range(PartyManager.MAX_COMPANIONS):
		if s_idx >= _slot_title_labels.size():
			break
		var stitle: Label = _slot_title_labels[s_idx]
		var ssub: Label = _slot_sub_labels[s_idx]
		var sic: TextureRect = _slot_icons[s_idx]
		var dbtn: Button = _slot_dismiss_btns[s_idx]
		if s_idx < comps.size() and comps[s_idx] != null:
			var cprof: ClassProfile = comps[s_idx]
			stitle.text = "Slot %d: %s" % [s_idx + 1, cprof.display_name]
			stitle.add_theme_color_override("font_color", Color(0.68, 0.98, 0.84))
			ssub.text = "HP %d • Spd %.2f • Range %.1fm" % [
				roundi(cprof.max_hp),
				cprof.move_speed,
				cprof.preferred_range,
			]
			sic.texture = cprof.get_hud_icon() if cprof.get_hud_icon() != null else ICON_FALLBACK
			sic.visible = true
			dbtn.visible = true
		else:
			stitle.text = "Slot %d: (Kosong)" % [s_idx + 1]
			stitle.add_theme_color_override("font_color", Color(0.56, 0.62, 0.72))
			ssub.text = "Pilih companion terbuka di bawah"
			sic.visible = false
			dbtn.visible = false

	var can_add_slot: bool = PartyManager.can_recruit()
	for cls: ClassProfile in PartyManager.get_all_classes():
		var unlocked: bool = PartyManager.is_companion_unlocked(cls.class_id)
		var count_in_party: int = PartyManager.get_recruited_count_for_class(cls.class_id)

		var status_lbl: Label = _roster_status_labels.get(cls.class_id) as Label
		var unlock_btn: Button = _roster_unlock_btns.get(cls.class_id) as Button
		var add_btn: Button = _roster_add_btns.get(cls.class_id) as Button
		var rem_btn: Button = _roster_remove_btns.get(cls.class_id) as Button

		if unlocked:
			if status_lbl != null:
				if count_in_party > 0:
					status_lbl.text = "TERBUKA (Aktif x%d)" % count_in_party
					status_lbl.add_theme_color_override("font_color", Color(0.46, 0.98, 0.74))
				else:
					status_lbl.text = "TERBUKA"
					status_lbl.add_theme_color_override("font_color", Color(0.62, 0.92, 0.76))
			if unlock_btn != null:
				unlock_btn.visible = false
			if add_btn != null:
				add_btn.visible = true
				add_btn.disabled = not can_add_slot
			if rem_btn != null:
				rem_btn.visible = true
				rem_btn.disabled = (count_in_party <= 0)
		else:
			var affordable: bool = (InventoryManager.gold >= cls.recruit_cost)
			if status_lbl != null:
				status_lbl.text = "Biaya: %d Gold" % cls.recruit_cost
				status_lbl.add_theme_color_override(
					"font_color",
					Color(1.0, 0.86, 0.40) if affordable else Color(1.0, 0.52, 0.48)
				)
			if unlock_btn != null:
				unlock_btn.visible = true
				unlock_btn.text = "Rekrut (%d Gold)" % cls.recruit_cost
				unlock_btn.modulate = Color.WHITE if affordable else Color(0.86, 0.72, 0.72, 0.92)
			if add_btn != null:
				add_btn.visible = false
			if rem_btn != null:
				rem_btn.visible = false
