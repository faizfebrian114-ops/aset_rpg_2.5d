class_name TacticalGrid
extends Node3D

enum Tile { WALKABLE, BLOCKED_PILLAR, OCCUPIED }

const SIZE: int = 10
const STEP: float = 2.0
const OUTSIDE: Vector2i = Vector2i(-1, -1)
const PILLARS: Array[Vector2i] = [Vector2i(3, 3), Vector2i(6, 3), Vector2i(3, 6), Vector2i(6, 6)]
const FLOOR: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/floor_wood_small.gltf")
const PILLAR: PackedScene = preload("res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/pillar_decorated.gltf")

const TRAPS: Array[Vector2i] = [Vector2i(2, 5), Vector2i(5, 4), Vector2i(7, 5)]
var spikes_up: bool
var smoke: Dictionary[Vector2i, int] = {}
var _plates: Array[MeshInstance3D] = []
var _tips: Array[MeshInstance3D] = []
var _clouds: Dictionary[Vector2i, MeshInstance3D] = {}
var _warning: StandardMaterial3D = _tint(Color("ff7325da"))
var _border: ImmediateMesh = ImmediateMesh.new()
var _edge: StandardMaterial3D = _tint(Color("88f5e4db"))
var cells: Array[Vector2i] = []
var occupants: Dictionary[Vector2i, Node3D] = {}
var _paths: AStarGrid2D = AStarGrid2D.new()
var _tiles: Dictionary[Vector2i, MeshInstance3D] = {}
var _blue: StandardMaterial3D = _tint(Color("35dbfc24"))
var _trail: StandardMaterial3D = _tint(Color("bcfff347"))
var _aim: StandardMaterial3D = _tint(Color("ff5c4bc0"))
var _red: StandardMaterial3D = _tint(Color("ff44443a"))
var _gold: StandardMaterial3D = _tint(Color("ffd85c75"))


func _ready() -> void:
	var outline: MeshInstance3D = MeshInstance3D.new()
	add_child(outline)
	outline.mesh = _border
	outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_edge.cull_mode = BaseMaterial3D.CULL_DISABLED
	_paths.region = Rect2i(0, 0, SIZE, SIZE)
	_paths.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	_paths.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_paths.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	_paths.update()
	var stone: StandardMaterial3D = null
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * 1.99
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
					stone.albedo_color = Color("588895")
				slab.material_override = stone
			floor_tile.position = grid_to_world(cell) - Vector3.UP * 0.05
			if cell in PILLARS:
				var pillar: Node3D = PILLAR.instantiate() as Node3D
				add_child(pillar)
				pillar.position = grid_to_world(cell)
				pillar.scale = Vector3(0.8, 0.46, 0.8)
				_paths.set_point_solid(cell)
			var overlay: MeshInstance3D = MeshInstance3D.new()
			add_child(overlay)
			overlay.mesh = plane
			overlay.position = grid_to_world(cell) + Vector3.UP * 0.012
			overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			overlay.hide()
			_tiles[cell] = overlay
	_build_traps()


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
func route(start: Vector2i, goal: Vector2i, safe: bool = false) -> Array[Vector2i]:
	if not free_cell(goal) or goal == start:
		return []
	# AStarGrid2D rejects solid origins. Only the moving unit can leave its cell.
	if safe and spikes_up:
		for trap: Vector2i in TRAPS:
			_paths.set_point_solid(trap)
	var occupied: bool = occupants.has(start)
	_paths.set_point_solid(start, false)
	var path: Array[Vector2i] = _paths.get_id_path(start, goal)
	_paths.set_point_solid(start, occupied)
	if safe and spikes_up:
		for trap: Vector2i in TRAPS:
			_paths.set_point_solid(trap, occupants.has(trap))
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
	if attacking:
		_border.clear_surfaces()
	else:
		_outline(options, selected)
	for cell: Vector2i in cells:
		var tile: MeshInstance3D = _tiles[cell]
		var focused: bool = cell == selected or cell == hover
		tile.visible = focused or cell in options
		if tile.visible:
			tile.material_override = _gold if focused else (_red if attacking else _blue)


func trace(path: Array[Vector2i], attacking: bool, hover: Vector2i) -> void:
	for cell: Vector2i in path:
		if cell != hover and contains(cell):
			_tiles[cell].show()
			_tiles[cell].material_override = _aim if attacking else _trail


func _mesh(cell: Vector2i, shape: PrimitiveMesh, color: Color) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	add_child(part)
	part.position = grid_to_world(cell)
	part.mesh = shape
	part.material_override = _tint(color)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


func _build_traps() -> void:
	for cell: Vector2i in TRAPS:
		var plate: PlaneMesh = PlaneMesh.new()
		plate.size = Vector2.ONE * 1.45
		var base: MeshInstance3D = _mesh(cell, plate, Color.ORANGE)
		base.position.y = 0.035
		_plates.append(base)
		var spike: CylinderMesh = CylinderMesh.new()
		spike.top_radius = 0
		spike.bottom_radius = 0.18
		spike.height = 0.8
		for x: int in range(-1, 2):
			for z: int in range(-1, 2):
				var tip: MeshInstance3D = _mesh(cell, spike, Color("c78149"))
				tip.position += Vector3(x * 0.46, 0, z * 0.46)
				_tips.append(tip)
	set_round(1)


func set_round(round_id: int) -> void:
	spikes_up = round_id % 2 == 0
	for plate: MeshInstance3D in _plates:
		plate.material_override = _tint(Color("ef2222cc") if spikes_up else Color("f088263a"))
		plate.material_override.render_priority = 1
	for tip: MeshInstance3D in _tips:
		tip.scale.y = 1.0 if spikes_up else 0.17
		tip.material_override.render_priority = 2
		tip.position.y = 0.04 + tip.scale.y * 0.4
	for cell: Vector2i in smoke.keys():
		if smoke[cell] <= round_id:
			_clouds[cell].queue_free()
			_clouds.erase(cell)
			smoke.erase(cell)


func add_smoke(cell: Vector2i, expiry: int) -> void:
	smoke[cell] = expiry
	if not _clouds.has(cell):
		var cloud: SphereMesh = SphereMesh.new()
		cloud.radius = 1.15
		cloud.height = 1.5
		_clouds[cell] = _mesh(cell, cloud, Color("b4b0de85"))
		_clouds[cell].position.y = 0.6


func smoky_line(a: Vector2i, b: Vector2i) -> bool:
	for cell: Vector2i in smoke:
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(cell), Vector2(a), Vector2(b))
		if nearest.distance_to(Vector2(cell)) <= 0.5:
			return true
	return false


func warn(cell: Vector2i) -> void:
	_tiles[cell].show()
	_tiles[cell].material_override = _warning


func _outline(options: Array[Vector2i], selected: Vector2i) -> void:
	_border.clear_surfaces()
	if options.is_empty():
		return
	_border.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _edge)
	for cell: Vector2i in options + [selected]:
		for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if cell + direction in options or cell + direction == selected:
				continue
			var normal: Vector3 = Vector3(direction.x, 0, direction.y)
			var center: Vector3 = grid_to_world(cell) + normal + Vector3.UP * 0.04
			var tangent: Vector3 = Vector3.UP.cross(normal)
			var a: Vector3 = center - tangent
			var b: Vector3 = center + tangent
			var width: Vector3 = normal * 0.065
			for point: Vector3 in [a, b, b - width, a, b - width, a - width]:
				_border.surface_add_vertex(point)
	_border.surface_end()
