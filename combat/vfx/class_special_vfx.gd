class_name ClassSpecialVFX
extends RefCounted
## Shared RMB Class Special Ability Executor & Procedural VFX Builder (Godot 4.8, Strict Typing)
## Implements:
##  - Barbarian `&"heavy_cleave"` (Cooldown 2.5s): Fiery orange-red cleave arc + ground shockwave in front,
##    1.6x damage, strong knockback, 1.2s Stagger on Skeletons inside frontal cone, + `SMASH!` callout.
##  - Rogue `&"smoke_bomb"` (Cooldown 3.5s): Soft grey-purple billowing smoke detonation at target/front
##    using `smokebomb.gltf` + particle cloud, light damage, 1.5s Stagger in 3.2m radius (setting up
##    100% Guaranteed Crit dagger slashes), + `SMOKE!` callout.
##  - Companion AI execution sets `apply_screen_feel = false` so AI specials never trigger heavy hitstop/shake.

const SLASH_VFX_SCENE: PackedScene = preload("res://combat/vfx/slash_arc_vfx.tscn")
const SMOKEBOMB_MODEL_SCENE: PackedScene = preload("res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Assets/gltf/smokebomb.gltf")

const HEAVY_CLEAVE_COOLDOWN: float = 2.5
const HEAVY_CLEAVE_DAMAGE_MULT: float = 1.6
const HEAVY_CLEAVE_RANGE: float = 3.25
const HEAVY_CLEAVE_HALF_ANGLE_DEG: float = 98.0
const HEAVY_CLEAVE_KNOCKBACK: float = 13.8
const HEAVY_CLEAVE_STAGGER_SEC: float = 1.2
const HEAVY_CLEAVE_LUNGE_SPEED: float = 6.2

const SMOKE_BOMB_COOLDOWN: float = 3.5
const SMOKE_BOMB_RADIUS: float = 3.2
const SMOKE_BOMB_DAMAGE_MULT: float = 0.45
const SMOKE_BOMB_MIN_DAMAGE: float = 8.0
const SMOKE_BOMB_KNOCKBACK: float = 3.6
const SMOKE_BOMB_STAGGER_SEC: float = 1.5
const SMOKE_BOMB_MAX_THROW_DIST: float = 4.0


static func get_cooldown_for_ability(ability_id: StringName) -> float:
	match ability_id:
		&"heavy_cleave":
			return HEAVY_CLEAVE_COOLDOWN
		&"smoke_bomb":
			return SMOKE_BOMB_COOLDOWN
		_:
			return 1.5


## Executes Barbarian's `&"heavy_cleave"` frontal cone smash + orange-red shockwave VFX.
## Returns the number of enemy targets hit.
static func execute_heavy_cleave(
	caster: Node3D,
	faction: StringName,
	forward_dir: Vector3,
	base_weapon_damage: float,
	crit_chance_bonus: float,
	apply_screen_feel: bool
) -> int:
	if caster == null or not is_instance_valid(caster) or not caster.is_inside_tree():
		return 0
	var tree: SceneTree = caster.get_tree()
	if tree == null or tree.current_scene == null:
		return 0
	var scene_root: Node = tree.current_scene

	var fwd: Vector3 = Vector3(forward_dir.x, 0.0, forward_dir.z)
	if fwd.length_squared() < 0.001:
		fwd = -caster.global_transform.basis.z
		fwd.y = 0.0
	if fwd.length_squared() < 0.001:
		fwd = Vector3.FORWARD
	else:
		fwd = fwd.normalized()

	var origin: Vector3 = caster.global_position
	spawn_heavy_cleave_vfx(scene_root, origin, fwd)
	AudioManager.play_sfx(&"heavy_slash", 0.5 if apply_screen_feel else -3.5)

	HitFeedback.spawn_floating_text(
		"SMASH!",
		origin + Vector3(0.0, 2.34, 0.0),
		HitFeedback.FloatingTextType.SMASH_CALLOUT
	)

	if apply_screen_feel:
		HitFeedback.request_camera_shake(0.24, 0.19)

	var raw_cleave_damage: float = maxf(1.0, base_weapon_damage * HEAVY_CLEAVE_DAMAGE_MULT)
	var cos_limit: float = cos(deg_to_rad(HEAVY_CLEAVE_HALF_ANGLE_DEG))
	var hit_count: int = 0

	for node: Node in tree.get_nodes_in_group("damageable"):
		if not (node is Node3D) or node == caster or not is_instance_valid(node):
			continue
		if node.has_method("get_faction") and node.call("get_faction") == faction:
			continue
		if node.has_method("is_dead") and bool(node.call("is_dead")):
			continue

		var target_3d: Node3D = node as Node3D
		var to_target: Vector3 = target_3d.global_position - origin
		to_target.y = 0.0
		var dist: float = to_target.length()
		if dist > HEAVY_CLEAVE_RANGE:
			continue

		if dist >= 0.72:
			var dir_to: Vector3 = to_target / dist
			if fwd.dot(dir_to) < cos_limit:
				continue

		if target_3d.has_method("is_invulnerable") and bool(target_3d.call("is_invulnerable")):
			HitFeedback.trigger_dodge_feedback(target_3d, caster)
			continue

		var push_dir: Vector3 = (to_target.normalized() * 0.55 + fwd * 0.65).normalized() if dist > 0.08 else fwd
		var kb_vec: Vector3 = push_dir * HEAVY_CLEAVE_KNOCKBACK
		var hit_pos: Vector3 = target_3d.global_position + Vector3(0.0, 1.05, 0.0) - fwd * 0.22

		var dmg_eval: Dictionary = HitFeedback.evaluate_attack_damage(
			raw_cleave_damage,
			target_3d,
			faction == &"player",
			false,
			crit_chance_bonus
		)
		var final_damage: float = float(dmg_eval["damage"])
		var is_crit: bool = bool(dmg_eval["is_crit"])

		if target_3d.has_method("take_damage"):
			target_3d.call("take_damage", final_damage, kb_vec * (1.15 if is_crit else 1.0), caster)

		var target_still_alive: bool = not (target_3d.has_method("is_dead") and bool(target_3d.call("is_dead")))
		if target_still_alive and target_3d.has_method("apply_stagger"):
			target_3d.call("apply_stagger", HEAVY_CLEAVE_STAGGER_SEC, kb_vec, true)

		var hitstop_dur: float = 0.075 if apply_screen_feel else 0.0
		var shake_amt: float = (0.28 if is_crit else 0.24) if apply_screen_feel else 0.0
		var spark_col: Color = Color(1.0, 0.86, 0.26, 1.0) if is_crit else Color(1.0, 0.44, 0.14, 1.0)

		HitFeedback.trigger_hit(target_3d, hit_pos, hitstop_dur, shake_amt, 0.18, spark_col)
		HitFeedback.spawn_damage_number(final_damage, hit_pos + Vector3(0.0, 0.48, 0.0), target_3d, is_crit)
		hit_count += 1

	return hit_count


## Executes Rogue's `&"smoke_bomb"` AoE grey-purple smoke cloud detonation + 1.5s Stagger in 3.2m radius.
## Returns the number of enemy targets hit & staggered.
static func execute_smoke_bomb(
	caster: Node3D,
	faction: StringName,
	detonation_world_pos: Vector3,
	base_weapon_damage: float,
	crit_chance_bonus: float,
	apply_screen_feel: bool
) -> int:
	if caster == null or not is_instance_valid(caster) or not caster.is_inside_tree():
		return 0
	var tree: SceneTree = caster.get_tree()
	if tree == null or tree.current_scene == null:
		return 0
	var scene_root: Node = tree.current_scene

	var bomb_center: Vector3 = Vector3(detonation_world_pos.x, caster.global_position.y, detonation_world_pos.z)
	spawn_smoke_bomb_vfx(scene_root, bomb_center)
	AudioManager.play_sfx(&"dodge", -0.5 if apply_screen_feel else -4.0, 0.76, 0.86)

	HitFeedback.spawn_floating_text(
		"SMOKE!",
		caster.global_position + Vector3(0.0, 2.30, 0.0),
		HitFeedback.FloatingTextType.SMOKE_CALLOUT
	)

	if apply_screen_feel:
		HitFeedback.request_camera_shake(0.11, 0.14)

	var raw_smoke_damage: float = maxf(SMOKE_BOMB_MIN_DAMAGE, roundf(base_weapon_damage * SMOKE_BOMB_DAMAGE_MULT))
	var hit_count: int = 0

	for node: Node in tree.get_nodes_in_group("damageable"):
		if not (node is Node3D) or node == caster or not is_instance_valid(node):
			continue
		if node.has_method("get_faction") and node.call("get_faction") == faction:
			continue
		if node.has_method("is_dead") and bool(node.call("is_dead")):
			continue

		var target_3d: Node3D = node as Node3D
		var to_target: Vector3 = target_3d.global_position - bomb_center
		to_target.y = 0.0
		var dist: float = to_target.length()
		if dist > SMOKE_BOMB_RADIUS:
			continue

		if target_3d.has_method("is_invulnerable") and bool(target_3d.call("is_invulnerable")):
			HitFeedback.trigger_dodge_feedback(target_3d, caster)
			continue

		var away_dir: Vector3 = to_target / dist if dist > 0.05 else Vector3.BACK
		var kb_vec: Vector3 = away_dir * SMOKE_BOMB_KNOCKBACK
		var hit_pos: Vector3 = target_3d.global_position + Vector3(0.0, 1.05, 0.0)

		var dmg_eval: Dictionary = HitFeedback.evaluate_attack_damage(
			raw_smoke_damage,
			target_3d,
			faction == &"player",
			false,
			crit_chance_bonus
		)
		var final_damage: float = float(dmg_eval["damage"])
		var is_crit: bool = bool(dmg_eval["is_crit"])

		if target_3d.has_method("take_damage"):
			target_3d.call("take_damage", final_damage, kb_vec, caster)

		var target_still_alive: bool = not (target_3d.has_method("is_dead") and bool(target_3d.call("is_dead")))
		if target_still_alive and target_3d.has_method("apply_stagger"):
			target_3d.call("apply_stagger", SMOKE_BOMB_STAGGER_SEC, kb_vec, true)

		var hitstop_dur: float = 0.025 if (apply_screen_feel and hit_count == 0) else 0.0
		var shake_amt: float = 0.10 if (apply_screen_feel and hit_count == 0) else 0.0
		var spark_col: Color = Color(0.76, 0.52, 1.0, 1.0)

		HitFeedback.trigger_hit(target_3d, hit_pos, hitstop_dur, shake_amt, 0.12, spark_col, 0.07)
		HitFeedback.spawn_damage_number(final_damage, hit_pos + Vector3(0.0, 0.44, 0.0), target_3d, is_crit)
		hit_count += 1

	return hit_count


static func spawn_heavy_cleave_vfx(scene_root: Node, origin: Vector3, forward_dir: Vector3) -> void:
	if scene_root == null:
		return

	# 1. Wide blazing orange-red crescent slash wave in front of Barbarian
	if SLASH_VFX_SCENE != null:
		var slash_vfx: Node3D = SLASH_VFX_SCENE.instantiate() as Node3D
		if slash_vfx != null:
			slash_vfx.add_to_group("combat_vfx")
			scene_root.add_child(slash_vfx)
			var basis_look: Basis = Basis.looking_at(forward_dir, Vector3.UP)
			var slash_origin: Vector3 = origin + basis_look * Vector3(0.0, 0.98, -0.45)
			slash_vfx.global_transform = Transform3D(basis_look, slash_origin)
			slash_vfx.rotate_object_local(Vector3.FORWARD, deg_to_rad(-8.0))
			slash_vfx.scale = Vector3(2.15, 2.15, 2.15)
			if slash_vfx.has_method("setup"):
				slash_vfx.call("setup", Color(1.0, 0.92, 0.52, 1.0), Color(1.0, 0.24, 0.05, 1.0))

	# 2. Ground shockwave impact & molten ember spray ahead of character
	var shock_node: HeavyCleaveShockwaveNode = HeavyCleaveShockwaveNode.new()
	shock_node.add_to_group("combat_vfx")
	scene_root.add_child(shock_node)
	shock_node.setup_and_place(origin + forward_dir * 1.35 + Vector3(0.0, 0.08, 0.0), forward_dir)


static func spawn_smoke_bomb_vfx(scene_root: Node, center_pos: Vector3) -> void:
	if scene_root == null:
		return
	var cloud_node: SmokeBombCloudNode = SmokeBombCloudNode.new()
	cloud_node.add_to_group("combat_vfx")
	scene_root.add_child(cloud_node)
	cloud_node.setup_and_place(center_pos, SMOKEBOMB_MODEL_SCENE)


## Self-contained Orange-Red Ground Shockwave + Ember Burst VFX for Barbarian's Heavy Cleave.
class HeavyCleaveShockwaveNode extends Node3D:
	const LIFETIME: float = 0.55
	var _outer_ring: MeshInstance3D = null
	var _inner_disc: MeshInstance3D = null
	var _ember_sparks: CPUParticles3D = null
	var _flash_light: OmniLight3D = null
	var _elapsed: float = 0.0

	func setup_and_place(world_pos: Vector3, forward_dir: Vector3) -> void:
		global_position = world_pos
		var fwd: Vector3 = Vector3(forward_dir.x, 0.0, forward_dir.z)
		if fwd.length_squared() < 0.001:
			fwd = Vector3.FORWARD
		else:
			fwd = fwd.normalized()
		look_at(world_pos + fwd, Vector3.UP)
		_build_vfx()

	func _build_vfx() -> void:
		# 1. Expanding fiery orange-red ground shockwave torus
		_outer_ring = MeshInstance3D.new()
		_outer_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 0.52
		torus.outer_radius = 0.68
		torus.rings = 28
		torus.ring_segments = 8
		var rmat: StandardMaterial3D = StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		rmat.albedo_color = Color(1.6, 0.52, 0.14, 0.94)
		torus.material = rmat
		_outer_ring.mesh = torus
		_outer_ring.scale = Vector3(0.45, 0.25, 0.45)
		add_child(_outer_ring)

		# 2. Bright molten impact core flash disc
		_inner_disc = MeshInstance3D.new()
		_inner_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.62
		cyl.bottom_radius = 0.62
		cyl.height = 0.03
		cyl.radial_segments = 20
		var dmat: StandardMaterial3D = StandardMaterial3D.new()
		dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		dmat.albedo_color = Color(1.8, 1.05, 0.32, 0.88)
		cyl.material = dmat
		_inner_disc.mesh = cyl
		add_child(_inner_disc)

		# 3. Explosive orange-red ember & shock streaks spraying forward
		_ember_sparks = CPUParticles3D.new()
		_ember_sparks.emitting = false
		_ember_sparks.one_shot = true
		_ember_sparks.amount = 36
		_ember_sparks.lifetime = 0.38
		_ember_sparks.explosiveness = 0.95
		_ember_sparks.local_coords = false
		_ember_sparks.particle_flag_align_y = true
		_ember_sparks.direction = Vector3(0.0, 0.45, -1.0)
		_ember_sparks.spread = 95.0
		_ember_sparks.gravity = Vector3(0.0, -15.0, 0.0)
		_ember_sparks.initial_velocity_min = 6.5
		_ember_sparks.initial_velocity_max = 14.5
		_ember_sparks.damping_min = 10.0
		_ember_sparks.damping_max = 18.0
		_ember_sparks.scale_amount_min = 0.8
		_ember_sparks.scale_amount_max = 1.7

		var sc: Curve = Curve.new()
		sc.add_point(Vector2(0.0, 1.0))
		sc.add_point(Vector2(0.45, 0.82))
		sc.add_point(Vector2(1.0, 0.0))
		_ember_sparks.scale_amount_curve = sc

		var grad: Gradient = Gradient.new()
		grad.set_color(0, Color(1.8, 1.5, 0.75, 1.0))
		grad.add_point(0.28, Color(1.5, 0.55, 0.14, 0.96))
		grad.add_point(0.70, Color(1.1, 0.20, 0.06, 0.82))
		grad.set_color(1, Color(0.6, 0.08, 0.02, 0.0))
		_ember_sparks.color_ramp = grad

		var streak: BoxMesh = BoxMesh.new()
		streak.size = Vector3(0.048, 0.34, 0.048)
		var smat: StandardMaterial3D = StandardMaterial3D.new()
		smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		smat.vertex_color_use_as_albedo = true
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		smat.cull_mode = BaseMaterial3D.CULL_DISABLED
		streak.material = smat
		_ember_sparks.mesh = streak
		add_child(_ember_sparks)
		_ember_sparks.emitting = true

		# 4. Warm fiery OmniLight3D impact pop
		_flash_light = OmniLight3D.new()
		_flash_light.light_color = Color(1.0, 0.44, 0.14)
		_flash_light.light_energy = 4.6
		_flash_light.omni_range = 4.8
		_flash_light.position = Vector3(0.0, 0.55, 0.0)
		add_child(_flash_light)

	func _process(delta: float) -> void:
		_elapsed += delta
		var t: float = clampf(_elapsed / 0.28, 0.0, 1.0)
		var eased: float = 1.0 - pow(1.0 - t, 3.0)
		if _outer_ring != null:
			var s_xz: float = lerpf(0.45, 3.15, eased)
			_outer_ring.scale = Vector3(s_xz, 0.25, s_xz)
			var m1: StandardMaterial3D = _outer_ring.mesh.surface_get_material(0) as StandardMaterial3D
			if m1 != null:
				m1.albedo_color.a = (1.0 - eased) * 0.94
		if _inner_disc != null:
			var dt: float = clampf(_elapsed / 0.16, 0.0, 1.0)
			var ds: float = lerpf(0.65, 2.15, dt)
			_inner_disc.scale = Vector3(ds, 1.0, ds)
			var m2: StandardMaterial3D = _inner_disc.mesh.surface_get_material(0) as StandardMaterial3D
			if m2 != null:
				m2.albedo_color.a = (1.0 - dt) * 0.85
		if _flash_light != null:
			_flash_light.light_energy = lerpf(4.6, 0.0, t)
		if _elapsed >= LIFETIME:
			queue_free()


## Self-contained Soft Grey-Purple Smoke Bomb Cloud + 3.2m Mist Ring VFX for Rogue.
class SmokeBombCloudNode extends Node3D:
	const LIFETIME: float = 1.35
	var _bomb_visual: Node3D = null
	var _smoke_puffs: CPUParticles3D = null
	var _mist_ring: MeshInstance3D = null
	var _flash_sphere: MeshInstance3D = null
	var _violet_light: OmniLight3D = null
	var _elapsed: float = 0.0

	func setup_and_place(world_pos: Vector3, bomb_scene: PackedScene) -> void:
		global_position = world_pos + Vector3(0.0, 0.06, 0.0)
		_build_vfx(bomb_scene)

	func _build_vfx(bomb_scene: PackedScene) -> void:
		# 1. Brief KayKit smokebomb.gltf canister pop before vanishing into smoke
		if bomb_scene != null:
			_bomb_visual = bomb_scene.instantiate() as Node3D
			if _bomb_visual != null:
				_bomb_visual.position = Vector3(0.0, 0.25, 0.0)
				_bomb_visual.scale = Vector3.ONE * 1.25
				_bomb_visual.add_to_group("combat_vfx")
				add_child(_bomb_visual)

		# 2. Billowing soft grey-purple smoke puffs expanding across the AoE zone
		_smoke_puffs = CPUParticles3D.new()
		_smoke_puffs.emitting = false
		_smoke_puffs.one_shot = true
		_smoke_puffs.amount = 34
		_smoke_puffs.lifetime = 1.05
		_smoke_puffs.explosiveness = 0.92
		_smoke_puffs.local_coords = false
		_smoke_puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_smoke_puffs.emission_sphere_radius = 0.45
		_smoke_puffs.direction = Vector3(0.0, 0.55, 0.0)
		_smoke_puffs.spread = 105.0
		_smoke_puffs.gravity = Vector3(0.0, 1.15, 0.0)
		_smoke_puffs.initial_velocity_min = 2.0
		_smoke_puffs.initial_velocity_max = 5.4
		_smoke_puffs.damping_min = 3.6
		_smoke_puffs.damping_max = 6.2
		_smoke_puffs.scale_amount_min = 0.85
		_smoke_puffs.scale_amount_max = 1.75
		_smoke_puffs.position = Vector3(0.0, 0.30, 0.0)

		var puff_curve: Curve = Curve.new()
		puff_curve.add_point(Vector2(0.0, 0.35))
		puff_curve.add_point(Vector2(0.28, 1.0))
		puff_curve.add_point(Vector2(0.75, 1.25))
		puff_curve.add_point(Vector2(1.0, 0.65))
		_smoke_puffs.scale_amount_curve = puff_curve

		var puff_grad: Gradient = Gradient.new()
		puff_grad.set_color(0, Color(0.78, 0.64, 0.92, 0.78))
		puff_grad.add_point(0.30, Color(0.54, 0.45, 0.66, 0.64))
		puff_grad.add_point(0.68, Color(0.38, 0.35, 0.46, 0.38))
		puff_grad.set_color(1, Color(0.28, 0.27, 0.34, 0.0))
		_smoke_puffs.color_ramp = puff_grad

		var puff_sphere: SphereMesh = SphereMesh.new()
		puff_sphere.radius = 0.46
		puff_sphere.height = 0.82
		puff_sphere.radial_segments = 12
		puff_sphere.rings = 6
		var pmat: StandardMaterial3D = StandardMaterial3D.new()
		pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pmat.vertex_color_use_as_albedo = true
		pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pmat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		puff_sphere.material = pmat
		_smoke_puffs.mesh = puff_sphere
		add_child(_smoke_puffs)
		_smoke_puffs.emitting = true

		# 3. Ground 3.2m radius lavender-smoke boundary ring
		_mist_ring = MeshInstance3D.new()
		_mist_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 0.88
		torus.outer_radius = 1.0
		torus.rings = 32
		torus.ring_segments = 6
		var rmat: StandardMaterial3D = StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		rmat.albedo_color = Color(0.76, 0.54, 1.0, 0.72)
		torus.material = rmat
		_mist_ring.mesh = torus
		_mist_ring.scale = Vector3(0.35, 0.15, 0.35)
		add_child(_mist_ring)

		# 4. Initial soft purple pop sphere
		_flash_sphere = MeshInstance3D.new()
		_flash_sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fsphere: SphereMesh = SphereMesh.new()
		fsphere.radius = 0.45
		fsphere.height = 0.90
		var fmat: StandardMaterial3D = StandardMaterial3D.new()
		fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		fmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		fmat.albedo_color = Color(0.85, 0.62, 1.0, 0.75)
		fsphere.material = fmat
		_flash_sphere.mesh = fsphere
		_flash_sphere.position = Vector3(0.0, 0.35, 0.0)
		add_child(_flash_sphere)

		# 5. Soft violet shadow-flash light
		_violet_light = OmniLight3D.new()
		_violet_light.light_color = Color(0.76, 0.52, 1.0)
		_violet_light.light_energy = 3.2
		_violet_light.omni_range = 4.6
		_violet_light.position = Vector3(0.0, 0.65, 0.0)
		add_child(_violet_light)

	func _process(delta: float) -> void:
		_elapsed += delta
		if _bomb_visual != null:
			var bt: float = clampf(_elapsed / 0.14, 0.0, 1.0)
			_bomb_visual.rotate_y(delta * 14.0)
			_bomb_visual.scale = Vector3.ONE * lerpf(1.3, 0.01, bt)
			if bt >= 1.0:
				_bomb_visual.visible = false

		var rt: float = clampf(_elapsed / 0.42, 0.0, 1.0)
		var reased: float = 1.0 - pow(1.0 - rt, 3.0)
		if _mist_ring != null:
			var ring_s: float = lerpf(0.35, SMOKE_BOMB_RADIUS, reased)
			_mist_ring.scale = Vector3(ring_s, 0.15, ring_s)
			var m1: StandardMaterial3D = _mist_ring.mesh.surface_get_material(0) as StandardMaterial3D
			if m1 != null:
				m1.albedo_color.a = (1.0 - rt) * 0.72

		if _flash_sphere != null:
			var ft: float = clampf(_elapsed / 0.18, 0.0, 1.0)
			_flash_sphere.scale = Vector3.ONE * lerpf(0.6, 2.6, ft)
			var m2: StandardMaterial3D = _flash_sphere.mesh.surface_get_material(0) as StandardMaterial3D
			if m2 != null:
				m2.albedo_color.a = (1.0 - ft) * 0.75

		if _violet_light != null:
			var lt: float = clampf(_elapsed / 0.45, 0.0, 1.0)
			_violet_light.light_energy = lerpf(3.2, 0.0, lt)

		if _elapsed >= LIFETIME:
			queue_free()
