class_name TacticalUnit
extends Node3D

enum Team { PARTY, SKELETON }
enum Role { KNIGHT, RANGER, WARRIOR, ROGUE }

const HEROES: String = "res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/"
const BONES: String = "res://KayKit_Skeletons_1.1_FREE/KayKit_Skeletons_1.1_FREE/"
const MODELS: Array[PackedScene] = [
	preload(HEROES + "Characters/gltf/Knight.glb"),
	preload(HEROES + "Characters/gltf/Ranger.glb"),
	preload(BONES + "characters/gltf/Skeleton_Warrior.glb"),
	preload(BONES + "characters/gltf/Skeleton_Rogue.glb")
]
const BLADE: PackedScene = preload(HEROES + "Assets/gltf/sword_1handed.gltf")
const BADGE: PackedScene = preload(HEROES + "Assets/gltf/shield_badge.gltf")
const BOW: PackedScene = preload(HEROES + "Assets/gltf/bow.gltf")
const SWORD: PackedScene = preload(BONES + "assets/gltf/Skeleton_Blade.gltf")
const SHIELD: PackedScene = preload(BONES + "assets/gltf/Skeleton_Shield_Small_A.gltf")
const CROSSBOW: PackedScene = preload(BONES + "assets/gltf/Skeleton_Crossbow.gltf")

var unit_name: String
var role: Role
var team: Team
var max_hp: int
var current_hp: int
var max_ap: int = 2
var current_ap: int = 0
var move_range: int
var current_mp: int = 0
var initiative: int
var attack_range: int
var base_damage: int
var cell: Vector2i
var facing: Vector2i
var _model: Node3D
var _animation: AnimationPlayer
var _bar: Sprite3D
var _marker: Node3D


func setup(kind: Role, title: String, at: Vector2i, hp: int, mp: int, speed: int, reach: int, damage: int) -> void:
	role = kind
	unit_name = title
	name = title
	team = Team.PARTY if role in [Role.KNIGHT, Role.RANGER] else Team.SKELETON
	cell = at
	max_hp = hp
	current_hp = hp
	move_range = mp
	initiative = speed
	attack_range = reach
	base_damage = damage
	_model = MODELS[role].instantiate() as Node3D
	add_child(_model)
	_model.rotation.y = PI
	_animation = KayKitRigHelper.setup_rig_medium_animations(_model)
	_play(&"Idle_A")
	match role:
		Role.KNIGHT:
			_equip(BLADE, &"handslot.r")
			_equip(BADGE, &"handslot.l", Vector3.ZERO, Vector3(0, 0, 0.18))
		Role.RANGER:
			_equip(BOW, &"handslot.l", Vector3(-12, -14, 180), Vector3(0.02, 0, 0))
		Role.WARRIOR:
			_equip(SWORD, &"handslot.r")
			_equip(SHIELD, &"handslot.l")
		Role.ROGUE:
			_equip(CROSSBOW, &"handslot.l", Vector3(0, -102, -90), Vector3(0.06, 0.02, 0.04))
	_build_marker()
	face(Vector2i.UP if team == Team.PARTY else Vector2i.DOWN)


func _equip(asset: PackedScene, bone: StringName, angles: Vector3 = Vector3.ZERO, offset: Vector3 = Vector3.ZERO) -> void:
	var skeleton: Skeleton3D = KayKitRigHelper.find_skeleton(_model)
	var slot: BoneAttachment3D = BoneAttachment3D.new()
	skeleton.add_child(slot)
	slot.bone_name = bone
	var gear: Node3D = asset.instantiate() as Node3D
	slot.add_child(gear)
	gear.rotation_degrees = angles
	gear.position = offset


func _build_marker() -> void:
	var color: Color = Color("5bdcff") if team == Team.PARTY else Color("ff715b")
	_marker = Node3D.new()
	add_child(_marker)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.68
	ring.outer_radius = 0.76
	var pointer: PrismMesh = PrismMesh.new()
	pointer.size = Vector3(0.38, 0.25, 0.05)
	for mesh: PrimitiveMesh in [ring, pointer]:
		var part: MeshInstance3D = MeshInstance3D.new()
		part.mesh = mesh
		part.material_override = material
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_marker.add_child(part)
		part.position.y = 0.07
		if mesh == pointer:
			part.rotation.x = -PI / 2.0
			part.position.z = -0.85
	_bar = Sprite3D.new()
	add_child(_bar)
	_bar.position.y = 2.5
	_bar.offset.y = 10.0
	_bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bar.no_depth_test = true
	_bar.pixel_size = 0.02
	_bar.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_refresh_bar()


func _refresh_bar() -> void:
	var image: Image = Image.create(76, 10, false, Image.FORMAT_RGBA8)
	image.fill(Color("111424"))
	var width: int = roundi(72.0 * current_hp / max_hp)
	image.fill_rect(Rect2i(2, 2, width, 6), Color("5bdcff") if team == Team.PARTY else Color("ff715b"))
	_bar.texture = ImageTexture.create_from_image(image)


func get_faction() -> StringName:
	return &"player" if team == Team.PARTY else &"enemy"


func _play(clip: StringName) -> void:
	if _animation.has_animation(clip):
		_animation.play(clip, 0.08)


func face(delta_cell: Vector2i) -> void:
	facing = delta_cell.sign()
	rotation.y = atan2(-float(delta_cell.x), -float(delta_cell.y))


func travel(path: Array[Vector2i], grid: TacticalGrid, pushed: bool = false) -> void:
	if not pushed:
		_play(&"Running_A")
	for step: Vector2i in path:
		if not pushed:
			face(step - cell)
		grid.place(cell, null)
		cell = step
		grid.place(cell, self)
		var tween: Tween = create_tween()
		tween.tween_property(self, "position", grid.grid_to_world(cell), 0.16)
		await tween.finished
	_play(&"Idle_A")


func strike(target: Vector2i) -> void:
	face(target - cell)
	var motion: Tween = create_tween()
	var reach: float = 0.48 if attack_range == 1 else 0.16
	motion.tween_property(_model, "position:z", -reach, 0.11)
	motion.tween_property(_model, "position:z", 0.0, 0.18)


func hurt(amount: int, backstab: bool) -> void:
	current_hp = maxi(0, current_hp - amount)
	HitFeedback.spawn_hit_spark(global_position + Vector3.UP)
	HitFeedback.spawn_damage_number(amount, global_position + Vector3.UP * 1.6, self, backstab)
	if current_hp == 0:
		_play(&"Death_A")
		_marker.hide()
		_bar.hide()
		var fall: Tween = create_tween()
		fall.tween_interval(0.45)
		fall.tween_property(_model, "scale", Vector3.ONE * 0.01, 0.25)
		fall.tween_callback(hide)
	else:
		_refresh_bar()
		HitFeedback.flash_target_white(self, 0.12)
