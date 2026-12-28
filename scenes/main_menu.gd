extends Node3D
## Main Menu / Title Screen (`res://scenes/main_menu.tscn`, Godot 4.8 Strict Typing)
## Renders Oakvale Village live in the background with a gentle orbiting diorama camera.
## While active, Player input, gameplay HUD, Mini Party Bar, Backpack, and auto-saves are disabled.

const VILLAGE_HUB_SCENE: PackedScene = preload("res://scenes/village_hub.tscn")
const VILLAGE_HUB_SCENE_PATH: String = "res://scenes/village_hub.tscn"

var _diorama_world: Node3D = null
var _diorama_camera: Camera3D = null
var _title_layer: CanvasLayer = null

var _cam_time: float = 0.0
var _is_transitioning: bool = false

var _left_vignette: TextureRect = null
var _content_margin: MarginContainer = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _menu_card: PanelContainer = null

var _continue_btn: Button = null
var _continue_sub_label: Label = null
var _new_game_btn: Button = null
var _quit_btn: Button = null

var _confirm_overlay: Control = null
var _confirm_modal: PanelContainer = null
var _confirm_detail_label: Label = null

var _audio_toggle_btn: Button = null
var _audio_popover_panel: PanelContainer = null
var _audio_sliders: Dictionary = {}
var _audio_val_labels: Dictionary = {}
var _audio_mute_btns: Dictionary = {}
var _syncing_audio_ui: bool = false


func _enter_tree() -> void:
	Engine.time_scale = 1.0
	if get_tree() != null:
		get_tree().paused = false
	SaveManager.set_diorama_mode(true)


func _exit_tree() -> void:
	SaveManager.set_diorama_mode(false)


func _ready() -> void:
	_diorama_world = get_node_or_null("DioramaWorld") as Node3D
	_diorama_camera = get_node_or_null("DioramaCamera3D") as Camera3D
	_title_layer = get_node_or_null("TitleScreenLayer") as CanvasLayer

	_setup_oakvale_diorama()
	_build_title_screen_ui()
	_refresh_save_state_ui()
	_sync_quick_audio_ui()

	AudioManager.audio_settings_changed.connect(_on_audio_settings_changed)
	AudioManager.play_bgm(&"village")
	AudioManager.bind_all_buttons_in(_title_layer)

	if get_viewport() != null:
		get_viewport().size_changed.connect(_update_responsive_layout)
	_update_responsive_layout()

	_update_diorama_camera(0.0)
	SceneTransitionPortal.play_arrival_fade_in(self, 0.35)


func _on_audio_settings_changed() -> void:
	if not _syncing_audio_ui:
		_sync_quick_audio_ui()


func _process(delta: float) -> void:
	_update_diorama_camera(delta)


func _unhandled_input(event: InputEvent) -> void:
	if _is_transitioning:
		return
	if _confirm_overlay != null and _confirm_overlay.visible:
		if event is InputEventKey:
			var kev: InputEventKey = event as InputEventKey
			if kev.pressed and not kev.echo and kev.physical_keycode == KEY_ESCAPE:
				_set_confirm_dialog_open(false)
				get_viewport().set_input_as_handled()
	elif _audio_popover_panel != null and _audio_popover_panel.visible:
		if event is InputEventKey:
			var kev_a: InputEventKey = event as InputEventKey
			if kev_a.pressed and not kev_a.echo and kev_a.physical_keycode == KEY_ESCAPE:
				_audio_popover_panel.visible = false
				get_viewport().set_input_as_handled()


func _setup_oakvale_diorama() -> void:
	if _diorama_world == null:
		_diorama_world = Node3D.new()
		_diorama_world.name = "DioramaWorld"
		add_child(_diorama_world)

	var village: Node3D = VILLAGE_HUB_SCENE.instantiate() as Node3D
	village.name = "OakvaleDiorama"
	village.set("diorama_mode", true)
	_diorama_world.add_child(village)

	if _diorama_camera == null:
		_diorama_camera = Camera3D.new()
		_diorama_camera.name = "DioramaCamera3D"
		add_child(_diorama_camera)
	_diorama_camera.fov = 41.0
	_diorama_camera.make_current()


func _update_diorama_camera(delta: float) -> void:
	if _diorama_camera == null:
		return
	_cam_time += delta
	var cam_pos: Vector3 = Vector3(
		-0.35 + sin(_cam_time * 0.19) * 4.2,
		8.95 + sin(_cam_time * 0.13) * 0.55,
		11.85 + cos(_cam_time * 0.19) * 1.05
	)
	var look_target: Vector3 = Vector3(
		0.45 + sin(_cam_time * 0.19 + 0.45) * 1.85,
		1.45,
		-1.75 + cos(_cam_time * 0.15) * 0.45
	)
	_diorama_camera.global_position = cam_pos
	_diorama_camera.look_at(look_target, Vector3.UP)


func _build_title_screen_ui() -> void:
	if _title_layer == null:
		_title_layer = CanvasLayer.new()
		_title_layer.name = "TitleScreenLayer"
		_title_layer.layer = 20
		add_child(_title_layer)

	var ui_root: Control = Control.new()
	ui_root.name = "TitleScreenRoot"
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_layer.add_child(ui_root)

	# 1. Left/Center Gradient Vignette for crisp readability over live 3D village
	_left_vignette = TextureRect.new()
	_left_vignette.name = "LeftReadabilityVignette"
	_left_vignette.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	_left_vignette.anchor_right = 0.62
	_left_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_left_vignette.stretch_mode = TextureRect.STRETCH_SCALE

	var left_grad: Gradient = Gradient.new()
	left_grad.offsets = PackedFloat32Array([0.0, 0.48, 0.80, 1.0])
	left_grad.colors = PackedColorArray([
		Color(0.03, 0.04, 0.08, 0.90),
		Color(0.03, 0.04, 0.08, 0.62),
		Color(0.03, 0.04, 0.08, 0.22),
		Color(0.03, 0.04, 0.08, 0.0),
	])
	var left_tex: GradientTexture2D = GradientTexture2D.new()
	left_tex.gradient = left_grad
	left_tex.width = 256
	left_tex.height = 16
	left_tex.fill_from = Vector2(0.0, 0.5)
	left_tex.fill_to = Vector2(1.0, 0.5)
	_left_vignette.texture = left_tex
	ui_root.add_child(_left_vignette)

	# Subtle bottom gradient grounding the footer hint
	var bottom_vignette: TextureRect = TextureRect.new()
	bottom_vignette.name = "BottomVignette"
	bottom_vignette.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_vignette.offset_top = -78.0
	bottom_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bottom_vignette.stretch_mode = TextureRect.STRETCH_SCALE

	var b_grad: Gradient = Gradient.new()
	b_grad.offsets = PackedFloat32Array([0.0, 1.0])
	b_grad.colors = PackedColorArray([
		Color(0.02, 0.03, 0.06, 0.0),
		Color(0.02, 0.03, 0.06, 0.72),
	])
	var b_tex: GradientTexture2D = GradientTexture2D.new()
	b_tex.gradient = b_grad
	b_tex.width = 16
	b_tex.height = 64
	b_tex.fill_from = Vector2(0.5, 0.0)
	b_tex.fill_to = Vector2(0.5, 1.0)
	bottom_vignette.texture = b_tex
	ui_root.add_child(bottom_vignette)

	# 2. Responsive Left-Aligned Title & Menu Column
	_content_margin = MarginContainer.new()
	_content_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content_margin.add_theme_constant_override("margin_left", 42)
	_content_margin.add_theme_constant_override("margin_right", 28)
	_content_margin.add_theme_constant_override("margin_top", 28)
	_content_margin.add_theme_constant_override("margin_bottom", 22)
	ui_root.add_child(_content_margin)

	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	main_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	main_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.add_theme_constant_override("separation", 10)
	_content_margin.add_child(main_vbox)

	var spacer_top: Control = Control.new()
	spacer_top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.add_child(spacer_top)

	var overline_lbl: Label = Label.new()
	overline_lbl.text = "2.5D TACTICAL PARTY RPG"
	overline_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overline_lbl.add_theme_font_size_override("font_size", 11)
	overline_lbl.add_theme_color_override("font_color", Color(0.68, 0.90, 1.0))
	overline_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.07, 0.95))
	overline_lbl.add_theme_constant_override("outline_size", 3)
	main_vbox.add_child(overline_lbl)

	_title_label = Label.new()
	_title_label.text = "CHRONICLES OF OAKVALE"
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.add_theme_font_size_override("font_size", 34)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	_title_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.98))
	_title_label.add_theme_constant_override("outline_size", 5)
	main_vbox.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.text = "Bayangan Menara Kuno & Persekutuan Petualang"
	_subtitle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subtitle_label.add_theme_font_size_override("font_size", 13)
	_subtitle_label.add_theme_color_override("font_color", Color(0.88, 0.91, 0.96))
	_subtitle_label.add_theme_color_override("font_outline_color", Color(0.03, 0.04, 0.07, 0.95))
	_subtitle_label.add_theme_constant_override("outline_size", 3)
	main_vbox.add_child(_subtitle_label)

	var divider: ColorRect = ColorRect.new()
	divider.custom_minimum_size = Vector2(280.0, 2.0)
	divider.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	divider.color = Color(0.90, 0.72, 0.30, 0.86)
	main_vbox.add_child(divider)

	var gap_after_title: Control = Control.new()
	gap_after_title.custom_minimum_size = Vector2(0.0, 6.0)
	gap_after_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.add_child(gap_after_title)

	# 3. Gold-Framed Main Menu Action Card
	_menu_card = PanelContainer.new()
	_menu_card.custom_minimum_size = Vector2(344.0, 0.0)
	_menu_card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN

	var card_style: StyleBoxFlat = StyleBoxFlat.new()
	card_style.bg_color = Color(0.06, 0.08, 0.14, 0.92)
	card_style.border_color = Color(0.88, 0.70, 0.32, 0.96)
	card_style.set_border_width_all(2)
	card_style.set_corner_radius_all(12)
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.68)
	card_style.shadow_size = 14
	card_style.content_margin_left = 18.0
	card_style.content_margin_right = 18.0
	card_style.content_margin_top = 16.0
	card_style.content_margin_bottom = 16.0
	_menu_card.add_theme_stylebox_override("panel", card_style)
	main_vbox.add_child(_menu_card)

	var btn_vbox: VBoxContainer = VBoxContainer.new()
	btn_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_vbox.add_theme_constant_override("separation", 9)
	_menu_card.add_child(btn_vbox)

	# Continue Button + Save Summary Sub-Info
	var continue_group: VBoxContainer = VBoxContainer.new()
	continue_group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	continue_group.add_theme_constant_override("separation", 3)
	btn_vbox.add_child(continue_group)

	_continue_btn = _create_menu_button(
		"Lanjutkan",
		Color(0.20, 0.15, 0.05, 0.96),
		Color(0.98, 0.80, 0.30, 0.98),
		Color(1.0, 0.94, 0.66)
	)
	_continue_btn.custom_minimum_size = Vector2(0.0, 40.0)
	_continue_btn.pressed.connect(_on_continue_pressed)
	continue_group.add_child(_continue_btn)

	_continue_sub_label = Label.new()
	_continue_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_continue_sub_label.text = "Belum ada data simpanan"
	_continue_sub_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_continue_sub_label.add_theme_font_size_override("font_size", 11)
	_continue_sub_label.add_theme_color_override("font_color", Color(0.66, 0.72, 0.82))
	continue_group.add_child(_continue_sub_label)

	# New Game Button
	_new_game_btn = _create_menu_button(
		"Mulai Baru",
		Color(0.08, 0.14, 0.22, 0.95),
		Color(0.48, 0.78, 0.94, 0.92),
		Color(0.88, 0.96, 1.0)
	)
	_new_game_btn.pressed.connect(_on_new_game_pressed)
	btn_vbox.add_child(_new_game_btn)

	# Quit Button
	_quit_btn = _create_menu_button(
		"Keluar",
		Color(0.18, 0.07, 0.08, 0.94),
		Color(0.86, 0.34, 0.32, 0.92),
		Color(1.0, 0.80, 0.78)
	)
	_quit_btn.pressed.connect(_on_quit_pressed)
	btn_vbox.add_child(_quit_btn)

	var spacer_bottom: Control = Control.new()
	spacer_bottom.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.add_child(spacer_bottom)

	var footer_lbl: Label = Label.new()
	footer_lbl.text = "Oakvale Sanctuary  •  Auto-Save Aktif"
	footer_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer_lbl.add_theme_font_size_override("font_size", 11)
	footer_lbl.add_theme_color_override("font_color", Color(0.74, 0.80, 0.90, 0.88))
	footer_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.95))
	footer_lbl.add_theme_constant_override("outline_size", 3)
	main_vbox.add_child(footer_lbl)

	# 4. Compact Top-Right Audio Control Pill & Popover
	_build_quick_audio_widget(ui_root)

	# 5. In-Theme Overwrite Confirmation Dialog
	_build_overwrite_confirm_dialog(ui_root)


func _build_quick_audio_widget(parent_root: Control) -> void:
	var holder: VBoxContainer = VBoxContainer.new()
	holder.name = "QuickAudioWidget"
	holder.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	holder.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	holder.offset_top = 18.0
	holder.offset_right = -24.0
	holder.add_theme_constant_override("separation", 6)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent_root.add_child(holder)

	_audio_toggle_btn = _create_menu_button(
		"Audio",
		Color(0.06, 0.08, 0.14, 0.90),
		Color(0.84, 0.66, 0.30, 0.92),
		Color(1.0, 0.90, 0.50)
	)
	_audio_toggle_btn.custom_minimum_size = Vector2(96.0, 30.0)
	_audio_toggle_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_audio_toggle_btn.add_theme_font_size_override("font_size", 12)
	_audio_toggle_btn.pressed.connect(func() -> void:
		if _audio_popover_panel != null:
			_audio_popover_panel.visible = not _audio_popover_panel.visible
			if _audio_popover_panel.visible:
				_sync_quick_audio_ui()
	)
	holder.add_child(_audio_toggle_btn)

	_audio_popover_panel = PanelContainer.new()
	_audio_popover_panel.custom_minimum_size = Vector2(264.0, 0.0)
	_audio_popover_panel.visible = false
	var pstyle: StyleBoxFlat = StyleBoxFlat.new()
	pstyle.bg_color = Color(0.06, 0.08, 0.14, 0.95)
	pstyle.border_color = Color(0.86, 0.68, 0.32, 0.96)
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(10)
	pstyle.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	pstyle.shadow_size = 12
	pstyle.content_margin_left = 12.0
	pstyle.content_margin_right = 12.0
	pstyle.content_margin_top = 10.0
	pstyle.content_margin_bottom = 10.0
	_audio_popover_panel.add_theme_stylebox_override("panel", pstyle)
	holder.add_child(_audio_popover_panel)

	var pvbox: VBoxContainer = VBoxContainer.new()
	pvbox.add_theme_constant_override("separation", 7)
	_audio_popover_panel.add_child(pvbox)

	var title_lbl: Label = Label.new()
	title_lbl.text = "PENGATURAN AUDIO"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 11)
	title_lbl.add_theme_color_override("font_color", Color(0.62, 0.90, 1.0))
	pvbox.add_child(title_lbl)

	_audio_sliders.clear()
	_audio_val_labels.clear()
	_audio_mute_btns.clear()
	_add_quick_audio_row(pvbox, "Master", AudioManager.BUS_MASTER)
	_add_quick_audio_row(pvbox, "BGM", AudioManager.BUS_BGM)
	_add_quick_audio_row(pvbox, "SFX", AudioManager.BUS_SFX)


func _add_quick_audio_row(parent_vbox: VBoxContainer, short_name: String, bus_name: StringName) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent_vbox.add_child(row)

	var lbl: Label = Label.new()
	lbl.text = short_name
	lbl.custom_minimum_size = Vector2(46.0, 0.0)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", Color(0.90, 0.93, 0.98))
	row.add_child(lbl)

	var slider: HSlider = HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = AudioManager.get_bus_volume_percent(bus_name)
	slider.focus_mode = Control.FOCUS_NONE
	slider.value_changed.connect(func(new_val: float) -> void:
		if _syncing_audio_ui:
			return
		AudioManager.set_bus_volume_percent(bus_name, new_val, true)
	)
	row.add_child(slider)

	var val_lbl: Label = Label.new()
	val_lbl.custom_minimum_size = Vector2(36.0, 0.0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 10)
	val_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
	row.add_child(val_lbl)

	var mute_btn: Button = Button.new()
	mute_btn.custom_minimum_size = Vector2(46.0, 22.0)
	mute_btn.focus_mode = Control.FOCUS_NONE
	mute_btn.add_theme_font_size_override("font_size", 10)
	mute_btn.pressed.connect(func() -> void:
		AudioManager.set_bus_muted(bus_name, not AudioManager.is_bus_muted(bus_name), true)
	)
	row.add_child(mute_btn)

	_audio_sliders[bus_name] = slider
	_audio_val_labels[bus_name] = val_lbl
	_audio_mute_btns[bus_name] = mute_btn


func _sync_quick_audio_ui() -> void:
	_syncing_audio_ui = true
	var buses: Array[StringName] = [
		AudioManager.BUS_MASTER,
		AudioManager.BUS_BGM,
		AudioManager.BUS_SFX,
	]
	for bus_name: StringName in buses:
		var pct: float = AudioManager.get_bus_volume_percent(bus_name)
		var is_muted: bool = AudioManager.is_bus_muted(bus_name)
		var slider: HSlider = _audio_sliders.get(bus_name, null) as HSlider
		if slider != null:
			slider.value = roundf(pct)
		var val_lbl: Label = _audio_val_labels.get(bus_name, null) as Label
		if val_lbl != null:
			val_lbl.text = "MUTE" if is_muted else ("%d%%" % roundi(pct))
			val_lbl.add_theme_color_override(
				"font_color",
				Color(1.0, 0.50, 0.46) if is_muted else Color(1.0, 0.88, 0.46)
			)
		var mute_btn: Button = _audio_mute_btns.get(bus_name, null) as Button
		if mute_btn != null:
			mute_btn.text = "Mute" if is_muted else "On"
			mute_btn.add_theme_color_override(
				"font_color",
				Color(1.0, 0.56, 0.52) if is_muted else Color(0.56, 0.96, 0.72)
			)
	_syncing_audio_ui = false


func _build_overwrite_confirm_dialog(parent_root: Control) -> void:
	_confirm_overlay = Control.new()
	_confirm_overlay.name = "OverwriteConfirmOverlay"
	_confirm_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.visible = false
	parent_root.add_child(_confirm_overlay)

	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.06, 0.76)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_overlay.add_child(backdrop)

	var center_box: CenterContainer = CenterContainer.new()
	center_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm_overlay.add_child(center_box)

	_confirm_modal = PanelContainer.new()
	_confirm_modal.custom_minimum_size = Vector2(416.0, 186.0)
	var mstyle: StyleBoxFlat = StyleBoxFlat.new()
	mstyle.bg_color = Color(0.07, 0.09, 0.15, 0.98)
	mstyle.border_color = Color(0.92, 0.72, 0.30, 0.98)
	mstyle.set_border_width_all(2)
	mstyle.set_corner_radius_all(12)
	mstyle.shadow_color = Color(0.0, 0.0, 0.0, 0.78)
	mstyle.shadow_size = 18
	mstyle.content_margin_left = 20.0
	mstyle.content_margin_right = 20.0
	mstyle.content_margin_top = 18.0
	mstyle.content_margin_bottom = 16.0
	_confirm_modal.add_theme_stylebox_override("panel", mstyle)
	center_box.add_child(_confirm_modal)

	var mvbox: VBoxContainer = VBoxContainer.new()
	mvbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mvbox.add_theme_constant_override("separation", 12)
	_confirm_modal.add_child(mvbox)

	var header_lbl: Label = Label.new()
	header_lbl.text = "Timpa data simpanan lama?"
	header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_lbl.add_theme_font_size_override("font_size", 17)
	header_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	header_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.02, 0.95))
	header_lbl.add_theme_constant_override("outline_size", 3)
	mvbox.add_child(header_lbl)

	_confirm_detail_label = Label.new()
	_confirm_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_detail_label.text = "Progres simpanan lama akan dihapus dan direset ke kondisi awal bersih."
	_confirm_detail_label.add_theme_font_size_override("font_size", 12)
	_confirm_detail_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.95))
	mvbox.add_child(_confirm_detail_label)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	mvbox.add_child(btn_row)

	var cancel_btn: Button = _create_menu_button(
		"Batal  [Esc]",
		Color(0.10, 0.13, 0.20, 0.95),
		Color(0.54, 0.62, 0.76, 0.90),
		Color(0.90, 0.94, 1.0)
	)
	cancel_btn.pressed.connect(func() -> void: _set_confirm_dialog_open(false))
	btn_row.add_child(cancel_btn)

	var confirm_btn: Button = _create_menu_button(
		"Ya, Mulai Baru",
		Color(0.24, 0.09, 0.08, 0.96),
		Color(0.96, 0.42, 0.34, 0.96),
		Color(1.0, 0.88, 0.76)
	)
	confirm_btn.pressed.connect(func() -> void:
		_set_confirm_dialog_open(false)
		_execute_start_new_game()
	)
	btn_row.add_child(confirm_btn)


func _create_menu_button(
	text_label: String,
	bg_col: Color,
	border_col: Color,
	font_col: Color
) -> Button:
	var btn: Button = Button.new()
	btn.text = text_label
	btn.custom_minimum_size = Vector2(0.0, 36.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.96))
	btn.add_theme_color_override("font_disabled_color", Color(0.50, 0.54, 0.62, 0.85))

	var normal_style: StyleBoxFlat = StyleBoxFlat.new()
	normal_style.bg_color = bg_col
	normal_style.border_color = border_col
	normal_style.set_border_width_all(1)
	normal_style.set_corner_radius_all(8)
	normal_style.content_margin_left = 14.0
	normal_style.content_margin_right = 14.0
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

	var disabled_style: StyleBoxFlat = normal_style.duplicate() as StyleBoxFlat
	disabled_style.bg_color = Color(0.08, 0.09, 0.13, 0.72)
	disabled_style.border_color = Color(0.36, 0.38, 0.46, 0.62)

	btn.add_theme_stylebox_override("normal", normal_style)
	btn.add_theme_stylebox_override("hover", hover_style)
	btn.add_theme_stylebox_override("pressed", pressed_style)
	btn.add_theme_stylebox_override("disabled", disabled_style)
	return btn


func _refresh_save_state_ui() -> void:
	var has_save: bool = SaveManager.has_save_file()
	var summary: Dictionary = SaveManager.get_save_summary()
	var summary_text: String = String(summary.get("summary_text", "Belum ada data simpanan"))

	if _continue_btn != null:
		_continue_btn.disabled = not has_save

	if _continue_sub_label != null:
		_continue_sub_label.text = summary_text
		_continue_sub_label.add_theme_color_override(
			"font_color",
			Color(0.96, 0.88, 0.56) if has_save else Color(0.58, 0.64, 0.74)
		)

	if _confirm_detail_label != null:
		if has_save:
			_confirm_detail_label.text = (
				"Progres tersimpan (%s) akan dihapus permanen dan direset ke kondisi awal." % summary_text
			)
		else:
			_confirm_detail_label.text = "Progres simpanan lama akan dihapus dan direset ke kondisi awal."


func _update_responsive_layout() -> void:
	if not is_inside_tree() or get_viewport() == null:
		return
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return

	var is_compact: bool = (vp_size.y <= 540.0 or vp_size.x <= 940.0)
	if _content_margin != null:
		_content_margin.add_theme_constant_override("margin_left", 28 if is_compact else 46)
		_content_margin.add_theme_constant_override("margin_top", 18 if is_compact else 28)
		_content_margin.add_theme_constant_override("margin_bottom", 14 if is_compact else 22)

	if _title_label != null:
		_title_label.add_theme_font_size_override("font_size", 26 if is_compact else 34)

	if _subtitle_label != null:
		_subtitle_label.add_theme_font_size_override("font_size", 12 if is_compact else 13)

	if _menu_card != null:
		var card_w: float = minf(316.0 if is_compact else 348.0, maxf(260.0, vp_size.x - 56.0))
		_menu_card.custom_minimum_size = Vector2(card_w, 0.0)

	if _left_vignette != null:
		_left_vignette.anchor_right = 0.66 if is_compact else 0.58

	if _confirm_modal != null:
		var modal_w: float = minf(416.0, maxf(300.0, vp_size.x - 40.0))
		_confirm_modal.custom_minimum_size = Vector2(modal_w, 178.0)


func _set_confirm_dialog_open(open: bool) -> void:
	if _confirm_overlay == null:
		return
	if open:
		_refresh_save_state_ui()
	_confirm_overlay.visible = open


func _on_continue_pressed() -> void:
	if _is_transitioning:
		return
	if not SaveManager.has_save_file():
		_refresh_save_state_ui()
		return
	if not SaveManager.load_game():
		_refresh_save_state_ui()
		return
	_transition_to_oakvale()


func _on_new_game_pressed() -> void:
	if _is_transitioning:
		return
	if SaveManager.has_save_file():
		_set_confirm_dialog_open(true)
	else:
		_execute_start_new_game()


func _execute_start_new_game() -> void:
	if _is_transitioning:
		return
	SaveManager.delete_save_and_reset_state()
	_transition_to_oakvale()


func _on_quit_pressed() -> void:
	if _is_transitioning:
		return
	if get_tree() != null:
		get_tree().quit()


func _transition_to_oakvale() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true

	PartyManager.next_spawn_point = &"plaza"
	PartyManager.pending_spawn_tag = &"plaza"
	SaveManager.set_diorama_mode(false)
	Engine.time_scale = 1.0

	var fade_layer: CanvasLayer = CanvasLayer.new()
	fade_layer.name = "MainMenuFadeLayer"
	fade_layer.layer = 100
	add_child(fade_layer)

	var fade_rect: ColorRect = ColorRect.new()
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0.02, 0.02, 0.04, 0.0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	fade_layer.add_child(fade_rect)

	var tw: Tween = create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(fade_rect, "color:a", 1.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if get_tree() != null:
			get_tree().paused = false
			get_tree().change_scene_to_file(VILLAGE_HUB_SCENE_PATH)
	)
