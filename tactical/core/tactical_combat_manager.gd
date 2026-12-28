extends Node3D

enum Mode { MOVE, ATTACK, FIRST, SECOND }
const K = TacticalSkill.Kind
const E = TacticalStatus.Kind
static var preset_b: bool = false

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
var _routes: Dictionary[Vector2i, Array] = {}
var _hover: Vector2i = TacticalGrid.OUTSIDE
var _pan: Vector2 = Vector2.ZERO
var _home: Vector3


func _ready() -> void:
	_home = camera.position
	_spawn(TacticalUnit.Role.KNIGHT, "Knight", Vector2i(5, 8), 160, 4, 10, 1, 34)
	if preset_b:
		_spawn(TacticalUnit.Role.ROGUE, "Rogue", Vector2i(2, 8), 105, 7, 20, 1, 26)
	else:
		_spawn(TacticalUnit.Role.RANGER, "Ranger", Vector2i(2, 8), 110, 6, 16, 5, 27)
	_spawn(TacticalUnit.Role.BARBARIAN, "Barbarian", Vector2i(4, 8), 175, 5, 12, 1, 38)
	_spawn(TacticalUnit.Role.MAGE, "Mage", Vector2i(7, 8), 95, 5, 13, 5, 30)
	_spawn(TacticalUnit.Role.WARRIOR, "Warrior I", Vector2i(2, 2), 120, 4, 9, 1, 22)
	_spawn(TacticalUnit.Role.WARRIOR, "Warrior II", Vector2i(7, 2), 120, 4, 8, 1, 22)
	_spawn(TacticalUnit.Role.MARKSMAN, "Skel. Marksman I", Vector2i(1, 1), 80, 4, 15, 5, 17)
	_spawn(TacticalUnit.Role.MARKSMAN, "Skel. Marksman II", Vector2i(8, 1), 80, 4, 11, 5, 17)
	_spawn(TacticalUnit.Role.SKEL_MAGE, "Skeleton Mage", Vector2i(4, 1), 85, 4, 14, 5, 22)
	order.sort_custom(func(a: TacticalUnit, b: TacticalUnit) -> bool: return a.initiative > b.initiative)
	hud.action.connect(choose)
	hud.restart.connect(_restart)
	AudioManager.play_bgm(&"dungeon")
	hud.swap.connect(_swap)
	hud.set_preset(preset_b)
	hud.note(order[0].unit_name + " opens the battle")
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
	active.start_turn()
	_spike(unit)
	if _ended():
		return
	if unit.current_hp == 0:
		_advance()
		return
	mode = Mode.MOVE
	busy = active.team == TacticalUnit.Team.SKELETON
	_refresh()
	if busy:
		await _enemy_turn()
		if result.is_empty():
			_advance()


func _advance() -> void:
	active.finish_turn()
	# The active unit may have died during its own action.
	for unit: TacticalUnit in order:
		if unit.initiative < active.initiative:
			_begin(unit)
			return
	round_id += 1
	grid.set_round(round_id)
	for unit: TacticalUnit in order:
		unit.expire(round_id)
	hud.note("Round %d begins" % round_id)
	_begin(order[0])


func _swap() -> void:
	preset_b = not preset_b
	_restart()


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
	if direction != Vector2.ZERO:
		hud.queue_redraw()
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
			KEY_3: choose(Mode.FIRST)
			KEY_4: choose(Mode.SECOND)
			KEY_SPACE: choose(4)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		act(_pick(event.position))


func choose(index: int) -> void:
	if busy or not result.is_empty():
		return
	if index == 4:
		_advance()
		return
	if (index == Mode.MOVE and active.current_mp == 0) or (index != Mode.MOVE and active.current_ap == 0):
		return
	if index >= Mode.FIRST and active.skills[index - Mode.FIRST].remaining(round_id) > 0:
		return
	mode = index as Mode
	_refresh()


func _unit(cell: Vector2i) -> TacticalUnit:
	return grid.occupants.get(cell) as TacticalUnit


func _skill() -> TacticalSkill:
	return active.skills[mode - Mode.FIRST] if mode >= Mode.FIRST else null


func _valid(cell: Vector2i, distance: int) -> bool:
	var skill: TacticalSkill = _skill()
	var reach: int = active.attack_range if skill == null else skill.reach
	if distance > reach or active.current_ap == 0:
		return false
	if skill != null:
		match skill.aim:
			TacticalSkill.Aim.SELF:
				return distance == 0
			TacticalSkill.Aim.AXIS:
				return distance > 0 and (cell.x == active.cell.x or cell.y == active.cell.y)
			TacticalSkill.Aim.AREA:
				return true
	var target: TacticalUnit = _unit(cell)
	if target == null or target.team == active.team:
		return false
	return skill == null or skill.kind != K.STEP or grid.free_cell(cell - target.facing)


func _refresh() -> void:
	_options.clear()
	_routes.clear()
	hud.update_turn(order, active, round_id, mode, busy or not result.is_empty(), result)
	if busy or not result.is_empty():
		hud.inspect(null)
		grid.highlight(_options, false, active.cell, TacticalGrid.OUTSIDE)
		hud.hint(result if not result.is_empty() else "Resolving action..." if active.team == TacticalUnit.Team.PARTY else "Enemy turn")
		return
	for cell: Vector2i in grid.cells:
		var distance: int = grid.distance(active.cell, cell)
		if mode == Mode.MOVE and distance <= active.current_mp:
			var path: Array[Vector2i] = grid.route(active.cell, cell)
			if not path.is_empty() and path.size() <= active.current_mp:
				_routes[cell] = path
				_options.append(cell)
		elif mode != Mode.MOVE and _valid(cell, distance):
			_options.append(cell)
	_preview()


func _preview() -> void:
	var points: Array[Vector3] = []
	grid.highlight(_options, mode != Mode.MOVE, active.cell, _hover)
	var message: String = "Move   /   Choose a blue tile"
	if mode == Mode.MOVE:
		if _routes.has(_hover):
			var path: Array[Vector2i] = _routes[_hover]
			grid.trace(path, false, _hover)
			points.append(active.position)
			for tile: Vector2i in path:
				points.append(grid.grid_to_world(tile))
			message = "Move   /   %d MP" % path.size()
			var previous: Vector2i = active.cell
			var threats: int = 0
			for step: Vector2i in path:
				var count: int = _threats(previous).size()
				if count > 0:
					grid.warn(previous)
					threats += count
				if grid.spikes_up and step in grid.TRAPS:
					message += "   /   Spikes −22"
				previous = step
			if threats > 0:
				message += "   /   Opportunity attack ×%d!" % threats
		elif _options.is_empty():
			message = "No movement left   /   Space to end turn"
	elif mode == Mode.ATTACK:
		message = "Attack   /   Range %d" % active.attack_range
		if _hover in _options:
			var target: TacticalUnit = _unit(_hover)
			message += "   /   %s −%d HP" % [target.unit_name, _damage(active, target, active.base_damage)]
			if _behind(active, target):
				message += "   Backstab"
			elif active.attack_range > 1 and grid.smoky_line(active.cell, target.cell):
				message += "   Smoke"
			elif _cover(active, target):
				message += "   Cover"
	else:
		var skill: TacticalSkill = _skill()
		message = skill.description
		if _hover in _options:
			var area: Array[Vector2i] = skill.footprint(active.cell, _hover, grid)
			if skill.kind == K.FIREBALL:
				for tile: Vector2i in area:
					grid.warn(tile)
			elif skill.kind == K.STEP:
				grid.warn(_hover - _unit(_hover).facing)
			else:
				grid.trace(area, true, _hover)
	if mode != Mode.MOVE and _options.is_empty():
		message += "   /   No target"
	hud.trail(points)
	hud.inspect(_unit(_hover))
	hud.hint(message)


func _behind(source: TacticalUnit, target: TacticalUnit) -> bool:
	return source.effects.has(E.AMBUSH) or (source.attack_range == 1 and Vector2(source.cell - target.cell).dot(Vector2(target.facing)) < 0)


func _cover(source: TacticalUnit, target: TacticalUnit) -> bool:
	return (source.attack_range > 1 and not target.effects.has(E.MARKED)
			and grid.has_cover(source.cell, target.cell) and not grid.smoky_line(source.cell, target.cell))


func _damage(source: TacticalUnit, target: TacticalUnit, power: int) -> int:
	var factor: float = 1.3 if _behind(source, target) else 1.0
	var obscured: bool = source.attack_range > 1 and grid.smoky_line(source.cell, target.cell)
	if source.effects.has(E.BLINDED) or obscured:
		factor *= 0.65
	if source.effects.has(E.WAR_CRY) and not obscured:
		factor *= 1.25
	if target.effects.has(E.GUARDED):
		factor *= 0.6
	if target.effects.has(E.MARKED):
		factor *= 1.25
	elif _cover(source, target):
		factor *= 0.6
	return roundi(power * factor)


func _deal(target: TacticalUnit, amount: int, backstab: bool = false) -> void:
	hud.note("%s −%d%s" % [target.unit_name, amount, " Backstab" if backstab else ""])
	target.hurt(amount, backstab)
	if target.current_hp == 0:
		grid.place(target.cell, null)
		order.erase(target)


func _ended() -> bool:
	var heroes: bool = false
	var enemies: bool = false
	for unit: TacticalUnit in order:
		if unit.team == TacticalUnit.Team.PARTY:
			heroes = true
		else:
			enemies = true
	if heroes and enemies:
		return false
	result = "Victory!" if heroes else "Defeat"
	busy = true
	_refresh()
	if heroes:
		AudioManager.play_sfx(&"victory_fanfare")
	return true


func act(cell: Vector2i) -> void:
	if busy or not result.is_empty() or cell not in _options:
		return
	busy = true
	if mode == Mode.MOVE:
		var path: Array[Vector2i] = _routes[cell]
		_refresh()
		await _walk(path)
	else:
		_refresh()
		await _cast(cell)
	if _ended():
		return
	if active.current_hp == 0 or (active.current_ap == 0 and active.current_mp == 0):
		_advance()
		return
	busy = false
	mode = Mode.ATTACK if active.current_ap > 0 else Mode.MOVE
	_refresh()


func _threats(cell: Vector2i) -> Array[TacticalUnit]:
	var foes: Array[TacticalUnit] = []
	for foe: TacticalUnit in order:
		if foe.team != active.team and foe.attack_range == 1 and not foe.effects.has(E.FROZEN) and grid.distance(foe.cell, cell) == 1:
			foes.append(foe)
	return foes


func _spike(unit: TacticalUnit) -> void:
	if grid.spikes_up and unit.cell in grid.TRAPS:
		_deal(unit, 22)


func _smoke(unit: TacticalUnit) -> void:
	if grid.smoke.has(unit.cell):
		unit.apply(E.BLINDED, null, grid.smoke[unit.cell])
	else:
		unit.effects.erase(E.BLINDED)


func _walk(path: Array[Vector2i]) -> void:
	for step: Vector2i in path:
		for foe: TacticalUnit in _threats(active.cell):
			foe.strike(active.cell)
			hud.note("Opportunity attack!")
			await get_tree().create_timer(0.12).timeout
			_hit(foe, active, foe.base_damage)
			if active.current_hp == 0:
				return
		active.current_mp -= 1
		await active.travel([step], grid)
		_smoke(active)
		_spike(active)
		if active.current_hp == 0:
			return


func _hit(source: TacticalUnit, target: TacticalUnit, power: int) -> void:
	_deal(target, _damage(source, target, power), _behind(source, target))
	source.effects.erase(E.AMBUSH)


func _push(target: TacticalUnit, bash: bool) -> void:
	var next: Vector2i = target.cell + active.facing
	if grid.free_cell(next):
		await target.travel([next], grid, true)
		_smoke(target)
		_spike(target)
	elif bash and (not grid.contains(next) or next in grid.PILLARS):
		_deal(target, 15)


func _cast(cell: Vector2i) -> void:
	var skill: TacticalSkill = _skill()
	var kind: TacticalSkill.Kind = K.BASIC
	var power: int = active.base_damage
	var area: Array[Vector2i] = [cell]
	if skill != null:
		kind = skill.kind
		power = skill.damage
		area = skill.footprint(active.cell, cell, grid)
		skill.ready_round = round_id + skill.cooldown
		hud.note(skill.title)
	active.current_ap -= 1
	active.strike(cell)
	AudioManager.play_sfx(&"arrow_shot" if active.attack_range > 1 else &"heavy_slash")
	if active.attack_range > 1 and active.cell != cell:
		await _shot(area[-1] if kind == K.PIERCE else cell)
	else:
		await get_tree().create_timer(0.11).timeout
	if kind == K.GUARD:
		active.apply(E.GUARDED, active)
	for tile: Vector2i in area:
		if kind == K.SMOKE:
			grid.add_smoke(tile, round_id + 2)
		var target: TacticalUnit = _unit(tile)
		if target == null:
			continue
		var ally: bool = target.team == active.team
		match kind:
			K.SMOKE:
				_smoke(target)
			K.GUARD:
				if not ally:
					target.apply(E.TAUNTED, active)
			K.CRY:
				if ally:
					target.apply(E.WAR_CRY, active, round_id + 2)
			K.MARK:
				target.apply(E.MARKED, active, round_id + 2)
			K.STEP:
				grid.place(active.cell, null)
				active.cell = tile - target.facing
				active.position = grid.grid_to_world(active.cell)
				grid.place(active.cell, active)
				active.face(target.facing)
				active.apply(E.AMBUSH, active)
				_smoke(active)
				_spike(active)
			_:
				if ally and kind != K.FIREBALL:
					continue
				_hit(active, target, power)
				if target.current_hp > 0:
					if kind == K.NOVA:
						target.apply(E.FROZEN, active)
					elif kind in [K.BASH, K.CLEAVE]:
						await _push(target, kind == K.BASH)
	AudioManager.play_sfx(&"hit_impact")
	await get_tree().create_timer(0.24).timeout


func _shot(last: Vector2i) -> void:
	var bolt: MeshInstance3D = MeshInstance3D.new()
	var shaft: BoxMesh = BoxMesh.new()
	shaft.size = Vector3(0.08, 0.08, 0.95)
	bolt.mesh = shaft
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("be82ff") if active.role == TacticalUnit.Role.SKEL_MAGE else Color("ffdc81")
	bolt.material_override = mat
	add_child(bolt)
	bolt.position = active.position + Vector3.UP
	var end: Vector3 = grid.grid_to_world(last) + Vector3.UP
	bolt.look_at(end)
	var flight: Tween = create_tween()
	flight.tween_property(bolt, "position", end, bolt.position.distance_to(end) / 24.0)
	await flight.finished
	bolt.queue_free()


func _nearest() -> TacticalUnit:
	if active.effects.has(E.TAUNTED):
		var caster: TacticalUnit = active.effects[E.TAUNTED].source as TacticalUnit
		if caster in order:
			return caster
	var nearest: TacticalUnit = null
	for candidate: TacticalUnit in order:
		if candidate.team == active.team:
			continue
		if nearest == null or grid.distance(candidate.cell, active.cell) < grid.distance(nearest.cell, active.cell):
			nearest = candidate
	return nearest


func _approach(target: TacticalUnit, safe: bool = true) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	for cell: Vector2i in grid.cells:
		if safe and grid.spikes_up and cell in grid.TRAPS:
			continue
		if grid.distance(cell, target.cell) > active.attack_range or not grid.free_cell(cell):
			continue
		var route: Array[Vector2i] = grid.route(active.cell, cell, safe)
		if not route.is_empty() and (best.is_empty() or route.size() < best.size()):
			best = route
	if best.is_empty() and safe and grid.spikes_up:
		return _approach(target, false)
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
			if _ended() or active.current_hp == 0:
				return
			continue
		await _cast(target.cell)
		if _ended():
			return
		_refresh()
