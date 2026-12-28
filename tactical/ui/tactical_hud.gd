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
const ICONS: Array[Texture2D] = [
	preload("res://assets/ui/icon_melee.svg"), preload("res://assets/ui/icon_ranged.svg"),
	preload("res://assets/ui/icon_bone.svg"), preload("res://assets/ui/icon_rogue.svg")
]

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
	var names: Array[String] = ["Move", "Attack", "Skill 1", "Skill 2", "End Turn"]
	for i: int in range(names.size()):
		var button: Button = _button(names[i], Vector2(313 + i * 190, 637), 180)
		button.pressed.connect(action.emit.bind(i))
		buttons.append(button)
	_swap = _button("", Vector2(32, 480), 262)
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
		button.add_theme_stylebox_override("normal", _box(Color("524027"), GOLD) if i == mode else _box(Color("222938"), Color("8b754d")))
	buttons[0].text = "1   Move"
	buttons[1].text = "2   Attack"
	buttons[4].text = "Space  End Turn"
	for slot: int in range(2):
		var button: Button = buttons[slot + 2]
		button.text = "%d   —" % (3 + slot)
		button.tooltip_text = ""
		if slot < active.skills.size():
			var skill: TacticalSkill = active.skills[slot]
			var cd: int = skill.remaining(round_id)
			button.text = "%d  %s" % [3 + slot, skill.title]
			button.tooltip_text = skill.description + "\n1 AP   /   Cooldown %d rounds" % skill.cooldown
			if cd > 0:
				button.text += "\nCD %d" % cd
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


func _draw() -> void:
	if _active == null:
		return
	draw_rect(Rect2(0, 0, 1280, 72), INK)
	draw_line(Vector2(0, 72), Vector2(1280, 72), GOLD, 2)
	_text(14, 30, "ROUND  %02d" % _round, 19, GOLD)
	_text(14, 54, "INITIATIVE", 15, MUTED)
	for i: int in range(_order.size()):
		var unit: TacticalUnit = _order[i]
		var x: int = 130 + 127 * i
		var accent: Color = BLUE if unit.team == TacticalUnit.Team.PARTY else RED
		var current: bool = unit == _active
		draw_style_box(_box(Color("3d3225") if current else Color("1d2432"), GOLD if current else Color("323847")), Rect2(x, 9, 122, 54))
		var title: String = unit.unit_name.replace("Skel. ", "").replace("Skeleton ", "S. ")
		_text(x + 7, 32, title, 16, accent)
		_text(x + 7, 53, "INI %d  HP %d" % [unit.initiative, unit.current_hp], 14, MUTED)

	_text(32, 145, "THE VAULT", 28, GOLD)
	_text(32, 176, "Defeat all skeletons", 20, Color.WHITE)
	draw_line(Vector2(32, 204), Vector2(306, 204), Color("564631"), 1.5)
	_text(32, 239, "BATTLE LOG", 16, GOLD)
	for i: int in range(_notes.size()):
		_text(32, 273 + i * 32, _notes[i], 17, Color.WHITE if i == 0 else MUTED, 300)
	_text(972, 147, "FIELD GUIDE", 17, GOLD)
	_text(972, 184, "Move    /    1 MP per tile", 18, BLUE)
	_text(972, 216, "Attack or skill    /    1 AP", 18, RED)
	_text(972, 248, "Backstab    +30%", 18, MUTED)
	_text(972, 280, "Pillar cover    −40%", 18, MUTED)
	var details: TacticalUnit = _inspected if _inspected != null else _active
	var accent_color: Color = BLUE if details.team == TacticalUnit.Team.PARTY else RED
	draw_style_box(_box(INK, Color("524532")), Rect2(964, 330, 282, 202))
	_text(982, 362, details.unit_name, 21, accent_color)
	_text(982, 394, "HP  %d / %d" % [details.current_hp, details.max_hp], 18, Color.WHITE)
	_text(982, 422, "DMG  %d    Range  %d" % [details.base_damage, details.attack_range], 17, MUTED)
	var index: int = 0
	for effect: TacticalStatus in details.effects.values():
		var x: int = 980 + 127 * (index % 2)
		var y: int = 436 + 32 * floori(index / 2.0)
		draw_style_box(_box(Color("302c26"), Color("685236")), Rect2(x, y, 119, 28))
		_text(x + 9, y + 20, effect.label(_round), 16, GOLD)
		index += 1
	_text(972, 312, "Spikes up   −22 HP" if _round % 2 == 0 else "Spikes armed   /   next round", 17, RED if _round % 2 == 0 else GOLD)
	_text(972, 564, "WASD   /   Pan camera", 17, MUTED)
	_text(972, 588, "R   /   Restart battle", 17, MUTED)

	draw_rect(Rect2(0, 601, 1280, 119), INK)
	draw_line(Vector2(0, 601), Vector2(1280, 601), GOLD, 2)
	draw_texture_rect(ICONS[_icon(_active.role)], Rect2(24, 625, 70, 70), false)
	_text(105, 640, _active.unit_name, 24, GOLD)
	_text(105, 667, "HP  %d / %d" % [_active.current_hp, _active.max_hp], 19, Color.WHITE)
	_text(105, 695, "AP  %d / 2     MP  %d / %d" % [_active.current_ap, _active.current_mp, _active.move_range], 19, BLUE)
	_text(313, 625, _hint, 18, GOLD, 945)
	if not _result.is_empty():
		draw_rect(Rect2(0, 0, 1280, 720), Color("080a13b0"))
		draw_style_box(_box(INK, GOLD), Rect2(413, 246, 454, 220))
		draw_string(_font, Vector2(413, 328), _result, HORIZONTAL_ALIGNMENT_CENTER, 454, 48, GOLD)


func _icon(role: TacticalUnit.Role) -> int:
	match role:
		TacticalUnit.Role.KNIGHT, TacticalUnit.Role.BARBARIAN:
			return 0
		TacticalUnit.Role.RANGER, TacticalUnit.Role.MAGE:
			return 1
		TacticalUnit.Role.ROGUE:
			return 3
	return 2
