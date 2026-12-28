class_name TacticalHUD
extends Control

signal action(index: int)
signal restart
signal swap

const GOLD: Color = Color("f5cd7f")
const INK: Color = Color("111523")
const MUTED: Color = Color("b7bdcc")
const BLUE: Color = Color("78dbff")
const RED: Color = Color("ff8973")
const BRASS: Color = Color("ab7840")
const PANEL: Color = Color("10181df2")
var _faces: Array[Texture2D] = []
var _mode: int
var _trail: Array[Vector3] = []
@onready var _camera: Camera3D = get_viewport().get_camera_3d()
var _titles: Array[String] = ["Move", "Attack", "", "", "End Turn"]
var _icons: Dictionary[String, Texture2D] = {}

var buttons: Array[Button] = []
var _swap: Button
var _reset: Button
var _order: Array[TacticalUnit] = []
var _active: TacticalUnit
var _inspected: TacticalUnit
var _round: int
var _hint: String
var _result: String
var _notes: Array[String] = []
var _font: Font = ThemeDB.fallback_font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1280, 720)
	for i: int in range(8):
		_faces.append(load("res://tactical/ui/portraits/face%d.png" % i) as Texture2D)
	for id: String in ["rogue", "melee", "shield_badge", "magic", "ranged", "barbarian", "ruby", "elder_staff", "elven_bow", "shadow_fang", "shield_spikes"]:
		_icons[id] = load("res://assets/ui/icon_" + id + ".svg") as Texture2D
	var positions: Array[int] = [302, 408, 762, 906, 1126]
	for i: int in range(positions.size()):
		var button: Button = _button("", Vector2(positions[i], 625), 60)
		button.flat = true
		button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
		button.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
		button.mouse_entered.connect(queue_redraw)
		button.mouse_exited.connect(queue_redraw)
		button.pressed.connect(action.emit.bind(i))
		buttons.append(button)
	_swap = _button("", Vector2(20, 659), 222)
	_swap.size.y = 42
	_swap.pressed.connect(swap.emit)
	_reset = _button("Restart   [R]", Vector2(520, 370), 240)
	_reset.pressed.connect(restart.emit)
	_reset.hide()
	_fit()
	get_viewport().size_changed.connect(_fit)


func set_preset(second: bool) -> void:
	_swap.text = "Restart A  /  Ranger" if second else "Restart B  /  Rogue"


func _fit() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	scale = viewport_size / size


func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(2)
	box.set_corner_radius_all(7)
	return box


func _button(title: String, at: Vector2, width: int) -> Button:
	var button: Button = Button.new()
	add_child(button)
	button.position = at
	button.size = Vector2(width, 60)
	button.text = title
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_stylebox_override("normal", _box(Color("222938"), Color("8b754d")))
	button.add_theme_stylebox_override("hover", _box(Color("49402d"), GOLD))
	button.add_theme_stylebox_override("pressed", _box(Color("72532c"), GOLD))
	button.add_theme_stylebox_override("disabled", _box(INK, Color("353747")))
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_color_override("font_disabled_color", MUTED)
	return button


func update_turn(order: Array[TacticalUnit], active: TacticalUnit, round_id: int, mode: int, locked: bool, result: String) -> void:
	_order = order
	_active = active
	_round = round_id
	_result = result
	_reset.visible = not result.is_empty()
	for i: int in range(buttons.size()):
		var button: Button = buttons[i]
		button.disabled = locked or (i == 0 and active.current_mp == 0) or (i in [1, 2, 3] and active.current_ap == 0)

	_mode = mode
	_trail.clear()
	_titles[2] = ""
	_titles[3] = ""
	for slot: int in range(2):
		var button: Button = buttons[slot + 2]
		button.tooltip_text = ""
		if slot < active.skills.size():
			var skill: TacticalSkill = active.skills[slot]
			var cd: int = skill.remaining(round_id)
			_titles[slot + 2] = skill.title
			button.tooltip_text = skill.description + "\n1 AP   /   Cooldown %d rounds" % skill.cooldown
			if cd > 0:
				_titles[slot + 2] = "CD  %d" % cd
				button.disabled = true
	queue_redraw()


func inspect(unit: TacticalUnit) -> void:
	_inspected = unit
	queue_redraw()


func hint(message: String) -> void:
	_hint = message
	queue_redraw()


func note(message: String) -> void:
	_notes.push_front(message)
	if _notes.size() > 5:
		_notes.pop_back()
	queue_redraw()


func _text(x: float, y: float, message: String, px: int, color: Color, width: float = -1) -> void:
	draw_string(_font, Vector2(x, y), message, HORIZONTAL_ALIGNMENT_LEFT, width, px, color)


func trail(points: Array[Vector3]) -> void:
	_trail = points
	queue_redraw()


func _center(x: float, y: float, title: String, px: int, color: Color, width: float) -> void:
	var at: Vector2 = Vector2(x - width / 2, y)
	draw_string_outline(_font, at, title, HORIZONTAL_ALIGNMENT_CENTER, width, px, 5, Color("080a10"))
	draw_string(_font, at, title, HORIZONTAL_ALIGNMENT_CENTER, width, px, color)


func _portrait(unit: TacticalUnit, at: Vector2, edge: float, selected: bool) -> void:
	var tone: Color = BLUE if unit.team == TacticalUnit.Team.PARTY else RED
	var rect: Rect2 = Rect2(at - Vector2.ONE * edge / 2, Vector2.ONE * edge)
	draw_rect(rect.grow(5), Color("0a1014"))
	draw_rect(rect.grow(3), GOLD if selected else tone.darkened(0.35))
	draw_texture_rect_region(_faces[unit.role], rect, Rect2(32, 0, 81, 81))
	draw_rect(Rect2(rect.position.x, rect.end.y - 5, edge, 5), INK)
	draw_rect(Rect2(rect.position.x, rect.end.y - 5, edge * unit.current_hp / unit.max_hp, 5), tone)
	if selected:
		draw_set_transform(at + Vector2(0, edge / 2 + 4), PI / 4)
		draw_rect(Rect2(-5, -5, 10, 10), GOLD)
		draw_set_transform(Vector2.ZERO)


func _hourglass(at: Vector2) -> void:
	for side: int in [-1, 1]:
		var edge: Vector2 = at + Vector2(0, 16 * side)
		var dx: Vector2 = Vector2(12, 0)
		draw_line(edge - dx, edge + dx, GOLD, 3, true)
		draw_polyline(PackedVector2Array([edge - dx, at, edge + dx]), Color("d8f5ef"), 2, true)
	draw_colored_polygon(PackedVector2Array([at, at + Vector2(-8, -10), at + Vector2(8, -10)]), GOLD)
	draw_colored_polygon(PackedVector2Array([at + Vector2(0, 8), at + Vector2(-9, 14), at + Vector2(9, 14)]), GOLD)


func _actions() -> void:
	var ids: Array[String] = ["rogue", "melee", "shield_badge", "magic", "hourglass"]
	match _active.role:
		TacticalUnit.Role.RANGER:
			ids[1] = "ranged"
			ids[2] = "elven_bow"
			ids[3] = "ruby"
		TacticalUnit.Role.MAGE:
			ids[1] = "elder_staff"
			ids[2] = "ruby"
		TacticalUnit.Role.BARBARIAN:
			ids[2] = "barbarian"
		TacticalUnit.Role.ROGUE:
			ids[2] = "shadow_fang"
		TacticalUnit.Role.KNIGHT:
			ids[3] = "shield_spikes"
	draw_style_box(_box(PANEL, BRASS), Rect2(270, 640, 754, 75))
	draw_line(Vector2(273, 645), Vector2(1021, 645), GOLD, 1)
	for x: int in [272, 1022]:
		draw_set_transform(Vector2(x, 677), PI / 4)
		draw_rect(Rect2(-10, -10, 20, 20), BRASS)
		draw_rect(Rect2(-7, -7, 14, 14), INK)
		draw_rect(Rect2(-4, -4, 8, 8), GOLD)
		draw_set_transform(Vector2.ZERO)
	for i: int in range(buttons.size()):
		var button: Button = buttons[i]
		var at: Vector2 = button.position + Vector2(30, 30)
		var lit: bool = not button.disabled and (i == _mode or button.is_hovered())
		var tone: Color = GOLD if lit else BRASS
		draw_circle(at, 31, INK)
		draw_circle(at, 29, tone)
		draw_circle(at, 26, Color("184b52") if lit else Color("172129"))
		if ids[i] == "hourglass":
			_hourglass(at)
		else:
			draw_texture_rect(_icons[ids[i]], Rect2(at - Vector2.ONE * 21, Vector2.ONE * 42), false)
		if button.disabled:
			draw_circle(at, 26, Color("080b10a0"))
		if i < 4:
			draw_circle(at + Vector2(-24, -19), 13, INK)
			_center(at.x - 24, at.y - 13, str(i + 1), 16, GOLD, 30)
		_center(at.x, 707, _titles[i] if i < 4 else "Space · End", 16, GOLD if lit else Color.WHITE, 154)
	_portrait(_active, Vector2(548, 664), 78, true)
	_center(672, 658, _active.unit_name, 19, GOLD, 163)
	_center(672, 681, "HP %d / %d" % [_active.current_hp, _active.max_hp], 17, Color.WHITE, 150)
	_center(672, 704, "AP %d   MP %d" % [_active.current_ap, _active.current_mp], 17, BLUE, 148)


func _draw() -> void:
	if _active == null:
		return
	for i: int in range(1, _trail.size()):
		draw_dashed_line(_camera.unproject_position(_trail[i - 1]) / scale, _camera.unproject_position(_trail[i]) / scale, Color("fff1ad"), 3, 8, true)
	if not _trail.is_empty():
		var target: Vector2 = _camera.unproject_position(_trail[-1]) / scale
		draw_arc(target, 12, 0, TAU, 24, GOLD, 2, true)
		draw_circle(target, 4, Color.WHITE)
	var start: float = 640 - 31 * (_order.size() - 1)
	for i: int in range(_order.size()):
		var unit: TacticalUnit = _order[i]
		_portrait(unit, Vector2(start + 62 * i, 35), 54 if unit == _active else 46, unit == _active)
		if unit == _inspected and unit != _active:
			draw_rect(Rect2(start + 62 * i - 28, 7, 56, 56), GOLD, false, 3)
	_center(start - 106, 42, "ROUND  %02d" % _round, 20, GOLD, 147)
	_center(1142, 41, "Spikes up   −22 HP" if _round % 2 == 0 else "Spikes armed", 17, RED if _round % 2 == 0 else GOLD, 245)
	var details: TacticalUnit = _inspected if _inspected != null else _active
	if details != _active or not details.effects.is_empty():
		draw_style_box(_box(PANEL, BRASS), Rect2(20, 80, 230, 87 + 24 * details.effects.size()))
		_text(34, 107, details.unit_name, 19, GOLD)
		_text(34, 132, "HP %d / %d" % [details.current_hp, details.max_hp], 17, Color.WHITE)
		_text(34, 155, "DMG %d    Range %d" % [details.base_damage, details.attack_range], 16, MUTED)
		var y: int = 180
		for effect: TacticalStatus in details.effects.values():
			_text(34, y, "◆  " + effect.label(_round), 17, GOLD)
			y += 24
	for i: int in range(mini(3, _notes.size())):
		_center(164, 633 - i * 23, _notes[i], 16, Color.WHITE if i == 0 else MUTED, 316)
	_center(640, 608, _hint, 17, GOLD, 715)
	_actions()
	if not _result.is_empty():
		draw_rect(Rect2(0, 0, 1280, 720), Color("080a13b0"))
		draw_style_box(_box(INK, GOLD), Rect2(413, 246, 454, 220))
		draw_string(_font, Vector2(413, 328), _result, HORIZONTAL_ALIGNMENT_CENTER, 454, 48, GOLD)
