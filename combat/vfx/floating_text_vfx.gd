class_name FloatingTextVFX
extends Node3D
## Self-contained 3D Floating Damage & Combat Callout Text rendered with Label3D.
## Features billboard + no_depth_test + fixed_size + render_priority=10 + thick outline,
## randomized horizontal spawn jitter, sharp TRANS_BACK scale punch, parabolic rise arc,
## and smooth fade-out via Godot Tween before queue_free().

var _label: Label3D
var _start_pos: Vector3 = Vector3.ZERO
var _drift_xz: Vector3 = Vector3.ZERO
var _rise_velocity: float = 2.6
var _gravity: float = 4.2
var _duration: float = 0.72
var _is_callout_float: bool = false


func setup(config: Dictionary) -> void:
	add_to_group("combat_vfx")

	var text_str := String(config.get("text", ""))
	var base_pos := config.get("world_pos", Vector3.ZERO) as Vector3
	var font_color := config.get("color", Color.WHITE) as Color
	var outline_color := config.get("outline_color", Color(0.05, 0.04, 0.06, 1.0)) as Color
	var font_size := int(config.get("font_size", 34))
	var outline_size := int(config.get("outline_size", 11))
	var peak_scale := float(config.get("peak_scale", 1.15))
	var jitter_x := float(config.get("jitter_x", 0.30))
	var jitter_z := float(config.get("jitter_z", 0.16))
	var jitter_y := float(config.get("jitter_y", 0.12))

	_duration = float(config.get("duration", 0.72))
	_rise_velocity = float(config.get("rise_velocity", 2.7))
	_gravity = float(config.get("gravity", 4.6))
	_is_callout_float = bool(config.get("is_callout", false))

	# Small randomized horizontal scatter so rapid hits don't stack directly on top of each other
	var offset := Vector3(
		randf_range(-jitter_x, jitter_x),
		randf_range(0.0, jitter_y),
		randf_range(-jitter_z, jitter_z)
	)
	_start_pos = base_pos + offset
	global_position = _start_pos

	# Subtle horizontal arc drift outward in screen/world XZ
	if _is_callout_float:
		_drift_xz = Vector3(randf_range(-0.14, 0.14), 0.0, randf_range(-0.08, 0.08))
	else:
		var side_sign := -1.0 if offset.x < 0.0 else 1.0
		_drift_xz = Vector3(side_sign * randf_range(0.28, 0.56), 0.0, randf_range(-0.18, 0.18))

	_label = Label3D.new()
	_label.text = text_str
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.fixed_size = true
	_label.shaded = false
	_label.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	_label.pixel_size = 0.00135
	_label.font_size = font_size
	_label.outline_size = outline_size
	_label.render_priority = 10
	_label.outline_render_priority = 9
	_label.modulate = font_color
	_label.outline_modulate = outline_color
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.scale = Vector3.ONE * 0.16
	add_child(_label)

	_play_tween_animation(peak_scale)


func _play_tween_animation(peak_scale: float) -> void:
	var pop_dur := 0.15
	var settle_dur := 0.14
	var fade_delay := _duration * 0.62
	var fade_dur := maxf(0.12, _duration - fade_delay)

	var tw := create_tween()
	tw.set_parallel(true)

	# 1. Sharp scale punch at spawn (TRANS_BACK + EASE_OUT), then settle cleanly to 1.0
	tw.tween_property(_label, "scale", Vector3.ONE * peak_scale, pop_dur).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_label, "scale", Vector3.ONE, settle_dur).set_delay(pop_dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	# 2. Arcing upward motion with slight gravity / deceleration
	tw.tween_method(_update_arc_position, 0.0, 1.0, _duration)

	# 3. Smooth fade-out at the end for both text fill and outline
	tw.tween_property(_label, "modulate:a", 0.0, fade_dur).set_delay(fade_delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(_label, "outline_modulate:a", 0.0, fade_dur).set_delay(fade_delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	tw.chain().tween_callback(queue_free)


func _update_arc_position(norm_t: float) -> void:
	var elapsed := norm_t * _duration
	var y_offset: float
	if _is_callout_float:
		# Decelerating crisp upward rise (no downward droop) for PARRY / DEFLECT / BLOCKED / STAGGERED
		var eased_up := 1.0 - pow(1.0 - norm_t, 3.0)
		y_offset = _rise_velocity * 0.45 * eased_up
	else:
		# Parabolic ballistic rise with gentle gravity deceleration
		y_offset = _rise_velocity * elapsed - 0.5 * _gravity * elapsed * elapsed

	var drift_t := 1.0 - pow(1.0 - norm_t, 2.0)
	global_position = _start_pos + _drift_xz * drift_t + Vector3(0.0, y_offset, 0.0)
