extends Node3D
## Dungeon Tower — 5 Complete Floors (`res://scenes/mini_dungeon.tscn`)
## Strictly typed for Godot 4.8 (zero Variant inference).
## Floors:
##  - Floor 1: The Sunken Vestibule (banner_red)
##  - Floor 2: Hall of Crossfire (banner_blue)
##  - Floor 3: The Gauntlet of Spikes (banner_green)
##  - Floor 4: Sanctum of Shadows (banner_yellow)
##  - Floor 5: Throne of the Overlord (banner_white & banner_shield_yellow)
## Features:
##  - Top-Down Tactical Camera (pitch -65 deg, height 14.5m, offset Z +5.2m, yaw 0 deg)
##  - Single shadow-casting DirectionalLight3D; all OmniLight3D torches/lights non-shadow
##  - Dynamic floor obstacles, traps, banners, lighting/fog themes & smooth fade transitions
##  - Synchronous child removal + NavigationRegion3D re-bake on every floor transition
##  - Top-Center Boss Health Bar with delayed damage bar & live skill/Enrage status
##  - Floor 5 Healing Altar (50% HP Party, 1x per floor) & TOWER CONQUERED! victory flow
##  - Debug keys: [N] Next Floor, [R] Reset Current Floor, [T] Toggle AI, [F1] Debug Panel

const PLAYER_SCENE: PackedScene = preload("res://actors/player_25d.tscn")
const COMPANION_SCENE: PackedScene = preload("res://actors/companion_ally.tscn")
const SKELETON_SCENE: PackedScene = preload("res://actors/skeleton_enemy.tscn")

const ICON_MELEE: Texture2D = preload("res://assets/ui/icon_melee.svg")
const ICON_COIN: Texture2D = preload("res://assets/ui/icon_coin.svg")

# --- Verified KayKit Dungeon Pack 1.1 glTF Assets ---
const D_FLOOR_LARGE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/floor_tile_large.gltf")
const D_FLOOR_SMALL: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/floor_tile_small.gltf")
const D_FLOOR_BROKEN_A: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/floor_tile_small_broken_A.gltf")
const D_FLOOR_BROKEN_B: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/floor_tile_small_broken_B.gltf")

const D_WALL: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/wall.gltf")
const D_WALL_CRACKED: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/wall_cracked.gltf")
const D_WALL_ARCHED: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/wall_arched.gltf")
const D_WALL_DOORWAY: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/wall_doorway.gltf")
const D_WALL_GATED: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/wall_gated.gltf")
const D_WALL_HALF: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/wall_half.gltf")
const D_WALL_HALF_ENDCAP: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/wall_half_endcap.gltf")
const D_BARRIER: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/barrier.gltf")
const D_BARRIER_HALF: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/barrier_half.gltf")

const D_PILLAR_DEC: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/pillar_decorated.gltf")
const D_STAIRS_WALLED: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/stairs_walled.gltf")
const D_STAIRS_WIDE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/stairs_wide.gltf")

const D_TORCH_MOUNTED: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/torch_mounted.gltf")
const D_BANNER_RED: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_red.gltf")
const D_BANNER_BLUE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_blue.gltf")
const D_BANNER_GREEN: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_green.gltf")
const D_BANNER_YELLOW: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_yellow.gltf")
const D_BANNER_WHITE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_white.gltf")
const D_BANNER_SHIELD_RED: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_shield_red.gltf")
const D_BANNER_SHIELD_BLUE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_shield_blue.gltf")
const D_BANNER_SHIELD_GREEN: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_shield_green.gltf")
const D_BANNER_SHIELD_YELLOW: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_shield_yellow.gltf")
const D_BANNER_SHIELD_WHITE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/banner_shield_white.gltf")

const D_SWORD_SHIELD_GOLD: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/sword_shield_gold.gltf")
const D_BARREL_SMALL_STACK: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/barrel_small_stack.gltf")
const D_RUBBLE_HALF: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/rubble_half.gltf")
const D_RUBBLE_LARGE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/rubble_large.gltf")
const D_CRATES_STACKED: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/crates_stacked.gltf")
const D_SHELVES: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/shelves.gltf")
const D_CANDLE_TRIPLE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/candle_triple.gltf")
const D_TABLE_ALTAR: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/table_small_decorated_A.gltf")
const D_BOTTLE_GREEN: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/bottle_A_green.gltf")

const TOP_DOWN_CAM_OFFSET: Vector3 = Vector3(0.0, 14.5, 6.36)
const TOP_DOWN_ANCHOR_Z_BIAS: float = -1.16
const TOP_DOWN_LOOK_AHEAD_Y: float = 0.85

const DUNGEON_BOUNDS_MIN: Vector2 = Vector2(-25.4, -25.4)
const DUNGEON_BOUNDS_MAX: Vector2 = Vector2(7.4, 17.4)

const LOW_SOUTH_WALL_SCALE_Y: float = 0.30
const DEFAULT_ROOM_AGGRO_RADIUS: float = 11.5

const FRAME_BORDER_DEFAULT: Color = Color(0.78, 0.60, 0.28, 0.96)
const FRAME_BG_DEFAULT: Color = Color(0.07, 0.08, 0.12, 0.88)
const FRAME_BORDER_PARRY: Color = Color(1.0, 0.88, 0.22, 1.0)
const FRAME_BG_PARRY: Color = Color(0.20, 0.15, 0.05, 0.92)
const FRAME_BORDER_GUARD: Color = Color(0.58, 0.82, 1.0, 1.0)
const FRAME_BG_GUARD: Color = Color(0.07, 0.13, 0.21, 0.90)

const ROOM_RECTS: Dictionary = {
	"entry": Rect2(-6.5, 9.5, 13.0, 9.0),
	"pillar": Rect2(-8.5, -7.5, 17.0, 15.0),
	"crypt": Rect2(-26.5, -5.5, 11.0, 11.0),
	"vault": Rect2(-8.5, -26.5, 17.0, 17.0),
}

# Complete Data-Driven 5-Floor Tower Configuration
const FLOOR_CONFIGS: Dictionary = {
	1: {
		"title": "Ancient Crypt",
		"subtitle": "The Sunken Vestibule",
		"boss_bar_title": "SKELETON CAPTAIN",
		"banner_hall": &"banner_red",
		"banner_vault": &"banner_shield_red",
		"ambient_color": Color(0.15, 0.20, 0.29, 1.0),
		"fog_color": Color(0.05, 0.07, 0.11, 1.0),
		"hall_torch_color": Color(1.0, 0.62, 0.22, 1.0),
		"vault_torch_a": Color(0.76, 0.34, 1.0, 1.0),
		"vault_torch_b": Color(1.0, 0.50, 0.16, 1.0),
		"has_healing_altar": false,
		"crypt_chest": {"gold": 55, "potions": 2, "rubies": 0, "rare": false, "prompt": "[F] Buka Peti Crypt"},
		"vault_chest": {"gold": 125, "potions": 2, "rubies": 1, "rare": true, "prompt": "[F] Buka Peti Emas"},
		"obstacles": [
			{"asset": &"pillar", "pos": Vector3(-3.8, 0.0, -2.8), "rot_y": 0.0, "scale": Vector3(0.88, 0.85, 0.88), "box_size": Vector3(1.70, 3.4, 1.35), "box_offset": Vector3(0.0, 1.7, 0.0)},
			{"asset": &"pillar", "pos": Vector3(3.8, 0.0, -2.8), "rot_y": 0.0, "scale": Vector3(0.88, 0.85, 0.88), "box_size": Vector3(1.70, 3.4, 1.35), "box_offset": Vector3(0.0, 1.7, 0.0)},
			{"asset": &"pillar", "pos": Vector3(-3.8, 0.0, 2.8), "rot_y": 0.0, "scale": Vector3(0.88, 0.85, 0.88), "box_size": Vector3(1.70, 3.4, 1.35), "box_offset": Vector3(0.0, 1.7, 0.0)},
			{"asset": &"pillar", "pos": Vector3(3.8, 0.0, 2.8), "rot_y": 0.0, "scale": Vector3(0.88, 0.85, 0.88), "box_size": Vector3(1.70, 3.4, 1.35), "box_offset": Vector3(0.0, 1.7, 0.0)},
			{"asset": &"pillar", "pos": Vector3(-4.2, 0.0, -18.0), "rot_y": 0.0, "scale": Vector3(0.92, 0.90, 0.92), "box_size": Vector3(1.78, 3.6, 1.40), "box_offset": Vector3(0.0, 1.8, 0.0)},
			{"asset": &"pillar", "pos": Vector3(4.2, 0.0, -18.0), "rot_y": 0.0, "scale": Vector3(0.92, 0.90, 0.92), "box_size": Vector3(1.78, 3.6, 1.40), "box_offset": Vector3(0.0, 1.8, 0.0)},
		],
		"traps": [
			{"pos": Vector3(-10.0, 0.0, 0.0), "phase_offset": 0.0, "idle": 2.0, "telegraph": 0.65, "active": 1.0},
			{"pos": Vector3(-14.0, 0.0, 0.0), "phase_offset": 1.8, "idle": 2.0, "telegraph": 0.65, "active": 1.0},
		],
		"encounters": [
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.WARRIOR_MELEE), "pos": Vector3(-2.4, 0.05, 1.2), "rot_y": 0.0, "use_crossbow": false, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.WARRIOR_MELEE), "pos": Vector3(2.4, 0.05, 0.8), "rot_y": 0.0, "use_crossbow": false, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.ROGUE_RANGED), "pos": Vector3(0.0, 0.05, -3.8), "rot_y": 0.0, "use_crossbow": true, "dormant": false},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.MAGE_MAGIC), "pos": Vector3(-22.0, 0.05, 0.0), "rot_y": -90.0, "use_crossbow": false, "dormant": true},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.MINION_MELEE), "pos": Vector3(-19.4, 0.05, -2.0), "rot_y": -90.0, "use_crossbow": false, "dormant": true},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.MINION_MELEE), "pos": Vector3(-19.4, 0.05, 2.0), "rot_y": -90.0, "use_crossbow": false, "dormant": true},
			{
				"room": &"vault",
				"arch": int(SkeletonEnemy.Archetype.CAPTAIN_BOSS),
				"pos": Vector3(0.0, 0.05, -19.8),
				"rot_y": 0.0,
				"dormant": true,
				"boss_name": "SKELETON CAPTAIN",
				"boss_model": &"warrior",
				"boss_main": &"axe",
				"boss_off": &"shield_large_a",
				"boss_kind": &"melee",
				"custom_hp": 200.0,
				"custom_scale": 1.25,
				"warcry_count": 2,
			},
			{"room": &"vault", "arch": int(SkeletonEnemy.Archetype.MAGE_MAGIC), "pos": Vector3(3.8, 0.05, -21.2), "rot_y": 15.0, "dormant": true},
			{"room": &"vault", "arch": int(SkeletonEnemy.Archetype.MINION_MELEE), "pos": Vector3(-3.6, 0.05, -18.6), "rot_y": -18.0, "dormant": true},
		],
	},
	2: {
		"title": "Ancient Crypt",
		"subtitle": "Hall of Crossfire",
		"boss_bar_title": "ARCANE WARDEN",
		"banner_hall": &"banner_blue",
		"banner_vault": &"banner_shield_blue",
		"ambient_color": Color(0.11, 0.19, 0.34, 1.0),
		"fog_color": Color(0.04, 0.07, 0.14, 1.0),
		"hall_torch_color": Color(0.42, 0.76, 1.0, 1.0),
		"vault_torch_a": Color(0.32, 0.68, 1.0, 1.0),
		"vault_torch_b": Color(0.76, 0.42, 1.0, 1.0),
		"has_healing_altar": false,
		"crypt_chest": {"gold": 80, "potions": 2, "rubies": 1, "rare": false, "prompt": "[F] Buka Peti Crypt"},
		"vault_chest": {"gold": 175, "potions": 2, "rubies": 1, "rare": true, "prompt": "[F] Buka Peti Emas"},
		"obstacles": [
			{"asset": &"pillar", "pos": Vector3(-4.2, 0.0, -3.2), "rot_y": 0.0, "scale": Vector3(0.86, 0.85, 0.86), "box_size": Vector3(1.65, 3.4, 1.32), "box_offset": Vector3(0.0, 1.7, 0.0)},
			{"asset": &"pillar", "pos": Vector3(4.2, 0.0, -3.2), "rot_y": 0.0, "scale": Vector3(0.86, 0.85, 0.86), "box_size": Vector3(1.65, 3.4, 1.32), "box_offset": Vector3(0.0, 1.7, 0.0)},
			{"asset": &"barrier_half", "pos": Vector3(-3.2, 0.0, 2.4), "rot_y": 0.0, "scale": Vector3(1.0, 1.0, 1.0), "box_size": Vector3(2.05, 1.15, 0.55), "box_offset": Vector3(1.0, 0.58, 0.0)},
			{"asset": &"barrier_half", "pos": Vector3(1.2, 0.0, 2.4), "rot_y": 0.0, "scale": Vector3(1.0, 1.0, 1.0), "box_size": Vector3(2.05, 1.15, 0.55), "box_offset": Vector3(1.0, 0.58, 0.0)},
			{"asset": &"barrier_half", "pos": Vector3(-1.0, 0.0, -2.5), "rot_y": 0.0, "scale": Vector3(1.0, 1.0, 1.0), "box_size": Vector3(2.05, 1.15, 0.55), "box_offset": Vector3(1.0, 0.58, 0.0)},
			{"asset": &"pillar", "pos": Vector3(-4.2, 0.0, -18.0), "rot_y": 0.0, "scale": Vector3(0.92, 0.90, 0.92), "box_size": Vector3(1.78, 3.6, 1.40), "box_offset": Vector3(0.0, 1.8, 0.0)},
			{"asset": &"pillar", "pos": Vector3(4.2, 0.0, -18.0), "rot_y": 0.0, "scale": Vector3(0.92, 0.90, 0.92), "box_size": Vector3(1.78, 3.6, 1.40), "box_offset": Vector3(0.0, 1.8, 0.0)},
		],
		"traps": [
			{"pos": Vector3(-10.0, 0.0, 0.0), "phase_offset": 0.0, "idle": 2.0, "telegraph": 0.65, "active": 1.0},
			{"pos": Vector3(-14.0, 0.0, 0.0), "phase_offset": 1.8, "idle": 2.0, "telegraph": 0.65, "active": 1.0},
			{"pos": Vector3(0.0, 0.0, 0.2), "phase_offset": 0.7, "idle": 1.9, "telegraph": 0.65, "active": 1.0},
		],
		"encounters": [
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.WARRIOR_MELEE), "pos": Vector3(0.0, 0.05, 2.6), "rot_y": 0.0, "hp_mult": 1.10, "dmg_mult": 1.10, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.ROGUE_RANGED), "pos": Vector3(-4.6, 0.05, -0.8), "rot_y": -18.0, "use_crossbow": true, "hp_mult": 1.10, "dmg_mult": 1.10, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.ROGUE_RANGED), "pos": Vector3(4.6, 0.05, -0.8), "rot_y": 18.0, "use_crossbow": true, "hp_mult": 1.10, "dmg_mult": 1.10, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.MAGE_MAGIC), "pos": Vector3(-2.6, 0.05, -4.4), "rot_y": -10.0, "hp_mult": 1.10, "dmg_mult": 1.10, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.MAGE_MAGIC), "pos": Vector3(2.6, 0.05, -4.4), "rot_y": 10.0, "hp_mult": 1.10, "dmg_mult": 1.10, "dormant": false},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.ROGUE_RANGED), "pos": Vector3(-20.4, 0.05, -2.4), "rot_y": -90.0, "use_crossbow": true, "hp_mult": 1.10, "dmg_mult": 1.10, "dormant": true},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.ROGUE_RANGED), "pos": Vector3(-20.4, 0.05, 2.4), "rot_y": -90.0, "use_crossbow": true, "hp_mult": 1.10, "dmg_mult": 1.10, "dormant": true},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.MAGE_MAGIC), "pos": Vector3(-22.2, 0.05, 0.0), "rot_y": -90.0, "hp_mult": 1.10, "dmg_mult": 1.10, "dormant": true},
			{
				"room": &"vault",
				"arch": int(SkeletonEnemy.Archetype.CAPTAIN_BOSS),
				"pos": Vector3(0.0, 0.05, -20.2),
				"rot_y": 0.0,
				"dormant": true,
				"boss_name": "ARCANE WARDEN",
				"boss_model": &"mage",
				"boss_main": &"staff",
				"boss_off": &"none",
				"boss_kind": &"magic",
				"custom_hp": 230.0,
				"custom_scale": 1.25,
				"dmg_mult": 1.12,
				"warcry_count": 2,
			},
			{"room": &"vault", "arch": int(SkeletonEnemy.Archetype.ROGUE_RANGED), "pos": Vector3(-4.2, 0.05, -22.2), "rot_y": -20.0, "use_crossbow": true, "hp_mult": 1.10, "dmg_mult": 1.10, "dormant": true},
			{"room": &"vault", "arch": int(SkeletonEnemy.Archetype.ROGUE_RANGED), "pos": Vector3(4.2, 0.05, -22.2), "rot_y": 20.0, "use_crossbow": true, "hp_mult": 1.10, "dmg_mult": 1.10, "dormant": true},
		],
	},
	3: {
		"title": "Ancient Crypt",
		"subtitle": "The Gauntlet of Spikes",
		"boss_bar_title": "TWIN EXECUTIONERS",
		"banner_hall": &"banner_green",
		"banner_vault": &"banner_shield_green",
		"ambient_color": Color(0.10, 0.22, 0.16, 1.0),
		"fog_color": Color(0.035, 0.08, 0.06, 1.0),
		"hall_torch_color": Color(0.45, 0.96, 0.48, 1.0),
		"vault_torch_a": Color(0.32, 0.96, 0.56, 1.0),
		"vault_torch_b": Color(1.0, 0.56, 0.18, 1.0),
		"has_healing_altar": false,
		"crypt_chest": {"gold": 100, "potions": 3, "rubies": 1, "rare": false, "prompt": "[F] Buka Peti Crypt"},
		"vault_chest": {"gold": 220, "potions": 2, "rubies": 1, "rare": true, "prompt": "[F] Buka Peti Emas"},
		"obstacles": [
			{"asset": &"pillar", "pos": Vector3(-5.0, 0.0, -3.6), "rot_y": 0.0, "scale": Vector3(0.86, 0.85, 0.86), "box_size": Vector3(1.65, 3.4, 1.32), "box_offset": Vector3(0.0, 1.7, 0.0)},
			{"asset": &"pillar", "pos": Vector3(5.0, 0.0, -3.6), "rot_y": 0.0, "scale": Vector3(0.86, 0.85, 0.86), "box_size": Vector3(1.65, 3.4, 1.32), "box_offset": Vector3(0.0, 1.7, 0.0)},
			{"asset": &"pillar", "pos": Vector3(-5.0, 0.0, 3.6), "rot_y": 0.0, "scale": Vector3(0.86, 0.85, 0.86), "box_size": Vector3(1.65, 3.4, 1.32), "box_offset": Vector3(0.0, 1.7, 0.0)},
			{"asset": &"pillar", "pos": Vector3(5.0, 0.0, 3.6), "rot_y": 0.0, "scale": Vector3(0.86, 0.85, 0.86), "box_size": Vector3(1.65, 3.4, 1.32), "box_offset": Vector3(0.0, 1.7, 0.0)},
			{"asset": &"rubble_large", "pos": Vector3(6.2, 0.0, -13.2), "rot_y": 14.0, "scale": Vector3(0.42, 0.42, 0.42), "box_size": Vector3(2.8, 1.5, 1.3), "box_offset": Vector3(0.0, 0.75, 0.0)},
			{"asset": &"pillar", "pos": Vector3(-4.0, 0.0, -18.0), "rot_y": 0.0, "scale": Vector3(0.92, 0.90, 0.92), "box_size": Vector3(1.78, 3.6, 1.40), "box_offset": Vector3(0.0, 1.8, 0.0)},
			{"asset": &"pillar", "pos": Vector3(4.0, 0.0, -18.0), "rot_y": 0.0, "scale": Vector3(0.92, 0.90, 0.92), "box_size": Vector3(1.78, 3.6, 1.40), "box_offset": Vector3(0.0, 1.8, 0.0)},
		],
		"traps": [
			{"pos": Vector3(-10.0, 0.0, 0.0), "phase_offset": 0.0, "idle": 2.0, "telegraph": 0.65, "active": 1.0},
			{"pos": Vector3(-14.0, 0.0, 0.0), "phase_offset": 1.8, "idle": 2.0, "telegraph": 0.65, "active": 1.0},
			{"pos": Vector3(-3.2, 0.0, 0.2), "phase_offset": 0.0, "idle": 1.8, "telegraph": 0.65, "active": 1.0},
			{"pos": Vector3(0.0, 0.0, -2.4), "phase_offset": 1.15, "idle": 1.8, "telegraph": 0.65, "active": 1.0},
			{"pos": Vector3(3.2, 0.0, 0.2), "phase_offset": 2.30, "idle": 1.8, "telegraph": 0.65, "active": 1.0},
		],
		"encounters": [
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.MINION_MELEE), "pos": Vector3(-2.6, 0.05, 2.2), "rot_y": 0.0, "hp_mult": 1.25, "dmg_mult": 1.25, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.MINION_MELEE), "pos": Vector3(0.0, 0.05, 1.4), "rot_y": 0.0, "hp_mult": 1.25, "dmg_mult": 1.25, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.MINION_MELEE), "pos": Vector3(2.6, 0.05, 2.2), "rot_y": 0.0, "hp_mult": 1.25, "dmg_mult": 1.25, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.WARRIOR_MELEE), "pos": Vector3(-2.8, 0.05, -4.0), "rot_y": 0.0, "hp_mult": 1.25, "dmg_mult": 1.25, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.WARRIOR_MELEE), "pos": Vector3(2.8, 0.05, -4.0), "rot_y": 0.0, "hp_mult": 1.25, "dmg_mult": 1.25, "dormant": false},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.MINION_MELEE), "pos": Vector3(-19.0, 0.05, -2.2), "rot_y": -90.0, "hp_mult": 1.25, "dmg_mult": 1.25, "dormant": true},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.MINION_MELEE), "pos": Vector3(-19.0, 0.05, 2.2), "rot_y": -90.0, "hp_mult": 1.25, "dmg_mult": 1.25, "dormant": true},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.MINION_MELEE), "pos": Vector3(-21.2, 0.05, 0.0), "rot_y": -90.0, "hp_mult": 1.25, "dmg_mult": 1.25, "dormant": true},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.WARRIOR_MELEE), "pos": Vector3(-22.5, 0.05, -1.6), "rot_y": -90.0, "hp_mult": 1.25, "dmg_mult": 1.25, "dormant": true},
			{
				"room": &"vault",
				"arch": int(SkeletonEnemy.Archetype.CAPTAIN_BOSS),
				"pos": Vector3(-2.1, 0.05, -20.2),
				"rot_y": -10.0,
				"dormant": true,
				"boss_name": "EXECUTIONER ALPHA",
				"boss_model": &"warrior",
				"boss_main": &"axe",
				"boss_off": &"none",
				"boss_kind": &"melee",
				"custom_hp": 190.0,
				"custom_scale": 1.18,
				"dmg_mult": 1.25,
				"warcry_count": 2,
			},
			{
				"room": &"vault",
				"arch": int(SkeletonEnemy.Archetype.CAPTAIN_BOSS),
				"pos": Vector3(2.1, 0.05, -20.2),
				"rot_y": 10.0,
				"dormant": true,
				"boss_name": "EXECUTIONER OMEGA",
				"boss_model": &"warrior",
				"boss_main": &"axe",
				"boss_off": &"none",
				"boss_kind": &"melee",
				"custom_hp": 190.0,
				"custom_scale": 1.18,
				"dmg_mult": 1.25,
				"warcry_count": 2,
			},
		],
	},
	4: {
		"title": "Ancient Crypt",
		"subtitle": "Sanctum of Shadows",
		"boss_bar_title": "ROYAL BONE GUARD",
		"banner_hall": &"banner_yellow",
		"banner_vault": &"banner_shield_yellow",
		"ambient_color": Color(0.22, 0.19, 0.11, 1.0),
		"fog_color": Color(0.08, 0.06, 0.035, 1.0),
		"hall_torch_color": Color(1.0, 0.80, 0.28, 1.0),
		"vault_torch_a": Color(1.0, 0.78, 0.22, 1.0),
		"vault_torch_b": Color(0.84, 0.34, 1.0, 1.0),
		"has_healing_altar": false,
		"crypt_chest": {"gold": 125, "potions": 3, "rubies": 1, "rare": false, "prompt": "[F] Buka Peti Crypt"},
		"vault_chest": {"gold": 270, "potions": 3, "rubies": 2, "rare": true, "prompt": "[F] Buka Peti Emas"},
		"obstacles": [
			{"asset": &"pillar", "pos": Vector3(-3.8, 0.0, -2.8), "rot_y": 0.0, "scale": Vector3(0.88, 0.85, 0.88), "box_size": Vector3(1.70, 3.4, 1.35), "box_offset": Vector3(0.0, 1.7, 0.0)},
			{"asset": &"pillar", "pos": Vector3(3.8, 0.0, -2.8), "rot_y": 0.0, "scale": Vector3(0.88, 0.85, 0.88), "box_size": Vector3(1.70, 3.4, 1.35), "box_offset": Vector3(0.0, 1.7, 0.0)},
			{"asset": &"barrier_half", "pos": Vector3(-1.0, 0.0, 2.8), "rot_y": 0.0, "scale": Vector3(1.0, 1.0, 1.0), "box_size": Vector3(2.05, 1.15, 0.55), "box_offset": Vector3(1.0, 0.58, 0.0)},
			{"asset": &"rubble_large", "pos": Vector3(-5.8, 0.0, 3.8), "rot_y": 24.0, "scale": Vector3(0.38, 0.38, 0.38), "box_size": Vector3(2.5, 1.4, 1.2), "box_offset": Vector3(0.0, 0.7, 0.0)},
			{"asset": &"pillar", "pos": Vector3(-4.2, 0.0, -18.0), "rot_y": 0.0, "scale": Vector3(0.92, 0.90, 0.92), "box_size": Vector3(1.78, 3.6, 1.40), "box_offset": Vector3(0.0, 1.8, 0.0)},
			{"asset": &"pillar", "pos": Vector3(4.2, 0.0, -18.0), "rot_y": 0.0, "scale": Vector3(0.92, 0.90, 0.92), "box_size": Vector3(1.78, 3.6, 1.40), "box_offset": Vector3(0.0, 1.8, 0.0)},
			{"asset": &"barrier_half", "pos": Vector3(-1.0, 0.0, -14.2), "rot_y": 0.0, "scale": Vector3(1.0, 1.0, 1.0), "box_size": Vector3(2.05, 1.15, 0.55), "box_offset": Vector3(1.0, 0.58, 0.0)},
		],
		"traps": [
			{"pos": Vector3(-10.0, 0.0, 0.0), "phase_offset": 0.0, "idle": 2.0, "telegraph": 0.65, "active": 1.0},
			{"pos": Vector3(-14.0, 0.0, 0.0), "phase_offset": 1.8, "idle": 2.0, "telegraph": 0.65, "active": 1.0},
			{"pos": Vector3(-3.6, 0.0, 0.4), "phase_offset": 0.4, "idle": 1.8, "telegraph": 0.65, "active": 1.0},
			{"pos": Vector3(3.6, 0.0, 0.4), "phase_offset": 2.1, "idle": 1.8, "telegraph": 0.65, "active": 1.0},
		],
		"encounters": [
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.WARRIOR_MELEE), "pos": Vector3(0.0, 0.05, 0.6), "rot_y": 0.0, "hp_mult": 1.40, "dmg_mult": 1.40, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.ROGUE_RANGED), "pos": Vector3(-4.8, 0.05, -0.6), "rot_y": -15.0, "use_crossbow": true, "hp_mult": 1.40, "dmg_mult": 1.40, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.MAGE_MAGIC), "pos": Vector3(4.8, 0.05, -0.6), "rot_y": 15.0, "hp_mult": 1.40, "dmg_mult": 1.40, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.MINION_MELEE), "pos": Vector3(-2.4, 0.05, -4.4), "rot_y": 0.0, "hp_mult": 1.40, "dmg_mult": 1.40, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.MINION_MELEE), "pos": Vector3(2.4, 0.05, -4.4), "rot_y": 0.0, "hp_mult": 1.40, "dmg_mult": 1.40, "dormant": false},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.WARRIOR_MELEE), "pos": Vector3(-19.5, 0.05, 0.0), "rot_y": -90.0, "hp_mult": 1.40, "dmg_mult": 1.40, "dormant": true},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.MAGE_MAGIC), "pos": Vector3(-22.2, 0.05, -1.8), "rot_y": -90.0, "hp_mult": 1.40, "dmg_mult": 1.40, "dormant": true},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.MINION_MELEE), "pos": Vector3(-20.4, 0.05, 2.4), "rot_y": -90.0, "hp_mult": 1.40, "dmg_mult": 1.40, "dormant": true},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.MINION_MELEE), "pos": Vector3(-22.0, 0.05, 2.6), "rot_y": -90.0, "hp_mult": 1.40, "dmg_mult": 1.40, "dormant": true},
			{
				"room": &"vault",
				"arch": int(SkeletonEnemy.Archetype.CAPTAIN_BOSS),
				"pos": Vector3(0.0, 0.05, -20.0),
				"rot_y": 0.0,
				"dormant": true,
				"boss_name": "ROYAL BONE GUARD",
				"boss_model": &"warrior",
				"boss_main": &"blade",
				"boss_off": &"shield_large_b",
				"boss_kind": &"melee",
				"custom_hp": 320.0,
				"custom_scale": 1.28,
				"dmg_mult": 1.40,
				"warcry_count": 3,
			},
			{"room": &"vault", "arch": int(SkeletonEnemy.Archetype.MAGE_MAGIC), "pos": Vector3(-4.2, 0.05, -21.8), "rot_y": -20.0, "hp_mult": 1.40, "dmg_mult": 1.40, "dormant": true},
			{"room": &"vault", "arch": int(SkeletonEnemy.Archetype.MAGE_MAGIC), "pos": Vector3(4.2, 0.05, -21.8), "rot_y": 20.0, "hp_mult": 1.40, "dmg_mult": 1.40, "dormant": true},
		],
	},
	5: {
		"title": "Ancient Crypt",
		"subtitle": "Throne of the Overlord",
		"boss_bar_title": "CRYPT OVERLORD",
		"banner_hall": &"banner_white",
		"banner_vault": &"banner_shield_yellow",
		"ambient_color": Color(0.18, 0.14, 0.24, 1.0),
		"fog_color": Color(0.06, 0.04, 0.09, 1.0),
		"hall_torch_color": Color(0.92, 0.90, 1.0, 1.0),
		"vault_torch_a": Color(1.0, 0.36, 0.22, 1.0),
		"vault_torch_b": Color(0.92, 0.72, 1.0, 1.0),
		"has_healing_altar": true,
		"crypt_chest": {"gold": 160, "potions": 3, "rubies": 1, "rare": false, "prompt": "[F] Buka Peti Crypt"},
		"vault_chest": {"gold": 350, "potions": 3, "rubies": 2, "rare": true, "prompt": "[F] Buka Peti Emas Agung"},
		"obstacles": [
			{"asset": &"pillar", "pos": Vector3(-3.8, 0.0, -2.8), "rot_y": 0.0, "scale": Vector3(0.88, 0.85, 0.88), "box_size": Vector3(1.70, 3.4, 1.35), "box_offset": Vector3(0.0, 1.7, 0.0)},
			{"asset": &"pillar", "pos": Vector3(3.8, 0.0, -2.8), "rot_y": 0.0, "scale": Vector3(0.88, 0.85, 0.88), "box_size": Vector3(1.70, 3.4, 1.35), "box_offset": Vector3(0.0, 1.7, 0.0)},
			{"asset": &"pillar", "pos": Vector3(-3.8, 0.0, 2.8), "rot_y": 0.0, "scale": Vector3(0.88, 0.85, 0.88), "box_size": Vector3(1.70, 3.4, 1.35), "box_offset": Vector3(0.0, 1.7, 0.0)},
			{"asset": &"pillar", "pos": Vector3(3.8, 0.0, 2.8), "rot_y": 0.0, "scale": Vector3(0.88, 0.85, 0.88), "box_size": Vector3(1.70, 3.4, 1.35), "box_offset": Vector3(0.0, 1.7, 0.0)},
			# 4 Tactical Pillars in Vault Arena for dodging & wall-crash stunning the Crypt Overlord!
			{"asset": &"pillar", "pos": Vector3(-4.2, 0.0, -14.8), "rot_y": 0.0, "scale": Vector3(0.92, 0.90, 0.92), "box_size": Vector3(1.78, 3.6, 1.40), "box_offset": Vector3(0.0, 1.8, 0.0)},
			{"asset": &"pillar", "pos": Vector3(4.2, 0.0, -14.8), "rot_y": 0.0, "scale": Vector3(0.92, 0.90, 0.92), "box_size": Vector3(1.78, 3.6, 1.40), "box_offset": Vector3(0.0, 1.8, 0.0)},
			{"asset": &"pillar", "pos": Vector3(-4.2, 0.0, -21.0), "rot_y": 0.0, "scale": Vector3(0.92, 0.90, 0.92), "box_size": Vector3(1.78, 3.6, 1.40), "box_offset": Vector3(0.0, 1.8, 0.0)},
			{"asset": &"pillar", "pos": Vector3(4.2, 0.0, -21.0), "rot_y": 0.0, "scale": Vector3(0.92, 0.90, 0.92), "box_size": Vector3(1.78, 3.6, 1.40), "box_offset": Vector3(0.0, 1.8, 0.0)},
		],
		"traps": [
			{"pos": Vector3(-10.0, 0.0, 0.0), "phase_offset": 0.0, "idle": 2.0, "telegraph": 0.65, "active": 1.0},
			{"pos": Vector3(-14.0, 0.0, 0.0), "phase_offset": 1.8, "idle": 2.0, "telegraph": 0.65, "active": 1.0},
			{"pos": Vector3(0.0, 0.0, 0.0), "phase_offset": 0.5, "idle": 1.75, "telegraph": 0.65, "active": 1.0},
		],
		"encounters": [
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.WARRIOR_MELEE), "pos": Vector3(-2.0, 0.05, 1.2), "rot_y": 0.0, "hp_mult": 1.50, "dmg_mult": 1.50, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.WARRIOR_MELEE), "pos": Vector3(2.0, 0.05, 1.2), "rot_y": 0.0, "hp_mult": 1.50, "dmg_mult": 1.50, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.ROGUE_RANGED), "pos": Vector3(-4.2, 0.05, -4.2), "rot_y": -12.0, "use_crossbow": true, "hp_mult": 1.50, "dmg_mult": 1.50, "dormant": false},
			{"room": &"pillar", "arch": int(SkeletonEnemy.Archetype.MAGE_MAGIC), "pos": Vector3(4.2, 0.05, -4.2), "rot_y": 12.0, "hp_mult": 1.50, "dmg_mult": 1.50, "dormant": false},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.MAGE_MAGIC), "pos": Vector3(-22.2, 0.05, 0.0), "rot_y": -90.0, "hp_mult": 1.50, "dmg_mult": 1.50, "dormant": true},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.ROGUE_RANGED), "pos": Vector3(-20.4, 0.05, -2.4), "rot_y": -90.0, "use_crossbow": true, "hp_mult": 1.50, "dmg_mult": 1.50, "dormant": true},
			{"room": &"crypt", "arch": int(SkeletonEnemy.Archetype.MINION_MELEE), "pos": Vector3(-19.2, 0.05, 2.0), "rot_y": -90.0, "hp_mult": 1.50, "dmg_mult": 1.50, "dormant": true},
			{
				"room": &"vault",
				"arch": int(SkeletonEnemy.Archetype.CAPTAIN_BOSS),
				"pos": Vector3(0.0, 0.05, -20.2),
				"rot_y": 0.0,
				"dormant": true,
				"boss_name": "CRYPT OVERLORD",
				"boss_model": &"warrior",
				"boss_main": &"axe",
				"boss_off": &"shield_large_b",
				"boss_kind": &"melee",
				"custom_hp": 420.0,
				"custom_scale": 1.45,
				"dmg_mult": 1.50,
				"warcry_count": 3,
			},
			{"room": &"vault", "arch": int(SkeletonEnemy.Archetype.MAGE_MAGIC), "pos": Vector3(2.8, 0.05, -23.2), "rot_y": 15.0, "hp_mult": 1.50, "dmg_mult": 1.50, "dormant": true},
			{"room": &"vault", "arch": int(SkeletonEnemy.Archetype.WARRIOR_MELEE), "pos": Vector3(-2.8, 0.05, -22.8), "rot_y": -15.0, "hp_mult": 1.50, "dmg_mult": 1.50, "dormant": true},
		],
	},
}

var current_floor: int = 1
var _floor_config: Dictionary = {}
var _is_floor_transitioning: bool = false

var _world_env: WorldEnvironment = null
var _nav_region: NavigationRegion3D = null
var _floor_and_walls_root: Node3D = null
var _dynamic_obstacles_root: Node3D = null
var _room1_root: Node3D = null
var _room2_root: Node3D = null
var _room3_root: Node3D = null
var _room4_root: Node3D = null
var _traps_root: Node3D = null
var _atmosphere_root: Node3D = null
var _companions_container: Node3D = null
var _enemies_container: Node3D = null

# Dynamic themed nodes (banners & lights updated per floor)
var _hall_banners_root: Node3D = null
var _vault_banners_root: Node3D = null
var _hall_torch_lights: Array[OmniLight3D] = []
var _hall_torch_flames: Array[MeshInstance3D] = []
var _vault_torch_lights_a: Array[OmniLight3D] = []
var _vault_torch_flames_a: Array[MeshInstance3D] = []
var _vault_torch_lights_b: Array[OmniLight3D] = []
var _vault_torch_flames_b: Array[MeshInstance3D] = []

# Floor 5 Entry Hall Healing Altar
var _healing_altar_root: Node3D = null
var _healing_altar_light: OmniLight3D = null
var _healing_altar_ring: MeshInstance3D = null
var _healing_altar_prompt_root: Node3D = null
var _healing_altar_used: bool = false
var _healing_altar_in_range: bool = false

var _side_crypt_chest: InteractableChest = null
var _vault_gold_chest: InteractableChest = null
var _exit_forest_portal: SceneTransitionPortal = null
var _return_oakvale_portal: SceneTransitionPortal = null

# Room 2 -> Room 4 Iron Gate state
var _iron_gate_visual: Node3D = null
var _iron_gate_blocker: StaticBody3D = null
var _iron_gate_shape: CollisionShape3D = null
var _iron_gate_open: bool = false
var _iron_gate_tween: Tween = null
var _gate_torch_tweens: Array[Tween] = []
var _gate_torch_lights: Array[OmniLight3D] = []
var _gate_torch_flames: Array[MeshInstance3D] = []

# Room progression state
var _crypt_squad_activated: bool = false
var _vault_squad_activated: bool = false
var _vault_cleared: bool = false
var _tower_conquered_shown: bool = false

# Next Floor / Restart Stairs Trigger
var _next_floor_trigger_root: Node3D = null
var _next_floor_beacon_ring: MeshInstance3D = null
var _next_floor_title_label: Label3D = null
var _next_floor_prompt_root: Node3D = null
var _next_floor_prompt_label: Label3D = null
var _next_floor_prompt_diamond: MeshInstance3D = null
var _next_floor_player_in_range: bool = false
var _next_floor_toast_cooldown: float = 0.0

var _flicker_lights: Array[Dictionary] = []
var _flicker_time: float = 0.0
var _spike_traps: Array[DungeonSpikeTrap] = []

var _player: Player25D = null
var _camera: Camera25D = null
var _camera_follow_anchor: Node3D = null
var _active_companion_nodes: Array[CompanionAlly] = []
var _ai_active: bool = true
var _room_enemies: Dictionary = {
	&"pillar": [],
	&"crypt": [],
	&"vault": [],
}
var _current_boss_list: Array[SkeletonEnemy] = []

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

# Top-Center Boss Health Bar HUD
var _boss_hud_panel: PanelContainer = null
var _boss_name_label: Label = null
var _boss_status_label: Label = null
var _boss_hp_bar: ProgressBar = null
var _boss_hp_delay_bar: ProgressBar = null
var _boss_hp_delay_tween: Tween = null
var _boss_hp_value_label: Label = null
var _last_boss_hp_sum: float = 0.0

# Victory Banner (TOWER CONQUERED!)
var _victory_banner_panel: PanelContainer = null
var _victory_banner_tween: Tween = null

var _interact_prompt_panel: PanelContainer = null
var _interact_prompt_label: Label = null
var _active_prompt_sources: Dictionary = {}

# Overlays
var _backpack_overlay: BackpackUI = null
var _pause_menu: PauseMenuUI = null
var _guild_overlay: Control = null
var _guild_modal_panel: PanelContainer = null
var _guild_class_grid: GridContainer = null
var _guild_party_header_label: Label = null
var _guild_order_btn: Button = null
var _guild_clear_btn: Button = null
var _guild_class_buttons: Dictionary = {}
var _guild_recruit_buttons: Dictionary = {}
var _guild_dismiss_buttons: Dictionary = {}
var _guild_count_labels: Dictionary = {}
var _guild_slot_labels: Array[Label] = []
var _guild_slot_dismiss_btns: Array[Button] = []

# Hidden Debug Panel ([F1])
var _debug_panel: PanelContainer = null
var _debug_title_label: Label = null
var _debug_profile_label: Label = null
var _debug_shield_label: Label = null
var _debug_badge_label: Label = null
var _debug_phase_label: Label = null
var _debug_ai_label: Label = null


func _ready() -> void:
	PartyManager.consume_next_spawn_point(&"crypt_entrance")
	_resolve_scene_containers()
	_build_dungeon_architecture()
	_build_room1_entry_hall()
	_build_room2_pillar_hall()
	_build_room3_side_crypt()
	_build_room4_vault_arena()
	_build_healing_altar()
	_populate_atmosphere_dust_motes()
	_build_next_floor_stairs_trigger()
	_spawn_player_and_camera()
	_build_hud()

	PartyManager.companions_changed.connect(_on_party_companions_changed)
	PartyManager.command_mode_changed.connect(_on_party_command_mode_changed)
	PartyManager.tower_floor_cleared.connect(_on_tower_floor_cleared)
	InventoryManager.gold_changed.connect(_on_inventory_gold_changed)
	InventoryManager.inventory_changed.connect(_on_inventory_slots_changed)
	InventoryManager.equipment_changed.connect(_on_inventory_equipment_changed)
	InventoryManager.loot_notified.connect(_on_inventory_loot_notified)

	_apply_floor_setup(1, false)
	_sync_companions_in_map(false)
	_update_command_badge(false)
	_refresh_hud_gold_and_bag(false)
	SceneTransitionPortal.play_arrival_fade_in(self, 0.30)


func _process(delta: float) -> void:
	_update_fire_light_flicker(delta)
	_update_camera_follow_anchor()
	_update_room_aggro_triggers()
	_update_healing_altar(delta)
	_update_next_floor_trigger(delta)
	_update_boss_hud_visibility()
	_update_zone_banner()
	if _next_floor_toast_cooldown > 0.0:
		_next_floor_toast_cooldown = maxf(0.0, _next_floor_toast_cooldown - delta)


func _unhandled_input(event: InputEvent) -> void:
	if _pause_menu != null and _pause_menu.is_menu_open():
		return
	if _is_floor_transitioning:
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
			elif OS.is_debug_build() and kev.physical_keycode == KEY_N and not _is_any_modal_open():
				var next_f: int = 1 if current_floor >= PartyManager.MAX_TOWER_FLOOR else (current_floor + 1)
				_transition_to_floor(next_f, false, true)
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

	if event.is_action_pressed(&"interact"):
		if _healing_altar_in_range and (not _healing_altar_used) and _healing_altar_root != null and _healing_altar_root.visible:
			_use_healing_altar()
			get_viewport().set_input_as_handled()
			return
		if _next_floor_player_in_range and _vault_cleared:
			_on_next_floor_stairs_interacted()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed(&"toggle_ai"):
		_ai_active = not _ai_active
		for child: Node in _enemies_container.get_children():
			if child is SkeletonEnemy:
				(child as SkeletonEnemy).ai_enabled = _ai_active
		_update_ai_label()
	elif OS.is_debug_build() and event.is_action_pressed(&"respawn_enemies"):
		_transition_to_floor(current_floor, true, false)


func _resolve_scene_containers() -> void:
	_world_env = get_node_or_null("WorldEnvironment") as WorldEnvironment
	_nav_region = get_node_or_null("NavigationRegion3D") as NavigationRegion3D
	_floor_and_walls_root = _nav_region.get_node_or_null("FloorAndWalls") as Node3D
	_dynamic_obstacles_root = _nav_region.get_node_or_null("DynamicObstacles") as Node3D
	if _dynamic_obstacles_root == null:
		_dynamic_obstacles_root = Node3D.new()
		_dynamic_obstacles_root.name = "DynamicObstacles"
		_nav_region.add_child(_dynamic_obstacles_root)

	_room1_root = _nav_region.get_node_or_null("Room1_EntryHall") as Node3D
	_room2_root = _nav_region.get_node_or_null("Room2_PillarHall") as Node3D
	_room3_root = _nav_region.get_node_or_null("Room3_SideCrypt") as Node3D
	_room4_root = _nav_region.get_node_or_null("Room4_VaultArena") as Node3D
	_traps_root = get_node_or_null("Traps") as Node3D
	_atmosphere_root = get_node_or_null("AtmosphereFX") as Node3D
	_companions_container = get_node_or_null("Companions") as Node3D
	_enemies_container = get_node_or_null("Enemies") as Node3D

	_side_crypt_chest = _room3_root.get_node_or_null("SideCryptChest") as InteractableChest
	_vault_gold_chest = _room4_root.get_node_or_null("VaultGoldChest") as InteractableChest
	_exit_forest_portal = get_node_or_null("ExitForestPortal") as SceneTransitionPortal
	_return_oakvale_portal = get_node_or_null("ReturnOakvalePortal") as SceneTransitionPortal
	if is_instance_valid(_return_oakvale_portal):
		_return_oakvale_portal.visible = false
		_return_oakvale_portal.process_mode = Node.PROCESS_MODE_DISABLED

	_hall_banners_root = Node3D.new()
	_hall_banners_root.name = "DynamicHallBanners"
	_room1_root.add_child(_hall_banners_root)

	_vault_banners_root = Node3D.new()
	_vault_banners_root.name = "DynamicVaultBanners"
	_room4_root.add_child(_vault_banners_root)


# =============================================================================
# SHARED ASSET LOOKUPS
# =============================================================================
func _get_banner_scene(banner_id: StringName) -> PackedScene:
	match banner_id:
		&"banner_blue":
			return D_BANNER_BLUE
		&"banner_green":
			return D_BANNER_GREEN
		&"banner_yellow":
			return D_BANNER_YELLOW
		&"banner_white":
			return D_BANNER_WHITE
		&"banner_shield_blue":
			return D_BANNER_SHIELD_BLUE
		&"banner_shield_green":
			return D_BANNER_SHIELD_GREEN
		&"banner_shield_yellow":
			return D_BANNER_SHIELD_YELLOW
		&"banner_shield_white":
			return D_BANNER_SHIELD_WHITE
		&"banner_shield_red":
			return D_BANNER_SHIELD_RED
		_:
			return D_BANNER_RED


func _get_obstacle_scene(asset_id: StringName) -> PackedScene:
	match asset_id:
		&"barrier_half":
			return D_BARRIER_HALF
		&"rubble_large":
			return D_RUBBLE_LARGE
		&"rubble_half":
			return D_RUBBLE_HALF
		&"crates_stacked":
			return D_CRATES_STACKED
		_:
			return D_PILLAR_DEC


# =============================================================================
# STATIC DUNGEON SHELL (4 ROOMS, LOW +Z WALLS, STAIRS, TORCHES)
# =============================================================================
func _build_dungeon_architecture() -> void:
	_add_floor_collider("FloorRoom1", Vector3(0.0, -0.25, 14.0), Vector3(12.2, 0.5, 8.2))
	_add_floor_collider("FloorConn12", Vector3(0.0, -0.25, 8.5), Vector3(4.2, 0.5, 3.2))
	_add_floor_collider("FloorRoom2", Vector3(0.0, -0.25, 0.0), Vector3(16.2, 0.5, 14.2))
	_add_floor_collider("FloorConn23", Vector3(-12.0, -0.25, 0.0), Vector3(8.2, 0.5, 4.2))
	_add_floor_collider("FloorRoom3", Vector3(-21.0, -0.25, 0.0), Vector3(10.2, 0.5, 10.2))
	_add_floor_collider("FloorConn24", Vector3(0.0, -0.25, -8.5), Vector3(4.2, 0.5, 3.2))
	_add_floor_collider("FloorRoom4", Vector3(0.0, -0.25, -18.0), Vector3(16.2, 0.5, 16.2))

	var sub_mat: StandardMaterial3D = StandardMaterial3D.new()
	sub_mat.albedo_color = Color(0.045, 0.050, 0.068, 1.0)
	sub_mat.roughness = 0.96
	sub_mat.metallic_specular = 0.08
	_add_visual_slab(_floor_and_walls_root, Vector3(0.0, -0.14, 14.0), Vector3(12.4, 0.12, 8.4), sub_mat)
	_add_visual_slab(_floor_and_walls_root, Vector3(0.0, -0.14, 0.0), Vector3(16.4, 0.12, 14.4), sub_mat)
	_add_visual_slab(_floor_and_walls_root, Vector3(-21.0, -0.14, 0.0), Vector3(10.4, 0.12, 10.4), sub_mat)
	_add_visual_slab(_floor_and_walls_root, Vector3(0.0, -0.14, -18.0), Vector3(16.4, 0.12, 16.4), sub_mat)
	_add_visual_slab(_floor_and_walls_root, Vector3(-12.0, -0.14, 0.0), Vector3(8.4, 0.12, 4.4), sub_mat)
	_add_visual_slab(_floor_and_walls_root, Vector3(0.0, -0.14, 8.5), Vector3(4.4, 0.12, 3.4), sub_mat)
	_add_visual_slab(_floor_and_walls_root, Vector3(0.0, -0.14, -8.5), Vector3(4.4, 0.12, 3.4), sub_mat)

	# Room 1: Entry Hall X[-6, 6], Z[10, 18]
	_add_wall_collider("R1_South", Vector3(0.0, 0.6, 18.25), Vector3(12.8, 1.2, 0.6))
	_add_wall_collider("R1_East", Vector3(6.25, 2.0, 14.0), Vector3(0.6, 4.0, 8.6))
	_add_wall_collider("R1_West_N", Vector3(-6.25, 2.0, 11.0), Vector3(0.6, 4.0, 2.4))
	_add_wall_collider("R1_West_S", Vector3(-6.25, 2.0, 17.0), Vector3(0.6, 4.0, 2.4))
	_add_wall_collider("R1_West_StairEnd", Vector3(-6.85, 2.0, 14.0), Vector3(0.5, 4.0, 4.2))
	_add_wall_collider("R1_North_L", Vector3(-4.0, 2.0, 9.75), Vector3(4.4, 4.0, 0.6))
	_add_wall_collider("R1_North_R", Vector3(4.0, 2.0, 9.75), Vector3(4.4, 4.0, 0.6))

	# Connector 1->2
	_add_wall_collider("C12_West", Vector3(-2.25, 2.0, 8.5), Vector3(0.6, 4.0, 3.4))
	_add_wall_collider("C12_East", Vector3(2.25, 2.0, 8.5), Vector3(0.6, 4.0, 3.4))

	# Room 2: Pillar Hall X[-8, 8], Z[-7, 7]
	_add_wall_collider("R2_South_L", Vector3(-5.0, 0.6, 7.25), Vector3(6.4, 1.2, 0.6))
	_add_wall_collider("R2_South_R", Vector3(5.0, 0.6, 7.25), Vector3(6.4, 1.2, 0.6))
	_add_wall_collider("R2_East", Vector3(8.25, 2.0, 0.0), Vector3(0.6, 4.0, 14.6))
	_add_wall_collider("R2_West_N", Vector3(-8.25, 2.0, -4.5), Vector3(0.6, 4.0, 5.4))
	_add_wall_collider("R2_West_S", Vector3(-8.25, 2.0, 4.5), Vector3(0.6, 4.0, 5.4))
	_add_wall_collider("R2_North_L", Vector3(-5.0, 2.0, -7.25), Vector3(6.4, 4.0, 0.6))
	_add_wall_collider("R2_North_R", Vector3(5.0, 2.0, -7.25), Vector3(6.4, 4.0, 0.6))

	# Connector 2->3
	_add_wall_collider("C23_North", Vector3(-12.0, 2.0, -2.25), Vector3(8.4, 4.0, 0.6))
	_add_wall_collider("C23_South", Vector3(-12.0, 0.6, 2.25), Vector3(8.4, 1.2, 0.6))

	# Room 3: Side Crypt X[-26, -16], Z[-5, 5]
	_add_wall_collider("R3_North", Vector3(-21.0, 2.0, -5.25), Vector3(10.6, 4.0, 0.6))
	_add_wall_collider("R3_South", Vector3(-21.0, 0.6, 5.25), Vector3(10.6, 1.2, 0.6))
	_add_wall_collider("R3_West", Vector3(-26.25, 2.0, 0.0), Vector3(0.6, 4.0, 10.6))
	_add_wall_collider("R3_East_N", Vector3(-15.75, 2.0, -3.5), Vector3(0.6, 4.0, 3.4))
	_add_wall_collider("R3_East_S", Vector3(-15.75, 2.0, 3.5), Vector3(0.6, 4.0, 3.4))

	# Connector 2->4
	_add_wall_collider("C24_West", Vector3(-2.25, 2.0, -8.5), Vector3(0.6, 4.0, 3.4))
	_add_wall_collider("C24_East", Vector3(2.25, 2.0, -8.5), Vector3(0.6, 4.0, 3.4))

	# Room 4: Vault Arena X[-8, 8], Z[-26, -10]
	_add_wall_collider("R4_South_L", Vector3(-5.0, 0.6, -9.75), Vector3(6.4, 1.2, 0.6))
	_add_wall_collider("R4_South_R", Vector3(5.0, 0.6, -9.75), Vector3(6.4, 1.2, 0.6))
	_add_wall_collider("R4_West", Vector3(-8.25, 2.0, -18.0), Vector3(0.6, 4.0, 16.6))
	_add_wall_collider("R4_East", Vector3(8.25, 2.0, -18.0), Vector3(0.6, 4.0, 16.6))
	_add_wall_collider("R4_North_L", Vector3(-5.75, 2.0, -26.25), Vector3(4.9, 4.0, 0.6))
	_add_wall_collider("R4_North_R", Vector3(5.75, 2.0, -26.25), Vector3(4.9, 4.0, 0.6))
	_add_wall_collider("R4_North_Stairs", Vector3(0.0, 2.0, -26.45), Vector3(7.0, 4.0, 0.6))


func _add_floor_collider(node_name: String, pos: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = pos
	_floor_and_walls_root.add_child(body)
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	col.shape = box
	body.add_child(col)


func _add_wall_collider(node_name: String, pos: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.position = pos
	_floor_and_walls_root.add_child(body)
	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	col.shape = box
	body.add_child(col)


func _add_visual_slab(parent: Node3D, pos: Vector3, size: Vector3, mat: StandardMaterial3D) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bmesh: BoxMesh = BoxMesh.new()
	bmesh.size = size
	bmesh.material = mat
	mi.mesh = bmesh
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _build_room1_entry_hall() -> void:
	for gx: int in [-4, 0, 4]:
		for gz: int in [12, 16]:
			_spawn_decor(_room1_root, D_FLOOR_LARGE, Vector3(float(gx), -0.04, float(gz)), 0.0, Vector3.ONE)
	_spawn_decor(_room1_root, D_FLOOR_LARGE, Vector3(0.0, -0.04, 8.5), 0.0, Vector3(1.0, 1.0, 0.8))

	_spawn_decor(_room1_root, D_WALL, Vector3(-4.0, 0.0, 10.0), 0.0, Vector3.ONE)
	_spawn_decor(_room1_root, D_WALL, Vector3(4.0, 0.0, 10.0), 0.0, Vector3.ONE)
	_spawn_open_doorway(_room1_root, Vector3(0.0, 0.0, 10.0), 0.0, -95.0)

	_spawn_decor(_room1_root, D_WALL, Vector3(6.0, 0.0, 12.0), -90.0, Vector3.ONE)
	_spawn_decor(_room1_root, D_WALL_CRACKED, Vector3(6.0, 0.0, 16.0), -90.0, Vector3.ONE)

	_spawn_decor(_room1_root, D_WALL_HALF, Vector3(-6.0, 0.0, 10.0), 90.0, Vector3.ONE)
	_spawn_decor(_room1_root, D_WALL_HALF_ENDCAP, Vector3(-6.0, 0.0, 16.0), 90.0, Vector3(1.0, LOW_SOUTH_WALL_SCALE_Y, 1.0))
	_spawn_decor(_room1_root, D_STAIRS_WALLED, Vector3(-10.0, 0.0, 14.0), 90.0, Vector3.ONE)

	_spawn_decor(_room1_root, D_BARRIER, Vector3(-4.0, 0.0, 18.0), 0.0, Vector3.ONE)
	_spawn_decor(_room1_root, D_WALL_HALF, Vector3(-2.0, 0.0, 18.0), 0.0, Vector3(1.0, LOW_SOUTH_WALL_SCALE_Y, 1.0))
	_spawn_decor(_room1_root, D_WALL_HALF_ENDCAP, Vector3(2.0, 0.0, 18.0), 0.0, Vector3(1.0, LOW_SOUTH_WALL_SCALE_Y, 1.0))
	_spawn_decor(_room1_root, D_BARRIER, Vector3(4.0, 0.0, 18.0), 0.0, Vector3.ONE)

	_spawn_decor(_room1_root, D_WALL, Vector3(-2.0, 0.0, 8.5), 90.0, Vector3(0.8, 1.0, 1.0))
	_spawn_decor(_room1_root, D_WALL, Vector3(2.0, 0.0, 8.5), -90.0, Vector3(0.8, 1.0, 1.0))

	_spawn_tracked_torch(_room1_root, Vector3(-2.6, 2.35, 10.45), 0.0, Color(1.0, 0.64, 0.24), 2.35, 9.2, 0.4, _hall_torch_lights, _hall_torch_flames)
	_spawn_tracked_torch(_room1_root, Vector3(2.6, 2.35, 10.45), 0.0, Color(1.0, 0.64, 0.24), 2.35, 9.2, 1.8, _hall_torch_lights, _hall_torch_flames)
	_spawn_tracked_torch(_room1_root, Vector3(5.55, 2.35, 13.8), -90.0, Color(1.0, 0.60, 0.22), 2.15, 8.5, 3.1, _hall_torch_lights, _hall_torch_flames)

	_spawn_box_obstacle(_room1_root, D_BARREL_SMALL_STACK, Vector3(4.75, 0.0, 11.2), -12.0, Vector3.ONE, Vector3(1.85, 1.75, 1.05), Vector3(0.0, 0.87, 0.0))
	_spawn_box_obstacle(_room1_root, D_BARREL_SMALL_STACK, Vector3(4.85, 0.0, 16.5), 145.0, Vector3(0.92, 0.92, 0.92), Vector3(1.70, 1.60, 0.96), Vector3(0.0, 0.80, 0.0))


func _build_room2_pillar_hall() -> void:
	for gx: int in [-6, -2, 2, 6]:
		for gz: int in [-5, -1, 3]:
			_spawn_decor(_room2_root, D_FLOOR_LARGE, Vector3(float(gx), -0.04, float(gz)), 0.0, Vector3.ONE)
	for gx: int in [-6, -2, 2, 6]:
		_spawn_decor(_room2_root, D_FLOOR_LARGE, Vector3(float(gx), -0.04, 5.0), 0.0, Vector3.ONE)

	var broken_spots: Array[Dictionary] = [
		{"scene": D_FLOOR_BROKEN_A, "pos": Vector3(-5.0, -0.032, 0.0), "rot": 90.0},
		{"scene": D_FLOOR_BROKEN_B, "pos": Vector3(1.0, -0.032, 1.8), "rot": 0.0},
		{"scene": D_FLOOR_BROKEN_A, "pos": Vector3(5.0, -0.032, -2.5), "rot": 180.0},
		{"scene": D_FLOOR_BROKEN_B, "pos": Vector3(-1.5, -0.032, -4.5), "rot": -90.0},
		{"scene": D_FLOOR_SMALL, "pos": Vector3(3.0, -0.032, 4.0), "rot": 0.0},
		{"scene": D_FLOOR_BROKEN_A, "pos": Vector3(-6.2, -0.032, 4.2), "rot": 270.0},
	]
	for bs: Dictionary in broken_spots:
		_spawn_decor(_room2_root, bs["scene"] as PackedScene, bs["pos"] as Vector3, float(bs["rot"]), Vector3.ONE)

	_spawn_decor(_room2_root, D_WALL, Vector3(-6.0, 0.0, -7.0), 0.0, Vector3.ONE)
	_spawn_decor(_room2_root, D_WALL_ARCHED, Vector3(-4.0, 0.0, -7.0), 0.0, Vector3(0.5, 1.0, 1.0))
	_spawn_decor(_room2_root, D_WALL_ARCHED, Vector3(4.0, 0.0, -7.0), 0.0, Vector3(0.5, 1.0, 1.0))
	_spawn_decor(_room2_root, D_WALL, Vector3(6.0, 0.0, -7.0), 0.0, Vector3.ONE)

	for gz: int in [-5, -1, 3, 5]:
		var w_sc: PackedScene = D_WALL_CRACKED if gz == -1 else D_WALL
		_spawn_decor(_room2_root, w_sc, Vector3(8.0, 0.0, float(gz)), -90.0, Vector3.ONE)

	_spawn_decor(_room2_root, D_WALL, Vector3(-8.0, 0.0, -5.0), 90.0, Vector3.ONE)
	_spawn_decor(_room2_root, D_WALL_HALF, Vector3(-8.0, 0.0, -2.0), 90.0, Vector3.ONE)
	_spawn_open_doorway(_room2_root, Vector3(-8.0, 0.0, 0.0), 90.0, -95.0)
	_spawn_decor(_room2_root, D_WALL_HALF, Vector3(-8.0, 0.0, 2.0), 90.0, Vector3.ONE)
	_spawn_decor(_room2_root, D_WALL, Vector3(-8.0, 0.0, 5.0), 90.0, Vector3.ONE)

	_spawn_decor(_room2_root, D_BARRIER, Vector3(-6.0, 0.0, 7.0), 0.0, Vector3.ONE)
	_spawn_decor(_room2_root, D_WALL_HALF_ENDCAP, Vector3(-2.0, 0.0, 7.0), 0.0, Vector3(1.0, LOW_SOUTH_WALL_SCALE_Y, 1.0))
	_spawn_decor(_room2_root, D_WALL_HALF, Vector3(2.0, 0.0, 7.0), 0.0, Vector3(1.0, LOW_SOUTH_WALL_SCALE_Y, 1.0))
	_spawn_decor(_room2_root, D_BARRIER, Vector3(6.0, 0.0, 7.0), 0.0, Vector3.ONE)

	_spawn_box_obstacle(_room2_root, D_RUBBLE_HALF, Vector3(6.6, 0.0, -4.8), 180.0, Vector3(0.55, 0.55, 0.55), Vector3(1.8, 1.4, 1.2), Vector3(-0.8, 0.7, 0.0))
	_spawn_box_obstacle(_room2_root, D_CRATES_STACKED, Vector3(-6.6, 0.0, -5.5), 14.0, Vector3(0.92, 0.92, 0.92), Vector3(1.85, 1.9, 1.85), Vector3(0.0, 0.95, 0.0))
	_spawn_box_obstacle(_room2_root, D_CRATES_STACKED, Vector3(6.6, 0.0, 5.2), -24.0, Vector3(0.85, 0.85, 0.85), Vector3(1.7, 1.8, 1.7), Vector3(0.0, 0.9, 0.0))

	_spawn_tracked_torch(_room2_root, Vector3(-5.8, 2.35, -6.55), 0.0, Color(1.0, 0.62, 0.22), 2.30, 10.0, 0.8, _hall_torch_lights, _hall_torch_flames)
	_spawn_tracked_torch(_room2_root, Vector3(5.8, 2.35, -6.55), 0.0, Color(1.0, 0.62, 0.22), 2.30, 10.0, 2.4, _hall_torch_lights, _hall_torch_flames)
	_spawn_tracked_torch(_room2_root, Vector3(7.55, 2.35, 0.0), -90.0, Color(1.0, 0.58, 0.20), 2.15, 9.5, 4.1, _hall_torch_lights, _hall_torch_flames)
	_spawn_tracked_torch(_room2_root, Vector3(-7.55, 2.35, -3.2), 90.0, Color(1.0, 0.54, 0.18), 2.05, 8.8, 5.2, _hall_torch_lights, _hall_torch_flames)

	_iron_gate_visual = D_WALL_GATED.instantiate() as Node3D
	_iron_gate_visual.name = "IronGateVisual"
	_iron_gate_visual.position = Vector3(0.0, 0.0, -7.0)
	_room2_root.add_child(_iron_gate_visual)

	_iron_gate_blocker = StaticBody3D.new()
	_iron_gate_blocker.name = "IronGateBlocker"
	_iron_gate_blocker.position = Vector3(0.0, 2.0, -7.0)
	_room2_root.add_child(_iron_gate_blocker)
	_iron_gate_shape = CollisionShape3D.new()
	var gbox: BoxShape3D = BoxShape3D.new()
	gbox.size = Vector3(4.1, 4.0, 0.85)
	_iron_gate_shape.shape = gbox
	_iron_gate_blocker.add_child(_iron_gate_shape)

	_gate_torch_lights.clear()
	_gate_torch_flames.clear()
	for side_x: float in [-2.25, 2.25]:
		var holder: Node3D = Node3D.new()
		holder.position = Vector3(side_x, 2.35, -6.52)
		_room2_root.add_child(holder)

		var t_mesh: Node3D = D_TORCH_MOUNTED.instantiate() as Node3D
		holder.add_child(t_mesh)

		var flame_mi: MeshInstance3D = _create_flame_tip(Color(2.5, 1.45, 0.35, 0.92), 0.13)
		flame_mi.position = Vector3(0.0, 0.62, 0.42)
		flame_mi.visible = false
		holder.add_child(flame_mi)
		_gate_torch_flames.append(flame_mi)

		var t_light: OmniLight3D = OmniLight3D.new()
		t_light.shadow_enabled = false
		t_light.light_color = Color(1.0, 0.68, 0.22)
		t_light.light_energy = 0.0
		t_light.omni_range = 9.0
		t_light.omni_attenuation = 1.45
		t_light.position = Vector3(0.0, 0.72, 0.62)
		holder.add_child(t_light)
		_gate_torch_lights.append(t_light)


func _build_room3_side_crypt() -> void:
	_spawn_decor(_room3_root, D_WALL, Vector3(-10.0, 0.0, -2.0), 0.0, Vector3.ONE)
	_spawn_decor(_room3_root, D_WALL, Vector3(-14.0, 0.0, -2.0), 0.0, Vector3.ONE)
	_spawn_decor(_room3_root, D_BARRIER, Vector3(-10.0, 0.0, 2.0), 0.0, Vector3.ONE)
	_spawn_decor(_room3_root, D_BARRIER, Vector3(-14.0, 0.0, 2.0), 0.0, Vector3.ONE)
	_spawn_tracked_torch(_room3_root, Vector3(-12.0, 2.35, -1.55), 0.0, Color(1.0, 0.50, 0.16), 2.1, 8.2, 2.1, _hall_torch_lights, _hall_torch_flames)

	for gx: float in [-24.0, -20.0, -17.0]:
		for gz: float in [-3.0, 1.0, 3.0]:
			var sc_vec: Vector3 = Vector3(0.75, 1.0, 1.0) if gx == -17.0 else Vector3.ONE
			_spawn_decor(_room3_root, D_FLOOR_LARGE, Vector3(gx, -0.04, gz), 0.0, sc_vec)
	_spawn_decor(_room3_root, D_FLOOR_BROKEN_A, Vector3(-19.5, -0.032, -1.2), 45.0, Vector3.ONE)
	_spawn_decor(_room3_root, D_FLOOR_BROKEN_B, Vector3(-22.5, -0.032, 2.4), 135.0, Vector3.ONE)

	for gx: int in [-24, -20, -18]:
		_spawn_decor(_room3_root, D_WALL_CRACKED if gx == -20 else D_WALL, Vector3(float(gx), 0.0, -5.0), 0.0, Vector3.ONE)
	for gz: int in [-3, 1, 3]:
		_spawn_decor(_room3_root, D_WALL, Vector3(-26.0, 0.0, float(gz)), 90.0, Vector3.ONE)

	_spawn_decor(_room3_root, D_WALL, Vector3(-16.0, 0.0, -3.5), -90.0, Vector3(0.8, 1.0, 1.0))
	_spawn_decor(_room3_root, D_WALL, Vector3(-16.0, 0.0, 3.5), -90.0, Vector3(0.8, 1.0, 1.0))

	_spawn_decor(_room3_root, D_BARRIER, Vector3(-24.0, 0.0, 5.0), 0.0, Vector3.ONE)
	_spawn_decor(_room3_root, D_WALL_HALF, Vector3(-22.0, 0.0, 5.0), 0.0, Vector3(1.0, LOW_SOUTH_WALL_SCALE_Y, 1.0))
	_spawn_decor(_room3_root, D_WALL_HALF_ENDCAP, Vector3(-18.0, 0.0, 5.0), 0.0, Vector3(1.0, LOW_SOUTH_WALL_SCALE_Y, 1.0))
	_spawn_decor(_room3_root, D_BARRIER, Vector3(-17.0, 0.0, 5.0), 0.0, Vector3(0.5, 1.0, 1.0))

	_spawn_decor(_room3_root, D_SHELVES, Vector3(-21.2, 0.0, -4.65), 0.0, Vector3(1.05, 1.05, 1.05))
	_spawn_decor(_room3_root, D_SHELVES, Vector3(-24.2, 0.0, -4.65), 0.0, Vector3(1.05, 1.05, 1.05))
	_spawn_decor(_room3_root, D_SHELVES, Vector3(-25.65, 0.0, -2.5), 90.0, Vector3(1.05, 1.05, 1.05))

	_spawn_candle_cluster(_room3_root, Vector3(-23.9, 0.0, -1.75), Color(1.0, 0.72, 0.30), 1.65, 6.2, 0.9)
	_spawn_candle_cluster(_room3_root, Vector3(-23.9, 0.0, 1.75), Color(1.0, 0.72, 0.30), 1.65, 6.2, 2.7)
	_spawn_tracked_torch(_room3_root, Vector3(-18.5, 2.35, -4.55), 0.0, Color(1.0, 0.60, 0.22), 2.15, 8.8, 3.6, _hall_torch_lights, _hall_torch_flames)

	_spawn_box_obstacle(_room3_root, D_CRATES_STACKED, Vector3(-18.2, 0.0, -3.5), 22.0, Vector3(0.86, 0.86, 0.86), Vector3(1.65, 1.75, 1.65), Vector3(0.0, 0.87, 0.0))
	_spawn_box_obstacle(_room3_root, D_RUBBLE_HALF, Vector3(-25.0, 0.0, 3.6), -12.0, Vector3(0.45, 0.45, 0.45), Vector3(1.4, 1.1, 1.0), Vector3(0.7, 0.55, 0.0))


func _build_room4_vault_arena() -> void:
	_spawn_decor(_room4_root, D_FLOOR_LARGE, Vector3(0.0, -0.04, -8.5), 0.0, Vector3(1.0, 1.0, 0.8))
	_spawn_decor(_room4_root, D_WALL, Vector3(-2.0, 0.0, -8.5), 90.0, Vector3(0.8, 1.0, 1.0))
	_spawn_decor(_room4_root, D_WALL, Vector3(2.0, 0.0, -8.5), -90.0, Vector3(0.8, 1.0, 1.0))

	for gx: int in [-6, -2, 2, 6]:
		for gz: int in [-24, -20, -16, -12]:
			_spawn_decor(_room4_root, D_FLOOR_LARGE, Vector3(float(gx), -0.04, float(gz)), 0.0, Vector3.ONE)
	_spawn_decor(_room4_root, D_FLOOR_BROKEN_A, Vector3(-5.0, -0.032, -14.2), 180.0, Vector3.ONE)
	_spawn_decor(_room4_root, D_FLOOR_BROKEN_B, Vector3(4.8, -0.032, -15.4), 90.0, Vector3.ONE)

	_spawn_decor(_room4_root, D_WALL, Vector3(-6.0, 0.0, -26.0), 0.0, Vector3.ONE)
	_spawn_decor(_room4_root, D_WALL, Vector3(6.0, 0.0, -26.0), 0.0, Vector3.ONE)
	_spawn_decor(_room4_root, D_STAIRS_WIDE, Vector3(0.0, 0.0, -30.0), 0.0, Vector3.ONE)

	for gz: int in [-24, -20, -16, -12]:
		_spawn_decor(_room4_root, D_WALL, Vector3(-8.0, 0.0, float(gz)), 90.0, Vector3.ONE)
		_spawn_decor(_room4_root, D_WALL, Vector3(8.0, 0.0, float(gz)), -90.0, Vector3.ONE)

	_spawn_decor(_room4_root, D_BARRIER, Vector3(-6.0, 0.0, -10.0), 0.0, Vector3.ONE)
	_spawn_decor(_room4_root, D_WALL_HALF_ENDCAP, Vector3(-2.0, 0.0, -10.0), 0.0, Vector3(1.0, LOW_SOUTH_WALL_SCALE_Y, 1.0))
	_spawn_decor(_room4_root, D_WALL_HALF, Vector3(2.0, 0.0, -10.0), 0.0, Vector3(1.0, LOW_SOUTH_WALL_SCALE_Y, 1.0))
	_spawn_decor(_room4_root, D_BARRIER, Vector3(6.0, 0.0, -10.0), 0.0, Vector3.ONE)

	_spawn_decor(_room4_root, D_SWORD_SHIELD_GOLD, Vector3(-7.42, 2.2, -18.0), 90.0, Vector3(1.15, 1.15, 1.15))
	_spawn_decor(_room4_root, D_SWORD_SHIELD_GOLD, Vector3(7.42, 2.2, -18.0), -90.0, Vector3(1.15, 1.15, 1.15))

	_spawn_tracked_torch(_room4_root, Vector3(-4.1, 2.4, -25.52), 0.0, Color(0.76, 0.34, 1.0), 2.65, 11.5, 0.3, _vault_torch_lights_a, _vault_torch_flames_a)
	_spawn_tracked_torch(_room4_root, Vector3(4.1, 2.4, -25.52), 0.0, Color(1.0, 0.50, 0.16), 2.65, 11.5, 1.7, _vault_torch_lights_b, _vault_torch_flames_b)
	_spawn_tracked_torch(_room4_root, Vector3(-7.52, 2.4, -14.2), 90.0, Color(1.0, 0.48, 0.18), 2.40, 10.5, 3.2, _vault_torch_lights_b, _vault_torch_flames_b)
	_spawn_tracked_torch(_room4_root, Vector3(7.52, 2.4, -14.2), -90.0, Color(0.72, 0.32, 1.0), 2.40, 10.5, 4.4, _vault_torch_lights_a, _vault_torch_flames_a)
	_spawn_tracked_torch(_room4_root, Vector3(-7.52, 2.4, -21.8), 90.0, Color(0.74, 0.34, 1.0), 2.40, 10.5, 5.1, _vault_torch_lights_a, _vault_torch_flames_a)
	_spawn_tracked_torch(_room4_root, Vector3(7.52, 2.4, -21.8), -90.0, Color(1.0, 0.50, 0.18), 2.40, 10.5, 6.0, _vault_torch_lights_b, _vault_torch_flames_b)


func _build_healing_altar() -> void:
	_healing_altar_root = Node3D.new()
	_healing_altar_root.name = "HealingAltarFloor5"
	_healing_altar_root.position = Vector3(3.4, 0.0, 13.8)
	_healing_altar_root.visible = false
	_room1_root.add_child(_healing_altar_root)

	_spawn_decor(_healing_altar_root, D_TABLE_ALTAR, Vector3(0.0, 0.0, 0.0), 0.0, Vector3(1.15, 1.15, 1.15))
	_spawn_decor(_healing_altar_root, D_BOTTLE_GREEN, Vector3(-0.18, 1.02, 0.0), 0.0, Vector3(1.2, 1.2, 1.2))
	_spawn_decor(_healing_altar_root, D_CANDLE_TRIPLE, Vector3(0.24, 1.02, 0.06), 22.0, Vector3(0.95, 0.95, 0.95))

	_healing_altar_ring = MeshInstance3D.new()
	_healing_altar_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 1.0
	torus.outer_radius = 1.18
	torus.rings = 28
	torus.ring_segments = 6
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rmat.albedo_color = Color(0.32, 1.0, 0.62, 0.60)
	torus.material = rmat
	_healing_altar_ring.mesh = torus
	_healing_altar_ring.position = Vector3(0.0, 0.04, 0.0)
	_healing_altar_ring.scale = Vector3(1.0, 0.22, 1.0)
	_healing_altar_ring.add_to_group("combat_vfx")
	_healing_altar_root.add_child(_healing_altar_ring)

	_healing_altar_light = OmniLight3D.new()
	_healing_altar_light.shadow_enabled = false
	_healing_altar_light.light_color = Color(0.35, 1.0, 0.66)
	_healing_altar_light.light_energy = 2.4
	_healing_altar_light.omni_range = 6.5
	_healing_altar_light.omni_attenuation = 1.5
	_healing_altar_light.position = Vector3(0.0, 1.45, 0.0)
	_healing_altar_root.add_child(_healing_altar_light)

	_healing_altar_prompt_root = Node3D.new()
	_healing_altar_prompt_root.position = Vector3(0.0, 2.35, 0.0)
	_healing_altar_prompt_root.visible = false
	_healing_altar_root.add_child(_healing_altar_prompt_root)

	var p_lbl: Label3D = Label3D.new()
	p_lbl.text = "[F] Pulihkan 50% HP Party"
	p_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	p_lbl.no_depth_test = true
	p_lbl.fixed_size = true
	p_lbl.shaded = false
	p_lbl.pixel_size = 0.00105
	p_lbl.font_size = 24
	p_lbl.outline_size = 7
	p_lbl.modulate = Color(0.45, 1.0, 0.70, 1.0)
	p_lbl.outline_modulate = Color(0.03, 0.08, 0.05, 0.96)
	p_lbl.add_to_group("combat_vfx")
	_healing_altar_prompt_root.add_child(p_lbl)


func _update_healing_altar(_delta: float) -> void:
	if _healing_altar_root == null or not _healing_altar_root.visible or _healing_altar_used:
		if _healing_altar_in_range:
			_healing_altar_in_range = false
			if _healing_altar_prompt_root != null:
				_healing_altar_prompt_root.visible = false
			_on_shared_interact_prompt_changed(&"healing_altar", false, "")
		return

	if _healing_altar_ring != null:
		var p: float = 1.0 + 0.05 * sin(_flicker_time * 3.8)
		_healing_altar_ring.scale = Vector3(p, 0.22, p)

	var can_use: bool = false
	if is_instance_valid(_player) and not _player.is_dead() and not _player.is_ui_input_blocked():
		var diff: Vector3 = _player.global_position - _healing_altar_root.global_position
		diff.y = 0.0
		can_use = diff.length() < 2.65

	if can_use != _healing_altar_in_range:
		_healing_altar_in_range = can_use
		if _healing_altar_prompt_root != null:
			_healing_altar_prompt_root.visible = _healing_altar_in_range
		_on_shared_interact_prompt_changed(&"healing_altar", _healing_altar_in_range, "[F] Pulihkan 50% HP Party")


func _use_healing_altar() -> void:
	if _healing_altar_used:
		return
	_healing_altar_used = true
	_healing_altar_in_range = false
	if _healing_altar_prompt_root != null:
		_healing_altar_prompt_root.visible = false
	if _healing_altar_ring != null:
		_healing_altar_ring.visible = false
	if _healing_altar_light != null:
		_healing_altar_light.light_energy = 0.35
	_on_shared_interact_prompt_changed(&"healing_altar", false, "")

	if is_instance_valid(_player) and not _player.is_dead():
		_player.heal(roundf(_player.max_hp * 0.50))
	for comp: CompanionAlly in _active_companion_nodes:
		if is_instance_valid(comp):
			if comp.is_downed():
				comp.revive_full()
			else:
				comp.heal(roundf(comp.max_hp * 0.50))

	HitFeedback.spawn_hit_spark(_healing_altar_root.global_position + Vector3(0.0, 1.25, 0.0), Color(0.35, 1.0, 0.65))
	InventoryManager.notify_message("Altar Pemulih digunakan — Party pulih +50% HP!", Color(0.42, 1.0, 0.68))


# =============================================================================
# DYNAMIC FLOOR SETUP & MODULAR TRANSITION (FLOORS 1..5)
# =============================================================================
func _transition_to_floor(target_floor: int, is_reset: bool, is_debug_jump: bool) -> void:
	if _is_floor_transitioning:
		return
	_is_floor_transitioning = true
	var clamped_floor: int = clampi(target_floor, 1, PartyManager.MAX_TOWER_FLOOR)

	if is_instance_valid(_player):
		_player.set_ui_input_blocked(true)

	var fade_layer: CanvasLayer = CanvasLayer.new()
	fade_layer.name = "FloorTransitionFade"
	fade_layer.layer = 96
	add_child(fade_layer)

	var rect: ColorRect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.color = Color(0.02, 0.02, 0.04, 0.0)
	fade_layer.add_child(rect)

	var tw: Tween = create_tween()
	tw.tween_property(rect, "color:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		_apply_floor_setup(clamped_floor, is_reset)
		if is_debug_jump:
			InventoryManager.notify_message("[DEBUG] Lompat ke Lantai %d!" % clamped_floor, Color(0.72, 0.90, 1.0))
	)
	tw.tween_property(rect, "color:a", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void:
		fade_layer.queue_free()
		_is_floor_transitioning = false
		_sync_player_modal_input_block()
	)


func _clear_container_immediately(container: Node) -> void:
	if container == null:
		return
	var children: Array[Node] = container.get_children()
	for child: Node in children:
		container.remove_child(child)
		child.queue_free()


func _apply_floor_setup(target_floor: int, is_reset: bool) -> void:
	current_floor = clampi(target_floor, 1, PartyManager.MAX_TOWER_FLOOR)
	_floor_config = FLOOR_CONFIGS.get(current_floor, FLOOR_CONFIGS[1]) as Dictionary

	# Stop old animations and bank loot before rebuilding the floor.
	if _iron_gate_tween != null and _iron_gate_tween.is_valid():
		_iron_gate_tween.kill()
	_iron_gate_tween = null
	for torch_tween: Tween in _gate_torch_tweens:
		if torch_tween.is_valid():
			torch_tween.kill()
	_gate_torch_tweens.clear()

	var spawn_marker: Node3D = get_node_or_null("SpawnMarkers/PlayerSpawn") as Node3D
	var spawn_pos: Vector3 = spawn_marker.global_position if spawn_marker != null else Vector3(-1.8, 0.05, 14.2)
	if is_instance_valid(_player):
		for drop_node: Node in get_tree().get_nodes_in_group("loot_pickups"):
			if drop_node is LootPickup and not drop_node.is_queued_for_deletion():
				(drop_node as LootPickup).collect_before_transition(_player, spawn_pos)
		SaveManager.flush_inventory_save()

	for proj_node: Node in get_tree().get_nodes_in_group("projectiles"):
		if is_instance_valid(proj_node):
			if proj_node.get_parent() != null:
				proj_node.get_parent().remove_child(proj_node)
			proj_node.queue_free()

	_clear_container_immediately(_dynamic_obstacles_root)
	_clear_container_immediately(_traps_root)
	_clear_container_immediately(_enemies_container)
	_clear_container_immediately(_hall_banners_root)
	_clear_container_immediately(_vault_banners_root)
	_spike_traps.clear()
	_current_boss_list.clear()

	# 2. Reset progression flags & Iron Gate synchronously so NavMesh excludes opened gate only after Room 2 clear
	_iron_gate_open = false
	_crypt_squad_activated = false
	_vault_squad_activated = false
	_vault_cleared = false
	_tower_conquered_shown = false
	_next_floor_player_in_range = false
	_healing_altar_used = false
	_healing_altar_in_range = false

	_on_shared_interact_prompt_changed(&"next_floor_stairs", false, "")
	_on_shared_interact_prompt_changed(&"return_oakvale_portal", false, "")
	_on_shared_interact_prompt_changed(&"healing_altar", false, "")

	if _iron_gate_visual != null:
		_iron_gate_visual.position.y = 0.0
	if _iron_gate_shape != null:
		_iron_gate_shape.disabled = false
	if _iron_gate_blocker != null:
		_iron_gate_blocker.collision_layer = 1
	for i: int in range(_gate_torch_flames.size()):
		if is_instance_valid(_gate_torch_flames[i]):
			_gate_torch_flames[i].visible = false
	for i: int in range(_gate_torch_lights.size()):
		var g_light: OmniLight3D = _gate_torch_lights[i]
		if is_instance_valid(g_light):
			g_light.light_energy = 0.0
			for j: int in range(_flicker_lights.size() - 1, -1, -1):
				if _flicker_lights[j].get("light", null) == g_light:
					_flicker_lights.remove_at(j)

	if is_instance_valid(_return_oakvale_portal):
		_return_oakvale_portal.visible = false
		_return_oakvale_portal.process_mode = Node.PROCESS_MODE_DISABLED
	if is_instance_valid(_next_floor_trigger_root):
		_next_floor_trigger_root.visible = false
	if is_instance_valid(_next_floor_prompt_root):
		_next_floor_prompt_root.visible = false
	if _boss_hud_panel != null:
		_boss_hud_panel.visible = false
	if _victory_banner_panel != null:
		_victory_banner_panel.visible = false

	# Update stairs prompt text for Floor 1..4 vs Floor 5 restart
	if current_floor >= PartyManager.MAX_TOWER_FLOOR:
		if _next_floor_title_label != null:
			_next_floor_title_label.text = "MULAI ULANG TOWER"
		if _next_floor_prompt_label != null:
			_next_floor_prompt_label.text = "[F] Mulai Ulang dari Lantai 1"
	else:
		if _next_floor_title_label != null:
			_next_floor_title_label.text = "TANGGA KE LANTAI %d" % (current_floor + 1)
		if _next_floor_prompt_label != null:
			_next_floor_prompt_label.text = "[F] Lanjut ke Lantai %d" % (current_floor + 1)

	# 3. Apply floor theme: banners, WorldEnvironment ambient/fog, torch colors, chests, healing altar
	_apply_floor_theme_visuals()
	_configure_floor_chests()

	# 4. Spawn dynamic obstacles -> re-bake NavigationRegion3D -> spawn traps & encounters
	_spawn_dynamic_obstacles()
	_spawn_spike_traps()
	_bake_dungeon_navigation_mesh()
	_spawn_dungeon_encounters()

	# 5. Reposition Player & Companions in Entry Hall
	if is_instance_valid(_player):
		_player.global_position = spawn_pos
		_player.rotation_degrees.y = 0.0
		if is_reset or _player.is_dead():
			_player.revive_full()

	for slot_idx: int in range(_active_companion_nodes.size()):
		var comp: CompanionAlly = _active_companion_nodes[slot_idx]
		if is_instance_valid(comp):
			comp.global_position = _compute_companion_spawn_pos(slot_idx)
			comp.rotation_degrees.y = 0.0
			if is_reset or comp.is_downed():
				comp.revive_full()

	if _debug_title_label != null:
		_debug_title_label.text = "DUNGEON TOWER — LANTAI %d/%d DEBUG [F1 to Hide]" % [current_floor, PartyManager.MAX_TOWER_FLOOR]

	AudioManager.play_bgm(&"dungeon")
	_update_zone_banner()
	var floor_sub: String = String(_floor_config.get("subtitle", ""))
	if is_reset:
		HitFeedback.spawn_floating_text(
			"FLOOR %d RESET!" % current_floor,
			spawn_pos + Vector3(0.0, 2.35, 0.0),
			HitFeedback.FloatingTextType.PARTY_ORDER_FOLLOW
		)
	else:
		InventoryManager.notify_message(
			"Lantai %d/%d: %s" % [current_floor, PartyManager.MAX_TOWER_FLOOR, floor_sub],
			Color(0.86, 0.72, 1.0)
		)


func _apply_floor_theme_visuals() -> void:
	# 1. Banners
	var hall_banner_scene: PackedScene = _get_banner_scene(_floor_config.get("banner_hall", &"banner_red") as StringName)
	var vault_banner_scene: PackedScene = _get_banner_scene(_floor_config.get("banner_vault", &"banner_shield_red") as StringName)
	_spawn_decor(_hall_banners_root, hall_banner_scene, Vector3(-4.0, 0.0, 10.05), 0.0, Vector3.ONE)
	_spawn_decor(_hall_banners_root, hall_banner_scene, Vector3(4.0, 0.0, 10.05), 0.0, Vector3.ONE)
	_spawn_decor(_vault_banners_root, vault_banner_scene, Vector3(-5.8, 0.0, -25.92), 0.0, Vector3.ONE)
	_spawn_decor(_vault_banners_root, vault_banner_scene, Vector3(5.8, 0.0, -25.92), 0.0, Vector3.ONE)

	# 2. WorldEnvironment ambient & fog colors
	if _world_env != null and _world_env.environment != null:
		var env: Environment = _world_env.environment
		env.ambient_light_color = _floor_config.get("ambient_color", Color(0.15, 0.20, 0.29, 1.0)) as Color
		env.fog_light_color = _floor_config.get("fog_color", Color(0.05, 0.07, 0.11, 1.0)) as Color

	# 3. Torch light & flame tip colors
	var hall_col: Color = _floor_config.get("hall_torch_color", Color(1.0, 0.62, 0.22, 1.0)) as Color
	var vault_col_a: Color = _floor_config.get("vault_torch_a", Color(0.76, 0.34, 1.0, 1.0)) as Color
	var vault_col_b: Color = _floor_config.get("vault_torch_b", Color(1.0, 0.50, 0.16, 1.0)) as Color
	_recolor_torch_group(_hall_torch_lights, _hall_torch_flames, hall_col)
	_recolor_torch_group(_vault_torch_lights_a, _vault_torch_flames_a, vault_col_a)
	_recolor_torch_group(_vault_torch_lights_b, _vault_torch_flames_b, vault_col_b)

	# 4. Floor 5 Healing Altar
	var show_altar: bool = bool(_floor_config.get("has_healing_altar", false))
	if _healing_altar_root != null:
		_healing_altar_root.visible = show_altar
		if show_altar:
			if _healing_altar_ring != null:
				_healing_altar_ring.visible = true
			if _healing_altar_light != null:
				_healing_altar_light.light_energy = 2.4


func _recolor_torch_group(lights: Array[OmniLight3D], flames: Array[MeshInstance3D], col: Color) -> void:
	for light: OmniLight3D in lights:
		if is_instance_valid(light):
			light.light_color = col
	var hdr: Color = Color(col.r * 2.25, col.g * 2.25, col.b * 2.25, 0.90)
	for flame: MeshInstance3D in flames:
		if is_instance_valid(flame) and flame.mesh != null:
			var mat: StandardMaterial3D = flame.mesh.surface_get_material(0) as StandardMaterial3D
			if mat != null:
				mat.albedo_color = hdr


func _configure_floor_chests() -> void:
	var c_cfg: Dictionary = _floor_config.get("crypt_chest", {}) as Dictionary
	if is_instance_valid(_side_crypt_chest):
		_side_crypt_chest.gold_reward = int(c_cfg.get("gold", 55))
		_side_crypt_chest.potion_reward_qty = int(c_cfg.get("potions", 2))
		_side_crypt_chest.ruby_reward_qty = int(c_cfg.get("rubies", 0))
		_side_crypt_chest.grant_rare_weapon = bool(c_cfg.get("rare", false))
		_side_crypt_chest.chest_prompt_text = String(c_cfg.get("prompt", "[F] Buka Peti Crypt"))
		_side_crypt_chest.is_locked = false
		_side_crypt_chest.reset_chest()

	var v_cfg: Dictionary = _floor_config.get("vault_chest", {}) as Dictionary
	if is_instance_valid(_vault_gold_chest):
		_vault_gold_chest.gold_reward = int(v_cfg.get("gold", 125))
		_vault_gold_chest.potion_reward_qty = int(v_cfg.get("potions", 2))
		_vault_gold_chest.ruby_reward_qty = int(v_cfg.get("rubies", 1))
		_vault_gold_chest.grant_rare_weapon = bool(v_cfg.get("rare", true))
		_vault_gold_chest.chest_prompt_text = String(v_cfg.get("prompt", "[F] Buka Peti Emas"))
		_vault_gold_chest.reset_chest()
		_vault_gold_chest.set_locked(true)


func _spawn_dynamic_obstacles() -> void:
	var obs_list: Array = _floor_config.get("obstacles", []) as Array
	for raw_obs: Variant in obs_list:
		var spec: Dictionary = raw_obs as Dictionary
		var scene: PackedScene = _get_obstacle_scene(spec.get("asset", &"pillar") as StringName)
		_spawn_box_obstacle(
			_dynamic_obstacles_root,
			scene,
			spec.get("pos", Vector3.ZERO) as Vector3,
			float(spec.get("rot_y", 0.0)),
			spec.get("scale", Vector3.ONE) as Vector3,
			spec.get("box_size", Vector3(1.5, 2.0, 1.5)) as Vector3,
			spec.get("box_offset", Vector3(0.0, 1.0, 0.0)) as Vector3
		)


func _spawn_spike_traps() -> void:
	_spike_traps.clear()
	var trap_specs: Array = _floor_config.get("traps", []) as Array
	for raw_spec: Variant in trap_specs:
		var spec: Dictionary = raw_spec as Dictionary
		var trap: DungeonSpikeTrap = DungeonSpikeTrap.new()
		trap.position = spec.get("pos", Vector3.ZERO) as Vector3
		trap.phase_offset = float(spec.get("phase_offset", 0.0))
		trap.idle_duration = float(spec.get("idle", 2.0))
		trap.telegraph_duration = float(spec.get("telegraph", 0.65))
		trap.active_duration = float(spec.get("active", 1.0))
		_traps_root.add_child(trap)
		_spike_traps.append(trap)


# =============================================================================
# ENCOUNTERS, BOSS SUMMONS, GATE UNLOCK & VICTORY
# =============================================================================
func _spawn_dungeon_encounters() -> void:
	_room_enemies[&"pillar"] = []
	_room_enemies[&"crypt"] = []
	_room_enemies[&"vault"] = []
	_current_boss_list.clear()

	var encounters: Array = _floor_config.get("encounters", []) as Array
	for raw_cfg: Variant in encounters:
		var cfg: Dictionary = raw_cfg as Dictionary
		var room_key: StringName = cfg.get("room", &"pillar") as StringName
		var skel: SkeletonEnemy = SKELETON_SCENE.instantiate() as SkeletonEnemy
		skel.archetype = int(cfg["arch"]) as SkeletonEnemy.Archetype
		skel.use_crossbow = bool(cfg.get("use_crossbow", false))
		skel.dormant_aggro_locked = bool(cfg.get("dormant", false))
		skel.room_id = room_key
		skel.aggro_radius = DEFAULT_ROOM_AGGRO_RADIUS
		skel.ai_enabled = _ai_active
		skel.hp_multiplier = float(cfg.get("hp_mult", 1.0))
		skel.damage_multiplier = float(cfg.get("dmg_mult", 1.0))
		skel.custom_max_hp = float(cfg.get("custom_hp", 0.0))
		skel.custom_scale = float(cfg.get("custom_scale", 0.0))

		if skel.archetype == SkeletonEnemy.Archetype.CAPTAIN_BOSS:
			skel.boss_display_name = String(cfg.get("boss_name", "SKELETON CAPTAIN"))
			skel.boss_model_variant = cfg.get("boss_model", &"warrior") as StringName
			skel.boss_main_weapon = cfg.get("boss_main", &"axe") as StringName
			skel.boss_off_weapon = cfg.get("boss_off", &"shield_large_a") as StringName
			skel.boss_attack_kind = cfg.get("boss_kind", &"melee") as StringName
			skel.warcry_summon_count = int(cfg.get("warcry_count", 2))
			skel.boss_health_changed.connect(_on_boss_health_changed)
			skel.boss_status_changed.connect(_on_boss_status_changed)
			skel.boss_summon_minions_requested.connect(_on_boss_summon_minions_requested)
			_current_boss_list.append(skel)

		skel.position = cfg["pos"] as Vector3
		skel.rotation_degrees.y = float(cfg.get("rot_y", 0.0))
		skel.died.connect(_on_enemy_died)
		_enemies_container.add_child(skel)

		var room_list: Array = _room_enemies.get(room_key, []) as Array
		room_list.append(skel)
		_room_enemies[room_key] = room_list

	_refresh_boss_hud_values(false)


func _on_boss_summon_minions_requested(boss: SkeletonEnemy, count: int) -> void:
	if not is_instance_valid(boss) or _enemies_container == null:
		return
	var summon_count: int = clampi(count, 1, 4)
	var base_pos: Vector3 = boss.global_position
	var vault_list: Array = _room_enemies.get(&"vault", []) as Array

	for i: int in range(summon_count):
		var ang: float = TAU * float(i) / float(summon_count) + randf_range(-0.25, 0.25)
		var raw_pos: Vector3 = base_pos + Vector3(cos(ang) * 2.2, 0.0, sin(ang) * 2.2)
		var spawn_pos: Vector3 = Vector3(
			clampf(raw_pos.x, -6.4, 6.4),
			0.05,
			clampf(raw_pos.z, -24.4, -11.4)
		)
		var minion: SkeletonEnemy = SKELETON_SCENE.instantiate() as SkeletonEnemy
		minion.archetype = SkeletonEnemy.Archetype.MINION_MELEE
		minion.room_id = &"vault"
		minion.dormant_aggro_locked = false
		minion.aggro_radius = 18.0
		minion.ai_enabled = _ai_active
		minion.hp_multiplier = 1.0 + float(current_floor - 1) * 0.12
		minion.damage_multiplier = 1.0 + float(current_floor - 1) * 0.10
		minion.position = spawn_pos
		minion.died.connect(_on_enemy_died)
		_enemies_container.add_child(minion)
		minion.alert_aggro()
		HitFeedback.spawn_hit_spark(spawn_pos + Vector3(0.0, 0.9, 0.0), Color(0.92, 0.36, 1.0))
		vault_list.append(minion)

	_room_enemies[&"vault"] = vault_list
	InventoryManager.notify_message("Boss memanggil %d Skeleton Minion!" % summon_count, Color(0.96, 0.44, 1.0))
	_update_zone_banner()


func _get_alive_enemy_count(room_key: StringName) -> int:
	var list: Array = _room_enemies.get(room_key, []) as Array
	var alive: int = 0
	for item: Variant in list:
		if item is SkeletonEnemy and is_instance_valid(item):
			var skel: SkeletonEnemy = item as SkeletonEnemy
			if not skel.is_dead():
				alive += 1
	return alive


func _get_total_alive_enemy_count() -> int:
	return _get_alive_enemy_count(&"pillar") + _get_alive_enemy_count(&"crypt") + _get_alive_enemy_count(&"vault")


func _get_alive_boss_count() -> int:
	var alive: int = 0
	for boss: SkeletonEnemy in _current_boss_list:
		if is_instance_valid(boss) and not boss.is_dead():
			alive += 1
	return alive


func _update_room_aggro_triggers() -> void:
	if not is_instance_valid(_player) or _player.is_dead():
		return
	var px: float = _player.global_position.x
	var pz: float = _player.global_position.z

	if not _crypt_squad_activated and px <= -6.4 and absf(pz) <= 5.5:
		_crypt_squad_activated = true
		_wake_room_squad(&"crypt")

	if _iron_gate_open and not _vault_squad_activated and pz <= -8.8:
		_vault_squad_activated = true
		_wake_room_squad(&"vault")
		_refresh_boss_hud_values(false)


func _wake_room_squad(room_key: StringName) -> void:
	var list: Array = _room_enemies.get(room_key, []) as Array
	for item: Variant in list:
		if item is SkeletonEnemy and is_instance_valid(item):
			var skel: SkeletonEnemy = item as SkeletonEnemy
			if not skel.is_dead():
				skel.dormant_aggro_locked = false


func _on_enemy_died(_enemy: SkeletonEnemy) -> void:
	if not _iron_gate_open and _get_alive_enemy_count(&"pillar") == 0:
		_open_north_iron_gate()

	if _enemy.is_boss_enemy():
		_refresh_boss_hud_values(true)

	if not _vault_cleared and _get_alive_enemy_count(&"vault") == 0:
		_on_vault_arena_cleared()


func _open_north_iron_gate() -> void:
	_iron_gate_open = true

	if _iron_gate_shape != null:
		_iron_gate_shape.set_deferred("disabled", true)
	if _iron_gate_blocker != null:
		_iron_gate_blocker.collision_layer = 0

	if _iron_gate_visual != null:
		_iron_gate_tween = create_tween()
		_iron_gate_tween.tween_property(_iron_gate_visual, "position:y", -3.85, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

	for i: int in range(_gate_torch_flames.size()):
		if is_instance_valid(_gate_torch_flames[i]):
			_gate_torch_flames[i].visible = true
	for i: int in range(_gate_torch_lights.size()):
		var t_light: OmniLight3D = _gate_torch_lights[i]
		if is_instance_valid(t_light):
			t_light.light_energy = 5.2
			var ltw: Tween = create_tween()
			_gate_torch_tweens.append(ltw)
			ltw.tween_property(t_light, "light_energy", 2.55, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			_register_flicker_light(t_light, 2.55, 9.0, float(i) * 1.9, 7.8, 0.34)
			HitFeedback.spawn_hit_spark(t_light.global_position, Color(1.0, 0.78, 0.28, 1.0))

	HitFeedback.request_camera_shake(0.20, 0.30)
	InventoryManager.notify_message("Gerbang Besi Terbuka! Jalan menuju Vault Arena terbuka!", Color(1.0, 0.88, 0.36))
	_bake_dungeon_navigation_mesh()


func _on_vault_arena_cleared() -> void:
	_vault_cleared = true
	var is_new_record: bool = PartyManager.record_tower_floor_clear(current_floor)

	if is_instance_valid(_vault_gold_chest):
		_vault_gold_chest.set_locked(false)
		HitFeedback.spawn_hit_spark(_vault_gold_chest.global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.86, 0.30, 1.0))

	if is_instance_valid(_return_oakvale_portal):
		_return_oakvale_portal.visible = true
		_return_oakvale_portal.process_mode = Node.PROCESS_MODE_INHERIT

	if is_instance_valid(_next_floor_trigger_root):
		_next_floor_trigger_root.visible = true

	if _boss_hud_panel != null:
		_boss_hud_panel.visible = false
	AudioManager.play_bgm(&"dungeon")

	if current_floor >= PartyManager.MAX_TOWER_FLOOR:
		_show_tower_conquered_banner()
		InventoryManager.notify_message(
			"TOWER CONQUERED! Peti Emas Agung, Portal Desa & Mulai Ulang Lantai 1 aktif!",
			Color(1.0, 0.90, 0.34)
		)
	else:
		var clear_msg: String = (
			"Lantai %d Clear! (Rekor Baru!) Peti Emas, Tangga Lantai %d & Portal Desa aktif!" % [current_floor, current_floor + 1]
			if is_new_record
			else "Lantai %d Clear! Peti Emas, Tangga Lantai %d & Portal Desa aktif!" % [current_floor, current_floor + 1]
		)
		InventoryManager.notify_message(clear_msg, Color(1.0, 0.88, 0.36))

	HitFeedback.request_camera_shake(0.24, 0.30)


func _on_tower_floor_cleared(_floor_num: int, _highest: int) -> void:
	_update_zone_banner()


func _show_tower_conquered_banner() -> void:
	if _tower_conquered_shown or _victory_banner_panel == null:
		return
	_tower_conquered_shown = true
	AudioManager.play_sfx(&"victory_fanfare", 1.0, 1.0, 1.0)
	_victory_banner_panel.visible = true
	_victory_banner_panel.modulate.a = 0.0
	_victory_banner_panel.scale = Vector2(0.88, 0.88)
	_victory_banner_panel.pivot_offset = _victory_banner_panel.size * 0.5
	if _victory_banner_tween != null and _victory_banner_tween.is_valid():
		_victory_banner_tween.kill()
	_victory_banner_tween = create_tween()
	_victory_banner_tween.set_parallel(true)
	_victory_banner_tween.tween_property(_victory_banner_panel, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_victory_banner_tween.tween_property(_victory_banner_panel, "scale", Vector2.ONE, 0.40).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# =============================================================================
# BOSS HEALTH BAR HUD CALLBACKS
# =============================================================================
func _on_boss_health_changed(_enemy: SkeletonEnemy, _cur: float, _max: float) -> void:
	_refresh_boss_hud_values(true)


func _on_boss_status_changed(_enemy: SkeletonEnemy, status_text: String, status_color: Color) -> void:
	if _boss_status_label == null:
		return
	_boss_status_label.text = status_text
	_boss_status_label.add_theme_color_override("font_color", status_color)


func _update_boss_hud_visibility() -> void:
	if _boss_hud_panel == null:
		return
	var in_vault: bool = is_instance_valid(_player) and _player.global_position.z <= -9.2
	var should_show: bool = (_vault_squad_activated or in_vault) and _get_alive_boss_count() > 0
	if _boss_hud_panel.visible != should_show:
		_boss_hud_panel.visible = should_show
		if should_show:
			_refresh_boss_hud_values(false)
			AudioManager.play_bgm(&"boss")


func _refresh_boss_hud_values(animate_delay: bool) -> void:
	if _boss_hp_bar == null or _boss_hp_delay_bar == null or _boss_hp_value_label == null:
		return
	var total_cur: float = 0.0
	var total_max: float = 0.0
	var any_enraged: bool = false
	for boss: SkeletonEnemy in _current_boss_list:
		if is_instance_valid(boss):
			total_max += maxf(1.0, boss.max_hp)
			if not boss.is_dead():
				total_cur += maxf(0.0, boss.current_hp)
				if boss.is_enraged():
					any_enraged = true

	if _boss_name_label != null:
		_boss_name_label.text = String(_floor_config.get("boss_bar_title", "GATEKEEPER"))
	if _boss_status_label != null and any_enraged and _boss_status_label.text == "READY":
		_boss_status_label.text = "ENRAGE"
		_boss_status_label.add_theme_color_override("font_color", Color(0.96, 0.42, 1.0))
	elif _boss_status_label != null and not animate_delay and not any_enraged:
		_boss_status_label.text = "READY"
		_boss_status_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))

	var safe_max: float = maxf(1.0, total_max)
	_boss_hp_bar.max_value = safe_max
	_boss_hp_bar.value = total_cur
	_boss_hp_delay_bar.max_value = safe_max
	_boss_hp_value_label.text = "%d / %d" % [roundi(total_cur), roundi(safe_max)]

	if _boss_hp_delay_tween != null and _boss_hp_delay_tween.is_valid():
		_boss_hp_delay_tween.kill()
	if animate_delay and total_cur < _last_boss_hp_sum:
		_boss_hp_delay_tween = create_tween()
		_boss_hp_delay_tween.tween_interval(0.24)
		_boss_hp_delay_tween.tween_property(_boss_hp_delay_bar, "value", total_cur, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_boss_hp_delay_bar.value = total_cur
	_last_boss_hp_sum = total_cur


# =============================================================================
# NEXT FLOOR STAIRS TRIGGER
# =============================================================================
func _build_next_floor_stairs_trigger() -> void:
	_next_floor_trigger_root = Node3D.new()
	_next_floor_trigger_root.name = "NextFloorStairsTrigger"
	_next_floor_trigger_root.position = Vector3(0.0, 0.05, -24.6)
	_next_floor_trigger_root.visible = false
	add_child(_next_floor_trigger_root)

	_next_floor_beacon_ring = MeshInstance3D.new()
	_next_floor_beacon_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 1.05
	torus.outer_radius = 1.24
	torus.rings = 32
	torus.ring_segments = 6
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rmat.albedo_color = Color(0.92, 0.66, 1.0, 0.52)
	torus.material = rmat
	_next_floor_beacon_ring.mesh = torus
	_next_floor_beacon_ring.scale = Vector3(1.0, 0.22, 1.0)
	_next_floor_beacon_ring.add_to_group("combat_vfx")
	_next_floor_trigger_root.add_child(_next_floor_beacon_ring)

	_next_floor_title_label = Label3D.new()
	_next_floor_title_label.text = "TANGGA KE LANTAI 2"
	_next_floor_title_label.position = Vector3(0.0, 2.30, 0.0)
	_next_floor_title_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_next_floor_title_label.no_depth_test = true
	_next_floor_title_label.fixed_size = true
	_next_floor_title_label.shaded = false
	_next_floor_title_label.pixel_size = 0.00095
	_next_floor_title_label.font_size = 22
	_next_floor_title_label.outline_size = 6
	_next_floor_title_label.modulate = Color(0.90, 0.68, 1.0)
	_next_floor_title_label.outline_modulate = Color(0.04, 0.03, 0.06, 0.96)
	_next_floor_title_label.add_to_group("combat_vfx")
	_next_floor_trigger_root.add_child(_next_floor_title_label)

	_next_floor_prompt_root = Node3D.new()
	_next_floor_prompt_root.position = Vector3(0.0, 2.82, 0.0)
	_next_floor_prompt_root.visible = false
	_next_floor_trigger_root.add_child(_next_floor_prompt_root)

	_next_floor_prompt_diamond = MeshInstance3D.new()
	_next_floor_prompt_diamond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var d_box: BoxMesh = BoxMesh.new()
	d_box.size = Vector3(0.11, 0.11, 0.11)
	var d_mat: StandardMaterial3D = StandardMaterial3D.new()
	d_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	d_mat.albedo_color = Color(1.4, 1.15, 0.36, 1.0)
	d_box.material = d_mat
	_next_floor_prompt_diamond.mesh = d_box
	_next_floor_prompt_diamond.position = Vector3(0.0, -0.18, 0.0)
	_next_floor_prompt_diamond.rotation_degrees = Vector3(45.0, 0.0, 45.0)
	_next_floor_prompt_diamond.add_to_group("combat_vfx")
	_next_floor_prompt_root.add_child(_next_floor_prompt_diamond)

	_next_floor_prompt_label = Label3D.new()
	_next_floor_prompt_label.text = "[F] Lanjut ke Lantai 2"
	_next_floor_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_next_floor_prompt_label.no_depth_test = true
	_next_floor_prompt_label.fixed_size = true
	_next_floor_prompt_label.shaded = false
	_next_floor_prompt_label.pixel_size = 0.00105
	_next_floor_prompt_label.font_size = 25
	_next_floor_prompt_label.outline_size = 7
	_next_floor_prompt_label.modulate = Color(1.0, 0.93, 0.48, 1.0)
	_next_floor_prompt_label.outline_modulate = Color(0.05, 0.04, 0.02, 0.98)
	_next_floor_prompt_label.add_to_group("combat_vfx")
	_next_floor_prompt_root.add_child(_next_floor_prompt_label)


func _update_next_floor_trigger(delta: float) -> void:
	if not _vault_cleared or _next_floor_trigger_root == null or not _next_floor_trigger_root.visible:
		return
	if _next_floor_beacon_ring != null:
		var pulse: float = 1.0 + 0.05 * sin(_flicker_time * 3.2)
		_next_floor_beacon_ring.scale = Vector3(pulse, 0.22, pulse)
	if _next_floor_prompt_root != null and _next_floor_prompt_root.visible:
		_next_floor_prompt_root.position.y = 2.82 + 0.05 * sin(_flicker_time * 4.5)
		if _next_floor_prompt_diamond != null:
			_next_floor_prompt_diamond.rotate_y(delta * 2.8)

	var can_use: bool = false
	if is_instance_valid(_player) and not _player.is_dead() and not _player.is_ui_input_blocked():
		var diff: Vector3 = _player.global_position - _next_floor_trigger_root.global_position
		diff.y = 0.0
		can_use = diff.length() < 2.85

	if can_use != _next_floor_player_in_range:
		_next_floor_player_in_range = can_use
		if _next_floor_prompt_root != null:
			_next_floor_prompt_root.visible = _next_floor_player_in_range
		var prompt_txt: String = (
			"[F] Mulai Ulang dari Lantai 1"
			if current_floor >= PartyManager.MAX_TOWER_FLOOR
			else ("[F] Lanjut ke Lantai %d" % (current_floor + 1))
		)
		_on_shared_interact_prompt_changed(&"next_floor_stairs", _next_floor_player_in_range, prompt_txt)


func _on_next_floor_stairs_interacted() -> void:
	if _next_floor_toast_cooldown > 0.0:
		return
	_next_floor_toast_cooldown = 0.50
	if current_floor >= PartyManager.MAX_TOWER_FLOOR:
		_transition_to_floor(1, true, false)
	else:
		_transition_to_floor(current_floor + 1, false, false)


# =============================================================================
# SHARED PROP, DOORWAY, TORCH & ATMOSPHERE HELPERS
# =============================================================================
func _spawn_open_doorway(parent: Node3D, pos: Vector3, rot_y_deg: float, door_swing_deg: float) -> void:
	var dw: Node3D = D_WALL_DOORWAY.instantiate() as Node3D
	dw.position = pos
	dw.rotation_degrees.y = rot_y_deg
	parent.add_child(dw)
	var leaf: Node3D = _find_node_by_name_recursive(dw, "wall_doorway_door")
	if leaf != null:
		leaf.rotation_degrees.y = door_swing_deg


func _find_node_by_name_recursive(root: Node, target_name: String) -> Node3D:
	if root == null:
		return null
	if root.name == target_name and root is Node3D:
		return root as Node3D
	for child: Node in root.get_children():
		var found: Node3D = _find_node_by_name_recursive(child, target_name)
		if found != null:
			return found
	return null


func _spawn_decor(parent: Node3D, scene: PackedScene, pos: Vector3, rot_y_deg: float, scale_vec: Vector3) -> Node3D:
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


func _create_flame_tip(flame_hdr: Color, radius: float = 0.11) -> MeshInstance3D:
	var flame_tip: MeshInstance3D = MeshInstance3D.new()
	flame_tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.1
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = flame_hdr
	sph.material = mat
	flame_tip.mesh = sph
	flame_tip.add_to_group("combat_vfx")
	return flame_tip


func _spawn_tracked_torch(
	parent: Node3D,
	pos: Vector3,
	rot_y_deg: float,
	light_col: Color,
	energy: float,
	light_range: float,
	flicker_phase: float,
	light_list: Array[OmniLight3D],
	flame_list: Array[MeshInstance3D]
) -> void:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = rot_y_deg
	parent.add_child(holder)

	var inst: Node3D = D_TORCH_MOUNTED.instantiate() as Node3D
	holder.add_child(inst)

	var hdr: Color = Color(light_col.r * 2.25, light_col.g * 2.25, light_col.b * 2.25, 0.90)
	var flame_tip: MeshInstance3D = _create_flame_tip(hdr, 0.11)
	flame_tip.position = Vector3(0.0, 0.62, 0.42)
	holder.add_child(flame_tip)
	flame_list.append(flame_tip)

	var light: OmniLight3D = OmniLight3D.new()
	light.shadow_enabled = false
	light.light_color = light_col
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = 1.48
	light.position = Vector3(0.0, 0.72, 0.65)
	holder.add_child(light)
	light_list.append(light)
	_register_flicker_light(light, energy, light_range, flicker_phase, 7.6, 0.34)


func _spawn_candle_cluster(
	parent: Node3D,
	pos: Vector3,
	light_col: Color,
	energy: float,
	light_range: float,
	flicker_phase: float
) -> void:
	var holder: Node3D = Node3D.new()
	holder.position = pos
	parent.add_child(holder)

	var c_inst: Node3D = D_CANDLE_TRIPLE.instantiate() as Node3D
	c_inst.scale = Vector3(1.15, 1.15, 1.15)
	holder.add_child(c_inst)

	var light: OmniLight3D = OmniLight3D.new()
	light.shadow_enabled = false
	light.light_color = light_col
	light.light_energy = energy
	light.omni_range = light_range
	light.omni_attenuation = 1.55
	light.position = Vector3(0.0, 0.95, 0.0)
	holder.add_child(light)
	_register_flicker_light(light, energy, light_range, flicker_phase, 9.2, 0.22)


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
		var light_node: OmniLight3D = entry["light"] as OmniLight3D
		if not is_instance_valid(light_node):
			continue
		var base_energy: float = float(entry["base_energy"])
		var base_range: float = float(entry["base_range"])
		var phase: float = float(entry["phase"])
		var speed: float = float(entry["speed"])
		var amp: float = float(entry["amp"])
		var wave_a: float = sin(_flicker_time * speed + phase)
		var wave_b: float = sin(_flicker_time * (speed * 2.27) + phase * 1.6)
		var wave_c: float = cos(_flicker_time * (speed * 0.61) + phase * 0.5)
		var combined: float = wave_a * 0.52 + wave_b * 0.30 + wave_c * 0.18
		light_node.light_energy = maxf(0.35, base_energy + combined * amp)
		light_node.omni_range = maxf(2.0, base_range + combined * (amp * 0.60))


func _populate_atmosphere_dust_motes() -> void:
	if _atmosphere_root == null:
		return
	var motes: GPUParticles3D = GPUParticles3D.new()
	motes.name = "CryptDustMotes"
	motes.amount = 64
	motes.lifetime = 6.5
	motes.preprocess = 3.5
	motes.visibility_aabb = AABB(Vector3(-30.0, -1.0, -30.0), Vector3(44.0, 9.0, 52.0))
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.position = Vector3(-9.0, 2.6, -4.0)
	motes.add_to_group("combat_vfx")

	var pm: ParticleProcessMaterial = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(19.0, 2.2, 23.0)
	pm.direction = Vector3(0.2, 0.3, -0.1)
	pm.spread = 55.0
	pm.gravity = Vector3(0.0, 0.05, 0.0)
	pm.initial_velocity_min = 0.08
	pm.initial_velocity_max = 0.25
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.28
	pm.turbulence_noise_scale = 3.5
	motes.process_material = pm

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_color = Color(0.66, 0.78, 0.96, 0.34)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.11, 0.11)
	quad.material = mat
	motes.draw_pass_1 = quad
	_atmosphere_root.add_child(motes)


# =============================================================================
# RUNTIME NAVIGATION MESH BAKING
# =============================================================================
func _bake_dungeon_navigation_mesh() -> void:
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
# PLAYER, TOP-DOWN CAMERA & COMPANIONS
# =============================================================================
func _spawn_player_and_camera() -> void:
	_player = PLAYER_SCENE.instantiate() as Player25D
	var spawn_marker: Node3D = get_node_or_null("SpawnMarkers/PlayerSpawn") as Node3D
	_player.position = spawn_marker.global_position if spawn_marker != null else Vector3(-1.8, 0.05, 14.2)
	_player.rotation_degrees.y = 0.0
	add_child(_player)

	_camera_follow_anchor = Node3D.new()
	_camera_follow_anchor.name = "CameraFollowAnchor"
	add_child(_camera_follow_anchor)
	_update_camera_follow_anchor()

	_camera = Camera25D.new()
	_camera.name = "Camera25D"
	_camera.target = _camera_follow_anchor
	_camera.camera_offset = TOP_DOWN_CAM_OFFSET
	_camera.look_ahead_height = TOP_DOWN_LOOK_AHEAD_Y
	_camera.follow_smoothing = 9.5
	add_child(_camera)
	_camera.make_current()


func _update_camera_follow_anchor() -> void:
	if _camera_follow_anchor == null or not is_instance_valid(_player):
		return
	var ppos: Vector3 = _player.global_position
	_camera_follow_anchor.global_position = Vector3(
		clampf(ppos.x, -23.5, 6.2),
		ppos.y,
		clampf(ppos.z + TOP_DOWN_ANCHOR_Z_BIAS, -24.5, 15.8)
	)


func _compute_companion_spawn_pos(slot_idx: int) -> Vector3:
	if not is_instance_valid(_player):
		return Vector3(-1.8 + (-1.2 if slot_idx == 0 else 1.2), 0.05, 15.8)
	var back: Vector3 = _player.global_transform.basis.z
	back.y = 0.0
	back = back.normalized() if back.length_squared() > 0.001 else Vector3.BACK
	var right: Vector3 = _player.global_transform.basis.x
	right.y = 0.0
	right = right.normalized() if right.length_squared() > 0.001 else Vector3.RIGHT
	var side: float = -1.0 if (slot_idx % 2 == 0) else 1.0
	var raw: Vector3 = _player.global_position + back * 1.65 + right * (side * 1.35)
	return Vector3(
		clampf(raw.x, DUNGEON_BOUNDS_MIN.x, DUNGEON_BOUNDS_MAX.x),
		0.05,
		clampf(raw.z, DUNGEON_BOUNDS_MIN.y, DUNGEON_BOUNDS_MAX.y)
	)


func _configure_companion_for_dungeon(comp: CompanionAlly) -> void:
	comp.movement_bounds_min = DUNGEON_BOUNDS_MIN
	comp.movement_bounds_max = DUNGEON_BOUNDS_MAX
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
			_configure_companion_for_dungeon(reused)
			next_nodes.append(reused)
		else:
			var comp: CompanionAlly = COMPANION_SCENE.instantiate() as CompanionAlly
			_configure_companion_for_dungeon(comp)
			comp.position = _compute_companion_spawn_pos(slot_idx)
			comp.rotation_degrees.y = _player.rotation_degrees.y if is_instance_valid(_player) else 0.0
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


func _update_zone_banner() -> void:
	if _zone_banner_label == null or not is_instance_valid(_player):
		return
	var title: String = String(_floor_config.get("title", "Ancient Crypt"))
	var p2: Vector2 = Vector2(_player.global_position.x, _player.global_position.z)
	var room_enemies: int = _get_total_alive_enemy_count()

	if (ROOM_RECTS["entry"] as Rect2).has_point(p2):
		room_enemies = 0
	elif (ROOM_RECTS["pillar"] as Rect2).has_point(p2):
		room_enemies = _get_alive_enemy_count(&"pillar")
	elif (ROOM_RECTS["crypt"] as Rect2).has_point(p2):
		room_enemies = _get_alive_enemy_count(&"crypt")
	elif (ROOM_RECTS["vault"] as Rect2).has_point(p2):
		room_enemies = _get_alive_enemy_count(&"vault")

	_zone_banner_label.text = "%s — Lantai %d/%d | Musuh Ruang: %d | Rekor: Lt.%d" % [
		title,
		current_floor,
		PartyManager.MAX_TOWER_FLOOR,
		room_enemies,
		PartyManager.highest_tower_floor,
	]


# =============================================================================
# HUD, BOSS HEALTH BAR, VICTORY BANNER, GUILD MENU, BACKPACK & PAUSE MENU
# =============================================================================
func _build_hud() -> void:
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.name = "HUD"
	add_child(canvas)

	# 1. Minimalist Top-Left Player HUD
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
	var main_fill: StyleBoxFlat = StyleBoxFlat.new()
	main_fill.bg_color = Color(0.84, 0.14, 0.18, 1.0)
	main_fill.set_corner_radius_all(4)
	_hp_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	_hp_bar.add_theme_stylebox_override("fill", main_fill)
	bar_inset.add_child(_hp_bar)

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
	_stamina_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stamina_bar.show_percentage = false
	_stamina_bar.max_value = _player.max_stamina
	_stamina_bar.value = _player.current_stamina
	var stam_fill: StyleBoxFlat = StyleBoxFlat.new()
	stam_fill.bg_color = Color(0.96, 0.74, 0.18, 1.0)
	stam_fill.set_corner_radius_all(3)
	_stamina_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	_stamina_bar.add_theme_stylebox_override("fill", stam_fill)
	stam_inset.add_child(_stamina_bar)

	_stamina_flash_rect = ColorRect.new()
	_stamina_flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stamina_flash_rect.color = Color(1.0, 0.26, 0.08, 0.0)
	stam_inset.add_child(_stamina_flash_rect)

	# 2. Mini Party HUD, Gold, Bag, Order & Zone Banner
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
	_zone_banner_label.text = "Ancient Crypt — Lantai 1/5 | Musuh Ruang: 0 | Rekor: Lt.0"
	_zone_banner_label.add_theme_font_size_override("font_size", 11)
	_zone_banner_label.add_theme_color_override("font_color", Color(0.88, 0.80, 1.0, 0.95))
	_zone_banner_label.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.06, 0.95))
	_zone_banner_label.add_theme_constant_override("outline_size", 3)
	badge_row.add_child(_zone_banner_label)

	_party_slots_vbox = VBoxContainer.new()
	_party_slots_vbox.add_theme_constant_override("separation", 5)
	party_hud_root.add_child(_party_slots_vbox)

	_loot_feed_vbox = VBoxContainer.new()
	_loot_feed_vbox.add_theme_constant_override("separation", 4)
	party_hud_root.add_child(_loot_feed_vbox)

	# 3. Top-Center Boss Health Bar HUD (shown during Room 4 boss fight)
	var boss_anchor: CenterContainer = CenterContainer.new()
	boss_anchor.set_anchors_preset(Control.PRESET_TOP_WIDE)
	boss_anchor.offset_top = 14.0
	boss_anchor.offset_bottom = 86.0
	boss_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(boss_anchor)

	_boss_hud_panel = PanelContainer.new()
	_boss_hud_panel.visible = false
	_boss_hud_panel.custom_minimum_size = Vector2(440.0, 0.0)
	var b_style: StyleBoxFlat = StyleBoxFlat.new()
	b_style.bg_color = Color(0.08, 0.04, 0.06, 0.90)
	b_style.border_color = Color(0.96, 0.72, 0.24, 0.96)
	b_style.set_border_width_all(2)
	b_style.set_corner_radius_all(8)
	b_style.content_margin_left = 14.0
	b_style.content_margin_right = 14.0
	b_style.content_margin_top = 6.0
	b_style.content_margin_bottom = 8.0
	_boss_hud_panel.add_theme_stylebox_override("panel", b_style)
	boss_anchor.add_child(_boss_hud_panel)

	var b_vbox: VBoxContainer = VBoxContainer.new()
	b_vbox.add_theme_constant_override("separation", 4)
	_boss_hud_panel.add_child(b_vbox)

	var b_top_row: HBoxContainer = HBoxContainer.new()
	b_vbox.add_child(b_top_row)

	_boss_name_label = Label.new()
	_boss_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_name_label.text = "SKELETON CAPTAIN"
	_boss_name_label.add_theme_font_size_override("font_size", 14)
	_boss_name_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	b_top_row.add_child(_boss_name_label)

	_boss_status_label = Label.new()
	_boss_status_label.text = "READY"
	_boss_status_label.add_theme_font_size_override("font_size", 11)
	_boss_status_label.add_theme_color_override("font_color", Color(0.84, 0.88, 0.96))
	b_top_row.add_child(_boss_status_label)

	var b_bar_outer: Control = Control.new()
	b_bar_outer.custom_minimum_size = Vector2(412.0, 18.0)
	b_vbox.add_child(b_bar_outer)

	var b_bar_bg: Panel = Panel.new()
	b_bar_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bbg_style: StyleBoxFlat = StyleBoxFlat.new()
	bbg_style.bg_color = Color(0.04, 0.02, 0.03, 0.95)
	bbg_style.set_corner_radius_all(4)
	b_bar_bg.add_theme_stylebox_override("panel", bbg_style)
	b_bar_outer.add_child(b_bar_bg)

	_boss_hp_delay_bar = ProgressBar.new()
	_boss_hp_delay_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_hp_delay_bar.show_percentage = false
	var b_delay_fill: StyleBoxFlat = StyleBoxFlat.new()
	b_delay_fill.bg_color = Color(1.0, 0.82, 0.36, 0.92)
	b_delay_fill.set_corner_radius_all(4)
	_boss_hp_delay_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	_boss_hp_delay_bar.add_theme_stylebox_override("fill", b_delay_fill)
	b_bar_outer.add_child(_boss_hp_delay_bar)

	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_hp_bar.show_percentage = false
	var b_main_fill: StyleBoxFlat = StyleBoxFlat.new()
	b_main_fill.bg_color = Color(0.92, 0.16, 0.18, 1.0)
	b_main_fill.set_corner_radius_all(4)
	_boss_hp_bar.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	_boss_hp_bar.add_theme_stylebox_override("fill", b_main_fill)
	b_bar_outer.add_child(_boss_hp_bar)

	_boss_hp_value_label = Label.new()
	_boss_hp_value_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_hp_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_hp_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_boss_hp_value_label.add_theme_font_size_override("font_size", 11)
	_boss_hp_value_label.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94))
	_boss_hp_value_label.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.02, 0.96))
	_boss_hp_value_label.add_theme_constant_override("outline_size", 3)
	b_bar_outer.add_child(_boss_hp_value_label)
	_disable_hud_input_blocking(boss_anchor)

	# 4. Grand Victory Banner (TOWER CONQUERED!)
	var vic_anchor: CenterContainer = CenterContainer.new()
	vic_anchor.set_anchors_preset(Control.PRESET_TOP_WIDE)
	vic_anchor.offset_top = 122.0
	vic_anchor.offset_bottom = 220.0
	vic_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(vic_anchor)

	_victory_banner_panel = PanelContainer.new()
	_victory_banner_panel.visible = false
	var v_style: StyleBoxFlat = StyleBoxFlat.new()
	v_style.bg_color = Color(0.14, 0.10, 0.04, 0.94)
	v_style.border_color = Color(1.0, 0.86, 0.28, 1.0)
	v_style.set_border_width_all(3)
	v_style.set_corner_radius_all(12)
	v_style.content_margin_left = 28.0
	v_style.content_margin_right = 28.0
	v_style.content_margin_top = 12.0
	v_style.content_margin_bottom = 12.0
	_victory_banner_panel.add_theme_stylebox_override("panel", v_style)
	vic_anchor.add_child(_victory_banner_panel)

	var v_vbox: VBoxContainer = VBoxContainer.new()
	v_vbox.add_theme_constant_override("separation", 4)
	_victory_banner_panel.add_child(v_vbox)

	var v_title: Label = Label.new()
	v_title.text = "TOWER CONQUERED!"
	v_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v_title.add_theme_font_size_override("font_size", 28)
	v_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.34))
	v_title.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.01, 0.98))
	v_title.add_theme_constant_override("outline_size", 5)
	v_vbox.add_child(v_title)

	var v_sub: Label = Label.new()
	v_sub.text = "Seluruh 5 Lantai Ancient Crypt telah ditaklukkan! Buka Peti Emas Agung atau pulang ke Desa Oakvale."
	v_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v_sub.add_theme_font_size_override("font_size", 12)
	v_sub.add_theme_color_override("font_color", Color(0.98, 0.95, 0.84))
	v_vbox.add_child(v_sub)
	_disable_hud_input_blocking(vic_anchor)

	# 5. Bottom-Center Shared Interact Prompt Pill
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
	p_style.content_margin_left = 14.0
	p_style.content_margin_right = 14.0
	p_style.content_margin_top = 6.0
	p_style.content_margin_bottom = 6.0
	_interact_prompt_panel.add_theme_stylebox_override("panel", p_style)
	prompt_anchor.add_child(_interact_prompt_panel)

	_interact_prompt_label = Label.new()
	_interact_prompt_label.text = "[F] Interaksi"
	_interact_prompt_label.add_theme_font_size_override("font_size", 14)
	_interact_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.46))
	_interact_prompt_panel.add_child(_interact_prompt_label)
	_disable_hud_input_blocking(prompt_anchor)

	if is_instance_valid(_side_crypt_chest):
		_side_crypt_chest.prompt_changed.connect(func(vis: bool, txt: String) -> void:
			_on_shared_interact_prompt_changed(&"side_crypt_chest", vis, txt)
		)
	if is_instance_valid(_vault_gold_chest):
		_vault_gold_chest.prompt_changed.connect(func(vis: bool, txt: String) -> void:
			_on_shared_interact_prompt_changed(&"vault_gold_chest", vis, txt)
		)
	if is_instance_valid(_exit_forest_portal):
		_exit_forest_portal.prompt_changed.connect(func(vis: bool, txt: String) -> void:
			_on_shared_interact_prompt_changed(&"exit_forest_portal", vis, txt)
		)
	if is_instance_valid(_return_oakvale_portal):
		_return_oakvale_portal.prompt_changed.connect(func(vis: bool, txt: String) -> void:
			_on_shared_interact_prompt_changed(&"return_oakvale_portal", vis, txt)
		)

	# 6. Hidden Debug Panel ([F1])
	_debug_panel = PanelContainer.new()
	_debug_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_debug_panel.offset_left = -485.0
	_debug_panel.offset_top = 18.0
	_debug_panel.offset_right = -20.0
	_debug_panel.visible = false
	var dbg_style: StyleBoxFlat = StyleBoxFlat.new()
	dbg_style.bg_color = Color(0.07, 0.09, 0.14, 0.88)
	dbg_style.border_color = Color(0.62, 0.44, 0.92, 0.80)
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

	_debug_title_label = Label.new()
	_debug_title_label.text = "DUNGEON TOWER — LANTAI %d/%d DEBUG [F1 to Hide]" % [current_floor, PartyManager.MAX_TOWER_FLOOR]
	_debug_title_label.add_theme_color_override("font_color", Color(0.90, 0.72, 1.0))
	_debug_title_label.add_theme_font_size_override("font_size", 13)
	dbg_vbox.add_child(_debug_title_label)

	var dbg_status_row: HBoxContainer = HBoxContainer.new()
	dbg_status_row.add_theme_constant_override("separation", 10)
	dbg_vbox.add_child(dbg_status_row)

	_debug_profile_label = Label.new()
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
		+ "[LMB] Attack  [RMB] Parry / Special / Aim  [F] Interaksi  [I/B] Backpack\n"
		+ "[Q] Order  [G] Guild  [T] AI  "
		+ ("[R] Reset Lantai  [N] Next Floor  " if OS.is_debug_build() else "")
		+ "[Esc] Pause"
	)
	dbg_controls.add_theme_color_override("font_color", Color(0.82, 0.85, 0.92))
	dbg_controls.add_theme_font_size_override("font_size", 11)
	dbg_vbox.add_child(dbg_controls)

	_disable_hud_input_blocking(hud_row)
	_disable_hud_input_blocking(party_hud_root)
	_disable_hud_input_blocking(_debug_panel)

	# 7. Overlays
	_build_guild_menu(canvas)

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
	_refresh_debug_shield_label(_player.get_active_shield())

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

		var icon_tex: TextureRect = TextureRect.new()
		icon_tex.custom_minimum_size = Vector2(22.0, 22.0)
		icon_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_tex.texture = cls.get_hud_icon() if (cls != null and cls.get_hud_icon() != null) else ICON_MELEE
		row.add_child(icon_tex)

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
			else:
				hp_txt.text = "%d/%d" % [roundi(comp.current_hp), roundi(comp.max_hp)]
				hp_txt.add_theme_color_override("font_color", Color(0.72, 0.95, 0.86))
				bar_fill.bg_color = Color(0.24, 0.88, 0.68, 1.0)

		refresh_row_fn.call()
		comp.health_changed.connect(func(_c: float, _m: float) -> void: refresh_row_fn.call())
		comp.downed_changed.connect(func(_d: bool) -> void: refresh_row_fn.call())

		_disable_hud_input_blocking(card)
		_party_slots_vbox.add_child(card)


func _build_guild_menu(canvas: CanvasLayer) -> void:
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

	_guild_modal_panel = PanelContainer.new()
	_guild_modal_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_guild_modal_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_guild_modal_panel.custom_minimum_size = Vector2(760.0, 480.0)
	var mstyle: StyleBoxFlat = StyleBoxFlat.new()
	mstyle.bg_color = Color(0.08, 0.10, 0.16, 0.96)
	mstyle.border_color = Color(0.84, 0.66, 0.32, 0.96)
	mstyle.set_border_width_all(2)
	mstyle.set_corner_radius_all(12)
	mstyle.content_margin_left = 16.0
	mstyle.content_margin_right = 16.0
	mstyle.content_margin_top = 12.0
	mstyle.content_margin_bottom = 12.0
	_guild_modal_panel.add_theme_stylebox_override("panel", mstyle)
	safe_margin.add_child(_guild_modal_panel)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 8)
	_guild_modal_panel.add_child(root_vbox)

	var header_row: HBoxContainer = HBoxContainer.new()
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

	root_vbox.add_child(HSeparator.new())

	var body_scroll: ScrollContainer = ScrollContainer.new()
	body_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(body_scroll)

	var content_vbox: VBoxContainer = VBoxContainer.new()
	content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vbox.add_theme_constant_override("separation", 8)
	body_scroll.add_child(content_vbox)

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
		var cv: VBoxContainer = VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 4)
		ccard.add_child(cv)
		var cname: Label = Label.new()
		cname.text = cls.display_name
		cname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cname.add_theme_font_size_override("font_size", 13)
		cv.add_child(cname)
		var sbtn: Button = Button.new()
		sbtn.focus_mode = Control.FOCUS_NONE
		var cls_ref: ClassProfile = cls
		sbtn.pressed.connect(func() -> void:
			PartyManager.set_player_class(cls_ref)
			_refresh_guild_menu_state()
		)
		cv.add_child(sbtn)
		_guild_class_grid.add_child(ccard)
		_guild_class_buttons[cls.class_id] = sbtn

	var sec2_top: HBoxContainer = HBoxContainer.new()
	content_vbox.add_child(sec2_top)

	_guild_party_header_label = Label.new()
	_guild_party_header_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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

	_guild_slot_labels.clear()
	_guild_slot_dismiss_btns.clear()
	var slots_row: HBoxContainer = HBoxContainer.new()
	content_vbox.add_child(slots_row)
	for s_idx: int in range(PartyManager.MAX_COMPANIONS):
		var spanel: PanelContainer = PanelContainer.new()
		spanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sh: HBoxContainer = HBoxContainer.new()
		spanel.add_child(sh)
		var slbl: Label = Label.new()
		slbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sh.add_child(slbl)
		_guild_slot_labels.append(slbl)
		var xbtn: Button = Button.new()
		xbtn.text = "Dismiss"
		xbtn.focus_mode = Control.FOCUS_NONE
		var slot_cap: int = s_idx
		xbtn.pressed.connect(func() -> void:
			PartyManager.dismiss_companion_at(slot_cap)
			_refresh_guild_menu_state()
		)
		sh.add_child(xbtn)
		_guild_slot_dismiss_btns.append(xbtn)
		slots_row.add_child(spanel)

	_guild_recruit_buttons.clear()
	_guild_dismiss_buttons.clear()
	_guild_count_labels.clear()
	for cls: ClassProfile in PartyManager.get_all_classes():
		var rh: HBoxContainer = HBoxContainer.new()
		var rlbl: Label = Label.new()
		rlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rlbl.text = "%s — HP %d | Spd %.1f" % [cls.display_name, roundi(cls.max_hp), cls.move_speed]
		rh.add_child(rlbl)
		var clbl: Label = Label.new()
		rh.add_child(clbl)
		_guild_count_labels[cls.class_id] = clbl
		var cls_ref: ClassProfile = cls
		var rbtn: Button = Button.new()
		rbtn.text = "+ Recruit"
		rbtn.focus_mode = Control.FOCUS_NONE
		rbtn.pressed.connect(func() -> void:
			PartyManager.recruit_companion(cls_ref)
			_refresh_guild_menu_state()
		)
		rh.add_child(rbtn)
		_guild_recruit_buttons[cls.class_id] = rbtn
		var dbtn: Button = Button.new()
		dbtn.text = "- Dismiss"
		dbtn.focus_mode = Control.FOCUS_NONE
		dbtn.pressed.connect(func() -> void:
			PartyManager.dismiss_companion_by_class(cls_ref.class_id)
			_refresh_guild_menu_state()
		)
		rh.add_child(dbtn)
		_guild_dismiss_buttons[cls.class_id] = dbtn
		content_vbox.add_child(rh)

	_refresh_guild_menu_state()


func _refresh_guild_menu_state() -> void:
	if _guild_overlay == null:
		return
	var active_cls: ClassProfile = PartyManager.player_class
	for cls: ClassProfile in PartyManager.get_all_classes():
		var btn: Button = _guild_class_buttons.get(cls.class_id, null) as Button
		if btn != null:
			var is_current: bool = (active_cls != null and active_cls.class_id == cls.class_id)
			btn.text = "ACTIVE" if is_current else ("Play " + cls.display_name)
			btn.disabled = is_current

	var comps: Array[ClassProfile] = PartyManager.recruited_companions
	if _guild_party_header_label != null:
		_guild_party_header_label.text = "COMPANION AI PARTY (%d / %d)" % [comps.size(), PartyManager.MAX_COMPANIONS]
	if _guild_order_btn != null:
		_guild_order_btn.text = "Order: %s [Q]" % PartyManager.get_command_mode_name()
	if _guild_clear_btn != null:
		_guild_clear_btn.disabled = comps.is_empty()

	for s_idx: int in range(_guild_slot_labels.size()):
		var slbl: Label = _guild_slot_labels[s_idx]
		var xbtn: Button = _guild_slot_dismiss_btns[s_idx]
		if s_idx < comps.size() and comps[s_idx] != null:
			slbl.text = "Slot %d: %s" % [s_idx + 1, comps[s_idx].display_name]
			xbtn.visible = true
		else:
			slbl.text = "Slot %d: (Empty)" % [s_idx + 1]
			xbtn.visible = false

	var can_add: bool = PartyManager.can_recruit()
	for cls: ClassProfile in PartyManager.get_all_classes():
		var count: int = PartyManager.get_recruited_count_for_class(cls.class_id)
		var clbl: Label = _guild_count_labels.get(cls.class_id, null) as Label
		if clbl != null:
			clbl.text = "x%d" % count if count > 0 else ""
		var rbtn: Button = _guild_recruit_buttons.get(cls.class_id, null) as Button
		if rbtn != null:
			rbtn.disabled = not can_add
		var dbtn: Button = _guild_dismiss_buttons.get(cls.class_id, null) as Button
		if dbtn != null:
			dbtn.disabled = (count <= 0)


func _is_any_modal_open() -> bool:
	var guild_open: bool = _guild_overlay != null and _guild_overlay.visible
	var bag_open: bool = _backpack_overlay != null and _backpack_overlay.visible
	return guild_open or bag_open


func _sync_player_modal_input_block() -> void:
	var paused_open: bool = _pause_menu != null and _pause_menu.is_menu_open()
	if is_instance_valid(_player):
		_player.set_ui_input_blocked(_is_any_modal_open() or paused_open or _is_floor_transitioning)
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
		_refresh_guild_menu_state()


func _on_party_companions_changed(_companions: Array[ClassProfile]) -> void:
	_sync_companions_in_map(true)


func _on_party_command_mode_changed(_new_mode: int, _mode_name: String) -> void:
	_update_command_badge(true)
	_refresh_guild_menu_state()


func _update_command_badge(animate_pop: bool) -> void:
	if _command_badge_label == null or _command_badge_style == null:
		return
	if PartyManager.is_attack_command():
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
		_command_pop_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_command_pop_tween.tween_property(_command_badge_panel, "scale", Vector2.ONE, 0.18)


func _apply_player_class_to_hud(cls: ClassProfile, animate_pop: bool) -> void:
	if cls == null:
		return
	if _player_class_title_label != null:
		_player_class_title_label.text = cls.display_name.to_upper()
	if _debug_profile_label != null:
		var active_atk: AttackProfile = _player.get_active_profile() if is_instance_valid(_player) else cls.attack_profile
		_debug_profile_label.text = "Class: %s (%s)" % [cls.display_name, active_atk.display_name if active_atk != null else "Unarmed"]
	if _weapon_icon_rect != null:
		var eq_w: ItemData = InventoryManager.equipped_weapon
		var tex: Texture2D = eq_w.get_icon() if (eq_w != null and eq_w.is_usable_by_class(cls.class_id)) else null
		if tex == null:
			tex = cls.get_hud_icon()
		_weapon_icon_rect.texture = tex if tex != null else ICON_MELEE
	if animate_pop and _weapon_frame != null:
		if _icon_pop_tween != null and _icon_pop_tween.is_valid():
			_icon_pop_tween.kill()
		_weapon_frame.pivot_offset = _weapon_frame.size * 0.5
		_weapon_frame.scale = Vector2(1.20, 1.20)
		_icon_pop_tween = create_tween()
		_icon_pop_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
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
		_gold_badge_panel.scale = Vector2(1.18, 1.18)
		_gold_pop_tween = create_tween()
		_gold_pop_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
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
	pstyle.bg_color = Color(0.06, 0.08, 0.13, 0.88)
	pstyle.border_color = Color(color.r, color.g, color.b, 0.90)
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
	tw.tween_interval(1.85)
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
	_debug_shield_label.text = ("Active Shield: " + shield.format_summary()) if shield != null else "Active Shield: None"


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
		&"guard":
			_weapon_frame_style.border_color = FRAME_BORDER_GUARD
			_weapon_frame_style.bg_color = FRAME_BG_GUARD
			_weapon_frame_style.set_border_width_all(3)
		_:
			_weapon_frame_style.border_color = FRAME_BORDER_DEFAULT
			_weapon_frame_style.bg_color = FRAME_BG_DEFAULT
			_weapon_frame_style.set_border_width_all(3)


func _on_player_health_changed(current: float, max_val: float) -> void:
	if _hp_bar == null or _hp_delay_bar == null or _hp_label == null:
		return
	_hp_bar.max_value = max_val
	_hp_bar.value = current
	_hp_delay_bar.max_value = max_val
	_hp_label.text = "%d / %d" % [roundi(current), roundi(max_val)]
	if _hp_delay_tween != null and _hp_delay_tween.is_valid():
		_hp_delay_tween.kill()
	if current < _last_hp_value:
		_hp_delay_tween = create_tween()
		_hp_delay_tween.tween_interval(0.28)
		_hp_delay_tween.tween_property(_hp_delay_bar, "value", current, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		_hp_delay_bar.value = current
	_last_hp_value = current


func _on_player_stamina_changed(current: float, max_val: float) -> void:
	if _stamina_bar == null:
		return
	_stamina_bar.max_value = max_val
	_stamina_bar.value = current


func _on_player_stamina_insufficient(_req: float, _cur: float) -> void:
	if _stamina_flash_rect == null:
		return
	if _stamina_flash_tween != null and _stamina_flash_tween.is_valid():
		_stamina_flash_tween.kill()
	_stamina_flash_rect.color = Color(1.0, 0.24, 0.12, 0.72)
	_stamina_flash_tween = create_tween()
	_stamina_flash_tween.tween_property(_stamina_flash_rect, "color:a", 0.0, 0.28)


func _update_ai_label() -> void:
	if _debug_ai_label == null:
		return
	_debug_ai_label.text = "Enemy AI [T]: " + ("ON" if _ai_active else "PAUSED")
	_debug_ai_label.add_theme_color_override(
		"font_color",
		Color(0.50, 0.96, 0.64) if _ai_active else Color(1.0, 0.56, 0.42)
	)


func _disable_hud_input_blocking(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in node.get_children():
		_disable_hud_input_blocking(child)
