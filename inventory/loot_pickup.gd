class_name LootPickup
extends Node3D
## Physical 3D Shiny Loot Drop spawned by defeated Skeleton Enemies.
## Strictly typed for Godot 4.8.
## Features:
##  - Parabolic pop-out landing arc onto nearby ground
##  - Gentle floating bob + rotation + glowing core/coin visual + point light + sparkles
##  - Auto-magnet flight into Player when distance < 2.4m
##  - Automatic deposit into `InventoryManager` + floating 3D callout text (+15 Gold, +1 Skeleton Bone, etc.)
##  - Safe full-backpack handling (stays on ground with throttled warning if Backpack is 20/20 full).

const COIN_STACK_SCENE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/coin_stack_small.gltf")

const MAGNET_RADIUS: float = 2.4
const COLLECT_DISTANCE: float = 0.44
const POP_DURATION: float = 0.34
const PICKUP_READY_DELAY: float = 0.36

var is_gold: bool = true
var gold_amount: int = 15
var item_data: ItemData = null
var item_qty: int = 1

var _visual_pivot: Node3D = null
var _ground_ring: MeshInstance3D = null
var _light: OmniLight3D = null
var _glow_color: Color = Color(1.0, 0.85, 0.28)

var _spawn_origin: Vector3 = Vector3.ZERO
var _landing_pos: Vector3 = Vector3.ZERO
var _elapsed: float = 0.0
var _bob_phase: float = 0.0
var _magnet_locked: bool = false
var _magnet_speed: float = 8.0
var _collected: bool = false
var _full_warn_cooldown: float = 0.0


static func spawn_gold_drop(scene_parent: Node, origin_pos: Vector3, land_pos: Vector3, amount: int) -> LootPickup:
	var drop: LootPickup = LootPickup.new()
	drop.is_gold = true
	drop.gold_amount = maxi(1, amount)
	drop._spawn_origin = origin_pos
	drop._landing_pos = land_pos
	scene_parent.add_child(drop)
	drop.global_position = origin_pos
	drop._setup_visuals()
	return drop


static func spawn_item_drop(scene_parent: Node, origin_pos: Vector3, land_pos: Vector3, item: ItemData, qty: int = 1) -> LootPickup:
	var drop: LootPickup = LootPickup.new()
	drop.is_gold = false
	drop.item_data = item
	drop.item_qty = maxi(1, qty)
	drop._spawn_origin = origin_pos
	drop._landing_pos = land_pos
	scene_parent.add_child(drop)
	drop.global_position = origin_pos
	drop._setup_visuals()
	return drop


func _ready() -> void:
	add_to_group("loot_pickups")
	add_to_group("combat_vfx")
	_bob_phase = randf() * TAU


func _setup_visuals() -> void:
	if is_gold:
		_glow_color = Color(1.0, 0.84, 0.24)
	elif item_data != null:
		if item_data.item_type == ItemData.ItemType.CONSUMABLE:
			_glow_color = Color(1.0, 0.34, 0.48)
		elif item_data.rarity == "Rare":
			_glow_color = Color(1.0, 0.78, 0.22)
		elif item_data.rarity == "Uncommon":
			_glow_color = Color(0.32, 0.95, 0.56)
		else:
			_glow_color = Color(0.86, 0.92, 1.0)

	# 1. Soft Ground Halo Ring
	_ground_ring = MeshInstance3D.new()
	_ground_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.16
	torus.outer_radius = 0.22
	torus.rings = 18
	torus.ring_segments = 6
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rmat.albedo_color = Color(_glow_color.r, _glow_color.g, _glow_color.b, 0.52)
	torus.material = rmat
	_ground_ring.mesh = torus
	_ground_ring.position = Vector3(0.0, 0.03, 0.0)
	add_child(_ground_ring)

	# 2. Floating Bobbing Pivot
	_visual_pivot = Node3D.new()
	_visual_pivot.position = Vector3(0.0, 0.36, 0.0)
	add_child(_visual_pivot)

	if is_gold:
		var coins: Node3D = COIN_STACK_SCENE.instantiate() as Node3D
		coins.scale = Vector3(0.56, 0.56, 0.56)
		coins.position = Vector3(0.0, -0.08, 0.0)
		_visual_pivot.add_child(coins)

		var aura: MeshInstance3D = _make_glow_sphere(0.18, Color(1.5, 1.2, 0.3, 0.36))
		_visual_pivot.add_child(aura)
	else:
		# Radiant Gem / Potion Orb / Relic Shard + Outer Aura
		var core_mi: MeshInstance3D = MeshInstance3D.new()
		core_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if item_data != null and item_data.item_type == ItemData.ItemType.CONSUMABLE:
			var orb: SphereMesh = SphereMesh.new()
			orb.radius = 0.13
			orb.height = 0.26
			var omat: StandardMaterial3D = StandardMaterial3D.new()
			omat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			omat.albedo_color = Color(1.35, 0.28, 0.44, 1.0)
			orb.material = omat
			core_mi.mesh = orb
		else:
			var gem: BoxMesh = BoxMesh.new()
			gem.size = Vector3(0.17, 0.17, 0.17)
			var gmat: StandardMaterial3D = StandardMaterial3D.new()
			gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			gmat.albedo_color = Color(_glow_color.r * 1.25, _glow_color.g * 1.25, _glow_color.b * 1.25, 1.0)
			gem.material = gmat
			core_mi.mesh = gem
			core_mi.rotation_degrees = Vector3(45.0, 20.0, 45.0)
		_visual_pivot.add_child(core_mi)

		var shell: MeshInstance3D = _make_glow_sphere(0.20, Color(_glow_color.r, _glow_color.g, _glow_color.b, 0.38))
		_visual_pivot.add_child(shell)

	# 3. Tiny Rising Sparkle Motes
	var sparks: CPUParticles3D = CPUParticles3D.new()
	sparks.amount = 6
	sparks.lifetime = 0.85
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.16
	sparks.direction = Vector3(0.0, 1.0, 0.0)
	sparks.spread = 25.0
	sparks.gravity = Vector3(0.0, 0.45, 0.0)
	sparks.initial_velocity_min = 0.15
	sparks.initial_velocity_max = 0.42
	var smesh: SphereMesh = SphereMesh.new()
	smesh.radius = 0.028
	smesh.height = 0.056
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smesh.material = smat
	sparks.mesh = smesh
	var sgrad: Gradient = Gradient.new()
	sgrad.set_color(0, Color(1.4, 1.4, 1.4, 0.9))
	sgrad.set_color(1, Color(_glow_color.r, _glow_color.g, _glow_color.b, 0.0))
	sparks.color_ramp = sgrad
	_visual_pivot.add_child(sparks)

	# 4. Warm Point Light
	_light = OmniLight3D.new()
	_light.light_color = _glow_color
	_light.light_energy = 1.55
	_light.omni_range = 2.4
	_light.omni_attenuation = 1.5
	_light.position = Vector3(0.0, 0.35, 0.0)
	add_child(_light)


func _make_glow_sphere(radius: float, col: Color) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.0
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = col
	sph.material = mat
	mi.mesh = sph
	return mi


func _process(delta: float) -> void:
	if _collected:
		return

	_elapsed += delta
	if _full_warn_cooldown > 0.0:
		_full_warn_cooldown = maxf(0.0, _full_warn_cooldown - delta)

	if _visual_pivot != null:
		_visual_pivot.rotate_y(delta * 2.5)
		_visual_pivot.position.y = 0.34 + 0.075 * sin(_elapsed * 4.0 + _bob_phase)

	# Phase 1: Initial parabolic pop arc from defeated Skeleton onto nearby ground
	if _elapsed < POP_DURATION and not _magnet_locked:
		var t: float = clampf(_elapsed / POP_DURATION, 0.0, 1.0)
		var horiz: Vector3 = _spawn_origin.lerp(_landing_pos, t)
		var arc_h: float = sin(t * PI) * 0.72
		global_position = Vector3(horiz.x, lerpf(_spawn_origin.y, _landing_pos.y, t) + arc_h, horiz.z)
		return
	elif not _magnet_locked:
		global_position = _landing_pos

	if _elapsed < PICKUP_READY_DELAY:
		return

	# Phase 2: Check distance to alive Player (< 2.4m auto-magnet)
	var player_node: Node3D = _find_alive_player()
	if player_node == null:
		_magnet_locked = false
		return

	var target_chest: Vector3 = player_node.global_position + Vector3(0.0, 0.92, 0.0)
	var flat_diff: Vector3 = player_node.global_position - global_position
	flat_diff.y = 0.0
	var flat_dist: float = flat_diff.length()

	if not _magnet_locked:
		if flat_dist < MAGNET_RADIUS:
			if not is_gold and item_data != null and not InventoryManager.can_fit_item(item_data, item_qty):
				if flat_dist < 1.35 and _full_warn_cooldown <= 0.0:
					_full_warn_cooldown = 2.4
					InventoryManager.add_item(item_data, item_qty, true)
					HitFeedback.spawn_loot_callout(
						"Backpack Penuh!",
						player_node.global_position + Vector3(0.0, 2.25, 0.0),
						Color(1.0, 0.42, 0.42)
					)
				return
			_magnet_locked = true
			_magnet_speed = 7.5
			if _ground_ring != null:
				_ground_ring.visible = false

	if _magnet_locked:
		if not is_gold and item_data != null and not InventoryManager.can_fit_item(item_data, item_qty):
			_magnet_locked = false
			_landing_pos = Vector3(global_position.x, _landing_pos.y, global_position.z)
			if _ground_ring != null:
				_ground_ring.visible = true
			return

		_magnet_speed = minf(24.0, _magnet_speed + 34.0 * delta)
		global_position = global_position.move_toward(target_chest, _magnet_speed * delta)
		if global_position.distance_to(target_chest) <= COLLECT_DISTANCE:
			_collect_into_player(player_node)


func _find_alive_player() -> Node3D:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	var p: Node = tree.get_first_node_in_group("player")
	if p == null or not is_instance_valid(p) or not (p is Node3D):
		return null
	if p.has_method("is_dead") and bool(p.call("is_dead")):
		return null
	return p as Node3D


func collect_before_transition(player_node: Node3D, spawn_pos: Vector3) -> void:
	_collect_into_player(player_node)
	if not _collected:
		# Carry overflow to the next entrance instead of deleting it.
		_spawn_origin = spawn_pos
		_landing_pos = spawn_pos
		global_position = spawn_pos


func _collect_into_player(player_node: Node3D) -> void:
	if _collected:
		return
	var callout_pos: Vector3 = player_node.global_position + Vector3(0.0, 2.05, 0.0)

	if is_gold:
		_collected = true
		InventoryManager.add_gold(gold_amount, true)
		SaveManager.mark_inventory_dirty()
		HitFeedback.spawn_loot_callout("+%d Gold" % gold_amount, callout_pos, Color(1.0, 0.86, 0.28))
		HitFeedback.spawn_hit_spark(global_position, _glow_color)
		queue_free()
	elif item_data != null:
		if InventoryManager.add_item(item_data, item_qty, true):
			_collected = true
			SaveManager.mark_inventory_dirty()
			var msg: String = "+%d %s" % [item_qty, item_data.display_name]
			HitFeedback.spawn_loot_callout(msg, callout_pos, item_data.get_rarity_color())
			HitFeedback.spawn_hit_spark(global_position, _glow_color)
			queue_free()
		else:
			_magnet_locked = false
			_landing_pos = Vector3(global_position.x, _landing_pos.y, global_position.z)
			if _ground_ring != null:
				_ground_ring.visible = true
