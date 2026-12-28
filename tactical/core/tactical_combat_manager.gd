extends Node3D

enum Mode { MOVE, ATTACK, SKILL }

@onready var grid: TacticalGrid = $Grid
@onready var hud: TacticalHUD = $Interface/HUD
@onready var camera: Camera3D = $Camera3D

var order: Array[TacticalUnit] = []
var active: TacticalUnit
var mode: Mode = Mode.MOVE
var round_id: int = 1
var busy: bool = false
var result: String = ""
var _options: Array[Vector2i] = []
var _routes: Dictionary = {}
var _hover: Vector2i = TacticalGrid.OUTSIDE
var _pan: Vector2 = Vector2.ZERO
var _home: Vector3


func _ready() -> void:
	_home = camera.position
	_spawn(TacticalUnit.Role.KNIGHT, "Knight", Vector2i(5, 8), 160, 4, 10, 1, 34)
	_spawn(TacticalUnit.Role.RANGER, "Ranger", Vector2i(2, 8), 110, 6, 16, 5, 27)
	_spawn(TacticalUnit.Role.WARRIOR, "Warrior I", Vector2i(2, 2), 90, 4, 9, 1, 16)
	_spawn(TacticalUnit.Role.WARRIOR, "Warrior II", Vector2i(7, 2), 90, 4, 8, 1, 16)
	_spawn(TacticalUnit.Role.ROGUE, "Rogue", Vector2i(4, 1), 65, 4, 13, 5, 14)
	order.sort_custom(func(a: TacticalUnit, b: TacticalUnit) -> bool: return a.initiative > b.initiative)
	hud.action.connect(choose)
	hud.restart.connect(_restart)
	AudioManager.play_bgm(&"dungeon")
	hud.note("Ranger opens the battle")
	_begin(order[0])


func _spawn(role: TacticalUnit.Role, title: String, at: Vector2i, hp: int, mp: int, speed: int, reach: int, damage: int) -> void:
	var unit: TacticalUnit = TacticalUnit.new()
	add_child(unit)
	unit.position = grid.grid_to_world(at)
	unit.setup(role, title, at, hp, mp, speed, reach, damage)
	grid.place(at, unit)
	order.append(unit)


func _begin(unit: TacticalUnit) -> void:
	active = unit
	active.current_ap = active.max_ap
	active.current_mp = active.move_range
	mode = Mode.MOVE
	busy = active.team == TacticalUnit.Team.SKELETON
	_refresh()
	if busy:
		await _enemy_turn()
		if result.is_empty():
			_advance()


func _advance() -> void:
	var index: int = (order.find(active) + 1) % order.size()
	if index == 0:
		round_id += 1
		hud.note("Round %d begins" % round_id)
	_begin(order[index])


func _restart() -> void:
	if get_tree().reload_current_scene() != OK:
		push_error("Cannot restart tactical arena")


func _process(delta: float) -> void:
	var direction: Vector2 = Vector2(
		int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)),
		int(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - int(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP))
	)
	_pan = (_pan + direction * delta * 5.0).clamp(Vector2(-1.1, -0.45), Vector2(1.1, 0.45))
	camera.position = _home + Vector3(_pan.x, 0, _pan.y)
	if not busy and result.is_empty():
		var cell: Vector2i = _pick(get_viewport().get_mouse_position())
		if cell != _hover:
			_hover = cell
			_preview()


func _pick(screen: Vector2) -> Vector2i:
	var point: Variant = Plane(Vector3.UP).intersects_ray(camera.project_ray_origin(screen), camera.project_ray_normal(screen))
	if point is Vector3:
		var cell: Vector2i = grid.world_to_grid(point as Vector3)
		if grid.contains(cell):
			return cell
	return TacticalGrid.OUTSIDE


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R: _restart()
			KEY_1: choose(Mode.MOVE)
			KEY_2: choose(Mode.ATTACK)
			KEY_3: choose(Mode.SKILL)
			KEY_SPACE: choose(3)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		act(_pick(event.position))


func choose(index: int) -> void:
	if busy or not result.is_empty():
		return
	if index == 3:
		_advance()
		return
	if (index == Mode.MOVE and active.current_mp == 0) or (index != Mode.MOVE and active.current_ap == 0):
		return
	mode = index as Mode
	_refresh()


func _unit(cell: Vector2i) -> TacticalUnit:
	return grid.occupants.get(cell) as TacticalUnit


func _piercing() -> bool:
	return mode == Mode.SKILL and active.role == TacticalUnit.Role.RANGER


func _refresh() -> void:
	_options.clear()
	_routes.clear()
	hud.update_turn(order, active, round_id, mode, busy or not result.is_empty(), result)
	if busy or not result.is_empty():
		hud.inspect(null)
		grid.highlight(_options, false, active.cell, TacticalGrid.OUTSIDE)
		hud.hint("Resolving action..." if active.team == TacticalUnit.Team.PARTY else "Enemy turn")
		return
	for cell: Vector2i in grid.cells:
		var distance: int = grid.distance(active.cell, cell)
		if distance == 0:
			continue
		if mode == Mode.MOVE and distance <= active.current_mp:
			var path: Array[Vector2i] = grid.route(active.cell, cell)
			if not path.is_empty() and path.size() <= active.current_mp:
				_routes[cell] = path
				_options.append(cell)
		elif mode != Mode.MOVE and distance <= active.attack_range and active.current_ap > 0:
			if _piercing():
				if cell.x == active.cell.x or cell.y == active.cell.y:
					_options.append(cell)
			else:
				var target: TacticalUnit = _unit(cell)
				if target != null and target.team != active.team:
					_options.append(cell)
	_preview()


func _preview() -> void:
	grid.highlight(_options, mode != Mode.MOVE, active.cell, _hover)
	var message: String = "Move   /   Choose a blue tile"
	if mode == Mode.MOVE:
		if _routes.has(_hover):
			var path: Array[Vector2i] = _routes[_hover]
			grid.trace(path, false, _hover)
			message = "Move   /   %d MP" % path.size()
	elif _piercing():
		message = "Piercing Arrow   /   Choose a straight line up to 5 tiles"
		if _hover in _options:
			var line: Array[Vector2i] = []
			for step: int in range(1, active.attack_range + 1):
				line.append(active.cell + (_hover - active.cell).sign() * step)
			grid.trace(line, true, _hover)
			message = "Piercing Arrow   /   %d targets in line" % _targets(_hover).size()
	else:
		message = "Shield Bash   /   Push 1 tile" if mode == Mode.SKILL else "Attack   /   Range %d" % active.attack_range
		if _hover in _options:
			var target: TacticalUnit = _unit(_hover)
			message += "     %s   −%d HP%s" % [target.unit_name, _damage(target), _modifier(target)]
		elif _options.is_empty():
			message += "   /   No enemy in reach"
	if _options.is_empty() and mode == Mode.MOVE:
		message = "No movement left   /   End turn with Space"
	hud.inspect(_unit(_hover))
	hud.hint(message)


func _targets(cell: Vector2i) -> Array[TacticalUnit]:
	var targets: Array[TacticalUnit] = []
	if _piercing():
		var direction: Vector2i = (cell - active.cell).sign()
		for i: int in range(1, active.attack_range + 1):
			var target: TacticalUnit = _unit(active.cell + direction * i)
			if target != null and target.team != active.team:
				targets.append(target)
	else:
		var target: TacticalUnit = _unit(cell)
		if target != null and target.team != active.team:
			targets.append(target)
	return targets


func _behind(target: TacticalUnit) -> bool:
	return active.attack_range == 1 and Vector2(active.cell - target.cell).dot(Vector2(target.facing)) < 0.0


func _covered(target: TacticalUnit) -> bool:
	return active.attack_range > 1 and grid.has_cover(active.cell, target.cell)


func _modifier(target: TacticalUnit) -> String:
	if _behind(target):
		return "  Backstab"
	return "  Cover" if _covered(target) else ""


func _damage(target: TacticalUnit) -> int:
	var base: int = active.base_damage
	if mode == Mode.SKILL:
		base = 23 if _piercing() else 25
	var multiplier: float = 1.3 if _behind(target) else (0.6 if _covered(target) else 1.0)
	return roundi(base * multiplier)


func act(cell: Vector2i) -> void:
	if busy or not result.is_empty() or cell not in _options:
		return
	if mode == Mode.MOVE:
		var path: Array[Vector2i] = _routes[cell]
		busy = true
		_refresh()
		await _walk(path)
	else:
		var targets: Array[TacticalUnit] = _targets(cell)
		if targets.is_empty():
			hud.hint("No target in this direction")
			return
		busy = true
		_refresh()
		await _attack(targets)
	if not result.is_empty():
		return
	if active.current_ap == 0 and active.current_mp == 0:
		_advance()
		return
	busy = false
	mode = Mode.ATTACK if active.current_ap > 0 else Mode.MOVE
	_refresh()


func _walk(path: Array[Vector2i]) -> void:
	active.current_mp -= path.size()
	await active.travel(path, grid)


func _attack(targets: Array[TacticalUnit]) -> void:
	active.current_ap -= 1
	active.strike(targets[0].cell)
	AudioManager.play_sfx(&"arrow_shot" if active.attack_range > 1 else &"heavy_slash")
	if active.attack_range > 1:
		await _shot(targets.back() as TacticalUnit)
	else:
		await get_tree().create_timer(0.11).timeout
	for target: TacticalUnit in targets:
		var damage: int = _damage(target)
		hud.note("%s   −%d%s" % [target.unit_name, damage, _modifier(target)])
		target.hurt(damage, _behind(target))
		if target.current_hp == 0:
			grid.place(target.cell, null)
			order.erase(target)
		elif mode == Mode.SKILL and active.role == TacticalUnit.Role.KNIGHT:
			var destination: Vector2i = target.cell + active.facing
			if grid.free_cell(destination):
				await target.travel([destination], grid, true)
	AudioManager.play_sfx(&"hit_impact")
	if _nearest() == null:
		result = "Victory" if active.team == TacticalUnit.Team.PARTY else "Defeat"
		_refresh()
		if result == "Victory":
			AudioManager.play_sfx(&"victory_fanfare")
		return
	_refresh()
	await get_tree().create_timer(0.24).timeout


func _shot(last: TacticalUnit) -> void:
	var bolt: MeshInstance3D = MeshInstance3D.new()
	var shaft: BoxMesh = BoxMesh.new()
	shaft.size = Vector3(0.08, 0.08, 0.95)
	bolt.mesh = shaft
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffdc81")
	bolt.material_override = mat
	add_child(bolt)
	bolt.position = active.position + Vector3.UP
	var end: Vector3 = last.position + Vector3.UP
	bolt.look_at(end)
	var flight: Tween = create_tween()
	flight.tween_property(bolt, "position", end, bolt.position.distance_to(end) / 24.0)
	await flight.finished
	bolt.queue_free()


func _nearest() -> TacticalUnit:
	var nearest: TacticalUnit = null
	for candidate: TacticalUnit in order:
		if candidate.team == active.team:
			continue
		if nearest == null or grid.distance(candidate.cell, active.cell) < grid.distance(nearest.cell, active.cell):
			nearest = candidate
	return nearest


func _approach(target: TacticalUnit) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	for cell: Vector2i in grid.cells:
		if grid.distance(cell, target.cell) > active.attack_range or not grid.free_cell(cell):
			continue
		var route: Array[Vector2i] = grid.route(active.cell, cell)
		if not route.is_empty() and (best.is_empty() or route.size() < best.size()):
			best = route
	return best.slice(0, active.current_mp)


func _enemy_turn() -> void:
	await get_tree().create_timer(0.48).timeout
	mode = Mode.ATTACK
	while active.current_ap > 0 and result.is_empty():
		var target: TacticalUnit = _nearest()
		if target == null:
			break
		if grid.distance(active.cell, target.cell) > active.attack_range:
			var path: Array[Vector2i] = _approach(target)
			if path.is_empty():
				break
			await _walk(path)
			continue
		await _attack([target])
