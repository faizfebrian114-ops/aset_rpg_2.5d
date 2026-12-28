extends Node3D
## First Playable 2.5D Outdoor RPG Map: Forest Outskirts (`res://scenes/forest_outskirts.tscn`)
## Features:
##  - 3 Horizontal/Diagonal Playable Zones tailored for 2.5D Diorama Camera:
##      * Zone 1 (West / Left): Adventurer Camp & Safe Zone (Player + Companion spawn, campfire, logs/stumps)
##      * Zone 2 (Center): Winding Forest Trail with navigable tree/boulder obstacles & Encounter 1 (Warrior + Rogue)
##      * Zone 3 (East / Right): Final Forest Clearing with Encounter 2 (Warrior + Rogue + Mage) & Golden Chest Shrine
##  - Strict 2.5D Camera Visibility: Tall canopy trees strictly on -Z backline & far -X/+X borders; low props only on +Z
##  - Runtime-baked `NavigationRegion3D` (`PARSED_GEOMETRY_STATIC_COLLIDERS`) driving `NavigationAgent3D` on AI
##  - Full Single-Class Player, `PartyManager`, Minimalist RPG HUD, Mini Party Bar, [G] Guild Menu, [Q]/[E]/[R]/[T]/[F1]

const PLAYER_SCENE: PackedScene = preload("res://actors/player_25d.tscn")
const COMPANION_SCENE: PackedScene = preload("res://actors/companion_ally.tscn")
const SKELETON_SCENE: PackedScene = preload("res://actors/skeleton_enemy.tscn")

const ICON_MELEE: Texture2D = preload("res://assets/ui/icon_melee.svg")
const ICON_COIN: Texture2D = preload("res://assets/ui/icon_coin.svg")

# --- Verified KayKit Forest Nature Pack 1.0 glTF Assets ---
const TREE_1_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_1_A_Color1.gltf")
const TREE_1_B: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_1_B_Color1.gltf")
const TREE_1_C: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_1_C_Color1.gltf")
const TREE_2_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_2_A_Color1.gltf")
const TREE_2_C: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_2_C_Color1.gltf")
const TREE_3_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_3_A_Color1.gltf")
const TREE_3_B: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_3_B_Color1.gltf")
const TREE_4_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_4_A_Color1.gltf")
const TREE_4_B: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_4_B_Color1.gltf")
const TREE_BARE_1_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_Bare_1_A_Color1.gltf")
const TREE_BARE_2_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_Bare_2_A_Color1.gltf")

const ROCK_1_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Rock_1_A_Color1.gltf")
const ROCK_1_C: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Rock_1_C_Color1.gltf")
const ROCK_1_F: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Rock_1_F_Color1.gltf")
const ROCK_1_J: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Rock_1_J_Color1.gltf")
const ROCK_2_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Rock_2_A_Color1.gltf")
const ROCK_2_B: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Rock_2_B_Color1.gltf")
const ROCK_2_C: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Rock_2_C_Color1.gltf")
const ROCK_2_D: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Rock_2_D_Color1.gltf")
const ROCK_2_F: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Rock_2_F_Color1.gltf")

const BUSH_1_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Bush_1_A_Color1.gltf")
const BUSH_2_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Bush_2_A_Color1.gltf")
const BUSH_2_C: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Bush_2_C_Color1.gltf")
const BUSH_3_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Bush_3_A_Color1.gltf")
const BUSH_4_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Bush_4_A_Color1.gltf")

const GRASS_1_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Grass_1_A_Color1.gltf")
const GRASS_1_C: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Grass_1_C_Color1.gltf")
const GRASS_2_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Grass_2_A_Color1.gltf")
const GRASS_2_C: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Grass_2_C_Color1.gltf")

# --- Companion Camp & Landmark Props (ResourceBits, Quaternius Village & Dungeon Pack) ---
const WOOD_LOG_A: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Wood_Log_A.gltf")
const WOOD_LOG_B: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Wood_Log_B.gltf")
const WOOD_LOG_STACK: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Wood_Log_Stack.gltf")
const WOOD_PLANK_B: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Wood_Plank_B.gltf")
const STONE_BRICKS_SMALL: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Stone_Bricks_Stack_Small.gltf")
const STONE_BRICK: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Stone_Brick.gltf")
const STONE_CHUNKS_SMALL: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Stone_Chunks_Small.gltf")
const BARREL_SMALL: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/barrel_small.gltf")
const TORCH_LIT: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/torch_lit.gltf")
const RUBBLE_HALF: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/rubble_half.gltf")
const D_COLUMN: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/column.gltf")
const D_FLOOR_TILE_SMALL: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/floor_tile_small.gltf")
const D_FLOOR_BROKEN_A: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/floor_tile_small_broken_A.gltf")
const D_FLOOR_BROKEN_B: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/floor_tile_small_broken_B.gltf")
const D_FLOOR_WEEDS_A: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/floor_tile_small_weeds_A.gltf")
const D_FLOOR_WEEDS_B: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/floor_tile_small_weeds_B.gltf")
const D_BARRIER_HALF: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/barrier_half.gltf")
const D_CHEST_WOOD: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/chest.gltf")
const D_TRUNK_SMALL: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/trunk_small_A.gltf")
const D_SWORD_SHIELD_BROKEN: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/sword_shield_broken.gltf")
const D_CANDLE_TRIPLE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/candle_triple.gltf")
const SKEL_SHIELD_BROKEN: PackedScene = preload("res://KayKit_Skeletons_1.1_FREE/KayKit_Skeletons_1.1_FREE/assets/gltf/Skeleton_Shield_Small_B.gltf")
const SKEL_ARROW_BROKEN: PackedScene = preload("res://KayKit_Skeletons_1.1_FREE/KayKit_Skeletons_1.1_FREE/assets/gltf/Skeleton_Arrow_Broken.gltf")

# --- Quaternius Medieval Village MegaKit Assets (Uniform Open West Gate matching Oakvale East Gate) ---
const Q_CORNER_EXT_WOOD: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Corner_Exterior_Wood.gltf")
const Q_CORNER_WIDE_WOOD: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Corner_ExteriorWide_Wood.gltf")
const Q_PROP_SUPPORT: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Prop_Support.gltf")
const Q_ROOF_WOOD_2X1_L: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Roof_Wooden_2x1_L.gltf")
const Q_ROOF_WOOD_2X1_CENTER: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Roof_Wooden_2x1_Center.gltf")
const Q_ROOF_WOOD_2X1_R: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Roof_Wooden_2x1_R.gltf")
const Q_FENCE_SINGLE: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Prop_WoodenFence_Single.gltf")
const Q_FENCE_EXT1: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Prop_WoodenFence_Extension1.gltf")
const Q_FENCE_EXT2: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Prop_WoodenFence_Extension2.gltf")

const MAP_BOUNDS_MIN: Vector2 = Vector2(-24.4, -13.6)
const MAP_BOUNDS_MAX: Vector2 = Vector2(24.4, 13.6)
const CAMERA_X_MIN: float = -24.0
const CAMERA_X_MAX: float = 24.0
const CAMERA_Z_MIN_TRAIL: float = -6.8
const CAMERA_Z_MAX_TRAIL: float = 6.4
const CAMERA_Z_MIN_ZONE3: float = -13.4
const CAMERA_Z_MAX_ZONE3: float = 13.6
const DEFAULT_ENEMY_AGGRO_RADIUS: float = 11.0

# 4 lightweight shared tree canopy tint presets (reused across all leafy trees)
const TREE_CANOPY_TINTS: Array[Color] = [
	Color(0.98, 1.00, 0.95, 1.0), # Natural lush forest green
	Color(0.94, 0.95, 0.76, 1.0), # Warm moss green
	Color(0.74, 0.84, 0.78, 1.0), # Deep shaded woodland green
	Color(1.08, 1.12, 0.80, 1.0), # Bright sunlit yellow-green
]

const FRAME_BORDER_DEFAULT: Color = Color(0.78, 0.60, 0.28, 0.96)
const FRAME_BG_DEFAULT: Color = Color(0.07, 0.08, 0.12, 0.88)
const FRAME_BORDER_PARRY: Color = Color(1.0, 0.88, 0.22, 1.0)
const FRAME_BG_PARRY: Color = Color(0.20, 0.15, 0.05, 0.92)
const FRAME_BORDER_GUARD: Color = Color(0.58, 0.82, 1.0, 1.0)
const FRAME_BG_GUARD: Color = Color(0.07, 0.13, 0.21, 0.90)

var _nav_region: NavigationRegion3D
var _west_gate_root: Node3D
var _zone1_root: Node3D
var _zone2_root: Node3D
var _zone3_root: Node3D
var _zone3_north_root: Node3D
var _zone3_south_root: Node3D
var _backdrop_root: Node3D
var _foreground_root: Node3D
var _atmosphere_root: Node3D

var _flicker_lights: Array[Dictionary] = []
var _flicker_time: float = 0.0
var _campfire_core_mesh: MeshInstance3D
var _tree_canopy_materials: Array[BaseMaterial3D] = []
var _tree_tint_counter: int = 0

var _player: Player25D
var _camera: Camera25D
var _camera_follow_anchor: Node3D
var _dungeon_toast_cooldown: float = 0.0
var _active_spawn_tag: StringName = &"from_village"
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
var _zone_banner_label: Label

# Economy, Backpack Badge, Loot Feed & Chest Prompt HUD
var _gold_badge_panel: PanelContainer
var _gold_value_label: Label
var _gold_pop_tween: Tween
var _bag_badge_panel: PanelContainer
var _bag_badge_style: StyleBoxFlat
var _bag_badge_label: Label
var _loot_feed_vbox: VBoxContainer
var _interact_prompt_panel: PanelContainer
var _interact_prompt_label: Label
var _backpack_overlay: BackpackUI
var _pause_menu: PauseMenuUI = null
var _treasure_chest: InteractableChest
var _west_village_portal: SceneTransitionPortal
var _south_dungeon_portal: SceneTransitionPortal
var _active_prompt_sources: Dictionary = {}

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

# Hidden Debug Panel ([F1] toggle)
var _debug_panel: PanelContainer
var _debug_profile_label: Label
var _debug_shield_label: Label
var _debug_badge_label: Label
var _debug_phase_label: Label
var _debug_ai_label: Label


func _ready() -> void:
	_active_spawn_tag = PartyManager.consume_next_spawn_point(&"from_village")
	_resolve_or_create_scene_containers()
	_assemble_west_village_border_gate()
	_populate_zone1_camp()
	_populate_zone2_trail()
	_populate_zone3_clearing()
	_populate_zone3_north_trail()
	_populate_zone3_south_dungeon_entrance()
	_populate_stepping_stones()
	_populate_perimeter_and_foreground()
	_populate_atmosphere_particles()
	_bake_forest_navigation_mesh()

	_spawn_player_and_camera()
	_spawn_forest_encounters()
	_build_hud()

	PartyManager.companions_changed.connect(_on_party_companions_changed)
	PartyManager.command_mode_changed.connect(_on_party_command_mode_changed)
	InventoryManager.gold_changed.connect(_on_inventory_gold_changed)
	InventoryManager.inventory_changed.connect(_on_inventory_slots_changed)
	InventoryManager.equipment_changed.connect(_on_inventory_equipment_changed)
	InventoryManager.loot_notified.connect(_on_inventory_loot_notified)

	_sync_companions_in_map(false)
	_update_command_badge(false)
	_refresh_hud_gold_and_bag(false)

	AudioManager.play_bgm(&"forest")
	SceneTransitionPortal.play_arrival_fade_in(self, 0.28)
	if _active_spawn_tag == &"from_village":
		InventoryManager.notify_message(
			"Memasuki Forest Outskirts — Waspada Musuh di Zona 2 & 3!",
			Color(1.0, 0.86, 0.42)
		)
	elif _active_spawn_tag == &"from_dungeon" or _active_spawn_tag == &"south_dungeon" or _active_spawn_tag == &"crypt_entrance":
		InventoryManager.notify_message(
			"Kembali dari Ancient Crypt — Menuju Bundaran Zone 3",
			Color(0.84, 0.66, 1.0)
		)


func _process(delta: float) -> void:
	_update_fire_light_flicker(delta)
	_update_camera_follow_anchor()
	if _dungeon_toast_cooldown > 0.0:
		_dungeon_toast_cooldown = maxf(0.0, _dungeon_toast_cooldown - delta)
	if _zone_banner_label != null and is_instance_valid(_player):
		var px: float = _player.global_position.x
		var pz: float = _player.global_position.z
		if px < -11.5:
			_zone_banner_label.text = "Forest Outskirts — Zone 1: Camp (Safe Zone)"
		elif px < 8.5:
			_zone_banner_label.text = "Forest Outskirts — Zone 2: Woodland Trail"
		elif pz < -5.6:
			_zone_banner_label.text = "Forest Outskirts — Zone 3: Jalur Hutan Dalam (Cabang Utara)"
		elif pz > 5.4:
			_zone_banner_label.text = "Forest Outskirts — Zone 3: Gerbang Ancient Crypt (Cabang Selatan)"
		else:
			_zone_banner_label.text = "Forest Outskirts — Zone 3: Ancient Clearing"


func _input(event: InputEvent) -> void:
	if _pause_menu != null and _pause_menu.is_menu_open():
		return
	if _is_any_modal_open():
		return
	if not event.is_action_pressed(&"interact"):
		return
	if not is_instance_valid(_south_dungeon_portal) or not is_instance_valid(_player):
		return
	if _player.is_dead() or _player.is_ui_input_blocked():
		return
	var diff: Vector3 = _player.global_position - _south_dungeon_portal.global_position
	diff.y = 0.0
	if diff.length() >= _south_dungeon_portal.interact_radius:
		return
	var target_path: String = _south_dungeon_portal.target_scene_path
	if target_path.is_empty() or not ResourceLoader.exists(target_path):
		get_viewport().set_input_as_handled()
		if _dungeon_toast_cooldown <= 0.0:
			_dungeon_toast_cooldown = 0.65
			InventoryManager.notify_message(
				"Pintu Ancient Crypt masih tersegel — Area Mini Dungeon (res://scenes/mini_dungeon.tscn) belum tersedia.",
				Color(0.84, 0.66, 1.0)
			)
			HitFeedback.spawn_loot_callout(
				"Ancient Crypt Tersegel",
				_south_dungeon_portal.global_position + Vector3(0.0, 2.05, 0.0),
				Color(0.86, 0.68, 1.0)
			)


func _update_fire_light_flicker(delta: float) -> void:
	_flicker_time += delta
	for entry: Dictionary in _flicker_lights:
		var light_node: OmniLight3D = entry["light"] as OmniLight3D
		if not is_instance_valid(light_node):
			continue
		var base_energy: float = float(entry["base_energy"])
		var base_range: float = float(entry["base_range"])
		var phase: float = float(entry["phase"])
		var speed: float = float(entry["speed"])
		var amp: float = float(entry["amp"])
		var wave_a: float = sin(_flicker_time * speed + phase)
		var wave_b: float = sin(_flicker_time * (speed * 2.31) + phase * 1.7)
		var wave_c: float = cos(_flicker_time * (speed * 0.63) + phase * 0.5)
		var combined: float = wave_a * 0.52 + wave_b * 0.30 + wave_c * 0.18
		light_node.light_energy = maxf(0.4, base_energy + combined * amp)
		light_node.omni_range = maxf(2.0, base_range + combined * (amp * 0.65))
	if is_instance_valid(_campfire_core_mesh):
		var core_pulse: float = 1.0 + 0.08 * sin(_flicker_time * 9.5) + 0.05 * cos(_flicker_time * 16.0)
		_campfire_core_mesh.scale = Vector3(core_pulse, 0.92 + 0.14 * core_pulse, core_pulse)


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

	if _is_any_modal_open():
		return

	if event.is_action_pressed(&"toggle_ai"):
		_ai_active = not _ai_active
		for child: Node in _enemies_container.get_children():
			if child is SkeletonEnemy:
				(child as SkeletonEnemy).ai_enabled = _ai_active
		_update_ai_label()
	elif event.is_action_pressed(&"respawn_enemies"):
		_reset_forest_encounters()


func _reset_forest_encounters() -> void:
	for drop_node: Node in get_tree().get_nodes_in_group("loot_pickups"):
		if is_instance_valid(drop_node):
			drop_node.queue_free()
	if is_instance_valid(_treasure_chest):
		_treasure_chest.reset_chest()
	_spawn_forest_encounters()
	for comp: CompanionAlly in _active_companion_nodes:
		if is_instance_valid(comp):
			comp.revive_full()
	if is_instance_valid(_player):
		_player.revive_full()
	HitFeedback.spawn_floating_text(
		"ENCOUNTERS & CHEST RESET!",
		_player.global_position + Vector3(0.0, 2.35, 0.0) if is_instance_valid(_player) else Vector3.ZERO,
		HitFeedback.FloatingTextType.PARTY_ORDER_FOLLOW
	)


func _resolve_or_create_scene_containers() -> void:
	_nav_region = get_node_or_null("NavigationRegion3D") as NavigationRegion3D
	if _nav_region == null:
		_nav_region = NavigationRegion3D.new()
		_nav_region.name = "NavigationRegion3D"
		add_child(_nav_region)

	_west_gate_root = _nav_region.get_node_or_null("WestVillageGate") as Node3D
	if _west_gate_root == null:
		_west_gate_root = Node3D.new()
		_west_gate_root.name = "WestVillageGate"
		_nav_region.add_child(_west_gate_root)

	_zone1_root = _nav_region.get_node_or_null("Zone1_Camp") as Node3D
	if _zone1_root == null:
		_zone1_root = Node3D.new()
		_zone1_root.name = "Zone1_Camp"
		_nav_region.add_child(_zone1_root)

	_zone2_root = _nav_region.get_node_or_null("Zone2_ForestTrail") as Node3D
	if _zone2_root == null:
		_zone2_root = Node3D.new()
		_zone2_root.name = "Zone2_ForestTrail"
		_nav_region.add_child(_zone2_root)

	_zone3_root = _nav_region.get_node_or_null("Zone3_FinalClearing") as Node3D
	if _zone3_root == null:
		_zone3_root = Node3D.new()
		_zone3_root.name = "Zone3_FinalClearing"
		_nav_region.add_child(_zone3_root)

	_zone3_north_root = _nav_region.get_node_or_null("Zone3_NorthTrail") as Node3D
	if _zone3_north_root == null:
		_zone3_north_root = Node3D.new()
		_zone3_north_root.name = "Zone3_NorthTrail"
		_nav_region.add_child(_zone3_north_root)

	_zone3_south_root = _nav_region.get_node_or_null("Zone3_SouthDungeon") as Node3D
	if _zone3_south_root == null:
		_zone3_south_root = Node3D.new()
		_zone3_south_root.name = "Zone3_SouthDungeon"
		_nav_region.add_child(_zone3_south_root)

	_backdrop_root = get_node_or_null("BackdropForest") as Node3D
	if _backdrop_root == null:
		_backdrop_root = Node3D.new()
		_backdrop_root.name = "BackdropForest"
		add_child(_backdrop_root)

	_foreground_root = get_node_or_null("ForegroundLowProps") as Node3D
	if _foreground_root == null:
		_foreground_root = Node3D.new()
		_foreground_root.name = "ForegroundLowProps"
		add_child(_foreground_root)

	_atmosphere_root = get_node_or_null("AtmosphereFX") as Node3D
	if _atmosphere_root == null:
		_atmosphere_root = Node3D.new()
		_atmosphere_root.name = "AtmosphereFX"
		add_child(_atmosphere_root)

	_companions_container = get_node_or_null("Companions") as Node3D
	if _companions_container == null:
		_companions_container = Node3D.new()
		_companions_container.name = "Companions"
		add_child(_companions_container)

	_enemies_container = get_node_or_null("Enemies") as Node3D
	if _enemies_container == null:
		_enemies_container = Node3D.new()
		_enemies_container.name = "Enemies"
		add_child(_enemies_container)

	_treasure_chest = _zone3_root.get_node_or_null("TreasureChestLandmark") as InteractableChest
	_west_village_portal = get_node_or_null("WestVillagePortal") as SceneTransitionPortal
	_south_dungeon_portal = get_node_or_null("SouthDungeonPortal") as SceneTransitionPortal


# =============================================================================
# OPEN TIMBER-AND-STONE WEST VILLAGE BORDER GATE (UNIFORM WITH OAKVALE EAST GATE)
# 3.65m (~3.7m) wide completely clear center gap straddling Z = +1.0 at X = -24.4
# =============================================================================
func _assemble_west_village_border_gate() -> void:
	# North & South Stone-and-Timber Gate Posts (center gap Z in [-0.825, +2.825] is 100% open!)
	_spawn_west_gate_post(Vector3(-24.4, 0.0, -1.40), 0.0)
	_spawn_west_gate_post(Vector3(-24.4, 0.0, 3.40), 180.0)

	# High Overhead Arch Crossbeam & Weather Hood spanning cleanly over the road (Y >= 3.70m)
	var lintel_root: Node3D = Node3D.new()
	lintel_root.name = "WestGateOverheadArch"
	lintel_root.position = Vector3(-24.4, 0.0, 1.0)
	_west_gate_root.add_child(lintel_root)

	# Heavy horizontal timber beam spanning between both posts
	_spawn_decor(lintel_root, WOOD_LOG_A, Vector3(0.0, 3.98, 0.0), 0.0, Vector3(0.82, 0.78, 4.45))

	# Small pitched wooden shingle hood crowning the border gate arch
	_spawn_decor(lintel_root, Q_ROOF_WOOD_2X1_L, Vector3(0.35, 4.12, -1.40), -90.0, Vector3(0.96, 0.65, 0.72))
	_spawn_decor(lintel_root, Q_ROOF_WOOD_2X1_CENTER, Vector3(0.35, 4.12, 0.0), -90.0, Vector3(0.96, 0.65, 0.72))
	_spawn_decor(lintel_root, Q_ROOF_WOOD_2X1_R, Vector3(0.35, 4.12, 1.40), -90.0, Vector3(0.96, 0.65, 0.72))

	# Inward-facing curved timber brackets supporting the lintel overhead
	_spawn_decor(_west_gate_root, Q_PROP_SUPPORT, Vector3(-24.4, 1.08, -1.27), 0.0, Vector3(1.25, 0.95, 0.95))
	_spawn_decor(_west_gate_root, Q_PROP_SUPPORT, Vector3(-24.4, 1.08, 3.27), 180.0, Vector3(1.25, 0.95, 0.95))

	# 2 Lit Sentinel Torches flanking the open gateway (in front of the posts facing Zone 1 Camp)
	_spawn_lit_torch(_west_gate_root, Vector3(-23.62, 0.0, -1.07), Color(1.0, 0.68, 0.24), 2.55, 8.5, 0.7)
	_spawn_lit_torch(_west_gate_root, Vector3(-23.62, 0.0, 3.07), Color(1.0, 0.68, 0.24), 2.55, 8.5, 2.9)

	# Wooden directional signpost pointing West toward Desa Oakvale
	_spawn_west_village_signpost(Vector3(-22.75, 0.0, -1.32))

	# Low rustic wooden perimeter fences flanking North & South of the gate posts (open rural feel)
	var north_fences: Array[float] = [-2.95, -5.00, -6.85]
	for nf_z: float in north_fences:
		_spawn_box_obstacle(_west_gate_root, Q_FENCE_SINGLE, Vector3(-24.55, 0.0, nf_z), 90.0, Vector3.ONE, Vector3(2.05, 0.95, 0.28), Vector3(0.0, 0.48, 0.0))
	var south_fences: Array[float] = [4.95, 6.80]
	for sf_z: float in south_fences:
		_spawn_box_obstacle(_west_gate_root, Q_FENCE_EXT1, Vector3(-24.55, 0.0, sf_z), 90.0, Vector3.ONE, Vector3(2.05, 0.95, 0.28), Vector3(0.0, 0.48, 0.0))

	# Low shrubbery grounding the gate posts (strictly clear of the central road!)
	_spawn_decor(_west_gate_root, BUSH_2_A, Vector3(-25.1, 0.0, -2.40), 32.0, Vector3(0.92, 0.86, 0.92))
	_spawn_decor(_west_gate_root, BUSH_1_A, Vector3(-25.2, 0.0, 4.30), -28.0, Vector3(0.86, 0.82, 0.86))

	# Continuing roadside wooden fences & open woodland corridor beyond the West Gate toward Desa Oakvale
	var road_fence_xs: Array[float] = [-26.75, -28.80, -30.85]
	for rf_idx: int in range(road_fence_xs.size()):
		var rfx: float = road_fence_xs[rf_idx]
		var north_fence_scene: PackedScene = Q_FENCE_SINGLE if (rf_idx % 2 == 0) else Q_FENCE_EXT1
		var south_fence_scene: PackedScene = Q_FENCE_EXT1 if (rf_idx % 2 == 0) else Q_FENCE_EXT2
		_spawn_decor(_backdrop_root, north_fence_scene, Vector3(rfx, 0.0, -1.65), 1.5, Vector3.ONE)
		_spawn_decor(_backdrop_root, south_fence_scene, Vector3(rfx, 0.0, 3.65), -1.5, Vector3.ONE)

	# Lush KayKit woodland trees framing the open dirt road to Oakvale (strictly clear of Z in [-1.8, +3.6]!)
	var beyond_west_trees: Array[Dictionary] = [
		{"scene": TREE_3_A, "pos": Vector3(-26.8, 0.0, -3.6), "rot": 28.0, "sc": 1.04},
		{"scene": TREE_1_A, "pos": Vector3(-27.4, 0.0, 5.1), "rot": -52.0, "sc": 0.98},
		{"scene": TREE_4_A, "pos": Vector3(-30.2, 0.0, -3.2), "rot": 92.0, "sc": 1.16},
		{"scene": TREE_2_A, "pos": Vector3(-30.6, 0.0, 4.9), "rot": 136.0, "sc": 1.08},
		{"scene": TREE_4_B, "pos": Vector3(-33.8, 0.0, -2.9), "rot": 40.0, "sc": 1.22},
		{"scene": TREE_1_C, "pos": Vector3(-34.2, 0.0, 4.7), "rot": -104.0, "sc": 1.12},
		{"scene": TREE_3_B, "pos": Vector3(-31.8, 0.0, -6.4), "rot": 18.0, "sc": 1.14},
		{"scene": TREE_2_C, "pos": Vector3(-32.4, 0.0, 7.2), "rot": -42.0, "sc": 1.06},
	]
	for wt_idx: int in range(beyond_west_trees.size()):
		var wt: Dictionary = beyond_west_trees[wt_idx]
		var wt_sc: float = float(wt["sc"])
		var wt_scene: PackedScene = wt["scene"] as PackedScene
		var wt_node: Node3D = _spawn_decor(
			_backdrop_root,
			wt_scene,
			wt["pos"] as Vector3,
			float(wt["rot"]),
			Vector3(wt_sc, wt_sc, wt_sc)
		)
		if _is_leafy_tree_scene(wt_scene):
			_apply_tree_canopy_variation(wt_node, wt_idx)


func _spawn_west_gate_post(pos: Vector3, rot_y_deg: float) -> void:
	var post_body: StaticBody3D = StaticBody3D.new()
	post_body.name = "WestVillageGatePost"
	post_body.position = pos
	post_body.rotation_degrees.y = rot_y_deg
	_west_gate_root.add_child(post_body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.15, 4.2, 1.15)
	col.shape = box
	col.position = Vector3(0.0, 2.1, 0.0)
	post_body.add_child(col)

	# Carved stone plinth + masonry stones + tall dark-wood post (identical to Oakvale East Gate)
	_spawn_decor(post_body, D_COLUMN, Vector3(0.0, 0.0, 0.0), 0.0, Vector3(1.35, 1.05, 1.35))
	_spawn_decor(post_body, STONE_BRICKS_SMALL, Vector3(0.35, 0.0, 0.35), -22.0, Vector3(0.85, 0.85, 0.85))
	_spawn_decor(post_body, Q_CORNER_WIDE_WOOD, Vector3(0.0, 1.15, 0.0), 0.0, Vector3(1.65, 1.02, 1.65))


func _spawn_west_village_signpost(pos: Vector3) -> void:
	var sign_body: StaticBody3D = StaticBody3D.new()
	sign_body.name = "WestVillageSignpost"
	sign_body.position = pos
	_west_gate_root.add_child(sign_body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var cyl: CylinderShape3D = CylinderShape3D.new()
	cyl.radius = 0.25
	cyl.height = 1.9
	col.shape = cyl
	col.position = Vector3(0.0, 0.95, 0.0)
	sign_body.add_child(col)

	_spawn_decor(sign_body, Q_CORNER_EXT_WOOD, Vector3(0.0, 0.0, 0.0), 0.0, Vector3(0.75, 0.58, 0.75))
	_spawn_decor(sign_body, WOOD_PLANK_B, Vector3(-0.32, 1.44, 0.08), -82.0, Vector3(1.15, 1.45, 0.92))


# =============================================================================
# ZONE 1 (WEST / LEFT): CAMP & SAFE ZONE (X in [-25.0, -11.5])
# Natural clustered camp composition + warm flickering fire & trailhead torch
# =============================================================================
func _populate_zone1_camp() -> void:
	# Cozy Campfire Ring north-west of spawn with flickering golden-orange light
	_build_campfire(Vector3(-21.8, 0.0, -3.3))

	# Resting log bench & stacked firewood with clean box/cylinder colliders
	_spawn_box_obstacle(
		_zone1_root,
		WOOD_LOG_A,
		Vector3(-19.6, 0.26, -3.6),
		16.0,
		Vector3.ONE,
		Vector3(0.60, 0.65, 1.30),
		Vector3(0.0, 0.05, 0.0)
	)
	_spawn_box_obstacle(
		_zone1_root,
		WOOD_LOG_STACK,
		Vector3(-23.2, 0.0, -4.55),
		24.0,
		Vector3(0.95, 0.95, 0.95),
		Vector3(1.55, 1.50, 1.40),
		Vector3(0.0, 0.75, 0.0)
	)
	_spawn_cylinder_obstacle(
		_zone1_root,
		BARREL_SMALL,
		Vector3(-23.3, 0.0, -2.45),
		-18.0,
		Vector3.ONE,
		0.42,
		1.10
	)
	# Small grass & pebble cluster grounding the camp woodpile & barrel
	_spawn_decor(_zone1_root, GRASS_1_A, Vector3(-22.45, 0.0, -3.95), 28.0, Vector3(0.85, 0.85, 0.85))
	_spawn_decor(_zone1_root, GRASS_1_C, Vector3(-22.85, 0.0, -2.05), -40.0, Vector3(0.90, 0.85, 0.90))
	_spawn_decor(_zone1_root, ROCK_2_A, Vector3(-22.65, 0.0, -2.65), 15.0, Vector3(0.95, 0.85, 0.95))

	# Upright cut tree stumps framed by small grass tufts
	_spawn_cut_stump(_zone1_root, Vector3(-17.7, 0.0, -3.9), 15.0, 1.05, true)
	_spawn_decor(_zone1_root, GRASS_1_C, Vector3(-17.3, 0.0, -4.15), 35.0, Vector3(0.85, 0.80, 0.85))
	_spawn_decor(_zone1_root, ROCK_2_A, Vector3(-18.1, 0.0, -3.75), 72.0, Vector3(0.85, 0.75, 0.85))

	_spawn_cut_stump(_zone1_root, Vector3(-22.8, 0.0, 3.8), -32.0, 0.92, false)
	_spawn_decor(_zone1_root, GRASS_1_A, Vector3(-22.4, 0.0, 4.05), 14.0, Vector3(0.82, 0.82, 0.82))
	_spawn_decor(_zone1_root, BUSH_1_A, Vector3(-23.3, 0.0, 4.15), 55.0, Vector3(0.85, 0.80, 0.85))

	# Organic camp perimeter clusters (rock + small stones + grass at base)
	_spawn_rock_accent_cluster(_zone1_root, ROCK_1_A, Vector3(-16.4, 0.0, -4.8), 40.0, 1.0)
	_spawn_bush_cluster(_zone1_root, Vector3(-18.6, 0.0, -5.3), 24.0, 0.82)
	_spawn_bush_cluster(_zone1_root, Vector3(-15.0, 0.0, 4.1), 85.0, 0.76)

	# Trailhead lit torch welcoming the party onto Zone 2 Woodland Trail (flickering warm orange-gold)
	_spawn_lit_torch(_zone1_root, Vector3(-12.4, 0.0, -3.5), Color(1.0, 0.62, 0.20), 2.35, 7.6, 1.4)
	_spawn_rock_accent_cluster(_zone1_root, ROCK_1_C, Vector3(-12.1, 0.0, -4.05), 22.0, 0.92)


func _build_campfire(center: Vector3) -> void:
	var fire_body: StaticBody3D = StaticBody3D.new()
	fire_body.name = "CampfireObstacle"
	fire_body.position = center
	_zone1_root.add_child(fire_body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var cyl: CylinderShape3D = CylinderShape3D.new()
	cyl.radius = 0.54
	cyl.height = 1.0
	col.shape = cyl
	col.position = Vector3(0.0, 0.50, 0.0)
	fire_body.add_child(col)

	# Ring of 8 small KayKit rocks nestled into the scorched hearth ring
	for i: int in range(8):
		var ang: float = TAU * float(i) / 8.0
		var stone_scene: PackedScene = ROCK_1_A if (i % 2 == 0) else ROCK_2_A
		var st: Node3D = stone_scene.instantiate() as Node3D
		st.position = Vector3(cos(ang) * 0.44, 0.0, sin(ang) * 0.44)
		st.rotation_degrees.y = rad_to_deg(-ang) + 25.0
		st.scale = Vector3(0.62, 0.52, 0.62) if (i % 2 == 0) else Vector3(1.40, 1.15, 1.40)
		fire_body.add_child(st)

	# Crossed firewood logs inside ring
	for j: int in range(2):
		var fw: Node3D = WOOD_LOG_B.instantiate() as Node3D
		fw.position = Vector3(0.0, 0.14, 0.0)
		fw.rotation_degrees = Vector3(8.0 if j == 0 else -8.0, 38.0 + float(j) * 82.0, 0.0)
		fw.scale = Vector3(0.55, 0.55, 0.52)
		fire_body.add_child(fw)

	# HDR glowing ember core (catches ACES Glow > 1.05 cleanly)
	_campfire_core_mesh = MeshInstance3D.new()
	_campfire_core_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.19
	sphere.height = 0.32
	var emat: StandardMaterial3D = StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	emat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	emat.albedo_color = Color(2.20, 1.05, 0.24, 0.92)
	sphere.material = emat
	_campfire_core_mesh.mesh = sphere
	_campfire_core_mesh.position = Vector3(0.0, 0.22, 0.0)
	_campfire_core_mesh.add_to_group("combat_vfx")
	fire_body.add_child(_campfire_core_mesh)

	# Rising flame & ember sparks (HDR colors for subtle warm bloom)
	var flames: CPUParticles3D = CPUParticles3D.new()
	flames.amount = 22
	flames.lifetime = 0.82
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 0.17
	flames.direction = Vector3(0.0, 1.0, 0.0)
	flames.spread = 20.0
	flames.gravity = Vector3(0.0, 1.75, 0.0)
	flames.initial_velocity_min = 0.50
	flames.initial_velocity_max = 1.20
	var fmesh: SphereMesh = SphereMesh.new()
	fmesh.radius = 0.062
	fmesh.height = 0.13
	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.vertex_color_use_as_albedo = true
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fmesh.material = fmat
	flames.mesh = fmesh
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(2.40, 1.85, 0.65, 0.95))
	grad.add_point(0.42, Color(1.90, 0.72, 0.16, 0.82))
	grad.set_color(1, Color(0.95, 0.22, 0.04, 0.0))
	flames.color_ramp = grad
	flames.position = Vector3(0.0, 0.24, 0.0)
	flames.add_to_group("combat_vfx")
	fire_body.add_child(flames)

	var fire_light: OmniLight3D = OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.55, 0.16)
	fire_light.light_energy = 2.85
	fire_light.omni_range = 8.4
	fire_light.omni_attenuation = 1.45
	fire_light.position = Vector3(0.0, 0.92, 0.0)
	fire_body.add_child(fire_light)
	_register_flicker_light(fire_light, 2.85, 8.4, 0.0, 6.8, 0.42)


# =============================================================================
# ZONE 2 (CENTER): WOODLAND TRAIL (X in [-11.5, +8.5])
# Clustered boulder & tree obstacles with compact CylinderShape3D colliders
# =============================================================================
func _populate_zone2_trail() -> void:
	# 1. West-trail boulder cluster on south half (1 main rock + 2 small stones + 3 grass tufts)
	_spawn_boulder_cluster(
		_zone2_root,
		ROCK_2_C,
		Vector3(-8.5, 0.0, 1.9),
		32.0,
		0.92,
		0.56,
		1.70
	)

	# 2. Slim bare deadwood tree cluster on north-mid half (leafless -> zero canopy occlusion)
	_spawn_tree_cluster(
		_zone2_root,
		TREE_BARE_1_A,
		Vector3(-6.1, 0.0, -2.5),
		-28.0,
		0.95,
		true,
		0.40,
		2.40
	)

	# 3. North-side trail oak cluster (back -Z edge so characters walking south stay unoccluded)
	_spawn_tree_cluster(
		_zone2_root,
		TREE_1_B,
		Vector3(-1.5, 0.0, -3.7),
		14.0,
		0.90,
		true,
		0.44,
		2.60
	)

	# 4. Mid-trail tactical cover boulder cluster near Encounter 1
	_spawn_boulder_cluster(
		_zone2_root,
		ROCK_2_D,
		Vector3(-0.5, 0.0, 2.3),
		-42.0,
		0.82,
		0.64,
		1.85
	)

	# 5. East-trail mossy boulder cluster & rooted cut stump leading toward Zone 3
	_spawn_boulder_cluster(
		_zone2_root,
		ROCK_1_F,
		Vector3(4.3, 0.0, -1.7),
		74.0,
		1.02,
		0.50,
		1.60
	)
	_spawn_cut_stump(_zone2_root, Vector3(6.6, 0.0, 2.4), -15.0, 1.08, true)
	_spawn_decor(_zone2_root, GRASS_1_A, Vector3(6.2, 0.0, 2.65), 18.0, Vector3(0.85, 0.82, 0.85))
	_spawn_decor(_zone2_root, GRASS_1_C, Vector3(7.05, 0.0, 2.25), -44.0, Vector3(0.80, 0.78, 0.80))
	_spawn_decor(_zone2_root, ROCK_2_A, Vector3(6.85, 0.0, 2.75), 35.0, Vector3(0.95, 0.80, 0.95))

	# Natural trailside bush & meadow clusters (grouped along path shoulders, never uniform grids)
	_spawn_bush_cluster(_zone2_root, Vector3(-10.1, 0.0, -3.4), 22.0, 0.78)
	_spawn_bush_cluster(_zone2_root, Vector3(-4.2, 0.0, 4.1), -38.0, 0.74)
	_spawn_bush_cluster(_zone2_root, Vector3(2.8, 0.0, 3.8), 62.0, 0.78)
	_spawn_bush_cluster(_zone2_root, Vector3(6.2, 0.0, -4.7), -20.0, 0.84)


# =============================================================================
# ZONE 3 (EAST / RIGHT): FINAL CLEARING & TREASURE SHRINE (X in [+8.5, +25.0])
# =============================================================================
func _populate_zone3_clearing() -> void:
	# Clearing tactical cover boulder clusters (wide 5m+ combat lanes for Encounter 2)
	_spawn_boulder_cluster(
		_zone3_root,
		ROCK_2_D,
		Vector3(12.6, 0.0, -2.9),
		24.0,
		0.84,
		0.64,
		1.90
	)
	_spawn_boulder_cluster(
		_zone3_root,
		ROCK_1_F,
		Vector3(13.6, 0.0, 3.3),
		-52.0,
		1.04,
		0.52,
		1.60
	)

	# North-back glade tree cluster (-Z side only so 2.5D camera stays 100% clear)
	_spawn_tree_cluster(
		_zone3_root,
		TREE_3_A,
		Vector3(14.1, 0.0, -6.2),
		36.0,
		0.95,
		true,
		0.48,
		2.60
	)

	# Ancient Treasure Chest Shrine guardian boulder clusters & flickering sanctuary braziers
	_spawn_boulder_cluster(
		_zone3_root,
		ROCK_2_C,
		Vector3(21.4, 0.0, -4.5),
		-18.0,
		0.94,
		0.56,
		1.70
	)
	_spawn_boulder_cluster(
		_zone3_root,
		ROCK_1_F,
		Vector3(21.4, 0.0, 3.7),
		65.0,
		0.98,
		0.50,
		1.60
	)

	_spawn_lit_torch(_zone3_root, Vector3(22.25, 0.08, -2.2), Color(1.0, 0.72, 0.26), 2.45, 7.8, 2.7)
	_spawn_lit_torch(_zone3_root, Vector3(22.25, 0.08, 1.4), Color(1.0, 0.72, 0.26), 2.45, 7.8, 4.9)
	_spawn_decor(_zone3_root, RUBBLE_HALF, Vector3(21.55, 0.0, -2.55), 35.0, Vector3(0.72, 0.72, 0.72))
	_spawn_decor(_zone3_root, RUBBLE_HALF, Vector3(21.55, 0.0, 1.85), -40.0, Vector3(0.72, 0.72, 0.72))

	# Natural clearing rim vegetation clusters (kept outside North/South branch mouths)
	_spawn_bush_cluster(_zone3_root, Vector3(11.1, 0.0, -5.7), 15.0, 0.84)
	_spawn_bush_cluster(_zone3_root, Vector3(14.3, 0.0, 5.4), 42.0, 0.78)
	_spawn_bush_cluster(_zone3_root, Vector3(21.0, 0.0, 5.5), -58.0, 0.76)
	_spawn_rock_accent_cluster(_zone3_root, ROCK_1_A, Vector3(23.7, 0.0, -2.8), 88.0, 0.92)


# =============================================================================
# ZONE 3 NORTH BRANCH (-Z): JALUR HUTAN DALAM (EXPANSION TRAILHEAD)
# =============================================================================
func _populate_zone3_north_trail() -> void:
	if _zone3_north_root == null:
		return

	# 2 Stone-and-Timber Gateway Posts framing the open 4.0m center lane
	_spawn_north_gate_post(Vector3(15.85, 0.0, -9.55), 0.0)
	_spawn_north_gate_post(Vector3(19.85, 0.0, -9.55), 180.0)

	# 2 Warm Lantern Torches welcoming travelers toward the northern trail
	_spawn_lit_torch(_zone3_north_root, Vector3(16.18, 0.0, -9.05), Color(1.0, 0.68, 0.24), 2.40, 8.2, 1.1)
	_spawn_lit_torch(_zone3_north_root, Vector3(19.52, 0.0, -9.05), Color(1.0, 0.68, 0.24), 2.40, 8.2, 3.6)

	# Low rustic wooden barricade closing off the future expansion trailhead (height ~0.92m)
	_spawn_north_barricade(Vector3(17.85, 0.0, -11.25))

	# Wooden directional signpost + floating landmark title on the right shoulder
	_spawn_north_signpost(Vector3(19.35, 0.0, -10.45))

	# Low shoulder bushes & rocky accents grounding the trailhead
	_spawn_bush_cluster(_zone3_north_root, Vector3(15.45, 0.0, -7.85), 24.0, 0.78)
	_spawn_bush_cluster(_zone3_north_root, Vector3(20.35, 0.0, -7.90), -38.0, 0.80)
	_spawn_rock_accent_cluster(_zone3_north_root, ROCK_1_C, Vector3(15.75, 0.0, -10.75), 52.0, 0.82)
	_spawn_rock_accent_cluster(_zone3_north_root, ROCK_1_A, Vector3(20.15, 0.0, -10.85), -44.0, 0.84)
	_spawn_decor(_zone3_north_root, GRASS_1_A, Vector3(16.65, 0.0, -10.95), 18.0, Vector3(0.84, 0.80, 0.84))
	_spawn_decor(_zone3_north_root, GRASS_1_C, Vector3(18.95, 0.0, -10.90), -32.0, Vector3(0.82, 0.78, 0.82))

	# Lush KayKit Forest Nature Pack groves flanking West/East & deepening the vista beyond -Z
	var north_trees: Array[Dictionary] = [
		{"scene": TREE_1_A, "pos": Vector3(14.1, 0.0, -8.8), "rot": 22.0, "sc": 1.04},
		{"scene": TREE_4_A, "pos": Vector3(13.6, 0.0, -11.4), "rot": 74.0, "sc": 1.18},
		{"scene": TREE_2_A, "pos": Vector3(21.7, 0.0, -8.9), "rot": -42.0, "sc": 1.06},
		{"scene": TREE_4_B, "pos": Vector3(22.2, 0.0, -11.6), "rot": 118.0, "sc": 1.20},
		{"scene": TREE_3_A, "pos": Vector3(14.9, 0.0, -13.6), "rot": 58.0, "sc": 1.14},
		{"scene": TREE_1_C, "pos": Vector3(20.9, 0.0, -13.8), "rot": -92.0, "sc": 1.12},
		{"scene": TREE_4_A, "pos": Vector3(12.2, 0.0, -14.8), "rot": 144.0, "sc": 1.22},
		{"scene": TREE_4_B, "pos": Vector3(23.5, 0.0, -14.6), "rot": 36.0, "sc": 1.24},
		{"scene": TREE_3_B, "pos": Vector3(15.6, 0.0, -16.8), "rot": -18.0, "sc": 1.20},
		{"scene": TREE_2_C, "pos": Vector3(20.1, 0.0, -17.2), "rot": 92.0, "sc": 1.18},
		{"scene": TREE_4_A, "pos": Vector3(17.9, 0.0, -18.2), "rot": 12.0, "sc": 1.26},
	]
	for nt_idx: int in range(north_trees.size()):
		var nt: Dictionary = north_trees[nt_idx]
		var nt_sc: float = float(nt["sc"])
		var nt_scene: PackedScene = nt["scene"] as PackedScene
		var nt_node: Node3D = _spawn_decor(
			_backdrop_root,
			nt_scene,
			nt["pos"] as Vector3,
			float(nt["rot"]),
			Vector3(nt_sc, nt_sc, nt_sc)
		)
		if _is_leafy_tree_scene(nt_scene):
			_apply_tree_canopy_variation(nt_node, nt_idx + 2)


func _spawn_north_gate_post(pos: Vector3, rot_y_deg: float) -> void:
	var post_body: StaticBody3D = StaticBody3D.new()
	post_body.name = "NorthTrailGatePost"
	post_body.position = pos
	post_body.rotation_degrees.y = rot_y_deg
	_zone3_north_root.add_child(post_body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.05, 3.6, 1.05)
	col.shape = box
	col.position = Vector3(0.0, 1.8, 0.0)
	post_body.add_child(col)

	_spawn_decor(post_body, D_COLUMN, Vector3(0.0, 0.0, 0.0), 0.0, Vector3(1.24, 0.98, 1.24))
	_spawn_decor(post_body, STONE_BRICKS_SMALL, Vector3(0.32, 0.0, 0.30), -18.0, Vector3(0.80, 0.80, 0.80))
	_spawn_decor(post_body, Q_CORNER_WIDE_WOOD, Vector3(0.0, 1.08, 0.0), 0.0, Vector3(1.50, 0.92, 1.50))
	_spawn_decor(post_body, Q_PROP_SUPPORT, Vector3(0.0, 1.12, 0.14), 0.0, Vector3(1.10, 0.88, 0.88))


func _spawn_north_barricade(center: Vector3) -> void:
	var bar_body: StaticBody3D = StaticBody3D.new()
	bar_body.name = "NorthTrailBarricade"
	bar_body.position = center
	_zone3_north_root.add_child(bar_body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(3.15, 1.10, 0.55)
	col.shape = box
	col.position = Vector3(0.0, 0.55, 0.0)
	bar_body.add_child(col)

	# Central low rustic wooden fence rails + angled cross-planks + sturdy end stakes
	_spawn_decor(bar_body, Q_FENCE_SINGLE, Vector3(0.0, 0.0, 0.0), 0.0, Vector3(1.42, 0.92, 1.0))

	var brace_a: Node3D = _spawn_decor(bar_body, WOOD_PLANK_B, Vector3(-0.48, 0.56, 0.14), 0.0, Vector3(1.12, 0.85, 0.85))
	brace_a.rotation_degrees.z = 22.0
	var brace_b: Node3D = _spawn_decor(bar_body, WOOD_PLANK_B, Vector3(0.48, 0.56, 0.14), 0.0, Vector3(1.12, 0.85, 0.85))
	brace_b.rotation_degrees.z = -22.0

	_spawn_cut_stump(bar_body, Vector3(-1.42, 0.0, 0.04), 12.0, 0.90, false)
	_spawn_cut_stump(bar_body, Vector3(1.42, 0.0, 0.04), -24.0, 0.90, false)


func _spawn_north_signpost(pos: Vector3) -> void:
	var sign_body: StaticBody3D = StaticBody3D.new()
	sign_body.name = "NorthTrailSignpost"
	sign_body.position = pos
	_zone3_north_root.add_child(sign_body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var cyl: CylinderShape3D = CylinderShape3D.new()
	cyl.radius = 0.24
	cyl.height = 1.85
	col.shape = cyl
	col.position = Vector3(0.0, 0.92, 0.0)
	sign_body.add_child(col)

	_spawn_decor(sign_body, Q_CORNER_EXT_WOOD, Vector3(0.0, 0.0, 0.0), 0.0, Vector3(0.74, 0.56, 0.74))
	_spawn_decor(sign_body, WOOD_PLANK_B, Vector3(-0.24, 1.38, 0.08), -12.0, Vector3(1.12, 1.36, 0.88))

	var title_lbl: Label3D = Label3D.new()
	title_lbl.name = "NorthExpansionLabel"
	title_lbl.text = "^ JALUR HUTAN DALAM"
	title_lbl.position = Vector3(0.0, 2.28, 0.0)
	title_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	title_lbl.no_depth_test = true
	title_lbl.fixed_size = true
	title_lbl.shaded = false
	title_lbl.pixel_size = 0.00095
	title_lbl.font_size = 22
	title_lbl.outline_size = 6
	title_lbl.render_priority = 9
	title_lbl.outline_render_priority = 8
	title_lbl.modulate = Color(0.66, 0.98, 0.74, 1.0)
	title_lbl.outline_modulate = Color(0.03, 0.04, 0.05, 0.96)
	title_lbl.add_to_group("combat_vfx")
	sign_body.add_child(title_lbl)


# =============================================================================
# ZONE 3 SOUTH BRANCH (+Z): PINTU MASUK DUNGEON (ANCIENT CRYPT)
# Strictly 2.5D Camera Friendly: NO tall wall/gate across +Z; all props < 1.3m!
# =============================================================================
func _populate_zone3_south_dungeon_entrance() -> void:
	if _zone3_south_root == null:
		return

	# 1. Cracked Dungeon Floor Paving transitioning from dirt into Ancient Crypt forecourt
	var approach_tiles: Array[Dictionary] = [
		{"scene": D_FLOOR_WEEDS_A, "pos": Vector3(17.95, 0.008, 5.55), "rot": 0.0, "sc": Vector3(0.95, 1.0, 0.95)},
		{"scene": D_FLOOR_BROKEN_A, "pos": Vector3(17.10, 0.010, 6.75), "rot": 90.0, "sc": Vector3(0.90, 1.0, 0.90)},
		{"scene": D_FLOOR_WEEDS_B, "pos": Vector3(18.85, 0.010, 6.85), "rot": 180.0, "sc": Vector3(0.90, 1.0, 0.90)},
		{"scene": D_FLOOR_BROKEN_B, "pos": Vector3(17.95, 0.014, 7.95), "rot": 0.0, "sc": Vector3(1.02, 1.0, 1.02)},
		{"scene": D_FLOOR_WEEDS_A, "pos": Vector3(16.75, 0.012, 8.65), "rot": -90.0, "sc": Vector3(0.86, 1.0, 0.86)},
		{"scene": D_FLOOR_BROKEN_A, "pos": Vector3(19.25, 0.012, 8.65), "rot": 90.0, "sc": Vector3(0.86, 1.0, 0.86)},
		{"scene": D_FLOOR_BROKEN_B, "pos": Vector3(17.95, 0.018, 9.25), "rot": 180.0, "sc": Vector3(1.08, 1.0, 0.92)},
	]
	for at_spec: Dictionary in approach_tiles:
		_spawn_decor(
			_zone3_south_root,
			at_spec["scene"] as PackedScene,
			at_spec["pos"] as Vector3,
			float(at_spec["rot"]),
			at_spec["sc"] as Vector3
		)

	# 2. Crypt Forecourt Upper Landing & 3 Tiered Descending Stone Steps toward +Z
	_spawn_decor(_zone3_south_root, D_FLOOR_TILE_SMALL, Vector3(17.15, 0.090, 10.35), 0.0, Vector3(1.00, 1.0, 0.85))
	_spawn_decor(_zone3_south_root, D_FLOOR_BROKEN_A, Vector3(18.85, 0.090, 10.35), 180.0, Vector3(1.00, 1.0, 0.85))

	# Tiered steps descending cleanly toward the dark crypt opening (no tall wall blocking camera!)
	_spawn_decor(_zone3_south_root, D_FLOOR_TILE_SMALL, Vector3(17.20, 0.075, 11.35), 0.0, Vector3(0.92, 0.95, 0.42))
	_spawn_decor(_zone3_south_root, D_FLOOR_BROKEN_B, Vector3(18.80, 0.075, 11.35), 0.0, Vector3(0.92, 0.95, 0.42))
	_spawn_decor(_zone3_south_root, D_FLOOR_BROKEN_A, Vector3(17.25, 0.045, 11.95), 90.0, Vector3(0.86, 0.90, 0.36))
	_spawn_decor(_zone3_south_root, D_FLOOR_TILE_SMALL, Vector3(18.75, 0.045, 11.95), 180.0, Vector3(0.86, 0.90, 0.36))
	_spawn_decor(_zone3_south_root, D_FLOOR_BROKEN_B, Vector3(18.00, 0.015, 12.50), 0.0, Vector3(1.36, 0.85, 0.34))

	# Dark recessed stairwell floor slab + arcane mist rising from below the steps
	var crypt_pit: MeshInstance3D = MeshInstance3D.new()
	crypt_pit.name = "CryptStairwellRecess"
	crypt_pit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pit_box: BoxMesh = BoxMesh.new()
	pit_box.size = Vector3(2.85, 0.03, 0.96)
	var pit_mat: StandardMaterial3D = StandardMaterial3D.new()
	pit_mat.albedo_color = Color(0.04, 0.03, 0.07, 1.0)
	pit_mat.roughness = 0.98
	pit_mat.metallic_specular = 0.04
	pit_box.material = pit_mat
	crypt_pit.mesh = pit_box
	crypt_pit.position = Vector3(18.0, 0.022, 12.55)
	_zone3_south_root.add_child(crypt_pit)

	var mist: CPUParticles3D = CPUParticles3D.new()
	mist.name = "CryptStairwellMist"
	mist.amount = 18
	mist.lifetime = 2.4
	mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	mist.emission_box_extents = Vector3(1.35, 0.08, 0.42)
	mist.direction = Vector3(0.0, 1.0, 0.0)
	mist.spread = 22.0
	mist.gravity = Vector3(0.0, 0.14, 0.0)
	mist.initial_velocity_min = 0.12
	mist.initial_velocity_max = 0.30
	mist.position = Vector3(18.0, 0.08, 12.35)
	mist.add_to_group("combat_vfx")
	var m_sphere: SphereMesh = SphereMesh.new()
	m_sphere.radius = 0.18
	m_sphere.height = 0.24
	var m_mat: StandardMaterial3D = StandardMaterial3D.new()
	m_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_mat.vertex_color_use_as_albedo = true
	m_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m_sphere.material = m_mat
	mist.mesh = m_sphere
	var m_grad: Gradient = Gradient.new()
	m_grad.set_color(0, Color(0.62, 0.34, 0.96, 0.0))
	m_grad.add_point(0.40, Color(0.64, 0.36, 0.98, 0.20))
	m_grad.set_color(1, Color(0.32, 0.20, 0.56, 0.0))
	mist.color_ramp = m_grad
	_zone3_south_root.add_child(mist)

	# Low stone cheek curbs flanking the descending stairs (height ~0.42m < 1.3m)
	var curb_zs: Array[float] = [11.35, 11.95, 12.50]
	for cz_idx: int in range(curb_zs.size()):
		var cz: float = curb_zs[cz_idx]
		var cy: float = 0.02 - float(cz_idx) * 0.015
		_spawn_decor(_zone3_south_root, STONE_BRICK, Vector3(16.35, cy, cz), 90.0, Vector3(0.95, 0.85, 0.95))
		_spawn_decor(_zone3_south_root, STONE_BRICK, Vector3(19.65, cy, cz), -90.0, Vector3(0.95, 0.85, 0.95))

	# 3. Low/Broken Stone Pillars & Side Parapets (ALL < 1.3m tall, flanking sides only)
	var col_mid_l: StaticBody3D = _spawn_cylinder_obstacle(
		_zone3_south_root,
		D_COLUMN,
		Vector3(15.85, 0.0, 7.35),
		18.0,
		Vector3(1.08, 0.82, 1.08),
		0.46,
		1.15
	)
	col_mid_l.name = "CryptColumnMidWest"
	var col_mid_r: StaticBody3D = _spawn_cylinder_obstacle(
		_zone3_south_root,
		D_COLUMN,
		Vector3(20.15, 0.0, 7.35),
		-24.0,
		Vector3(1.08, 0.82, 1.08),
		0.46,
		1.15
	)
	col_mid_r.name = "CryptColumnMidEast"

	# Parallel side stone parapets along Left/Right (height ~0.92m < 1.3m)
	_spawn_box_obstacle(
		_zone3_south_root,
		D_BARRIER_HALF,
		Vector3(15.55, 0.0, 8.85),
		90.0,
		Vector3(0.95, 0.84, 0.95),
		Vector3(1.90, 0.92, 0.50),
		Vector3(0.95, 0.46, 0.0)
	)
	_spawn_box_obstacle(
		_zone3_south_root,
		D_BARRIER_HALF,
		Vector3(20.45, 0.0, 8.85),
		-90.0,
		Vector3(0.95, 0.84, 0.95),
		Vector3(1.90, 0.92, 0.50),
		Vector3(0.95, 0.46, 0.0)
	)

	# Sentinel broken entrance columns flanking crypt steps (height ~1.04m < 1.3m, subtle tilt)
	var col_ent_l: StaticBody3D = _spawn_cylinder_obstacle(
		_zone3_south_root,
		D_COLUMN,
		Vector3(15.80, 0.0, 10.55),
		-14.0,
		Vector3(1.16, 0.74, 1.16),
		0.48,
		1.04
	)
	col_ent_l.name = "CryptSentinelWest"
	col_ent_l.rotation_degrees.z = 4.5
	_spawn_decor(_zone3_south_root, STONE_CHUNKS_SMALL, Vector3(15.55, 0.0, 11.15), 32.0, Vector3(0.90, 0.72, 0.90))

	var col_ent_r: StaticBody3D = _spawn_cylinder_obstacle(
		_zone3_south_root,
		D_COLUMN,
		Vector3(20.20, 0.0, 10.55),
		28.0,
		Vector3(1.16, 0.74, 1.16),
		0.48,
		1.04
	)
	col_ent_r.name = "CryptSentinelEast"
	col_ent_r.rotation_degrees.z = -4.5
	_spawn_decor(_zone3_south_root, STONE_CHUNKS_SMALL, Vector3(20.45, 0.0, 11.15), -40.0, Vector3(0.90, 0.72, 0.90))

	# Low corner rubble stones on outer southern sides (< 0.55m tall; center +Z completely open)
	_spawn_decor(_foreground_root, ROCK_1_A, Vector3(16.1, 0.0, 12.1), 28.0, Vector3(0.68, 0.48, 0.68))
	_spawn_decor(_foreground_root, ROCK_2_B, Vector3(15.5, 0.0, 12.4), -48.0, Vector3(0.62, 0.42, 0.62))
	_spawn_decor(_foreground_root, ROCK_1_C, Vector3(19.9, 0.0, 12.1), -22.0, Vector3(0.68, 0.48, 0.68))
	_spawn_decor(_foreground_root, ROCK_2_A, Vector3(20.5, 0.0, 12.4), 56.0, Vector3(0.75, 0.44, 0.75))

	# 4. Decorative Chest, Reliquary Trunk, Candles, Broken Weapons & Scattered Bones (all < 1.0m)
	_spawn_box_obstacle(
		_zone3_south_root,
		D_CHEST_WOOD,
		Vector3(16.25, 0.02, 9.55),
		26.0,
		Vector3(0.82, 0.82, 0.82),
		Vector3(1.15, 0.66, 0.95),
		Vector3(0.0, 0.33, 0.0)
	)
	_spawn_decor(_zone3_south_root, D_TRUNK_SMALL, Vector3(19.75, 0.02, 8.55), -32.0, Vector3(0.88, 0.88, 0.88))
	_spawn_decor(_zone3_south_root, D_CANDLE_TRIPLE, Vector3(19.75, 0.44, 8.55), 14.0, Vector3(0.65, 0.65, 0.65))

	var broken_gear: Node3D = _spawn_decor(
		_zone3_south_root,
		D_SWORD_SHIELD_BROKEN,
		Vector3(16.12, 0.14, 7.82),
		-36.0,
		Vector3(0.52, 0.52, 0.52)
	)
	broken_gear.rotation_degrees.x = -58.0

	_spawn_crypt_bone_cluster(_zone3_south_root, Vector3(19.55, 0.02, 9.80), -25.0)
	_spawn_crypt_bone_cluster(_zone3_south_root, Vector3(16.45, 0.02, 11.05), 142.0)

	# 5. Twin Crypt Torches: Warm Amber-Orange (West) + Arcane Violet (East) + Stairwell Underglow
	_spawn_lit_torch(
		_zone3_south_root,
		Vector3(16.05, 0.0, 10.35),
		Color(1.0, 0.58, 0.20),
		2.60,
		8.6,
		0.8,
		Color(2.40, 1.25, 0.32, 0.88)
	)
	_spawn_lit_torch(
		_zone3_south_root,
		Vector3(19.95, 0.0, 10.35),
		Color(0.78, 0.44, 1.0),
		2.75,
		8.8,
		3.1,
		Color(1.95, 0.92, 2.55, 0.88)
	)

	var stairwell_light: OmniLight3D = OmniLight3D.new()
	stairwell_light.name = "CryptStairwellUnderglow"
	stairwell_light.light_color = Color(0.76, 0.46, 1.0)
	stairwell_light.light_energy = 1.65
	stairwell_light.omni_range = 6.2
	stairwell_light.omni_attenuation = 1.45
	stairwell_light.position = Vector3(18.0, 0.55, 11.85)
	_zone3_south_root.add_child(stairwell_light)
	_register_flicker_light(stairwell_light, 1.65, 6.2, 2.2, 5.2, 0.28)


func _spawn_crypt_bone_cluster(parent: Node3D, center: Vector3, rot_y_deg: float) -> void:
	var cluster: Node3D = Node3D.new()
	cluster.position = center
	cluster.rotation_degrees.y = rot_y_deg
	parent.add_child(cluster)

	var bone_mat: StandardMaterial3D = StandardMaterial3D.new()
	bone_mat.albedo_color = Color(0.84, 0.81, 0.72, 1.0)
	bone_mat.roughness = 0.82
	bone_mat.metallic_specular = 0.14

	# Stylized weathered femur bone + cross bone
	var bone_specs: Array[Dictionary] = [
		{"pos": Vector3(-0.18, 0.04, 0.06), "rot_y": 28.0, "len": 0.42},
		{"pos": Vector3(0.14, 0.04, -0.08), "rot_y": -44.0, "len": 0.34},
	]
	for b_spec: Dictionary in bone_specs:
		var bone_mi: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.028
		cyl.bottom_radius = 0.032
		cyl.height = float(b_spec["len"])
		cyl.radial_segments = 6
		cyl.material = bone_mat
		bone_mi.mesh = cyl
		bone_mi.position = b_spec["pos"] as Vector3
		bone_mi.rotation_degrees = Vector3(90.0, float(b_spec["rot_y"]), 0.0)
		cluster.add_child(bone_mi)

	# Stylized low-poly skull resting gently near the relics
	var skull_mi: MeshInstance3D = MeshInstance3D.new()
	var skull_sph: SphereMesh = SphereMesh.new()
	skull_sph.radius = 0.105
	skull_sph.height = 0.19
	skull_sph.radial_segments = 8
	skull_sph.rings = 5
	skull_sph.material = bone_mat
	skull_mi.mesh = skull_sph
	skull_mi.position = Vector3(0.02, 0.095, 0.14)
	cluster.add_child(skull_mi)

	# Companion KayKit skeleton battlefield debris
	var sh_node: Node3D = _spawn_decor(cluster, SKEL_SHIELD_BROKEN, Vector3(-0.28, 0.04, -0.18), 54.0, Vector3(0.55, 0.55, 0.55))
	sh_node.rotation_degrees.x = 76.0
	var ar_node: Node3D = _spawn_decor(cluster, SKEL_ARROW_BROKEN, Vector3(0.24, 0.03, 0.12), -62.0, Vector3(0.75, 0.75, 0.75))
	ar_node.rotation_degrees.z = 82.0


# =============================================================================
# FLAT STEPPING STONES & TRAILSIDE PEBBLES ALONG THE CURVED FOOTPATH
# =============================================================================
func _populate_stepping_stones() -> void:
	var stone_mat_light: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat_light.albedo_color = Color(0.51, 0.49, 0.44, 1.0)
	stone_mat_light.roughness = 0.92
	stone_mat_light.metallic_specular = 0.14

	var stone_mat_cool: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat_cool.albedo_color = Color(0.42, 0.44, 0.43, 1.0)
	stone_mat_cool.roughness = 0.94
	stone_mat_cool.metallic_specular = 0.12

	# Stepping stone clusters following the curved world-space footpath SDF
	var stone_specs: Array[Dictionary] = [
		# West Village Gate road threshold leading out toward Desa Oakvale
		{"pos": Vector3(-26.9, 0.012, 0.98), "rx": 0.54, "rz": 0.40, "rot": -10.0, "cool": false},
		{"pos": Vector3(-24.8, 0.011, 1.00), "rx": 0.58, "rz": 0.42, "rot": 6.0, "cool": true},
		{"pos": Vector3(-22.8, 0.012, 1.02), "rx": 0.52, "rz": 0.38, "rot": -8.0, "cool": false},
		# Camp exit crossing
		{"pos": Vector3(-16.1, 0.012, 0.55), "rx": 0.48, "rz": 0.36, "rot": 14.0, "cool": false},
		{"pos": Vector3(-15.0, 0.011, 0.20), "rx": 0.38, "rz": 0.32, "rot": -28.0, "cool": true},
		{"pos": Vector3(-13.8, 0.012, -0.05), "rx": 0.52, "rz": 0.38, "rot": 8.0, "cool": false},
		{"pos": Vector3(-12.7, 0.011, -0.38), "rx": 0.36, "rz": 0.30, "rot": 42.0, "cool": true},
		# Mid Zone 2 bend
		{"pos": Vector3(-7.6, 0.012, -0.82), "rx": 0.50, "rz": 0.36, "rot": -16.0, "cool": false},
		{"pos": Vector3(-6.4, 0.011, -0.78), "rx": 0.36, "rz": 0.28, "rot": 35.0, "cool": true},
		{"pos": Vector3(-5.2, 0.012, -0.58), "rx": 0.46, "rz": 0.34, "rot": -8.0, "cool": false},
		# Encounter 1 clearing weave
		{"pos": Vector3(-1.4, 0.011, 0.08), "rx": 0.44, "rz": 0.34, "rot": 22.0, "cool": true},
		{"pos": Vector3(0.1, 0.012, 0.32), "rx": 0.52, "rz": 0.38, "rot": -19.0, "cool": false},
		{"pos": Vector3(1.5, 0.011, 0.55), "rx": 0.38, "rz": 0.30, "rot": 12.0, "cool": true},
		# Zone 2 -> Zone 3 woodland gateway
		{"pos": Vector3(7.4, 0.012, 0.62), "rx": 0.48, "rz": 0.36, "rot": -24.0, "cool": false},
		{"pos": Vector3(8.7, 0.011, 0.46), "rx": 0.54, "rz": 0.40, "rot": 10.0, "cool": true},
		{"pos": Vector3(10.0, 0.012, 0.30), "rx": 0.42, "rz": 0.32, "rot": -35.0, "cool": false},
		# Zone 3 Sanctuary approach steps leading to Treasure Chest dais
		{"pos": Vector3(19.6, 0.012, -0.25), "rx": 0.55, "rz": 0.42, "rot": 4.0, "cool": false},
		{"pos": Vector3(20.65, 0.012, -0.35), "rx": 0.58, "rz": 0.46, "rot": -6.0, "cool": true},
		# Zone 3 North Branch (-Z) stepping stones toward Jalur Hutan Dalam
		{"pos": Vector3(17.90, 0.012, -5.45), "rx": 0.48, "rz": 0.36, "rot": 12.0, "cool": false},
		{"pos": Vector3(17.72, 0.011, -6.55), "rx": 0.44, "rz": 0.34, "rot": -22.0, "cool": true},
		{"pos": Vector3(18.02, 0.012, -7.75), "rx": 0.50, "rz": 0.38, "rot": 8.0, "cool": false},
		{"pos": Vector3(17.68, 0.011, -8.95), "rx": 0.42, "rz": 0.32, "rot": 32.0, "cool": true},
		{"pos": Vector3(17.92, 0.012, -10.05), "rx": 0.48, "rz": 0.36, "rot": -14.0, "cool": false},
		{"pos": Vector3(17.85, 0.011, -11.35), "rx": 0.46, "rz": 0.34, "rot": 18.0, "cool": true},
	]

	for spec: Dictionary in stone_specs:
		var slab: MeshInstance3D = MeshInstance3D.new()
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cyl_mesh: CylinderMesh = CylinderMesh.new()
		cyl_mesh.top_radius = 0.92
		cyl_mesh.bottom_radius = 1.0
		cyl_mesh.height = 0.032
		cyl_mesh.radial_segments = 7
		cyl_mesh.rings = 1
		cyl_mesh.material = stone_mat_cool if bool(spec["cool"]) else stone_mat_light
		slab.mesh = cyl_mesh
		slab.position = spec["pos"] as Vector3
		slab.rotation_degrees.y = float(spec["rot"])
		slab.scale = Vector3(float(spec["rx"]), 1.0, float(spec["rz"]))
		_foreground_root.add_child(slab)

	# Delicate scattered gravel pebbles along dirt shoulders
	var pebble_positions: Array[Vector3] = [
		Vector3(-15.6, 0.0, 1.65), Vector3(-13.2, 0.0, -1.55), Vector3(-9.8, 0.0, -1.95),
		Vector3(-4.5, 0.0, 0.95), Vector3(2.3, 0.0, -0.85), Vector3(6.2, 0.0, 1.65),
		Vector3(10.8, 0.0, -1.40), Vector3(15.2, 0.0, 3.85), Vector3(20.2, 0.0, -1.65),
	]
	for p_idx: int in range(pebble_positions.size()):
		var p_pos: Vector3 = pebble_positions[p_idx]
		var peb_a: Node3D = _spawn_decor(
			_foreground_root,
			ROCK_2_A,
			p_pos,
			float(p_idx * 47),
			Vector3(0.75, 0.42, 0.72)
		)
		peb_a.position.y = 0.0
		_spawn_decor(
			_foreground_root,
			ROCK_2_A,
			p_pos + Vector3(0.28, 0.0, -0.22),
			float(p_idx * 83 + 25),
			Vector3(0.55, 0.34, 0.58)
		)


# =============================================================================
# 2.5D CAMERA VISIBILITY FRAMING (CLUSTERED GROVES & AIRY LOW FOREGROUND):
#  - Tall canopy trees ONLY on Back (-Z) and Far Left (-X) / Far Right (+X)
#  - Strictly LOW delicate clusters (< 0.68m) on Front (+Z) — no oversized blocky props
# =============================================================================
func _populate_perimeter_and_foreground() -> void:
	# 1. Organic Woodland Groves along Back (-Z) with dappled golden sun gaps
	var back_groves: Array[Dictionary] = [
		# Zone 1 Camp northern backdrop
		{"scene": TREE_4_A, "pos": Vector3(-25.8, 0.0, -7.8), "rot": 18.0, "scale": 1.12},
		{"scene": TREE_1_A, "pos": Vector3(-23.2, 0.0, -8.4), "rot": 64.0, "scale": 1.02},
		{"scene": TREE_2_A, "pos": Vector3(-20.4, 0.0, -7.6), "rot": 115.0, "scale": 0.96},
		{"scene": TREE_4_B, "pos": Vector3(-18.6, 0.0, -10.8), "rot": 32.0, "scale": 1.20},
		{"scene": TREE_3_A, "pos": Vector3(-16.2, 0.0, -8.1), "rot": 210.0, "scale": 1.04},
		{"scene": TREE_1_C, "pos": Vector3(-13.8, 0.0, -9.2), "rot": 88.0, "scale": 1.08},
		# Zone 2 Trail northern grove
		{"scene": TREE_4_A, "pos": Vector3(-9.4, 0.0, -8.0), "rot": 45.0, "scale": 1.10},
		{"scene": TREE_2_C, "pos": Vector3(-7.0, 0.0, -9.4), "rot": 140.0, "scale": 1.05},
		{"scene": TREE_1_A, "pos": Vector3(-4.2, 0.0, -7.8), "rot": 12.0, "scale": 0.98},
		{"scene": TREE_4_B, "pos": Vector3(-1.8, 0.0, -10.6), "rot": 95.0, "scale": 1.18},
		{"scene": TREE_3_B, "pos": Vector3(0.8, 0.0, -8.1), "rot": 170.0, "scale": 1.02},
		{"scene": TREE_1_C, "pos": Vector3(3.4, 0.0, -9.0), "rot": 52.0, "scale": 1.08},
		{"scene": TREE_4_A, "pos": Vector3(6.2, 0.0, -7.9), "rot": 128.0, "scale": 1.14},
		# Zone 3 Clearing northern canopy wall (kept open across North Branch X in [15.0, 20.8])
		{"scene": TREE_2_A, "pos": Vector3(11.0, 0.0, -9.2), "rot": 36.0, "scale": 1.06},
		{"scene": TREE_4_B, "pos": Vector3(13.2, 0.0, -10.6), "rot": 80.0, "scale": 1.18},
		{"scene": TREE_1_A, "pos": Vector3(22.4, 0.0, -9.2), "rot": 195.0, "scale": 1.05},
		{"scene": TREE_4_A, "pos": Vector3(23.8, 0.0, -10.2), "rot": 22.0, "scale": 1.15},
		{"scene": TREE_3_A, "pos": Vector3(24.8, 0.0, -8.8), "rot": 145.0, "scale": 1.02},
		# Deep background second canopy tier for silhouette richness against depth fog
		{"scene": TREE_4_B, "pos": Vector3(-24.4, 0.0, -11.8), "rot": 40.0, "scale": 1.24},
		{"scene": TREE_1_B, "pos": Vector3(-14.8, 0.0, -12.6), "rot": 110.0, "scale": 1.16},
		{"scene": TREE_4_A, "pos": Vector3(-8.2, 0.0, -12.4), "rot": 200.0, "scale": 1.26},
		{"scene": TREE_2_C, "pos": Vector3(2.2, 0.0, -12.8), "rot": 70.0, "scale": 1.18},
		{"scene": TREE_4_B, "pos": Vector3(9.4, 0.0, -13.0), "rot": 15.0, "scale": 1.25},
		{"scene": TREE_1_C, "pos": Vector3(13.1, 0.0, -13.8), "rot": 135.0, "scale": 1.20},
		{"scene": TREE_4_A, "pos": Vector3(24.6, 0.0, -12.2), "rot": 88.0, "scale": 1.24},
	]
	for idx: int in range(back_groves.size()):
		var g: Dictionary = back_groves[idx]
		var sc_val: float = float(g["scale"])
		var t_pos: Vector3 = g["pos"] as Vector3
		var t_scene: PackedScene = g["scene"] as PackedScene
		var tree_node: Node3D = _spawn_decor(_backdrop_root, t_scene, t_pos, float(g["rot"]), Vector3(sc_val, sc_val, sc_val))
		if _is_leafy_tree_scene(t_scene):
			_apply_tree_canopy_variation(tree_node, idx)
		if t_pos.z > -10.5 and idx % 2 == 0:
			_spawn_bush_cluster(_backdrop_root, t_pos + Vector3(0.65, 0.0, 0.95), float(idx * 37), 0.85)

	# Dramatic cliff boulders anchoring zone transitions along the back treeline
	_spawn_decor(_backdrop_root, ROCK_1_J, Vector3(-11.6, 0.0, -7.9), 18.0, Vector3(0.95, 0.92, 0.95))
	_spawn_decor(_backdrop_root, ROCK_2_B, Vector3(-10.4, 0.0, -7.2), 62.0, Vector3(0.85, 0.82, 0.85))
	_spawn_decor(_backdrop_root, ROCK_2_F, Vector3(8.6, 0.0, -8.5), -12.0, Vector3(0.88, 0.86, 0.88))
	_spawn_decor(_backdrop_root, ROCK_1_C, Vector3(9.8, 0.0, -7.6), 44.0, Vector3(0.92, 0.88, 0.92))
	_spawn_decor(_backdrop_root, ROCK_1_J, Vector3(25.4, 0.0, -7.3), -65.0, Vector3(1.02, 0.98, 1.02))

	# 2. Far West (-X, keeping Z in [-1.8, +3.6] completely open for the Oakvale road!) & Far East (+X) Framing Groves
	var side_groves: Array[Dictionary] = [
		{"scene": TREE_4_A, "pos": Vector3(-26.8, 0.0, -6.2), "rot": 25.0, "scale": 1.08},
		{"scene": TREE_4_B, "pos": Vector3(-29.8, 0.0, -5.8), "rot": 60.0, "scale": 1.16},
		{"scene": ROCK_2_D, "pos": Vector3(-26.5, 0.0, 5.2), "rot": 78.0, "scale": 0.92},
		{"scene": TREE_4_B, "pos": Vector3(26.6, 0.0, -4.6), "rot": -35.0, "scale": 1.12},
		{"scene": TREE_1_C, "pos": Vector3(27.1, 0.0, -0.8), "rot": -110.0, "scale": 1.05},
		{"scene": TREE_2_A, "pos": Vector3(26.7, 0.0, 2.3), "rot": 45.0, "scale": 0.96},
		{"scene": TREE_4_A, "pos": Vector3(29.8, 0.0, -2.6), "rot": 15.0, "scale": 1.18},
		{"scene": TREE_BARE_2_A, "pos": Vector3(28.9, 0.0, 1.8), "rot": -75.0, "scale": 1.00},
		{"scene": ROCK_2_D, "pos": Vector3(26.4, 0.0, 5.1), "rot": -95.0, "scale": 0.90},
	]
	for sg_idx: int in range(side_groves.size()):
		var sg: Dictionary = side_groves[sg_idx]
		var s_val: float = float(sg["scale"])
		var s_scene: PackedScene = sg["scene"] as PackedScene
		var side_node: Node3D = _spawn_decor(_backdrop_root, s_scene, sg["pos"] as Vector3, float(sg["rot"]), Vector3(s_val, s_val, s_val))
		if _is_leafy_tree_scene(s_scene):
			_apply_tree_canopy_variation(side_node, sg_idx + 1)

	# 3. Hand-Curated Asymmetric Low Foreground Clusters (+Z): delicate scale, zero blocky clutter!
	var fg_bush_clusters: Array[Dictionary] = [
		{"pos": Vector3(-22.2, 0.0, 7.1), "rot": 18.0, "scale": 0.78},
		{"pos": Vector3(-16.8, 0.0, 7.3), "rot": -42.0, "scale": 0.74},
		{"pos": Vector3(-10.4, 0.0, 6.9), "rot": 65.0, "scale": 0.80},
		{"pos": Vector3(-2.6, 0.0, 7.2), "rot": -28.0, "scale": 0.76},
		{"pos": Vector3(5.4, 0.0, 7.0), "rot": 112.0, "scale": 0.78},
		{"pos": Vector3(11.6, 0.0, 8.2), "rot": -55.0, "scale": 0.82},
		{"pos": Vector3(22.2, 0.0, 8.2), "rot": 34.0, "scale": 0.76},
		{"pos": Vector3(24.2, 0.0, 7.9), "rot": -15.0, "scale": 0.74},
	]
	for fbc: Dictionary in fg_bush_clusters:
		_spawn_bush_cluster(_foreground_root, fbc["pos"] as Vector3, float(fbc["rot"]), float(fbc["scale"]))

	# Delicate foreground low rock + grass accents & fallen weathered logs (South Branch X in [14.8, 21.2] stays open!)
	_spawn_rock_accent_cluster(_foreground_root, ROCK_1_A, Vector3(-18.8, 0.0, 7.4), 25.0, 0.76)
	_spawn_rock_accent_cluster(_foreground_root, ROCK_1_C, Vector3(-7.2, 0.0, 7.3), -40.0, 0.78)
	_spawn_rock_accent_cluster(_foreground_root, ROCK_2_B, Vector3(1.4, 0.0, 7.1), 58.0, 0.72)
	_spawn_rock_accent_cluster(_foreground_root, ROCK_1_A, Vector3(13.4, 0.0, 8.4), -22.0, 0.80)

	_spawn_decor(_foreground_root, WOOD_LOG_B, Vector3(-13.8, 0.21, 7.1), 82.0, Vector3(0.92, 0.82, 0.92))
	_spawn_decor(_foreground_root, GRASS_1_A, Vector3(-13.1, 0.0, 7.3), 18.0, Vector3(0.82, 0.78, 0.82))
	_spawn_cut_stump(_foreground_root, Vector3(-5.2, 0.0, 7.1), 20.0, 0.88, false)
	_spawn_decor(_foreground_root, GRASS_1_C, Vector3(-4.8, 0.0, 7.25), -30.0, Vector3(0.78, 0.74, 0.78))
	_spawn_decor(_foreground_root, WOOD_LOG_A, Vector3(3.4, 0.22, 6.95), 96.0, Vector3(0.88, 0.78, 0.88))
	_spawn_cut_stump(_foreground_root, Vector3(12.8, 0.0, 8.2), -35.0, 0.90, false)


# =============================================================================
# ATMOSPHERIC GPU PARTICLES: SUNLIT POLLEN MOTES & DRIFTING FOREST LEAVES
# =============================================================================
func _populate_atmosphere_particles() -> void:
	if _atmosphere_root == null:
		return

	# 1. Golden Sun-Motes / Floating Forest Pollen (pure soft circular glow, zero square border)
	var motes: GPUParticles3D = GPUParticles3D.new()
	motes.name = "SunlitForestMotes"
	motes.amount = 76
	motes.lifetime = 6.2
	motes.preprocess = 4.0
	motes.visibility_aabb = AABB(Vector3(-30.0, -1.0, -15.5), Vector3(60.0, 9.0, 31.0))
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.position = Vector3(0.0, 2.4, 0.0)
	motes.add_to_group("combat_vfx")

	var mote_pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	mote_pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mote_pm.emission_box_extents = Vector3(25.5, 2.0, 14.5)
	mote_pm.direction = Vector3(0.55, 0.22, -0.18)
	mote_pm.spread = 45.0
	mote_pm.gravity = Vector3(0.05, 0.04, -0.02)
	mote_pm.initial_velocity_min = 0.14
	mote_pm.initial_velocity_max = 0.42
	mote_pm.turbulence_enabled = true
	mote_pm.turbulence_noise_strength = 0.38
	mote_pm.turbulence_noise_scale = 3.6
	mote_pm.turbulence_noise_speed_random = 0.30
	mote_pm.scale_min = 0.65
	mote_pm.scale_max = 1.35

	var mote_scale_curve: Curve = Curve.new()
	mote_scale_curve.add_point(Vector2(0.0, 0.0))
	mote_scale_curve.add_point(Vector2(0.25, 1.0))
	mote_scale_curve.add_point(Vector2(0.75, 0.90))
	mote_scale_curve.add_point(Vector2(1.0, 0.0))
	var mote_scale_tex: CurveTexture = CurveTexture.new()
	mote_scale_tex.curve = mote_scale_curve
	mote_pm.scale_curve = mote_scale_tex

	var mote_grad: Gradient = Gradient.new()
	mote_grad.offsets = PackedFloat32Array([0.0, 0.22, 0.76, 1.0])
	mote_grad.colors = PackedColorArray([
		Color(1.0, 0.92, 0.62, 0.0),
		Color(1.0, 0.90, 0.56, 0.85),
		Color(1.0, 0.84, 0.46, 0.70),
		Color(1.0, 0.78, 0.38, 0.0),
	])
	var mote_grad_tex: GradientTexture1D = GradientTexture1D.new()
	mote_grad_tex.gradient = mote_grad
	mote_pm.color_ramp = mote_grad_tex
	motes.process_material = mote_pm

	# Overwrite offsets & colors directly so Gradient.new()'s default 1.0 white point is replaced with alpha 0.0
	var bokeh_grad: Gradient = Gradient.new()
	bokeh_grad.offsets = PackedFloat32Array([0.0, 0.28, 0.58, 0.82, 1.0])
	bokeh_grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 0.95, 0.82, 0.52),
		Color(0.45, 0.40, 0.26, 0.10),
		Color(0.0, 0.0, 0.0, 0.0),
		Color(0.0, 0.0, 0.0, 0.0),
	])
	var bokeh_tex: GradientTexture2D = GradientTexture2D.new()
	bokeh_tex.gradient = bokeh_grad
	bokeh_tex.fill = GradientTexture2D.FILL_RADIAL
	bokeh_tex.fill_from = Vector2(0.5, 0.5)
	bokeh_tex.fill_to = Vector2(0.5, 0.0)
	bokeh_tex.width = 64
	bokeh_tex.height = 64

	var mote_mat: StandardMaterial3D = StandardMaterial3D.new()
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mat.vertex_color_use_as_albedo = true
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mote_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mote_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mote_mat.billboard_keep_scale = true
	mote_mat.texture_repeat = false
	mote_mat.albedo_texture = bokeh_tex
	mote_mat.albedo_color = Color(1.38, 1.18, 0.68, 1.0)

	var mote_quad: QuadMesh = QuadMesh.new()
	mote_quad.size = Vector2(0.13, 0.13)
	mote_quad.material = mote_mat
	motes.draw_pass_1 = mote_quad
	_atmosphere_root.add_child(motes)

	# 2. Gently Drifting Sunlit Woodland Leaves (KayKit foliage green + procedural leaf silhouette)
	var leaves: GPUParticles3D = GPUParticles3D.new()
	leaves.name = "DriftingForestLeaves"
	leaves.amount = 26
	leaves.lifetime = 7.6
	leaves.preprocess = 4.5
	leaves.visibility_aabb = AABB(Vector3(-30.0, -1.0, -15.5), Vector3(60.0, 10.0, 31.0))
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	leaves.position = Vector3(0.0, 5.2, -1.0)
	leaves.add_to_group("combat_vfx")

	var leaf_pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	leaf_pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	leaf_pm.emission_box_extents = Vector3(26.0, 1.2, 13.5)
	leaf_pm.direction = Vector3(0.65, -0.45, 0.15)
	leaf_pm.spread = 32.0
	leaf_pm.gravity = Vector3(0.24, -0.34, 0.08)
	leaf_pm.initial_velocity_min = 0.30
	leaf_pm.initial_velocity_max = 0.72
	leaf_pm.angle_min = -180.0
	leaf_pm.angle_max = 180.0
	leaf_pm.angular_velocity_min = -65.0
	leaf_pm.angular_velocity_max = 65.0
	leaf_pm.turbulence_enabled = true
	leaf_pm.turbulence_noise_strength = 0.58
	leaf_pm.turbulence_noise_scale = 2.4
	leaf_pm.scale_min = 0.75
	leaf_pm.scale_max = 1.25
	leaf_pm.color = Color(1.0, 1.0, 1.0, 1.0)

	var leaf_scale_curve: Curve = Curve.new()
	leaf_scale_curve.add_point(Vector2(0.0, 0.0))
	leaf_scale_curve.add_point(Vector2(0.14, 1.0))
	leaf_scale_curve.add_point(Vector2(0.84, 0.95))
	leaf_scale_curve.add_point(Vector2(1.0, 0.0))
	var leaf_scale_tex: CurveTexture = CurveTexture.new()
	leaf_scale_tex.curve = leaf_scale_curve
	leaf_pm.scale_curve = leaf_scale_tex

	# Overwrite offsets & colors directly with KayKit canopy green / yellow-green shades (multiplied with albedo_color)
	var leaf_init_grad: Gradient = Gradient.new()
	leaf_init_grad.offsets = PackedFloat32Array([0.0, 0.50, 1.0])
	leaf_init_grad.colors = PackedColorArray([
		Color(0.72, 0.88, 0.76, 1.0),
		Color(0.95, 1.0, 0.88, 1.0),
		Color(1.0, 0.98, 0.62, 1.0),
	])
	var leaf_init_tex: GradientTexture1D = GradientTexture1D.new()
	leaf_init_tex.gradient = leaf_init_grad
	leaf_pm.color_initial_ramp = leaf_init_tex
	leaves.process_material = leaf_pm

	# Procedural 64x64 RGBA8 curved double-pointed leaf silhouette with stem & subtle midrib vein
	var tex_size: int = 64
	var leaf_img: Image = Image.create_empty(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	var inv_size: float = 1.0 / float(tex_size)
	for py: int in range(tex_size):
		var v: float = (float(py) + 0.5) * inv_size * 2.0 - 1.0
		for px: int in range(tex_size):
			var u: float = (float(px) + 0.5) * inv_size * 2.0 - 1.0
			var v_curved: float = v - 0.14 * (u * u - 0.35)
			var t_len: float = (u + 0.78) / 1.64
			var pix_col: Color = Color(0.0, 0.0, 0.0, 0.0)
			if t_len > 0.0 and t_len < 1.0:
				var half_w: float = 0.46 * pow(sin(t_len * PI), 0.78) * (1.0 - 0.16 * t_len)
				var av: float = absf(v_curved)
				if av <= half_w:
					var edge_ratio: float = av / maxf(half_w, 0.001)
					var vein_glow: float = 1.0 - clampf(av / 0.06, 0.0, 1.0)
					var shade: float = lerpf(0.98, 0.80, edge_ratio * edge_ratio) + vein_glow * 0.10
					var shade_clamped: float = clampf(shade, 0.0, 1.0)
					pix_col = Color(shade_clamped, clampf(shade_clamped * 1.02, 0.0, 1.0), shade_clamped * 0.90, 1.0)
			elif u >= -0.94 and u <= -0.76 and absf(v_curved) <= 0.042:
				pix_col = Color(0.74, 0.68, 0.48, 1.0)
			leaf_img.set_pixel(px, py, pix_col)

	var leaf_tex: ImageTexture = ImageTexture.create_from_image(leaf_img)

	var leaf_mat: StandardMaterial3D = StandardMaterial3D.new()
	leaf_mat.vertex_color_use_as_albedo = true
	leaf_mat.emission_enabled = false
	leaf_mat.albedo_color = Color(0.32, 0.68, 0.24, 1.0)
	leaf_mat.albedo_texture = leaf_tex
	leaf_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	leaf_mat.alpha_scissor_threshold = 0.5
	leaf_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaf_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	leaf_mat.billboard_keep_scale = true
	leaf_mat.texture_repeat = false
	leaf_mat.roughness = 0.94
	leaf_mat.metallic_specular = 0.04

	var leaf_quad: QuadMesh = QuadMesh.new()
	leaf_quad.size = Vector2(0.18, 0.18)
	leaf_quad.material = leaf_mat
	leaves.draw_pass_1 = leaf_quad
	_atmosphere_root.add_child(leaves)


# =============================================================================
# CLUSTERED PROP SPAWNERS & FLICKERING FIRE HELPERS
# =============================================================================
func _register_flicker_light(
	light_node: OmniLight3D,
	base_energy: float,
	base_range: float,
	phase: float,
	speed: float,
	amp: float
) -> void:
	_flicker_lights.append({
		"light": light_node,
		"base_energy": base_energy,
		"base_range": base_range,
		"phase": phase,
		"speed": speed,
		"amp": amp,
	})


func _is_leafy_tree_scene(scene: PackedScene) -> bool:
	return (
		scene == TREE_1_A or scene == TREE_1_B or scene == TREE_1_C
		or scene == TREE_2_A or scene == TREE_2_C
		or scene == TREE_3_A or scene == TREE_3_B
		or scene == TREE_4_A or scene == TREE_4_B
	)


func _ensure_tree_canopy_presets(base_mat: Material) -> void:
	if not _tree_canopy_materials.is_empty():
		return
	if not (base_mat is BaseMaterial3D):
		return
	for tint: Color in TREE_CANOPY_TINTS:
		var dup_mat: BaseMaterial3D = base_mat.duplicate() as BaseMaterial3D
		if dup_mat != null:
			dup_mat.albedo_color = dup_mat.albedo_color * tint
			_tree_canopy_materials.append(dup_mat)


func _apply_tree_canopy_variation(node: Node, variant_seed: int) -> void:
	if node == null:
		return
	var chosen_idx: int = (_tree_tint_counter * 3 + variant_seed) % TREE_CANOPY_TINTS.size()
	_tree_tint_counter += 1
	_apply_tree_canopy_recursive(node, chosen_idx)


func _apply_tree_canopy_recursive(node: Node, preset_idx: int) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.mesh != null:
			var surf_count: int = mi.mesh.get_surface_count()
			for s_idx: int in range(surf_count):
				var active_mat: Material = mi.get_active_material(s_idx)
				if active_mat != null:
					_ensure_tree_canopy_presets(active_mat)
				if not _tree_canopy_materials.is_empty():
					var mat_override: BaseMaterial3D = _tree_canopy_materials[preset_idx % _tree_canopy_materials.size()]
					mi.set_surface_override_material(s_idx, mat_override)
	for child: Node in node.get_children():
		_apply_tree_canopy_recursive(child, preset_idx)


func _spawn_boulder_cluster(
	parent: Node3D,
	main_rock: PackedScene,
	pos: Vector3,
	rot_y_deg: float,
	scale_mult: float,
	col_radius: float,
	col_height: float
) -> StaticBody3D:
	var body: StaticBody3D = _spawn_cylinder_obstacle(
		parent,
		main_rock,
		pos,
		rot_y_deg,
		Vector3(scale_mult, scale_mult, scale_mult),
		col_radius,
		col_height
	)
	var base_ang: float = deg_to_rad(rot_y_deg)
	var r_off: float = col_radius + 0.14

	# 2 smaller flanking stones hugging the base of the main boulder
	var st1_dir: Vector3 = Vector3(cos(base_ang + 0.4), 0.0, sin(base_ang + 0.4))
	_spawn_decor(body, ROCK_1_A, st1_dir * r_off, rot_y_deg + 42.0, Vector3(0.72, 0.65, 0.72))

	var st2_dir: Vector3 = Vector3(cos(base_ang + 2.5), 0.0, sin(base_ang + 2.5))
	_spawn_decor(body, ROCK_2_B, st2_dir * (r_off * 0.92), rot_y_deg - 65.0, Vector3(0.68, 0.60, 0.68))

	# 3 organic grass tufts & 1 low accent shrub nestled around its feet
	var grass_scenes: Array[PackedScene] = [GRASS_1_A, GRASS_1_C, GRASS_2_A]
	for i: int in range(3):
		var g_ang: float = base_ang + 1.15 + float(i) * 1.95
		var g_pos: Vector3 = Vector3(cos(g_ang) * (r_off + 0.08), 0.0, sin(g_ang) * (r_off + 0.08))
		var g_sc: float = 0.78 + 0.12 * float(i % 2)
		_spawn_decor(body, grass_scenes[i], g_pos, rot_y_deg + float(i * 55), Vector3(g_sc, g_sc * 0.92, g_sc))

	var bush_dir: Vector3 = Vector3(cos(base_ang - 1.1), 0.0, sin(base_ang - 1.1))
	_spawn_decor(body, BUSH_1_A, bush_dir * (r_off + 0.06), rot_y_deg + 25.0, Vector3(0.85, 0.78, 0.85))
	return body


func _spawn_tree_cluster(
	parent: Node3D,
	tree_scene: PackedScene,
	pos: Vector3,
	rot_y_deg: float,
	scale_mult: float,
	with_collider: bool,
	col_radius: float,
	col_height: float
) -> Node3D:
	var root_node: Node3D
	if with_collider:
		root_node = _spawn_cylinder_obstacle(
			parent,
			tree_scene,
			pos,
			rot_y_deg,
			Vector3(scale_mult, scale_mult, scale_mult),
			col_radius,
			col_height
		)
	else:
		root_node = _spawn_decor(parent, tree_scene, pos, rot_y_deg, Vector3(scale_mult, scale_mult, scale_mult))

	if _is_leafy_tree_scene(tree_scene):
		_apply_tree_canopy_variation(root_node, _tree_tint_counter)

	var ang: float = deg_to_rad(rot_y_deg)
	var r_root: float = col_radius + 0.24
	_spawn_decor(root_node, ROCK_1_A, Vector3(cos(ang) * r_root, 0.0, sin(ang) * r_root), rot_y_deg + 35.0, Vector3(0.78, 0.70, 0.78))
	_spawn_decor(root_node, BUSH_1_A, Vector3(cos(ang + 2.2) * (r_root + 0.08), 0.0, sin(ang + 2.2) * (r_root + 0.08)), rot_y_deg - 40.0, Vector3(0.95, 0.88, 0.95))
	_spawn_decor(root_node, GRASS_1_A, Vector3(cos(ang + 4.0) * r_root, 0.0, sin(ang + 4.0) * r_root), rot_y_deg + 85.0, Vector3(0.88, 0.85, 0.88))
	_spawn_decor(root_node, GRASS_1_C, Vector3(cos(ang + 0.9) * (r_root + 0.12), 0.0, sin(ang + 0.9) * (r_root + 0.12)), rot_y_deg - 20.0, Vector3(0.80, 0.78, 0.80))
	return root_node


func _spawn_bush_cluster(
	parent: Node3D,
	center: Vector3,
	rot_y_deg: float,
	scale_mult: float
) -> void:
	var ang: float = deg_to_rad(rot_y_deg)
	var main_bush: PackedScene = BUSH_4_A if (int(absf(rot_y_deg)) % 2 == 0) else BUSH_2_A
	_spawn_decor(parent, main_bush, center, rot_y_deg, Vector3(scale_mult, scale_mult * 0.90, scale_mult))

	var sub_off_a: Vector3 = Vector3(cos(ang + 0.6) * 0.44, 0.0, sin(ang + 0.6) * 0.44)
	_spawn_decor(parent, BUSH_1_A, center + sub_off_a, rot_y_deg + 52.0, Vector3(scale_mult * 0.95, scale_mult * 0.85, scale_mult * 0.95))

	var sub_off_b: Vector3 = Vector3(cos(ang + 2.7) * 0.38, 0.0, sin(ang + 2.7) * 0.38)
	_spawn_decor(parent, GRASS_1_A, center + sub_off_b, rot_y_deg - 35.0, Vector3(0.85, 0.82, 0.85))

	var sub_off_c: Vector3 = Vector3(cos(ang + 4.3) * 0.42, 0.0, sin(ang + 4.3) * 0.42)
	_spawn_decor(parent, GRASS_1_C, center + sub_off_c, rot_y_deg + 110.0, Vector3(0.78, 0.75, 0.78))

	var peb_off: Vector3 = Vector3(cos(ang - 0.8) * 0.48, 0.0, sin(ang - 0.8) * 0.48)
	_spawn_decor(parent, ROCK_2_A, center + peb_off, rot_y_deg + 18.0, Vector3(0.85, 0.65, 0.85))


func _spawn_rock_accent_cluster(
	parent: Node3D,
	main_rock: PackedScene,
	center: Vector3,
	rot_y_deg: float,
	scale_mult: float
) -> void:
	var ang: float = deg_to_rad(rot_y_deg)
	_spawn_decor(parent, main_rock, center, rot_y_deg, Vector3(scale_mult, scale_mult * 0.90, scale_mult))
	_spawn_decor(parent, ROCK_2_A, center + Vector3(cos(ang + 0.5) * 0.42, 0.0, sin(ang + 0.5) * 0.42), rot_y_deg + 45.0, Vector3(0.95, 0.75, 0.95))
	_spawn_decor(parent, GRASS_1_A, center + Vector3(cos(ang + 2.4) * 0.38, 0.0, sin(ang + 2.4) * 0.38), rot_y_deg - 30.0, Vector3(0.84, 0.80, 0.84))
	_spawn_decor(parent, GRASS_1_C, center + Vector3(cos(ang + 4.1) * 0.40, 0.0, sin(ang + 4.1) * 0.40), rot_y_deg + 75.0, Vector3(0.76, 0.72, 0.76))


func _spawn_decor(
	parent: Node3D,
	scene: PackedScene,
	pos: Vector3,
	rot_y_deg: float,
	scale_vec: Vector3
) -> Node3D:
	var inst: Node3D = scene.instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	inst.scale = scale_vec
	parent.add_child(inst)
	return inst


func _spawn_cylinder_obstacle(
	parent: Node3D,
	scene: PackedScene,
	pos: Vector3,
	rot_y_deg: float,
	scale_vec: Vector3,
	radius: float,
	height: float
) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos
	parent.add_child(body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var cyl: CylinderShape3D = CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = height
	col.shape = cyl
	col.position = Vector3(0.0, height * 0.5, 0.0)
	body.add_child(col)

	var visual: Node3D = scene.instantiate() as Node3D
	visual.rotation_degrees.y = rot_y_deg
	visual.scale = scale_vec
	body.add_child(visual)
	return body


func _spawn_box_obstacle(
	parent: Node3D,
	scene: PackedScene,
	pos: Vector3,
	rot_y_deg: float,
	scale_vec: Vector3,
	box_size: Vector3,
	box_offset: Vector3
) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos
	body.rotation_degrees.y = rot_y_deg
	parent.add_child(body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = box_size
	col.shape = box
	col.position = box_offset
	body.add_child(col)

	var visual: Node3D = scene.instantiate() as Node3D
	visual.scale = scale_vec
	body.add_child(visual)
	return body


func _spawn_cut_stump(
	parent: Node3D,
	pos: Vector3,
	rot_y_deg: float,
	scale_mult: float,
	with_collision: bool
) -> void:
	var holder: Node3D
	if with_collision:
		var body: StaticBody3D = StaticBody3D.new()
		body.position = pos
		parent.add_child(body)
		var col: CollisionShape3D = CollisionShape3D.new()
		var cyl: CylinderShape3D = CylinderShape3D.new()
		cyl.radius = 0.34 * scale_mult
		cyl.height = 0.80
		col.shape = cyl
		col.position = Vector3(0.0, 0.40, 0.0)
		body.add_child(col)
		holder = body
	else:
		holder = Node3D.new()
		holder.position = pos
		parent.add_child(holder)

	var stump_mesh: Node3D = WOOD_LOG_B.instantiate() as Node3D
	stump_mesh.position = Vector3(0.0, 0.16 * scale_mult, 0.0)
	stump_mesh.rotation_degrees = Vector3(90.0, rot_y_deg, 0.0)
	stump_mesh.scale = Vector3(1.15 * scale_mult, 0.42 * scale_mult, 1.15 * scale_mult)
	holder.add_child(stump_mesh)


func _spawn_lit_torch(
	parent: Node3D,
	pos: Vector3,
	light_col: Color,
	energy: float,
	light_range: float,
	flicker_phase: float = 0.0,
	flame_hdr_color: Color = Color(2.35, 1.32, 0.36, 0.85)
) -> void:
	var root_node: Node3D = Node3D.new()
	root_node.position = pos
	parent.add_child(root_node)

	var torch_inst: Node3D = TORCH_LIT.instantiate() as Node3D
	torch_inst.scale = Vector3(1.15, 1.15, 1.15)
	root_node.add_child(torch_inst)

	# Subtle HDR flame glow tip so Bloom (> 1.05) creates a warm halo around each torch
	var flame_tip: MeshInstance3D = MeshInstance3D.new()
	flame_tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f_sphere: SphereMesh = SphereMesh.new()
	f_sphere.radius = 0.11
	f_sphere.height = 0.22
	var f_mat: StandardMaterial3D = StandardMaterial3D.new()
	f_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	f_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	f_mat.albedo_color = flame_hdr_color
	f_sphere.material = f_mat
	flame_tip.mesh = f_sphere
	flame_tip.position = Vector3(0.0, 1.12, 0.0)
	flame_tip.add_to_group("combat_vfx")
	root_node.add_child(flame_tip)

	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = light_col
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = 1.5
	light.position = Vector3(0.0, 1.25, 0.0)
	root_node.add_child(light)
	_register_flicker_light(light, energy, light_range, flicker_phase, 7.6, 0.34)


# =============================================================================
# RUNTIME NAVIGATION MESH BAKING OVER ALL FLOOR & OBSTACLE STATIC COLLIDERS
# =============================================================================
func _bake_forest_navigation_mesh() -> void:
	if _nav_region == null:
		return
	var nav_mesh: NavigationMesh = _nav_region.navigation_mesh
	if nav_mesh == null:
		nav_mesh = NavigationMesh.new()
	else:
		nav_mesh = nav_mesh.duplicate() as NavigationMesh

	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_ROOT_NODE_CHILDREN
	nav_mesh.geometry_collision_mask = 1
	nav_mesh.cell_size = 0.20
	nav_mesh.cell_height = 0.15
	var map_rid: RID = _nav_region.get_navigation_map()
	NavigationServer3D.map_set_cell_size(map_rid, nav_mesh.cell_size)
	NavigationServer3D.map_set_cell_height(map_rid, nav_mesh.cell_height)
	nav_mesh.agent_height = 1.80
	nav_mesh.agent_radius = 0.40
	nav_mesh.agent_max_climb = 0.30
	nav_mesh.agent_max_slope = 45.0

	var source_data: NavigationMeshSourceGeometryData3D = NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav_mesh, source_data, _nav_region)
	NavigationServer3D.bake_from_source_geometry_data(nav_mesh, source_data)
	_nav_region.navigation_mesh = nav_mesh


# =============================================================================
# PLAYER, CAMERA, COMPANIONS & 2-ZONE ENCOUNTERS
# =============================================================================
func _get_marker_pos(marker_path: String, fallback: Vector3) -> Vector3:
	var m: Node3D = get_node_or_null(marker_path) as Node3D
	if m != null:
		return m.global_position
	return fallback


func _spawn_player_and_camera() -> void:
	_player = PLAYER_SCENE.instantiate() as Player25D
	if _active_spawn_tag == &"from_dungeon" or _active_spawn_tag == &"south_dungeon" or _active_spawn_tag == &"crypt_entrance":
		_player.position = _get_marker_pos("SpawnMarkers/DungeonEntranceSpawn", Vector3(18.0, 0.05, 8.85))
		# Face North (-Z) back toward the Zone 3 clearing
		_player.rotation_degrees.y = 0.0
	else:
		_player.position = _get_marker_pos("SpawnMarkers/PlayerSpawn", Vector3(-20.5, 0.05, 1.2))
		# Face East (+X) toward the woodland trail at start
		_player.rotation_degrees.y = -90.0
	add_child(_player)

	_camera_follow_anchor = Node3D.new()
	_camera_follow_anchor.name = "CameraFollowAnchor"
	add_child(_camera_follow_anchor)
	_update_camera_follow_anchor()

	_camera = Camera25D.new()
	_camera.name = "Camera25D"
	_camera.target = _camera_follow_anchor
	add_child(_camera)
	_camera.make_current()


func _update_camera_follow_anchor() -> void:
	if _camera_follow_anchor == null or not is_instance_valid(_player):
		return
	var ppos: Vector3 = _player.global_position
	var z_blend: float = smoothstep(9.0, 13.5, ppos.x)
	var min_z: float = lerpf(CAMERA_Z_MIN_TRAIL, CAMERA_Z_MIN_ZONE3, z_blend)
	var max_z: float = lerpf(CAMERA_Z_MAX_TRAIL, CAMERA_Z_MAX_ZONE3, z_blend)
	_camera_follow_anchor.global_position = Vector3(
		clampf(ppos.x, CAMERA_X_MIN, CAMERA_X_MAX),
		ppos.y,
		clampf(ppos.z, min_z, max_z)
	)


func _spawn_forest_encounters() -> void:
	for child: Node in _enemies_container.get_children():
		child.queue_free()

	# Encounter 1 (Zone 2 Trail: 1 Warrior + 1 Rogue) & Encounter 2 (Zone 3 Clearing: 1 Warrior + 1 Rogue + 1 Mage)
	var encounter_specs: Array[Dictionary] = [
		{
			"arch": int(SkeletonEnemy.Archetype.WARRIOR_MELEE),
			"pos": _get_marker_pos("SpawnMarkers/Encounter1_Warrior", Vector3(-2.4, 0.05, 0.7)),
			"rot_y": 90.0,
		},
		{
			"arch": int(SkeletonEnemy.Archetype.ROGUE_RANGED),
			"pos": _get_marker_pos("SpawnMarkers/Encounter1_Rogue", Vector3(1.4, 0.05, -1.7)),
			"rot_y": 82.0,
		},
		{
			"arch": int(SkeletonEnemy.Archetype.WARRIOR_MELEE),
			"pos": _get_marker_pos("SpawnMarkers/Encounter2_Warrior", Vector3(16.0, 0.05, 0.6)),
			"rot_y": 90.0,
		},
		{
			"arch": int(SkeletonEnemy.Archetype.ROGUE_RANGED),
			"pos": _get_marker_pos("SpawnMarkers/Encounter2_Rogue", Vector3(19.2, 0.05, -2.9)),
			"rot_y": 72.0,
		},
		{
			"arch": int(SkeletonEnemy.Archetype.MAGE_MAGIC),
			"pos": _get_marker_pos("SpawnMarkers/Encounter2_Mage", Vector3(19.6, 0.05, 2.3)),
			"rot_y": 108.0,
		},
	]

	for cfg: Dictionary in encounter_specs:
		var skel: SkeletonEnemy = SKELETON_SCENE.instantiate() as SkeletonEnemy
		skel.archetype = int(cfg["arch"]) as SkeletonEnemy.Archetype
		skel.aggro_radius = DEFAULT_ENEMY_AGGRO_RADIUS
		skel.ai_enabled = _ai_active
		skel.position = cfg["pos"] as Vector3
		skel.rotation_degrees.y = float(cfg["rot_y"])
		_enemies_container.add_child(skel)


func _compute_companion_spawn_pos(slot_idx: int) -> Vector3:
	if not is_instance_valid(_player):
		var z_off: float = -1.2 if (slot_idx % 2 == 0) else 1.2
		return Vector3(-22.3, 0.05, 1.2 + z_off)

	var back: Vector3 = _player.global_transform.basis.z
	back.y = 0.0
	back = back.normalized() if back.length_squared() > 0.001 else Vector3.LEFT

	var right: Vector3 = _player.global_transform.basis.x
	right.y = 0.0
	right = right.normalized() if right.length_squared() > 0.001 else Vector3.BACK

	var side: float = -1.0 if (slot_idx % 2 == 0) else 1.0
	var raw: Vector3 = _player.global_position + back * 1.85 + right * (side * 1.45)
	return Vector3(
		clampf(raw.x, MAP_BOUNDS_MIN.x, MAP_BOUNDS_MAX.x),
		0.05,
		clampf(raw.z, MAP_BOUNDS_MIN.y, MAP_BOUNDS_MAX.y)
	)


func _configure_companion_for_forest(comp: CompanionAlly) -> void:
	comp.movement_bounds_min = MAP_BOUNDS_MIN
	comp.movement_bounds_max = MAP_BOUNDS_MAX
	comp.combat_engage_radius = 12.5


func _sync_companions_in_map(show_callouts: bool = true) -> void:
	var desired: Array[ClassProfile] = PartyManager.recruited_companions
	var remaining_old: Array[CompanionAlly] = []
	for comp: CompanionAlly in _active_companion_nodes:
		if is_instance_valid(comp):
			remaining_old.append(comp)

	var next_nodes: Array[CompanionAlly] = []
	for slot_idx: int in range(desired.size()):
		var prof: ClassProfile = desired[slot_idx]
		if prof == null:
			continue
		var reused: CompanionAlly = null
		for i: int in range(remaining_old.size()):
			if remaining_old[i].get_class_profile() == prof:
				reused = remaining_old[i]
				remaining_old.remove_at(i)
				break

		if reused != null:
			reused.slot_index = slot_idx
			reused.leader = _player
			_configure_companion_for_forest(reused)
			next_nodes.append(reused)
		else:
			var comp: CompanionAlly = COMPANION_SCENE.instantiate() as CompanionAlly
			_configure_companion_for_forest(comp)
			comp.position = _compute_companion_spawn_pos(slot_idx)
			comp.rotation_degrees.y = _player.rotation_degrees.y if is_instance_valid(_player) else -90.0
			_companions_container.add_child(comp)
			comp.setup_companion(prof, slot_idx, _player)
			if show_callouts:
				HitFeedback.spawn_floating_text(
					"+ %s" % prof.display_name.to_upper(),
					comp.global_position + Vector3(0.0, 2.25, 0.0),
					HitFeedback.FloatingTextType.PARTY_ORDER_FOLLOW
				)
			next_nodes.append(comp)

	for leftover: CompanionAlly in remaining_old:
		if is_instance_valid(leftover):
			leftover.queue_free()

	_active_companion_nodes = next_nodes
	_rebuild_mini_party_hud()
	_refresh_guild_menu_state()


# =============================================================================
# MINIMALIST RPG HUD, MINI PARTY BAR, [G] GUILD MENU & [F1] DEBUG PANEL
# =============================================================================
func _build_hud() -> void:
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.name = "HUD"
	add_child(canvas)

	# 1. Minimalist Top-Left RPG HUD (Class Icon 64x64 + Class Name + HP Bar)
	var hud_row: HBoxContainer = HBoxContainer.new()
	hud_row.name = "MinimalRPGHUD"
	hud_row.position = Vector2(22.0, 18.0)
	hud_row.add_theme_constant_override("separation", 12)
	canvas.add_child(hud_row)

	var icon_slot_holder: Control = Control.new()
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

	var right_col: VBoxContainer = VBoxContainer.new()
	right_col.custom_minimum_size = Vector2(238.0, 64.0)
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	right_col.add_theme_constant_override("separation", 3)
	hud_row.add_child(right_col)

	var header_line: HBoxContainer = HBoxContainer.new()
	right_col.add_child(header_line)

	_player_class_title_label = Label.new()
	_player_class_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_player_class_title_label.text = "KNIGHT"
	_player_class_title_label.add_theme_font_size_override("font_size", 13)
	_player_class_title_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52))
	_player_class_title_label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 0.95))
	_player_class_title_label.add_theme_constant_override("outline_size", 3)
	header_line.add_child(_player_class_title_label)

	var guild_hint: Label = Label.new()
	guild_hint.text = "[G] Guild"
	guild_hint.add_theme_font_size_override("font_size", 11)
	guild_hint.add_theme_color_override("font_color", Color(0.94, 0.90, 0.76, 0.96))
	guild_hint.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.03, 0.95))
	guild_hint.add_theme_constant_override("outline_size", 3)
	header_line.add_child(guild_hint)

	var hp_outer: Control = Control.new()
	hp_outer.name = "HPBarRoot"
	hp_outer.custom_minimum_size = Vector2(238.0, 26.0)
	right_col.add_child(hp_outer)

	var hp_bg_frame: Panel = Panel.new()
	hp_bg_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	var hp_frame_style: StyleBoxFlat = StyleBoxFlat.new()
	hp_frame_style.bg_color = Color(0.09, 0.04, 0.05, 0.90)
	hp_frame_style.border_color = Color(0.76, 0.58, 0.28, 0.94)
	hp_frame_style.set_border_width_all(2)
	hp_frame_style.set_corner_radius_all(6)
	hp_frame_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	hp_frame_style.shadow_size = 4
	hp_frame_style.shadow_offset = Vector2(0.0, 2.0)
	hp_bg_frame.add_theme_stylebox_override("panel", hp_frame_style)
	hp_outer.add_child(hp_bg_frame)

	var bar_inset: Control = Control.new()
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
	var delay_fill: StyleBoxFlat = StyleBoxFlat.new()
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

	var hp_grad: Gradient = Gradient.new()
	hp_grad.set_color(0, Color(0.46, 0.04, 0.08, 1.0))
	hp_grad.set_color(1, Color(0.98, 0.27, 0.24, 1.0))
	hp_grad.add_point(0.55, Color(0.80, 0.11, 0.17, 1.0))
	var hp_grad_tex: GradientTexture2D = GradientTexture2D.new()
	hp_grad_tex.gradient = hp_grad
	hp_grad_tex.width = 256
	hp_grad_tex.height = 32
	hp_grad_tex.fill_from = Vector2(0.0, 0.5)
	hp_grad_tex.fill_to = Vector2(1.0, 0.5)

	var main_fill: StyleBoxTexture = StyleBoxTexture.new()
	main_fill.texture = hp_grad_tex
	_hp_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	_hp_bar.add_theme_stylebox_override("fill", main_fill)
	bar_inset.add_child(_hp_bar)

	var gloss: ColorRect = ColorRect.new()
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

	# 2. Mini Party Bar, Tactical Command Badge & Subtle Zone Indicator
	var party_hud_root: VBoxContainer = VBoxContainer.new()
	party_hud_root.name = "MiniPartyHUD"
	party_hud_root.position = Vector2(22.0, 90.0)
	party_hud_root.add_theme_constant_override("separation", 6)
	canvas.add_child(party_hud_root)

	var badge_row: HBoxContainer = HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 8)
	party_hud_root.add_child(badge_row)

	# Gold Indicator Badge (Coin Icon + Gold Amount)
	_gold_badge_panel = PanelContainer.new()
	var gold_style: StyleBoxFlat = StyleBoxFlat.new()
	gold_style.bg_color = Color(0.14, 0.11, 0.04, 0.88)
	gold_style.border_color = Color(0.96, 0.78, 0.28, 0.94)
	gold_style.set_border_width_all(1)
	gold_style.set_corner_radius_all(5)
	gold_style.content_margin_left = 7.0
	gold_style.content_margin_right = 8.0
	gold_style.content_margin_top = 2.0
	gold_style.content_margin_bottom = 2.0
	_gold_badge_panel.add_theme_stylebox_override("panel", gold_style)
	badge_row.add_child(_gold_badge_panel)

	var gold_hbox: HBoxContainer = HBoxContainer.new()
	gold_hbox.add_theme_constant_override("separation", 5)
	_gold_badge_panel.add_child(gold_hbox)

	var coin_icon: TextureRect = TextureRect.new()
	coin_icon.custom_minimum_size = Vector2(14.0, 14.0)
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_icon.texture = ICON_COIN
	gold_hbox.add_child(coin_icon)

	_gold_value_label = Label.new()
	_gold_value_label.text = "0"
	_gold_value_label.add_theme_font_size_override("font_size", 11)
	_gold_value_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	gold_hbox.add_child(_gold_value_label)

	# Backpack Indicator Badge ([I] Bag (X/20))
	_bag_badge_panel = PanelContainer.new()
	_bag_badge_style = StyleBoxFlat.new()
	_bag_badge_style.bg_color = Color(0.08, 0.11, 0.17, 0.88)
	_bag_badge_style.border_color = Color(0.76, 0.62, 0.34, 0.92)
	_bag_badge_style.set_border_width_all(1)
	_bag_badge_style.set_corner_radius_all(5)
	_bag_badge_style.content_margin_left = 8.0
	_bag_badge_style.content_margin_right = 8.0
	_bag_badge_style.content_margin_top = 2.0
	_bag_badge_style.content_margin_bottom = 2.0
	_bag_badge_panel.add_theme_stylebox_override("panel", _bag_badge_style)
	badge_row.add_child(_bag_badge_panel)

	_bag_badge_label = Label.new()
	_bag_badge_label.text = "[I] Bag (0/20)"
	_bag_badge_label.add_theme_font_size_override("font_size", 11)
	_bag_badge_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.82))
	_bag_badge_panel.add_child(_bag_badge_label)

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

	_zone_banner_label = Label.new()
	_zone_banner_label.text = "Forest Outskirts — Zone 1: Camp (Safe Zone)"
	_zone_banner_label.add_theme_font_size_override("font_size", 11)
	_zone_banner_label.add_theme_color_override("font_color", Color(0.92, 0.96, 0.84, 0.94))
	_zone_banner_label.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.03, 0.95))
	_zone_banner_label.add_theme_constant_override("outline_size", 3)
	badge_row.add_child(_zone_banner_label)

	_party_slots_vbox = VBoxContainer.new()
	_party_slots_vbox.add_theme_constant_override("separation", 5)
	party_hud_root.add_child(_party_slots_vbox)

	_loot_feed_vbox = VBoxContainer.new()
	_loot_feed_vbox.name = "LootFeedVBox"
	_loot_feed_vbox.add_theme_constant_override("separation", 4)
	party_hud_root.add_child(_loot_feed_vbox)

	# Bottom-Center Interactive Prompt Pill ([F] Buka Peti)
	var prompt_anchor: CenterContainer = CenterContainer.new()
	prompt_anchor.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	prompt_anchor.offset_top = -92.0
	prompt_anchor.offset_bottom = -44.0
	prompt_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(prompt_anchor)

	_interact_prompt_panel = PanelContainer.new()
	_interact_prompt_panel.visible = false
	var p_style: StyleBoxFlat = StyleBoxFlat.new()
	p_style.bg_color = Color(0.08, 0.10, 0.16, 0.92)
	p_style.border_color = Color(1.0, 0.82, 0.30, 0.96)
	p_style.set_border_width_all(2)
	p_style.set_corner_radius_all(8)
	p_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	p_style.shadow_size = 6
	p_style.content_margin_left = 14.0
	p_style.content_margin_right = 14.0
	p_style.content_margin_top = 6.0
	p_style.content_margin_bottom = 6.0
	_interact_prompt_panel.add_theme_stylebox_override("panel", p_style)
	prompt_anchor.add_child(_interact_prompt_panel)

	_interact_prompt_label = Label.new()
	_interact_prompt_label.text = "[F] Buka Peti"
	_interact_prompt_label.add_theme_font_size_override("font_size", 14)
	_interact_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.46))
	_interact_prompt_panel.add_child(_interact_prompt_label)
	_disable_hud_input_blocking(prompt_anchor)

	if is_instance_valid(_treasure_chest):
		_treasure_chest.prompt_changed.connect(func(vis: bool, txt: String) -> void:
			_on_shared_interact_prompt_changed(&"chest", vis, txt)
		)
	if is_instance_valid(_west_village_portal):
		_west_village_portal.prompt_changed.connect(func(vis: bool, txt: String) -> void:
			_on_shared_interact_prompt_changed(&"west_portal", vis, txt)
		)
	if is_instance_valid(_south_dungeon_portal):
		_south_dungeon_portal.prompt_changed.connect(func(vis: bool, txt: String) -> void:
			_on_shared_interact_prompt_changed(&"south_dungeon_portal", vis, txt)
		)

	# 3. Hidden Debug & Help Panel ([F1] toggle, Top-Right)
	_debug_panel = PanelContainer.new()
	_debug_panel.name = "DebugHelpPanel"
	_debug_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_debug_panel.offset_left = -475.0
	_debug_panel.offset_top = 18.0
	_debug_panel.offset_right = -20.0
	_debug_panel.visible = false
	var dbg_style: StyleBoxFlat = StyleBoxFlat.new()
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

	var dbg_vbox: VBoxContainer = VBoxContainer.new()
	dbg_vbox.add_theme_constant_override("separation", 4)
	_debug_panel.add_child(dbg_vbox)

	var dbg_title: Label = Label.new()
	dbg_title.text = "FOREST OUTSKIRTS — DEBUG & CONTROLS [F1 to Hide]"
	dbg_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	dbg_title.add_theme_font_size_override("font_size", 13)
	dbg_vbox.add_child(dbg_title)

	var dbg_status_row: HBoxContainer = HBoxContainer.new()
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
		+ "[F] Buka Peti (Zona 3)   [I] / [B] Backpack & Equipment   [E] Switch Shield (Knight)\n"
		+ "[Q] Companion Order   [G] Guild Menu (5 Classes)   [T] Toggle AI   [R] Reset Arena & Peti   [F1] Debug"
	)
	dbg_controls.add_theme_color_override("font_color", Color(0.82, 0.85, 0.92))
	dbg_controls.add_theme_font_size_override("font_size", 11)
	dbg_vbox.add_child(dbg_controls)

	_disable_hud_input_blocking(hud_row)
	_disable_hud_input_blocking(party_hud_root)
	_disable_hud_input_blocking(_debug_panel)

	# 4. Interactive Guild Test Menu Overlay ([G]) & Backpack Overlay ([I] / [B])
	_build_guild_test_menu(canvas)
	_backpack_overlay = BackpackUI.new()
	_backpack_overlay.name = "BackpackOverlay"
	_backpack_overlay.visible = false
	_backpack_overlay.closed_requested.connect(func() -> void: _set_backpack_open(false))
	canvas.add_child(_backpack_overlay)

	_pause_menu = PauseMenuUI.new()
	add_child(_pause_menu)
	_pause_menu.setup(true)
	_pause_menu.pause_state_changed.connect(func(_is_paused: bool) -> void: _sync_player_modal_input_block())

	_last_hp_value = _player.current_hp
	_apply_player_class_to_hud(_player.get_class_profile(), false)
	_apply_weapon_border_state(_player.get_defense_state())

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
	for child: Node in _party_slots_vbox.get_children():
		child.queue_free()

	for comp: CompanionAlly in _active_companion_nodes:
		if not is_instance_valid(comp):
			continue
		var cls: ClassProfile = comp.get_class_profile()
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(228.0, 32.0)
		var cstyle: StyleBoxFlat = StyleBoxFlat.new()
		cstyle.bg_color = Color(0.06, 0.08, 0.13, 0.84)
		cstyle.border_color = Color(0.55, 0.46, 0.25, 0.82)
		cstyle.set_border_width_all(1)
		cstyle.set_corner_radius_all(6)
		cstyle.content_margin_left = 6.0
		cstyle.content_margin_right = 8.0
		cstyle.content_margin_top = 4.0
		cstyle.content_margin_bottom = 4.0
		card.add_theme_stylebox_override("panel", cstyle)

		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var icon_frame: PanelContainer = PanelContainer.new()
		icon_frame.custom_minimum_size = Vector2(24.0, 24.0)
		var istyle: StyleBoxFlat = StyleBoxFlat.new()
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

		var icon_tex: TextureRect = TextureRect.new()
		icon_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_tex.texture = cls.get_hud_icon() if (cls != null and cls.get_hud_icon() != null) else ICON_MELEE
		icon_frame.add_child(icon_tex)

		var info_col: VBoxContainer = VBoxContainer.new()
		info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_col.alignment = BoxContainer.ALIGNMENT_CENTER
		info_col.add_theme_constant_override("separation", 2)
		row.add_child(info_col)

		var top_line: HBoxContainer = HBoxContainer.new()
		info_col.add_child(top_line)

		var name_lbl: Label = Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.text = cls.display_name if cls != null else "Companion"
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.add_theme_color_override("font_color", Color(0.94, 0.96, 1.0))
		top_line.add_child(name_lbl)

		var hp_txt: Label = Label.new()
		hp_txt.add_theme_font_size_override("font_size", 10)
		top_line.add_child(hp_txt)

		var mini_bar: ProgressBar = ProgressBar.new()
		mini_bar.custom_minimum_size = Vector2(0.0, 6.0)
		mini_bar.show_percentage = false
		mini_bar.max_value = comp.max_hp
		mini_bar.value = comp.current_hp

		var bar_bg: StyleBoxFlat = StyleBoxFlat.new()
		bar_bg.bg_color = Color(0.04, 0.05, 0.08, 0.92)
		bar_bg.set_corner_radius_all(3)

		var bar_fill: StyleBoxFlat = StyleBoxFlat.new()
		bar_fill.bg_color = Color(0.24, 0.88, 0.68, 1.0)
		bar_fill.set_corner_radius_all(3)

		mini_bar.add_theme_stylebox_override("background", bar_bg)
		mini_bar.add_theme_stylebox_override("fill", bar_fill)
		info_col.add_child(mini_bar)

		var refresh_row_fn: Callable = func() -> void:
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
	footer_hint.text = "Tip: Press [Q] in combat to toggle ATTACK / FOLLOW • Press [R] to Reset Encounters, Chest & Revive Allies"
	footer_hint.add_theme_font_size_override("font_size", 11)
	footer_hint.add_theme_color_override("font_color", Color(0.72, 0.76, 0.84))
	root_vbox.add_child(footer_hint)

	if get_viewport() != null:
		get_viewport().size_changed.connect(_update_guild_modal_responsive_size)
	_update_guild_modal_responsive_size()
	_refresh_guild_menu_state()


func _is_any_modal_open() -> bool:
	var guild_open: bool = _guild_overlay != null and _guild_overlay.visible
	var bag_open: bool = _backpack_overlay != null and _backpack_overlay.visible
	return guild_open or bag_open


func _sync_player_modal_input_block() -> void:
	var paused_open: bool = _pause_menu != null and _pause_menu.is_menu_open()
	if is_instance_valid(_player):
		_player.set_ui_input_blocked(_is_any_modal_open() or paused_open)
	_refresh_shared_interact_prompt()


func _set_backpack_open(open: bool) -> void:
	if _backpack_overlay == null:
		return
	if open and _guild_overlay != null and _guild_overlay.visible:
		_guild_overlay.visible = false
	_backpack_overlay.visible = open
	if open:
		_backpack_overlay.refresh_ui()
	_sync_player_modal_input_block()


func _set_guild_menu_open(open: bool) -> void:
	if _guild_overlay == null:
		return
	if open and _backpack_overlay != null and _backpack_overlay.visible:
		_backpack_overlay.visible = false
	_guild_overlay.visible = open
	_sync_player_modal_input_block()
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

	var comps: Array[ClassProfile] = PartyManager.recruited_companions
	if _guild_party_header_label != null:
		_guild_party_header_label.text = "2. COMPANION AI PARTY (%d / %d Active)" % [
			comps.size(),
			PartyManager.MAX_COMPANIONS,
		]
	if _guild_order_btn != null:
		_guild_order_btn.text = "Order: %s [Q]" % PartyManager.get_command_mode_name()
	if _guild_clear_btn != null:
		_guild_clear_btn.disabled = comps.is_empty()

	for s_idx: int in range(_guild_slot_labels.size()):
		var slbl: Label = _guild_slot_labels[s_idx]
		var xbtn: Button = _guild_slot_dismiss_btns[s_idx]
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
	_sync_companions_in_map(true)


func _on_party_command_mode_changed(_new_mode: int, _mode_name: String) -> void:
	_update_command_badge(true)
	_refresh_guild_menu_state()


func _update_command_badge(animate_pop: bool) -> void:
	if _command_badge_label == null or _command_badge_style == null:
		return
	var is_atk: bool = PartyManager.is_attack_command()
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
	var active_atk: AttackProfile = _player.get_active_profile() if is_instance_valid(_player) else cls.attack_profile
	if _debug_profile_label != null:
		var bonus_val: float = _player.bonus_damage if is_instance_valid(_player) else 0.0
		_debug_profile_label.text = "Class: %s (%s%s)" % [
			cls.display_name,
			active_atk.display_name if active_atk != null else "Unarmed",
			(" +%.0f DMG" % bonus_val) if bonus_val > 0.0 else "",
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


func _on_inventory_gold_changed(_new_gold: int) -> void:
	_refresh_hud_gold_and_bag(true)


func _on_inventory_slots_changed() -> void:
	_refresh_hud_gold_and_bag(false)


func _on_inventory_equipment_changed() -> void:
	if is_instance_valid(_player):
		_apply_player_class_to_hud(_player.get_class_profile(), true)
		_refresh_debug_shield_label(_player.get_active_shield())


func _refresh_hud_gold_and_bag(animate_gold: bool) -> void:
	if _gold_value_label != null:
		_gold_value_label.text = str(InventoryManager.gold)
	if animate_gold and _gold_badge_panel != null:
		if _gold_pop_tween != null and _gold_pop_tween.is_valid():
			_gold_pop_tween.kill()
		_gold_badge_panel.pivot_offset = _gold_badge_panel.size * 0.5
		_gold_badge_panel.scale = Vector2(1.20, 1.20)
		_gold_pop_tween = create_tween()
		_gold_pop_tween.set_trans(Tween.TRANS_BACK)
		_gold_pop_tween.set_ease(Tween.EASE_OUT)
		_gold_pop_tween.tween_property(_gold_badge_panel, "scale", Vector2.ONE, 0.18)

	if _bag_badge_label != null and _bag_badge_style != null:
		var used: int = InventoryManager.get_used_slot_count()
		var cap: int = InventoryManager.max_slots
		_bag_badge_label.text = "[I] Bag (%d/%d)" % [used, cap]
		if used >= cap:
			_bag_badge_label.add_theme_color_override("font_color", Color(1.0, 0.52, 0.48))
			_bag_badge_style.border_color = Color(0.95, 0.36, 0.34, 0.95)
		else:
			_bag_badge_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.82))
			_bag_badge_style.border_color = Color(0.76, 0.62, 0.34, 0.92)


func _on_inventory_loot_notified(message: String, color: Color) -> void:
	if _loot_feed_vbox == null or message.is_empty():
		return

	# Keep feed tidy (max 5 visible notifications at once)
	while _loot_feed_vbox.get_child_count() >= 5:
		var oldest: Node = _loot_feed_vbox.get_child(0)
		_loot_feed_vbox.remove_child(oldest)
		oldest.queue_free()

	var pill: PanelContainer = PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pstyle: StyleBoxFlat = StyleBoxFlat.new()
	pstyle.bg_color = Color(0.06, 0.08, 0.13, 0.86)
	pstyle.border_color = Color(color.r, color.g, color.b, 0.88)
	pstyle.border_width_left = 3
	pstyle.border_width_top = 1
	pstyle.border_width_right = 1
	pstyle.border_width_bottom = 1
	pstyle.set_corner_radius_all(5)
	pstyle.content_margin_left = 8.0
	pstyle.content_margin_right = 10.0
	pstyle.content_margin_top = 3.0
	pstyle.content_margin_bottom = 3.0
	pill.add_theme_stylebox_override("panel", pstyle)

	var lbl: Label = Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = message
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05, 0.95))
	lbl.add_theme_constant_override("outline_size", 3)
	pill.add_child(lbl)

	_loot_feed_vbox.add_child(pill)

	# Auto-fade over 2.5 seconds total lifetime
	var tw: Tween = create_tween()
	tw.tween_interval(1.65)
	tw.tween_property(pill, "modulate:a", 0.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(pill.queue_free)


func _on_shared_interact_prompt_changed(source_id: StringName, show_prompt: bool, prompt_text: String) -> void:
	if show_prompt and not prompt_text.is_empty():
		_active_prompt_sources[source_id] = prompt_text
	else:
		_active_prompt_sources.erase(source_id)
	_refresh_shared_interact_prompt()


func _refresh_shared_interact_prompt() -> void:
	if _interact_prompt_panel == null or _interact_prompt_label == null:
		return
	if _is_any_modal_open() or _active_prompt_sources.is_empty():
		_interact_prompt_panel.visible = false
		return
	var keys: Array = _active_prompt_sources.keys()
	var latest_key: Variant = keys[keys.size() - 1]
	var latest_text: String = String(_active_prompt_sources.get(latest_key, ""))
	_interact_prompt_label.text = latest_text
	_interact_prompt_panel.visible = not latest_text.is_empty()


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
	var prev_max: float = _hp_bar.max_value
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
		var ctrl: Control = node as Control
		ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ctrl.focus_mode = Control.FOCUS_NONE
	for child: Node in node.get_children():
		_disable_hud_input_blocking(child)
