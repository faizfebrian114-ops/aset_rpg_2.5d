class_name InteractableChest
extends StaticBody3D
## Interactive 2.5D Treasure Chest (`chest_gold.gltf`) for Zone 3 Sanctuary Altar.
## Strictly typed for Godot 4.8.
## Features:
##  - Proximity detection (< 2.6m) displaying floating 3D prompt `[F] Buka Peti` + HUD prompt signal
##  - [F] (`interact` action): Hinged lid opening + scale bounce + golden particle fountain + warm glow
##  - Grants +75 Gold, 2x Health Potion, 1x Ancient Ruby, and 1x class-matched Rare Weapon
##  - Full `reset_chest()` support when pressing [R] to reset arena encounters.

signal chest_opened
signal prompt_changed(visible_prompt: bool, prompt_text: String)

@export var interact_radius: float = 2.6
@export var gold_reward: int = 75
@export var potion_reward_qty: int = 2
@export var ruby_reward_qty: int = 1
@export var grant_rare_weapon: bool = true
@export var is_locked: bool = false
@export var chest_prompt_text: String = "[F] Buka Peti"
@export var locked_prompt_text: String = "Terkunci — Kalahkan Penjaga Ruangan"

var is_opened: bool = false

var _visual_root: Node3D = null
var _lid_node: Node3D = null
var _base_visual_scale: Vector3 = Vector3.ONE
var _prompt_root: Node3D = null
var _prompt_label: Label3D = null
var _prompt_diamond: MeshInstance3D = null
var _chest_light: OmniLight3D = null
var _idle_sparkles: CPUParticles3D = null
var _burst_particles: CPUParticles3D = null
var _open_tween: Tween = null
var _player_in_range: bool = false
var _anim_time: float = 0.0


func _ready() -> void:
	add_to_group("interactable_chests")
	_visual_root = get_node_or_null("ChestGoldVisual") as Node3D
	if _visual_root == null:
		for child: Node in get_children():
			if child is Node3D and not (child is CollisionShape3D):
				_visual_root = child as Node3D
				break
	if _visual_root != null:
		_base_visual_scale = _visual_root.scale
		_lid_node = _find_node_by_name_recursive(_visual_root, "chest_gold_lid")
		if _lid_node == null:
			_lid_node = _find_node_by_name_recursive(_visual_root, "chest_lid")

	_build_chest_vfx_and_prompt()
	_apply_lock_visual_state()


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


func _build_chest_vfx_and_prompt() -> void:
	# 1. Warm Sanctuary Treasure Light (subtle shimmer when closed, rich golden glow when opened)
	_chest_light = OmniLight3D.new()
	_chest_light.name = "ChestGlowLight"
	_chest_light.shadow_enabled = false
	_chest_light.light_color = Color(1.0, 0.82, 0.30)
	_chest_light.light_energy = 0.90
	_chest_light.omni_range = 3.4
	_chest_light.omni_attenuation = 1.4
	_chest_light.position = Vector3(0.0, 0.85, 0.0)
	add_child(_chest_light)

	# 2. Gentle Ambient Closed Shimmer Motes
	_idle_sparkles = CPUParticles3D.new()
	_idle_sparkles.name = "IdleSparkles"
	_idle_sparkles.amount = 10
	_idle_sparkles.lifetime = 1.6
	_idle_sparkles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_idle_sparkles.emission_box_extents = Vector3(0.55, 0.25, 0.70)
	_idle_sparkles.direction = Vector3(0.0, 1.0, 0.0)
	_idle_sparkles.spread = 28.0
	_idle_sparkles.gravity = Vector3(0.0, 0.35, 0.0)
	_idle_sparkles.initial_velocity_min = 0.18
	_idle_sparkles.initial_velocity_max = 0.45
	_idle_sparkles.position = Vector3(0.0, 0.65, 0.0)
	_idle_sparkles.add_to_group("combat_vfx")

	var idle_mesh: SphereMesh = SphereMesh.new()
	idle_mesh.radius = 0.036
	idle_mesh.height = 0.072
	var idle_mat: StandardMaterial3D = StandardMaterial3D.new()
	idle_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	idle_mat.vertex_color_use_as_albedo = true
	idle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	idle_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	idle_mesh.material = idle_mat
	_idle_sparkles.mesh = idle_mesh

	var idle_grad: Gradient = Gradient.new()
	idle_grad.set_color(0, Color(1.6, 1.35, 0.55, 0.0))
	idle_grad.add_point(0.35, Color(1.8, 1.48, 0.58, 0.90))
	idle_grad.set_color(1, Color(1.2, 0.85, 0.22, 0.0))
	_idle_sparkles.color_ramp = idle_grad
	add_child(_idle_sparkles)

	# 3. One-Shot Golden Burst Particles when Chest Opens
	_burst_particles = CPUParticles3D.new()
	_burst_particles.name = "TreasureBurstParticles"
	_burst_particles.emitting = false
	_burst_particles.one_shot = true
	_burst_particles.amount = 44
	_burst_particles.lifetime = 0.95
	_burst_particles.explosiveness = 0.92
	_burst_particles.local_coords = false
	_burst_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_burst_particles.emission_box_extents = Vector3(0.35, 0.12, 0.45)
	_burst_particles.direction = Vector3(0.0, 1.0, 0.0)
	_burst_particles.spread = 52.0
	_burst_particles.gravity = Vector3(0.0, -7.2, 0.0)
	_burst_particles.initial_velocity_min = 3.6
	_burst_particles.initial_velocity_max = 7.4
	_burst_particles.scale_amount_min = 0.8
	_burst_particles.scale_amount_max = 1.6
	_burst_particles.position = Vector3(0.0, 0.68, 0.0)
	_burst_particles.add_to_group("combat_vfx")

	var burst_box: BoxMesh = BoxMesh.new()
	burst_box.size = Vector3(0.075, 0.075, 0.075)
	var burst_mat: StandardMaterial3D = StandardMaterial3D.new()
	burst_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	burst_mat.vertex_color_use_as_albedo = true
	burst_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	burst_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	burst_box.material = burst_mat
	_burst_particles.mesh = burst_box

	var burst_grad: Gradient = Gradient.new()
	burst_grad.set_color(0, Color(2.2, 2.0, 1.1, 1.0))
	burst_grad.add_point(0.35, Color(2.0, 1.55, 0.35, 0.95))
	burst_grad.set_color(1, Color(1.2, 0.65, 0.10, 0.0))
	_burst_particles.color_ramp = burst_grad
	add_child(_burst_particles)

	# 4. Floating 3D "[F] Buka Peti" Prompt above Chest
	_prompt_root = Node3D.new()
	_prompt_root.name = "InteractPrompt3D"
	_prompt_root.position = Vector3(0.0, 1.68, 0.0)
	_prompt_root.visible = false
	add_child(_prompt_root)

	_prompt_diamond = MeshInstance3D.new()
	_prompt_diamond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var d_box: BoxMesh = BoxMesh.new()
	d_box.size = Vector3(0.13, 0.13, 0.13)
	var d_mat: StandardMaterial3D = StandardMaterial3D.new()
	d_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	d_mat.albedo_color = Color(1.4, 1.12, 0.34, 1.0)
	d_box.material = d_mat
	_prompt_diamond.mesh = d_box
	_prompt_diamond.position = Vector3(0.0, -0.24, 0.0)
	_prompt_diamond.rotation_degrees = Vector3(45.0, 0.0, 45.0)
	_prompt_diamond.add_to_group("combat_vfx")
	_prompt_root.add_child(_prompt_diamond)

	_prompt_label = Label3D.new()
	_prompt_label.text = chest_prompt_text
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.no_depth_test = true
	_prompt_label.fixed_size = true
	_prompt_label.shaded = false
	_prompt_label.pixel_size = 0.00125
	_prompt_label.font_size = 32
	_prompt_label.outline_size = 11
	_prompt_label.render_priority = 11
	_prompt_label.outline_render_priority = 10
	_prompt_label.modulate = Color(1.0, 0.92, 0.46, 1.0)
	_prompt_label.outline_modulate = Color(0.06, 0.04, 0.02, 0.98)
	_prompt_label.add_to_group("combat_vfx")
	_prompt_root.add_child(_prompt_label)


func _process(delta: float) -> void:
	_anim_time += delta

	if _prompt_root != null and _prompt_root.visible:
		_prompt_root.position.y = 1.68 + 0.06 * sin(_anim_time * 4.4)
		if _prompt_diamond != null:
			_prompt_diamond.rotate_y(delta * 2.8)

	if is_opened and _chest_light != null:
		_chest_light.light_energy = 2.35 + 0.22 * sin(_anim_time * 4.2)

	var can_show: bool = _check_player_can_interact()
	if can_show != _player_in_range:
		_player_in_range = can_show
		if _prompt_root != null:
			_prompt_root.visible = _player_in_range
		if _prompt_label != null:
			_prompt_label.text = chest_prompt_text
		prompt_changed.emit(_player_in_range, chest_prompt_text if _player_in_range else "")


func set_locked(locked: bool) -> void:
	is_locked = locked
	if is_locked and _player_in_range:
		_player_in_range = false
		if _prompt_root != null:
			_prompt_root.visible = false
		prompt_changed.emit(false, "")
	_apply_lock_visual_state()


func _apply_lock_visual_state() -> void:
	if is_opened:
		return
	if _chest_light != null:
		_chest_light.light_energy = 0.20 if is_locked else 0.90
		_chest_light.omni_range = 2.0 if is_locked else 3.4
		_chest_light.light_color = Color(0.55, 0.48, 0.72) if is_locked else Color(1.0, 0.82, 0.30)
	if _idle_sparkles != null:
		_idle_sparkles.emitting = not is_locked


func _unhandled_input(event: InputEvent) -> void:
	if is_opened or is_locked or not _player_in_range:
		return
	if event.is_action_pressed(&"interact"):
		if _check_player_can_interact():
			open_chest()
			get_viewport().set_input_as_handled()


func _check_player_can_interact() -> bool:
	if is_opened or is_locked:
		return false
	var tree: SceneTree = get_tree()
	if tree == null:
		return false
	var player_node: Node = tree.get_first_node_in_group("player")
	if player_node == null or not is_instance_valid(player_node) or not (player_node is Node3D):
		return false
	if player_node.has_method("is_dead") and bool(player_node.call("is_dead")):
		return false
	if player_node.has_method("is_ui_input_blocked") and bool(player_node.call("is_ui_input_blocked")):
		return false
	var p3d: Node3D = player_node as Node3D
	var diff: Vector3 = p3d.global_position - global_position
	diff.y = 0.0
	return diff.length() < interact_radius


func open_chest() -> void:
	if is_opened or is_locked:
		return
	is_opened = true
	_player_in_range = false
	if _prompt_root != null:
		_prompt_root.visible = false
	_apply_lock_visual_state()
	prompt_changed.emit(false, "")

	if _idle_sparkles != null:
		_idle_sparkles.emitting = false
	if _burst_particles != null:
		_burst_particles.restart()
		_burst_particles.emitting = true

	_play_open_animation()
	_spawn_shockwave_ring()
	HitFeedback.request_camera_shake(0.15, 0.18)
	AudioManager.play_sfx(&"chest_open", 0.0, 0.98, 1.03)
	_grant_chest_loot()
	chest_opened.emit()


func _play_open_animation() -> void:
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()

	_open_tween = create_tween()
	_open_tween.set_parallel(true)

	# 1. Scale squash & bounce on whole chest visual
	if _visual_root != null:
		_visual_root.scale = Vector3(
			_base_visual_scale.x * 1.16,
			_base_visual_scale.y * 0.84,
			_base_visual_scale.z * 1.16
		)
		_open_tween.tween_property(
			_visual_root,
			"scale",
			Vector3(_base_visual_scale.x * 0.96, _base_visual_scale.y * 1.10, _base_visual_scale.z * 0.96),
			0.14
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_open_tween.tween_property(
			_visual_root,
			"scale",
			_base_visual_scale,
			0.24
		).set_delay(0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# 2. Swing golden lid open along hinge (-70 deg around local X)
	if _lid_node != null:
		_open_tween.tween_property(
			_lid_node,
			"rotation_degrees:x",
			-70.0,
			0.42
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	# 3. Flash warm golden sanctuary light & settle into warm glow
	if _chest_light != null:
		_chest_light.light_energy = 5.4
		_chest_light.omni_range = 6.2
		_open_tween.tween_property(_chest_light, "light_energy", 2.4, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_open_tween.tween_property(_chest_light, "omni_range", 5.2, 0.48)


func _spawn_shockwave_ring() -> void:
	var ring_mi: MeshInstance3D = MeshInstance3D.new()
	ring_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.36
	torus.outer_radius = 0.48
	torus.rings = 28
	torus.ring_segments = 8
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	rmat.albedo_color = Color(1.6, 1.25, 0.35, 0.92)
	torus.material = rmat
	ring_mi.mesh = torus
	ring_mi.position = Vector3(0.0, 0.45, 0.0)
	ring_mi.scale = Vector3.ONE * 0.4
	ring_mi.add_to_group("combat_vfx")
	add_child(ring_mi)

	var rtw: Tween = create_tween()
	rtw.set_parallel(true)
	rtw.tween_property(ring_mi, "scale", Vector3.ONE * 3.4, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	rtw.tween_property(rmat, "albedo_color:a", 0.0, 0.42)
	rtw.chain().tween_callback(ring_mi.queue_free)


func _grant_chest_loot() -> void:
	var base_pos: Vector3 = global_position + Vector3(0.0, 1.35, 0.0)

	# 1. +75 Gold
	InventoryManager.add_gold(gold_reward, true)
	HitFeedback.spawn_loot_callout("+%d Gold" % gold_reward, base_pos + Vector3(0.0, 0.55, 0.0), Color(1.0, 0.88, 0.28))

	# 2. Health Potion (optional)
	if potion_reward_qty > 0 and InventoryManager.add_item(InventoryManager.ITEM_HEALTH_POTION, potion_reward_qty, true):
		HitFeedback.spawn_loot_callout(
			"+%d %s" % [potion_reward_qty, InventoryManager.ITEM_HEALTH_POTION.display_name],
			base_pos + Vector3(-0.35, 0.25, 0.0),
			InventoryManager.ITEM_HEALTH_POTION.get_rarity_color()
		)

	# 3. Ancient Ruby (optional)
	if ruby_reward_qty > 0 and InventoryManager.add_item(InventoryManager.ITEM_ANCIENT_RUBY, ruby_reward_qty, true):
		HitFeedback.spawn_loot_callout(
			"+%d %s" % [ruby_reward_qty, InventoryManager.ITEM_ANCIENT_RUBY.display_name],
			base_pos + Vector3(0.35, 0.25, 0.0),
			InventoryManager.ITEM_ANCIENT_RUBY.get_rarity_color()
		)

	# 4. Rare Weapon matching active Player class (optional)
	if grant_rare_weapon:
		var active_cls: ClassProfile = PartyManager.player_class
		var cid: StringName = active_cls.class_id if active_cls != null else &"knight"
		var rare_weapon: ItemData = _resolve_rare_weapon_for_class(cid)
		if rare_weapon != null:
			if InventoryManager.add_item(rare_weapon, 1, true):
				HitFeedback.spawn_loot_callout(
					"RARE! +%s" % rare_weapon.display_name,
					base_pos + Vector3(0.0, 0.90, 0.0),
					Color(1.0, 0.84, 0.20)
				)

	SaveManager.mark_inventory_dirty()


func _resolve_rare_weapon_for_class(cid: StringName) -> ItemData:
	match cid:
		&"barbarian":
			return InventoryManager.ITEM_BERSERKER_GREATAXE
		&"rogue":
			return InventoryManager.ITEM_SHADOW_FANG
		_:
			return InventoryManager.get_rare_weapon_for_class(cid)


func reset_chest() -> void:
	if _open_tween != null and _open_tween.is_valid():
		_open_tween.kill()
	_open_tween = null
	is_opened = false
	_player_in_range = false

	if _visual_root != null:
		_visual_root.scale = _base_visual_scale
	if _lid_node != null:
		_lid_node.rotation_degrees = Vector3.ZERO
	if _chest_light != null:
		_chest_light.light_energy = 0.90
		_chest_light.omni_range = 3.4
	if _idle_sparkles != null:
		_idle_sparkles.emitting = true
	if _burst_particles != null:
		_burst_particles.emitting = false
	if _prompt_root != null:
		_prompt_root.visible = false
	_apply_lock_visual_state()
	prompt_changed.emit(false, "")
