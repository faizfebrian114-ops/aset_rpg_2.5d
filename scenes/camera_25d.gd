class_name Camera25D
extends Camera3D
## 2.5D RPG Isometric/Diorama Follow Camera with subtle damped hit-shake (via h_offset / v_offset).

@export var target: Node3D
@export var camera_offset: Vector3 = Vector3(0.0, 8.8, 10.6)
@export var look_ahead_height: float = 0.85
@export var follow_smoothing: float = 8.5

var _shake_intensity: float = 0.0
var _shake_duration: float = 0.0
var _shake_timer: float = 0.0
var _shake_seed: float = 0.0


func _ready() -> void:
	fov = 42.0
	HitFeedback.register_camera(self)
	if target != null:
		global_position = target.global_position + camera_offset
		look_at(target.global_position + Vector3(0.0, look_ahead_height, 0.0), Vector3.UP)


func add_shake(intensity: float, duration: float = 0.14) -> void:
	_shake_intensity = maxf(_shake_intensity, intensity)
	_shake_duration = maxf(duration, 0.01)
	_shake_timer = _shake_duration
	_shake_seed = randf() * 100.0


## Raycasts from current mouse cursor onto a horizontal aim plane at `plane_y`.
## Returns {"hit": bool, "point": Vector3}.
func get_cursor_aim_point(plane_y: float) -> Dictionary:
	var vp := get_viewport()
	if vp == null:
		return {"hit": false, "point": Vector3.ZERO}
	var mouse_pos := vp.get_mouse_position()
	var ray_origin := project_ray_origin(mouse_pos)
	var ray_dir := project_ray_normal(mouse_pos)
	var aim_plane := Plane(Vector3.UP, plane_y)
	var hit_pt: Variant = aim_plane.intersects_ray(ray_origin, ray_dir)
	if hit_pt is Vector3:
		return {"hit": true, "point": hit_pt as Vector3}
	return {"hit": false, "point": Vector3.ZERO}


func _process(delta: float) -> void:
	if is_instance_valid(target):
		var desired_pos := target.global_position + camera_offset
		global_position = global_position.lerp(desired_pos, 1.0 - exp(-follow_smoothing * delta))
		var look_target := global_position - camera_offset + Vector3(0.0, look_ahead_height, 0.0)
		look_at(look_target, Vector3.UP)

	if _shake_timer > 0.0:
		_shake_timer = maxf(0.0, _shake_timer - delta)
		var norm := _shake_timer / _shake_duration
		var amp := _shake_intensity * norm * norm
		var t := Time.get_ticks_msec() * 0.055 + _shake_seed
		h_offset = sin(t * 1.7) * amp
		v_offset = cos(t * 2.3) * amp * 0.8
		if _shake_timer <= 0.0:
			_shake_intensity = 0.0
			h_offset = 0.0
			v_offset = 0.0
	else:
		h_offset = 0.0
		v_offset = 0.0
