extends Node3D
## Safe-Zone 2.5D Village Settlement Plaza (`res://scenes/village_hub.tscn`)
## Strictly typed for Godot 4.8 (zero Variant `:=` inference).
## Layout:
##  - Central circular village plaza (`-1.5, +0.8`) with stone well monument, radial flagstones, log benches & lanterns
##  - 2-Story Guild Hall (North-Center, `-2.0, -7.75`, slight +2.5 deg angle) with interactive `[F] Masuk Guild Hall` doorway portal
##  - 3 Angled Village Cottages (West Homestead, SW Weaver's Cottage, NE Apothecary Cottage) with fenced yards & woodpiles
##  - Open Merchant Market Kiosk & Supply Wagon (East-North/Center) with Merchant Bramwell (`[F]` MerchantShopUI)
##  - Open Timber-and-Stone East Border Gate (`+20.4, +0.85`) with overhead crossbeam, 2 lit torches, wooden signpost & forest trees beyond
##  - 2 Passive Idle KayKit Villagers/Adventurers bringing the plaza alive
##  - Contextual spawn points (`plaza`, `guild_door`, `east_gate`) via `PartyManager.next_spawn_point`

const PLAYER_SCENE: PackedScene = preload("res://actors/player_25d.tscn")
const COMPANION_SCENE: PackedScene = preload("res://actors/companion_ally.tscn")

const ICON_MELEE: Texture2D = preload("res://assets/ui/icon_melee.svg")
const ICON_COIN: Texture2D = preload("res://assets/ui/icon_coin.svg")

# --- Quaternius Medieval Village MegaKit [Standard] glTF Assets ---
const Q_WALL_BRICK_STRAIGHT: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Wall_UnevenBrick_Straight.gltf")
const Q_WALL_BRICK_DOOR_ROUND: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Wall_UnevenBrick_Door_Round.gltf")
const Q_WALL_BRICK_WIN_ROUND: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Wall_UnevenBrick_Window_Wide_Round.gltf")
const Q_DOORFRAME_ROUND_BRICK: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/DoorFrame_Round_Brick.gltf")
const Q_DOOR_2_ROUND: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Door_2_Round.gltf")
const Q_CORNER_EXT_BRICK: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Corner_Exterior_Brick.gltf")
const Q_CORNER_EXT_WOOD: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Corner_Exterior_Wood.gltf")
const Q_CORNER_WIDE_WOOD: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Corner_ExteriorWide_Wood.gltf")
const Q_FLOOR_UNEVEN_BRICK: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Floor_UnevenBrick.gltf")
const Q_FLOOR_WOOD_DARK_HALF: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Floor_WoodDark_Half1.gltf")

const Q_WALL_PLASTER_STRAIGHT: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Wall_Plaster_Straight.gltf")
const Q_WALL_PLASTER_BASE: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Wall_Plaster_Straight_Base.gltf")
const Q_WALL_PLASTER_DOOR_FLAT: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Wall_Plaster_Door_Flat.gltf")
const Q_DOORFRAME_FLAT_WOOD: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/DoorFrame_Flat_WoodDark.gltf")
const Q_DOOR_1_FLAT: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Door_1_Flat.gltf")
const Q_WALL_PLASTER_WIN_ROUND: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Wall_Plaster_Window_Wide_Round.gltf")
const Q_WALL_PLASTER_WIN_FLAT: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Wall_Plaster_Window_Wide_Flat.gltf")
const Q_WIN_WIDE_ROUND: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Window_Wide_Round1.gltf")
const Q_WIN_WIDE_FLAT: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Window_Wide_Flat1.gltf")
const Q_SHUTTERS_ROUND_OPEN: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/WindowShutters_Wide_Round_Open.gltf")
const Q_SHUTTERS_FLAT_OPEN: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/WindowShutters_Wide_Flat_Open.gltf")
const Q_BALCONY_CROSS_STRAIGHT: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Balcony_Cross_Straight.gltf")

const Q_ROOF_TILES_6X8: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Roof_RoundTiles_6x8.gltf")
const Q_ROOF_FRONT_BRICK6: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Roof_Front_Brick6.gltf")
const Q_ROOF_TILES_4X6: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Roof_RoundTiles_4x6.gltf")
const Q_ROOF_FRONT_BRICK4: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Roof_Front_Brick4.gltf")
const Q_ROOF_SUPPORT2: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Roof_Support2.gltf")
const Q_PROP_CHIMNEY: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Prop_Chimney.gltf")
const Q_PROP_CHIMNEY2: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Prop_Chimney2.gltf")
const Q_PROP_VINE1: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Prop_Vine1.gltf")

const Q_PROP_SUPPORT: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Prop_Support.gltf")
const Q_ROOF_WOOD_2X1_L: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Roof_Wooden_2x1_L.gltf")
const Q_ROOF_WOOD_2X1_CENTER: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Roof_Wooden_2x1_Center.gltf")
const Q_ROOF_WOOD_2X1_R: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Roof_Wooden_2x1_R.gltf")
const Q_PROP_WAGON: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Prop_Wagon.gltf")
const Q_PROP_CRATE: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Prop_Crate.gltf")

const Q_FENCE_SINGLE: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Prop_WoodenFence_Single.gltf")
const Q_FENCE_EXT1: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Prop_WoodenFence_Extension1.gltf")
const Q_FENCE_EXT2: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Prop_WoodenFence_Extension2.gltf")

# --- KayKit Dungeon Pack 1.1 Props (NO prison walls or gated walls at the East Gate!) ---
const D_COLUMN: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/column.gltf")
const D_BANNER_SHIELD_BLUE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_shield_blue.gltf")
const D_BANNER_PATTERNA_BLUE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_patternA_blue.gltf")
const D_BANNER_PATTERNB_RED: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_patternB_red.gltf")
const D_TORCH_LIT: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/torch_lit.gltf")
const D_TORCH_MOUNTED: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/torch_mounted.gltf")
const D_TABLE_LONG_CLOTH: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/table_long_tablecloth.gltf")
const D_BARREL_LARGE_DEC: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/barrel_large_decorated.gltf")
const D_BARREL_SMALL: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/barrel_small.gltf")

# --- KayKit ResourceBits 1.0 glTF Assets ---
const R_TEXTILES_LARGE_COLOR: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Textiles_Stack_Large_Colored.gltf")
const R_TEXTILES_SMALL: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Textiles_Stack_Small.gltf")
const R_TEXTILES_A: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Textiles_A.gltf")
const R_WOOD_PLANKS_MED: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Wood_Planks_Stack_Medium.gltf")
const R_WOOD_PLANK_B: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Wood_Plank_B.gltf")
const R_WOOD_LOG_A: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Wood_Log_A.gltf")
const R_WOOD_LOG_STACK: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Wood_Log_Stack.gltf")
const R_STONE_BRICK: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Stone_Brick.gltf")
const R_STONE_BRICKS_SMALL: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Stone_Bricks_Stack_Small.gltf")
const R_IRON_BARS_MED: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Iron_Bars_Stack_Medium.gltf")
const R_COPPER_BARS_SMALL: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Copper_Bars_Stack_Small.gltf")
const R_SILVER_BARS_SMALL: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Silver_Bars_Stack_Small.gltf")
const R_GOLD_BARS: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Gold_Bars.gltf")

# --- KayKit Forest Nature Pack 1.0 glTF Assets ---
const F_TREE_1_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_1_A_Color1.gltf")
const F_TREE_1_C: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_1_C_Color1.gltf")
const F_TREE_2_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_2_A_Color1.gltf")
const F_TREE_3_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_3_A_Color1.gltf")
const F_TREE_4_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_4_A_Color1.gltf")
const F_TREE_4_B: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Tree_4_B_Color1.gltf")
const F_ROCK_1_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Rock_1_A_Color1.gltf")
const F_ROCK_1_F: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Rock_1_F_Color1.gltf")
const F_BUSH_1_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Bush_1_A_Color1.gltf")
const F_BUSH_2_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Bush_2_A_Color1.gltf")
const F_BUSH_4_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Bush_4_A_Color1.gltf")
const F_GRASS_1_A: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Grass_1_A_Color1.gltf")
const F_GRASS_1_C: PackedScene = preload("res://KayKit_Forest_Nature_Pack_1.0_FREE/KayKit_Forest_Nature_Pack_1.0_FREE/Assets/gltf/Grass_1_C_Color1.gltf")

# --- Passive Idle Villager / Adventurer Models ---
const C_MAGE_MODEL: PackedScene = preload("res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Characters/gltf/Mage.glb")
const C_BARBARIAN_MODEL: PackedScene = preload("res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Characters/gltf/Barbarian.glb")
const P_SPELLBOOK_OPEN: PackedScene = preload("res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Assets/gltf/spellbook_open.gltf")
const P_AXE_1H: PackedScene = preload("res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Assets/gltf/axe_1handed.gltf")

const MAP_BOUNDS_MIN: Vector2 = Vector2(-21.2, -9.8)
const MAP_BOUNDS_MAX: Vector2 = Vector2(21.2, 8.9)

const FRAME_BORDER_DEFAULT: Color = Color(0.78, 0.60, 0.28, 0.96)
const FRAME_BG_DEFAULT: Color = Color(0.07, 0.08, 0.12, 0.88)
const FRAME_BORDER_PARRY: Color = Color(1.0, 0.88, 0.22, 1.0)
const FRAME_BG_PARRY: Color = Color(0.20, 0.15, 0.05, 0.92)
const FRAME_BORDER_GUARD: Color = Color(0.58, 0.82, 1.0, 1.0)
const FRAME_BG_GUARD: Color = Color(0.07, 0.13, 0.21, 0.90)

@export var diorama_mode: bool = false

var _nav_region: NavigationRegion3D = null
var _buildings_root: Node3D = null
var _plaza_root: Node3D = null
var _merchant_root: Node3D = null
var _gate_root: Node3D = null
var _decor_root: Node3D = null
var _npcs_root: Node3D = null
var _backdrop_root: Node3D = null
var _foreground_root: Node3D = null
var _atmosphere_root: Node3D = null
var _companions_container: Node3D = null

var _merchant_npc: InteractableNPC = null
var _guild_door_portal: SceneTransitionPortal = null
var _east_forest_portal: SceneTransitionPortal = null

var _flicker_lights: Array[Dictionary] = []
var _flicker_time: float = 0.0

var _player: Player25D = null
var _camera: Camera25D = null
var _active_companion_nodes: Array[CompanionAlly] = []
var _active_spawn_point: StringName = &"plaza"
var _arrived_from_forest: bool = false

# Minimalist RPG HUD nodes
var _weapon_frame: PanelContainer = null
var _weapon_frame_style: StyleBoxFlat = null
var _weapon_icon_rect: TextureRect = null
var _icon_pop_tween: Tween = null
var _player_class_title_label: Label = null
var _hp_bar: ProgressBar = null
var _hp_delay_bar: ProgressBar = null
var _hp_delay_tween: Tween = null
var _hp_label: Label = null
var _last_hp_value: float = 140.0
var _stamina_outer: Control = null
var _stamina_frame_style: StyleBoxFlat = null
var _stamina_bar: ProgressBar = null
var _stamina_flash_rect: ColorRect = null
var _stamina_flash_tween: Tween = null

var _command_badge_panel: PanelContainer = null
var _command_badge_style: StyleBoxFlat = null
var _command_badge_label: Label = null
var _command_pop_tween: Tween = null
var _party_slots_vbox: VBoxContainer = null
var _zone_banner_label: Label = null

var _gold_badge_panel: PanelContainer = null
var _gold_value_label: Label = null
var _gold_pop_tween: Tween = null
var _bag_badge_panel: PanelContainer = null
var _bag_badge_style: StyleBoxFlat = null
var _bag_badge_label: Label = null
var _loot_feed_vbox: VBoxContainer = null

var _interact_prompt_panel: PanelContainer = null
var _interact_prompt_label: Label = null
var _active_prompt_sources: Dictionary = {}

# Interactive Overlays: Guild Hall UI ([G] quick shortcut), Merchant Shop UI ([F] Merchant), Backpack ([I]/[B]), Pause Menu ([Esc])
var _guild_hall_ui: GuildHallUI = null
var _merchant_shop_ui: MerchantShopUI = null
var _backpack_overlay: BackpackUI = null
var _pause_menu: PauseMenuUI = null

# Hidden Debug Panel ([F1] toggle)
var _debug_panel: PanelContainer = null
var _debug_profile_label: Label = null
var _debug_shield_label: Label = null
var _debug_badge_label: Label = null
var _debug_phase_label: Label = null


func _ready() -> void:
	if SaveManager.is_diorama_mode():
		diorama_mode = true

	if diorama_mode:
		_active_spawn_point = &"plaza"
		_arrived_from_forest = false
	else:
		var spawn_point: StringName = PartyManager.consume_next_spawn_point(&"plaza")
		_active_spawn_point = spawn_point
		_arrived_from_forest = (spawn_point == &"east_gate" or spawn_point == &"from_forest")

	_resolve_scene_containers()
	_assemble_guild_hall()
	_assemble_village_cottages()
	_assemble_central_plaza()
	_assemble_merchant_stall_and_wagon()
	_assemble_east_forest_border_gate()
	_populate_passive_villagers()
	_populate_village_fences_and_stepping_stones()
	_populate_backdrop_and_foreground()
	_populate_atmosphere_particles()

	if diorama_mode:
		_setup_diorama_actors_and_props()
		return

	_bake_village_navigation_mesh()

	_spawn_player_and_camera()
	_build_hud()
	_wire_npcs_and_portals()

	PartyManager.companions_changed.connect(_on_party_companions_changed)
	PartyManager.command_mode_changed.connect(_on_party_command_mode_changed)
	InventoryManager.gold_changed.connect(_on_inventory_gold_changed)
	InventoryManager.inventory_changed.connect(_on_inventory_slots_changed)
	InventoryManager.equipment_changed.connect(_on_inventory_equipment_changed)
	InventoryManager.loot_notified.connect(_on_inventory_loot_notified)

	_sync_companions_in_map(false)
	_restore_full_party_sanctuary_health()
	_update_command_badge(false)
	_refresh_hud_gold_and_bag(false)

	SceneTransitionPortal.play_arrival_fade_in(self, 0.28)
	AudioManager.play_bgm(&"village")
	if _arrived_from_forest:
		InventoryManager.notify_message(
			"Tiba di Desa — HP Player & Party Companion Pulih Penuh!",
			Color(0.46, 0.98, 0.72)
		)
	SaveManager.save_game("auto")


func _setup_diorama_actors_and_props() -> void:
	_player = PLAYER_SCENE.instantiate() as Player25D
	_player.position = _get_marker_pos("SpawnMarkers/PlazaSpawn", Vector3(-1.5, 0.05, 3.35))
	_player.rotation_degrees.y = 18.0
	add_child(_player)
	_player.set_ui_input_blocked(true)
	_player.set_physics_process(false)
	_player.set_process_input(false)
	_player.set_process_unhandled_input(false)

	if is_instance_valid(_guild_door_portal):
		_guild_door_portal.visible = false
		_guild_door_portal.process_mode = Node.PROCESS_MODE_DISABLED

	if is_instance_valid(_east_forest_portal):
		_east_forest_portal.visible = false
		_east_forest_portal.process_mode = Node.PROCESS_MODE_DISABLED

	if is_instance_valid(_merchant_npc):
		_merchant_npc.set_process_unhandled_input(false)
		var name_root: Node3D = _merchant_npc.get_node_or_null("FloatingNameRoot") as Node3D
		if name_root != null:
			name_root.visible = false
		var prompt_root: Node3D = _merchant_npc.get_node_or_null("InteractPrompt3D") as Node3D
		if prompt_root != null:
			prompt_root.visible = false


func _process(delta: float) -> void:
	_update_fire_light_flicker(delta)
	if _zone_banner_label != null and is_instance_valid(_player):
		var px: float = _player.global_position.x
		var pz: float = _player.global_position.z
		if px > 14.5:
			_zone_banner_label.text = "Oakvale Village — Gerbang Perbatasan Hutan"
		elif pz < -3.6 and px > -7.5 and px < 3.0:
			_zone_banner_label.text = "Oakvale Village — Gerbang Aula Guild (Safe Zone)"
		elif px > 3.2:
			_zone_banner_label.text = "Oakvale Village — Kios Pasar Merchant (Safe Zone)"
		elif px < -9.5:
			_zone_banner_label.text = "Oakvale Village — Pemukiman Barat (Safe Zone)"
		else:
			_zone_banner_label.text = "Oakvale Village — Alun-Alun Tengah (Safe Zone)"


func _unhandled_input(event: InputEvent) -> void:
	if diorama_mode:
		return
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
				if _is_any_modal_open():
					_close_all_modals()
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
		if _guild_hall_ui != null:
			_set_guild_hall_open(not _guild_hall_ui.visible, GuildHallUI.GuildTab.PLAYER_CLASS)
		get_viewport().set_input_as_handled()
		return


func _resolve_scene_containers() -> void:
	_nav_region = get_node_or_null("NavigationRegion3D") as NavigationRegion3D
	_buildings_root = _nav_region.get_node_or_null("VillageBuildings") as Node3D
	_plaza_root = _nav_region.get_node_or_null("PlazaCenter") as Node3D
	_merchant_root = _nav_region.get_node_or_null("MerchantQuarter") as Node3D
	_gate_root = _nav_region.get_node_or_null("EastForestGate") as Node3D
	_decor_root = _nav_region.get_node_or_null("VillageDecorAndFences") as Node3D
	_npcs_root = _nav_region.get_node_or_null("NPCs") as Node3D
	_backdrop_root = get_node_or_null("BackdropForest") as Node3D
	_foreground_root = get_node_or_null("ForegroundLowProps") as Node3D
	_atmosphere_root = get_node_or_null("AtmosphereFX") as Node3D
	_companions_container = get_node_or_null("Companions") as Node3D

	_merchant_npc = _nav_region.get_node_or_null("NPCs/MerchantNPC") as InteractableNPC
	_guild_door_portal = get_node_or_null("GuildDoorPortal") as SceneTransitionPortal
	_east_forest_portal = get_node_or_null("EastForestPortal") as SceneTransitionPortal


# =============================================================================
# 1. TWO-STORY GUILD HALL (NORTH-CENTER: X = -2.0, Z = -7.75, +2.5 deg)
# =============================================================================
func _assemble_guild_hall() -> void:
	var hall_body: StaticBody3D = StaticBody3D.new()
	hall_body.name = "GuildHallBuilding"
	hall_body.position = Vector3(-2.0, 0.0, -7.75)
	hall_body.rotation_degrees.y = 2.5
	_buildings_root.add_child(hall_body)

	# Solid collider behind the front doorway porch
	var main_col: CollisionShape3D = CollisionShape3D.new()
	var main_box: BoxShape3D = BoxShape3D.new()
	main_box.size = Vector3(8.4, 7.2, 6.2)
	main_col.shape = main_box
	main_col.position = Vector3(0.0, 3.6, -3.15)
	hall_body.add_child(main_col)

	# Stone entrance porch flagstones leading straight to GuildDoorPortal (-2.95, -6.30)
	_spawn_piece(hall_body, Q_FLOOR_UNEVEN_BRICK, Vector3(-1.0, 0.03, 0.90), 0.0, Vector3(1.25, 1.0, 1.02))
	_spawn_piece(hall_body, Q_FLOOR_UNEVEN_BRICK, Vector3(1.0, 0.025, 0.78), 0.0, Vector3(0.95, 1.0, 0.75))

	# --- Floor 1 (Y = 0.0): UnevenBrick Stone Masonry (4 front bays: -3, -1, +1, +3) ---
	_spawn_piece(hall_body, Q_WALL_BRICK_WIN_ROUND, Vector3(-3.0, 0.0, 0.0), 0.0)
	_spawn_piece(hall_body, Q_WIN_WIDE_ROUND, Vector3(-3.0, 0.0, 0.0), 0.0)

	# Bay 2 (-1.0): Grand Round Brick Arch Doorway (door slightly ajar inviting entry!)
	_spawn_piece(hall_body, Q_WALL_BRICK_DOOR_ROUND, Vector3(-1.0, 0.0, 0.0), 0.0)
	_spawn_piece(hall_body, Q_DOORFRAME_ROUND_BRICK, Vector3(-1.0, 0.0, 0.0), 0.0)
	_spawn_piece(hall_body, Q_DOOR_2_ROUND, Vector3(-1.52, 0.0, 0.02), -32.0)

	# Bay 3 (+1.0): Solid Stone Wall with Royal Guild Shield Banner & Climbing Ivy
	_spawn_piece(hall_body, Q_WALL_BRICK_STRAIGHT, Vector3(1.0, 0.0, 0.0), 0.0)
	_spawn_piece(hall_body, D_BANNER_SHIELD_BLUE, Vector3(1.0, -0.35, -0.22), 0.0, Vector3(0.76, 0.76, 0.76))
	_spawn_piece(hall_body, Q_PROP_VINE1, Vector3(2.05, 2.35, 0.12), 0.0)

	# Bay 4 (+3.0): Wide Round Stone Window
	_spawn_piece(hall_body, Q_WALL_BRICK_WIN_ROUND, Vector3(3.0, 0.0, 0.0), 0.0)
	_spawn_piece(hall_body, Q_WIN_WIDE_ROUND, Vector3(3.0, 0.0, 0.0), 0.0)

	var z_bays: Array[float] = [-1.0, -3.0, -5.0]
	for zb: float in z_bays:
		_spawn_piece(hall_body, Q_WALL_BRICK_STRAIGHT, Vector3(-4.0, 0.0, zb), -90.0)
		_spawn_piece(hall_body, Q_WALL_BRICK_STRAIGHT, Vector3(4.0, 0.0, zb), 90.0)
	var x_bays: Array[float] = [-3.0, -1.0, 1.0, 3.0]
	for xb: float in x_bays:
		_spawn_piece(hall_body, Q_WALL_BRICK_STRAIGHT, Vector3(xb, 0.0, -6.0), 180.0)

	_spawn_piece(hall_body, Q_CORNER_EXT_BRICK, Vector3(-4.0, 0.0, 0.0), 0.0)
	_spawn_piece(hall_body, Q_CORNER_EXT_BRICK, Vector3(4.0, 0.0, 0.0), 90.0)
	_spawn_piece(hall_body, Q_CORNER_EXT_BRICK, Vector3(4.0, 0.0, -6.0), 180.0)
	_spawn_piece(hall_body, Q_CORNER_EXT_BRICK, Vector3(-4.0, 0.0, -6.0), -90.0)

	# Mounted Guild Entrance Torches flanking the doorway
	_spawn_mounted_wall_torch(hall_body, Vector3(-2.02, 1.88, 0.10), 0.8)
	_spawn_mounted_wall_torch(hall_body, Vector3(0.02, 1.88, 0.10), 2.6)

	# --- Floor 2 (Y = 3.0): Timber-Framed Plaster + Windows, Shutters & Balcony ---
	_spawn_piece(hall_body, Q_WALL_PLASTER_WIN_ROUND, Vector3(-3.0, 3.0, 0.0), 0.0)
	_spawn_piece(hall_body, Q_WIN_WIDE_ROUND, Vector3(-3.0, 3.0, 0.0), 0.0)
	_spawn_piece(hall_body, Q_SHUTTERS_ROUND_OPEN, Vector3(-3.0, 3.0, 0.0), 0.0)

	_spawn_piece(hall_body, Q_WALL_PLASTER_WIN_ROUND, Vector3(-1.0, 3.0, 0.0), 0.0)
	_spawn_piece(hall_body, Q_WIN_WIDE_ROUND, Vector3(-1.0, 3.0, 0.0), 0.0)
	_spawn_piece(hall_body, Q_SHUTTERS_ROUND_OPEN, Vector3(-1.0, 3.0, 0.0), 0.0)
	_spawn_piece(hall_body, Q_BALCONY_CROSS_STRAIGHT, Vector3(-1.0, 3.0, 0.0), 0.0)
	_spawn_piece(hall_body, Q_FLOOR_WOOD_DARK_HALF, Vector3(-1.0, 3.0, 1.0), -90.0, Vector3(1.05, 1.0, 1.02))
	_spawn_piece(hall_body, Q_ROOF_SUPPORT2, Vector3(-1.88, 2.95, 0.08), 0.0, Vector3(1.1, 1.1, 1.2))
	_spawn_piece(hall_body, Q_ROOF_SUPPORT2, Vector3(-0.12, 2.95, 0.08), 0.0, Vector3(1.1, 1.1, 1.2))

	_spawn_piece(hall_body, Q_WALL_PLASTER_STRAIGHT, Vector3(1.0, 3.0, 0.0), 0.0)
	_spawn_piece(hall_body, D_BANNER_PATTERNA_BLUE, Vector3(1.0, 2.55, -0.22), 0.0, Vector3(0.72, 0.72, 0.72))
	_spawn_piece(hall_body, Q_PROP_VINE1, Vector3(-3.85, 4.85, 0.12), 0.0)

	_spawn_piece(hall_body, Q_WALL_PLASTER_WIN_ROUND, Vector3(3.0, 3.0, 0.0), 0.0)
	_spawn_piece(hall_body, Q_WIN_WIDE_ROUND, Vector3(3.0, 3.0, 0.0), 0.0)
	_spawn_piece(hall_body, Q_SHUTTERS_ROUND_OPEN, Vector3(3.0, 3.0, 0.0), 0.0)

	for zb2: float in z_bays:
		_spawn_piece(hall_body, Q_WALL_PLASTER_STRAIGHT, Vector3(-4.0, 3.0, zb2), -90.0)
		_spawn_piece(hall_body, Q_WALL_PLASTER_STRAIGHT, Vector3(4.0, 3.0, zb2), 90.0)
	for xb2: float in x_bays:
		_spawn_piece(hall_body, Q_WALL_PLASTER_STRAIGHT, Vector3(xb2, 3.0, -6.0), 180.0)

	_spawn_piece(hall_body, Q_CORNER_EXT_WOOD, Vector3(-4.0, 3.0, 0.0), 0.0)
	_spawn_piece(hall_body, Q_CORNER_EXT_WOOD, Vector3(4.0, 3.0, 0.0), 90.0)
	_spawn_piece(hall_body, Q_CORNER_EXT_WOOD, Vector3(4.0, 3.0, -6.0), 180.0)
	_spawn_piece(hall_body, Q_CORNER_EXT_WOOD, Vector3(-4.0, 3.0, -6.0), -90.0)

	_spawn_piece(hall_body, Q_ROOF_TILES_6X8, Vector3(0.0, 6.0, -3.0), 90.0)
	_spawn_piece(hall_body, Q_ROOF_FRONT_BRICK6, Vector3(-4.0, 6.0, -3.0), -90.0)
	_spawn_piece(hall_body, Q_ROOF_FRONT_BRICK6, Vector3(4.0, 6.0, -3.0), 90.0)
	_spawn_piece(hall_body, Q_PROP_CHIMNEY, Vector3(2.3, 7.3, -4.1), 0.0)
	_spawn_chimney_smoke(hall_body, Vector3(2.3, 10.55, -4.1))

	# Flanking barrels & supply crate beside the Guild Hall front corners
	_spawn_cylinder_obstacle(_decor_root, D_BARREL_SMALL, Vector3(-6.35, 0.0, -6.65), 18.0, Vector3(0.95, 0.95, 0.95), 0.44, 1.05)
	_spawn_box_obstacle(_decor_root, Q_PROP_CRATE, Vector3(2.65, 0.0, -6.75), -14.0, Vector3(0.92, 0.92, 0.92), Vector3(1.0, 1.0, 1.0), Vector3(0.0, 0.5, 0.0))
	_spawn_standing_torch(_decor_root, Vector3(2.15, 0.0, -5.85), Color(1.0, 0.70, 0.28), 2.1, 7.2, 1.9)


# =============================================================================
# 2. THREE ANGLED VILLAGE COTTAGES (WEST HOMESTEAD, SW WEAVER, NE APOTHECARY)
# =============================================================================
func _assemble_village_cottages() -> void:
	# --- A. West Homestead Cottage (NW of plaza, angled +15 deg) ---
	var west_cot: StaticBody3D = StaticBody3D.new()
	west_cot.name = "WestHomesteadCottage"
	west_cot.position = Vector3(-15.5, 0.0, -5.35)
	west_cot.rotation_degrees.y = 15.0
	_buildings_root.add_child(west_cot)

	var w_col: CollisionShape3D = CollisionShape3D.new()
	var w_box: BoxShape3D = BoxShape3D.new()
	w_box.size = Vector3(4.4, 5.2, 6.4)
	w_col.shape = w_box
	w_col.position = Vector3(0.0, 2.6, -3.0)
	west_cot.add_child(w_col)

	_spawn_piece(west_cot, Q_WALL_PLASTER_DOOR_FLAT, Vector3(-1.0, 0.0, 0.0), 0.0)
	_spawn_piece(west_cot, Q_DOORFRAME_FLAT_WOOD, Vector3(-1.0, 0.0, 0.0), 0.0)
	_spawn_piece(west_cot, Q_DOOR_1_FLAT, Vector3(-1.52, 0.0, 0.02), 0.0)

	_spawn_piece(west_cot, Q_WALL_PLASTER_WIN_FLAT, Vector3(1.0, 0.0, 0.0), 0.0)
	_spawn_piece(west_cot, Q_WIN_WIDE_FLAT, Vector3(1.0, 0.0, 0.0), 0.0)
	_spawn_piece(west_cot, Q_SHUTTERS_FLAT_OPEN, Vector3(1.0, 0.0, 0.0), 0.0)

	for zb: float in [-1.0, -3.0, -5.0]:
		_spawn_piece(west_cot, Q_WALL_PLASTER_BASE, Vector3(-2.0, 0.0, zb), -90.0)
		_spawn_piece(west_cot, Q_WALL_PLASTER_BASE, Vector3(2.0, 0.0, zb), 90.0)
	for xb: float in [-1.0, 1.0]:
		_spawn_piece(west_cot, Q_WALL_PLASTER_BASE, Vector3(xb, 0.0, -6.0), 180.0)

	_spawn_piece(west_cot, Q_CORNER_EXT_WOOD, Vector3(-2.0, 0.0, 0.0), 0.0)
	_spawn_piece(west_cot, Q_CORNER_EXT_WOOD, Vector3(2.0, 0.0, 0.0), 90.0)
	_spawn_piece(west_cot, Q_ROOF_TILES_4X6, Vector3(0.0, 3.0, -3.0), 0.0)
	_spawn_piece(west_cot, Q_ROOF_FRONT_BRICK4, Vector3(0.0, 3.0, 0.0), 0.0)
	_spawn_piece(west_cot, Q_ROOF_FRONT_BRICK4, Vector3(0.0, 3.0, -6.0), 180.0)
	_spawn_piece(west_cot, Q_PROP_CHIMNEY2, Vector3(-1.1, 4.0, -3.6), 0.0)
	_spawn_chimney_smoke(west_cot, Vector3(-1.1, 7.05, -3.6))

	# West Homestead firewood stack, crate & fenced front garden patch
	_spawn_box_obstacle(
		_buildings_root,
		R_WOOD_LOG_STACK,
		Vector3(-12.35, 0.0, -4.95),
		-18.0,
		Vector3(0.90, 0.90, 0.90),
		Vector3(1.45, 1.35, 1.28),
		Vector3(0.0, 0.68, 0.0)
	)
	_spawn_box_obstacle(
		_decor_root,
		Q_PROP_CRATE,
		Vector3(-11.45, 0.0, -6.05),
		22.0,
		Vector3(0.88, 0.88, 0.88),
		Vector3(0.95, 0.95, 0.95),
		Vector3(0.0, 0.48, 0.0)
	)
	_spawn_box_obstacle(_decor_root, Q_FENCE_SINGLE, Vector3(-12.85, 0.0, -2.55), 14.0, Vector3.ONE, Vector3(2.05, 0.95, 0.28), Vector3(0.0, 0.48, 0.0))
	_spawn_box_obstacle(_decor_root, Q_FENCE_EXT1, Vector3(-10.85, 0.0, -3.05), 14.0, Vector3.ONE, Vector3(2.05, 0.95, 0.28), Vector3(0.0, 0.48, 0.0))

	# --- B. Southwest Weaver's Cottage (West edge of plaza, angled +66 deg, zero +Z occlusion!) ---
	var sw_cot: StaticBody3D = StaticBody3D.new()
	sw_cot.name = "WestWeaverCottage"
	sw_cot.position = Vector3(-17.8, 0.0, 1.85)
	sw_cot.rotation_degrees.y = 66.0
	_buildings_root.add_child(sw_cot)

	var sw_col: CollisionShape3D = CollisionShape3D.new()
	var sw_box: BoxShape3D = BoxShape3D.new()
	sw_box.size = Vector3(4.4, 5.2, 6.4)
	sw_col.shape = sw_box
	sw_col.position = Vector3(0.0, 2.6, -3.0)
	sw_cot.add_child(sw_col)

	_spawn_piece(sw_cot, Q_WALL_PLASTER_DOOR_FLAT, Vector3(1.0, 0.0, 0.0), 0.0)
	_spawn_piece(sw_cot, Q_DOORFRAME_FLAT_WOOD, Vector3(1.0, 0.0, 0.0), 0.0)
	_spawn_piece(sw_cot, Q_DOOR_1_FLAT, Vector3(0.48, 0.0, 0.02), 0.0)

	_spawn_piece(sw_cot, Q_WALL_PLASTER_WIN_FLAT, Vector3(-1.0, 0.0, 0.0), 0.0)
	_spawn_piece(sw_cot, Q_WIN_WIDE_FLAT, Vector3(-1.0, 0.0, 0.0), 0.0)
	_spawn_piece(sw_cot, Q_SHUTTERS_FLAT_OPEN, Vector3(-1.0, 0.0, 0.0), 0.0)

	for zb_sw: float in [-1.0, -3.0, -5.0]:
		_spawn_piece(sw_cot, Q_WALL_PLASTER_BASE, Vector3(-2.0, 0.0, zb_sw), -90.0)
		_spawn_piece(sw_cot, Q_WALL_PLASTER_BASE, Vector3(2.0, 0.0, zb_sw), 90.0)
	for xb_sw: float in [-1.0, 1.0]:
		_spawn_piece(sw_cot, Q_WALL_PLASTER_BASE, Vector3(xb_sw, 0.0, -6.0), 180.0)

	_spawn_piece(sw_cot, Q_CORNER_EXT_WOOD, Vector3(-2.0, 0.0, 0.0), 0.0)
	_spawn_piece(sw_cot, Q_CORNER_EXT_WOOD, Vector3(2.0, 0.0, 0.0), 90.0)
	_spawn_piece(sw_cot, Q_ROOF_TILES_4X6, Vector3(0.0, 3.0, -3.0), 0.0)
	_spawn_piece(sw_cot, Q_ROOF_FRONT_BRICK4, Vector3(0.0, 3.0, 0.0), 0.0)
	_spawn_piece(sw_cot, Q_ROOF_FRONT_BRICK4, Vector3(0.0, 3.0, -6.0), 180.0)
	_spawn_piece(sw_cot, Q_PROP_VINE1, Vector3(-1.95, 2.25, 0.14), 0.0)

	# Weaver's textile bale, barrel & yard fence
	_spawn_box_obstacle(_decor_root, R_TEXTILES_SMALL, Vector3(-15.5, 0.0, 3.85), -24.0, Vector3(0.95, 0.95, 0.95), Vector3(1.1, 0.85, 0.95), Vector3(0.0, 0.42, 0.0))
	_spawn_cylinder_obstacle(_decor_root, D_BARREL_SMALL, Vector3(-16.1, 0.0, 4.95), 35.0, Vector3(0.95, 0.95, 0.95), 0.45, 1.05)
	_spawn_box_obstacle(_decor_root, Q_FENCE_SINGLE, Vector3(-15.0, 0.0, 5.65), -18.0, Vector3.ONE, Vector3(2.05, 0.95, 0.28), Vector3(0.0, 0.48, 0.0))

	# --- C. Northeast Apothecary Cottage (East-North corner, angled -13 deg) ---
	var ne_cot: StaticBody3D = StaticBody3D.new()
	ne_cot.name = "NorthEastVillageCottage"
	ne_cot.position = Vector3(12.2, 0.0, -6.85)
	ne_cot.rotation_degrees.y = -13.0
	_buildings_root.add_child(ne_cot)

	var e_col: CollisionShape3D = CollisionShape3D.new()
	var e_box: BoxShape3D = BoxShape3D.new()
	e_box.size = Vector3(6.4, 5.2, 4.4)
	e_col.shape = e_box
	e_col.position = Vector3(0.0, 2.6, -2.0)
	ne_cot.add_child(e_col)

	_spawn_piece(ne_cot, Q_WALL_PLASTER_WIN_FLAT, Vector3(-2.0, 0.0, 0.0), 0.0)
	_spawn_piece(ne_cot, Q_WIN_WIDE_FLAT, Vector3(-2.0, 0.0, 0.0), 0.0)
	_spawn_piece(ne_cot, Q_SHUTTERS_FLAT_OPEN, Vector3(-2.0, 0.0, 0.0), 0.0)

	_spawn_piece(ne_cot, Q_WALL_PLASTER_DOOR_FLAT, Vector3(0.0, 0.0, 0.0), 0.0)
	_spawn_piece(ne_cot, Q_DOORFRAME_FLAT_WOOD, Vector3(0.0, 0.0, 0.0), 0.0)
	_spawn_piece(ne_cot, Q_DOOR_1_FLAT, Vector3(-0.52, 0.0, 0.02), 0.0)

	_spawn_piece(ne_cot, Q_WALL_PLASTER_BASE, Vector3(2.0, 0.0, 0.0), 0.0)
	_spawn_piece(ne_cot, Q_PROP_VINE1, Vector3(2.1, 2.3, 0.11), 0.0)

	for zb_e: float in [-1.0, -3.0]:
		_spawn_piece(ne_cot, Q_WALL_PLASTER_BASE, Vector3(-3.0, 0.0, zb_e), -90.0)
		_spawn_piece(ne_cot, Q_WALL_PLASTER_BASE, Vector3(3.0, 0.0, zb_e), 90.0)
	for xb_e: float in [-2.0, 0.0, 2.0]:
		_spawn_piece(ne_cot, Q_WALL_PLASTER_BASE, Vector3(xb_e, 0.0, -4.0), 180.0)

	_spawn_piece(ne_cot, Q_CORNER_EXT_WOOD, Vector3(-3.0, 0.0, 0.0), 0.0)
	_spawn_piece(ne_cot, Q_CORNER_EXT_WOOD, Vector3(3.0, 0.0, 0.0), 90.0)
	_spawn_piece(ne_cot, Q_ROOF_TILES_4X6, Vector3(0.0, 3.0, -2.0), 90.0)
	_spawn_piece(ne_cot, Q_ROOF_FRONT_BRICK4, Vector3(-3.0, 3.0, -2.0), -90.0)
	_spawn_piece(ne_cot, Q_ROOF_FRONT_BRICK4, Vector3(3.0, 3.0, -2.0), 90.0)
	_spawn_piece(ne_cot, Q_PROP_CHIMNEY2, Vector3(1.5, 4.0, -2.8), 0.0)
	_spawn_chimney_smoke(ne_cot, Vector3(1.5, 7.05, -2.8))

	# Small garden fence & woodpile beside NE Cottage
	_spawn_box_obstacle(_decor_root, Q_FENCE_SINGLE, Vector3(16.1, 0.0, -5.6), -12.0, Vector3.ONE, Vector3(2.05, 0.95, 0.28), Vector3(0.0, 0.48, 0.0))
	_spawn_box_obstacle(
		_decor_root,
		R_WOOD_LOG_STACK,
		Vector3(16.3, 0.0, -6.95),
		12.0,
		Vector3(0.84, 0.84, 0.84),
		Vector3(1.38, 1.25, 1.20),
		Vector3(0.0, 0.62, 0.0)
	)


# =============================================================================
# 3. CENTRAL VILLAGE PLAZA: STONE WELL MONUMENT, BENCHES, BARRELS & LANTERN
# =============================================================================
func _assemble_central_plaza() -> void:
	var plaza_center: Vector3 = Vector3(-1.5, 0.0, 0.8)

	# --- Stone Village Well Monument at the heart of the circular plaza ---
	var well_body: StaticBody3D = StaticBody3D.new()
	well_body.name = "VillageWellMonument"
	well_body.position = plaza_center
	_plaza_root.add_child(well_body)

	var well_col: CollisionShape3D = CollisionShape3D.new()
	var well_cyl: CylinderShape3D = CylinderShape3D.new()
	well_cyl.radius = 1.12
	well_cyl.height = 2.45
	well_col.shape = well_cyl
	well_col.position = Vector3(0.0, 1.22, 0.0)
	well_body.add_child(well_col)

	# Raised circular cobblestone apron base
	var plinth_mesh: MeshInstance3D = MeshInstance3D.new()
	plinth_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plinth_cyl: CylinderMesh = CylinderMesh.new()
	plinth_cyl.top_radius = 1.48
	plinth_cyl.bottom_radius = 1.56
	plinth_cyl.height = 0.08
	plinth_cyl.radial_segments = 16
	var plinth_mat: StandardMaterial3D = StandardMaterial3D.new()
	plinth_mat.albedo_color = Color(0.45, 0.44, 0.41, 1.0)
	plinth_mat.roughness = 0.92
	plinth_cyl.material = plinth_mat
	plinth_mesh.mesh = plinth_cyl
	plinth_mesh.position = Vector3(0.0, 0.04, 0.0)
	well_body.add_child(plinth_mesh)

	# Circular ring of 10 stone masonry bricks stacked 2 courses high
	for course: int in range(2):
		var course_y: float = 0.06 + float(course) * 0.28
		var angle_offset: float = 0.0 if course == 0 else (TAU / 20.0)
		for idx: int in range(10):
			var ang: float = angle_offset + TAU * float(idx) / 10.0
			var bx: float = cos(ang) * 0.88
			var bz: float = sin(ang) * 0.88
			var brick: Node3D = R_STONE_BRICK.instantiate() as Node3D
			brick.position = Vector3(bx, course_y, bz)
			brick.rotation_degrees.y = rad_to_deg(-ang)
			brick.scale = Vector3(1.12, 1.02, 1.15)
			well_body.add_child(brick)

	# Cool reflective well water disc inside the masonry ring
	var water_mesh: MeshInstance3D = MeshInstance3D.new()
	water_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var water_cyl: CylinderMesh = CylinderMesh.new()
	water_cyl.top_radius = 0.78
	water_cyl.bottom_radius = 0.78
	water_cyl.height = 0.08
	water_cyl.radial_segments = 16
	var water_mat: StandardMaterial3D = StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.11, 0.28, 0.36, 1.0)
	water_mat.roughness = 0.16
	water_mat.metallic = 0.12
	water_mat.metallic_specular = 0.75
	water_cyl.material = water_mat
	water_mesh.mesh = water_cyl
	water_mesh.position = Vector3(0.0, 0.36, 0.0)
	well_body.add_child(water_mesh)

	# Twin timber support posts & pitched wooden well roof hood
	_spawn_piece(well_body, Q_CORNER_EXT_WOOD, Vector3(-0.96, 0.05, 0.0), 0.0, Vector3(0.88, 0.64, 0.88))
	_spawn_piece(well_body, Q_CORNER_EXT_WOOD, Vector3(0.96, 0.05, 0.0), 0.0, Vector3(0.88, 0.64, 0.88))
	_spawn_piece(well_body, Q_ROOF_WOOD_2X1_CENTER, Vector3(0.0, 1.88, -0.56), 0.0, Vector3(1.06, 0.84, 0.76))
	_spawn_piece(well_body, Q_ROOF_WOOD_2X1_CENTER, Vector3(0.0, 1.88, 0.56), 180.0, Vector3(1.06, 0.84, 0.76))

	# Small warm hanging lantern light tucked underneath the well roof
	var well_light: OmniLight3D = OmniLight3D.new()
	well_light.light_color = Color(1.0, 0.76, 0.36)
	well_light.light_energy = 1.85
	well_light.omni_range = 6.8
	well_light.omni_attenuation = 1.45
	well_light.position = Vector3(0.0, 1.62, 0.25)
	well_body.add_child(well_light)
	_register_flicker_light(well_light, 1.85, 6.8, 1.1, 5.2, 0.20)

	# --- Gathering Props Around the Outer Plaza Rim (wide 3.5m+ lanes clear!) ---
	_spawn_box_obstacle(
		_plaza_root,
		R_WOOD_LOG_A,
		Vector3(-4.2, 0.24, 0.95),
		14.0,
		Vector3(1.0, 1.0, 1.18),
		Vector3(0.68, 0.62, 1.50),
		Vector3(0.0, 0.05, 0.0)
	)
	_spawn_cylinder_obstacle(_plaza_root, D_BARREL_SMALL, Vector3(-3.95, 0.0, -0.35), 24.0, Vector3(0.92, 0.92, 0.92), 0.42, 1.05)

	_spawn_box_obstacle(
		_plaza_root,
		R_WOOD_LOG_A,
		Vector3(1.15, 0.24, 2.35),
		-52.0,
		Vector3(1.0, 1.0, 1.18),
		Vector3(0.68, 0.62, 1.50),
		Vector3(0.0, 0.05, 0.0)
	)
	_spawn_standing_torch(_plaza_root, Vector3(0.55, 0.0, -0.85), Color(1.0, 0.72, 0.28), 2.25, 7.6, 2.4)


# =============================================================================
# 4. MERCHANT MARKET KIOSK & SUPPLY WAGON (EAST-NORTH: X = +7.35, Z = -3.55)
# =============================================================================
func _assemble_merchant_stall_and_wagon() -> void:
	var stall_body: StaticBody3D = StaticBody3D.new()
	stall_body.name = "MerchantMarketStall"
	stall_body.position = Vector3(7.35, 0.0, -3.55)
	stall_body.rotation_degrees.y = -16.0
	_merchant_root.add_child(stall_body)

	var stall_col: CollisionShape3D = CollisionShape3D.new()
	var stall_box: BoxShape3D = BoxShape3D.new()
	stall_box.size = Vector3(6.2, 3.6, 2.2)
	stall_col.shape = stall_box
	stall_col.position = Vector3(0.0, 1.8, 0.65)
	stall_body.add_child(stall_col)

	var post_xs: Array[float] = [-2.85, 0.0, 2.85]
	for px: float in post_xs:
		_spawn_piece(stall_body, Q_CORNER_EXT_WOOD, Vector3(px, 0.0, -0.15), 0.0, Vector3(1.05, 0.96, 1.05))
		_spawn_piece(stall_body, Q_PROP_SUPPORT, Vector3(px, 0.02, -0.10), 0.0, Vector3(1.0, 0.94, 0.88))
	_spawn_piece(stall_body, Q_CORNER_EXT_WOOD, Vector3(-2.85, 0.0, 1.38), 0.0, Vector3(0.95, 0.88, 0.95))
	_spawn_piece(stall_body, Q_CORNER_EXT_WOOD, Vector3(2.85, 0.0, 1.38), 0.0, Vector3(0.95, 0.88, 0.95))

	_spawn_piece(stall_body, Q_ROOF_WOOD_2X1_L, Vector3(-2.0, 2.62, -0.12), 0.0)
	_spawn_piece(stall_body, Q_ROOF_WOOD_2X1_CENTER, Vector3(0.0, 2.62, -0.12), 0.0)
	_spawn_piece(stall_body, Q_ROOF_WOOD_2X1_R, Vector3(2.0, 2.62, -0.12), 0.0)

	_spawn_piece(stall_body, D_BANNER_PATTERNB_RED, Vector3(-2.85, -0.35, 1.05), 0.0, Vector3(0.58, 0.58, 0.58))
	var stall_light: OmniLight3D = OmniLight3D.new()
	stall_light.light_color = Color(1.0, 0.72, 0.30)
	stall_light.light_energy = 2.15
	stall_light.omni_range = 6.8
	stall_light.omni_attenuation = 1.45
	stall_light.position = Vector3(0.0, 2.35, 0.95)
	stall_body.add_child(stall_light)
	_register_flicker_light(stall_light, 2.15, 6.8, 1.7, 5.4, 0.22)

	_spawn_piece(stall_body, D_TABLE_LONG_CLOTH, Vector3(-0.35, 0.0, 0.92), 90.0, Vector3(0.85, 0.88, 0.92))
	_spawn_piece(stall_body, Q_PROP_CRATE, Vector3(2.15, 0.0, 0.80), 14.0, Vector3(0.92, 0.92, 0.92))
	_spawn_piece(stall_body, Q_PROP_CRATE, Vector3(-2.35, 0.0, 0.72), -18.0, Vector3(0.86, 0.86, 0.86))
	_spawn_piece(stall_body, D_BARREL_LARGE_DEC, Vector3(-2.45, 0.0, 1.65), 25.0, Vector3(0.82, 0.82, 0.82))

	_spawn_piece(stall_body, R_TEXTILES_LARGE_COLOR, Vector3(-1.25, 0.88, 0.88), 10.0, Vector3(0.76, 0.76, 0.76))
	_spawn_piece(stall_body, R_IRON_BARS_MED, Vector3(-0.20, 0.88, 0.96), -8.0, Vector3(0.78, 0.78, 0.78))
	_spawn_piece(stall_body, R_GOLD_BARS, Vector3(0.65, 0.88, 0.92), 18.0, Vector3(0.85, 0.85, 0.85))
	_spawn_piece(stall_body, R_COPPER_BARS_SMALL, Vector3(2.15, 0.98, 0.82), -22.0, Vector3(0.82, 0.82, 0.82))
	_spawn_piece(stall_body, R_SILVER_BARS_SMALL, Vector3(-2.35, 0.92, 0.72), 15.0, Vector3(0.80, 0.80, 0.80))
	_spawn_piece(stall_body, R_WOOD_PLANKS_MED, Vector3(1.55, 0.0, 1.68), 8.0, Vector3(0.72, 0.72, 0.72))

	# Merchant Supply Wagon parked naturally near the market road
	var wagon_body: StaticBody3D = StaticBody3D.new()
	wagon_body.name = "MerchantSupplyWagon"
	wagon_body.position = Vector3(12.3, 0.0, -2.35)
	wagon_body.rotation_degrees.y = -34.0
	_merchant_root.add_child(wagon_body)

	var wag_col: CollisionShape3D = CollisionShape3D.new()
	var wag_box: BoxShape3D = BoxShape3D.new()
	wag_box.size = Vector3(2.05, 1.75, 3.85)
	wag_col.shape = wag_box
	wag_col.position = Vector3(0.0, 0.88, -1.10)
	wagon_body.add_child(wag_col)

	_spawn_piece(wagon_body, Q_PROP_WAGON, Vector3.ZERO, 0.0)
	_spawn_piece(wagon_body, R_TEXTILES_SMALL, Vector3(-0.22, 0.82, -0.75), 12.0, Vector3(0.82, 0.82, 0.82))
	_spawn_piece(wagon_body, R_TEXTILES_A, Vector3(0.28, 0.84, -1.45), -35.0, Vector3(0.85, 0.85, 0.85))


# =============================================================================
# 5. OPEN TIMBER-AND-STONE EAST FOREST BORDER GATE (NO DUNGEON WALLS / BARS!)
#    3.7m wide completely clear center gap straddling Z = +0.85 at X = +20.4
# =============================================================================
func _assemble_east_forest_border_gate() -> void:
	# North & South Stone-and-Timber Gate Posts (center gap Z in [-1.0, +2.7] is 100% open!)
	_spawn_gate_post(Vector3(20.4, 0.0, -1.55), 0.0)
	_spawn_gate_post(Vector3(20.4, 0.0, 3.25), 180.0)

	# High Overhead Arch Crossbeam & Weather Hood spanning cleanly over the road (Y >= 3.70m)
	var lintel_root: Node3D = Node3D.new()
	lintel_root.name = "ForestGateOverheadArch"
	lintel_root.position = Vector3(20.4, 0.0, 0.85)
	_gate_root.add_child(lintel_root)

	# Heavy horizontal timber beam spanning between both posts
	_spawn_piece(lintel_root, R_WOOD_LOG_A, Vector3(0.0, 3.98, 0.0), 0.0, Vector3(0.82, 0.78, 4.45))

	# Small pitched wooden shingle hood crowning the border gate arch
	_spawn_piece(lintel_root, Q_ROOF_WOOD_2X1_L, Vector3(-0.35, 4.12, -1.40), 90.0, Vector3(0.96, 0.65, 0.72))
	_spawn_piece(lintel_root, Q_ROOF_WOOD_2X1_CENTER, Vector3(-0.35, 4.12, 0.0), 90.0, Vector3(0.96, 0.65, 0.72))
	_spawn_piece(lintel_root, Q_ROOF_WOOD_2X1_R, Vector3(-0.35, 4.12, 1.40), 90.0, Vector3(0.96, 0.65, 0.72))

	# Inward-facing curved timber brackets supporting the lintel overhead
	_spawn_piece(_gate_root, Q_PROP_SUPPORT, Vector3(20.4, 1.08, -1.42), 0.0, Vector3(1.25, 0.95, 0.95))
	_spawn_piece(_gate_root, Q_PROP_SUPPORT, Vector3(20.4, 1.08, 3.12), 180.0, Vector3(1.25, 0.95, 0.95))

	# 2 Lit Sentinel Torches flanking the open gateway
	_spawn_standing_torch(_gate_root, Vector3(19.62, 0.0, -1.22), Color(1.0, 0.68, 0.24), 2.55, 8.5, 0.4)
	_spawn_standing_torch(_gate_root, Vector3(19.62, 0.0, 2.92), Color(1.0, 0.68, 0.24), 2.55, 8.5, 3.1)

	# Wooden directional signpost pointing East into Forest Outskirts
	_spawn_wooden_signpost(Vector3(18.75, 0.0, -1.48))

	# Low rustic wooden perimeter fences flanking North & South of the gate posts (open rural feel)
	var north_fences: Array[float] = [-2.75, -4.80, -6.85]
	for nf_z: float in north_fences:
		_spawn_box_obstacle(_gate_root, Q_FENCE_SINGLE, Vector3(20.55, 0.0, nf_z), 90.0, Vector3.ONE, Vector3(2.05, 0.95, 0.28), Vector3(0.0, 0.48, 0.0))
	var south_fences: Array[float] = [4.45, 6.50]
	for sf_z: float in south_fences:
		_spawn_box_obstacle(_gate_root, Q_FENCE_EXT1, Vector3(20.55, 0.0, sf_z), 90.0, Vector3.ONE, Vector3(2.05, 0.95, 0.28), Vector3(0.0, 0.48, 0.0))

	# Low shrubbery grounding the gate posts (strictly clear of the central road!)
	_spawn_piece(_gate_root, F_BUSH_2_A, Vector3(21.1, 0.0, -2.55), 32.0, Vector3(0.92, 0.86, 0.92))
	_spawn_piece(_gate_root, F_BUSH_1_A, Vector3(21.2, 0.0, 4.15), -28.0, Vector3(0.86, 0.82, 0.86))

	# Lush KayKit forest trees visible straight through the open East Gate along the continuing dirt road!
	var beyond_gate_trees: Array[Dictionary] = [
		{"scene": F_TREE_3_A, "pos": Vector3(22.6, 0.0, -3.1), "rot": 24.0, "sc": 1.06},
		{"scene": F_TREE_1_A, "pos": Vector3(23.1, 0.0, 4.25), "rot": -55.0, "sc": 1.00},
		{"scene": F_TREE_4_A, "pos": Vector3(25.8, 0.0, -2.45), "rot": 88.0, "sc": 1.18},
		{"scene": F_TREE_2_A, "pos": Vector3(26.4, 0.0, 3.85), "rot": 140.0, "sc": 1.12},
		{"scene": F_TREE_4_B, "pos": Vector3(29.2, 0.0, -1.85), "rot": 35.0, "sc": 1.24},
		{"scene": F_TREE_1_C, "pos": Vector3(29.8, 0.0, 3.55), "rot": -110.0, "sc": 1.14},
		{"scene": F_TREE_4_A, "pos": Vector3(33.2, 0.0, -0.35), "rot": 190.0, "sc": 1.28},
		{"scene": F_TREE_4_B, "pos": Vector3(33.8, 0.0, 2.35), "rot": 62.0, "sc": 1.22},
		{"scene": F_TREE_3_A, "pos": Vector3(27.5, 0.0, -6.2), "rot": 12.0, "sc": 1.16},
		{"scene": F_TREE_2_A, "pos": Vector3(27.8, 0.0, 7.2), "rot": -42.0, "sc": 1.08},
	]
	for tree_spec: Dictionary in beyond_gate_trees:
		var tsc: float = float(tree_spec["sc"])
		_spawn_piece(
			_backdrop_root,
			tree_spec["scene"] as PackedScene,
			tree_spec["pos"] as Vector3,
			float(tree_spec["rot"]),
			Vector3(tsc, tsc, tsc)
		)


func _spawn_gate_post(pos: Vector3, rot_y_deg: float) -> void:
	var post_body: StaticBody3D = StaticBody3D.new()
	post_body.name = "ForestGatePost"
	post_body.position = pos
	post_body.rotation_degrees.y = rot_y_deg
	_gate_root.add_child(post_body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(1.15, 4.2, 1.15)
	col.shape = box
	col.position = Vector3(0.0, 2.1, 0.0)
	post_body.add_child(col)

	# Carved stone plinth + masonry stones + tall dark-wood post
	_spawn_piece(post_body, D_COLUMN, Vector3(0.0, 0.0, 0.0), 0.0, Vector3(1.35, 1.05, 1.35))
	_spawn_piece(post_body, R_STONE_BRICKS_SMALL, Vector3(-0.35, 0.0, 0.35), 22.0, Vector3(0.85, 0.85, 0.85))
	_spawn_piece(post_body, Q_CORNER_WIDE_WOOD, Vector3(0.0, 1.15, 0.0), 0.0, Vector3(1.65, 1.02, 1.65))


func _spawn_wooden_signpost(pos: Vector3) -> void:
	var sign_body: StaticBody3D = StaticBody3D.new()
	sign_body.name = "EastForestSignpost"
	sign_body.position = pos
	_gate_root.add_child(sign_body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var cyl: CylinderShape3D = CylinderShape3D.new()
	cyl.radius = 0.25
	cyl.height = 1.9
	col.shape = cyl
	col.position = Vector3(0.0, 0.95, 0.0)
	sign_body.add_child(col)

	_spawn_piece(sign_body, Q_CORNER_EXT_WOOD, Vector3(0.0, 0.0, 0.0), 0.0, Vector3(0.75, 0.58, 0.75))
	_spawn_piece(sign_body, R_WOOD_PLANK_B, Vector3(0.32, 1.44, 0.08), 82.0, Vector3(1.15, 1.45, 0.92))


# =============================================================================
# 6. PASSIVE IDLE VILLAGERS / ADVENTURERS (NO OVERLAPPING PROMPTS)
# =============================================================================
func _populate_passive_villagers() -> void:
	_spawn_passive_character(
		"VillagerScholar",
		C_MAGE_MODEL,
		Vector3(-3.35, 0.0, 1.85),
		115.0,
		&"Idle_A",
		0.45,
		"",
		P_SPELLBOOK_OPEN.resource_path
	)
	_spawn_passive_character(
		"VillagerWoodsman",
		C_BARBARIAN_MODEL,
		Vector3(-12.4, 0.0, -3.15),
		32.0,
		&"Idle_B",
		1.15,
		P_AXE_1H.resource_path,
		""
	)


func _spawn_passive_character(
	node_name: String,
	model_scene: PackedScene,
	pos: Vector3,
	rot_y_deg: float,
	idle_anim: StringName,
	seek_offset: float,
	right_prop_path: String,
	left_prop_path: String
) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.rotation_degrees.y = rot_y_deg
	_npcs_root.add_child(body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var cyl: CylinderShape3D = CylinderShape3D.new()
	cyl.radius = 0.44
	cyl.height = 1.75
	col.shape = cyl
	col.position = Vector3(0.0, 0.875, 0.0)
	body.add_child(col)

	var model_inst: Node3D = model_scene.instantiate() as Node3D
	model_inst.rotation_degrees.y = 180.0
	body.add_child(model_inst)

	var ap: AnimationPlayer = KayKitRigHelper.setup_rig_medium_animations(model_inst)
	if ap != null:
		if ap.has_animation(idle_anim):
			ap.play(idle_anim)
			ap.seek(seek_offset, true)
		elif ap.has_animation(&"Idle_A"):
			ap.play(&"Idle_A")
			ap.seek(seek_offset, true)

	var skel: Skeleton3D = KayKitRigHelper.find_skeleton(model_inst)
	if skel != null:
		_attach_prop_to_bone(skel, "handslot.r", right_prop_path)
		_attach_prop_to_bone(skel, "handslot.l", left_prop_path)

	return body


func _attach_prop_to_bone(skel: Skeleton3D, bone_title: String, prop_path: String) -> void:
	if prop_path.is_empty() or not ResourceLoader.exists(prop_path):
		return
	if skel.find_bone(bone_title) < 0:
		return
	var prop_scene: PackedScene = load(prop_path) as PackedScene
	if prop_scene == null:
		return
	var attach: BoneAttachment3D = BoneAttachment3D.new()
	attach.bone_name = bone_title
	skel.add_child(attach)
	var prop_inst: Node3D = prop_scene.instantiate() as Node3D
	attach.add_child(prop_inst)


# =============================================================================
# 7. LOW WOODEN FENCES (+Z < 0.85m) & RADIAL PLAZA STEPPING FLAGSTONES
# =============================================================================
func _populate_village_fences_and_stepping_stones() -> void:
	# Low Quaternius Wooden Fence segments along the South rim (Z = +9.15, height ~0.81m -> zero camera occlusion!)
	var fence_segments: Array[Dictionary] = [
		{"scene": Q_FENCE_SINGLE, "pos": Vector3(-16.5, 0.0, 9.15), "rot": 2.0},
		{"scene": Q_FENCE_EXT1, "pos": Vector3(-14.45, 0.0, 9.18), "rot": 0.0},
		{"scene": Q_FENCE_EXT2, "pos": Vector3(-12.40, 0.0, 9.18), "rot": -2.0},
		{"scene": Q_FENCE_SINGLE, "pos": Vector3(-6.2, 0.0, 9.18), "rot": 1.0},
		{"scene": Q_FENCE_EXT1, "pos": Vector3(-4.15, 0.0, 9.20), "rot": 0.0},
		{"scene": Q_FENCE_SINGLE, "pos": Vector3(2.8, 0.0, 9.18), "rot": -1.0},
		{"scene": Q_FENCE_EXT1, "pos": Vector3(4.85, 0.0, 9.16), "rot": 0.0},
		{"scene": Q_FENCE_EXT2, "pos": Vector3(6.90, 0.0, 9.15), "rot": 2.0},
		{"scene": Q_FENCE_SINGLE, "pos": Vector3(13.5, 0.0, 9.12), "rot": 0.0},
		{"scene": Q_FENCE_EXT1, "pos": Vector3(15.55, 0.0, 9.12), "rot": -2.0},
	]
	for fseg: Dictionary in fence_segments:
		_spawn_box_obstacle(
			_decor_root,
			fseg["scene"] as PackedScene,
			fseg["pos"] as Vector3,
			float(fseg["rot"]),
			Vector3.ONE,
			Vector3(2.05, 1.05, 0.30),
			Vector3(0.0, 0.52, 0.0)
		)

	var stone_mat_warm: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat_warm.albedo_color = Color(0.53, 0.50, 0.45, 1.0)
	stone_mat_warm.roughness = 0.91
	stone_mat_warm.metallic_specular = 0.14

	var stone_mat_slate: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat_slate.albedo_color = Color(0.44, 0.46, 0.46, 1.0)
	stone_mat_slate.roughness = 0.93
	stone_mat_slate.metallic_specular = 0.12

	# Radial stone ring framing the central well monument at (-1.5, 0.8)
	var plaza_center: Vector3 = Vector3(-1.5, 0.0, 0.8)
	for r_idx: int in range(10):
		var ang: float = TAU * float(r_idx) / 10.0
		var slab: MeshInstance3D = MeshInstance3D.new()
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cyl_mesh: CylinderMesh = CylinderMesh.new()
		cyl_mesh.top_radius = 0.92
		cyl_mesh.bottom_radius = 1.0
		cyl_mesh.height = 0.032
		cyl_mesh.radial_segments = 7
		cyl_mesh.rings = 1
		cyl_mesh.material = stone_mat_slate if (r_idx % 2 == 0) else stone_mat_warm
		slab.mesh = cyl_mesh
		slab.position = plaza_center + Vector3(cos(ang) * 2.15, 0.012, sin(ang) * 2.15)
		slab.rotation_degrees.y = rad_to_deg(-ang)
		slab.scale = Vector3(0.58, 1.0, 0.42)
		_foreground_root.add_child(slab)

	# Stepping flagstones connecting the central plaza to all 4 branching paths
	var flagstones: Array[Dictionary] = [
		# North branch -> Guild Hall doorway (-2.95, -6.30)
		{"pos": Vector3(-2.15, 0.012, -2.1), "rx": 0.60, "rz": 0.44, "rot": 6.0, "cool": false},
		{"pos": Vector3(-2.55, 0.011, -3.55), "rx": 0.56, "rz": 0.42, "rot": -10.0, "cool": true},
		{"pos": Vector3(-2.85, 0.012, -5.05), "rx": 0.62, "rz": 0.46, "rot": 4.0, "cool": false},
		# East-North branch -> Merchant Market Kiosk (+7.0, -1.65)
		{"pos": Vector3(2.35, 0.012, -0.25), "rx": 0.54, "rz": 0.40, "rot": -14.0, "cool": true},
		{"pos": Vector3(4.25, 0.011, -0.95), "rx": 0.58, "rz": 0.42, "rot": 12.0, "cool": false},
		{"pos": Vector3(6.05, 0.012, -1.55), "rx": 0.56, "rz": 0.42, "rot": -8.0, "cool": true},
		# West branch -> Cottages
		{"pos": Vector3(-5.8, 0.012, 0.45), "rx": 0.54, "rz": 0.40, "rot": 10.0, "cool": false},
		{"pos": Vector3(-8.4, 0.011, -0.15), "rx": 0.52, "rz": 0.38, "rot": -18.0, "cool": true},
		{"pos": Vector3(-11.2, 0.012, -0.65), "rx": 0.56, "rz": 0.42, "rot": 8.0, "cool": false},
		{"pos": Vector3(-13.8, 0.011, -2.55), "rx": 0.50, "rz": 0.36, "rot": 22.0, "cool": true},
		# East forest road -> Straight through the open East Border Gate (+20.4, +0.85)
		{"pos": Vector3(3.6, 0.012, 0.85), "rx": 0.54, "rz": 0.40, "rot": -6.0, "cool": true},
		{"pos": Vector3(7.4, 0.011, 0.80), "rx": 0.56, "rz": 0.42, "rot": 9.0, "cool": false},
		{"pos": Vector3(11.4, 0.012, 0.75), "rx": 0.54, "rz": 0.40, "rot": -14.0, "cool": true},
		{"pos": Vector3(15.2, 0.011, 0.80), "rx": 0.58, "rz": 0.42, "rot": 6.0, "cool": false},
		{"pos": Vector3(18.6, 0.012, 0.84), "rx": 0.60, "rz": 0.44, "rot": -5.0, "cool": true},
		{"pos": Vector3(21.4, 0.011, 0.86), "rx": 0.54, "rz": 0.40, "rot": 11.0, "cool": false},
	]
	for spec: Dictionary in flagstones:
		var fslab: MeshInstance3D = MeshInstance3D.new()
		fslab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fcyl: CylinderMesh = CylinderMesh.new()
		fcyl.top_radius = 0.92
		fcyl.bottom_radius = 1.0
		fcyl.height = 0.032
		fcyl.radial_segments = 7
		fcyl.rings = 1
		fcyl.material = stone_mat_slate if bool(spec["cool"]) else stone_mat_warm
		fslab.mesh = fcyl
		fslab.position = spec["pos"] as Vector3
		fslab.rotation_degrees.y = float(spec["rot"])
		fslab.scale = Vector3(float(spec["rx"]), 1.0, float(spec["rz"]))
		_foreground_root.add_child(fslab)


# =============================================================================
# 8. 2.5D WOODLAND BACKDROP (-Z / FAR SIDES) & LOW FOREGROUND ACCENTS (+Z)
# =============================================================================
func _populate_backdrop_and_foreground() -> void:
	var backdrop_trees: Array[Dictionary] = [
		{"scene": F_TREE_4_A, "pos": Vector3(-23.2, 0.0, -11.5), "rot": 24.0, "sc": 1.14},
		{"scene": F_TREE_1_A, "pos": Vector3(-19.8, 0.0, -14.2), "rot": 78.0, "sc": 1.10},
		{"scene": F_TREE_4_B, "pos": Vector3(-13.8, 0.0, -14.6), "rot": 140.0, "sc": 1.24},
		{"scene": F_TREE_2_A, "pos": Vector3(-8.4, 0.0, -15.4), "rot": 35.0, "sc": 1.18},
		{"scene": F_TREE_4_A, "pos": Vector3(-1.8, 0.0, -16.2), "rot": 195.0, "sc": 1.20},
		{"scene": F_TREE_1_C, "pos": Vector3(3.6, 0.0, -13.8), "rot": 62.0, "sc": 1.10},
		{"scene": F_TREE_4_B, "pos": Vector3(8.2, 0.0, -14.4), "rot": 115.0, "sc": 1.20},
		{"scene": F_TREE_3_A, "pos": Vector3(14.5, 0.0, -13.6), "rot": 22.0, "sc": 1.12},
		{"scene": F_TREE_4_A, "pos": Vector3(19.6, 0.0, -12.2), "rot": 88.0, "sc": 1.16},
		{"scene": F_TREE_4_B, "pos": Vector3(23.8, 0.0, -8.8), "rot": -40.0, "sc": 1.20},
		{"scene": F_TREE_4_A, "pos": Vector3(-24.2, 0.0, -5.6), "rot": 48.0, "sc": 1.14},
		{"scene": F_TREE_1_A, "pos": Vector3(-24.5, 0.0, 2.2), "rot": 122.0, "sc": 1.06},
		{"scene": F_TREE_2_A, "pos": Vector3(-23.2, 0.0, 6.4), "rot": 15.0, "sc": 1.02},
	]
	for bt: Dictionary in backdrop_trees:
		var sc: float = float(bt["sc"])
		_spawn_piece(_backdrop_root, bt["scene"] as PackedScene, bt["pos"] as Vector3, float(bt["rot"]), Vector3(sc, sc, sc))

	# Low Foreground Shrubs, Grass & Stones along the South Fence (+Z in [9.3, 10.4])
	var fg_clusters: Array[Vector3] = [
		Vector3(-17.8, 0.0, 9.65),
		Vector3(-11.4, 0.0, 9.55),
		Vector3(-5.2, 0.0, 9.60),
		Vector3(0.4, 0.0, 9.85),
		Vector3(8.2, 0.0, 9.55),
		Vector3(13.2, 0.0, 9.50),
		Vector3(18.2, 0.0, 9.45),
	]
	for idx: int in range(fg_clusters.size()):
		var cpos: Vector3 = fg_clusters[idx]
		var bush_scene: PackedScene = F_BUSH_4_A if (idx % 2 == 0) else F_BUSH_1_A
		_spawn_piece(_foreground_root, bush_scene, cpos, float(idx * 43), Vector3(0.76, 0.72, 0.76))
		_spawn_piece(_foreground_root, F_GRASS_1_A, cpos + Vector3(0.42, 0.0, 0.18), float(idx * 67), Vector3(0.84, 0.80, 0.84))
		_spawn_piece(_foreground_root, F_GRASS_1_C, cpos + Vector3(-0.38, 0.0, 0.24), float(idx * 29), Vector3(0.78, 0.76, 0.78))
		if idx % 2 == 1:
			_spawn_piece(_foreground_root, F_ROCK_1_A, cpos + Vector3(0.55, 0.0, -0.10), float(idx * 51), Vector3(0.74, 0.68, 0.74))


func _populate_atmosphere_particles() -> void:
	if _atmosphere_root == null:
		return

	var motes: GPUParticles3D = GPUParticles3D.new()
	motes.name = "VillageSunMotes"
	motes.amount = 72
	motes.lifetime = 6.2
	motes.preprocess = 3.5
	motes.visibility_aabb = AABB(Vector3(-28.0, -1.0, -14.0), Vector3(56.0, 10.0, 28.0))
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.position = Vector3(0.0, 2.4, 0.0)
	motes.add_to_group("combat_vfx")

	var mote_pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	mote_pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mote_pm.emission_box_extents = Vector3(23.0, 2.0, 9.6)
	mote_pm.direction = Vector3(0.50, 0.20, -0.15)
	mote_pm.spread = 45.0
	mote_pm.gravity = Vector3(0.04, 0.03, -0.02)
	mote_pm.initial_velocity_min = 0.12
	mote_pm.initial_velocity_max = 0.36
	mote_pm.turbulence_enabled = true
	mote_pm.turbulence_noise_strength = 0.34
	mote_pm.turbulence_noise_scale = 3.4
	mote_pm.scale_min = 0.65
	mote_pm.scale_max = 1.30

	var mote_grad: Gradient = Gradient.new()
	mote_grad.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	mote_grad.colors = PackedColorArray([
		Color(1.0, 0.92, 0.62, 0.0),
		Color(1.0, 0.90, 0.56, 0.82),
		Color(1.0, 0.84, 0.46, 0.68),
		Color(1.0, 0.78, 0.38, 0.0),
	])
	var mote_grad_tex: GradientTexture1D = GradientTexture1D.new()
	mote_grad_tex.gradient = mote_grad
	mote_pm.color_ramp = mote_grad_tex
	motes.process_material = mote_pm

	var bokeh_grad: Gradient = Gradient.new()
	bokeh_grad.offsets = PackedFloat32Array([0.0, 0.30, 0.62, 0.85, 1.0])
	bokeh_grad.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 0.95, 0.82, 0.48),
		Color(0.45, 0.40, 0.26, 0.08),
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
	mote_mat.albedo_color = Color(1.35, 1.16, 0.66, 1.0)

	var mote_quad: QuadMesh = QuadMesh.new()
	mote_quad.size = Vector2(0.12, 0.12)
	mote_quad.material = mote_mat
	motes.draw_pass_1 = mote_quad
	_atmosphere_root.add_child(motes)


# =============================================================================
# ARCHITECTURAL PIECE, COLLIDER, TORCH & CHIMNEY HELPERS
# =============================================================================
func _spawn_piece(
	parent: Node3D,
	scene: PackedScene,
	pos: Vector3,
	rot_y_deg: float = 0.0,
	scale_vec: Vector3 = Vector3.ONE
) -> Node3D:
	var inst: Node3D = scene.instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	inst.scale = scale_vec
	parent.add_child(inst)
	return inst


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


func _spawn_mounted_wall_torch(parent: Node3D, pos: Vector3, phase: float) -> void:
	var root_node: Node3D = Node3D.new()
	root_node.position = pos
	parent.add_child(root_node)

	var t_inst: Node3D = D_TORCH_MOUNTED.instantiate() as Node3D
	root_node.add_child(t_inst)

	var flame_tip: MeshInstance3D = MeshInstance3D.new()
	flame_tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f_sphere: SphereMesh = SphereMesh.new()
	f_sphere.radius = 0.095
	f_sphere.height = 0.19
	var f_mat: StandardMaterial3D = StandardMaterial3D.new()
	f_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	f_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	f_mat.albedo_color = Color(2.35, 1.35, 0.36, 0.88)
	f_sphere.material = f_mat
	flame_tip.mesh = f_sphere
	flame_tip.position = Vector3(0.0, 0.56, 0.42)
	flame_tip.add_to_group("combat_vfx")
	root_node.add_child(flame_tip)

	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = Color(1.0, 0.68, 0.25)
	light.light_energy = 2.15
	light.omni_range = 6.8
	light.omni_attenuation = 1.45
	light.position = Vector3(0.0, 0.68, 0.55)
	root_node.add_child(light)
	_register_flicker_light(light, 2.15, 6.8, phase, 7.4, 0.30)


func _spawn_standing_torch(
	parent: Node3D,
	pos: Vector3,
	light_col: Color,
	energy: float,
	light_range: float,
	phase: float
) -> void:
	var root_node: Node3D = Node3D.new()
	root_node.position = pos
	parent.add_child(root_node)

	var torch_inst: Node3D = D_TORCH_LIT.instantiate() as Node3D
	torch_inst.scale = Vector3(1.15, 1.15, 1.15)
	root_node.add_child(torch_inst)

	var flame_tip: MeshInstance3D = MeshInstance3D.new()
	flame_tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var f_sphere: SphereMesh = SphereMesh.new()
	f_sphere.radius = 0.11
	f_sphere.height = 0.22
	var f_mat: StandardMaterial3D = StandardMaterial3D.new()
	f_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	f_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	f_mat.albedo_color = Color(2.35, 1.32, 0.36, 0.85)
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
	_register_flicker_light(light, energy, light_range, phase, 7.6, 0.32)


func _spawn_chimney_smoke(parent: Node3D, pos: Vector3) -> void:
	var smoke: CPUParticles3D = CPUParticles3D.new()
	smoke.amount = 14
	smoke.lifetime = 2.6
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 0.16
	smoke.direction = Vector3(0.35, 1.0, 0.10)
	smoke.spread = 18.0
	smoke.gravity = Vector3(0.18, 0.45, 0.04)
	smoke.initial_velocity_min = 0.28
	smoke.initial_velocity_max = 0.55
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 1.7
	smoke.position = pos
	smoke.add_to_group("combat_vfx")

	var smesh: SphereMesh = SphereMesh.new()
	smesh.radius = 0.18
	smesh.height = 0.32
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smesh.material = smat
	smoke.mesh = smesh

	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(0.92, 0.90, 0.88, 0.0))
	grad.add_point(0.28, Color(0.94, 0.92, 0.88, 0.30))
	grad.set_color(1, Color(0.96, 0.95, 0.92, 0.0))
	smoke.color_ramp = grad
	parent.add_child(smoke)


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


func _update_fire_light_flicker(delta: float) -> void:
	_flicker_time += delta
	for entry: Dictionary in _flicker_lights:
		var light_node: OmniLight3D = entry.get("light", null) as OmniLight3D
		if not is_instance_valid(light_node):
			continue
		var base_energy: float = float(entry.get("base_energy", 2.0))
		var base_range: float = float(entry.get("base_range", 6.5))
		var phase: float = float(entry.get("phase", 0.0))
		var speed: float = float(entry.get("speed", 7.0))
		var amp: float = float(entry.get("amp", 0.3))
		var wave_a: float = sin(_flicker_time * speed + phase)
		var wave_b: float = sin(_flicker_time * (speed * 2.31) + phase * 1.7)
		var wave_c: float = cos(_flicker_time * (speed * 0.63) + phase * 0.5)
		var combined: float = wave_a * 0.52 + wave_b * 0.30 + wave_c * 0.18
		light_node.light_energy = maxf(0.4, base_energy + combined * amp)
		light_node.omni_range = maxf(2.0, base_range + combined * (amp * 0.65))


# =============================================================================
# RUNTIME NAVIGATION MESH BAKING & CONTEXTUAL PLAYER / COMPANION SPAWNING
# =============================================================================
func _bake_village_navigation_mesh() -> void:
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


func _get_marker_pos(marker_path: String, fallback: Vector3) -> Vector3:
	var m: Node3D = get_node_or_null(marker_path) as Node3D
	if m != null:
		return m.global_position
	return fallback


func _spawn_player_and_camera() -> void:
	_player = PLAYER_SCENE.instantiate() as Player25D
	match _active_spawn_point:
		&"guild_door":
			_player.position = _get_marker_pos("SpawnMarkers/GuildDoorSpawn", Vector3(-2.95, 0.05, -4.95))
			_player.rotation_degrees.y = 180.0
		&"east_gate", &"from_forest":
			_player.position = _get_marker_pos("SpawnMarkers/EastGateSpawn", Vector3(17.4, 0.05, 0.85))
			_player.rotation_degrees.y = 90.0
		_:
			_player.position = _get_marker_pos("SpawnMarkers/PlazaSpawn", Vector3(-1.5, 0.05, 3.35))
			_player.rotation_degrees.y = 0.0
	add_child(_player)

	_camera = Camera25D.new()
	_camera.name = "Camera25D"
	_camera.target = _player
	add_child(_camera)
	_camera.make_current()


func _restore_full_party_sanctuary_health() -> void:
	if is_instance_valid(_player):
		_player.revive_full()
	for comp: CompanionAlly in _active_companion_nodes:
		if is_instance_valid(comp):
			comp.revive_full()


func _compute_companion_spawn_pos(slot_idx: int) -> Vector3:
	if not is_instance_valid(_player):
		return Vector3(-3.0 + float(slot_idx) * 2.4, 0.05, 3.85)
	var side: float = -1.0 if (slot_idx % 2 == 0) else 1.0
	var raw: Vector3 = Vector3.ZERO
	if _active_spawn_point == &"guild_door":
		# Flank on the open South plaza side so companions never spawn inside the Guild Hall collider
		raw = _player.global_position + Vector3(side * 1.45, 0.0, 0.65)
	else:
		var back: Vector3 = _player.global_transform.basis.z
		back.y = 0.0
		back = back.normalized() if back.length_squared() > 0.001 else Vector3.BACK

		var right: Vector3 = _player.global_transform.basis.x
		right.y = 0.0
		right = right.normalized() if right.length_squared() > 0.001 else Vector3.RIGHT
		raw = _player.global_position + back * 1.75 + right * (side * 1.35)
	return Vector3(
		clampf(raw.x, MAP_BOUNDS_MIN.x, MAP_BOUNDS_MAX.x),
		0.05,
		clampf(raw.z, MAP_BOUNDS_MIN.y, MAP_BOUNDS_MAX.y)
	)


func _configure_companion_for_village(comp: CompanionAlly) -> void:
	comp.movement_bounds_min = MAP_BOUNDS_MIN
	comp.movement_bounds_max = MAP_BOUNDS_MAX
	comp.combat_engage_radius = 12.0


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
			_configure_companion_for_village(reused)
			next_nodes.append(reused)
		else:
			var comp: CompanionAlly = COMPANION_SCENE.instantiate() as CompanionAlly
			_configure_companion_for_village(comp)
			comp.position = _compute_companion_spawn_pos(slot_idx)
			comp.rotation_degrees.y = _player.rotation_degrees.y if is_instance_valid(_player) else 0.0
			_companions_container.add_child(comp)
			comp.setup_companion(prof, slot_idx, _player)
			comp.revive_full()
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


# =============================================================================
# NPC INTERACTION & PORTAL PROMPT WIRING
# =============================================================================
func _wire_npcs_and_portals() -> void:
	if is_instance_valid(_merchant_npc):
		_merchant_npc.interacted.connect(_on_merchant_interacted)
		_merchant_npc.prompt_changed.connect(func(vis: bool, txt: String) -> void:
			_update_shared_prompt(&"merchant", vis, txt)
		)

	if is_instance_valid(_guild_door_portal):
		_guild_door_portal.prompt_changed.connect(func(vis: bool, txt: String) -> void:
			_update_shared_prompt(&"guild_door", vis, txt)
		)

	if is_instance_valid(_east_forest_portal):
		_east_forest_portal.prompt_changed.connect(func(vis: bool, txt: String) -> void:
			_update_shared_prompt(&"east_portal", vis, txt)
		)


func _on_merchant_interacted(_npc: InteractableNPC) -> void:
	_set_merchant_shop_open(true, MerchantShopUI.ShopTab.BUY)


func _update_shared_prompt(source_id: StringName, show_prompt: bool, prompt_text: String) -> void:
	if show_prompt and not prompt_text.is_empty():
		_active_prompt_sources[source_id] = prompt_text
	else:
		_active_prompt_sources.erase(source_id)
	_refresh_prompt_pill_visibility()


func _refresh_prompt_pill_visibility() -> void:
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


# =============================================================================
# MINIMALIST RPG HUD, GUILD HALL UI, MERCHANT SHOP UI & BACKPACK UI
# =============================================================================
func _build_hud() -> void:
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.name = "HUD"
	add_child(canvas)

	var hud_row: HBoxContainer = HBoxContainer.new()
	hud_row.name = "MinimalRPGHUD"
	hud_row.position = Vector2(22.0, 18.0)
	hud_row.add_theme_constant_override("separation", 12)
	canvas.add_child(hud_row)

	var icon_slot_holder: Control = Control.new()
	icon_slot_holder.custom_minimum_size = Vector2(64.0, 64.0)
	hud_row.add_child(icon_slot_holder)

	_weapon_frame = PanelContainer.new()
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

	var party_hud_root: VBoxContainer = VBoxContainer.new()
	party_hud_root.position = Vector2(22.0, 90.0)
	party_hud_root.add_theme_constant_override("separation", 6)
	canvas.add_child(party_hud_root)

	var badge_row: HBoxContainer = HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 8)
	party_hud_root.add_child(badge_row)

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
	_zone_banner_label.text = "Oakvale Village — Alun-Alun Tengah (Safe Zone)"
	_zone_banner_label.add_theme_font_size_override("font_size", 11)
	_zone_banner_label.add_theme_color_override("font_color", Color(0.92, 0.96, 0.84, 0.94))
	_zone_banner_label.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.03, 0.95))
	_zone_banner_label.add_theme_constant_override("outline_size", 3)
	badge_row.add_child(_zone_banner_label)

	_party_slots_vbox = VBoxContainer.new()
	_party_slots_vbox.add_theme_constant_override("separation", 5)
	party_hud_root.add_child(_party_slots_vbox)

	_loot_feed_vbox = VBoxContainer.new()
	_loot_feed_vbox.add_theme_constant_override("separation", 4)
	party_hud_root.add_child(_loot_feed_vbox)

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
	_interact_prompt_label.text = "[F] Bicara"
	_interact_prompt_label.add_theme_font_size_override("font_size", 14)
	_interact_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.46))
	_interact_prompt_panel.add_child(_interact_prompt_label)
	_disable_hud_input_blocking(prompt_anchor)

	_debug_panel = PanelContainer.new()
	_debug_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_debug_panel.offset_left = -470.0
	_debug_panel.offset_top = 18.0
	_debug_panel.offset_right = -20.0
	_debug_panel.visible = false
	var dbg_style: StyleBoxFlat = StyleBoxFlat.new()
	dbg_style.bg_color = Color(0.07, 0.09, 0.14, 0.88)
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
	dbg_title.text = "VILLAGE HUB — DEBUG & CONTROLS [F1 to Hide]"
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

	var dbg_controls: Label = Label.new()
	dbg_controls.text = (
		"Move: WASD / Arrows | Dodge/Roll: Tap Shift | Sprint: Hold Shift | Jump: Space\n"
		+ "[F] Masuk Guild Hall / Bicara Merchant / Masuk Gerbang Hutan Timur\n"
		+ "[I] / [B] Backpack & Equipment   [G] Quick Guild Menu   [E] Switch Shield (Knight)   [Q] Companion Order"
	)
	dbg_controls.add_theme_color_override("font_color", Color(0.82, 0.85, 0.92))
	dbg_controls.add_theme_font_size_override("font_size", 11)
	dbg_vbox.add_child(dbg_controls)

	_disable_hud_input_blocking(hud_row)
	_disable_hud_input_blocking(party_hud_root)
	_disable_hud_input_blocking(_debug_panel)

	_guild_hall_ui = GuildHallUI.new()
	_guild_hall_ui.name = "GuildHallOverlay"
	_guild_hall_ui.visible = false
	_guild_hall_ui.closed_requested.connect(func() -> void: _set_guild_hall_open(false))
	canvas.add_child(_guild_hall_ui)

	_merchant_shop_ui = MerchantShopUI.new()
	_merchant_shop_ui.name = "MerchantShopOverlay"
	_merchant_shop_ui.visible = false
	_merchant_shop_ui.closed_requested.connect(func() -> void: _set_merchant_shop_open(false))
	canvas.add_child(_merchant_shop_ui)

	_backpack_overlay = BackpackUI.new()
	_backpack_overlay.name = "BackpackOverlay"
	_backpack_overlay.visible = false
	_backpack_overlay.closed_requested.connect(func() -> void: _set_backpack_open(false))
	canvas.add_child(_backpack_overlay)

	_pause_menu = PauseMenuUI.new()
	add_child(_pause_menu)
	_pause_menu.setup(false)
	_pause_menu.pause_state_changed.connect(func(_is_paused: bool) -> void: _sync_player_modal_input_block())

	_last_hp_value = _player.current_hp
	_apply_player_class_to_hud(_player.get_class_profile(), false)
	_apply_weapon_border_state(_player.get_defense_state())

	_player.health_changed.connect(_on_player_health_changed)
	_player.stamina_changed.connect(_on_player_stamina_changed)
	_player.stamina_insufficient.connect(_on_player_stamina_insufficient)
	_player.class_changed.connect(func(cls: ClassProfile) -> void:
		_apply_player_class_to_hud(cls, true)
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


func _is_any_modal_open() -> bool:
	var guild_open: bool = _guild_hall_ui != null and _guild_hall_ui.visible
	var shop_open: bool = _merchant_shop_ui != null and _merchant_shop_ui.visible
	var bag_open: bool = _backpack_overlay != null and _backpack_overlay.visible
	return guild_open or shop_open or bag_open


func _close_all_modals() -> void:
	if _guild_hall_ui != null:
		_guild_hall_ui.visible = false
	if _merchant_shop_ui != null:
		_merchant_shop_ui.visible = false
	if _backpack_overlay != null:
		_backpack_overlay.visible = false
	_sync_player_modal_input_block()


func _sync_player_modal_input_block() -> void:
	var paused_open: bool = _pause_menu != null and _pause_menu.is_menu_open()
	if is_instance_valid(_player):
		_player.set_ui_input_blocked(_is_any_modal_open() or paused_open)
	_refresh_prompt_pill_visibility()


func _set_guild_hall_open(open: bool, tab_idx: int = GuildHallUI.GuildTab.PLAYER_CLASS) -> void:
	if _guild_hall_ui == null:
		return
	if open:
		if _merchant_shop_ui != null:
			_merchant_shop_ui.visible = false
		if _backpack_overlay != null:
			_backpack_overlay.visible = false
	_guild_hall_ui.visible = open
	if open:
		_guild_hall_ui.open_to_tab(tab_idx)
	_sync_player_modal_input_block()


func _set_merchant_shop_open(open: bool, tab_idx: int = MerchantShopUI.ShopTab.BUY) -> void:
	if _merchant_shop_ui == null:
		return
	if open:
		if _guild_hall_ui != null:
			_guild_hall_ui.visible = false
		if _backpack_overlay != null:
			_backpack_overlay.visible = false
	_merchant_shop_ui.visible = open
	if open:
		_merchant_shop_ui.open_to_tab(tab_idx)
	_sync_player_modal_input_block()


func _set_backpack_open(open: bool) -> void:
	if _backpack_overlay == null:
		return
	if open:
		if _guild_hall_ui != null:
			_guild_hall_ui.visible = false
		if _merchant_shop_ui != null:
			_merchant_shop_ui.visible = false
	_backpack_overlay.visible = open
	if open:
		_backpack_overlay.refresh_ui()
	_sync_player_modal_input_block()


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
			hp_txt.text = "%d/%d" % [roundi(comp.current_hp), roundi(comp.max_hp)]
			hp_txt.add_theme_color_override("font_color", Color(0.72, 0.95, 0.86))

		refresh_row_fn.call()
		comp.health_changed.connect(func(_c: float, _m: float) -> void: refresh_row_fn.call())
		comp.downed_changed.connect(func(_d: bool) -> void: refresh_row_fn.call())

		_disable_hud_input_blocking(card)
		_party_slots_vbox.add_child(card)


func _on_party_companions_changed(_companions: Array[ClassProfile]) -> void:
	_sync_companions_in_map(true)


func _on_party_command_mode_changed(_new_mode: int, _mode_name: String) -> void:
	_update_command_badge(true)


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

	var tw: Tween = create_tween()
	tw.tween_interval(1.65)
	tw.tween_property(pill, "modulate:a", 0.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(pill.queue_free)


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


func _disable_hud_input_blocking(node: Node) -> void:
	if node is Control:
		var ctrl: Control = node as Control
		ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ctrl.focus_mode = Control.FOCUS_NONE
	for child: Node in node.get_children():
		_disable_hud_input_blocking(child)
