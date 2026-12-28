class_name DodgeRollVFX
extends RefCounted
## Shared Dodge / Roll & I-Frame VFX Helper (Godot 4.8, Strict Typing)
## Provides:
##  - Non-destructive MeshInstance3D transparency pulsing during active i-frames
##  - Ground-level foot dust trail + kickoff ring billowing opposite dodge direction
##  - Translucent cyan-white afterimage phantom silhouettes & speed streaks during i-frames
## All transient nodes join group &"combat_vfx" so HitFeedback white-flash skips them.


static func collect_character_meshes(root: Node, out_meshes: Array[MeshInstance3D]) -> void:
	out_meshes.clear()
	if root == null or not is_instance_valid(root):
		return
	_collect_meshes_recursive(root, out_meshes)


static func _collect_meshes_recursive(node: Node, out_meshes: Array[MeshInstance3D]) -> void:
	if node == null or not is_instance_valid(node):
		return
	if node.is_in_group("combat_vfx"):
		return
	if node is MeshInstance3D:
		out_meshes.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect_meshes_recursive(child, out_meshes)


static func set_meshes_transparency(meshes: Array[MeshInstance3D], alpha_cut: float) -> void:
	var clamped: float = clampf(alpha_cut, 0.0, 1.0)
	for mesh_inst: MeshInstance3D in meshes:
		if is_instance_valid(mesh_inst):
			mesh_inst.transparency = clamped


static func spawn_foot_dust_trail(actor: Node3D, dodge_dir: Vector3, duration: float) -> void:
	if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree():
		return
	var tree: SceneTree = actor.get_tree()
	if tree == null or tree.current_scene == null:
		return
	var scene_root: Node = tree.current_scene
	if not scene_root.is_inside_tree():
		return

	var dir_flat: Vector3 = Vector3(dodge_dir.x, 0.0, dodge_dir.z)
	if dir_flat.length_squared() < 0.001:
		dir_flat = -actor.global_transform.basis.z
		dir_flat.y = 0.0
	if dir_flat.length_squared() < 0.001:
		dir_flat = Vector3.FORWARD
	else:
		dir_flat = dir_flat.normalized()

	var trail_node: FootDustTrailNode = FootDustTrailNode.new()
	trail_node.add_to_group("combat_vfx")
	scene_root.add_child(trail_node)
	trail_node.setup(actor, dir_flat, maxf(0.16, duration))


static func spawn_afterimage_burst(
	actor: Node3D,
	dodge_dir: Vector3,
	iframe_duration: float,
	accent_color: Color = Color(0.56, 0.96, 1.0, 0.85),
	echo_count: int = 3
) -> void:
	if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree():
		return
	var tree: SceneTree = actor.get_tree()
	if tree == null or tree.current_scene == null:
		return
	var scene_root: Node = tree.current_scene
	if not scene_root.is_inside_tree():
		return

	var dir_flat: Vector3 = Vector3(dodge_dir.x, 0.0, dodge_dir.z)
	if dir_flat.length_squared() < 0.001:
		dir_flat = -actor.global_transform.basis.z
		dir_flat.y = 0.0
	if dir_flat.length_squared() < 0.001:
		dir_flat = Vector3.FORWARD
	else:
		dir_flat = dir_flat.normalized()

	var safe_dur: float = maxf(0.10, iframe_duration)
	HitFeedback.flash_target_color(actor, Color(0.68, 0.97, 1.0, 0.50), minf(safe_dur, 0.16))

	var spawner: AfterimageSpawnerNode = AfterimageSpawnerNode.new()
	spawner.add_to_group("combat_vfx")
	scene_root.add_child(spawner)
	spawner.setup(actor, scene_root, dir_flat, safe_dur, accent_color, maxi(1, echo_count))


## Continuous foot-level dust trail + initial ground kickoff ring attached to world scene root.
class FootDustTrailNode extends Node3D:
	const PARTICLE_LIFETIME: float = 0.55

	var _follow_actor: Node3D = null
	var _dodge_dir: Vector3 = Vector3.FORWARD
	var _emit_duration: float = 0.32
	var _elapsed: float = 0.0
	var _stopped_emitting: bool = false
	var _dust_particles: CPUParticles3D = null
	var _kick_ring: MeshInstance3D = null
	var _kick_ring_mat: StandardMaterial3D = null

	func setup(actor: Node3D, dodge_dir: Vector3, duration: float) -> void:
		if not is_inside_tree() or actor == null or not is_instance_valid(actor) or not actor.is_inside_tree():
			queue_free()
			return
		_follow_actor = actor
		_dodge_dir = dodge_dir
		_emit_duration = duration
		var start_pos: Vector3 = actor.global_position + Vector3(0.0, 0.08, 0.0)
		global_position = start_pos
		_build_vfx(start_pos)

	func _build_vfx(start_pos: Vector3) -> void:
		var back_dir: Vector3 = -_dodge_dir

		# 1. Ground kickoff dust ring expanding briefly at takeoff point
		_kick_ring = MeshInstance3D.new()
		_kick_ring.top_level = true
		_kick_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 0.24
		torus.outer_radius = 0.34
		torus.rings = 20
		torus.ring_segments = 6
		_kick_ring_mat = StandardMaterial3D.new()
		_kick_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_kick_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_kick_ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		_kick_ring_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_kick_ring_mat.albedo_color = Color(0.84, 0.80, 0.72, 0.62)
		torus.material = _kick_ring_mat
		_kick_ring.mesh = torus
		_kick_ring.scale = Vector3(0.55, 0.22, 0.55)
		_kick_ring.add_to_group("combat_vfx")
		add_child(_kick_ring)
		_kick_ring.global_position = start_pos

		# 2. Warm earthy-grey dust puffs billowing behind feet
		_dust_particles = CPUParticles3D.new()
		_dust_particles.amount = 22
		_dust_particles.lifetime = PARTICLE_LIFETIME
		_dust_particles.local_coords = false
		_dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_dust_particles.emission_sphere_radius = 0.22
		_dust_particles.direction = (back_dir * 0.90 + Vector3(0.0, 0.42, 0.0)).normalized()
		_dust_particles.spread = 48.0
		_dust_particles.gravity = Vector3(0.0, 0.65, 0.0)
		_dust_particles.initial_velocity_min = 0.95
		_dust_particles.initial_velocity_max = 2.60
		_dust_particles.damping_min = 2.6
		_dust_particles.damping_max = 4.5
		_dust_particles.scale_amount_min = 0.75
		_dust_particles.scale_amount_max = 1.55

		var sc: Curve = Curve.new()
		sc.add_point(Vector2(0.0, 0.45))
		sc.add_point(Vector2(0.32, 1.0))
		sc.add_point(Vector2(1.0, 0.20))
		_dust_particles.scale_amount_curve = sc

		var grad: Gradient = Gradient.new()
		grad.set_color(0, Color(0.88, 0.84, 0.76, 0.74))
		grad.add_point(0.45, Color(0.76, 0.72, 0.65, 0.48))
		grad.set_color(1, Color(0.65, 0.62, 0.56, 0.0))
		_dust_particles.color_ramp = grad

		var puff: SphereMesh = SphereMesh.new()
		puff.radius = 0.14
		puff.height = 0.26
		puff.radial_segments = 10
		puff.rings = 5
		var pmat: StandardMaterial3D = StandardMaterial3D.new()
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pmat.vertex_color_use_as_albedo = true
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		puff.material = pmat
		_dust_particles.mesh = puff
		_dust_particles.add_to_group("combat_vfx")
		add_child(_dust_particles)
		_dust_particles.emitting = true

	func _process(delta: float) -> void:
		_elapsed += delta
		if not _stopped_emitting and is_instance_valid(_follow_actor) and _follow_actor.is_inside_tree():
			global_position = _follow_actor.global_position + Vector3(0.0, 0.08, 0.0)

		if _kick_ring != null:
			var rt: float = clampf(_elapsed / 0.24, 0.0, 1.0)
			var eased: float = 1.0 - pow(1.0 - rt, 3.0)
			var s_xz: float = lerpf(0.55, 2.35, eased)
			_kick_ring.scale = Vector3(s_xz, 0.20, s_xz)
			if _kick_ring_mat != null:
				_kick_ring_mat.albedo_color.a = (1.0 - eased) * 0.62
			if rt >= 1.0:
				_kick_ring.visible = false

		if not _stopped_emitting and _elapsed >= _emit_duration:
			_stopped_emitting = true
			if _dust_particles != null:
				_dust_particles.emitting = false

		if _elapsed >= _emit_duration + PARTICLE_LIFETIME + 0.06:
			queue_free()


## Spawns evenly spaced translucent cyan-white phantom echoes along the actor's dodge trajectory.
class AfterimageSpawnerNode extends Node3D:
	var _actor: Node3D = null
	var _scene_root: Node = null
	var _dodge_dir: Vector3 = Vector3.FORWARD
	var _duration: float = 0.24
	var _accent_color: Color = Color(0.56, 0.96, 1.0, 0.85)
	var _total_echoes: int = 3
	var _spawned_echoes: int = 0
	var _elapsed: float = 0.0
	var _next_spawn_time: float = 0.0
	var _interval: float = 0.075

	func setup(
		actor: Node3D,
		scene_root: Node,
		dodge_dir: Vector3,
		duration: float,
		accent_color: Color,
		echo_count: int
	) -> void:
		_actor = actor
		_scene_root = scene_root
		_dodge_dir = dodge_dir
		_duration = maxf(0.10, duration)
		_accent_color = accent_color
		_total_echoes = maxi(1, echo_count)
		_interval = maxf(0.045, _duration / (float(_total_echoes) + 0.35))
		_spawn_echo()

	func _process(delta: float) -> void:
		_elapsed += delta
		if not is_instance_valid(_actor) or not _actor.is_inside_tree() or not is_instance_valid(_scene_root) or not _scene_root.is_inside_tree():
			queue_free()
			return
		if _spawned_echoes < _total_echoes and _elapsed >= _next_spawn_time:
			_spawn_echo()
		if _spawned_echoes >= _total_echoes or _elapsed >= _duration + 0.05:
			queue_free()

	func _spawn_echo() -> void:
		if not is_instance_valid(_actor) or not _actor.is_inside_tree() or not is_instance_valid(_scene_root) or not _scene_root.is_inside_tree():
			_spawned_echoes = _total_echoes
			return
		var actor_pos: Vector3 = _actor.global_position
		var echo: AfterimageEchoNode = AfterimageEchoNode.new()
		echo.add_to_group("combat_vfx")
		_scene_root.add_child(echo)
		echo.setup(actor_pos, _dodge_dir, _accent_color)
		_spawned_echoes += 1
		_next_spawn_time = _elapsed + _interval


## Single fading translucent silhouette echo + 4 wind speed-streak ribbons + ground slipstream arc.
class AfterimageEchoNode extends Node3D:
	const FADE_LIFETIME: float = 0.22

	var _elapsed: float = 0.0
	var _materials: Array[StandardMaterial3D] = []
	var _base_alphas: Array[float] = []
	var _shell_root: Node3D = null

	func setup(world_pos: Vector3, dodge_dir: Vector3, accent_color: Color) -> void:
		if not is_inside_tree():
			queue_free()
			return
		var look_dir: Vector3 = Vector3(dodge_dir.x, 0.0, dodge_dir.z)
		if look_dir.length_squared() < 0.001:
			look_dir = Vector3.FORWARD
		else:
			look_dir = look_dir.normalized()
		global_transform = Transform3D(Basis.looking_at(look_dir, Vector3.UP), world_pos)
		_build_echo(accent_color)

	func _build_echo(accent_color: Color) -> void:
		_shell_root = Node3D.new()
		add_child(_shell_root)

		# 1. Forward-leaning phantom silhouette capsule
		var cap_inst: MeshInstance3D = MeshInstance3D.new()
		cap_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cap_mesh: CapsuleMesh = CapsuleMesh.new()
		cap_mesh.radius = 0.29
		cap_mesh.height = 1.24
		var cap_mat: StandardMaterial3D = _make_additive_mat(accent_color, 0.42)
		cap_mesh.material = cap_mat
		cap_inst.mesh = cap_mesh
		cap_inst.position = Vector3(0.0, 0.72, -0.06)
		cap_inst.rotation_degrees.x = -24.0
		cap_inst.add_to_group("combat_vfx")
		_shell_root.add_child(cap_inst)
		_register_mat(cap_mat, 0.42)

		# 2. Four additive speed-streak ribbons trailing backward (+Z in local look space)
		var streak_offsets: Array[Vector3] = [
			Vector3(-0.32, 1.08, 0.30),
			Vector3(0.32, 0.96, 0.26),
			Vector3(-0.22, 0.56, 0.38),
			Vector3(0.24, 0.44, 0.34),
		]
		var streak_mat: StandardMaterial3D = _make_additive_mat(Color(0.82, 0.99, 1.0, 1.0), 0.58)
		_register_mat(streak_mat, 0.58)
		for offset_vec: Vector3 in streak_offsets:
			var s_inst: MeshInstance3D = MeshInstance3D.new()
			s_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var box: BoxMesh = BoxMesh.new()
			box.size = Vector3(0.032, 0.032, 0.62)
			box.material = streak_mat
			s_inst.mesh = box
			s_inst.position = offset_vec
			s_inst.add_to_group("combat_vfx")
			_shell_root.add_child(s_inst)

		# 3. Subtle ground slipstream arc ring
		var arc_inst: MeshInstance3D = MeshInstance3D.new()
		arc_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 0.30
		torus.outer_radius = 0.35
		torus.rings = 18
		torus.ring_segments = 6
		var arc_mat: StandardMaterial3D = _make_additive_mat(accent_color, 0.46)
		torus.material = arc_mat
		arc_inst.mesh = torus
		arc_inst.position = Vector3(0.0, 0.07, 0.08)
		arc_inst.scale = Vector3(1.0, 0.18, 1.25)
		arc_inst.add_to_group("combat_vfx")
		_shell_root.add_child(arc_inst)
		_register_mat(arc_mat, 0.46)

	func _make_additive_mat(col: Color, alpha_val: float) -> StandardMaterial3D:
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(col.r, col.g, col.b, alpha_val)
		return mat

	func _register_mat(mat: StandardMaterial3D, base_alpha: float) -> void:
		_materials.append(mat)
		_base_alphas.append(base_alpha)

	func _process(delta: float) -> void:
		_elapsed += delta
		var t: float = clampf(_elapsed / FADE_LIFETIME, 0.0, 1.0)
		var inv: float = 1.0 - t
		var fade: float = inv * inv
		for i: int in range(_materials.size()):
			var mat: StandardMaterial3D = _materials[i]
			mat.albedo_color.a = _base_alphas[i] * fade
		if _shell_root != null:
			var sc: float = lerpf(1.0, 1.14, t)
			_shell_root.scale = Vector3(sc, lerpf(1.0, 0.92, t), sc)
		if _elapsed >= FADE_LIFETIME:
			queue_free()
