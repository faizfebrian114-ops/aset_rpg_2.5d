extends Node3D
## Cutaway 2.5D Guild Hall Interior (`res://scenes/guild_interior.tscn`)
## Strictly typed for Godot 4.8 (zero Variant `:=` inference).
## Features:
##  - Diorama cutaway room (complete North/West/East stone & timber-plaster walls, open South +Z for camera)
##  - Quaternius wooden parquet floor (`Floor_WoodDark.gltf` / `Floor_WoodLight.gltf`) & brick hearth/entry pads
##  - Warm indoor lighting: blazing fireplace hearth + 6 mounted wall torches + reception desk candles
##  - Komandan Aldric (Guild Master) behind the grand reception counter opening `GuildHallUI` (`[F]` or `[G]`)
##  - 2 relaxing KayKit adventurers (`Ranger` & `Rogue_Hooded`) + tables, chairs, chests, kegs, banners & ResourceBits
##  - South exit portal `[F] Keluar ke Desa` returning to `res://scenes/village_hub.tscn` at `&"guild_door"`
##  - Minimalist RPG HUD + Backpack (`[I]` / `[B]`) enabled indoors

const PLAYER_SCENE: PackedScene = preload("res://actors/player_25d.tscn")
const COMPANION_SCENE: PackedScene = preload("res://actors/companion_ally.tscn")

const ICON_MELEE: Texture2D = preload("res://assets/ui/icon_melee.svg")
const ICON_COIN: Texture2D = preload("res://assets/ui/icon_coin.svg")

# --- Quaternius Medieval Village MegaKit [Standard] glTF Assets ---
const Q_FLOOR_WOOD_DARK: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Floor_WoodDark.gltf")
const Q_FLOOR_WOOD_LIGHT: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Floor_WoodLight.gltf")
const Q_FLOOR_UNEVEN_BRICK: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Floor_UnevenBrick.gltf")
const Q_WALL_BRICK_STRAIGHT: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Wall_UnevenBrick_Straight.gltf")
const Q_WALL_BRICK_WIN_ROUND: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Wall_UnevenBrick_Window_Wide_Round.gltf")
const Q_WALL_PLASTER_WOODGRID: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Wall_Plaster_WoodGrid.gltf")
const Q_WALL_PLASTER_WIN_ROUND: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Wall_Plaster_Window_Wide_Round.gltf")
const Q_WIN_WIDE_ROUND: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Window_Wide_Round1.gltf")
const Q_CORNER_INTERIOR_BIG: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Corner_Interior_Big.gltf")
const Q_CORNER_WIDE_WOOD: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Corner_ExteriorWide_Wood.gltf")
const Q_PROP_CRATE: PackedScene = preload("res://Quaternius_Medieval_Village/Medieval Village MegaKit[Standard]/glTF/Prop_Crate.gltf")

# --- KayKit Dungeon Pack 1.1 Furniture & Decor ---
const D_COLUMN: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/column.gltf")
const D_TORCH_MOUNTED: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/torch_mounted.gltf")
const D_BANNER_TRIPLE_BLUE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_triple_blue.gltf")
const D_BANNER_SHIELD_BLUE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_shield_blue.gltf")
const D_BANNER_PATTERNA_YELLOW: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_patternA_yellow.gltf")
const D_SWORD_SHIELD_GOLD: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/sword_shield_gold.gltf")
const D_SHELVES: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/shelves.gltf")
const D_SHELF_LARGE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/shelf_large.gltf")
const D_TABLE_LONG_CLOTH: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/table_long_tablecloth.gltf")
const D_TABLE_LONG_DEC_A: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/table_long_decorated_A.gltf")
const D_TABLE_MED_CLOTH_DEC_B: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/table_medium_tablecloth_decorated_B.gltf")
const D_TABLE_SMALL_DEC_A: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/table_small_decorated_A.gltf")
const D_CHAIR: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/chair.gltf")
const D_STOOL: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/stool.gltf")
const D_CANDLE_TRIPLE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/candle_triple.gltf")
const D_CANDLE_LIT: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/candle_lit.gltf")
const D_COIN_STACK_MED: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/coin_stack_medium.gltf")
const D_TRUNK_LARGE_A: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/trunk_large_A.gltf")
const D_CHEST: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/chest.gltf")
const D_KEG_DEC: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/keg_decorated.gltf")
const D_BARREL_LARGE_DEC: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/barrel_large_decorated.gltf")
const D_CRATES_STACKED: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/crates_stacked.gltf")

# --- KayKit ResourceBits 1.0 & Adventurers Props ---
const R_WOOD_LOG_B: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Wood_Log_B.gltf")
const R_STONE_BRICKS_SMALL: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Stone_Bricks_Stack_Small.gltf")
const R_IRON_BARS_SMALL: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Iron_Bars_Stack_Small.gltf")
const R_GOLD_BARS_SMALL: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Gold_Bars_Stack_Small.gltf")
const R_TEXTILES_SMALL: PackedScene = preload("res://KayKit_ResourceBits_1.0_FREE/KayKit_ResourceBits_1.0_FREE/Assets/gltf/Textiles_Stack_Small.gltf")

const P_SPELLBOOK_OPEN: PackedScene = preload("res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Assets/gltf/spellbook_open.gltf")
const P_MUG_FULL: PackedScene = preload("res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Assets/gltf/mug_full.gltf")
const P_MUG_EMPTY: PackedScene = preload("res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Assets/gltf/mug_empty.gltf")
const C_RANGER_MODEL: PackedScene = preload("res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Characters/gltf/Ranger.glb")
const C_ROGUE_HOODED_MODEL: PackedScene = preload("res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Characters/gltf/Rogue_Hooded.glb")

const MAP_BOUNDS_MIN: Vector2 = Vector2(-7.3, -5.3)
const MAP_BOUNDS_MAX: Vector2 = Vector2(7.3, 5.4)

const FRAME_BORDER_DEFAULT: Color = Color(0.78, 0.60, 0.28, 0.96)
const FRAME_BG_DEFAULT: Color = Color(0.07, 0.08, 0.12, 0.88)
const FRAME_BORDER_PARRY: Color = Color(1.0, 0.88, 0.22, 1.0)
const FRAME_BG_PARRY: Color = Color(0.20, 0.15, 0.05, 0.92)
const FRAME_BORDER_GUARD: Color = Color(0.58, 0.82, 1.0, 1.0)
const FRAME_BG_GUARD: Color = Color(0.07, 0.13, 0.21, 0.90)

var _nav_region: NavigationRegion3D = null
var _arch_root: Node3D = null
var _furniture_root: Node3D = null
var _npcs_root: Node3D = null
var _atmosphere_root: Node3D = null
var _companions_container: Node3D = null

var _guild_master_npc: InteractableNPC = null
var _exit_portal: SceneTransitionPortal = null

var _flicker_lights: Array[Dictionary] = []
var _flicker_time: float = 0.0
var _hearth_core_mesh: MeshInstance3D = null

var _player: Player25D = null
var _camera: Camera25D = null
var _active_companion_nodes: Array[CompanionAlly] = []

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

# Interactive Overlays: Guild Hall UI ([F] Komandan Aldric / [G]), Backpack ([I]/[B]), Pause Menu ([Esc])
var _guild_hall_ui: GuildHallUI = null
var _backpack_overlay: BackpackUI = null
var _pause_menu: PauseMenuUI = null


func _ready() -> void:
	PartyManager.consume_next_spawn_point(&"entrance")

	_resolve_scene_containers()
	_assemble_room_architecture()
	_assemble_guild_hearth()
	_assemble_guild_furniture_and_patrons()
	_populate_indoor_atmosphere()
	_bake_interior_navigation_mesh()

	_spawn_player_and_camera()
	_build_hud()
	_wire_npc_and_exit_portal()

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

	AudioManager.play_bgm(&"village")
	SceneTransitionPortal.play_arrival_fade_in(self, 0.28)


func _process(delta: float) -> void:
	_update_fire_light_flicker(delta)


func _unhandled_input(event: InputEvent) -> void:
	if _pause_menu != null and _pause_menu.is_menu_open():
		return

	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo and kev.physical_keycode == KEY_ESCAPE:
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
	_arch_root = _nav_region.get_node_or_null("Architecture") as Node3D
	_furniture_root = _nav_region.get_node_or_null("FurnitureAndProps") as Node3D
	_npcs_root = _nav_region.get_node_or_null("NPCs") as Node3D
	_atmosphere_root = get_node_or_null("AtmosphereFX") as Node3D
	_companions_container = get_node_or_null("Companions") as Node3D

	_guild_master_npc = _nav_region.get_node_or_null("NPCs/GuildMasterNPC") as InteractableNPC
	_exit_portal = get_node_or_null("ExitToVillagePortal") as SceneTransitionPortal


# =============================================================================
# 1. DIORAMA CUTAWAY ARCHITECTURE (NORTH, WEST, EAST WALLS; OPEN SOUTH +Z)
# =============================================================================
func _assemble_room_architecture() -> void:
	# 8 x 6 grid of 2m x 2m Quaternius wooden parquet & stone brick floor tiles
	var x_tiles: Array[float] = [-7.0, -5.0, -3.0, -1.0, 1.0, 3.0, 5.0, 7.0]
	var z_tiles: Array[float] = [-5.0, -3.0, -1.0, 1.0, 3.0, 5.0]
	for gx: float in x_tiles:
		for gz: float in z_tiles:
			var tile_scene: PackedScene = Q_FLOOR_WOOD_LIGHT
			if gz <= -4.5 and gx >= 4.5 and gx <= 6.5:
				tile_scene = Q_FLOOR_UNEVEN_BRICK
			elif gz >= 4.5 and gx >= -1.5 and gx <= 1.5:
				tile_scene = Q_FLOOR_UNEVEN_BRICK
			elif gx <= -6.5 or gx >= 6.5 or gz <= -4.5 or gz >= 4.5:
				tile_scene = Q_FLOOR_WOOD_DARK
			_spawn_piece(_arch_root, tile_scene, Vector3(gx, 0.0, gz), 0.0)

	# --- North Wall (Z = -5.95, 8 bays facing South +Z) ---
	for bx_idx: int in range(x_tiles.size()):
		var nx: float = x_tiles[bx_idx]
		if bx_idx == 1 or bx_idx == 5:
			_spawn_piece(_arch_root, Q_WALL_BRICK_WIN_ROUND, Vector3(nx, 0.0, -5.95), 0.0)
			_spawn_piece(_arch_root, Q_WIN_WIDE_ROUND, Vector3(nx, 0.0, -5.95), 0.0)
		elif bx_idx == 3 or bx_idx == 4:
			_spawn_piece(_arch_root, Q_WALL_PLASTER_WOODGRID, Vector3(nx, 0.0, -5.95), 0.0)
		else:
			_spawn_piece(_arch_root, Q_WALL_BRICK_STRAIGHT, Vector3(nx, 0.0, -5.95), 0.0)

	# --- West Wall (X = -7.95, 6 bays facing East +X) & East Wall (X = +7.95, 6 bays facing West -X) ---
	for bz_idx: int in range(z_tiles.size()):
		var wz: float = z_tiles[bz_idx]
		if bz_idx == 2:
			_spawn_piece(_arch_root, Q_WALL_PLASTER_WIN_ROUND, Vector3(-7.95, 0.0, wz), 90.0)
			_spawn_piece(_arch_root, Q_WIN_WIDE_ROUND, Vector3(-7.95, 0.0, wz), 90.0)
			_spawn_piece(_arch_root, Q_WALL_PLASTER_WIN_ROUND, Vector3(7.95, 0.0, wz), -90.0)
			_spawn_piece(_arch_root, Q_WIN_WIDE_ROUND, Vector3(7.95, 0.0, wz), -90.0)
		elif bz_idx % 2 == 0:
			_spawn_piece(_arch_root, Q_WALL_BRICK_STRAIGHT, Vector3(-7.95, 0.0, wz), 90.0)
			_spawn_piece(_arch_root, Q_WALL_BRICK_STRAIGHT, Vector3(7.95, 0.0, wz), -90.0)
		else:
			_spawn_piece(_arch_root, Q_WALL_PLASTER_WOODGRID, Vector3(-7.95, 0.0, wz), 90.0)
			_spawn_piece(_arch_root, Q_WALL_PLASTER_WOODGRID, Vector3(7.95, 0.0, wz), -90.0)

	# Interior timber & stone corner pillars + cutaway wall rim pillars
	_spawn_piece(_arch_root, Q_CORNER_INTERIOR_BIG, Vector3(-7.95, 0.0, -5.95), 0.0)
	_spawn_piece(_arch_root, Q_CORNER_INTERIOR_BIG, Vector3(7.95, 0.0, -5.95), -90.0)
	_spawn_piece(_arch_root, Q_CORNER_WIDE_WOOD, Vector3(-7.95, 0.0, 5.95), 0.0, Vector3(1.15, 1.02, 1.15))
	_spawn_piece(_arch_root, Q_CORNER_WIDE_WOOD, Vector3(7.95, 0.0, 5.95), 0.0, Vector3(1.15, 1.02, 1.15))
	_spawn_piece(_arch_root, Q_CORNER_WIDE_WOOD, Vector3(-2.15, 0.0, -5.88), 0.0, Vector3(0.95, 1.02, 0.95))
	_spawn_piece(_arch_root, Q_CORNER_WIDE_WOOD, Vector3(2.15, 0.0, -5.88), 0.0, Vector3(0.95, 1.02, 0.95))

	# Warm low South cutaway doorway threshold markers (height < 1.0m -> zero camera occlusion!)
	_spawn_piece(_arch_root, D_COLUMN, Vector3(-1.85, 0.0, 5.85), 0.0, Vector3(1.05, 0.68, 1.05))
	_spawn_piece(_arch_root, D_COLUMN, Vector3(1.85, 0.0, 5.85), 0.0, Vector3(1.05, 0.68, 1.05))

	# Subtle dark-wood cutaway trim skirt under the room floor rim
	var skirt: MeshInstance3D = MeshInstance3D.new()
	skirt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var skirt_box: BoxMesh = BoxMesh.new()
	skirt_box.size = Vector3(16.2, 0.28, 12.2)
	var skirt_mat: StandardMaterial3D = StandardMaterial3D.new()
	skirt_mat.albedo_color = Color(0.14, 0.09, 0.06, 1.0)
	skirt_mat.roughness = 0.94
	skirt_box.material = skirt_mat
	skirt.mesh = skirt_box
	skirt.position = Vector3(0.0, -0.15, 0.0)
	_arch_root.add_child(skirt)

	# 6 Mounted Wall Torches casting warm flickering amber pools across the hall
	_spawn_mounted_wall_torch(_arch_root, Vector3(-6.2, 1.95, -5.78), 0.0, 0.2)
	_spawn_mounted_wall_torch(_arch_root, Vector3(-2.15, 1.95, -5.72), 0.0, 1.5)
	_spawn_mounted_wall_torch(_arch_root, Vector3(2.15, 1.95, -5.72), 0.0, 2.8)
	_spawn_mounted_wall_torch(_arch_root, Vector3(6.8, 1.95, -5.78), 0.0, 4.1)
	_spawn_mounted_wall_torch(_arch_root, Vector3(-7.78, 1.95, 1.85), 90.0, 0.9)
	_spawn_mounted_wall_torch(_arch_root, Vector3(7.78, 1.95, 1.85), -90.0, 3.6)


# =============================================================================
# 2. BLAZING GUILD STONE HEARTH / FIREPLACE (NORTH-EAST: X = +5.0, Z = -5.25)
# =============================================================================
func _assemble_guild_hearth() -> void:
	var hearth_body: StaticBody3D = StaticBody3D.new()
	hearth_body.name = "GuildStoneHearth"
	hearth_body.position = Vector3(5.0, 0.0, -5.25)
	_furniture_root.add_child(hearth_body)

	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(2.55, 2.2, 1.15)
	col.shape = box
	col.position = Vector3(0.0, 1.1, 0.0)
	hearth_body.add_child(col)

	_spawn_piece(hearth_body, D_COLUMN, Vector3(-1.02, 0.0, 0.0), 0.0, Vector3(1.15, 1.15, 1.15))
	_spawn_piece(hearth_body, D_COLUMN, Vector3(1.02, 0.0, 0.0), 0.0, Vector3(1.15, 1.15, 1.15))
	_spawn_piece(hearth_body, R_STONE_BRICKS_SMALL, Vector3(-0.62, 0.0, -0.35), 8.0, Vector3(0.85, 0.92, 0.85))
	_spawn_piece(hearth_body, R_STONE_BRICKS_SMALL, Vector3(0.62, 0.0, -0.35), -8.0, Vector3(0.85, 0.92, 0.85))
	_spawn_piece(hearth_body, D_SHELF_LARGE, Vector3(0.0, 1.62, -0.22), 0.0, Vector3(1.38, 1.0, 1.25))

	# Crossed burning firewood logs
	for j: int in range(2):
		var fw: Node3D = R_WOOD_LOG_B.instantiate() as Node3D
		fw.position = Vector3(0.0, 0.16, -0.05)
		fw.rotation_degrees = Vector3(8.0 if j == 0 else -8.0, 32.0 + float(j) * 86.0, 0.0)
		fw.scale = Vector3(0.62, 0.62, 0.62)
		hearth_body.add_child(fw)

	# HDR ember core + rising fire flames
	_hearth_core_mesh = MeshInstance3D.new()
	_hearth_core_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.24
	sphere.height = 0.38
	var emat: StandardMaterial3D = StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	emat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	emat.albedo_color = Color(2.35, 1.12, 0.26, 0.92)
	sphere.material = emat
	_hearth_core_mesh.mesh = sphere
	_hearth_core_mesh.position = Vector3(0.0, 0.32, -0.02)
	_hearth_core_mesh.add_to_group("combat_vfx")
	hearth_body.add_child(_hearth_core_mesh)

	var flames: CPUParticles3D = CPUParticles3D.new()
	flames.amount = 24
	flames.lifetime = 0.78
	flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flames.emission_sphere_radius = 0.20
	flames.direction = Vector3.UP
	flames.spread = 18.0
	flames.gravity = Vector3(0.0, 1.85, 0.0)
	flames.initial_velocity_min = 0.48
	flames.initial_velocity_max = 1.15
	var fmesh: SphereMesh = SphereMesh.new()
	fmesh.radius = 0.072
	fmesh.height = 0.14
	var fmat: StandardMaterial3D = StandardMaterial3D.new()
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.vertex_color_use_as_albedo = true
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fmesh.material = fmat
	flames.mesh = fmesh
	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(2.45, 1.88, 0.65, 0.95))
	grad.add_point(0.45, Color(1.92, 0.72, 0.16, 0.82))
	grad.set_color(1, Color(0.95, 0.22, 0.04, 0.0))
	flames.color_ramp = grad
	flames.position = Vector3(0.0, 0.30, -0.02)
	flames.add_to_group("combat_vfx")
	hearth_body.add_child(flames)

	var hearth_light: OmniLight3D = OmniLight3D.new()
	hearth_light.light_color = Color(1.0, 0.58, 0.20)
	hearth_light.light_energy = 3.10
	hearth_light.omni_range = 9.5
	hearth_light.omni_attenuation = 1.35
	hearth_light.position = Vector3(0.0, 1.05, 0.45)
	hearth_body.add_child(hearth_light)
	_register_flicker_light(hearth_light, 3.10, 9.5, 0.4, 7.2, 0.45)


# =============================================================================
# 3. GUILD FURNITURE, BANNERS, LEDGER COUNTER & 2 RELAXING KAYKIT ADVENTURERS
# =============================================================================
func _assemble_guild_furniture_and_patrons() -> void:
	# --- Grand Reception Counter directly in front of Komandan Aldric (0.0, -4.15) ---
	var counter_body: StaticBody3D = StaticBody3D.new()
	counter_body.name = "GuildReceptionCounter"
	counter_body.position = Vector3(0.0, 0.0, -3.25)
	_furniture_root.add_child(counter_body)

	var c_col: CollisionShape3D = CollisionShape3D.new()
	var c_box: BoxShape3D = BoxShape3D.new()
	c_box.size = Vector3(4.6, 1.2, 1.15)
	c_col.shape = c_box
	c_col.position = Vector3(0.0, 0.6, 0.0)
	counter_body.add_child(c_col)

	_spawn_piece(counter_body, D_TABLE_LONG_CLOTH, Vector3(0.0, 0.0, 0.0), 90.0, Vector3(0.95, 0.96, 1.0))
	_spawn_piece(counter_body, D_TABLE_SMALL_DEC_A, Vector3(-2.35, 0.0, -0.15), 14.0, Vector3(0.92, 0.92, 0.92))
	_spawn_piece(counter_body, P_SPELLBOOK_OPEN, Vector3(-0.35, 0.97, 0.08), -12.0, Vector3(1.10, 1.10, 1.10))
	_spawn_piece(counter_body, D_COIN_STACK_MED, Vector3(0.68, 0.97, 0.14), 22.0, Vector3(0.90, 0.90, 0.90))
	_spawn_piece(counter_body, P_MUG_FULL, Vector3(1.22, 0.97, -0.12), -30.0, Vector3(0.92, 0.92, 0.92))
	_spawn_piece(counter_body, D_CANDLE_TRIPLE, Vector3(-1.38, 0.97, -0.10), 10.0, Vector3(0.88, 0.88, 0.88))

	var desk_light: OmniLight3D = OmniLight3D.new()
	desk_light.light_color = Color(1.0, 0.78, 0.38)
	desk_light.light_energy = 1.65
	desk_light.omni_range = 5.4
	desk_light.omni_attenuation = 1.5
	desk_light.position = Vector3(-1.38, 1.85, 0.08)
	counter_body.add_child(desk_light)
	_register_flicker_light(desk_light, 1.65, 5.4, 2.2, 6.2, 0.18)

	# --- North Wall Guild Crest, Royal Banners & Bookshelves behind Aldric ---
	_spawn_piece(_arch_root, D_SWORD_SHIELD_GOLD, Vector3(0.0, 2.15, -5.78), 0.0, Vector3(1.05, 1.05, 1.05))
	_spawn_piece(_arch_root, D_BANNER_TRIPLE_BLUE, Vector3(-2.65, -0.10, -5.98), 0.0, Vector3(0.82, 0.82, 0.82))
	_spawn_piece(_arch_root, D_BANNER_SHIELD_BLUE, Vector3(2.65, -0.10, -5.98), 0.0, Vector3(0.82, 0.82, 0.82))
	_spawn_piece(_arch_root, D_BANNER_PATTERNA_YELLOW, Vector3(-7.98, -0.10, -2.95), 90.0, Vector3(0.78, 0.78, 0.78))
	_spawn_piece(_arch_root, D_SHELVES, Vector3(-4.5, 0.0, -6.02), 0.0, Vector3(1.15, 1.05, 1.0))

	# --- West Wing: Adventurer Briefing & Tavern Tables ---
	_spawn_box_obstacle(_furniture_root, D_TABLE_LONG_DEC_A, Vector3(-4.85, 0.0, -1.25), 90.0, Vector3(0.92, 0.92, 0.82), Vector3(3.2, 1.15, 1.35), Vector3(0.0, 0.58, 0.0))
	_spawn_box_obstacle(_furniture_root, D_CHAIR, Vector3(-5.65, 0.0, -2.42), 18.0, Vector3.ONE, Vector3(0.72, 1.15, 0.72), Vector3(0.0, 0.58, 0.0))
	_spawn_box_obstacle(_furniture_root, D_CHAIR, Vector3(-4.05, 0.0, -2.42), -14.0, Vector3.ONE, Vector3(0.72, 1.15, 0.72), Vector3(0.0, 0.58, 0.0))
	_spawn_cylinder_obstacle(_furniture_root, D_STOOL, Vector3(-5.55, 0.0, -0.12), 10.0, Vector3.ONE, 0.36, 0.55)
	_spawn_cylinder_obstacle(_furniture_root, D_STOOL, Vector3(-4.15, 0.0, -0.12), -25.0, Vector3.ONE, 0.36, 0.55)

	_spawn_box_obstacle(_furniture_root, D_TABLE_MED_CLOTH_DEC_B, Vector3(-4.65, 0.0, 2.75), 14.0, Vector3(0.95, 0.95, 0.95), Vector3(1.85, 1.15, 1.85), Vector3(0.0, 0.58, 0.0))
	_spawn_piece(_furniture_root, D_CANDLE_LIT, Vector3(-4.52, 0.96, 2.65), 0.0, Vector3(0.85, 0.85, 0.85))
	_spawn_cylinder_obstacle(_furniture_root, D_STOOL, Vector3(-3.35, 0.0, 3.15), 22.0, Vector3.ONE, 0.36, 0.55)
	_spawn_box_obstacle(_furniture_root, D_CHAIR, Vector3(-6.05, 0.0, 2.95), 76.0, Vector3.ONE, Vector3(0.72, 1.15, 0.72), Vector3(0.0, 0.58, 0.0))

	# --- East Wing: Quartermaster Supplies, Kegs, Chests & ResourceBits ---
	_spawn_box_obstacle(_furniture_root, D_TRUNK_LARGE_A, Vector3(6.35, 0.0, -2.55), -78.0, Vector3(0.95, 0.95, 0.95), Vector3(1.35, 0.95, 1.25), Vector3(0.0, 0.48, 0.0))
	_spawn_box_obstacle(_furniture_root, D_CHEST, Vector3(6.15, 0.0, -0.45), -95.0, Vector3(0.88, 0.88, 0.88), Vector3(1.45, 0.95, 1.10), Vector3(0.0, 0.48, 0.0))
	_spawn_box_obstacle(_furniture_root, D_KEG_DEC, Vector3(5.65, 0.0, 2.45), -24.0, Vector3(0.72, 0.72, 0.72), Vector3(2.2, 1.35, 1.35), Vector3(0.0, 0.68, 0.0))
	_spawn_cylinder_obstacle(_furniture_root, D_BARREL_LARGE_DEC, Vector3(6.65, 0.0, 4.05), 18.0, Vector3(0.78, 0.78, 0.78), 0.65, 1.85)
	_spawn_box_obstacle(_furniture_root, D_CRATES_STACKED, Vector3(-6.55, 0.0, 4.35), 18.0, Vector3(0.78, 0.78, 0.78), Vector3(1.5, 1.45, 1.5), Vector3(0.0, 0.72, 0.0))
	_spawn_box_obstacle(_furniture_root, Q_PROP_CRATE, Vector3(4.05, 0.0, 4.45), -18.0, Vector3(0.88, 0.88, 0.88), Vector3(0.95, 0.95, 0.95), Vector3(0.0, 0.48, 0.0))

	# Guild Quartermaster ResourceBits supply stacks
	_spawn_piece(_furniture_root, R_IRON_BARS_SMALL, Vector3(4.05, 0.88, 4.45), 16.0, Vector3(0.82, 0.82, 0.82))
	_spawn_piece(_furniture_root, R_GOLD_BARS_SMALL, Vector3(6.35, 0.95, -2.55), -18.0, Vector3(0.74, 0.74, 0.74))
	_spawn_piece(_furniture_root, R_TEXTILES_SMALL, Vector3(6.35, 0.0, 1.05), 24.0, Vector3(0.82, 0.82, 0.82))

	# --- 2 Relaxing KayKit Adventurers Hanging Out in the Guild Hall ---
	_spawn_passive_character(
		"PatronRanger",
		C_RANGER_MODEL,
		Vector3(-3.05, 0.0, -0.95),
		-75.0,
		&"Idle_B",
		0.65,
		P_MUG_FULL.resource_path
	)
	_spawn_passive_character(
		"PatronRogue",
		C_ROGUE_HOODED_MODEL,
		Vector3(3.65, 0.0, -2.55),
		38.0,
		&"Idle_A",
		1.35,
		P_MUG_EMPTY.resource_path
	)


func _spawn_passive_character(
	node_name: String,
	model_scene: PackedScene,
	pos: Vector3,
	rot_y_deg: float,
	idle_anim: StringName,
	seek_offset: float,
	right_prop_path: String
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
	if skel != null and not right_prop_path.is_empty() and ResourceLoader.exists(right_prop_path):
		if skel.find_bone("handslot.r") >= 0:
			var prop_scene: PackedScene = load(right_prop_path) as PackedScene
			if prop_scene != null:
				var attach: BoneAttachment3D = BoneAttachment3D.new()
				attach.bone_name = "handslot.r"
				skel.add_child(attach)
				attach.add_child(prop_scene.instantiate() as Node3D)

	return body


# =============================================================================
# 4. WARM INDOOR DUST MOTES & ARCHITECTURAL HELPERS
# =============================================================================
func _populate_indoor_atmosphere() -> void:
	if _atmosphere_root == null:
		return
	var motes: GPUParticles3D = GPUParticles3D.new()
	motes.name = "GuildDustMotes"
	motes.amount = 36
	motes.lifetime = 5.4
	motes.preprocess = 3.0
	motes.visibility_aabb = AABB(Vector3(-9.0, -0.5, -7.0), Vector3(18.0, 6.0, 14.0))
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.position = Vector3(0.0, 1.85, 0.0)
	motes.add_to_group("combat_vfx")

	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(7.2, 1.5, 5.2)
	pm.direction = Vector3(0.15, 0.35, 0.05)
	pm.spread = 45.0
	pm.gravity = Vector3(0.02, 0.04, 0.0)
	pm.initial_velocity_min = 0.06
	pm.initial_velocity_max = 0.18
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.25
	pm.turbulence_noise_scale = 2.8

	var grad: Gradient = Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.3, 0.75, 1.0])
	grad.colors = PackedColorArray([
		Color(1.0, 0.88, 0.56, 0.0),
		Color(1.0, 0.84, 0.48, 0.72),
		Color(1.0, 0.74, 0.36, 0.52),
		Color(1.0, 0.68, 0.30, 0.0),
	])
	var gtex: GradientTexture1D = GradientTexture1D.new()
	gtex.gradient = grad
	pm.color_ramp = gtex
	motes.process_material = pm

	var smesh: SphereMesh = SphereMesh.new()
	smesh.radius = 0.032
	smesh.height = 0.064
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smesh.material = smat
	motes.draw_pass_1 = smesh
	_atmosphere_root.add_child(motes)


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


func _spawn_mounted_wall_torch(parent: Node3D, pos: Vector3, rot_y_deg: float, phase: float) -> void:
	var root_node: Node3D = Node3D.new()
	root_node.position = pos
	root_node.rotation_degrees.y = rot_y_deg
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
	_register_flicker_light(light, 2.15, 6.8, phase, 7.4, 0.28)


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
		var amp: float = float(entry.get("amp", 0.28))
		var wave_a: float = sin(_flicker_time * speed + phase)
		var wave_b: float = sin(_flicker_time * (speed * 2.31) + phase * 1.7)
		var wave_c: float = cos(_flicker_time * (speed * 0.63) + phase * 0.5)
		var combined: float = wave_a * 0.52 + wave_b * 0.30 + wave_c * 0.18
		light_node.light_energy = maxf(0.4, base_energy + combined * amp)
		light_node.omni_range = maxf(2.0, base_range + combined * (amp * 0.65))
	if is_instance_valid(_hearth_core_mesh):
		var pulse: float = 1.0 + 0.08 * sin(_flicker_time * 9.5) + 0.05 * cos(_flicker_time * 15.2)
		_hearth_core_mesh.scale = Vector3(pulse, 0.92 + 0.14 * pulse, pulse)


# =============================================================================
# RUNTIME NAVIGATION MESH BAKING & PLAYER / COMPANION SPAWNING
# =============================================================================
func _bake_interior_navigation_mesh() -> void:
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


func _spawn_player_and_camera() -> void:
	_player = PLAYER_SCENE.instantiate() as Player25D
	var spawn_marker: Node3D = get_node_or_null("SpawnMarkers/EntranceSpawn") as Node3D
	_player.position = spawn_marker.global_position if spawn_marker != null else Vector3(0.0, 0.05, 3.65)
	_player.rotation_degrees.y = 0.0
	add_child(_player)

	_camera = Camera25D.new()
	_camera.name = "Camera25D"
	_camera.target = _player
	_camera.camera_offset = Vector3(0.0, 7.6, 8.8)
	add_child(_camera)
	_camera.make_current()


func _restore_full_party_sanctuary_health() -> void:
	if is_instance_valid(_player):
		_player.revive_full()
	for comp: CompanionAlly in _active_companion_nodes:
		if is_instance_valid(comp):
			comp.revive_full()


func _compute_companion_spawn_pos(slot_idx: int) -> Vector3:
	var side: float = -1.0 if (slot_idx % 2 == 0) else 1.0
	var base: Vector3 = _player.global_position if is_instance_valid(_player) else Vector3(0.0, 0.05, 3.65)
	var raw: Vector3 = base + Vector3(side * 1.45, 0.0, -0.35)
	return Vector3(
		clampf(raw.x, MAP_BOUNDS_MIN.x, MAP_BOUNDS_MAX.x),
		0.05,
		clampf(raw.z, MAP_BOUNDS_MIN.y, MAP_BOUNDS_MAX.y)
	)


func _configure_companion_for_interior(comp: CompanionAlly) -> void:
	comp.movement_bounds_min = MAP_BOUNDS_MIN
	comp.movement_bounds_max = MAP_BOUNDS_MAX
	comp.combat_engage_radius = 10.0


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
			_configure_companion_for_interior(reused)
			next_nodes.append(reused)
		else:
			var comp: CompanionAlly = COMPANION_SCENE.instantiate() as CompanionAlly
			_configure_companion_for_interior(comp)
			comp.position = _compute_companion_spawn_pos(slot_idx)
			comp.rotation_degrees.y = 0.0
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
# NPC & EXIT PORTAL WIRING
# =============================================================================
func _wire_npc_and_exit_portal() -> void:
	if is_instance_valid(_guild_master_npc):
		_guild_master_npc.interacted.connect(_on_guild_master_interacted)
		_guild_master_npc.prompt_changed.connect(func(vis: bool, txt: String) -> void:
			_update_shared_prompt(&"guild_master", vis, txt)
		)

	if is_instance_valid(_exit_portal):
		_exit_portal.prompt_changed.connect(func(vis: bool, txt: String) -> void:
			_update_shared_prompt(&"exit_village", vis, txt)
		)


func _on_guild_master_interacted(_npc: InteractableNPC) -> void:
	_set_guild_hall_open(true, GuildHallUI.GuildTab.PLAYER_CLASS)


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
# MINIMALIST RPG HUD, GUILD HALL UI & BACKPACK UI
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
	_zone_banner_label.text = "Oakvale Guild Hall — Aula Utama (Safe Zone)"
	_zone_banner_label.add_theme_font_size_override("font_size", 11)
	_zone_banner_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72, 0.94))
	_zone_banner_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.95))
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

	_disable_hud_input_blocking(hud_row)
	_disable_hud_input_blocking(party_hud_root)

	_guild_hall_ui = GuildHallUI.new()
	_guild_hall_ui.name = "GuildHallOverlay"
	_guild_hall_ui.visible = false
	_guild_hall_ui.closed_requested.connect(func() -> void: _set_guild_hall_open(false))
	canvas.add_child(_guild_hall_ui)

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
	)
	_player.defense_state_changed.connect(_on_player_defense_state_changed)


func _is_any_modal_open() -> bool:
	var guild_open: bool = _guild_hall_ui != null and _guild_hall_ui.visible
	var bag_open: bool = _backpack_overlay != null and _backpack_overlay.visible
	return guild_open or bag_open


func _close_all_modals() -> void:
	if _guild_hall_ui != null:
		_guild_hall_ui.visible = false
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
	if open and _backpack_overlay != null:
		_backpack_overlay.visible = false
	_guild_hall_ui.visible = open
	if open:
		_guild_hall_ui.open_to_tab(tab_idx)
	_sync_player_modal_input_block()


func _set_backpack_open(open: bool) -> void:
	if _backpack_overlay == null:
		return
	if open and _guild_hall_ui != null:
		_guild_hall_ui.visible = false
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
