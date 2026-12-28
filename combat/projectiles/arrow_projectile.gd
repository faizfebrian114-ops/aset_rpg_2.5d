extends Node3D
## Ranged Arrow Projectile using KayKit `arrow_bow.gltf` with aerodynamic 3D ribbon trail
## + slipstream particles + anti-tunneling sweep collision + Global HitFeedback integration.

const DEFAULT_ARROW_MODEL := preload("res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Assets/gltf/arrow_bow.gltf")

@export var max_lifetime: float = 2.4
@export var hit_radius: float = 0.52
@export var trail_max_points: int = 16
@export var trail_width: float = 0.11

var _shooter: Node = null
var _faction: StringName = &"player"
var _direction: Vector3 = Vector3.FORWARD
var _speed: float = 24.0
var _damage: float = 20.0
var _knockback: float = 4.5
var _crit_chance_bonus: float = 0.0
var _trail_color: Color = Color(1.0, 0.92, 0.55, 0.85)
var _hitstop: float = 0.05
var _shake_intensity: float = 0.12
var _shake_duration: float = 0.12
var _spark_color: Color = Color(1.0, 0.88, 0.45, 1.0)

var _visual_holder: Node3D
var _trail_mesh_inst: MeshInstance3D
var _trail_imm: ImmediateMesh
var _trail_points: Array[Vector3] = []
var _wake_particles: CPUParticles3D
var _deflect_light: OmniLight3D
var _elapsed: float = 0.0
var _impacted: bool = false
var _is_deflected: bool = false
var _evaded_target_ids: Array[int] = []


func _ready() -> void:
	add_to_group("projectiles")
	_visual_holder = Node3D.new()
	_visual_holder.name = "VisualHolder"
	add_child(_visual_holder)
	_setup_trail_and_particles()


func get_faction() -> StringName:
	return _faction


func get_direction() -> Vector3:
	return _direction


func is_impacted() -> bool:
	return _impacted


func launch(params: Dictionary) -> void:
	_shooter = params.get("shooter", null)
	_faction = params.get("faction", &"player")
	_direction = (params.get("direction", Vector3.FORWARD) as Vector3).normalized()
	if _direction.length_squared() < 0.001:
		_direction = Vector3.FORWARD
	_speed = float(params.get("speed", 24.0))
	_damage = float(params.get("damage", 20.0))
	_knockback = float(params.get("knockback", 4.5))
	_crit_chance_bonus = float(params.get("crit_chance_bonus", 0.0))
	_trail_color = params.get("color", Color(1.0, 0.92, 0.55, 0.85))
	_hitstop = float(params.get("hitstop", 0.05))
	_shake_intensity = float(params.get("shake_intensity", 0.12))
	_shake_duration = float(params.get("shake_duration", 0.12))
	_spark_color = params.get("spark_color", Color(1.0, 0.88, 0.45, 1.0))

	look_at(global_position + _direction, Vector3.UP)

	var model_packed: PackedScene = params.get("model_scene", null)
	if model_packed == null:
		model_packed = DEFAULT_ARROW_MODEL
	if model_packed != null:
		var arrow_inst := model_packed.instantiate() as Node3D
		# KayKit arrow_bow.gltf forward tip points along +Z; rotate 180 deg around Y to match Godot -Z forward
		arrow_inst.rotation_degrees.y = 180.0
		_visual_holder.add_child(arrow_inst)

	_evaded_target_ids.clear()
	_trail_points.clear()
	_trail_points.append(global_position)
	AudioManager.play_sfx(&"arrow_shot", -1.0)


func _setup_trail_and_particles() -> void:
	# Top-level world-space ImmediateMesh ribbon trail
	_trail_mesh_inst = MeshInstance3D.new()
	_trail_mesh_inst.top_level = true
	_trail_mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail_imm = ImmediateMesh.new()
	_trail_mesh_inst.mesh = _trail_imm

	var tmat := StandardMaterial3D.new()
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tmat.vertex_color_use_as_albedo = true
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail_mesh_inst.material_override = tmat
	add_child(_trail_mesh_inst)

	# Slipstream wind sparks
	_wake_particles = CPUParticles3D.new()
	_wake_particles.amount = 16
	_wake_particles.lifetime = 0.22
	_wake_particles.local_coords = false
	_wake_particles.direction = Vector3(0.0, 0.0, 1.0)
	_wake_particles.spread = 12.0
	_wake_particles.gravity = Vector3.ZERO
	_wake_particles.initial_velocity_min = 0.6
	_wake_particles.initial_velocity_max = 1.8

	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 1.0, 0.85))
	grad.set_color(1, Color(_trail_color.r, _trail_color.g, _trail_color.b, 0.0))
	_wake_particles.color_ramp = grad

	var dot_mesh := BoxMesh.new()
	dot_mesh.size = Vector3(0.03, 0.03, 0.14)
	var dmat := StandardMaterial3D.new()
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.vertex_color_use_as_albedo = true
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dot_mesh.material = dmat
	_wake_particles.mesh = dot_mesh
	add_child(_wake_particles)


func _process(delta: float) -> void:
	_elapsed += delta
	if _impacted:
		# Fade remaining ribbon trail quickly after impact
		if _trail_points.size() > 1:
			_trail_points.pop_back()
			_rebuild_ribbon_trail()
		else:
			queue_free()
		return

	var prev_pos := global_position
	var step_vec := _direction * (_speed * delta)
	var next_pos := prev_pos + step_vec

	# 1. Check damageable actors along segment [prev_pos -> next_pos]
	var hit_actor := _check_damageable_sweep(prev_pos, next_pos)
	if hit_actor != null:
		var impact_pos := hit_actor.global_position + Vector3(0.0, 1.05, 0.0) - _direction * 0.2
		global_position = impact_pos
		_on_hit_target(hit_actor, impact_pos)
		return

	# 2. Check static world geometry (walls/pillars) via physics raycast (exclude shooter & invulnerable/evaded actors)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(prev_pos, next_pos)
	query.exclude = _build_ray_exclude_rids()
	var ray_hit: Dictionary = space.intersect_ray(query)
	if not ray_hit.is_empty():
		var collider: Object = ray_hit.get("collider")
		if collider is Node3D and (collider as Node3D).is_in_group("damageable"):
			var hit_node: Node3D = collider as Node3D
			if not (hit_node.has_method("get_faction") and hit_node.call("get_faction") == _faction):
				var hit_tid: int = hit_node.get_instance_id()
				if hit_node.has_method("is_invulnerable") and bool(hit_node.call("is_invulnerable")):
					if not _evaded_target_ids.has(hit_tid):
						_evaded_target_ids.append(hit_tid)
						HitFeedback.trigger_dodge_feedback(hit_node, self)
				elif not _evaded_target_ids.has(hit_tid):
					_on_hit_target(hit_node, ray_hit["position"] as Vector3)
					return
		else:
			global_position = ray_hit["position"] as Vector3
			HitFeedback.spawn_hit_spark(global_position, _spark_color)
			_begin_impact_cleanup()
			return

	global_position = next_pos
	_visual_holder.rotate_z(delta * 10.0) # Subtle aerodynamic arrow spin

	_trail_points.push_front(global_position)
	while _trail_points.size() > trail_max_points:
		_trail_points.pop_back()
	_rebuild_ribbon_trail()

	if _elapsed >= max_lifetime:
		queue_free()


func _build_ray_exclude_rids() -> Array[RID]:
	var exclude_rids: Array[RID] = []
	if _shooter is CollisionObject3D and is_instance_valid(_shooter):
		exclude_rids.append((_shooter as CollisionObject3D).get_rid())
	for node: Node in get_tree().get_nodes_in_group("damageable"):
		if not (node is CollisionObject3D) or not is_instance_valid(node):
			continue
		var col_obj: CollisionObject3D = node as CollisionObject3D
		var should_skip: bool = false
		if node.has_method("is_dead") and bool(node.call("is_dead")):
			should_skip = true
		elif node.has_method("get_faction") and node.call("get_faction") == _faction:
			should_skip = true
		elif node.has_method("is_invulnerable") and bool(node.call("is_invulnerable")):
			should_skip = true
		elif _evaded_target_ids.has(node.get_instance_id()):
			should_skip = true
		if should_skip:
			var rid: RID = col_obj.get_rid()
			if not exclude_rids.has(rid):
				exclude_rids.append(rid)
	return exclude_rids


func _check_damageable_sweep(p_from: Vector3, p_to: Vector3) -> Node3D:
	for node: Node in get_tree().get_nodes_in_group("damageable"):
		if not (node is Node3D) or node == _shooter or not is_instance_valid(node):
			continue
		if node.has_method("get_faction") and node.call("get_faction") == _faction:
			continue
		if node.has_method("is_dead") and bool(node.call("is_dead")):
			continue
		var target: Node3D = node as Node3D
		var target_center: Vector3 = target.global_position + Vector3(0.0, 1.0, 0.0)
		# Closest point on horizontal XZ segment for reliable 2.5D hits
		var a2: Vector2 = Vector2(p_from.x, p_from.z)
		var b2: Vector2 = Vector2(p_to.x, p_to.z)
		var c2: Vector2 = Vector2(target_center.x, target_center.z)
		var ab: Vector2 = b2 - a2
		var t: float = clampf((c2 - a2).dot(ab) / maxf(ab.length_squared(), 0.00001), 0.0, 1.0)
		var closest: Vector2 = a2 + ab * t
		if closest.distance_to(c2) <= hit_radius:
			var tid: int = target.get_instance_id()
			if _evaded_target_ids.has(tid):
				continue
			if target.has_method("is_invulnerable") and bool(target.call("is_invulnerable")):
				_evaded_target_ids.append(tid)
				HitFeedback.trigger_dodge_feedback(target, self)
				continue
			return target
	return null


func _on_hit_target(target: Node3D, impact_pos: Vector3) -> void:
	if target.has_method("is_invulnerable") and bool(target.call("is_invulnerable")):
		var tid: int = target.get_instance_id()
		if not _evaded_target_ids.has(tid):
			_evaded_target_ids.append(tid)
			HitFeedback.trigger_dodge_feedback(target, self)
		return

	if target.has_method("try_defend_projectile"):
		var defense: Dictionary = target.call(
			"try_defend_projectile",
			impact_pos,
			_direction,
			_shooter,
			_damage,
			_knockback,
			ShieldProfile.DamageType.PHYSICAL
		)
		var def_state: String = String(defense.get("state", "none"))
		if def_state == "parry":
			_apply_parry_deflect(defense, target, impact_pos)
			return
		elif def_state == "dodge":
			return
		elif def_state == "guard":
			global_position = defense.get("shield_pos", impact_pos) as Vector3
			_begin_impact_cleanup()
			return

	var eff_crit_bonus: float = maxf(_crit_chance_bonus, HitFeedback.get_actor_crit_chance_bonus(_shooter))
	var dmg_eval: Dictionary = HitFeedback.evaluate_attack_damage(
		_damage,
		target,
		_faction == &"player",
		_is_deflected,
		eff_crit_bonus
	)
	var final_damage: float = float(dmg_eval["damage"])
	var is_crit: bool = bool(dmg_eval["is_crit"])

	if target.has_method("take_damage"):
		target.call("take_damage", final_damage, _direction * _knockback * (1.2 if is_crit else 1.0), _shooter)
	var hitstop_dur := maxf(_hitstop, 0.065) if is_crit else _hitstop
	var shake_amt := _shake_intensity * (1.25 if is_crit else 1.0)
	var spark_col := Color(1.0, 0.86, 0.28, 1.0) if is_crit else _spark_color
	HitFeedback.trigger_hit(target, impact_pos, hitstop_dur, shake_amt, _shake_duration, spark_col)
	AudioManager.play_sfx(&"hit_impact", -2.0)
	HitFeedback.spawn_damage_number(final_damage, impact_pos + Vector3(0.0, 0.45, 0.0), target, is_crit)
	_begin_impact_cleanup()


func _apply_parry_deflect(defense: Dictionary, new_owner: Node3D, fallback_pos: Vector3) -> void:
	_shooter = defense.get("new_shooter", new_owner) as Node
	_faction = defense.get("new_faction", &"player") as StringName
	var new_dir := defense.get("deflect_dir", -_direction) as Vector3
	if new_dir.length_squared() < 0.001:
		new_dir = -_direction
	_direction = new_dir.normalized()

	_speed *= 1.5
	_damage *= 2.0
	_knockback *= 1.35
	_hitstop = maxf(_hitstop, 0.07)
	_shake_intensity = maxf(_shake_intensity, 0.22)
	_elapsed = 0.0

	global_position = defense.get("spawn_pos", fallback_pos) as Vector3
	look_at(global_position + _direction, Vector3.UP)

	# Transform arrow trail & glow to radiant Gold + Cyan
	_trail_color = Color(1.0, 0.86, 0.24, 0.96)
	_spark_color = Color(0.38, 0.96, 1.0, 1.0)
	if not _is_deflected:
		_is_deflected = true
		trail_width *= 1.35

	if _wake_particles != null:
		var grad := Gradient.new()
		grad.set_color(0, Color(0.45, 0.98, 1.0, 0.96))
		grad.add_point(0.35, Color(1.0, 0.88, 0.28, 0.90))
		grad.set_color(1, Color(1.0, 0.72, 0.15, 0.0))
		_wake_particles.color_ramp = grad

	if _deflect_light == null:
		_deflect_light = OmniLight3D.new()
		add_child(_deflect_light)
	_deflect_light.light_color = Color(1.0, 0.90, 0.36)
	_deflect_light.light_energy = 2.8
	_deflect_light.omni_range = 3.6

	_evaded_target_ids.clear()
	_trail_points.clear()
	_trail_points.append(global_position)
	_rebuild_ribbon_trail()


func _begin_impact_cleanup() -> void:
	_impacted = true
	if _visual_holder != null:
		_visual_holder.visible = false
	if _wake_particles != null:
		_wake_particles.emitting = false
	if _deflect_light != null:
		_deflect_light.visible = false


func _rebuild_ribbon_trail() -> void:
	_trail_imm.clear_surfaces()
	if _trail_points.size() < 2:
		return

	var side := _direction.cross(Vector3.UP).normalized()
	if side.length_squared() < 0.01:
		side = Vector3.RIGHT

	# Crossed dual-ribbon (horizontal + vertical) so trail reads clearly from any 2.5D camera angle
	for axis_vec in [side, Vector3.UP]:
		_trail_imm.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var count := _trail_points.size()
		for i in range(count):
			var frac := 1.0 - (float(i) / float(count - 1))
			var half_w := trail_width * 0.5 * frac
			var col := Color(
				lerpf(_trail_color.r, 1.0, frac * 0.6),
				lerpf(_trail_color.g, 1.0, frac * 0.6),
				lerpf(_trail_color.b, 1.0, frac * 0.6),
				_trail_color.a * pow(frac, 1.5)
			)
			var pt := _trail_points[i]
			_trail_imm.surface_set_color(col)
			_trail_imm.surface_add_vertex(pt - axis_vec * half_w)
			_trail_imm.surface_set_color(col)
			_trail_imm.surface_add_vertex(pt + axis_vec * half_w)
		_trail_imm.surface_end()
