extends Node3D
## Arcane Charge VFX attached to `handslot.r` during Magic Cast charge phase.
## Features imploding arcane motes, pulsing glowing core, spinning halo ring, and dynamic OmniLight3D.

var _core_mesh: MeshInstance3D
var _halo_mesh: MeshInstance3D
var _particles: CPUParticles3D
var _light: OmniLight3D
var _color: Color = Color(0.38, 0.82, 1.0, 1.0)
var _elapsed: float = 0.0
var _fading: bool = false


func _ready() -> void:
	_build_vfx()


func setup(charge_color: Color) -> void:
	_color = charge_color
	_apply_colors()


func stop_and_fade() -> void:
	if _fading:
		return
	_fading = true
	if _particles != null:
		_particles.emitting = false
	var tw := create_tween()
	tw.set_parallel(true)
	if _core_mesh != null:
		tw.tween_property(_core_mesh, "scale", Vector3.ZERO, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if _halo_mesh != null:
		tw.tween_property(_halo_mesh, "scale", Vector3.ONE * 1.8, 0.12).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	if _light != null:
		tw.tween_property(_light, "light_energy", 0.0, 0.12)
	tw.chain().tween_callback(queue_free).set_delay(0.18)


func _build_vfx() -> void:
	# 1. Glowing inner energy sphere
	_core_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.13
	sphere.height = 0.26
	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	core_mat.albedo_color = Color(0.95, 0.99, 1.0, 0.92)
	sphere.material = core_mat
	_core_mesh.mesh = sphere
	_core_mesh.scale = Vector3.ONE * 0.2
	add_child(_core_mesh)

	# 2. Spinning arcane torus ring
	_halo_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.21
	torus.outer_radius = 0.245
	torus.rings = 24
	torus.ring_segments = 8
	var halo_mat := StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.albedo_color = _color
	torus.material = halo_mat
	_halo_mesh.mesh = torus
	add_child(_halo_mesh)

	# 3. Imploding/swirling charge particles
	_particles = CPUParticles3D.new()
	_particles.amount = 28
	_particles.lifetime = 0.30
	_particles.local_coords = true
	_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_particles.emission_sphere_radius = 0.52
	_particles.direction = Vector3.ZERO
	_particles.spread = 180.0
	_particles.gravity = Vector3.ZERO
	_particles.initial_velocity_min = 0.1
	_particles.initial_velocity_max = 0.4
	_particles.radial_accel_min = -11.0
	_particles.radial_accel_max = -7.5
	_particles.tangential_accel_min = 4.5
	_particles.tangential_accel_max = 7.5

	var mote_mesh := SphereMesh.new()
	mote_mesh.radius = 0.038
	mote_mesh.height = 0.076
	var mote_mat := StandardMaterial3D.new()
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mat.vertex_color_use_as_albedo = true
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mote_mesh.material = mote_mat
	_particles.mesh = mote_mesh
	add_child(_particles)

	# 4. Dynamic charge light
	_light = OmniLight3D.new()
	_light.light_color = _color
	_light.light_energy = 2.4
	_light.omni_range = 3.2
	add_child(_light)

	_apply_colors()


func _apply_colors() -> void:
	if _halo_mesh and _halo_mesh.mesh:
		var hmat := _halo_mesh.mesh.surface_get_material(0) as StandardMaterial3D
		if hmat:
			hmat.albedo_color = Color(_color.r, _color.g, _color.b, 0.85)
	if _particles:
		var grad := Gradient.new()
		grad.set_color(0, Color(_color.r, _color.g, _color.b, 0.0))
		grad.add_point(0.35, Color(_color.r, _color.g, _color.b, 0.95))
		grad.set_color(1, Color(1.0, 1.0, 1.0, 1.0))
		_particles.color_ramp = grad
	if _light:
		_light.light_color = _color


func _process(delta: float) -> void:
	if _fading:
		return
	_elapsed += delta
	var grow := clampf(_elapsed / 0.22, 0.0, 1.0)
	var pulse := 1.0 + 0.16 * sin(_elapsed * 28.0)
	if _core_mesh:
		_core_mesh.scale = Vector3.ONE * (lerpf(0.25, 1.05, grow) * pulse)
	if _halo_mesh:
		_halo_mesh.rotate_x(delta * 7.5)
		_halo_mesh.rotate_y(delta * 5.2)
		_halo_mesh.scale = Vector3.ONE * lerpf(0.4, 1.0, grow)
