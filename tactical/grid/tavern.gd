extends Node3D

const ROOT: String = "res://KayKit_Dungeon_Pack_1.1_FREE/KayKit_Dungeon_Pack_1.1_FREE/Assets/gltf/"
var _assets: Dictionary[String, PackedScene] = {}


func _prop(id: String, x: float, z: float, yaw: float = 0, y: float = 0) -> Node3D:
	if not _assets.has(id):
		_assets[id] = load(ROOT + id + ".gltf") as PackedScene
	var prop: Node3D = _assets[id].instantiate() as Node3D
	add_child(prop)
	prop.position = Vector3(x, y, z)
	prop.rotation_degrees.y = yaw
	return prop


func _flame(x: float, z: float) -> void:
	_prop("barrel_large_decorated", x, z)
	_prop("torch_lit", x, z, 0, 1.65)
	var light: OmniLight3D = OmniLight3D.new()
	add_child(light)
	light.position = Vector3(x, 2.4, z)
	light.light_color = Color("ff923e")
	light.light_energy = 2.3
	light.omni_range = 8


func _ready() -> void:
	for x: int in range(-19, 20, 2):
		for z: int in range(-17, 18, 2):
			if absi(x) > 10 or absi(z) > 10:
				_prop("floor_wood_small_dark", x, z, 0, -0.08)
	for x: int in range(-16, 17, 4):
		_prop("wall_archedwindow_gated" if x % 8 == 0 else "wall_shelves", x, -12)
		if x % 8 != 0:
			_prop("banner_patternA_red", x, -11.4, 0, 3.4)
	for side: int in [-1, 1]:
		for z: int in range(-10, 13, 4):
			_prop("wall_shelves", 16.8 * side, z, -90 * side)
		for z: int in [-8, 0, 8]:
			_flame(11.2 * side, z)
			_prop("box_stacked", 14.2 * side, z, 15 * side)
			_prop("barrel_small", 12.6 * side, z + 0.4)
		for z: int in [-4, 4]:
			_prop("table_long_tablecloth_decorated_A" if side == 1 else "table_long_decorated_C", side * 13, z, side * 9)
			for dz: int in [-1, 1]:
				_prop("stool", side * 11.3, z + dz)
				_prop("chair", side * 14.65, z + dz, -90 * side)
		_flame(6 * side, -10.7)
		_prop("table_long_decorated_A", 6 * side, 11.5, 90)
		_prop("barrel_small_stack", 9 * side, 11.2)
		_prop("crates_stacked", 2 * side, -10.9)
