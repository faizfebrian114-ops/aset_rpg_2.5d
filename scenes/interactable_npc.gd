class_name InteractableNPC
extends StaticBody3D
## Lightweight Interactive 2.5D Village NPC (`res://scenes/interactable_npc.gd`)
## Strictly typed for Godot 4.8.
## Features:
##  - KayKit Rig_Medium character model in looping idle pose + subtle breathing pulse
##  - Polite smooth head/body yaw turn toward nearby Player
##  - Optional right/left hand prop attachment (`handslot.r` / `handslot.l`)
##  - Floating 3D Role + Name badge + `[F] Bicara` prompt when Player is within `< 2.8m`

signal interacted(npc: InteractableNPC)
signal prompt_changed(visible_prompt: bool, prompt_text: String)

@export var npc_id: StringName = &"guild_master"
@export var npc_name: String = "Aldric"
@export var npc_role_title: String = "GUILD MASTER"
@export_file("*.glb", "*.gltf", "*.tscn") var character_model_path: String = "res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Characters/gltf/Knight.glb"
@export_file("*.glb", "*.gltf") var right_hand_prop_path: String = ""
@export_file("*.glb", "*.gltf") var left_hand_prop_path: String = ""
@export var right_hand_prop_rot_deg: Vector3 = Vector3.ZERO
@export var left_hand_prop_rot_deg: Vector3 = Vector3.ZERO
@export var interact_radius: float = 2.8
@export var look_at_player_radius: float = 4.2
@export var prompt_action_text: String = "[F] Bicara"
@export var accent_color: Color = Color(1.0, 0.88, 0.42, 1.0)
@export var idle_anim_name: StringName = &"Idle_A"

var _visual_pivot: Node3D = null
var _model_instance: Node3D = null
var _anim_player: AnimationPlayer = null
var _name_root: Node3D = null
var _badge_label: Label3D = null
var _prompt_root: Node3D = null
var _prompt_label: Label3D = null
var _prompt_diamond: MeshInstance3D = null
var _ground_ring: MeshInstance3D = null

var _player_in_range: bool = false
var _anim_time: float = 0.0
var _greet_tween: Tween = null


func _ready() -> void:
	add_to_group("interactable_npcs")
	_anim_time = float(absi(npc_name.hash()) % 100) * 0.07
	_build_collision()
	_build_character_visual()
	_build_floating_labels_and_prompt()


func _build_collision() -> void:
	for child: Node in get_children():
		if child is CollisionShape3D:
			return
	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "NPCCollision"
	var cyl: CylinderShape3D = CylinderShape3D.new()
	cyl.radius = 0.45
	cyl.height = 1.75
	col.shape = cyl
	col.position = Vector3(0.0, 0.875, 0.0)
	add_child(col)


func _build_character_visual() -> void:
	_visual_pivot = Node3D.new()
	_visual_pivot.name = "VisualPivot"
	add_child(_visual_pivot)

	# Subtle warm RPG NPC presence ring on ground
	_ground_ring = MeshInstance3D.new()
	_ground_ring.name = "NPCGroundRing"
	_ground_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.50
	torus.outer_radius = 0.57
	torus.rings = 28
	torus.ring_segments = 6
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.albedo_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.42)
	torus.material = rmat
	_ground_ring.mesh = torus
	_ground_ring.position = Vector3(0.0, 0.03, 0.0)
	_ground_ring.scale = Vector3(1.0, 0.25, 1.0)
	_ground_ring.add_to_group("combat_vfx")
	add_child(_ground_ring)

	var packed: PackedScene = null
	if not character_model_path.is_empty() and ResourceLoader.exists(character_model_path):
		packed = load(character_model_path) as PackedScene
	if packed == null:
		packed = load("res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Characters/gltf/Knight.glb") as PackedScene
	if packed == null:
		return

	_model_instance = packed.instantiate() as Node3D
	_model_instance.rotation_degrees.y = 180.0
	_visual_pivot.add_child(_model_instance)

	_anim_player = KayKitRigHelper.setup_rig_medium_animations(_model_instance)
	if _anim_player != null:
		if _anim_player.has_animation(idle_anim_name):
			_anim_player.play(idle_anim_name)
		elif _anim_player.has_animation(&"Idle_A"):
			_anim_player.play(&"Idle_A")

	var skel: Skeleton3D = KayKitRigHelper.find_skeleton(_model_instance)
	if skel != null:
		_attach_hand_prop(skel, "handslot.r", right_hand_prop_path, right_hand_prop_rot_deg)
		_attach_hand_prop(skel, "handslot.l", left_hand_prop_path, left_hand_prop_rot_deg)


func _attach_hand_prop(skel: Skeleton3D, bone_title: String, prop_path: String, rot_deg: Vector3) -> void:
	if prop_path.is_empty() or not ResourceLoader.exists(prop_path):
		return
	var bone_idx: int = skel.find_bone(bone_title)
	if bone_idx < 0:
		return
	var prop_scene: PackedScene = load(prop_path) as PackedScene
	if prop_scene == null:
		return
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.bone_name = bone_title
	skel.add_child(attachment)

	var prop_inst: Node3D = prop_scene.instantiate() as Node3D
	prop_inst.rotation_degrees = rot_deg
	attachment.add_child(prop_inst)


func _build_floating_labels_and_prompt() -> void:
	# 1. Always-visible Floating Two-Line Role + Name Badge (single Label3D avoids overlap)
	_name_root = Node3D.new()
	_name_root.name = "FloatingNameRoot"
	_name_root.position = Vector3(0.0, 2.24, 0.0)
	add_child(_name_root)

	_badge_label = Label3D.new()
	_badge_label.text = _format_badge_text()
	_badge_label.position = Vector3.ZERO
	_badge_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_badge_label.no_depth_test = true
	_badge_label.fixed_size = true
	_badge_label.shaded = false
	_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_badge_label.line_spacing = 4.0
	_badge_label.pixel_size = 0.00088
	_badge_label.font_size = 22
	_badge_label.outline_size = 5
	_badge_label.render_priority = 9
	_badge_label.outline_render_priority = 8
	_badge_label.modulate = accent_color.lerp(Color(1.0, 0.98, 0.92, 1.0), 0.32)
	_badge_label.outline_modulate = Color(0.04, 0.04, 0.06, 0.94)
	_badge_label.add_to_group("combat_vfx")
	_name_root.add_child(_badge_label)

	# 2. Proximity "[F] Bicara" Interactive Prompt (< interact_radius)
	_prompt_root = Node3D.new()
	_prompt_root.name = "InteractPrompt3D"
	_prompt_root.position = Vector3(0.0, 2.86, 0.0)
	_prompt_root.visible = false
	add_child(_prompt_root)

	_prompt_diamond = MeshInstance3D.new()
	_prompt_diamond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var d_box: BoxMesh = BoxMesh.new()
	d_box.size = Vector3(0.10, 0.10, 0.10)
	var d_mat: StandardMaterial3D = StandardMaterial3D.new()
	d_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	d_mat.albedo_color = Color(1.4, 1.12, 0.34, 1.0)
	d_box.material = d_mat
	_prompt_diamond.mesh = d_box
	_prompt_diamond.position = Vector3(0.0, -0.17, 0.0)
	_prompt_diamond.rotation_degrees = Vector3(45.0, 0.0, 45.0)
	_prompt_diamond.add_to_group("combat_vfx")
	_prompt_root.add_child(_prompt_diamond)

	_prompt_label = Label3D.new()
	_prompt_label.text = _get_full_prompt_text()
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.no_depth_test = true
	_prompt_label.fixed_size = true
	_prompt_label.shaded = false
	_prompt_label.pixel_size = 0.00096
	_prompt_label.font_size = 24
	_prompt_label.outline_size = 6
	_prompt_label.render_priority = 11
	_prompt_label.outline_render_priority = 10
	_prompt_label.modulate = Color(1.0, 0.93, 0.48, 1.0)
	_prompt_label.outline_modulate = Color(0.05, 0.03, 0.02, 0.98)
	_prompt_label.add_to_group("combat_vfx")
	_prompt_root.add_child(_prompt_label)


func _format_badge_text() -> String:
	var role_clean: String = npc_role_title.strip_edges()
	var name_clean: String = npc_name.strip_edges()
	if not role_clean.is_empty():
		return "%s\n%s" % [role_clean, name_clean]
	return name_clean


func _get_full_prompt_text() -> String:
	return "%s — %s" % [prompt_action_text, npc_role_title.capitalize()]


func _process(delta: float) -> void:
	_anim_time += delta

	# Gentle breathing rhythm on VisualPivot (subtle chest rise/fall)
	if _visual_pivot != null and (_greet_tween == null or not _greet_tween.is_running()):
		var breath: float = sin(_anim_time * 2.25)
		_visual_pivot.scale = Vector3(
			1.0 - 0.006 * breath,
			1.0 + 0.013 * breath,
			1.0 - 0.006 * breath
		)

	if _name_root != null:
		_name_root.position.y = 2.24 + 0.025 * sin(_anim_time * 2.0)

	if _prompt_root != null and _prompt_root.visible:
		_prompt_root.position.y = 2.86 + 0.045 * sin(_anim_time * 4.5)
		if _prompt_diamond != null:
			_prompt_diamond.rotate_y(delta * 2.8)

	var player_node: Node3D = _resolve_active_player()
	_update_polite_facing(player_node, delta)

	var can_interact: bool = _can_player_interact(player_node)
	if can_interact != _player_in_range:
		_player_in_range = can_interact
		if _prompt_root != null:
			_prompt_root.visible = _player_in_range
		if _ground_ring != null:
			var rmat: StandardMaterial3D = (_ground_ring.mesh as TorusMesh).material as StandardMaterial3D
			if rmat != null:
				rmat.albedo_color.a = 0.85 if _player_in_range else 0.42
		prompt_changed.emit(_player_in_range, _get_full_prompt_text() if _player_in_range else "")


func _update_polite_facing(player_node: Node3D, delta: float) -> void:
	if _visual_pivot == null:
		return
	var desired_local_yaw: float = 0.0
	if player_node != null:
		var diff: Vector3 = player_node.global_position - global_position
		diff.y = 0.0
		var dist: float = diff.length()
		if dist > 0.15 and dist <= look_at_player_radius:
			var world_yaw: float = atan2(-diff.x, -diff.z)
			desired_local_yaw = wrapf(world_yaw - global_rotation.y, -PI, PI)
			desired_local_yaw = clampf(desired_local_yaw, deg_to_rad(-68.0), deg_to_rad(68.0))
	_visual_pivot.rotation.y = lerp_angle(_visual_pivot.rotation.y, desired_local_yaw, 1.0 - exp(-6.5 * delta))


func _unhandled_input(event: InputEvent) -> void:
	if not _player_in_range:
		return
	if event.is_action_pressed(&"interact"):
		var player_node: Node3D = _resolve_active_player()
		if _can_player_interact(player_node):
			_trigger_interaction()
			get_viewport().set_input_as_handled()


func _resolve_active_player() -> Node3D:
	var tree: SceneTree = get_tree()
	if tree == null:
		return null
	var p: Node = tree.get_first_node_in_group("player")
	if p != null and is_instance_valid(p) and p is Node3D:
		return p as Node3D
	return null


func _can_player_interact(player_node: Node3D) -> bool:
	if player_node == null:
		return false
	if player_node.has_method("is_dead") and bool(player_node.call("is_dead")):
		return false
	if player_node.has_method("is_ui_input_blocked") and bool(player_node.call("is_ui_input_blocked")):
		return false
	var diff: Vector3 = player_node.global_position - global_position
	diff.y = 0.0
	return diff.length() < interact_radius


func _trigger_interaction() -> void:
	if _visual_pivot != null:
		if _greet_tween != null and _greet_tween.is_valid():
			_greet_tween.kill()
		_visual_pivot.scale = Vector3(1.08, 0.92, 1.08)
		_greet_tween = create_tween()
		_greet_tween.tween_property(_visual_pivot, "scale", Vector3(0.97, 1.05, 0.97), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_greet_tween.tween_property(_visual_pivot, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	interacted.emit(self)
