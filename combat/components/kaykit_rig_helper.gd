class_name KayKitRigHelper
extends RefCounted
## Utility for binding KayKit Rig_Medium shared animation GLBs (MovementBasic & General)
## onto any Rig_Medium character (.glb/.gltf) such as Knight, Ranger, Mage, or Skeleton_*
## and configuring looping base animations cleanly.

const MOVEMENT_BASIC_PATH := "res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Animations/gltf/Rig_Medium/Rig_Medium_MovementBasic.glb"
const GENERAL_ANIMS_PATH := "res://KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Animations/gltf/Rig_Medium/Rig_Medium_General.glb"

const LOOPING_ANIMS: PackedStringArray = [
	"Idle_A",
	"Idle_B",
	"Walking_A",
	"Walking_B",
	"Walking_C",
	"Running_A",
	"Running_B",
	"Jump_Idle",
]

static var _cached_raw_anims: Dictionary = {}


static func find_skeleton(root: Node) -> Skeleton3D:
	if root is Skeleton3D:
		return root as Skeleton3D
	for child in root.get_children():
		var found := find_skeleton(child)
		if found != null:
			return found
	return null


static func find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child in root.get_children():
		var found := find_animation_player(child)
		if found != null:
			return found
	return null


## Ensures `model_root` has an AnimationPlayer loaded with all Rig_Medium animations
## mapped accurately to its Skeleton3D path.
static func setup_rig_medium_animations(model_root: Node3D) -> AnimationPlayer:
	var skeleton := find_skeleton(model_root)
	if skeleton == null:
		push_warning("KayKitRigHelper: Skeleton3D not found under %s" % model_root.name)
		return null

	var anim_player := find_animation_player(model_root)
	if anim_player == null:
		anim_player = AnimationPlayer.new()
		anim_player.name = "AnimationPlayer"
		model_root.add_child(anim_player)

	anim_player.root_node = anim_player.get_path_to(model_root)
	var skel_rel_path := str(model_root.get_path_to(skeleton))

	_ensure_raw_animations_loaded()

	var lib := AnimationLibrary.new()
	for anim_name in _cached_raw_anims.keys():
		var anim_key := String(anim_name)
		var src_anim: Animation = _cached_raw_anims[anim_key]
		var remapped := _remap_animation_to_skeleton(src_anim, skel_rel_path, LOOPING_ANIMS.has(anim_key))
		lib.add_animation(StringName(anim_key), remapped)

	if anim_player.has_animation_library(&""):
		anim_player.remove_animation_library(&"")
	anim_player.add_animation_library(&"", lib)
	return anim_player


static func _ensure_raw_animations_loaded() -> void:
	if not _cached_raw_anims.is_empty():
		return
	for glb_path in [MOVEMENT_BASIC_PATH, GENERAL_ANIMS_PATH]:
		if not ResourceLoader.exists(glb_path):
			push_warning("KayKitRigHelper: Missing animation pack at %s" % glb_path)
			continue
		var packed := load(glb_path) as PackedScene
		if packed == null:
			continue
		var temp_inst := packed.instantiate()
		var ap := find_animation_player(temp_inst)
		if ap != null:
			for lib_name in ap.get_animation_library_list():
				var src_lib := ap.get_animation_library(lib_name)
				for anim_name in src_lib.get_animation_list():
					var key := String(anim_name)
					if not _cached_raw_anims.has(key):
						_cached_raw_anims[key] = src_lib.get_animation(anim_name).duplicate(true)
		temp_inst.free()


static func _remap_animation_to_skeleton(src_anim: Animation, skel_rel_path: String, should_loop: bool) -> Animation:
	var anim := src_anim.duplicate(true) as Animation
	anim.loop_mode = Animation.LOOP_LINEAR if should_loop else Animation.LOOP_NONE
	for t_idx in range(anim.get_track_count()):
		var old_path := anim.track_get_path(t_idx)
		if old_path.get_subname_count() > 0:
			var bone_subnames := old_path.get_concatenated_subnames()
			anim.track_set_path(t_idx, NodePath(skel_rel_path + ":" + String(bone_subnames)))
	return anim
