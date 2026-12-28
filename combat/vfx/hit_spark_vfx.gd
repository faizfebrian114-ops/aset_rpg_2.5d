extends Node3D
## One-shot radial impact spark & light pop spawned by HitFeedback.

@export var spark_color: Color = Color(1.0, 0.85, 0.35, 1.0)

var _particles: CPUParticles3D
var _ring_mesh: MeshInstance3D
var _flash_light: OmniLight3D
var _elapsed: float = 0.0
const LIFETIME: float = 0.42


func _ready() -> void:
	_build_vfx()


func setup(custom_color: Color) -> void:
	spark_color = custom_color
	if _particles and _particles.mesh:
		var mat := _particles.mesh.surface_get_material(0) as StandardMaterial3D
		if mat:
			mat.albedo_color = spark_color
	if _flash_light:
		_flash_light.light_color = spark_color


func _build_vfx() -> void:
	# 1. Sharp directional spark streaks
	_particles = CPUParticles3D.new()
	_particles.emitting = false
	_particles.one_shot = true
	_particles.amount = 22
	_particles.lifetime = 0.28
	_particles.explosiveness = 0.96
	_particles.local_coords = false
	_particles.particle_flag_align_y = true
	_particles.direction = Vector3(0.0, 0.5, 0.0)
	_particles.spread = 180.0
	_particles.gravity = Vector3(0.0, -16.0, 0.0)
	_particles.initial_velocity_min = 5.5
	_particles.initial_velocity_max = 11.5
	_particles.damping_min = 12.0
	_particles.damping_max = 20.0
	_particles.scale_amount_min = 0.6
	_particles.scale_amount_max = 1.35

	var scale_curve := Curve.new()
	scale_curve.add_point(Vector2(0.0, 1.0))
	scale_curve.add_point(Vector2(0.35, 0.85))
	scale_curve.add_point(Vector2(1.0, 0.0))
	_particles.scale_amount_curve = scale_curve

	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.add_point(0.25, spark_color)
	grad.set_color(1, Color(spark_color.r, spark_color.g * 0.4, 0.05, 0.0))
	_particles.color_ramp = grad

	var quad := BoxMesh.new()
	quad.size = Vector3(0.035, 0.26, 0.035)
	var spark_mat := StandardMaterial3D.new()
	spark_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark_mat.vertex_color_use_as_albedo = true
	spark_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	spark_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	spark_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	spark_mat.albedo_color = Color.WHITE
	quad.material = spark_mat
	_particles.mesh = quad
	add_child(_particles)
	_particles.emitting = true

	# 2. Expanding shock ring mesh
	_ring_mesh = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.24
	torus.outer_radius = 0.30
	torus.rings = 20
	torus.ring_segments = 8
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_mat.albedo_color = Color(1.0, 0.95, 0.8, 0.9)
	torus.material = ring_mat
	_ring_mesh.mesh = torus
	_ring_mesh.scale = Vector3.ONE * 0.25
	_ring_mesh.rotation = Vector3(randf_range(-0.6, 0.6), randf() * TAU, randf_range(-0.6, 0.6))
	add_child(_ring_mesh)

	# 3. Quick impact OmniLight3D pop
	_flash_light = OmniLight3D.new()
	_flash_light.light_color = spark_color
	_flash_light.light_energy = 3.2
	_flash_light.omni_range = 3.5
	add_child(_flash_light)


func _process(delta: float) -> void:
	_elapsed += delta
	var t := clampf(_elapsed / 0.16, 0.0, 1.0)
	if _ring_mesh:
		var eased := 1.0 - pow(1.0 - t, 3.0)
		_ring_mesh.scale = Vector3.ONE * lerpf(0.25, 1.85, eased)
		var rmat := _ring_mesh.mesh.surface_get_material(0) as StandardMaterial3D
		if rmat:
			rmat.albedo_color.a = (1.0 - eased) * 0.9
	if _flash_light:
		_flash_light.light_energy = lerpf(3.2, 0.0, t)
	if _elapsed >= LIFETIME:
		queue_free()
