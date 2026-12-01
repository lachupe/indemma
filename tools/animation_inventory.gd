extends SceneTree
## Lists every animation clip we have, as raw facts, one JSON object a line: the file, the clip, its length, whether
## it loops, how many bones it keys, whether its fingers move, how far its hips travel (root motion) and how low they
## drop. tools/animation_inventory.py turns this into data/animations/inventory.json (docs/current/animation-library.md).
##
##   ./run.sh --headless --script tools/animation_inventory.gd -- --out=FILE [--extra=DIR,DIR]
##
## Scanned: the game's res://assets/animations (the libraries, the baked packs and the clip sources Godot does not
## import: a folder with .gdignore, such as the Quaternius animals the Tripo retarget reads) and the rigged bodies under
## res://assets/creatures (their own clips); `--extra` folders outside the project (keep/tripo, keep/meshy) and the
## .gdignore folders are read with GLTFDocument. Each file with a skeleton also writes a row of kind "body".

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const ROOTS: PackedStringArray = ["res://assets/animations", "res://assets/creatures"]
const FINGER_WORDS: PackedStringArray = ["thumb", "index", "middle", "ring", "little", "pinky", "finger"]
const HIP_WORDS: PackedStringArray = ["hips", "pelvis", "hip", "root"]
## A finger turning less than this over the clip is held still (as tools/bake_animation_packs.gd's FINGER_TURN).
const FINGER_TURN: float = 8.0

var _out: FileAccess


func _initialize() -> void:
	var out_path: String = ""
	var extra: PackedStringArray = []
	out_path = HeadlessWorld.argument("out", out_path)
	extra = HeadlessWorld.list("extra", extra)
	if out_path.is_empty():
		push_error("animation_inventory: --out=FILE is required")
		quit(2)
		return
	_out = FileAccess.open(out_path, FileAccess.WRITE)
	for root: String in ROOTS:
		for path: String in _files(root, true):
			_scan(path, FileAccess.file_exists(path.get_base_dir().path_join(".gdignore")))
	for folder: String in extra:
		for path: String in _files(folder, false):
			_scan(path, true)
	_out.close()
	quit(0)


## Every .glb, .gltf and .res under `folder`, skipping the `low` texture copies of the bodies.
func _files(folder: String, imported: bool) -> PackedStringArray:
	var found: PackedStringArray = []
	var dir: DirAccess = DirAccess.open(folder)
	if dir == null:
		return found
	for sub: String in dir.get_directories():
		if sub == "low" or sub.begins_with("."):
			continue
		found.append_array(_files(folder.path_join(sub), imported))
	for file: String in dir.get_files():
		var extension: String = file.get_extension().to_lower()
		if extension in ["glb", "gltf"] or (imported and extension == "res"):
			found.append(folder.path_join(file))
	return found


func _scan(path: String, outside: bool) -> void:
	var libraries: Dictionary[String, AnimationLibrary] = {}
	var skeleton: Skeleton3D = null
	var scene: Node = null
	if path.get_extension() == "res":
		var loaded: Resource = load(path)
		if loaded is AnimationLibrary:
			libraries[""] = loaded
	else:
		if outside:
			var document := GLTFDocument.new()
			var state := GLTFState.new()
			if document.append_from_file(path, state) == OK:
				scene = document.generate_scene(state)
		else:
			var packed: PackedScene = load(path) as PackedScene
			if packed != null:
				scene = packed.instantiate()
		if scene != null:
			skeleton = RetargetedBody.first_skeleton(scene)
			for player: Node in scene.find_children("*", "AnimationPlayer", true, false):
				for name: StringName in (player as AnimationPlayer).get_animation_library_list():
					libraries[str(name)] = (player as AnimationPlayer).get_animation_library(name)
	for library_name: String in libraries:
		var library: AnimationLibrary = libraries[library_name]
		for clip: StringName in library.get_animation_list():
			var row: Dictionary = _facts(library.get_animation(clip), skeleton)
			row["file"] = path
			row["clip"] = str(clip) if library_name.is_empty() else "%s/%s" % [library_name, clip]
			_out.store_line(JSON.stringify(row))
	if skeleton != null:
		_out.store_line(JSON.stringify(_body(path, skeleton)))
	if scene != null:
		scene.free()


## A body's skeleton: its bone count, the rig family TARGET_RIGS knows it by (the first marker bone it has), and
## whether it has finger bones; one row of kind "body", read by animation_inventory.py into skeletons.json.
func _body(path: String, skeleton: Skeleton3D) -> Dictionary:
	var marker: String = ""
	for rig: Array in RetargetedBody.TARGET_RIGS:
		if skeleton.find_bone(str(rig[0])) >= 0:
			marker = str(rig[0])
			break
	var fingers: int = 0
	for bone: int in range(skeleton.get_bone_count()):
		if _has_word(FINGER_WORDS, skeleton.get_bone_name(bone).to_lower(), false):
			fingers += 1
	return {"kind": "body", "file": path, "bones": skeleton.get_bone_count(), "marker": marker, "finger_bones": fingers,
		"first_bones": Array(range(mini(4, skeleton.get_bone_count())).map(func(b: int) -> String: return skeleton.get_bone_name(b)))}


## Whether `name` holds one of `words` (with `at_end`, is one or ends with one).
static func _has_word(words: PackedStringArray, name: String, at_end: bool) -> bool:
	for word: String in words:
		if (name == word or name.ends_with(word)) if at_end else word in name:
			return true
	return false


func _facts(animation: Animation, skeleton: Skeleton3D) -> Dictionary:
	var bones: Dictionary[String, bool] = {}
	var fingers: bool = false
	var finger_bones: bool = false
	var travel: Vector3 = Vector3.ZERO
	var drop: float = 0.0
	var rise: float = 0.0
	var hips_found: bool = false
	for track: int in range(animation.get_track_count()):
		var bone: String = str(animation.track_get_path(track).get_subname(0))
		if bone.is_empty():
			bone = str(animation.track_get_path(track)).get_file()
		bones[bone] = true
		var low: String = bone.to_lower()
		var type: Animation.TrackType = animation.track_get_type(track)
		var keys: int = animation.track_get_key_count(track)
		if _has_word(FINGER_WORDS, low, false):
			finger_bones = true
			if type == Animation.TYPE_ROTATION_3D and keys >= 2 and not fingers:
				var first: Quaternion = animation.track_get_key_value(track, 0)
				for key: int in range(1, keys):
					if rad_to_deg(first.angle_to(animation.track_get_key_value(track, key))) > FINGER_TURN:
						fingers = true
						break
		if type == Animation.TYPE_POSITION_3D and keys >= 2 and not hips_found \
				and _has_word(HIP_WORDS, low, true):
			hips_found = true
			var start: Vector3 = animation.track_get_key_value(track, 0)
			travel = animation.track_get_key_value(track, keys - 1) - start
			for key: int in range(keys):
				var y: float = (animation.track_get_key_value(track, key) as Vector3).y - start.y
				drop = minf(drop, y)
				rise = maxf(rise, y)
	var row: Dictionary = {
		"length": snappedf(animation.length, 0.001),
		"loop": animation.loop_mode != Animation.LOOP_NONE,
		"tracks": animation.get_track_count(),
		"bones": bones.size(),
		"finger_bones": finger_bones,
		"fingers": fingers,
	}
	if hips_found:
		# In the rig's own units: the Python side compares them with the body's hip height where it knows it.
		row["hip_travel"] = [snappedf(travel.x, 0.001), snappedf(travel.y, 0.001), snappedf(travel.z, 0.001)]
		row["hip_drop"] = snappedf(drop, 0.001)
		row["hip_rise"] = snappedf(rise, 0.001)
	if skeleton != null:
		var hips: int = -1
		for word: String in ["Hips", "hips", "pelvis", "Pelvis"]:
			hips = skeleton.find_bone(word)
			if hips >= 0:
				break
		if hips >= 0:
			row["hip_height"] = snappedf(skeleton.get_bone_global_rest(hips).origin.y, 0.001)
	return row
