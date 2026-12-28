class_name TacticalGrid
extends Node3D

enum Tile { WALKABLE, BLOCKED_PILLAR, OCCUPIED }

const SIZE: int = 10
const STEP: float = 2.0
const OUTSIDE: Vector2i = Vector2i(-1, -1)
const PILLARS: Array[Vector2i] = [Vector2i(3, 3), Vector2i(6, 3), Vector2i(3, 6), Vector2i(6, 6)]
const FLOOR: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/floor_tile_small.gltf")
const PILLAR: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/pillar_decorated.gltf")

var cells: Array[Vector2i] = []
var occupants: Dictionary[Vector2i, Node3D] = {}
var _paths: AStarGrid2D = AStarGrid2D.new()
var _tiles: Dictionary[Vector2i, MeshInstance3D] = {}
var _blue: StandardMaterial3D = _tint(Color("409aff82"))
var _trail: StandardMaterial3D = _tint(Color("72ddffb0"))
var _aim: StandardMaterial3D = _tint(Color("ff5c4bc0"))
var _red: StandardMaterial3D = _tint(Color("ff44448c"))
var _gold: StandardMaterial3D = _tint(Color("ffcf48a0"))


func _ready() -> void:
	_paths.region = Rect2i(0, 0, SIZE, SIZE)
	_paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_paths.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_paths.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_paths.update()
	var stone: StandardMaterial3D = null
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * 1.88
	for z: int in range(SIZE):
		for x: int in range(SIZE):
			var cell: Vector2i = Vector2i(x, z)
			cells.append(cell)
			var floor_tile: Node3D = FLOOR.instantiate() as Node3D
			add_child(floor_tile)
			for child: Node in floor_tile.find_children("*", "MeshInstance3D", true, false):
				var slab: MeshInstance3D = child as MeshInstance3D
				if stone == null:
					stone = slab.get_active_material(0).duplicate() as StandardMaterial3D
					stone.albedo_color = Color("707992")
				slab.material_override = stone
			floor_tile.position = grid_to_world(cell) - Vector3.UP * 0.05
			floor_tile.scale = Vector3(0.977, 1.0, 0.977)
			floor_tile.rotation.y = ((x + 3 * z) % 4) * PI / 2.0
			if cell in PILLARS:
				var pillar: Node3D = PILLAR.instantiate() as Node3D
				add_child(pillar)
				pillar.position = grid_to_world(cell)
				pillar.scale = Vector3(0.8, 0.62, 0.8)
				_paths.set_point_solid(cell)
			var overlay: MeshInstance3D = MeshInstance3D.new()
			add_child(overlay)
			overlay.mesh = plane
			overlay.position = grid_to_world(cell) + Vector3.UP * 0.012
			overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			overlay.hide()
			_tiles[cell] = overlay


func _tint(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	return material


func grid_to_world(cell: Vector2i) -> Vector3:
	var center: float = (SIZE - 1) * 0.5
	return Vector3(cell.x - center, 0.0, cell.y - center) * STEP


func world_to_grid(point: Vector3) -> Vector2i:
	var origin: float = SIZE * 0.5
	return Vector2i(floori(point.x / STEP + origin), floori(point.z / STEP + origin))


func contains(cell: Vector2i) -> bool:
	return _paths.region.has_point(cell)


func status(cell: Vector2i) -> Tile:
	if cell in PILLARS:
		return Tile.BLOCKED_PILLAR
	return Tile.OCCUPIED if occupants.has(cell) else Tile.WALKABLE


func free_cell(cell: Vector2i) -> bool:
	return contains(cell) and status(cell) == Tile.WALKABLE


func place(cell: Vector2i, unit: Node3D) -> void:
	assert(contains(cell) and cell not in PILLARS)
	if unit == null:
		occupants.erase(cell)
	else:
		assert(not occupants.has(cell))
		occupants[cell] = unit
	_paths.set_point_solid(cell, unit != null)


# Paths exclude the start so their length is exactly the MP cost.
func route(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	if not free_cell(goal) or goal == start:
		return []
	# AStarGrid2D rejects solid origins. Only the moving unit can leave its cell.
	var occupied: bool = occupants.has(start)
	_paths.set_point_solid(start, false)
	var path: Array[Vector2i] = _paths.get_id_path(start, goal)
	_paths.set_point_solid(start, occupied)
	if not path.is_empty():
		path.pop_front()
	return path


func distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func has_cover(a: Vector2i, b: Vector2i) -> bool:
	# Trace the shot between tile centers against the pillar footprints.
	for pillar: Vector2i in PILLARS:
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(pillar), Vector2(a), Vector2(b))
		if nearest.distance_to(Vector2(pillar)) <= 0.48:
			return true
	return false


func highlight(options: Array[Vector2i], attacking: bool, selected: Vector2i, hover: Vector2i) -> void:
	for cell: Vector2i in cells:
		var tile: MeshInstance3D = _tiles[cell]
		var focused: bool = cell == selected or cell == hover
		tile.visible = focused or cell in options
		if tile.visible:
			tile.material_override = _gold if focused else (_red if attacking else _blue)


func trace(path: Array[Vector2i], attacking: bool, hover: Vector2i) -> void:
	for cell: Vector2i in path:
		if cell != hover and contains(cell):
			_tiles[cell].material_override = _aim if attacking else _trail
