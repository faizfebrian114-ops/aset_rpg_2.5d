class_name AimIndicator
extends Node3D
## Ground-plane 3D Aim Indicator shown while Player holds Right Click (Aim).
## Draws a crisp glowing aim line from the character to the cursor reticle,
## a rotating floor reticle ring, and a melee reach arc when Melee is active.

const FLOOR_OFFSET_Y: float = 0.06
const LINE_HALF_WIDTH: float = 0.045

var _line_mesh_inst: MeshInstance3D
var _line_imm: ImmediateMesh
var _reticle_root: Node3D
var _outer_ring: MeshInstance3D
var _inner_dot: MeshInstance3D

var _accent_color: Color = Color(1.0, 0.86, 0.35, 0.85)
var _elapsed: float = 0.0


func _ready() -> void:
	top_level = true
	add_to_group("combat_vfx")
	_build_visuals()
	visible = false


func _build_visuals() -> void:
	# 1. Dynamic aim line / melee arc mesh on the floor plane
	_line_mesh_inst = MeshInstance3D.new()
	_line_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_line_imm = ImmediateMesh.new()
	_line_mesh_inst.mesh = _line_imm

	var line_mat := StandardMaterial3D.new()
	line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_mat.vertex_color_use_as_albedo = true
	line_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	line_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	line_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	line_mat.no_depth_test = false
	_line_mesh_inst.material_override = line_mat
	add_child(_line_mesh_inst)

	# 2. Target reticle ring + center dot on floor
	_reticle_root = Node3D.new()
	add_child(_reticle_root)

	_outer_ring = MeshInstance3D.new()
	_outer_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus := TorusMesh.new()
	torus.inner_radius = 0.30
	torus.outer_radius = 0.37
	torus.rings = 28
	torus.ring_segments = 6
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_mat.albedo_color = _accent_color
	torus.material = ring_mat
	_outer_ring.mesh = torus
	_outer_ring.scale = Vector3(1.0, 0.12, 1.0)
	_reticle_root.add_child(_outer_ring)

	_inner_dot = MeshInstance3D.new()
	_inner_dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.085
	cyl.bottom_radius = 0.085
	cyl.height = 0.02
	cyl.radial_segments = 16
	var dot_mat := StandardMaterial3D.new()
	dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dot_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dot_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.92)
	cyl.material = dot_mat
	_inner_dot.mesh = cyl
	_reticle_root.add_child(_inner_dot)


func set_weapon_color(col: Color) -> void:
	_accent_color = col
	if _outer_ring and _outer_ring.mesh:
		var mat := _outer_ring.mesh.surface_get_material(0) as StandardMaterial3D
		if mat:
			mat.albedo_color = col


func update_aim(origin_world: Vector3, aim_point_world: Vector3, profile: AttackProfile) -> void:
	visible = true

	match profile.attack_kind:
		AttackProfile.AttackKind.MELEE:
			set_weapon_color(Color(1.0, 0.84, 0.35, 0.85))
		AttackProfile.AttackKind.RANGED:
			set_weapon_color(Color(0.45, 1.0, 0.56, 0.88))
		AttackProfile.AttackKind.MAGIC:
			set_weapon_color(Color(0.32, 0.86, 1.0, 0.90))

	var floor_y := origin_world.y + FLOOR_OFFSET_Y
	var start_pt := Vector3(origin_world.x, floor_y, origin_world.z)
	var raw_end := Vector3(aim_point_world.x, floor_y, aim_point_world.z)
	var delta_vec := raw_end - start_pt
	var dist := delta_vec.length()
	var dir := delta_vec / maxf(dist, 0.0001) if dist > 0.01 else Vector3.FORWARD

	# For Melee, clamp indicator line to melee reach while keeping reticle visible at cursor/range
	var display_end := raw_end
	if profile.attack_kind == AttackProfile.AttackKind.MELEE and dist > profile.melee_range:
		display_end = start_pt + dir * profile.melee_range
		dist = profile.melee_range

	_reticle_root.global_position = display_end

	_line_imm.clear_surfaces()
	var line_start := start_pt + dir * 0.48
	if dist > 0.55:
		var side := dir.cross(Vector3.UP).normalized()
		if side.length_squared() < 0.01:
			side = Vector3.RIGHT
		var c_start := Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.12)
		var c_end := Color(1.0, 1.0, 1.0, 0.82)

		_line_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		_line_imm.surface_set_color(c_start)
		_line_imm.surface_add_vertex(line_start - side * LINE_HALF_WIDTH)
		_line_imm.surface_set_color(c_start)
		_line_imm.surface_add_vertex(line_start + side * LINE_HALF_WIDTH)
		_line_imm.surface_set_color(c_end)
		_line_imm.surface_add_vertex(display_end - side * (LINE_HALF_WIDTH * 0.7))
		_line_imm.surface_set_color(c_end)
		_line_imm.surface_add_vertex(display_end + side * (LINE_HALF_WIDTH * 0.7))
		_line_imm.surface_end()

	# Extra melee cleave arc preview on ground when aiming with Sword & Shield
	if profile.attack_kind == AttackProfile.AttackKind.MELEE:
		_draw_melee_arc(start_pt, dir, profile.melee_range, profile.melee_half_angle_deg)


func _draw_melee_arc(center: Vector3, fwd: Vector3, radius: float, half_angle_deg: float) -> void:
	var segs := 18
	var base_angle := atan2(fwd.x, fwd.z)
	var half_rad := deg_to_rad(half_angle_deg)
	var arc_half_w := 0.045

	_line_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(segs + 1):
		var u := float(i) / float(segs)
		var ang := base_angle + lerpf(-half_rad, half_rad, u)
		var radial := Vector3(sin(ang), 0.0, cos(ang))
		var edge_fade := sin(u * PI)
		var col := Color(_accent_color.r, _accent_color.g, _accent_color.b, 0.58 * edge_fade)
		_line_imm.surface_set_color(col)
		_line_imm.surface_add_vertex(center + radial * (radius - arc_half_w))
		_line_imm.surface_set_color(col)
		_line_imm.surface_add_vertex(center + radial * (radius + arc_half_w))
	_line_imm.surface_end()


func hide_indicator() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	_elapsed += delta
	if _outer_ring:
		_outer_ring.rotate_y(delta * 2.2)
		var pulse := 1.0 + 0.08 * sin(_elapsed * 7.5)
		_outer_ring.scale = Vector3(pulse, 0.12, pulse)
