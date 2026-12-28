class_name TacticalSkill
extends RefCounted

enum Kind { BASIC, BASH, GUARD, CLEAVE, CRY, PIERCE, MARK, FIREBALL, NOVA, STEP, SMOKE }
enum Aim { ENEMY, SELF, AXIS, AREA }

var kind: Kind
var title: String
var description: String
var aim: Aim
var reach: int
var damage: int
var cooldown: int
var ready_round: int = 1


func _init(id: Kind, label: String, tip: String, targeting: Aim, tiles: int, power: int, rounds: int) -> void:
	kind = id
	title = label
	description = tip
	aim = targeting
	reach = tiles
	damage = power
	cooldown = rounds


func remaining(round_id: int) -> int:
	return maxi(0, ready_round - round_id)


static func make(id: Kind) -> TacticalSkill:
	match id:
		Kind.BASH:
			return TacticalSkill.new(id, "Shield Bash", "Push 1 tile. +15 on wall or pillar impact.", Aim.ENEMY, 1, 25, 2)
		Kind.GUARD:
			return TacticalSkill.new(id, "Guard & Taunt", "Click self. Block 40% and taunt enemies within 3.", Aim.SELF, 3, 0, 3)
		Kind.CLEAVE:
			return TacticalSkill.new(id, "Heavy Cleave", "Choose a direction. Hit 3 tiles and push 1.", Aim.AXIS, 1, 40, 2)
		Kind.CRY:
			return TacticalSkill.new(id, "War Cry", "Click self. Allies within 3 gain +25% damage for 2 rounds.", Aim.SELF, 3, 0, 3)
		Kind.PIERCE:
			return TacticalSkill.new(id, "Piercing Arrow", "Shoot through all enemies along a 5-tile line.", Aim.AXIS, 5, 23, 2)
		Kind.MARK:
			return TacticalSkill.new(id, "Hunter's Mark", "Range 6. +25% incoming damage, ignore pillars for 2 rounds.", Aim.ENEMY, 6, 0, 2)
		Kind.FIREBALL:
			return TacticalSkill.new(id, "Fireball", "Cross blast. Hits allies and caster too!", Aim.AREA, 5, 36, 2)
		Kind.NOVA:
			return TacticalSkill.new(id, "Ice Nova", "Click self. Freeze enemies within 2 for their next turn.", Aim.SELF, 2, 20, 3)
		Kind.STEP:
			return TacticalSkill.new(id, "Shadow Step", "Blink behind a foe within 4. Next strike backstabs.", Aim.ENEMY, 4, 0, 2)
		Kind.SMOKE:
			return TacticalSkill.new(id, "Smoke Bomb", "3×3 cloud for 2 rounds. Blinded units deal 35% less.", Aim.AREA, 4, 0, 3)
	return null


# Target preview and resolution share the same footprint, clipped at the board edge.
func footprint(origin: Vector2i, target: Vector2i, grid: TacticalGrid) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var axis: Vector2i = (target - origin).sign()
	for cell: Vector2i in grid.cells:
		var offset: Vector2i = cell - target
		var include: bool = cell == target
		match kind:
			Kind.GUARD, Kind.CRY, Kind.NOVA:
				include = grid.distance(cell, origin) <= reach
			Kind.CLEAVE:
				include = cell == target or (offset == Vector2i(axis.y, axis.x) or offset == -Vector2i(axis.y, axis.x))
			Kind.PIERCE:
				include = (cell - origin).sign() == axis and grid.distance(cell, origin) <= reach
			Kind.FIREBALL:
				include = grid.distance(cell, target) <= 1
			Kind.SMOKE:
				include = maxi(absi(offset.x), absi(offset.y)) <= 1
		if include:
			cells.append(cell)
	if kind == Kind.PIERCE:
		cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return grid.distance(origin, a) < grid.distance(origin, b))
	return cells
