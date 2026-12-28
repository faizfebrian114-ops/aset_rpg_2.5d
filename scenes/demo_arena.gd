extends Node3D
## Complete 2.5D RPG Dungeon Demo Arena showcasing:
##  - KayKit Dungeon Pack 3D modular courtyard
##  - Single-Class Player25D driven by `PartyManager.player_class` (Knight / Ranger / Mage)
##  - Up to 2 Pure AI Party Companions (`CompanionAlly`) with [Q] ATTACK / FOLLOW tactical orders
##  - 3 Modular Skeleton Enemies targeting nearest `"player"` faction member (Player or Companion)
##  - Minimalist Top-Left RPG HUD + Mini Party Bar + [G] Guild Test Menu + [F1] Debug Panel

const PLAYER_SCENE := preload("res://actors/player_25d.tscn")
const COMPANION_SCENE := preload("res://actors/companion_ally.tscn")
const SKELETON_SCENE := preload("res://actors/skeleton_enemy.tscn")

const ICON_MELEE: Texture2D = preload("res://assets/ui/icon_melee.svg")

const FLOOR_TILE := preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/floor_tile_large.gltf")
const WALL_STRAIGHT := preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/wall.gltf")
const WALL_ARCHED := preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/wall_arched.gltf")
const PILLAR_DEC := preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/pillar_decorated.gltf")
const TORCH_MOUNTED := preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/torch_mounted.gltf")
const BARREL_LARGE := preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/barrel_large.gltf")
const CHEST_GOLD := preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/chest_gold.gltf")

const FRAME_BORDER_DEFAULT := Color(0.78, 0.60, 0.28, 0.96)
const FRAME_BG_DEFAULT := Color(0.07, 0.08, 0.12, 0.88)
const FRAME_BORDER_PARRY := Color(1.0, 0.88, 0.22, 1.0)
const FRAME_BG_PARRY := Color(0.20, 0.15, 0.05, 0.92)
const FRAME_BORDER_GUARD := Color(0.58, 0.82, 1.0, 1.0)
const FRAME_BG_GUARD := Color(0.07, 0.13, 0.21, 0.90)

var _player: Player25D
var _camera: Camera25D
var _companions_container: Node3D
var _enemies_container: Node3D
var _active_companion_nodes: Array[CompanionAlly] = []
var _ai_active: bool = true

# Minimalist RPG HUD nodes
var _weapon_frame: PanelContainer
var _weapon_frame_style: StyleBoxFlat
var _weapon_icon_rect: TextureRect
var _icon_pop_tween: Tween
var _player_class_title_label: Label
var _hp_bar: ProgressBar
var _hp_delay_bar: ProgressBar
var _hp_delay_tween: Tween
var _hp_label: Label
var _last_hp_value: float = 140.0
var _stamina_outer: Control = null
var _stamina_frame_style: StyleBoxFlat = null
var _stamina_bar: ProgressBar = null
var _stamina_flash_rect: ColorRect = null
var _stamina_flash_tween: Tween = null

# Mini Party HUD & Tactical Command Badge
var _command_badge_panel: PanelContainer
var _command_badge_style: StyleBoxFlat
var _command_badge_label: Label
var _command_pop_tween: Tween
var _party_slots_vbox: VBoxContainer

# Guild Test Menu Overlay ([G])
var _guild_overlay: Control
var _guild_modal_panel: PanelContainer
var _guild_class_grid: GridContainer
var _guild_party_header_label: Label
var _guild_order_btn: Button
var _guild_clear_btn: Button
var _guild_class_buttons: Dictionary = {}
var _guild_recruit_buttons: Dictionary = {}
var _guild_dismiss_buttons: Dictionary = {}
var _guild_count_labels: Dictionary = {}
var _guild_slot_labels: Array[Label] = []
var _guild_slot_dismiss_btns: Array[Button] = []
var _backpack_overlay: BackpackUI
var _pause_menu: PauseMenuUI = null

# Hidden Debug Panel ([F1] toggle)
var _debug_panel: PanelContainer
var _debug_profile_label: Label
var _debug_shield_label: Label
var _debug_badge_label: Label
var _debug_phase_label: Label
var _debug_ai_label: Label


func _ready() -> void:
	_setup_environment_and_lighting()
	_build_dungeon_arena()
	_spawn_player_and_camera()

	_companions_container = Node3D.new()
	_companions_container.name = "Companions"
	add_child(_companions_container)

	_enemies_container = Node3D.new()
	_enemies_container.name = "Enemies"
	add_child(_enemies_container)

	_spawn_skeleton_squad()
	_build_hud()

	PartyManager.companions_changed.connect(_on_party_companions_changed)
	PartyManager.command_mode_changed.connect(_on_party_command_mode_changed)

	_sync_companions_in_arena(false)
	_update_command_badge(false)
	AudioManager.play_bgm(&"dungeon")


func _unhandled_input(event: InputEvent) -> void:
	if _pause_menu != null and _pause_menu.is_menu_open():
		return

	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo:
			if kev.physical_keycode == KEY_F1:
				if _debug_panel != null:
					_debug_panel.visible = not _debug_panel.visible
				get_viewport().set_input_as_handled()
				return
			elif kev.physical_keycode == KEY_ESCAPE:
				if _backpack_overlay != null and _backpack_overlay.visible:
					_set_backpack_open(false)
				elif _guild_overlay != null and _guild_overlay.visible:
					_set_guild_menu_open(false)
				elif _pause_menu != null:
					_pause_menu.open_menu()
				get_viewport().set_input_as_handled()
				return

	if event.is_action_pressed(&"toggle_inventory"):
		if _backpack_overlay != null:
			_set_backpack_open(not _backpack_overlay.visible)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"toggle_guild_menu"):
		if _guild_overlay != null:
			_set_guild_menu_open(not _guild_overlay.visible)
		get_viewport().set_input_as_handled()
		return

	if (_guild_overlay != null and _guild_overlay.visible) or (_backpack_overlay != null and _backpack_overlay.visible):
		return

	if event.is_action_pressed(&"toggle_ai"):
		_ai_active = not _ai_active
		for child in _enemies_container.get_children():
			if child is SkeletonEnemy:
				(child as SkeletonEnemy).ai_enabled = _ai_active
		_update_ai_label()
	elif event.is_action_pressed(&"respawn_enemies"):
		_reset_arena_encounter()


func _reset_arena_encounter() -> void:
	_spawn_skeleton_squad()
	for comp in _active_companion_nodes:
		if is_instance_valid(comp):
			comp.revive_full()
	if is_instance_valid(_player) and _player.is_dead():
		_player.revive_full()


func _setup_environment_and_lighting() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.08, 0.12)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.34, 0.38, 0.50)
	env.ambient_light_energy = 1.15
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_bloom = 0.15
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-52.0, 32.0, 0.0)
	add_child(sun)


func _build_dungeon_arena() -> void:
	var env_root := Node3D.new()
	env_root.name = "DungeonGeometry"
	add_child(env_root)

	# 1. Physics floor & invisible perimeter walls (24m x 20m courtyard)
	var static_body := StaticBody3D.new()
	var floor_col := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(26.0, 0.5, 22.0)
	floor_col.shape = floor_box
	floor_col.position = Vector3(0.0, -0.25, 0.0)
	static_body.add_child(floor_col)

	var wall_specs := [
		[Vector3(0.0, 2.0, -10.2), Vector3(26.0, 4.0, 0.8)],
		[Vector3(0.0, 2.0, 10.2), Vector3(26.0, 4.0, 0.8)],
		[Vector3(-12.2, 2.0, 0.0), Vector3(0.8, 4.0, 22.0)],
		[Vector3(12.2, 2.0, 0.0), Vector3(0.8, 4.0, 22.0)],
	]
	for spec in wall_specs:
		var wc := CollisionShape3D.new()
		var wb := BoxShape3D.new()
		wb.size = spec[1]
		wc.shape = wb
		wc.position = spec[0]
		static_body.add_child(wc)
	env_root.add_child(static_body)

	# 2. Tile floor using KayKit floor_tile_large.gltf (4x4 units each -> 6x5 grid)
	for gx in range(-3, 3):
		for gz in range(-2, 3):
			var tile := FLOOR_TILE.instantiate() as Node3D
			tile.position = Vector3(gx * 4.0 + 2.0, 0.0, gz * 4.0)
			env_root.add_child(tile)

	# 3. Back & side stone walls + pillars + warm lit torches (keeping south side open for 2.5D camera!)
	for gx in range(-3, 3):
		var x_pos := gx * 4.0 + 2.0
		var wall_scene: PackedScene = WALL_ARCHED if (gx == -1 or gx == 0) else WALL_STRAIGHT
		var w := wall_scene.instantiate() as Node3D
		w.position = Vector3(x_pos, 0.0, -10.0)
		env_root.add_child(w)

		if gx % 2 == 0:
			var torch := TORCH_MOUNTED.instantiate() as Node3D
			torch.position = Vector3(x_pos, 2.1, -9.45)
			env_root.add_child(torch)
			var t_light := OmniLight3D.new()
			t_light.light_color = Color(1.0, 0.68, 0.32)
			t_light.light_energy = 1.85
			t_light.omni_range = 7.5
			t_light.position = Vector3(x_pos, 2.45, -9.0)
			env_root.add_child(t_light)

	for gz in range(-2, 3):
		var z_pos := gz * 4.0
		var wl := WALL_STRAIGHT.instantiate() as Node3D
		wl.position = Vector3(-12.0, 0.0, z_pos)
		wl.rotation_degrees.y = 90.0
		env_root.add_child(wl)

		var wr := WALL_STRAIGHT.instantiate() as Node3D
		wr.position = Vector3(12.0, 0.0, z_pos)
		wr.rotation_degrees.y = -90.0
		env_root.add_child(wr)

	for p_pos in [Vector3(-8.0, 0.0, -6.0), Vector3(8.0, 0.0, -6.0), Vector3(-10.5, 0.0, 6.0), Vector3(10.5, 0.0, 6.0)]:
		var pillar := PILLAR_DEC.instantiate() as Node3D
		pillar.position = p_pos
		env_root.add_child(pillar)

	# Decorative dungeon props
	var chest := CHEST_GOLD.instantiate() as Node3D
	chest.position = Vector3(0.0, 0.0, -8.4)
	env_root.add_child(chest)

	for b_pos in [Vector3(-10.2, 0.0, -7.8), Vector3(-9.1, 0.0, -8.3), Vector3(10.1, 0.0, -7.9)]:
		var barrel := BARREL_LARGE.instantiate() as Node3D
		barrel.position = b_pos
		env_root.add_child(barrel)


func _spawn_player_and_camera() -> void:
	_player = PLAYER_SCENE.instantiate() as Player25D
	_player.position = Vector3(0.0, 0.05, 4.2)
	add_child(_player)

	_camera = Camera25D.new()
	_camera.name = "Camera25D"
	_camera.target = _player
	add_child(_camera)
	_camera.make_current()


func _spawn_skeleton_squad() -> void:
	for child in _enemies_container.get_children():
		child.queue_free()

	var spawn_configs := [
		{"arch": SkeletonEnemy.Archetype.WARRIOR_MELEE, "pos": Vector3(-3.8, 0.05, -2.5)},
		{"arch": SkeletonEnemy.Archetype.ROGUE_RANGED, "pos": Vector3(0.0, 0.05, -4.6)},
		{"arch": SkeletonEnemy.Archetype.MAGE_MAGIC, "pos": Vector3(3.8, 0.05, -2.5)},
	]

	for cfg in spawn_configs:
		var skel := SKELETON_SCENE.instantiate() as SkeletonEnemy
		skel.archetype = int(cfg["arch"]) as SkeletonEnemy.Archetype
		skel.ai_enabled = _ai_active
		skel.position = cfg["pos"] as Vector3
		_enemies_container.add_child(skel)


func _compute_companion_spawn_pos(slot_idx: int) -> Vector3:
	if not is_instance_valid(_player):
		var sx := -1.6 if (slot_idx % 2 == 0) else 1.6
		return Vector3(sx, 0.05, 5.8)

	var back := _player.global_transform.basis.z
	back.y = 0.0
	back = back.normalized() if back.length_squared() > 0.001 else Vector3.BACK

	var right := _player.global_transform.basis.x
	right.y = 0.0
	right = right.normalized() if right.length_squared() > 0.001 else Vector3.RIGHT

	var side := -1.0 if (slot_idx % 2 == 0) else 1.0
	var raw := _player.global_position + back * 1.85 + right * (side * 1.50)
	return Vector3(clampf(raw.x, -10.5, 10.5), 0.05, clampf(raw.z, -8.5, 8.5))


func _sync_companions_in_arena(show_callouts: bool = true) -> void:
	var desired := PartyManager.recruited_companions
	var remaining_old: Array[CompanionAlly] = []
	for comp in _active_companion_nodes:
		if is_instance_valid(comp):
			remaining_old.append(comp)

	var next_nodes: Array[CompanionAlly] = []
	for slot_idx in range(desired.size()):
		var prof := desired[slot_idx]
		if prof == null:
			continue
		var reused: CompanionAlly = null
		for i in range(remaining_old.size()):
			if remaining_old[i].get_class_profile() == prof:
				reused = remaining_old[i]
				remaining_old.remove_at(i)
				break

		if reused != null:
			reused.slot_index = slot_idx
			reused.leader = _player
			next_nodes.append(reused)
		else:
			var comp := COMPANION_SCENE.instantiate() as CompanionAlly
			comp.position = _compute_companion_spawn_pos(slot_idx)
			_companions_container.add_child(comp)
			comp.setup_companion(prof, slot_idx, _player)
			if show_callouts:
				HitFeedback.spawn_floating_text(
					"+ %s" % prof.display_name.to_upper(),
					comp.global_position + Vector3(0.0, 2.25, 0.0),
					HitFeedback.FloatingTextType.PARTY_ORDER_FOLLOW
				)
			next_nodes.append(comp)

	for leftover in remaining_old:
		if is_instance_valid(leftover):
			leftover.queue_free()

	_active_companion_nodes = next_nodes
	_rebuild_mini_party_hud()
	_refresh_guild_menu_state()


func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "HUD"
	add_child(canvas)

	# =========================================================================
	# 1. MINIMALIST TOP-LEFT RPG HUD (Class Icon 64x64 + Class Name + HP Bar)
	# =========================================================================
	var hud_row := HBoxContainer.new()
	hud_row.name = "MinimalRPGHUD"
	hud_row.position = Vector2(22.0, 18.0)
	hud_row.add_theme_constant_override("separation", 12)
	canvas.add_child(hud_row)

	var icon_slot_holder := Control.new()
	icon_slot_holder.name = "WeaponIconHolder"
	icon_slot_holder.custom_minimum_size = Vector2(64.0, 64.0)
	hud_row.add_child(icon_slot_holder)

	_weapon_frame = PanelContainer.new()
	_weapon_frame.name = "WeaponIconFrame"
	_weapon_frame.size = Vector2(64.0, 64.0)
	_weapon_frame.custom_minimum_size = Vector2(64.0, 64.0)
	_weapon_frame.pivot_offset = Vector2(32.0, 32.0)

	_weapon_frame_style = StyleBoxFlat.new()
	_weapon_frame_style.bg_color = FRAME_BG_DEFAULT
	_weapon_frame_style.border_color = FRAME_BORDER_DEFAULT
	_weapon_frame_style.set_border_width_all(3)
	_weapon_frame_style.set_corner_radius_all(10)
	_weapon_frame_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	_weapon_frame_style.shadow_size = 5
	_weapon_frame_style.shadow_offset = Vector2(0.0, 2.0)
	_weapon_frame_style.content_margin_left = 7.0
	_weapon_frame_style.content_margin_right = 7.0
	_weapon_frame_style.content_margin_top = 7.0
	_weapon_frame_style.content_margin_bottom = 7.0
	_weapon_frame.add_theme_stylebox_override("panel", _weapon_frame_style)
	icon_slot_holder.add_child(_weapon_frame)

	_weapon_icon_rect = TextureRect.new()
	_weapon_icon_rect.name = "WeaponIcon"
	_weapon_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weapon_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weapon_frame.add_child(_weapon_icon_rect)

	# Right column beside 64x64 Class Icon: Class Header + Gradient HP Bar
	var right_col: VBoxContainer = VBoxContainer.new()
	right_col.custom_minimum_size = Vector2(238.0, 64.0)
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	right_col.add_theme_constant_override("separation", 3)
	hud_row.add_child(right_col)

	var header_line := HBoxContainer.new()
	right_col.add_child(header_line)

	_player_class_title_label = Label.new()
	_player_class_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_player_class_title_label.text = "KNIGHT"
	_player_class_title_label.add_theme_font_size_override("font_size", 13)
	_player_class_title_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
	_player_class_title_label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 0.95))
	_player_class_title_label.add_theme_constant_override("outline_size", 3)
	header_line.add_child(_player_class_title_label)

	var guild_hint := Label.new()
	guild_hint.text = "[G] Guild"
	guild_hint.add_theme_font_size_override("font_size", 11)
	guild_hint.add_theme_color_override("font_color", Color(0.84, 0.80, 0.68, 0.92))
	guild_hint.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 0.95))
	guild_hint.add_theme_constant_override("outline_size", 3)
	header_line.add_child(guild_hint)

	var hp_outer: Control = Control.new()
	hp_outer.name = "HPBarRoot"
	hp_outer.custom_minimum_size = Vector2(238.0, 26.0)
	right_col.add_child(hp_outer)

	var hp_bg_frame := Panel.new()
	hp_bg_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	var hp_frame_style := StyleBoxFlat.new()
	hp_frame_style.bg_color = Color(0.09, 0.04, 0.05, 0.90)
	hp_frame_style.border_color = Color(0.76, 0.58, 0.28, 0.94)
	hp_frame_style.set_border_width_all(2)
	hp_frame_style.set_corner_radius_all(6)
	hp_frame_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	hp_frame_style.shadow_size = 4
	hp_frame_style.shadow_offset = Vector2(0.0, 2.0)
	hp_bg_frame.add_theme_stylebox_override("panel", hp_frame_style)
	hp_outer.add_child(hp_bg_frame)

	var bar_inset := Control.new()
	bar_inset.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar_inset.offset_left = 3.0
	bar_inset.offset_top = 3.0
	bar_inset.offset_right = -3.0
	bar_inset.offset_bottom = -3.0
	bar_inset.clip_contents = true
	hp_outer.add_child(bar_inset)

	_hp_delay_bar = ProgressBar.new()
	_hp_delay_bar.name = "DelayedDamageBar"
	_hp_delay_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hp_delay_bar.show_percentage = false
	_hp_delay_bar.max_value = _player.max_hp
	_hp_delay_bar.value = _player.current_hp
	var delay_fill := StyleBoxFlat.new()
	delay_fill.bg_color = Color(1.0, 0.91, 0.48, 0.95)
	delay_fill.set_corner_radius_all(4)
	_hp_delay_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	_hp_delay_bar.add_theme_stylebox_override("fill", delay_fill)
	bar_inset.add_child(_hp_delay_bar)

	_hp_bar = ProgressBar.new()
	_hp_bar.name = "MainHPBar"
	_hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hp_bar.show_percentage = false
	_hp_bar.max_value = _player.max_hp
	_hp_bar.value = _player.current_hp

	var hp_grad := Gradient.new()
	hp_grad.set_color(0, Color(0.46, 0.04, 0.08, 1.0))
	hp_grad.set_color(1, Color(0.98, 0.27, 0.24, 1.0))
	hp_grad.add_point(0.55, Color(0.80, 0.11, 0.17, 1.0))
	var hp_grad_tex := GradientTexture2D.new()
	hp_grad_tex.gradient = hp_grad
	hp_grad_tex.width = 256
	hp_grad_tex.height = 32
	hp_grad_tex.fill_from = Vector2(0.0, 0.5)
	hp_grad_tex.fill_to = Vector2(1.0, 0.5)

	var main_fill := StyleBoxTexture.new()
	main_fill.texture = hp_grad_tex
	_hp_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	_hp_bar.add_theme_stylebox_override("fill", main_fill)
	bar_inset.add_child(_hp_bar)

	var gloss := ColorRect.new()
	gloss.set_anchors_preset(Control.PRESET_TOP_WIDE)
	gloss.offset_bottom = 8.0
	gloss.color = Color(1.0, 1.0, 1.0, 0.14)
	bar_inset.add_child(gloss)

	_hp_label = Label.new()
	_hp_label.name = "HPValueLabel"
	_hp_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hp_label.text = "%d / %d" % [roundi(_player.current_hp), roundi(_player.max_hp)]
	_hp_label.add_theme_font_size_override("font_size", 14)
	_hp_label.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94))
	_hp_label.add_theme_color_override("font_outline_color", Color(0.06, 0.02, 0.02, 0.95))
	_hp_label.add_theme_constant_override("outline_size", 3)
	hp_outer.add_child(_hp_label)

	_stamina_outer = Control.new()
	_stamina_outer.name = "StaminaBarRoot"
	_stamina_outer.custom_minimum_size = Vector2(238.0, 11.0)
	_stamina_outer.pivot_offset = Vector2(119.0, 5.5)
	right_col.add_child(_stamina_outer)

	var stam_bg_frame: Panel = Panel.new()
	stam_bg_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stamina_frame_style = StyleBoxFlat.new()
	_stamina_frame_style.bg_color = Color(0.08, 0.06, 0.03, 0.90)
	_stamina_frame_style.border_color = Color(0.74, 0.58, 0.26, 0.92)
	_stamina_frame_style.set_border_width_all(1)
	_stamina_frame_style.set_corner_radius_all(4)
	_stamina_frame_style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	_stamina_frame_style.shadow_size = 3
	_stamina_frame_style.shadow_offset = Vector2(0.0, 1.0)
	stam_bg_frame.add_theme_stylebox_override("panel", _stamina_frame_style)
	_stamina_outer.add_child(stam_bg_frame)

	var stam_inset: Control = Control.new()
	stam_inset.set_anchors_preset(Control.PRESET_FULL_RECT)
	stam_inset.offset_left = 2.0
	stam_inset.offset_top = 2.0
	stam_inset.offset_right = -2.0
	stam_inset.offset_bottom = -2.0
	stam_inset.clip_contents = true
	_stamina_outer.add_child(stam_inset)

	_stamina_bar = ProgressBar.new()
	_stamina_bar.name = "MainStaminaBar"
	_stamina_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stamina_bar.show_percentage = false
	_stamina_bar.max_value = _player.max_stamina
	_stamina_bar.value = _player.current_stamina

	var stam_grad: Gradient = Gradient.new()
	stam_grad.set_color(0, Color(0.84, 0.52, 0.08, 1.0))
	stam_grad.add_point(0.55, Color(0.96, 0.72, 0.16, 1.0))
	stam_grad.set_color(1, Color(1.0, 0.88, 0.36, 1.0))
	var stam_grad_tex: GradientTexture2D = GradientTexture2D.new()
	stam_grad_tex.gradient = stam_grad
	stam_grad_tex.width = 256
	stam_grad_tex.height = 16
	stam_grad_tex.fill_from = Vector2(0.0, 0.5)
	stam_grad_tex.fill_to = Vector2(1.0, 0.5)

	var stam_fill: StyleBoxTexture = StyleBoxTexture.new()
	stam_fill.texture = stam_grad_tex
	_stamina_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	_stamina_bar.add_theme_stylebox_override("fill", stam_fill)
	stam_inset.add_child(_stamina_bar)

	var stam_gloss: ColorRect = ColorRect.new()
	stam_gloss.set_anchors_preset(Control.PRESET_TOP_WIDE)
	stam_gloss.offset_bottom = 3.0
	stam_gloss.color = Color(1.0, 1.0, 1.0, 0.16)
	stam_inset.add_child(stam_gloss)

	_stamina_flash_rect = ColorRect.new()
	_stamina_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stamina_flash_rect.color = Color(1.0, 0.26, 0.08, 0.0)
	stam_inset.add_child(_stamina_flash_rect)

	# =========================================================================
	# 2. MINI PARTY BAR & TACTICAL COMMAND BADGE (Right below Main HP Bar)
	# =========================================================================
	var party_hud_root := VBoxContainer.new()
	party_hud_root.name = "MiniPartyHUD"
	party_hud_root.position = Vector2(22.0, 90.0)
	party_hud_root.add_theme_constant_override("separation", 6)
	canvas.add_child(party_hud_root)

	var badge_row := HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 8)
	party_hud_root.add_child(badge_row)

	_command_badge_panel = PanelContainer.new()
	_command_badge_panel.pivot_offset = Vector2(54.0, 11.0)
	_command_badge_style = StyleBoxFlat.new()
	_command_badge_style.bg_color = Color(0.14, 0.09, 0.04, 0.88)
	_command_badge_style.border_color = Color(1.0, 0.76, 0.28, 0.95)
	_command_badge_style.set_border_width_all(1)
	_command_badge_style.set_corner_radius_all(5)
	_command_badge_style.content_margin_left = 8.0
	_command_badge_style.content_margin_right = 8.0
	_command_badge_style.content_margin_top = 2.0
	_command_badge_style.content_margin_bottom = 2.0
	_command_badge_panel.add_theme_stylebox_override("panel", _command_badge_style)
	badge_row.add_child(_command_badge_panel)

	_command_badge_label = Label.new()
	_command_badge_label.text = "[Q] ATTACK"
	_command_badge_label.add_theme_font_size_override("font_size", 11)
	_command_badge_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.40))
	_command_badge_panel.add_child(_command_badge_label)

	_party_slots_vbox = VBoxContainer.new()
	_party_slots_vbox.add_theme_constant_override("separation", 5)
	party_hud_root.add_child(_party_slots_vbox)

	# =========================================================================
	# 3. HIDDEN DEBUG & HELP PANEL (Default OFF; press F1 to toggle, Top-Right)
	# =========================================================================
	_debug_panel = PanelContainer.new()
	_debug_panel.name = "DebugHelpPanel"
	_debug_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_debug_panel.offset_left = -465.0
	_debug_panel.offset_top = 18.0
	_debug_panel.offset_right = -20.0
	_debug_panel.visible = false
	var dbg_style := StyleBoxFlat.new()
	dbg_style.bg_color = Color(0.07, 0.09, 0.14, 0.86)
	dbg_style.border_color = Color(0.32, 0.62, 0.88, 0.72)
	dbg_style.set_border_width_all(1)
	dbg_style.set_corner_radius_all(8)
	dbg_style.content_margin_left = 12.0
	dbg_style.content_margin_right = 12.0
	dbg_style.content_margin_top = 8.0
	dbg_style.content_margin_bottom = 8.0
	_debug_panel.add_theme_stylebox_override("panel", dbg_style)
	canvas.add_child(_debug_panel)

	var dbg_vbox := VBoxContainer.new()
	dbg_vbox.add_theme_constant_override("separation", 4)
	_debug_panel.add_child(dbg_vbox)

	var dbg_title := Label.new()
	dbg_title.text = "DEBUG & CONTROLS [F1 to Hide]"
	dbg_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	dbg_title.add_theme_font_size_override("font_size", 13)
	dbg_vbox.add_child(dbg_title)

	var dbg_status_row := HBoxContainer.new()
	dbg_status_row.add_theme_constant_override("separation", 10)
	dbg_vbox.add_child(dbg_status_row)

	_debug_profile_label = Label.new()
	_debug_profile_label.text = "Class: " + _player.get_class_profile().display_name
	_debug_profile_label.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	_debug_profile_label.add_theme_font_size_override("font_size", 12)
	dbg_status_row.add_child(_debug_profile_label)

	_debug_badge_label = Label.new()
	_debug_badge_label.text = ""
	_debug_badge_label.add_theme_font_size_override("font_size", 12)
	dbg_status_row.add_child(_debug_badge_label)

	_debug_shield_label = Label.new()
	_debug_shield_label.add_theme_color_override("font_color", Color(0.96, 0.82, 0.46))
	_debug_shield_label.add_theme_font_size_override("font_size", 12)
	dbg_vbox.add_child(_debug_shield_label)
	_refresh_debug_shield_label(_player.get_active_shield())

	_debug_phase_label = Label.new()
	_debug_phase_label.text = "Bone Pose Phase: Ready"
	_debug_phase_label.add_theme_color_override("font_color", Color(0.78, 0.95, 0.78))
	_debug_phase_label.add_theme_font_size_override("font_size", 12)
	dbg_vbox.add_child(_debug_phase_label)

	_debug_ai_label = Label.new()
	_debug_ai_label.add_theme_font_size_override("font_size", 12)
	dbg_vbox.add_child(_debug_ai_label)
	_update_ai_label()

	var dbg_controls: Label = Label.new()
	dbg_controls.text = (
		"Move: WASD / Arrows | Dodge/Roll: Tap Shift | Sprint: Hold Shift | Jump: Space\n"
		+ "[LMB] Attack   [RMB] Parry (Knight) / Heavy Cleave (Barbarian) / Smoke Bomb (Rogue) / Aim (Ranger & Mage)\n"
		+ "[I] / [B] Backpack   [E] Switch Shield (Knight)   [Q] Companion Order   [G] Guild Menu (5 Classes)\n"
		+ "[T] Toggle Skeleton AI / Dummy   [R] Reset Arena & Revive Party   [F1] Toggle Debug HUD"
	)
	dbg_controls.add_theme_color_override("font_color", Color(0.82, 0.85, 0.92))
	dbg_controls.add_theme_font_size_override("font_size", 11)
	dbg_vbox.add_child(dbg_controls)

	# Ensure passive HUD elements never block mouse aiming or clicks
	_disable_hud_input_blocking(hud_row)
	_disable_hud_input_blocking(party_hud_root)
	_disable_hud_input_blocking(_debug_panel)

	# =========================================================================
	# 4. INTERACTIVE GUILD TEST MENU OVERLAY ([G]) & BACKPACK OVERLAY ([I]/[B])
	# =========================================================================
	_build_guild_test_menu(canvas)
	_backpack_overlay = BackpackUI.new()
	_backpack_overlay.name = "BackpackOverlay"
	_backpack_overlay.visible = false
	_backpack_overlay.closed_requested.connect(func() -> void: _set_backpack_open(false))
	canvas.add_child(_backpack_overlay)

	_pause_menu = PauseMenuUI.new()
	add_child(_pause_menu)
	_pause_menu.setup(true)
	_pause_menu.pause_state_changed.connect(func(is_paused: bool) -> void:
		if is_instance_valid(_player):
			var any_open: bool = is_paused or (_guild_overlay != null and _guild_overlay.visible) or (_backpack_overlay != null and _backpack_overlay.visible)
			_player.set_ui_input_blocked(any_open)
	)
	InventoryManager.equipment_changed.connect(func() -> void:
		if is_instance_valid(_player):
			_apply_player_class_to_hud(_player.get_class_profile(), true)
			_refresh_debug_shield_label(_player.get_active_shield())
	)

	# Initialize Player HUD state
	_last_hp_value = _player.current_hp
	_apply_player_class_to_hud(_player.get_class_profile(), false)
	_apply_weapon_border_state(_player.get_defense_state())

	# Connect Player signals
	_player.health_changed.connect(_on_player_health_changed)
	_player.stamina_changed.connect(_on_player_stamina_changed)
	_player.stamina_insufficient.connect(_on_player_stamina_insufficient)
	_player.class_changed.connect(func(cls: ClassProfile) -> void:
		_apply_player_class_to_hud(cls, true)
		_refresh_guild_menu_state()
	)
	_player.active_shield_changed.connect(_refresh_debug_shield_label)
	_player.defense_state_changed.connect(_on_player_defense_state_changed)
	_player.hud_badge_changed.connect(func(badge_text: String, badge_col: Color) -> void:
		if _debug_badge_label != null:
			_debug_badge_label.text = badge_text
			_debug_badge_label.add_theme_color_override("font_color", badge_col)
	)
	_player.phase_telemetry_changed.connect(func(t: String) -> void:
		if _debug_phase_label != null:
			_debug_phase_label.text = "Bone Pose Phase: " + t
	)


func _rebuild_mini_party_hud() -> void:
	if _party_slots_vbox == null:
		return
	for child in _party_slots_vbox.get_children():
		child.queue_free()

	for comp: CompanionAlly in _active_companion_nodes:
		if not is_instance_valid(comp):
			continue
		var cls: ClassProfile = comp.get_class_profile()
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(228.0, 32.0)
		var cstyle := StyleBoxFlat.new()
		cstyle.bg_color = Color(0.06, 0.08, 0.13, 0.84)
		cstyle.border_color = Color(0.55, 0.46, 0.25, 0.82)
		cstyle.set_border_width_all(1)
		cstyle.set_corner_radius_all(6)
		cstyle.content_margin_left = 6.0
		cstyle.content_margin_right = 8.0
		cstyle.content_margin_top = 4.0
		cstyle.content_margin_bottom = 4.0
		card.add_theme_stylebox_override("panel", cstyle)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var icon_frame := PanelContainer.new()
		icon_frame.custom_minimum_size = Vector2(24.0, 24.0)
		var istyle := StyleBoxFlat.new()
		istyle.bg_color = Color(0.10, 0.12, 0.18, 0.92)
		istyle.border_color = Color(0.76, 0.60, 0.30, 0.85)
		istyle.set_border_width_all(1)
		istyle.set_corner_radius_all(4)
		istyle.content_margin_left = 2.0
		istyle.content_margin_right = 2.0
		istyle.content_margin_top = 2.0
		istyle.content_margin_bottom = 2.0
		icon_frame.add_theme_stylebox_override("panel", istyle)
		row.add_child(icon_frame)

		var icon_tex := TextureRect.new()
		icon_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_tex.texture = cls.get_hud_icon() if (cls != null and cls.get_hud_icon() != null) else ICON_MELEE
		icon_frame.add_child(icon_tex)

		var info_col := VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.alignment = BoxContainer.ALIGNMENT_CENTER
		info_col.add_theme_constant_override("separation", 2)
		row.add_child(info_col)

		var top_line := HBoxContainer.new()
		info_col.add_child(top_line)

		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.text = cls.display_name if cls != null else "Companion"
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
		top_line.add_child(name_lbl)

		var hp_txt := Label.new()
		hp_txt.add_theme_font_size_override("font_size", 10)
		top_line.add_child(hp_txt)

		var mini_bar := ProgressBar.new()
		mini_bar.custom_minimum_size = Vector2(0.0, 6.0)
		mini_bar.show_percentage = false
		mini_bar.max_value = comp.max_hp
		mini_bar.value = comp.current_hp

		var bar_bg := StyleBoxFlat.new()
		bar_bg.bg_color = Color(0.04, 0.05, 0.08, 0.92)
		bar_bg.set_corner_radius_all(3)

		var bar_fill := StyleBoxFlat.new()
		bar_fill.bg_color = Color(0.24, 0.88, 0.68, 1.0)
		bar_fill.set_corner_radius_all(3)

		mini_bar.add_theme_stylebox_override("background", bar_bg)
		mini_bar.add_theme_stylebox_override("fill", bar_fill)
		info_col.add_child(mini_bar)

		var refresh_row_fn := func() -> void:
			if not is_instance_valid(comp) or not is_instance_valid(mini_bar):
				return
			mini_bar.max_value = comp.max_hp
			mini_bar.value = comp.current_hp
			if comp.is_downed():
				hp_txt.text = "DOWNED"
				hp_txt.add_theme_color_override("font_color", Color(1.0, 0.38, 0.38))
				bar_fill.bg_color = Color(0.65, 0.16, 0.18, 0.85)
				cstyle.border_color = Color(0.75, 0.24, 0.24, 0.85)
			else:
				hp_txt.text = "%d/%d" % [roundi(comp.current_hp), roundi(comp.max_hp)]
				hp_txt.add_theme_color_override("font_color", Color(0.72, 0.95, 0.86))
				bar_fill.bg_color = Color(0.24, 0.88, 0.68, 1.0)
				cstyle.border_color = Color(0.55, 0.46, 0.25, 0.82)

		refresh_row_fn.call()
		comp.health_changed.connect(func(_c: float, _m: float) -> void: refresh_row_fn.call())
		comp.downed_changed.connect(func(_d: bool) -> void: refresh_row_fn.call())

		_disable_hud_input_blocking(card)
		_party_slots_vbox.add_child(card)


func _format_guild_class_perk(cls: ClassProfile) -> String:
	if cls == null:
		return ""
	if cls.can_parry:
		return "RMB Parry | [E] Shield"
	if cls.special_ability_id == &"heavy_cleave":
		return "RMB Heavy Cleave"
	if cls.special_ability_id == &"smoke_bomb":
		return "RMB Smoke | +%d%% Crit" % roundi(cls.crit_chance_bonus * 100.0)
	return "RMB Aim / Charge"


func _update_guild_modal_responsive_size() -> void:
	if _guild_modal_panel == null or not is_inside_tree():
		return
	var vp: Viewport = get_viewport()
	if vp == null:
		return
	var vp_size: Vector2 = vp.get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	var avail_w: float = maxf(360.0, vp_size.x - 28.0)
	var avail_h: float = maxf(230.0, vp_size.y - 24.0)
	_guild_modal_panel.custom_minimum_size = Vector2(
		minf(790.0, avail_w),
		minf(528.0, avail_h)
	)
	if _guild_class_grid != null:
		_guild_class_grid.columns = 5 if avail_w >= 680.0 else 3


func _build_guild_test_menu(canvas: CanvasLayer) -> void:
	_guild_overlay = Control.new()
	_guild_overlay.name = "GuildTestMenuOverlay"
	_guild_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_guild_overlay.visible = false
	canvas.add_child(_guild_overlay)
	SaveManager.register_shop_or_guild_modal(_guild_overlay)
	AudioManager.bind_all_buttons_in(_guild_overlay)

	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.06, 0.64)
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mbev: InputEventMouseButton = ev as InputEventMouseButton
			if mbev.pressed and mbev.button_index == MOUSE_BUTTON_LEFT:
				_set_guild_menu_open(false)
	)
	_guild_overlay.add_child(backdrop)

	var safe_margin: MarginContainer = MarginContainer.new()
	safe_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_margin.add_theme_constant_override("margin_left", 14)
	safe_margin.add_theme_constant_override("margin_right", 14)
	safe_margin.add_theme_constant_override("margin_top", 12)
	safe_margin.add_theme_constant_override("margin_bottom", 12)
	_guild_overlay.add_child(safe_margin)

	var modal: PanelContainer = PanelContainer.new()
	_guild_modal_panel = modal
	modal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	modal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	modal.custom_minimum_size = Vector2(790.0, 528.0)
	var mstyle: StyleBoxFlat = StyleBoxFlat.new()
	mstyle.bg_color = Color(0.08, 0.10, 0.16, 0.96)
	mstyle.border_color = Color(0.84, 0.66, 0.32, 0.96)
	mstyle.set_border_width_all(2)
	mstyle.set_corner_radius_all(12)
	mstyle.shadow_color = Color(0.0, 0.0, 0.0, 0.65)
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

	# --- Pinned Top Header (never clipped on small Embedded Game windows) ---
	var header_row: HBoxContainer = HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 10)
	root_vbox.add_child(header_row)

	var title_lbl: Label = Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.text = "GUILD & PARTY MENU (5 CLASSES)"
	title_lbl.add_theme_font_size_override("font_size", 16)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	header_row.add_child(title_lbl)

	var close_btn: Button = Button.new()
	close_btn.text = "Close [G]"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.pressed.connect(func() -> void: _set_guild_menu_open(false))
	header_row.add_child(close_btn)

	var top_sep: HSeparator = HSeparator.new()
	root_vbox.add_child(top_sep)

	# --- Responsive Scrollable Body ---
	var body_scroll: ScrollContainer = ScrollContainer.new()
	body_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	body_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	root_vbox.add_child(body_scroll)

	var content_vbox: VBoxContainer = VBoxContainer.new()
	content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vbox.add_theme_constant_override("separation", 9)
	body_scroll.add_child(content_vbox)

	var sec1_lbl: Label = Label.new()
	sec1_lbl.text = "1. MAIN PLAYER CLASS (Knight • Barbarian • Ranger • Mage • Rogue)"
	sec1_lbl.add_theme_font_size_override("font_size", 13)
	sec1_lbl.add_theme_color_override("font_color", Color(0.62, 0.90, 1.0))
	content_vbox.add_child(sec1_lbl)

	_guild_class_grid = GridContainer.new()
	_guild_class_grid.columns = 5
	_guild_class_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guild_class_grid.add_theme_constant_override("h_separation", 8)
	_guild_class_grid.add_theme_constant_override("v_separation", 8)
	content_vbox.add_child(_guild_class_grid)

	_guild_class_buttons.clear()
	for cls: ClassProfile in PartyManager.get_all_classes():
		var ccard: PanelContainer = PanelContainer.new()
		ccard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cc_style: StyleBoxFlat = StyleBoxFlat.new()
		cc_style.bg_color = Color(0.11, 0.14, 0.22, 0.92)
		cc_style.border_color = Color(0.42, 0.48, 0.62, 0.75)
		cc_style.set_border_width_all(1)
		cc_style.set_corner_radius_all(8)
		cc_style.content_margin_left = 8.0
		cc_style.content_margin_right = 8.0
		cc_style.content_margin_top = 8.0
		cc_style.content_margin_bottom = 8.0
		ccard.add_theme_stylebox_override("panel", cc_style)
		_guild_class_grid.add_child(ccard)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 5)
		ccard.add_child(cv)

		var top_icon_row: HBoxContainer = HBoxContainer.new()
		top_icon_row.alignment = BoxContainer.ALIGNMENT_CENTER
		top_icon_row.add_theme_constant_override("separation", 5)
		cv.add_child(top_icon_row)

		var ic: TextureRect = TextureRect.new()
		ic.custom_minimum_size = Vector2(22.0, 22.0)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = cls.get_hud_icon() if cls.get_hud_icon() != null else ICON_MELEE
		top_icon_row.add_child(ic)

		var cname: Label = Label.new()
		cname.text = cls.display_name
		cname.add_theme_font_size_override("font_size", 13)
		cname.add_theme_color_override("font_color", Color(1.0, 0.95, 0.82))
		top_icon_row.add_child(cname)

		var role_desc: Label = Label.new()
		role_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var perk_txt: String = _format_guild_class_perk(cls)
		role_desc.text = "HP %d | Spd %.1f\n%s" % [roundi(cls.max_hp), cls.move_speed, perk_txt]
		role_desc.add_theme_font_size_override("font_size", 10)
		role_desc.add_theme_color_override("font_color", Color(0.76, 0.82, 0.90))
		cv.add_child(role_desc)

		var select_btn: Button = Button.new()
		select_btn.focus_mode = Control.FOCUS_NONE
		select_btn.add_theme_font_size_override("font_size", 11)
		var cls_ref: ClassProfile = cls
		select_btn.pressed.connect(func() -> void:
			PartyManager.set_player_class(cls_ref)
			_refresh_guild_menu_state()
		)
		cv.add_child(select_btn)
		_guild_class_buttons[cls.class_id] = select_btn

	var sep: HSeparator = HSeparator.new()
	content_vbox.add_child(sep)

	var sec2_top: HBoxContainer = HBoxContainer.new()
	sec2_top.add_theme_constant_override("separation", 8)
	content_vbox.add_child(sec2_top)

	_guild_party_header_label = Label.new()
	_guild_party_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guild_party_header_label.text = "2. COMPANION AI PARTY (0 / 2 Active)"
	_guild_party_header_label.add_theme_font_size_override("font_size", 13)
	_guild_party_header_label.add_theme_color_override("font_color", Color(0.52, 0.96, 0.78))
	sec2_top.add_child(_guild_party_header_label)

	_guild_order_btn = Button.new()
	_guild_order_btn.focus_mode = Control.FOCUS_NONE
	_guild_order_btn.pressed.connect(func() -> void:
		PartyManager.toggle_command_mode()
		_refresh_guild_menu_state()
	)
	sec2_top.add_child(_guild_order_btn)

	_guild_clear_btn = Button.new()
	_guild_clear_btn.text = "Dismiss All"
	_guild_clear_btn.focus_mode = Control.FOCUS_NONE
	_guild_clear_btn.pressed.connect(func() -> void:
		PartyManager.clear_companions()
		_refresh_guild_menu_state()
	)
	sec2_top.add_child(_guild_clear_btn)

	var slots_row: HBoxContainer = HBoxContainer.new()
	slots_row.add_theme_constant_override("separation", 10)
	content_vbox.add_child(slots_row)

	_guild_slot_labels.clear()
	_guild_slot_dismiss_btns.clear()
	for s_idx: int in range(PartyManager.MAX_COMPANIONS):
		var spanel: PanelContainer = PanelContainer.new()
		spanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sstyle: StyleBoxFlat = StyleBoxFlat.new()
		sstyle.bg_color = Color(0.06, 0.08, 0.12, 0.90)
		sstyle.border_color = Color(0.35, 0.52, 0.48, 0.75)
		sstyle.set_border_width_all(1)
		sstyle.set_corner_radius_all(6)
		sstyle.content_margin_left = 10.0
		sstyle.content_margin_right = 8.0
		sstyle.content_margin_top = 4.0
		sstyle.content_margin_bottom = 4.0
		spanel.add_theme_stylebox_override("panel", sstyle)
		slots_row.add_child(spanel)

		var sh: HBoxContainer = HBoxContainer.new()
		spanel.add_child(sh)

		var slbl: Label = Label.new()
		slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slbl.add_theme_font_size_override("font_size", 12)
		sh.add_child(slbl)
		_guild_slot_labels.append(slbl)

		var xbtn: Button = Button.new()
		xbtn.text = "Dismiss"
		xbtn.focus_mode = Control.FOCUS_NONE
		var slot_capture: int = s_idx
		xbtn.pressed.connect(func() -> void:
			PartyManager.dismiss_companion_at(slot_capture)
			_refresh_guild_menu_state()
		)
		sh.add_child(xbtn)
		_guild_slot_dismiss_btns.append(xbtn)

	var recruit_list: VBoxContainer = VBoxContainer.new()
	recruit_list.add_theme_constant_override("separation", 5)
	content_vbox.add_child(recruit_list)

	_guild_recruit_buttons.clear()
	_guild_dismiss_buttons.clear()
	_guild_count_labels.clear()

	for cls: ClassProfile in PartyManager.get_all_classes():
		var rpanel: PanelContainer = PanelContainer.new()
		var rstyle: StyleBoxFlat = StyleBoxFlat.new()
		rstyle.bg_color = Color(0.10, 0.13, 0.20, 0.88)
		rstyle.border_color = Color(0.32, 0.38, 0.50, 0.65)
		rstyle.set_border_width_all(1)
		rstyle.set_corner_radius_all(6)
		rstyle.content_margin_left = 10.0
		rstyle.content_margin_right = 10.0
		rstyle.content_margin_top = 4.0
		rstyle.content_margin_bottom = 4.0
		rpanel.add_theme_stylebox_override("panel", rstyle)
		recruit_list.add_child(rpanel)

		var rh: HBoxContainer = HBoxContainer.new()
		rh.add_theme_constant_override("separation", 10)
		rpanel.add_child(rh)

		var ric: TextureRect = TextureRect.new()
		ric.custom_minimum_size = Vector2(22.0, 22.0)
		ric.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ric.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ric.texture = cls.get_hud_icon() if cls.get_hud_icon() != null else ICON_MELEE
		rh.add_child(ric)

		var rinfo: Label = Label.new()
		rinfo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rinfo.text = "%s  —  HP %d | Spd %.2f | AI Range %.1fm | Cost %dg" % [
			cls.display_name,
			roundi(cls.max_hp),
			cls.move_speed,
			cls.preferred_range,
			cls.recruit_cost,
		]
		rinfo.add_theme_font_size_override("font_size", 11)
		rinfo.add_theme_color_override("font_color", Color(0.90, 0.93, 0.98))
		rh.add_child(rinfo)

		var cnt_lbl: Label = Label.new()
		cnt_lbl.add_theme_font_size_override("font_size", 12)
		cnt_lbl.add_theme_color_override("font_color", Color(0.65, 0.95, 0.80))
		rh.add_child(cnt_lbl)
		_guild_count_labels[cls.class_id] = cnt_lbl

		var cls_ref: ClassProfile = cls
		var rec_btn: Button = Button.new()
		rec_btn.text = "+ Recruit"
		rec_btn.focus_mode = Control.FOCUS_NONE
		rec_btn.add_theme_font_size_override("font_size", 11)
		rec_btn.pressed.connect(func() -> void:
			PartyManager.recruit_companion(cls_ref)
			_refresh_guild_menu_state()
		)
		rh.add_child(rec_btn)
		_guild_recruit_buttons[cls.class_id] = rec_btn

		var dis_btn: Button = Button.new()
		dis_btn.text = "- Dismiss"
		dis_btn.focus_mode = Control.FOCUS_NONE
		dis_btn.add_theme_font_size_override("font_size", 11)
		dis_btn.pressed.connect(func() -> void:
			PartyManager.dismiss_companion_by_class(cls_ref.class_id)
			_refresh_guild_menu_state()
		)
		rh.add_child(dis_btn)
		_guild_dismiss_buttons[cls.class_id] = dis_btn

	var footer_hint: Label = Label.new()
	footer_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer_hint.text = "Tip: Press [Q] in combat to toggle ATTACK / FOLLOW • Press [R] to Reset Arena & Revive Downed Allies"
	footer_hint.add_theme_font_size_override("font_size", 11)
	footer_hint.add_theme_color_override("font_color", Color(0.72, 0.76, 0.84))
	root_vbox.add_child(footer_hint)

	if get_viewport() != null:
		get_viewport().size_changed.connect(_update_guild_modal_responsive_size)
	_update_guild_modal_responsive_size()
	_refresh_guild_menu_state()


func _set_backpack_open(open: bool) -> void:
	if _backpack_overlay == null:
		return
	if open and _guild_overlay != null and _guild_overlay.visible:
		_guild_overlay.visible = false
	_backpack_overlay.visible = open
	if open:
		_backpack_overlay.refresh_ui()
	if is_instance_valid(_player):
		var any_open: bool = (_guild_overlay != null and _guild_overlay.visible) or _backpack_overlay.visible
		_player.set_ui_input_blocked(any_open)


func _set_guild_menu_open(open: bool) -> void:
	if _guild_overlay == null:
		return
	if open and _backpack_overlay != null and _backpack_overlay.visible:
		_backpack_overlay.visible = false
	_guild_overlay.visible = open
	if is_instance_valid(_player):
		var any_open: bool = _guild_overlay.visible or (_backpack_overlay != null and _backpack_overlay.visible)
		_player.set_ui_input_blocked(any_open)
	if open:
		_update_guild_modal_responsive_size()
		_refresh_guild_menu_state()


func _refresh_guild_menu_state() -> void:
	if _guild_overlay == null:
		return
	var active_cls: ClassProfile = PartyManager.player_class
	for cls: ClassProfile in PartyManager.get_all_classes():
		var btn: Button = _guild_class_buttons.get(cls.class_id) as Button
		if btn != null:
			var is_current: bool = (active_cls != null and active_cls.class_id == cls.class_id)
			btn.text = "ACTIVE" if is_current else ("Play " + cls.display_name)
			btn.disabled = is_current

	var comps := PartyManager.recruited_companions
	if _guild_party_header_label != null:
		_guild_party_header_label.text = "2. COMPANION AI PARTY (%d / %d Active)" % [
			comps.size(),
			PartyManager.MAX_COMPANIONS,
		]
	if _guild_order_btn != null:
		_guild_order_btn.text = "Order: %s [Q]" % PartyManager.get_command_mode_name()
	if _guild_clear_btn != null:
		_guild_clear_btn.disabled = comps.is_empty()

	for s_idx in range(_guild_slot_labels.size()):
		var slbl := _guild_slot_labels[s_idx]
		var xbtn := _guild_slot_dismiss_btns[s_idx]
		if s_idx < comps.size() and comps[s_idx] != null:
			slbl.text = "Slot %d: %s" % [s_idx + 1, comps[s_idx].display_name]
			slbl.add_theme_color_override("font_color", Color(0.75, 0.98, 0.88))
			xbtn.visible = true
		else:
			slbl.text = "Slot %d: (Empty)" % [s_idx + 1]
			slbl.add_theme_color_override("font_color", Color(0.55, 0.60, 0.68))
			xbtn.visible = false

	var can_add_more: bool = PartyManager.can_recruit()
	for cls: ClassProfile in PartyManager.get_all_classes():
		var count: int = PartyManager.get_recruited_count_for_class(cls.class_id)
		var clbl: Label = _guild_count_labels.get(cls.class_id) as Label
		if clbl != null:
			clbl.text = "x%d" % count if count > 0 else ""
		var rbtn: Button = _guild_recruit_buttons.get(cls.class_id) as Button
		if rbtn != null:
			rbtn.disabled = not can_add_more
		var dbtn: Button = _guild_dismiss_buttons.get(cls.class_id) as Button
		if dbtn != null:
			dbtn.disabled = (count <= 0)


func _on_party_companions_changed(_companions: Array[ClassProfile]) -> void:
	_sync_companions_in_arena(true)


func _on_party_command_mode_changed(_new_mode: int, _mode_name: String) -> void:
	_update_command_badge(true)
	_refresh_guild_menu_state()


func _update_command_badge(animate_pop: bool) -> void:
	if _command_badge_label == null or _command_badge_style == null:
		return
	var is_atk := PartyManager.is_attack_command()
	if is_atk:
		_command_badge_label.text = "[Q] ATTACK"
		_command_badge_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.38))
		_command_badge_style.bg_color = Color(0.16, 0.09, 0.04, 0.88)
		_command_badge_style.border_color = Color(1.0, 0.76, 0.28, 0.95)
	else:
		_command_badge_label.text = "[Q] FOLLOW"
		_command_badge_label.add_theme_color_override("font_color", Color(0.48, 0.96, 0.88))
		_command_badge_style.bg_color = Color(0.05, 0.14, 0.16, 0.88)
		_command_badge_style.border_color = Color(0.38, 0.90, 0.84, 0.95)

	if animate_pop and _command_badge_panel != null:
		if _command_pop_tween != null and _command_pop_tween.is_valid():
			_command_pop_tween.kill()
		_command_badge_panel.pivot_offset = _command_badge_panel.size * 0.5
		_command_badge_panel.scale = Vector2(1.18, 1.18)
		_command_pop_tween = create_tween()
		_command_pop_tween.set_trans(Tween.TRANS_BACK)
		_command_pop_tween.set_ease(Tween.EASE_OUT)
		_command_pop_tween.tween_property(_command_badge_panel, "scale", Vector2.ONE, 0.18)


func _apply_player_class_to_hud(cls: ClassProfile, animate_pop: bool) -> void:
	if cls == null:
		return
	if _player_class_title_label != null:
		_player_class_title_label.text = cls.display_name.to_upper()
	if _debug_profile_label != null:
		_debug_profile_label.text = "Class: %s (%s)" % [
			cls.display_name,
			cls.attack_profile.display_name if cls.attack_profile != null else "Unarmed",
		]
	if _weapon_icon_rect != null:
		var eq_weapon: ItemData = InventoryManager.equipped_weapon
		var tex: Texture2D = null
		if eq_weapon != null and eq_weapon.is_usable_by_class(cls.class_id):
			tex = eq_weapon.get_icon()
		if tex == null:
			tex = cls.get_hud_icon()
		_weapon_icon_rect.texture = tex if tex != null else ICON_MELEE

	if animate_pop and _weapon_frame != null:
		if _icon_pop_tween != null and _icon_pop_tween.is_valid():
			_icon_pop_tween.kill()
		_weapon_frame.pivot_offset = _weapon_frame.size * 0.5
		_weapon_frame.scale = Vector2(1.22, 1.22)
		_icon_pop_tween = create_tween()
		_icon_pop_tween.set_trans(Tween.TRANS_BACK)
		_icon_pop_tween.set_ease(Tween.EASE_OUT)
		_icon_pop_tween.tween_property(_weapon_frame, "scale", Vector2.ONE, 0.20)


func _refresh_debug_shield_label(shield: ShieldProfile) -> void:
	if _debug_shield_label == null:
		return
	if shield != null:
		_debug_shield_label.text = "Active Shield: " + shield.format_summary()
	else:
		_debug_shield_label.text = "Active Shield: None (Class has no Parry/Shield)"


func _on_player_defense_state_changed(state: StringName) -> void:
	_apply_weapon_border_state(state)


func _apply_weapon_border_state(state: StringName) -> void:
	if _weapon_frame_style == null:
		return
	match state:
		&"parry":
			_weapon_frame_style.border_color = FRAME_BORDER_PARRY
			_weapon_frame_style.bg_color = FRAME_BG_PARRY
			_weapon_frame_style.set_border_width_all(4)
			_weapon_frame_style.shadow_color = Color(1.0, 0.86, 0.20, 0.72)
			_weapon_frame_style.shadow_size = 9
		&"guard":
			_weapon_frame_style.border_color = FRAME_BORDER_GUARD
			_weapon_frame_style.bg_color = FRAME_BG_GUARD
			_weapon_frame_style.set_border_width_all(3)
			_weapon_frame_style.shadow_color = Color(0.48, 0.76, 1.0, 0.56)
			_weapon_frame_style.shadow_size = 7
		_:
			_weapon_frame_style.border_color = FRAME_BORDER_DEFAULT
			_weapon_frame_style.bg_color = FRAME_BG_DEFAULT
			_weapon_frame_style.set_border_width_all(3)
			_weapon_frame_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
			_weapon_frame_style.shadow_size = 5
	if _weapon_frame != null:
		_weapon_frame.queue_redraw()


func _on_player_health_changed(cur: float, mx: float) -> void:
	if _hp_bar == null or _hp_delay_bar == null or _hp_label == null:
		return
	var prev_max := _hp_bar.max_value
	_hp_bar.max_value = mx
	_hp_delay_bar.max_value = mx
	_hp_bar.value = cur
	_hp_label.text = "%d / %d" % [roundi(cur), roundi(mx)]

	if _hp_delay_tween != null and _hp_delay_tween.is_valid():
		_hp_delay_tween.kill()

	if cur < _last_hp_value and is_equal_approx(mx, prev_max):
		_hp_delay_tween = create_tween()
		_hp_delay_tween.tween_interval(0.16)
		_hp_delay_tween.tween_property(_hp_delay_bar, "value", cur, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_hp_delay_bar.value = cur

	_last_hp_value = cur


func _on_player_stamina_changed(cur: float, mx: float) -> void:
	if _stamina_bar == null:
		return
	_stamina_bar.max_value = maxf(1.0, mx)
	_stamina_bar.value = clampf(cur, 0.0, maxf(1.0, mx))


func _on_player_stamina_insufficient(_required: float, _current: float) -> void:
	if _stamina_flash_rect == null or _stamina_frame_style == null:
		return
	if _stamina_flash_tween != null and _stamina_flash_tween.is_valid():
		_stamina_flash_tween.kill()
	var base_border: Color = Color(0.74, 0.58, 0.26, 0.92)
	var warn_border: Color = Color(1.0, 0.30, 0.10, 1.0)
	_stamina_flash_rect.color = Color(1.0, 0.26, 0.08, 0.0)
	_stamina_frame_style.border_color = warn_border
	_stamina_flash_tween = create_tween()
	_stamina_flash_tween.tween_property(_stamina_flash_rect, "color:a", 0.80, 0.06)
	_stamina_flash_tween.tween_property(_stamina_flash_rect, "color:a", 0.15, 0.07)
	_stamina_flash_tween.tween_property(_stamina_flash_rect, "color:a", 0.72, 0.06)
	_stamina_flash_tween.tween_property(_stamina_flash_rect, "color:a", 0.0, 0.15)
	_stamina_flash_tween.parallel().tween_property(_stamina_frame_style, "border_color", base_border, 0.20)


func _update_ai_label() -> void:
	if _debug_ai_label == null:
		return
	if _ai_active:
		_debug_ai_label.text = "Skeleton Mode: ACTIVE COMBAT AI (Press [T] for Dummy Mode)"
		_debug_ai_label.add_theme_color_override("font_color", Color(1.0, 0.62, 0.45))
	else:
		_debug_ai_label.text = "Skeleton Mode: TRAINING DUMMY (Press [T] for Active AI)"
		_debug_ai_label.add_theme_color_override("font_color", Color(0.55, 0.95, 0.65))


func _disable_hud_input_blocking(node: Node) -> void:
	if node is Control:
		var ctrl := node as Control
		ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ctrl.focus_mode = Control.FOCUS_NONE
	for child in node.get_children():
		_disable_hud_input_blocking(child)
