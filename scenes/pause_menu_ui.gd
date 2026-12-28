class_name PauseMenuUI
extends CanvasLayer
## Modular Pause Menu Overlay (`res://scenes/pause_menu_ui.gd`, Godot 4.8 Strict Typing)
## Styled consistently with `BackpackUI` and `GuildHallUI` (dark translucent slate + gold accents).
## Features:
##  - High CanvasLayer (layer = 90) with `PROCESS_MODE_ALWAYS` so UI responds while `get_tree().paused = true`
##  - Responsive `MarginContainer` + `ScrollContainer` layout safe for small 883x496 Embedded Game windows
##  - Resume (`[Esc]`), Control Summary, Lightweight Settings (Screen Shake toggle + Master Volume slider),
##    conditional "Kembali ke Desa Oakvale" (`forest_outskirts`, `guild_interior`, `demo_arena`), and Quit Game
##  - Always restores `get_tree().paused = false` on close, scene transition, or `_exit_tree()`

signal pause_state_changed(is_paused: bool)

const VILLAGE_HUB_SCENE_PATH: String = "res://scenes/village_hub.tscn"
const MAIN_MENU_SCENE_PATH: String = "res://scenes/main_menu.tscn"

@export var show_return_to_village: bool = false

var _is_open: bool = false
var _is_transitioning: bool = false
var _syncing_controls: bool = false

var _root_control: Control = null
var _modal_panel: PanelContainer = null
var _save_game_btn: Button = null
var _return_village_btn: Button = null
var _main_menu_btn: Button = null
var _save_feedback_tween: Tween = null
var _shake_toggle_btn: CheckButton = null
var _bus_sliders: Dictionary = {}
var _bus_value_labels: Dictionary = {}
var _bus_mute_btns: Dictionary = {}


func _ready() -> void:
	name = "PauseMenuUI"
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS

	_build_ui()
	_apply_return_button_visibility()
	_reset_save_button_label()
	_sync_settings_ui()

	AudioManager.audio_settings_changed.connect(_on_audio_settings_changed)
	if get_viewport() != null:
		get_viewport().size_changed.connect(_update_responsive_modal_size)
	_update_responsive_modal_size()


func _on_audio_settings_changed() -> void:
	if not _syncing_controls:
		_sync_settings_ui()


func _exit_tree() -> void:
	if _is_open and get_tree() != null:
		get_tree().paused = false
	_is_open = false


func setup(allow_return_to_village: bool) -> void:
	show_return_to_village = allow_return_to_village
	_apply_return_button_visibility()


func is_menu_open() -> bool:
	return _is_open


func open_menu() -> void:
	if _is_open or _is_transitioning:
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	_is_open = true
	if _root_control != null:
		_root_control.visible = true
	_apply_return_button_visibility()
	_reset_save_button_label()
	_sync_settings_ui()
	_update_responsive_modal_size()
	Engine.time_scale = 1.0
	tree.paused = true
	pause_state_changed.emit(true)


func close_menu() -> void:
	if not _is_open:
		return
	_is_open = false
	if _root_control != null:
		_root_control.visible = false
	var tree: SceneTree = get_tree()
	if tree != null:
		tree.paused = false
	pause_state_changed.emit(false)


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open or _is_transitioning:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo and kev.physical_keycode == KEY_ESCAPE:
			close_menu()
			get_viewport().set_input_as_handled()


func _apply_return_button_visibility() -> void:
	if _return_village_btn != null:
		_return_village_btn.visible = show_return_to_village


func _build_ui() -> void:
	_root_control = Control.new()
	_root_control.name = "PauseOverlayRoot"
	_root_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root_control.visible = false
	add_child(_root_control)

	# Dimmed translucent backdrop (blocks gameplay clicks while paused)
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.06, 0.72)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_root_control.add_child(backdrop)

	var safe_margin: MarginContainer = MarginContainer.new()
	safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_margin.add_theme_constant_override("margin_left", 14)
	safe_margin.add_theme_constant_override("margin_right", 14)
	safe_margin.add_theme_constant_override("margin_top", 12)
	safe_margin.add_theme_constant_override("margin_bottom", 12)
	_root_control.add_child(safe_margin)

	_modal_panel = PanelContainer.new()
	_modal_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_modal_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_modal_panel.custom_minimum_size = Vector2(520.0, 448.0)

	var mstyle: StyleBoxFlat = StyleBoxFlat.new()
	mstyle.bg_color = Color(0.07, 0.09, 0.15, 0.96)
	mstyle.border_color = Color(0.86, 0.68, 0.32, 0.96)
	mstyle.set_border_width_all(2)
	mstyle.set_corner_radius_all(12)
	mstyle.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	mstyle.shadow_size = 16
	mstyle.content_margin_left = 18.0
	mstyle.content_margin_right = 18.0
	mstyle.content_margin_top = 14.0
	mstyle.content_margin_bottom = 14.0
	_modal_panel.add_theme_stylebox_override("panel", mstyle)
	safe_margin.add_child(_modal_panel)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 10)
	_modal_panel.add_child(root_vbox)

	# --- Pinned Top Header ---
	var header_vbox: VBoxContainer = VBoxContainer.new()
	header_vbox.add_theme_constant_override("separation", 2)
	root_vbox.add_child(header_vbox)

	var title_lbl: Label = Label.new()
	title_lbl.text = "PAUSE MENU"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.95))
	title_lbl.add_theme_constant_override("outline_size", 3)
	header_vbox.add_child(title_lbl)

	var subtitle_lbl: Label = Label.new()
	subtitle_lbl.text = "Permainan dijeda — Tekan [Esc] untuk melanjutkan"
	subtitle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_lbl.add_theme_font_size_override("font_size", 11)
	subtitle_lbl.add_theme_color_override("font_color", Color(0.74, 0.80, 0.90))
	header_vbox.add_child(subtitle_lbl)

	var top_sep: HSeparator = HSeparator.new()
	root_vbox.add_child(top_sep)

	# --- Responsive Scrollable Body ---
	var body_scroll: ScrollContainer = ScrollContainer.new()
	body_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	root_vbox.add_child(body_scroll)

	var content_vbox: VBoxContainer = VBoxContainer.new()
	content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vbox.add_theme_constant_override("separation", 10)
	body_scroll.add_child(content_vbox)

	# 1. Primary Action Buttons
	var actions_vbox: VBoxContainer = VBoxContainer.new()
	actions_vbox.add_theme_constant_override("separation", 6)
	content_vbox.add_child(actions_vbox)

	var resume_btn: Button = _create_menu_button(
		"Lanjutkan  [Esc]",
		Color(0.18, 0.14, 0.06, 0.95),
		Color(0.96, 0.78, 0.30, 0.98),
		Color(1.0, 0.94, 0.68)
	)
	resume_btn.pressed.connect(_on_resume_pressed)
	actions_vbox.add_child(resume_btn)

	_save_game_btn = _create_menu_button(
		"Simpan Game",
		Color(0.07, 0.16, 0.12, 0.95),
		Color(0.40, 0.88, 0.62, 0.95),
		Color(0.84, 1.0, 0.90)
	)
	_save_game_btn.pressed.connect(_on_save_game_pressed)
	actions_vbox.add_child(_save_game_btn)

	_return_village_btn = _create_menu_button(
		"Kembali ke Desa Oakvale",
		Color(0.09, 0.14, 0.22, 0.95),
		Color(0.46, 0.76, 0.92, 0.92),
		Color(0.84, 0.95, 1.0)
	)
	_return_village_btn.pressed.connect(_on_return_to_village_pressed)
	actions_vbox.add_child(_return_village_btn)

	_main_menu_btn = _create_menu_button(
		"Kembali ke Main Menu",
		Color(0.11, 0.11, 0.20, 0.95),
		Color(0.72, 0.66, 0.92, 0.92),
		Color(0.92, 0.90, 1.0)
	)
	_main_menu_btn.pressed.connect(_on_return_to_main_menu_pressed)
	actions_vbox.add_child(_main_menu_btn)

	var quit_btn: Button = _create_menu_button(
		"Keluar Game",
		Color(0.18, 0.07, 0.08, 0.94),
		Color(0.86, 0.34, 0.32, 0.92),
		Color(1.0, 0.78, 0.76)
	)
	quit_btn.pressed.connect(_on_quit_pressed)
	actions_vbox.add_child(quit_btn)

	# 2. Pengaturan Audio & Layar (Screen Shake + Master / BGM / SFX Volume & Mute)
	var settings_card: PanelContainer = _create_section_card("PENGATURAN AUDIO & LAYAR")
	content_vbox.add_child(settings_card)

	var settings_body: VBoxContainer = settings_card.get_node("SectionVBox") as VBoxContainer

	var shake_row: HBoxContainer = HBoxContainer.new()
	shake_row.add_theme_constant_override("separation", 8)
	settings_body.add_child(shake_row)

	var shake_lbl: Label = Label.new()
	shake_lbl.text = "Screen Shake (Getaran Kamera)"
	shake_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shake_lbl.add_theme_font_size_override("font_size", 12)
	shake_lbl.add_theme_color_override("font_color", Color(0.90, 0.93, 0.98))
	shake_row.add_child(shake_lbl)

	_shake_toggle_btn = CheckButton.new()
	_shake_toggle_btn.text = "Aktif"
	_shake_toggle_btn.focus_mode = Control.FOCUS_NONE
	_shake_toggle_btn.add_theme_font_size_override("font_size", 12)
	_shake_toggle_btn.toggled.connect(_on_screen_shake_toggled)
	shake_row.add_child(_shake_toggle_btn)

	_bus_sliders.clear()
	_bus_value_labels.clear()
	_bus_mute_btns.clear()
	_add_audio_bus_control_row(settings_body, "Master Volume", AudioManager.BUS_MASTER)
	_add_audio_bus_control_row(settings_body, "Musik (BGM)", AudioManager.BUS_BGM)
	_add_audio_bus_control_row(settings_body, "Efek Suara (SFX)", AudioManager.BUS_SFX)

	# 3. Ringkasan Kontrol
	var controls_card: PanelContainer = _create_section_card("RINGKASAN KONTROL")
	content_vbox.add_child(controls_card)

	var controls_body: VBoxContainer = controls_card.get_node("SectionVBox") as VBoxContainer
	var ctrl_grid: GridContainer = GridContainer.new()
	ctrl_grid.columns = 2
	ctrl_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctrl_grid.add_theme_constant_override("h_separation", 14)
	ctrl_grid.add_theme_constant_override("v_separation", 4)
	controls_body.add_child(ctrl_grid)

	var control_entries: Array[Array] = [
		["WASD / Panah", "Gerak Karakter"],
		["Tap Shift", "Dodge / Roll (I-Frame)"],
		["Hold Shift", "Lari / Sprint"],
		["Space", "Lompat"],
		["LMB", "Serang / Tembak / Cast"],
		["RMB", "Parry / Aim / Skill Class"],
		["F", "Interaksi (NPC / Peti / Portal)"],
		["I / B", "Backpack & Equipment"],
		["Q", "Taktik Companion (Attack/Follow)"],
	]
	for entry: Array in control_entries:
		var key_text: String = String(entry[0])
		var desc_text: String = String(entry[1])

		var key_lbl: Label = Label.new()
		key_lbl.text = key_text
		key_lbl.add_theme_font_size_override("font_size", 11)
		key_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
		ctrl_grid.add_child(key_lbl)

		var desc_lbl: Label = Label.new()
		desc_lbl.text = desc_text
		desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_lbl.add_theme_font_size_override("font_size", 11)
		desc_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94))
		ctrl_grid.add_child(desc_lbl)

	AudioManager.bind_all_buttons_in(_root_control)


func _add_audio_bus_control_row(parent_vbox: VBoxContainer, label_text: String, bus_name: StringName) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent_vbox.add_child(row)

	var name_lbl: Label = Label.new()
	name_lbl.text = label_text
	name_lbl.custom_minimum_size = Vector2(112.0, 0.0)
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.add_theme_color_override("font_color", Color(0.90, 0.93, 0.98))
	row.add_child(name_lbl)

	var slider: HSlider = HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = AudioManager.get_bus_volume_percent(bus_name)
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(new_val: float) -> void:
		_on_bus_volume_slider_changed(bus_name, new_val)
	)
	row.add_child(slider)

	var val_lbl: Label = Label.new()
	val_lbl.custom_minimum_size = Vector2(40.0, 0.0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 11)
	val_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
	row.add_child(val_lbl)

	var mute_btn: Button = Button.new()
	mute_btn.custom_minimum_size = Vector2(54.0, 24.0)
	mute_btn.focus_mode = Control.FOCUS_NONE
	mute_btn.add_theme_font_size_override("font_size", 10)
	mute_btn.pressed.connect(func() -> void:
		var next_muted: bool = not AudioManager.is_bus_muted(bus_name)
		AudioManager.set_bus_muted(bus_name, next_muted, true)
		_sync_settings_ui()
	)
	row.add_child(mute_btn)

	_bus_sliders[bus_name] = slider
	_bus_value_labels[bus_name] = val_lbl
	_bus_mute_btns[bus_name] = mute_btn


func _create_menu_button(
	text_label: String,
	bg_col: Color,
	border_col: Color,
	font_col: Color
) -> Button:
	var btn: Button = Button.new()
	btn.text = text_label
	btn.custom_minimum_size = Vector2(0.0, 34.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.96))

	var normal_style: StyleBoxFlat = StyleBoxFlat.new()
	normal_style.bg_color = bg_col
	normal_style.border_color = border_col
	normal_style.set_border_width_all(1)
	normal_style.set_corner_radius_all(7)
	normal_style.content_margin_left = 12.0
	normal_style.content_margin_right = 12.0
	normal_style.content_margin_top = 6.0
	normal_style.content_margin_bottom = 6.0

	var hover_style: StyleBoxFlat = normal_style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color(
		minf(1.0, bg_col.r + 0.08),
		minf(1.0, bg_col.g + 0.08),
		minf(1.0, bg_col.b + 0.08),
		0.98
	)
	hover_style.set_border_width_all(2)

	var pressed_style: StyleBoxFlat = normal_style.duplicate() as StyleBoxFlat
	pressed_style.bg_color = Color(
		maxf(0.0, bg_col.r - 0.04),
		maxf(0.0, bg_col.g - 0.04),
		maxf(0.0, bg_col.b - 0.04),
		0.98
	)

	btn.add_theme_stylebox_override("normal", normal_style)
	btn.add_theme_stylebox_override("hover", hover_style)
	btn.add_theme_stylebox_override("pressed", pressed_style)
	return btn


func _create_section_card(section_title: String) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var cstyle: StyleBoxFlat = StyleBoxFlat.new()
	cstyle.bg_color = Color(0.05, 0.07, 0.12, 0.90)
	cstyle.border_color = Color(0.54, 0.44, 0.24, 0.72)
	cstyle.set_border_width_all(1)
	cstyle.set_corner_radius_all(8)
	cstyle.content_margin_left = 12.0
	cstyle.content_margin_right = 12.0
	cstyle.content_margin_top = 8.0
	cstyle.content_margin_bottom = 8.0
	card.add_theme_stylebox_override("panel", cstyle)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.name = "SectionVBox"
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var lbl: Label = Label.new()
	lbl.text = section_title
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.62, 0.90, 1.0))
	vbox.add_child(lbl)

	return card


func _update_responsive_modal_size() -> void:
	if _modal_panel == null or not is_inside_tree():
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var avail_w: float = maxf(320.0, vp_size.x - 28.0)
	var avail_h: float = maxf(220.0, vp_size.y - 24.0)
	_modal_panel.custom_minimum_size = Vector2(
		minf(520.0, avail_w),
		minf(448.0, avail_h)
	)


func _sync_settings_ui() -> void:
	_syncing_controls = true
	if _shake_toggle_btn != null:
		var shake_on: bool = HitFeedback.screen_shake_enabled
		_shake_toggle_btn.button_pressed = shake_on
		_shake_toggle_btn.text = "Aktif" if shake_on else "Nonaktif"

	var buses: Array[StringName] = [
		AudioManager.BUS_MASTER,
		AudioManager.BUS_BGM,
		AudioManager.BUS_SFX,
	]
	for bus_name: StringName in buses:
		var pct: float = AudioManager.get_bus_volume_percent(bus_name)
		var is_muted: bool = AudioManager.is_bus_muted(bus_name)
		var slider: HSlider = _bus_sliders.get(bus_name, null) as HSlider
		if slider != null:
			slider.value = roundf(pct)
		var val_lbl: Label = _bus_value_labels.get(bus_name, null) as Label
		if val_lbl != null:
			val_lbl.text = "MUTE" if is_muted else ("%d%%" % roundi(pct))
			val_lbl.add_theme_color_override(
				"font_color",
				Color(1.0, 0.50, 0.46) if is_muted else Color(1.0, 0.88, 0.46)
			)
		var mute_btn: Button = _bus_mute_btns.get(bus_name, null) as Button
		if mute_btn != null:
			mute_btn.text = "Mute" if is_muted else "Aktif"
			mute_btn.add_theme_color_override(
				"font_color",
				Color(1.0, 0.56, 0.52) if is_muted else Color(0.56, 0.96, 0.72)
			)
	_syncing_controls = false


func _on_screen_shake_toggled(toggled_on: bool) -> void:
	if _syncing_controls:
		return
	HitFeedback.screen_shake_enabled = toggled_on
	if _shake_toggle_btn != null:
		_shake_toggle_btn.text = "Aktif" if toggled_on else "Nonaktif"


func _on_bus_volume_slider_changed(bus_name: StringName, new_value: float) -> void:
	var pct: float = clampf(new_value, 0.0, 100.0)
	var val_lbl: Label = _bus_value_labels.get(bus_name, null) as Label
	if val_lbl != null:
		val_lbl.text = "%d%%" % roundi(pct)
		val_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
	if _syncing_controls:
		return
	AudioManager.set_bus_volume_percent(bus_name, pct, true)


func _on_resume_pressed() -> void:
	close_menu()


func _reset_save_button_label() -> void:
	if _save_feedback_tween != null and _save_feedback_tween.is_valid():
		_save_feedback_tween.kill()
		_save_feedback_tween = null
	if _save_game_btn != null:
		_save_game_btn.text = "Simpan Game"
		_save_game_btn.add_theme_color_override("font_color", Color(0.84, 1.0, 0.90))


func _on_save_game_pressed() -> void:
	if _is_transitioning or _save_game_btn == null:
		return
	var saved_ok: bool = SaveManager.save_game("manual")
	_save_game_btn.text = "Tersimpan!" if saved_ok else "Gagal Menyimpan!"
	_save_game_btn.add_theme_color_override(
		"font_color",
		Color(1.0, 0.94, 0.56) if saved_ok else Color(1.0, 0.56, 0.52)
	)
	if _save_feedback_tween != null and _save_feedback_tween.is_valid():
		_save_feedback_tween.kill()
	_save_feedback_tween = create_tween()
	_save_feedback_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_save_feedback_tween.tween_interval(1.45)
	_save_feedback_tween.tween_callback(_reset_save_button_label)


func _on_return_to_village_pressed() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	var tree: SceneTree = get_tree()
	if tree == null:
		return

	_is_open = false
	if _root_control != null:
		_root_control.visible = false
	tree.paused = false
	Engine.time_scale = 1.0
	pause_state_changed.emit(false)

	PartyManager.next_spawn_point = &"plaza"
	PartyManager.pending_spawn_tag = &"plaza"

	var fade_rect: ColorRect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0.02, 0.02, 0.04, 0.0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fade_rect)

	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(fade_rect, "color:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if get_tree() != null:
			get_tree().paused = false
			_change_scene_after_fade(VILLAGE_HUB_SCENE_PATH, fade_rect)
	)


func _on_return_to_main_menu_pressed() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	var tree: SceneTree = get_tree()
	if tree == null:
		return

	SaveManager.save_game("auto")

	_is_open = false
	if _root_control != null:
		_root_control.visible = false
	Engine.time_scale = 1.0
	tree.paused = false
	pause_state_changed.emit(false)

	var fade_rect: ColorRect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0.02, 0.02, 0.04, 0.0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(fade_rect)

	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(fade_rect, "color:a", 1.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if get_tree() != null:
			get_tree().paused = false
			_change_scene_after_fade(MAIN_MENU_SCENE_PATH, fade_rect)
	)


func _change_scene_after_fade(path: String, fade_rect: ColorRect) -> void:
	var tree: SceneTree = get_tree()
	var result: Error = tree.change_scene_to_file(path)
	if result != OK:
		_is_transitioning = false
		fade_rect.queue_free()
		tree.paused = false
		Engine.time_scale = 1.0
		push_error("Gagal membuka %s: %s" % [path, error_string(result)])


func _on_quit_pressed() -> void:
	var tree: SceneTree = get_tree()
	_is_open = false
	if tree != null:
		tree.paused = false
		tree.quit()
