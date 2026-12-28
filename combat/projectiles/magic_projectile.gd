extends Node3D
## Particle-rich Magic Orb Projectile fired after Magic Cast charge phase.
## Combines glowing plasma core, outer aura shell, streaming comet CPUParticles3D, OmniLight3D,
## and Global HitFeedback on impact.

@export var max_lifetime: float = 2.6
@export var hit_radius: float = 0.62

var _shooter: Node = null
var _faction: StringName = &"player"
var _direction: Vector3 = Vector3.FORWARD
var _speed: float = 17.5
var _damage: float = 30.0
var _knockback: float = 5.5
var _crit_chance_bonus: float = 0.0
var _orb_color: Color = Color(0.35, 0.80, 1.0, 1.0)
var _hitstop: float = 0.05
var _shake_intensity: float = 0.17
var _shake_duration: float = 0.15
var _spark_color: Color = Color(0.45, 0.88, 1.0, 1.0)

var _core_mesh: MeshInstance3D
var _aura_mesh: MeshInstance3D
var _trail_particles: CPUParticles3D
var _light: OmniLight3D
var _elapsed: float = 0.0
var _impacted: bool = false
var _is_deflected: bool = false
var _evaded_target_ids: Array[int] = []


func _ready() -> void:
	add_to_group("projectiles")
	_build_visuals()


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
	_speed = float(params.get("speed", 17.5))
	_damage = float(params.get("damage", 30.0))
	_knockback = float(params.get("knockback", 5.5))
	_crit_chance_bonus = float(params.get("crit_chance_bonus", 0.0))
	_orb_color = params.get("color", Color(0.35, 0.80, 1.0, 1.0))
	_hitstop = float(params.get("hitstop", 0.05))
	_shake_intensity = float(params.get("shake_intensity", 0.17))
	_shake_duration = float(params.get("shake_duration", 0.15))
	_spark_color = params.get("spark_color", _orb_color)

	_evaded_target_ids.clear()
	look_at(global_position + _direction, Vector3.UP)
	_apply_colors()
	AudioManager.play_sfx(&"magic_cast", -1.0)


func _build_visuals() -> void:
	# 1. White-hot inner core
	_core_mesh = MeshInstance3D.new()
	var inner_sphere := SphereMesh.new()
	inner_sphere.radius = 0.14
	inner_sphere.height = 0.28
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color = Color(1.0, 1.0, 1.0, 1.0)
	inner_sphere.material = cmat
	_core_mesh.mesh = inner_sphere
	add_child(_core_mesh)

	# 2. Additive glowing outer plasma shell
	_aura_mesh = MeshInstance3D.new()
	var outer_sphere := SphereMesh.new()
	outer_sphere.radius = 0.26
	outer_sphere.height = 0.52
	var amat := StandardMaterial3D.new()
	amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	amat.albedo_color = Color(_orb_color.r, _orb_color.g, _orb_color.b, 0.62)
	outer_sphere.material = amat
	_aura_mesh.mesh = outer_sphere
	add_child(_aura_mesh)

	# 3. Streaming arcane comet particles
	_trail_particles = CPUParticles3D.new()
	_trail_particles.amount = 36
	_trail_particles.lifetime = 0.34
	_trail_particles.local_coords = false
	_trail_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_trail_particles.emission_sphere_radius = 0.14
	_trail_particles.direction = Vector3(0.0, 0.0, 1.0)
	_trail_particles.spread = 28.0
	_trail_particles.gravity = Vector3(0.0, 1.2, 0.0)
	_trail_particles.initial_velocity_min = 1.0
	_trail_particles.initial_velocity_max = 3.2
	_trail_particles.scale_amount_min = 0.7
	_trail_particles.scale_amount_max = 1.4

	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 1.0))
	sc.add_point(Vector2(1.0, 0.0))
	_trail_particles.scale_amount_curve = sc

	var pmesh := SphereMesh.new()
	pmesh.radius = 0.075
	pmesh.height = 0.15
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.vertex_color_use_as_albedo = true
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pmesh.material = pmat
	_trail_particles.mesh = pmesh
	add_child(_trail_particles)

	# 4. Dynamic spell light
	_light = OmniLight3D.new()
	_light.light_color = _orb_color
	_light.light_energy = 2.8
	_light.omni_range = 4.2
	add_child(_light)

	_apply_colors()


func _apply_colors() -> void:
	if _aura_mesh and _aura_mesh.mesh:
		var amat := _aura_mesh.mesh.surface_get_material(0) as StandardMaterial3D
		if amat:
			amat.albedo_color = Color(_orb_color.r, _orb_color.g, _orb_color.b, 0.65)
	if _trail_particles:
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 1.0, 1.0, 0.95))
		grad.add_point(0.25, Color(_orb_color.r, _orb_color.g, _orb_color.b, 0.85))
		grad.set_color(1, Color(_orb_color.r * 0.5, _orb_color.g * 0.2, _orb_color.b, 0.0))
		_trail_particles.color_ramp = grad
	if _light:
		_light.light_color = _orb_color


func _process(delta: float) -> void:
	_elapsed += delta
	if _impacted:
		return

	if _aura_mesh:
		var pulse := 1.0 + 0.18 * sin(_elapsed * 24.0)
		_aura_mesh.scale = Vector3.ONE * pulse

	var prev_pos := global_position
	var next_pos := prev_pos + _direction * (_speed * delta)

	# 1. Check damageable targets
	var hit_actor := _check_damageable_sweep(prev_pos, next_pos)
	if hit_actor != null:
		var impact_pos := hit_actor.global_position + Vector3(0.0, 1.05, 0.0) - _direction * 0.2
		global_position = impact_pos
		_on_hit_target(hit_actor, impact_pos)
		return

	# 2. Check world walls/pillars (exclude shooter & invulnerable/evaded actors)
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(prev_pos, next_pos)
	query.exclude = _build_ray_exclude_rids()
	var ray_hit: Dictionary = space.intersect_ray(query)
	if not ray_hit.is_empty():
		var collider: Object = ray_hit.get("collider")
		if collider is Node3D and (collider as Node3D).is_in_group("damageable"):
			var target: Node3D = collider as Node3D
			if not (target.has_method("get_faction") and target.call("get_faction") == _faction):
				var hit_tid: int = target.get_instance_id()
				if target.has_method("is_invulnerable") and bool(target.call("is_invulnerable")):
					if not _evaded_target_ids.has(hit_tid):
						_evaded_target_ids.append(hit_tid)
						HitFeedback.trigger_dodge_feedback(target, self)
				elif not _evaded_target_ids.has(hit_tid):
					_on_hit_target(target, ray_hit["position"] as Vector3)
					return
		else:
			global_position = ray_hit["position"] as Vector3
			HitFeedback.spawn_hit_spark(global_position, _spark_color)
			_detonate_and_free()
			return

	global_position = next_pos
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
		var a2: Vector2 = Vector2(p_from.x, p_from.z)
		var b2: Vector2 = Vector2(p_to.x, p_to.z)
		var c2: Vector2 = Vector2(target.global_position.x, target.global_position.z)
		var ab: Vector2 = b2 - a2
		var t: float = clampf((c2 - a2).dot(ab) / maxf(ab.length_squared(), 0.00001), 0.0, 1.0)
		if (a2 + ab * t).distance_to(c2) <= hit_radius:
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
			ShieldProfile.DamageType.MAGIC
		)
		var def_state: String = String(defense.get("state", "none"))
		if def_state == "parry":
			_apply_parry_deflect(defense, target, impact_pos)
			return
		elif def_state == "dodge":
			return
		elif def_state == "guard":
			global_position = defense.get("shield_pos", impact_pos) as Vector3
			_detonate_and_free()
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
	AudioManager.play_sfx(&"hit_impact", -2.0, 0.88, 1.02)
	HitFeedback.spawn_damage_number(final_damage, impact_pos + Vector3(0.0, 0.45, 0.0), target, is_crit)
	_detonate_and_free()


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
	_shake_intensity = maxf(_shake_intensity, 0.24)
	_evaded_target_ids.clear()
	_elapsed = 0.0

	global_position = defense.get("spawn_pos", fallback_pos) as Vector3
	look_at(global_position + _direction, Vector3.UP)

	# Transform spell orb, comet trail, and light to radiant Cyan + Gold
	_orb_color = Color(0.26, 0.96, 1.0, 1.0)
	_spark_color = Color(1.0, 0.88, 0.30, 1.0)
	_is_deflected = true

	if _core_mesh and _core_mesh.mesh:
		_core_mesh.scale = Vector3.ONE * 1.22
		var cmat := _core_mesh.mesh.surface_get_material(0) as StandardMaterial3D
		if cmat:
			cmat.albedo_color = Color(1.0, 0.95, 0.62, 1.0)
	if _aura_mesh and _aura_mesh.mesh:
		var amat := _aura_mesh.mesh.surface_get_material(0) as StandardMaterial3D
		if amat:
			amat.albedo_color = Color(_orb_color.r, _orb_color.g, _orb_color.b, 0.78)
	if _trail_particles:
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 0.94, 0.45, 1.0))
		grad.add_point(0.28, Color(0.28, 0.96, 1.0, 0.92))
		grad.add_point(0.68, Color(1.0, 0.82, 0.22, 0.72))
		grad.set_color(1, Color(0.15, 0.75, 1.0, 0.0))
		_trail_particles.color_ramp = grad
	if _light:
		_light.light_color = Color(0.45, 0.95, 1.0)
		_light.light_energy = 3.8
		_light.omni_range = 4.8


func _detonate_and_free() -> void:
	_impacted = true
	if _core_mesh:
		_core_mesh.visible = false
	if _trail_particles:
		_trail_particles.emitting = false
	var tw := create_tween()
	tw.set_parallel(true)
	if _aura_mesh:
		tw.tween_property(_aura_mesh, "scale", Vector3.ONE * 2.4, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		var amat := _aura_mesh.mesh.surface_get_material(0) as StandardMaterial3D
		if amat:
			tw.tween_property(amat, "albedo_color:a", 0.0, 0.14)
	if _light:
		tw.tween_property(_light, "light_energy", 0.0, 0.16)
	tw.chain().tween_callback(queue_free).set_delay(0.20)
