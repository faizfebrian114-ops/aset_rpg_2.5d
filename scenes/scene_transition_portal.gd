class_name SceneTransitionPortal
extends Node3D
## Reusable 2-Way Scene Transition Gate Trigger (`village_hub.tscn` <-> `forest_outskirts.tscn`)
## Strictly typed for Godot 4.8.
## Features:
##  - Floating 3D Landmark Signpost + `[F]` Prompt when Player is within `interact_radius`
##  - Subtle golden/emerald threshold particles & ground beacon ring
##  - Smooth short dark fade-out transition before `change_scene_to_file(target_scene_path)`
##  - Static `play_arrival_fade_in(host)` helper for smooth arrival fade-in

signal prompt_changed(visible_prompt: bool, prompt_text: String)

@export var target_scene_path: String = "res://scenes/forest_outskirts.tscn"
@export var prompt_text: String = "[F] Masuk Hutan (Forest Outskirts)"
@export var landmark_title: String = "GERBANG HUTAN ->"
@export var target_spawn_point: StringName = &""
@export var spawn_tag_on_arrive: StringName = &""
@export var interact_radius: float = 2.85
@export var accent_color: Color = Color(0.55, 0.96, 0.72, 1.0)

var _landmark_label: Label3D = null
var _prompt_root: Node3D = null
var _prompt_label: Label3D = null
var _prompt_diamond: MeshInstance3D = null
var _beacon_ring: MeshInstance3D = null

var _player_in_range: bool = false
var _is_transitioning: bool = false
var _anim_time: float = 0.0


static func play_arrival_fade_in(host: Node, duration_sec: float = 0.28) -> void:
	if host == null or not host.is_inside_tree():
		return
	var fade_layer: CanvasLayer = CanvasLayer.new()
	fade_layer.name = "ArrivalFadeLayer"
	fade_layer.layer = 98
	host.add_child(fade_layer)

	var rect: ColorRect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color(0.02, 0.02, 0.04, 1.0)
	fade_layer.add_child(rect)

	var tw: Tween = host.create_tween()
	tw.tween_property(rect, "color:a", 0.0, duration_sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(fade_layer.queue_free)


func _ready() -> void:
	add_to_group("scene_portals")
	_build_portal_visuals()


func _build_portal_visuals() -> void:
	# 1. Subtle glowing threshold ring on ground
	_beacon_ring = MeshInstance3D.new()
	_beacon_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.88
	torus.outer_radius = 1.02
	torus.rings = 32
	torus.ring_segments = 6
	var rmat: StandardMaterial3D = StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	rmat.albedo_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.42)
	torus.material = rmat
	_beacon_ring.mesh = torus
	_beacon_ring.position = Vector3(0.0, 0.04, 0.0)
	_beacon_ring.scale = Vector3(1.0, 0.22, 1.0)
	_beacon_ring.add_to_group("combat_vfx")
	add_child(_beacon_ring)

	# 2. Gentle rising firefly / threshold motes
	var motes: CPUParticles3D = CPUParticles3D.new()
	motes.amount = 12
	motes.lifetime = 1.8
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	motes.emission_ring_axis = Vector3.UP
	motes.emission_ring_height = 0.15
	motes.emission_ring_radius = 0.96
	motes.emission_ring_inner_radius = 0.72
	motes.direction = Vector3.UP
	motes.spread = 16.0
	motes.gravity = Vector3(0.0, 0.35, 0.0)
	motes.initial_velocity_min = 0.22
	motes.initial_velocity_max = 0.52
	motes.position = Vector3(0.0, 0.10, 0.0)
	motes.add_to_group("combat_vfx")

	var smesh: SphereMesh = SphereMesh.new()
	smesh.radius = 0.04
	smesh.height = 0.08
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smesh.material = smat
	motes.mesh = smesh

	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(accent_color.r * 1.4, accent_color.g * 1.4, accent_color.b * 1.4, 0.0))
	grad.add_point(0.35, Color(accent_color.r * 1.5, accent_color.g * 1.5, accent_color.b * 1.5, 0.85))
	grad.set_color(1, Color(accent_color.r, accent_color.g, accent_color.b, 0.0))
	motes.color_ramp = grad
	add_child(motes)

	# 3. Always-visible subtle gate destination label
	_landmark_label = Label3D.new()
	_landmark_label.text = landmark_title
	_landmark_label.position = Vector3(0.0, 2.34, 0.0)
	_landmark_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_landmark_label.no_depth_test = true
	_landmark_label.fixed_size = true
	_landmark_label.shaded = false
	_landmark_label.pixel_size = 0.00095
	_landmark_label.font_size = 22
	_landmark_label.outline_size = 6
	_landmark_label.render_priority = 9
	_landmark_label.outline_render_priority = 8
	_landmark_label.modulate = accent_color
	_landmark_label.outline_modulate = Color(0.03, 0.04, 0.05, 0.96)
	_landmark_label.add_to_group("combat_vfx")
	add_child(_landmark_label)

	# 4. Interactive [F] Prompt when Player enters threshold
	_prompt_root = Node3D.new()
	_prompt_root.position = Vector3(0.0, 2.84, 0.0)
	_prompt_root.visible = false
	add_child(_prompt_root)

	_prompt_diamond = MeshInstance3D.new()
	_prompt_diamond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var d_box: BoxMesh = BoxMesh.new()
	d_box.size = Vector3(0.11, 0.11, 0.11)
	var d_mat: StandardMaterial3D = StandardMaterial3D.new()
	d_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	d_mat.albedo_color = Color(1.4, 1.15, 0.36, 1.0)
	d_box.material = d_mat
	_prompt_diamond.mesh = d_box
	_prompt_diamond.position = Vector3(0.0, -0.18, 0.0)
	_prompt_diamond.rotation_degrees = Vector3(45.0, 0.0, 45.0)
	_prompt_diamond.add_to_group("combat_vfx")
	_prompt_root.add_child(_prompt_diamond)

	_prompt_label = Label3D.new()
	_prompt_label.text = prompt_text
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.no_depth_test = true
	_prompt_label.fixed_size = true
	_prompt_label.shaded = false
	_prompt_label.pixel_size = 0.00105
	_prompt_label.font_size = 25
	_prompt_label.outline_size = 7
	_prompt_label.render_priority = 11
	_prompt_label.outline_render_priority = 10
	_prompt_label.modulate = Color(1.0, 0.93, 0.48, 1.0)
	_prompt_label.outline_modulate = Color(0.05, 0.04, 0.02, 0.98)
	_prompt_label.add_to_group("combat_vfx")
	_prompt_root.add_child(_prompt_label)


func _process(delta: float) -> void:
	if _is_transitioning:
		return
	_anim_time += delta

	if _beacon_ring != null:
		var pulse: float = 1.0 + 0.05 * sin(_anim_time * 3.0)
		_beacon_ring.scale = Vector3(pulse, 0.22, pulse)

	if _prompt_root != null and _prompt_root.visible:
		_prompt_root.position.y = 2.84 + 0.05 * sin(_anim_time * 4.5)
		if _prompt_diamond != null:
			_prompt_diamond.rotate_y(delta * 2.8)

	var can_use: bool = _check_player_can_travel()
	if can_use != _player_in_range:
		_player_in_range = can_use
		if _prompt_root != null:
			_prompt_root.visible = _player_in_range
		prompt_changed.emit(_player_in_range, prompt_text if _player_in_range else "")


func _unhandled_input(event: InputEvent) -> void:
	if _is_transitioning or not _player_in_range:
		return
	if event.is_action_pressed(&"interact"):
		if _check_player_can_travel():
			_begin_scene_transition()
			get_viewport().set_input_as_handled()


func _check_player_can_travel() -> bool:
	if _is_transitioning or target_scene_path.is_empty():
		return false
	var tree: SceneTree = get_tree()
	if tree == null:
		return false
	var p: Node = tree.get_first_node_in_group("player")
	if p == null or not is_instance_valid(p) or not (p is Node3D):
		return false
	if p.has_method("is_dead") and bool(p.call("is_dead")):
		return false
	if p.has_method("is_ui_input_blocked") and bool(p.call("is_ui_input_blocked")):
		return false
	var p3d: Node3D = p as Node3D
	var diff: Vector3 = p3d.global_position - global_position
	diff.y = 0.0
	return diff.length() < interact_radius


func _begin_scene_transition() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	_player_in_range = false
	if _prompt_root != null:
		_prompt_root.visible = false
	prompt_changed.emit(false, "")

	var resolved_spawn: StringName = target_spawn_point if target_spawn_point != &"" else spawn_tag_on_arrive
	PartyManager.next_spawn_point = resolved_spawn
	PartyManager.pending_spawn_tag = spawn_tag_on_arrive if spawn_tag_on_arrive != &"" else resolved_spawn
	Engine.time_scale = 1.0

	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var p: Node = tree.get_first_node_in_group("player")
	if p != null and is_instance_valid(p) and p.has_method("set_ui_input_blocked"):
		p.call("set_ui_input_blocked", true)

	var fade_layer: CanvasLayer = CanvasLayer.new()
	fade_layer.name = "SceneExitFadeLayer"
	fade_layer.layer = 100
	add_child(fade_layer)

	var rect: ColorRect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.color = Color(0.02, 0.02, 0.04, 0.0)
	fade_layer.add_child(rect)

	var target_path: String = target_scene_path
	var tw: Tween = create_tween()
	tw.tween_property(rect, "color:a", 1.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void:
		if get_tree() != null:
			get_tree().change_scene_to_file(target_path)
	)
