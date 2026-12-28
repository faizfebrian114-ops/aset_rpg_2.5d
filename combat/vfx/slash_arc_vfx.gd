extends Node3D
## Procedural curved crescent Slash Arc mesh driven by slash_dissolve.gdshader.
## Sweeps rapidly with sharp easing during the 0.08s swing and dissolves cleanly.

const SLASH_SHADER := preload("res://combat/shaders/slash_dissolve.gdshader")

@export var arc_angle_deg: float = 155.0
@export var inner_radius: float = 0.64
@export var outer_radius: float = 1.46
@export var segments: int = 28

var _mesh_instance: MeshInstance3D
var _shader_mat: ShaderMaterial


func _ready() -> void:
	_build_slash_mesh()
	_animate_slash()


func setup(core_col: Color, edge_col: Color) -> void:
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("core_color", core_col)
		_shader_mat.set_shader_parameter("edge_color", edge_col)


func _build_slash_mesh() -> void:
	_mesh_instance = MeshInstance3D.new()
	_mesh_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Sweep from right (+X, -Z) across front (-Z) to left (-X, -Z) in local XZ plane
	var half_rad := deg_to_rad(arc_angle_deg * 0.5)
	for i in range(segments + 1):
		var u := float(i) / float(segments)
		# Angle 0 is dead-ahead (-Z); start at +half_rad (right side) and sweep to -half_rad (left side)
		var theta := lerpf(half_rad, -half_rad, u)
		var dir := Vector3(sin(theta), 0.0, -cos(theta))

		# Taper crescent thickness at both ends for sharp anime/action-RPG silhouette
		var tip_taper := sin(u * PI)
		var cur_inner := lerpf(outer_radius * 0.88, inner_radius, pow(tip_taper, 0.6))
		var p_inner := dir * cur_inner
		var p_outer := dir * outer_radius

		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(u, 0.0))
		st.add_vertex(p_inner)

		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(u, 1.0))
		st.add_vertex(p_outer)

	for i in range(segments):
		var base := i * 2
		st.add_index(base)
		st.add_index(base + 1)
		st.add_index(base + 2)

		st.add_index(base + 1)
		st.add_index(base + 3)
		st.add_index(base + 2)

	_mesh_instance.mesh = st.commit()

	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = SLASH_SHADER
	_shader_mat.set_shader_parameter("sweep_progress", 0.05)
	_shader_mat.set_shader_parameter("dissolve_progress", 0.0)
	_mesh_instance.material_override = _shader_mat
	add_child(_mesh_instance)


func _animate_slash() -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	# Fast whip-like arc reveal matching the 0.08s melee swing
	tw.tween_property(_shader_mat, "shader_parameter/sweep_progress", 1.15, 0.085).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	# Slight dynamic expansion of the arc
	tw.tween_property(_mesh_instance, "scale", Vector3(1.12, 1.0, 1.12), 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	# Sharp dissolve erosion right after the swing peaks
	tw.tween_property(_shader_mat, "shader_parameter/dissolve_progress", 1.0, 0.18).set_delay(0.045).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(queue_free)
