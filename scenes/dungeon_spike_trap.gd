class_name DungeonSpikeTrap
extends Node3D
## Reusable 3-Phase Dungeon Spike Trap (`res://scenes/dungeon_spike_trap.gd`)
## Strictly typed for Godot 4.8 (zero Variant `:=` inference).
## Cycle:
##  - IDLE      (2.00s): Spikes concealed below floor grate
##  - TELEGRAPH (0.65s): Spike tips peek out + pulsing red-orange warning glow on floor
##  - ACTIVE    (1.00s): Spikes thrust upward rapidly via Tween; deals damage + HitFeedback
##     * Player: 18-22 DMG + knockback, RESPECTS Dodge/Roll i-frames (`DODGE!` feedback, 0 DMG)
##     * Enemies: 24 DMG + knockback when lured across active spikes
##     * Companions: Immune so AI allies never get killed in trapped corridors

enum TrapPhase {
	IDLE = 0,
	TELEGRAPH = 1,
	ACTIVE = 2,
}

const SPIKE_TILE_SCENE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/floor_tile_big_spikes.gltf")
const GRATE_BASE_SCENE: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/floor_tile_big_grate.gltf")

const SPIKE_Y_HIDDEN: float = -2.02
const SPIKE_Y_TELEGRAPH: float = -1.70
const SPIKE_Y_ACTIVE: float = -0.12

@export var idle_duration: float = 2.0
@export var telegraph_duration: float = 0.65
@export var active_duration: float = 1.0
@export var phase_offset: float = 0.0
@export var min_player_damage: float = 18.0
@export var max_player_damage: float = 22.0
@export var enemy_damage: float = 24.0

var _phase: TrapPhase = TrapPhase.IDLE
var _phase_timer: float = 0.0
var _total_time: float = 0.0
var _retract_started: bool = false
var _damage_window_open: bool = false

var _tile_instance: Node3D = null
var _spikes_node: Node3D = null
var _warning_quad: MeshInstance3D = null
var _warning_mat: StandardMaterial3D = null
var _warning_light: OmniLight3D = null
var _spark_particles: CPUParticles3D = null
var _hazard_area: Area3D = null
var _spike_tween: Tween = null

var _hit_ids_this_cycle: Dictionary = {}
var _evaded_ids_this_cycle: Dictionary = {}
var _suppress_trap_sfx: bool = false


func _ready() -> void:
	add_to_group("dungeon_traps")
	_build_visuals_and_hitbox()
	reset_trap()


func _build_visuals_and_hitbox() -> void:
	# 1. Decorative dark grate base seated slightly beneath the spike plate
	var grate_inst: Node3D = GRATE_BASE_SCENE.instantiate() as Node3D
	grate_inst.name = "GrateBaseVisual"
	grate_inst.position = Vector3(0.0, -0.055, 0.0)
	add_child(grate_inst)

	# 2. Spike tile flush with Y = 0.0 walkable floor
	_tile_instance = SPIKE_TILE_SCENE.instantiate() as Node3D
	_tile_instance.name = "SpikeTileVisual"
	_tile_instance.position = Vector3(0.0, -0.04, 0.0)
	add_child(_tile_instance)

	_spikes_node = _find_node_by_name_recursive(_tile_instance, "spikes")
	if _spikes_node != null:
		_spikes_node.position.y = SPIKE_Y_HIDDEN

	# 3. Red-orange telegraph & active floor warning glow quad
	_warning_quad = MeshInstance3D.new()
	_warning_quad.name = "WarningFloorGlow"
	_warning_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var qmesh: QuadMesh = QuadMesh.new()
	qmesh.size = Vector2(2.30, 2.30)
	_warning_mat = StandardMaterial3D.new()
	_warning_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_warning_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_warning_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_warning_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_warning_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_warning_mat.albedo_color = Color(1.0, 0.28, 0.06, 0.0)
	qmesh.material = _warning_mat
	_warning_quad.mesh = qmesh
	_warning_quad.position = Vector3(0.0, 0.035, 0.0)
	_warning_quad.rotation_degrees.x = -90.0
	_warning_quad.visible = false
	_warning_quad.add_to_group("combat_vfx")
	add_child(_warning_quad)

	# 4. Non-shadow warning OmniLight3D (strictly shadow_enabled = false for performance)
	_warning_light = OmniLight3D.new()
	_warning_light.name = "TrapWarningLight"
	_warning_light.shadow_enabled = false
	_warning_light.light_color = Color(1.0, 0.34, 0.08)
	_warning_light.light_energy = 0.0
	_warning_light.omni_range = 4.2
	_warning_light.omni_attenuation = 1.6
	_warning_light.position = Vector3(0.0, 0.65, 0.0)
	add_child(_warning_light)

	# 5. Metallic / ember burst particles when spikes shoot upward
	_spark_particles = CPUParticles3D.new()
	_spark_particles.name = "SpikeThrustSparks"
	_spark_particles.emitting = false
	_spark_particles.one_shot = true
	_spark_particles.amount = 18
	_spark_particles.lifetime = 0.36
	_spark_particles.explosiveness = 0.94
	_spark_particles.local_coords = false
	_spark_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_spark_particles.emission_box_extents = Vector3(0.95, 0.08, 0.95)
	_spark_particles.direction = Vector3(0.0, 1.0, 0.0)
	_spark_particles.spread = 36.0
	_spark_particles.gravity = Vector3(0.0, -9.8, 0.0)
	_spark_particles.initial_velocity_min = 2.4
	_spark_particles.initial_velocity_max = 4.8
	_spark_particles.position = Vector3(0.0, 0.14, 0.0)
	_spark_particles.add_to_group("combat_vfx")

	var smesh: BoxMesh = BoxMesh.new()
	smesh.size = Vector3(0.06, 0.06, 0.06)
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.vertex_color_use_as_albedo = true
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	smesh.material = smat
	_spark_particles.mesh = smesh

	var grad: Gradient = Gradient.new()
	grad.set_color(0, Color(2.0, 1.25, 0.35, 1.0))
	grad.add_point(0.45, Color(1.5, 0.42, 0.12, 0.85))
	grad.set_color(1, Color(0.8, 0.15, 0.04, 0.0))
	_spark_particles.color_ramp = grad
	add_child(_spark_particles)

	# 6. Hazard Area3D covering the spike matrix
	_hazard_area = Area3D.new()
	_hazard_area.name = "SpikeHazardArea"
	_hazard_area.collision_layer = 0
	_hazard_area.collision_mask = 1
	_hazard_area.monitoring = true
	_hazard_area.monitorable = false
	add_child(_hazard_area)

	var col: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(2.15, 1.80, 2.15)
	col.shape = box
	col.position = Vector3(0.0, 0.90, 0.0)
	_hazard_area.add_child(col)


func _find_node_by_name_recursive(root: Node, target_name: String) -> Node3D:
	if root == null:
		return null
	if root.name == target_name and root is Node3D:
		return root as Node3D
	for child: Node in root.get_children():
		var found: Node3D = _find_node_by_name_recursive(child, target_name)
		if found != null:
			return found
	return null


func reset_trap() -> void:
	_suppress_trap_sfx = true
	if _spike_tween != null and _spike_tween.is_valid():
		_spike_tween.kill()
	_spike_tween = null

	_hit_ids_this_cycle.clear()
	_evaded_ids_this_cycle.clear()
	_retract_started = false
	_damage_window_open = false
	_total_time = 0.0

	if _spikes_node != null:
		_spikes_node.position.y = SPIKE_Y_HIDDEN
	if _warning_quad != null:
		_warning_quad.visible = false
	if _warning_mat != null:
		_warning_mat.albedo_color.a = 0.0
	if _warning_light != null:
		_warning_light.light_energy = 0.0
	if _spark_particles != null:
		_spark_particles.emitting = false

	# Apply staggered phase_offset cleanly across the full cycle duration
	var total_cycle: float = maxf(0.1, idle_duration + telegraph_duration + active_duration)
	var offset_t: float = fposmod(phase_offset, total_cycle)
	if offset_t < idle_duration:
		_enter_phase(TrapPhase.IDLE)
		_phase_timer = maxf(0.05, idle_duration - offset_t)
	elif offset_t < idle_duration + telegraph_duration:
		_enter_phase(TrapPhase.TELEGRAPH)
		_phase_timer = maxf(0.05, (idle_duration + telegraph_duration) - offset_t)
	else:
		_enter_phase(TrapPhase.ACTIVE)
		_phase_timer = maxf(0.05, total_cycle - offset_t)
	_suppress_trap_sfx = false


func _physics_process(delta: float) -> void:
	_total_time += delta
	_phase_timer -= delta

	match _phase:
		TrapPhase.IDLE:
			if _phase_timer <= 0.0:
				_enter_phase(TrapPhase.TELEGRAPH)

		TrapPhase.TELEGRAPH:
			var pulse: float = 0.5 + 0.5 * sin(_total_time * 24.0)
			if _warning_quad != null and _warning_mat != null:
				_warning_quad.visible = true
				_warning_mat.albedo_color = Color(1.0, 0.30, 0.06, lerpf(0.24, 0.56, pulse))
			if _warning_light != null:
				_warning_light.light_energy = lerpf(1.10, 2.40, pulse)
			if _phase_timer <= 0.0:
				_enter_phase(TrapPhase.ACTIVE)

		TrapPhase.ACTIVE:
			if _damage_window_open:
				_evaluate_hazard_overlaps()
			if (not _retract_started) and _phase_timer <= 0.16:
				_retract_started = true
				_damage_window_open = false
				_tween_spikes_y(SPIKE_Y_HIDDEN, 0.15, Tween.TRANS_QUAD, Tween.EASE_IN)
				if _warning_light != null:
					_warning_light.light_energy = 0.45
			if _phase_timer <= 0.0:
				_enter_phase(TrapPhase.IDLE)


func _enter_phase(next_phase: TrapPhase) -> void:
	_phase = next_phase
	match next_phase:
		TrapPhase.IDLE:
			_phase_timer = idle_duration
			_retract_started = false
			_damage_window_open = false
			if _spikes_node != null:
				_tween_spikes_y(SPIKE_Y_HIDDEN, 0.12, Tween.TRANS_QUAD, Tween.EASE_OUT)
			if _warning_quad != null:
				_warning_quad.visible = false
			if _warning_mat != null:
				_warning_mat.albedo_color.a = 0.0
			if _warning_light != null:
				_warning_light.light_energy = 0.0

		TrapPhase.TELEGRAPH:
			_phase_timer = telegraph_duration
			_retract_started = false
			_damage_window_open = false
			_tween_spikes_y(SPIKE_Y_TELEGRAPH, 0.14, Tween.TRANS_QUAD, Tween.EASE_OUT)
			if _warning_quad != null:
				_warning_quad.visible = true
			if _warning_light != null:
				_warning_light.light_energy = 1.45
			_play_proximity_trap_sfx(&"spike_warn")

		TrapPhase.ACTIVE:
			_phase_timer = active_duration
			_retract_started = false
			_damage_window_open = true
			_hit_ids_this_cycle.clear()
			_evaded_ids_this_cycle.clear()
			_tween_spikes_y(SPIKE_Y_ACTIVE, 0.08, Tween.TRANS_BACK, Tween.EASE_OUT)
			if _warning_quad != null and _warning_mat != null:
				_warning_quad.visible = true
				_warning_mat.albedo_color = Color(1.0, 0.22, 0.05, 0.58)
			if _warning_light != null:
				_warning_light.light_energy = 2.80
				var ltw: Tween = create_tween()
				ltw.tween_property(_warning_light, "light_energy", 1.30, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			if _spark_particles != null:
				_spark_particles.restart()
				_spark_particles.emitting = true
			_play_proximity_trap_sfx(&"spike_trigger")


func _play_proximity_trap_sfx(sfx_id: StringName) -> void:
	if _suppress_trap_sfx or not is_inside_tree():
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		return
	var player_node: Node = tree.get_first_node_in_group("player")
	if player_node == null or not is_instance_valid(player_node) or not (player_node is Node3D):
		return
	var diff: Vector3 = (player_node as Node3D).global_position - global_position
	diff.y = 0.0
	var dist: float = diff.length()
	if dist > 16.5:
		return
	var atten_t: float = clampf((dist - 4.5) / 12.0, 0.0, 1.0)
	var vol_offset: float = lerpf(0.0, -11.0, atten_t)
	AudioManager.play_sfx(sfx_id, vol_offset)


func _tween_spikes_y(target_y: float, duration: float, trans_type: Tween.TransitionType, ease_type: Tween.EaseType) -> void:
	if _spikes_node == null:
		return
	if _spike_tween != null and _spike_tween.is_valid():
		_spike_tween.kill()
	_spike_tween = create_tween()
	_spike_tween.set_trans(trans_type)
	_spike_tween.set_ease(ease_type)
	_spike_tween.tween_property(_spikes_node, "position:y", target_y, duration)


func _evaluate_hazard_overlaps() -> void:
	if _hazard_area == null or not is_inside_tree():
		return
	var bodies: Array[Node3D] = _hazard_area.get_overlapping_bodies()
	for body: Node3D in bodies:
		if not is_instance_valid(body):
			continue
		if not body.is_in_group("damageable"):
			continue
		if body.has_method("is_dead") and bool(body.call("is_dead")):
			continue

		var bid: int = body.get_instance_id()
		if _hit_ids_this_cycle.has(bid):
			continue

		# Companions are immune so AI allies do not get trapped and killed inside corridors
		if body.is_in_group("companions"):
			_hit_ids_this_cycle[bid] = true
			continue

		var away: Vector3 = body.global_position - global_position
		away.y = 0.0
		var kb_dir: Vector3 = away.normalized() if away.length_squared() > 0.002 else Vector3.BACK

		if body.is_in_group("player"):
			if body.has_method("is_invulnerable") and bool(body.call("is_invulnerable")):
				if not _evaded_ids_this_cycle.has(bid):
					_hit_ids_this_cycle[bid] = true
					_evaded_ids_this_cycle[bid] = true
					HitFeedback.trigger_dodge_feedback(body, self)
				continue

			_hit_ids_this_cycle[bid] = true
			var player_dmg: float = roundf(randf_range(min_player_damage, max_player_damage))
			if body.has_method("take_damage"):
				body.call("take_damage", player_dmg, kb_dir * 4.2, self)
			HitFeedback.trigger_hit(
				body,
				body.global_position + Vector3(0.0, 0.85, 0.0),
				0.045,
				0.16,
				0.15,
				Color(1.0, 0.36, 0.14, 1.0)
			)
			HitFeedback.spawn_damage_number(
				player_dmg,
				body.global_position + Vector3(0.0, 1.25, 0.0),
				body,
				false
			)
		elif body.is_in_group("enemies"):
			_hit_ids_this_cycle[bid] = true
			if body.has_method("take_damage"):
				body.call("take_damage", enemy_damage, kb_dir * 4.6, self)
			HitFeedback.trigger_hit(
				body,
				body.global_position + Vector3(0.0, 0.90, 0.0),
				0.03,
				0.08,
				0.10,
				Color(1.0, 0.48, 0.18, 1.0)
			)
			HitFeedback.spawn_damage_number(
				enemy_damage,
				body.global_position + Vector3(0.0, 1.30, 0.0),
				body,
				false
			)
