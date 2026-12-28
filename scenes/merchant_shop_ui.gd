class_name MerchantShopUI
extends Control
## Village Merchant Shop Overlay (`res://scenes/merchant_shop_ui.gd`)
## Strictly typed for Godot 4.8 (zero Variant `:=` inference).
## Features 2 Tabs fully wired to `InventoryManager`:
##  - Tab Beli: Health Potion (20 Gold), Knight Shields (Round / Badge / Spiked),
##    and balanced Common & Rare class weapons. Checks Gold & Backpack space before buying.
##  - Tab Jual: Lists `InventoryManager.slots` with `gold_value`, `Jual 1` / `Jual Stack` buttons,
##    plus 1-click `"Jual Semua Jarahan (LOOT)"` selling all Skeleton Bones & Ancient Rubies at once.

signal closed_requested

const ICON_COIN: Texture2D = preload("res://assets/ui/icon_coin.svg")
const ICON_FALLBACK: Texture2D = preload("res://assets/ui/icon_melee.svg")

enum ShopTab {
	BUY = 0,
	SELL = 1,
}

var _active_tab: int = ShopTab.BUY
var _shop_catalog: Array[Dictionary] = []

var _modal_panel: PanelContainer = null
var _header_bag_label: Label = null
var _header_gold_label: Label = null
var _tab_buy_btn: Button = null
var _tab_sell_btn: Button = null

var _buy_container: VBoxContainer = null
var _buy_rows_vbox: VBoxContainer = null
var _buy_buttons: Array[Button] = []
var _buy_price_labels: Array[Label] = []

var _sell_container: VBoxContainer = null
var _sell_all_loot_btn: Button = null
var _sell_summary_label: Label = null
var _sell_rows_vbox: VBoxContainer = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_init_shop_catalog()
	_build_ui()

	InventoryManager.inventory_changed.connect(_on_inventory_changed)
	InventoryManager.gold_changed.connect(_on_gold_changed)
	PartyManager.player_class_changed.connect(_on_player_class_changed)
	resized.connect(_update_responsive_size)
	if get_viewport() != null:
		get_viewport().size_changed.connect(_update_responsive_size)

	_update_responsive_size()
	_switch_tab(ShopTab.BUY)
	refresh_ui()
	SaveManager.register_shop_or_guild_modal(self)
	AudioManager.bind_all_buttons_in(self)


func open_to_tab(tab_index: int = ShopTab.BUY) -> void:
	_switch_tab(tab_index)
	_update_responsive_size()
	refresh_ui()


func _on_inventory_changed() -> void:
	if visible:
		refresh_ui()


func _on_gold_changed(_new_gold: int) -> void:
	if visible:
		refresh_ui()


func _on_player_class_changed(_cls: ClassProfile) -> void:
	if visible:
		refresh_ui()


func _init_shop_catalog() -> void:
	_shop_catalog = [
		# Consumables
		{"item": InventoryManager.ITEM_HEALTH_POTION, "price": 20, "category": "Consumable"},
		# Knight Shields
		{"item": InventoryManager.ITEM_SHIELD_ROUND, "price": 40, "category": "Knight Shield"},
		{"item": InventoryManager.ITEM_SHIELD_BADGE, "price": 45, "category": "Knight Shield"},
		{"item": InventoryManager.ITEM_SHIELD_SPIKES, "price": 75, "category": "Knight Shield"},
		# Common Weapons
		{"item": InventoryManager.ITEM_IRON_SWORD, "price": 35, "category": "Common Weapon"},
		{"item": InventoryManager.ITEM_BATTLE_AXE, "price": 40, "category": "Common Weapon"},
		{"item": InventoryManager.ITEM_HUNTER_BOW, "price": 35, "category": "Common Weapon"},
		{"item": InventoryManager.ITEM_ARCANE_STAFF, "price": 35, "category": "Common Weapon"},
		{"item": InventoryManager.ITEM_IRON_DAGGER, "price": 35, "category": "Common Weapon"},
		# Rare Weapons
		{"item": InventoryManager.ITEM_ROYAL_BLADE, "price": 160, "category": "Rare Weapon"},
		{"item": InventoryManager.ITEM_BERSERKER_GREATAXE, "price": 175, "category": "Rare Weapon"},
		{"item": InventoryManager.ITEM_ELVEN_BOW, "price": 160, "category": "Rare Weapon"},
		{"item": InventoryManager.ITEM_ELDER_STAFF, "price": 165, "category": "Rare Weapon"},
		{"item": InventoryManager.ITEM_SHADOW_FANG, "price": 165, "category": "Rare Weapon"},
	]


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
	_modal_panel.custom_minimum_size = Vector2(740.0, 488.0)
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
	title_lbl.text = "KIOS DAGANG DESA — MERCHANT BRAMWELL"
	title_lbl.add_theme_font_size_override("font_size", 16)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	title_col.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "\"Ramuan segar, tameng tempaan baja, hingga senjata langka — atau tukar jarahan hutanmu dengan Gold!\""
	sub_lbl.add_theme_font_size_override("font_size", 11)
	sub_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.92))
	title_col.add_child(sub_lbl)

	var bag_chip: PanelContainer = PanelContainer.new()
	bag_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bstyle: StyleBoxFlat = StyleBoxFlat.new()
	bstyle.bg_color = Color(0.08, 0.12, 0.18, 0.92)
	bstyle.border_color = Color(0.54, 0.72, 0.90, 0.85)
	bstyle.set_border_width_all(1)
	bstyle.set_corner_radius_all(6)
	bstyle.content_margin_left = 9.0
	bstyle.content_margin_right = 9.0
	bstyle.content_margin_top = 4.0
	bstyle.content_margin_bottom = 4.0
	bag_chip.add_theme_stylebox_override("panel", bstyle)
	header_row.add_child(bag_chip)

	_header_bag_label = Label.new()
	_header_bag_label.text = "Tas: 0 / 20"
	_header_bag_label.add_theme_font_size_override("font_size", 12)
	_header_bag_label.add_theme_color_override("font_color", Color(0.76, 0.92, 1.0))
	bag_chip.add_child(_header_bag_label)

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

	_tab_buy_btn = Button.new()
	_tab_buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_buy_btn.custom_minimum_size = Vector2(0.0, 34.0)
	_tab_buy_btn.text = "1. Beli Perlengkapan & Potion"
	_tab_buy_btn.focus_mode = Control.FOCUS_NONE
	_tab_buy_btn.pressed.connect(func() -> void: _switch_tab(ShopTab.BUY))
	tab_row.add_child(_tab_buy_btn)

	_tab_sell_btn = Button.new()
	_tab_sell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_sell_btn.custom_minimum_size = Vector2(0.0, 34.0)
	_tab_sell_btn.text = "2. Jual Barang & Jarahan (Backpack)"
	_tab_sell_btn.focus_mode = Control.FOCUS_NONE
	_tab_sell_btn.pressed.connect(func() -> void: _switch_tab(ShopTab.SELL))
	tab_row.add_child(_tab_sell_btn)

	var sep: HSeparator = HSeparator.new()
	root_vbox.add_child(sep)

	# --- Tab 1: Buy Container (Scrollable Catalog) ---
	_buy_container = VBoxContainer.new()
	_buy_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_buy_container.add_theme_constant_override("separation", 6)
	root_vbox.add_child(_buy_container)

	var buy_scroll: ScrollContainer = ScrollContainer.new()
	buy_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	buy_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	buy_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_buy_container.add_child(buy_scroll)

	_buy_rows_vbox = VBoxContainer.new()
	_buy_rows_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy_rows_vbox.add_theme_constant_override("separation", 6)
	buy_scroll.add_child(_buy_rows_vbox)

	_build_buy_catalog_rows()

	# --- Tab 2: Sell Container (Pinned Quick-Sell Loot Bar + Scrollable Bag List) ---
	_sell_container = VBoxContainer.new()
	_sell_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sell_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sell_container.add_theme_constant_override("separation", 8)
	root_vbox.add_child(_sell_container)

	var quick_loot_bar: PanelContainer = PanelContainer.new()
	var ql_style: StyleBoxFlat = StyleBoxFlat.new()
	ql_style.bg_color = Color(0.14, 0.11, 0.04, 0.92)
	ql_style.border_color = Color(0.92, 0.72, 0.26, 0.90)
	ql_style.set_border_width_all(1)
	ql_style.set_corner_radius_all(8)
	ql_style.content_margin_left = 12.0
	ql_style.content_margin_right = 12.0
	ql_style.content_margin_top = 7.0
	ql_style.content_margin_bottom = 7.0
	quick_loot_bar.add_theme_stylebox_override("panel", ql_style)
	_sell_container.add_child(quick_loot_bar)

	var ql_hbox: HBoxContainer = HBoxContainer.new()
	ql_hbox.add_theme_constant_override("separation", 10)
	quick_loot_bar.add_child(ql_hbox)

	_sell_summary_label = Label.new()
	_sell_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sell_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sell_summary_label.text = "Jual cepat seluruh Skeleton Bone & Ancient Ruby di tas tanpa menyentuh senjata/potion:"
	_sell_summary_label.add_theme_font_size_override("font_size", 11)
	_sell_summary_label.add_theme_color_override("font_color", Color(0.96, 0.92, 0.78))
	ql_hbox.add_child(_sell_summary_label)

	_sell_all_loot_btn = Button.new()
	_sell_all_loot_btn.custom_minimum_size = Vector2(238.0, 32.0)
	_sell_all_loot_btn.text = "Jual Semua Jarahan (LOOT)"
	_sell_all_loot_btn.focus_mode = Control.FOCUS_NONE
	_sell_all_loot_btn.add_theme_font_size_override("font_size", 12)
	_sell_all_loot_btn.pressed.connect(func() -> void:
		InventoryManager.sell_all_loot_items()
		refresh_ui()
	)
	ql_hbox.add_child(_sell_all_loot_btn)

	var sell_scroll: ScrollContainer = ScrollContainer.new()
	sell_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sell_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sell_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sell_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_sell_container.add_child(sell_scroll)

	_sell_rows_vbox = VBoxContainer.new()
	_sell_rows_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sell_rows_vbox.add_theme_constant_override("separation", 6)
	sell_scroll.add_child(_sell_rows_vbox)

	var footer_lbl: Label = Label.new()
	footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer_lbl.text = " Barang yang dibeli langsung masuk ke Backpack [I / B] • Item yang sedang dipakai (Equipped) aman dari penjualan tak sengaja"
	footer_lbl.add_theme_font_size_override("font_size", 11)
	footer_lbl.add_theme_color_override("font_color", Color(0.70, 0.76, 0.85))
	root_vbox.add_child(footer_lbl)


func _build_buy_catalog_rows() -> void:
	_buy_buttons.clear()
	_buy_price_labels.clear()
	var last_cat: String = ""

	for entry: Dictionary in _shop_catalog:
		var item: ItemData = entry.get("item", null) as ItemData
		var price: int = int(entry.get("price", 0))
		var cat: String = String(entry.get("category", ""))
		if item == null:
			continue

		if cat != last_cat:
			last_cat = cat
			var cat_lbl: Label = Label.new()
			cat_lbl.text = "— %s —" % cat.to_upper()
			cat_lbl.add_theme_font_size_override("font_size", 11)
			cat_lbl.add_theme_color_override("font_color", Color(0.62, 0.90, 1.0))
			_buy_rows_vbox.add_child(cat_lbl)

		var row_panel: PanelContainer = PanelContainer.new()
		var rstyle: StyleBoxFlat = StyleBoxFlat.new()
		rstyle.bg_color = Color(0.08, 0.11, 0.18, 0.92)
		rstyle.border_color = item.get_rarity_color() * Color(1.0, 1.0, 1.0, 0.65)
		rstyle.set_border_width_all(1)
		rstyle.set_corner_radius_all(7)
		rstyle.content_margin_left = 10.0
		rstyle.content_margin_right = 10.0
		rstyle.content_margin_top = 6.0
		rstyle.content_margin_bottom = 6.0
		row_panel.add_theme_stylebox_override("panel", rstyle)
		_buy_rows_vbox.add_child(row_panel)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		row_panel.add_child(hbox)

		var icon_frame: PanelContainer = PanelContainer.new()
		icon_frame.custom_minimum_size = Vector2(38.0, 38.0)
		icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var if_style: StyleBoxFlat = StyleBoxFlat.new()
		if_style.bg_color = item.get_rarity_bg_color()
		if_style.border_color = item.get_rarity_color()
		if_style.set_border_width_all(2)
		if_style.set_corner_radius_all(6)
		if_style.content_margin_left = 4.0
		if_style.content_margin_right = 4.0
		if_style.content_margin_top = 4.0
		if_style.content_margin_bottom = 4.0
		icon_frame.add_theme_stylebox_override("panel", if_style)
		hbox.add_child(icon_frame)

		var ic: TextureRect = TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var tex: Texture2D = item.get_icon()
		ic.texture = tex if tex != null else ICON_FALLBACK
		icon_frame.add_child(ic)

		var info_col: VBoxContainer = VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.add_theme_constant_override("separation", 1)
		hbox.add_child(info_col)

		var title_line: Label = Label.new()
		title_line.text = "%s   [%s]" % [item.display_name, item.rarity]
		title_line.add_theme_font_size_override("font_size", 13)
		title_line.add_theme_color_override("font_color", item.get_rarity_color())
		info_col.add_child(title_line)

		var stat_line: Label = Label.new()
		stat_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stat_line.text = item.format_stats_summary().replace("\n", "  |  ")
		stat_line.add_theme_font_size_override("font_size", 11)
		stat_line.add_theme_color_override("font_color", Color(0.80, 0.87, 0.96))
		info_col.add_child(stat_line)

		var price_lbl: Label = Label.new()
		price_lbl.text = "%d Gold" % price
		price_lbl.add_theme_font_size_override("font_size", 12)
		hbox.add_child(price_lbl)
		_buy_price_labels.append(price_lbl)

		var item_capture: ItemData = item
		var price_capture: int = price
		var buy_btn: Button = Button.new()
		buy_btn.custom_minimum_size = Vector2(118.0, 30.0)
		buy_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy_btn.text = "Beli (%dg)" % price
		buy_btn.focus_mode = Control.FOCUS_NONE
		buy_btn.add_theme_font_size_override("font_size", 11)
		buy_btn.pressed.connect(func() -> void:
			InventoryManager.buy_shop_item(item_capture, price_capture, 1)
			refresh_ui()
		)
		hbox.add_child(buy_btn)
		_buy_buttons.append(buy_btn)


func _switch_tab(tab_idx: int) -> void:
	_active_tab = tab_idx
	if _buy_container != null:
		_buy_container.visible = (_active_tab == ShopTab.BUY)
	if _sell_container != null:
		_sell_container.visible = (_active_tab == ShopTab.SELL)
	_refresh_tab_styles()


func _refresh_tab_styles() -> void:
	if _tab_buy_btn != null:
		var is_buy: bool = (_active_tab == ShopTab.BUY)
		_tab_buy_btn.add_theme_color_override(
			"font_color",
			Color(1.0, 0.92, 0.48) if is_buy else Color(0.75, 0.80, 0.88)
		)
	if _tab_sell_btn != null:
		var is_sell: bool = (_active_tab == ShopTab.SELL)
		_tab_sell_btn.add_theme_color_override(
			"font_color",
			Color(0.52, 0.98, 0.80) if is_sell else Color(0.75, 0.80, 0.88)
		)


func _update_responsive_size() -> void:
	if _modal_panel == null or not is_inside_tree():
		return
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var avail_w: float = maxf(350.0, vp_size.x - 28.0)
	var avail_h: float = maxf(240.0, vp_size.y - 24.0)
	_modal_panel.custom_minimum_size = Vector2(
		minf(750.0, avail_w),
		minf(494.0, avail_h)
	)


func refresh_ui() -> void:
	if _modal_panel == null:
		return
	_update_responsive_size()
	_refresh_tab_styles()

	var used_slots: int = InventoryManager.get_used_slot_count()
	if _header_bag_label != null:
		_header_bag_label.text = "Tas: %d / %d" % [used_slots, InventoryManager.max_slots]
		_header_bag_label.add_theme_color_override(
			"font_color",
			Color(1.0, 0.54, 0.50) if used_slots >= InventoryManager.max_slots else Color(0.76, 0.92, 1.0)
		)
	if _header_gold_label != null:
		_header_gold_label.text = "%d Gold" % InventoryManager.gold

	# 1. Refresh Buy Catalog Affordability & Capacity indicators
	var row_idx: int = 0
	for entry: Dictionary in _shop_catalog:
		var item: ItemData = entry.get("item", null) as ItemData
		var price: int = int(entry.get("price", 0))
		if item == null:
			continue
		if row_idx < _buy_buttons.size() and row_idx < _buy_price_labels.size():
			var bbtn: Button = _buy_buttons[row_idx]
			var plbl: Label = _buy_price_labels[row_idx]
			var has_gold: bool = (InventoryManager.gold >= price)
			var can_fit: bool = InventoryManager.can_fit_item(item, 1)
			plbl.add_theme_color_override(
				"font_color",
				Color(1.0, 0.88, 0.40) if has_gold else Color(1.0, 0.50, 0.46)
			)
			if not can_fit:
				bbtn.text = "Tas Penuh"
				bbtn.modulate = Color(0.85, 0.68, 0.68, 0.90)
			elif not has_gold:
				bbtn.text = "Beli (%dg)" % price
				bbtn.modulate = Color(0.86, 0.72, 0.72, 0.90)
			else:
				bbtn.text = "Beli (%dg)" % price
				bbtn.modulate = Color.WHITE
		row_idx += 1

	# 2. Refresh Sell Tab (Quick-Sell All Loot + Individual Bag Slots)
	_rebuild_sell_rows()


func _rebuild_sell_rows() -> void:
	if _sell_rows_vbox == null:
		return
	for child: Node in _sell_rows_vbox.get_children():
		child.queue_free()

	var loot_info: Dictionary = InventoryManager.get_total_loot_sell_info()
	var loot_count: int = int(loot_info.get("count", 0))
	var loot_gold: int = int(loot_info.get("gold", 0))
	if _sell_all_loot_btn != null:
		if loot_count > 0:
			_sell_all_loot_btn.text = "Jual Semua Jarahan (LOOT) +%dg" % loot_gold
			_sell_all_loot_btn.disabled = false
			_sell_all_loot_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.44))
		else:
			_sell_all_loot_btn.text = "Jual Semua Jarahan (LOOT)"
			_sell_all_loot_btn.disabled = true
			_sell_all_loot_btn.remove_theme_color_override("font_color")
	if _sell_summary_label != null:
		if loot_count > 0:
			_sell_summary_label.text = "Terdapat %d item Jarahan (Skeleton Bone / Ancient Ruby) senilai +%d Gold:" % [
				loot_count,
				loot_gold,
			]
		else:
			_sell_summary_label.text = "Tidak ada item kategori Jarahan (LOOT) di Backpack saat ini."

	var occupied_found: int = 0
	for slot_idx: int in range(InventoryManager.slots.size()):
		var item: ItemData = InventoryManager.get_slot_item(slot_idx)
		var qty: int = InventoryManager.get_slot_qty(slot_idx)
		if item == null or qty <= 0:
			continue
		occupied_found += 1

		var unit_val: int = maxi(1, item.gold_value)
		var stack_val: int = unit_val * qty

		var row_panel: PanelContainer = PanelContainer.new()
		var rstyle: StyleBoxFlat = StyleBoxFlat.new()
		rstyle.bg_color = Color(0.08, 0.11, 0.18, 0.92)
		rstyle.border_color = item.get_rarity_color() * Color(1.0, 1.0, 1.0, 0.72)
		rstyle.set_border_width_all(1)
		rstyle.set_corner_radius_all(7)
		rstyle.content_margin_left = 10.0
		rstyle.content_margin_right = 10.0
		rstyle.content_margin_top = 6.0
		rstyle.content_margin_bottom = 6.0
		row_panel.add_theme_stylebox_override("panel", rstyle)
		_sell_rows_vbox.add_child(row_panel)

		var hbox: HBoxContainer = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 10)
		row_panel.add_child(hbox)

		var icon_frame: PanelContainer = PanelContainer.new()
		icon_frame.custom_minimum_size = Vector2(36.0, 36.0)
		icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var if_style: StyleBoxFlat = StyleBoxFlat.new()
		if_style.bg_color = item.get_rarity_bg_color()
		if_style.border_color = item.get_rarity_color()
		if_style.set_border_width_all(2)
		if_style.set_corner_radius_all(6)
		if_style.content_margin_left = 4.0
		if_style.content_margin_right = 4.0
		if_style.content_margin_top = 4.0
		if_style.content_margin_bottom = 4.0
		icon_frame.add_theme_stylebox_override("panel", if_style)
		hbox.add_child(icon_frame)

		var ic: TextureRect = TextureRect.new()
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var tex: Texture2D = item.get_icon()
		ic.texture = tex if tex != null else ICON_FALLBACK
		icon_frame.add_child(ic)

		var info_col: VBoxContainer = VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.add_theme_constant_override("separation", 1)
		hbox.add_child(info_col)

		var qty_tag: String = " (x%d)" % qty if qty > 1 else ""
		var name_lbl: Label = Label.new()
		name_lbl.text = "%s%s   •   %s" % [item.display_name, qty_tag, item.get_type_label()]
		name_lbl.add_theme_font_size_override("font_size", 13)
		name_lbl.add_theme_color_override("font_color", item.get_rarity_color())
		info_col.add_child(name_lbl)

		var val_lbl: Label = Label.new()
		if qty > 1:
			val_lbl.text = "Nilai Jual: %d Gold / pcs  (Total Stack: +%d Gold)" % [unit_val, stack_val]
		else:
			val_lbl.text = "Nilai Jual: +%d Gold" % unit_val
		val_lbl.add_theme_font_size_override("font_size", 11)
		val_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
		info_col.add_child(val_lbl)

		var slot_capture: int = slot_idx
		var qty_capture: int = qty

		var sell_one_btn: Button = Button.new()
		sell_one_btn.custom_minimum_size = Vector2(104.0, 29.0)
		sell_one_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sell_one_btn.text = "Jual 1 (+%dg)" % unit_val
		sell_one_btn.focus_mode = Control.FOCUS_NONE
		sell_one_btn.add_theme_font_size_override("font_size", 11)
		sell_one_btn.pressed.connect(func() -> void:
			InventoryManager.sell_slot_item(slot_capture, 1)
			refresh_ui()
		)
		hbox.add_child(sell_one_btn)

		var sell_stack_btn: Button = Button.new()
		sell_stack_btn.custom_minimum_size = Vector2(126.0, 29.0)
		sell_stack_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sell_stack_btn.text = "Jual Stack (+%dg)" % stack_val
		sell_stack_btn.disabled = (qty <= 1)
		sell_stack_btn.focus_mode = Control.FOCUS_NONE
		sell_stack_btn.add_theme_font_size_override("font_size", 11)
		sell_stack_btn.pressed.connect(func() -> void:
			InventoryManager.sell_slot_item(slot_capture, qty_capture)
			refresh_ui()
		)
		hbox.add_child(sell_stack_btn)

	if occupied_found == 0:
		var empty_lbl: Label = Label.new()
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.text = "\nBackpack kosong.\nKalahkan Skeleton atau buka Peti Emas di Forest Outskirts untuk membawa pulang jarahan!"
		empty_lbl.add_theme_font_size_override("font_size", 13)
		empty_lbl.add_theme_color_override("font_color", Color(0.68, 0.74, 0.84))
		_sell_rows_vbox.add_child(empty_lbl)
	AudioManager.bind_all_buttons_in(_sell_rows_vbox)
