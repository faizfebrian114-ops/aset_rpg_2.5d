extends Node

const Arena = preload("res://tactical/core/tactical_combat_manager.gd")
const E = TacticalStatus.Kind
var battle: Arena
var grid: TacticalGrid
var failures: int = 0


func _ready() -> void:
	_run.call_deferred()


func _check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)
	else:
		print("PASS ", description)


func _place(unit: TacticalUnit, cell: Vector2i) -> void:
	grid.place(unit.cell, null)
	unit.cell = cell
	unit.position = grid.grid_to_world(cell)
	grid.place(cell, unit)


func _load_arena(swap: bool = false) -> void:
	if battle == null:
		get_tree().current_scene = null
		get_tree().change_scene_to_file("res://scenes/tactical_prototype.tscn")
	elif swap:
		battle.hud.swap.emit()
	else:
		battle.hud.restart.emit()
	await get_tree().scene_changed
	battle = get_tree().current_scene as Arena
	grid = battle.grid
	_check(battle.order.size() == 9 and battle.round_id == 1 and battle.result.is_empty(), "fresh 4v5 arena")


func _run() -> void:
	await _load_arena()
	var ranger: TacticalUnit = battle.active
	var warrior: TacticalUnit = battle._unit(Vector2i(2, 2))
	var other: TacticalUnit = battle._unit(Vector2i(7, 2))
	_place(warrior, Vector2i(2, 6))
	_place(other, Vector2i(2, 4))
	battle.choose(3)
	await battle.act(warrior.cell)
	battle.choose(2)
	await battle.act(other.cell)
	_check(warrior.current_hp == 91 and other.current_hp == 97, "mark + piercing line")
	_check(ranger.skills[0].remaining(2) == 1 and ranger.skills[0].remaining(3) == 0, "cooldown")
	_place(warrior, Vector2i(4, 4))
	_check(grid.has_cover(ranger.cell, warrior.cell) and battle._damage(ranger, warrior, 27) == 34, "marked ignores pillar")
	warrior.expire(3)
	_check(battle._damage(ranger, warrior, 27) == 16, "mark expiry restores cover")
	var tank: TacticalUnit = battle._unit(Vector2i(5, 8))
	_place(tank, Vector2i(3, 5))
	_place(warrior, Vector2i(3, 4))
	battle._begin(tank)
	battle.choose(2)
	await battle.act(warrior.cell)
	_check(warrior.current_hp == 51 and warrior.cell == Vector2i(3, 4), "bash pillar impact")
	battle.choose(2)
	_check(battle.mode == Arena.Mode.ATTACK and battle.hud.buttons[2].disabled, "cooldown blocks repeated cast")

	await _load_arena()
	var knight: TacticalUnit = battle._unit(Vector2i(5, 8))
	warrior = battle._unit(Vector2i(2, 2))
	_place(knight, Vector2i(2, 7))
	_place(warrior, Vector2i(2, 6))
	battle.round_id = 2
	grid.set_round(2)
	battle._begin(knight)
	battle.choose(2)
	await battle.act(warrior.cell)
	_check(warrior.current_hp == 73 and warrior.cell == Vector2i(2, 5), "bash into active spikes")
	battle.choose(3)
	await battle.act(knight.cell)
	_check(battle._damage(warrior, knight, 22) == 13, "guard")
	_place(battle.order[0], Vector2i(1, 5))
	battle.active = warrior
	_check(battle._nearest() == knight, "taunt beats closer target")
	warrior.apply(E.FROZEN, knight)
	await battle._begin(warrior)
	_check(warrior.current_hp == 51 and warrior.current_mp == 0 and not warrior.effects.has(E.FROZEN), "AI frozen + turn spike")
	while battle.busy:
		await get_tree().process_frame

	await _load_arena()
	var barb: TacticalUnit = battle._unit(Vector2i(4, 8))
	warrior = battle._unit(Vector2i(2, 2))
	other = battle._unit(Vector2i(7, 2))
	_place(warrior, Vector2i(4, 7))
	_place(other, Vector2i(5, 7))
	battle._begin(barb)
	battle.choose(3)
	await battle.act(barb.cell)
	battle.choose(2)
	await battle.act(warrior.cell)
	_check(warrior.current_hp == 70 and other.current_hp == 70 and warrior.cell.y == 6 and other.cell.y == 6, "cry + cleave")
	_check(battle.order[0].effects.has(E.WAR_CRY), "ally buff")
	var mage: TacticalUnit = battle._unit(Vector2i(7, 8))
	_place(mage, Vector2i(5, 7))
	mage.expire(3)
	battle._begin(mage)
	battle.choose(2)
	await battle.act(Vector2i(4, 7))
	_check(warrior.current_hp == 34 and barb.current_hp == 139 and mage.current_hp == 59, "fireball friendly fire")
	battle.choose(3)
	await battle.act(mage.cell)
	_check(warrior.effects.has(E.FROZEN) and other.effects.has(E.FROZEN) and battle._threats(mage.cell).is_empty(), "nova disables reactions")
	other.finish_turn()
	battle.choose(0)
	await battle.act(Vector2i(4, 7))
	_check(mage.current_hp == 37, "one opportunity attack")

	await _load_arena()
	ranger = battle.active
	warrior = battle._unit(Vector2i(2, 2))
	grid.set_round(2)
	battle.round_id = 2
	battle.active = warrior
	warrior.start_turn()
	var detour: Array[Vector2i] = battle._approach(ranger)
	_check(not detour.is_empty() and Vector2i(2, 5) not in detour, "AI detours around spikes")
	_place(ranger, Vector2i(2, 6))
	battle._begin(ranger)
	await battle.act(Vector2i(2, 5))
	_check(ranger.current_hp == 88, "walking onto active spikes")
	_place(warrior, Vector2i(2, 4))
	ranger.current_hp = 1
	battle.choose(0)
	battle._hover = Vector2i(2, 6)
	battle._preview()
	_check(battle.hud._hint.contains("Opportunity"), "reaction preview")
	await battle.act(Vector2i(2, 6))
	while battle.busy and battle.result.is_empty():
		await get_tree().process_frame
	_check(ranger not in battle.order and battle.active.role == TacticalUnit.Role.MAGE, "lethal reaction advances turn")

	await _load_arena(true)
	var rogue: TacticalUnit = battle.active
	warrior = battle._unit(Vector2i(2, 2))
	other = battle._unit(Vector2i(7, 2))
	_place(warrior, Vector2i(2, 6))
	_place(other, Vector2i(1, 8))
	battle.choose(2)
	await battle.act(warrior.cell)
	_check(rogue.current_hp == 105 and rogue.cell == Vector2i(2, 5), "shadow step avoids reaction")
	warrior.face(Vector2i.UP)
	await battle.act(warrior.cell)
	_check(warrior.current_hp == 86 and not rogue.effects.has(E.AMBUSH), "guaranteed backstab consumed")
	battle._begin(rogue)
	battle.choose(3)
	await battle.act(rogue.cell)
	_check(grid.smoke.size() == 9 and battle._damage(rogue, warrior, 26) == 17, "smoke and blind")
	grid.set_round(3)
	rogue.expire(3)
	_check(grid.smoke.is_empty() and not rogue.effects.has(E.BLINDED), "smoke expires")
	for unit: TacticalUnit in battle.order.duplicate():
		if unit.team != rogue.team and unit != warrior:
			battle._deal(unit, unit.max_hp)
	warrior.current_hp = 1
	await battle.act(warrior.cell)
	_check(battle.hud._hint == "Victory!", "victory HUD")
	await _load_arena()
	_check(battle.active.role == TacticalUnit.Role.ROGUE, "restart preserves preset")
	for frame: int in range(12000):
		if not battle.result.is_empty():
			break
		if not battle.busy:
			battle.choose(4)
		await get_tree().process_frame
	_check(battle.hud._hint == "Defeat", "full AI battle defeat HUD")
	await _load_arena(true)
	_check(battle.active.role == TacticalUnit.Role.RANGER, "restore A")
	print("Battle tests finished, failures: ", failures)
	get_tree().quit(failures)
