extends SceneTree

# Bakes the animation packs of data/animation_packs.json, once, into the AnimationLibraries the animation lab plays
# (tools/animation_lab.gd; docs/current/animation-lab.md). Re-run after adding a pack or clips to one:
#
#     ./run.sh --headless --script tools/bake_animation_packs.gd [-- --only=kevin_melee,m2m_fox] [--from=DIR]
#
# --from is the folder the packs' sources are under, by default keep/animation-packs beside the checkout
# (tools/store_paths.py keep). Each humanoid pack ('fbx', 'gltf') is carried onto the library's rig the way KayKit's
# clips are (RetargetedBody.bake_rig_clip(): each mapped bone's turn from its T-pose rest, in model space), to
# assets/animations/<id>/<id>.res, its tracks addressing the library's skeleton by profile names, so any body the
# retarget knows plays them. An FBX is read by Godot's own FBXDocument, one clip a file (Kevin Iglesias: the clip is
# named by the file, M or F for the figure it was made on, "Pose" for a masked hand pose, which keys only the bones it
# turns). An animal set ('own') is kept on its own rig, its tracks re-pathed to "Skeleton3D:<bone>" (the lab points
# them at the body's skeleton), with its model copied to the pack's 'body' (import it afterwards:
# ./run.sh --headless --import). Every clip says in its metadata whether its fingers move (`fingers`). Nothing is drawn.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const PACKS: String = "res://data/animation_packs.json"
## A finger counts as moving when it turns this far (degrees) from its first key.
const FINGER_TURN: float = 3.0
## Clip names that loop: idles, gaits, held aims.
const LOOPED: PackedStringArray = ["idle", "walk", "run", "strafe", "sprint", "jog", "loop", "crouch", "swim", "fly"]

var from: String = ""

func _initialize() -> void:
	var only: PackedStringArray = []
	only = HeadlessWorld.list("only", only)
	from = HeadlessWorld.argument("from", from)
	if from.is_empty():
		# keep/ beside the checkout: the folder that holds the main checkout (the git common dir's parent's parent).
		var common: String = ProjectSettings.globalize_path("res://").path_join(".git")
		if FileAccess.file_exists(common):
			var text: String = FileAccess.get_file_as_string(common).strip_edges()
			common = text.trim_prefix("gitdir: ").get_base_dir().get_base_dir()
		from = common.get_base_dir().get_base_dir().path_join("keep/animation-packs")
	var table: Variant = JsonFile.read(PACKS)
	if not table is Dictionary:
		push_error("bake_animation_packs: %s does not parse" % PACKS)
		quit(1)
		return
	var library_scene: Node3D = (load(RetargetedBody.LIBRARY) as PackedScene).instantiate() as Node3D
	var library: Skeleton3D = RetargetedBody.first_skeleton(library_scene)
	var library_player: AnimationPlayer = RetargetedBody.first_player(library_scene)
	RetargetedBody.rename_rig(library, RetargetedBody.SOURCE_BONES)
	var prefix: String = str(library_player.get_node(library_player.root_node).get_path_to(library))
	var library_turn: Basis = RetargetedBody.relative_transform(library, library_scene).basis
	var failed: bool = false
	for pack: Variant in (table as Dictionary).get("packs", []):
		var entry: Dictionary = pack
		var id: String = str(entry.get("id", ""))
		if not only.is_empty() and not id in only:
			continue
		match str(entry.get("kind", "")):
			"fbx", "gltf":
				failed = not bake_humanoid(entry, library, library_turn, prefix) or failed
			"own":
				failed = not keep_own(entry) or failed
	library_scene.free()
	quit(1 if failed else 0)

static func output(id: String) -> String:
	return "res://assets/animations/%s/%s.res" % [id, id]

## The bone map a pack's 'rig' names, with the names as an FBX may spell them (Mixamo's "mixamorig:" as it arrives).
static func bone_map(rig: String) -> Dictionary:
	match rig:
		"kevin":
			return RetargetedBody.KEVIN_BONES
		"kaykit":
			return RetargetedBody.KAYKIT_BONES
		"mixamo":
			var bones: Dictionary = RetargetedBody.MIXAMO_BONES.duplicate()
			for name: String in RetargetedBody.MIXAMO_BONES:
				bones[name.replace("mixamorig_", "mixamorig:")] = RetargetedBody.MIXAMO_BONES[name]
			return bones
	return RetargetedBody.SOURCE_BONES

## The files of a pack's source: the file itself, or every glTF/GLB (kind 'gltf') or FBX under the folder, sorted. A
## source starting "res://" is read from the project (a pack already in the repository, like KayKit's), any other is
## under --from.
func sources(entry: Dictionary) -> PackedStringArray:
	var source: String = str(entry.get("source", ""))
	var path: String = ProjectSettings.globalize_path(source) if source.begins_with("res://") else from.path_join(source)
	var extensions: PackedStringArray = ["gltf", "glb"] if str(entry.get("kind", "")) == "gltf" else ["fbx"]
	if FileAccess.file_exists(path):
		return PackedStringArray([path])
	var found: PackedStringArray = []
	if not DirAccess.dir_exists_absolute(path):
		return found
	var folders: Array[String] = [path]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for sub: String in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(sub))
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension().to_lower() in extensions:
				found.append(folder.path_join(file))
	found.sort()
	return found

## A scene read from a glTF or FBX outside the project, or null.
static func read_scene(path: String) -> Node3D:
	var document: GLTFDocument = FBXDocument.new() if path.get_extension().to_lower() == "fbx" else GLTFDocument.new()
	var state: GLTFState = FBXState.new() if document is FBXDocument else GLTFState.new()
	if document.append_from_file(path, state) != OK:
		return null
	return document.generate_scene(state) as Node3D

## The name a Kevin Iglesias file's clip goes by: "HumanM@Attack1H01" is "M Attack1H01"; a masked pose "Pose ...".
static func clip_name(path: String, fallback: String) -> String:
	var stem: String = path.get_file().get_basename()
	if not "@" in stem:
		return fallback if not fallback.is_empty() else stem
	var who: String = stem.get_slice("@", 0)
	var name: String = stem.get_slice("@", 1)
	var figure: String = "F" if who.ends_with("F") else ("M" if who.ends_with("M") else "")
	if masked(path):
		return ("Pose %s %s" % [figure, name]).replace("  ", " ")
	return "%s %s" % [figure, name] if not figure.is_empty() else name

static func masked(path: String) -> bool:
	return "masked" in path.get_base_dir().to_lower().replace(" ", "")

## Animation names may not hold a library separator or a track path's characters.
static func clean_name(name: String) -> String:
	for bad: String in ["/", ":", ",", "[", "]"]:
		name = name.replace(bad, "_")
	return name.strip_edges()

func bake_humanoid(entry: Dictionary, library: Skeleton3D, library_turn: Basis, prefix: String) -> bool:
	var started: int = Time.get_ticks_msec()
	var id: String = str(entry.get("id", ""))
	var files: PackedStringArray = sources(entry)
	if files.is_empty():
		print("bake_animation_packs: %s: nothing under %s, skipped" % [id, from.path_join(str(entry.get("source", "")))])
		return true
	var bones: Dictionary = bone_map(str(entry.get("rig", "")))
	var baked := AnimationLibrary.new()
	var failed: int = 0
	for path: String in files:
		var scene: Node3D = read_scene(path)
		if scene == null:
			push_error("bake_animation_packs: %s does not read" % path)
			failed += 1
			continue
		var skeleton: Skeleton3D = RetargetedBody.first_skeleton(scene)
		var player: AnimationPlayer = RetargetedBody.first_player(scene)
		if skeleton == null or player == null:
			push_error("bake_animation_packs: %s has no skeleton or no clips" % path)
			scene.free()
			failed += 1
			continue
		RetargetedBody.rename_rig(skeleton, bones)
		var turn: Basis = RetargetedBody.relative_transform(skeleton, scene).basis
		var clips: PackedStringArray = player.get_animation_list()
		for clip: String in clips:
			var name: String = clean_name(clip_name(path, clip) if clips.size() == 1 else clip)
			if name.is_empty() or name == "RESET" or name.to_lower().begins_with("t-pose"):
				continue
			var animation: Animation = RetargetedBody.bake_rig_clip(player.get_animation(clip), skeleton, library, turn,
				library_turn, prefix, bones, 30.0, masked(path))
			if animation == null:
				push_error("bake_animation_packs: %s: the rests are not matching T-poses" % path)
				failed += 1
				break
			var lower: String = name.to_lower()
			for word: String in LOOPED:
				if word in lower and not "to" + word in lower and not "start" in lower and not "stop" in lower:
					animation.loop_mode = Animation.LOOP_LINEAR
			animation.set_meta(&"fingers", fingers_move(animation))
			while baked.has_animation(name):
				name += "+"
			baked.add_animation(name, animation)
		scene.free()
	if baked.get_animation_list().is_empty():
		push_error("bake_animation_packs: %s: no clip baked" % id)
		return false
	baked.set_meta(&"pack", id)
	DirAccess.make_dir_recursive_absolute(output(id).get_base_dir())
	var error: Error = ResourceSaver.save(baked, output(id), ResourceSaver.FLAG_COMPRESS)
	var moving: int = baked.get_animation_list().filter(func(name: StringName) -> bool:
		return bool(baked.get_animation(name).get_meta(&"fingers", false))).size()
	print("bake_animation_packs: %s: %d clips (%d with moving fingers) from %d files to %s (%s), %d failed, %d ms" % [
		id, baked.get_animation_list().size(), moving, files.size(), output(id), error_string(error), failed,
		Time.get_ticks_msec() - started])
	return error == OK and failed == 0

## True where any finger's rotation track turns more than FINGER_TURN from its first key.
static func fingers_move(animation: Animation) -> bool:
	for track: int in range(animation.get_track_count()):
		if animation.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var bone: String = str(animation.track_get_path(track).get_subname(0))
		if not ("Thumb" in bone or "Index" in bone or "Middle" in bone or "Ring" in bone or "Little" in bone):
			continue
		var keys: int = animation.track_get_key_count(track)
		if keys < 2:
			continue
		var first: Quaternion = animation.track_get_key_value(track, 0)
		for key: int in range(1, keys):
			if rad_to_deg(first.angle_to(animation.track_get_key_value(track, key))) > FINGER_TURN:
				return true
	return false

## An animal set kept on its own rig: its clips with every bone track re-pathed to "Skeleton3D:<bone>", the
## skeleton's bones in the library's metadata (`bones`), and its model copied to the pack's 'body'.
func keep_own(entry: Dictionary) -> bool:
	var id: String = str(entry.get("id", ""))
	var path: String = from.path_join(str(entry.get("source", "")))
	if not FileAccess.file_exists(path):
		print("bake_animation_packs: %s: no %s, skipped" % [id, path])
		return true
	var scene: Node3D = read_scene(path)
	var skeleton: Skeleton3D = RetargetedBody.first_skeleton(scene) if scene != null else null
	var player: AnimationPlayer = RetargetedBody.first_player(scene) if scene != null else null
	if skeleton == null or player == null:
		push_error("bake_animation_packs: %s has no skeleton or no clips" % path)
		if scene != null:
			scene.free()
		return false
	var names := PackedStringArray()
	for bone: int in range(skeleton.get_bone_count()):
		names.append(skeleton.get_bone_name(bone))
	var kept := AnimationLibrary.new()
	for clip: String in player.get_animation_list():
		if clip == "RESET":
			continue
		var animation: Animation = player.get_animation(clip).duplicate(true)
		for track: int in range(animation.get_track_count() - 1, -1, -1):
			var track_path: NodePath = animation.track_get_path(track)
			if track_path.get_subname_count() == 0 or not names.has(str(track_path.get_subname(0))):
				animation.remove_track(track)
				continue
			animation.track_set_path(track, NodePath("Skeleton3D:%s" % track_path.get_subname(0)))
		animation.set_meta(&"fingers", false)
		kept.add_animation(clean_name(clip), animation)
	scene.free()
	kept.set_meta(&"pack", id)
	kept.set_meta(&"bones", names)
	DirAccess.make_dir_recursive_absolute(output(id).get_base_dir())
	var error: Error = ResourceSaver.save(kept, output(id), ResourceSaver.FLAG_COMPRESS)
	var body: String = str(entry.get("body", ""))
	var body_source: String = from.path_join(str(entry.get("body_source", "")))
	if not body.is_empty() and FileAccess.file_exists(body_source):
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(body.get_base_dir()))
		DirAccess.copy_absolute(body_source, ProjectSettings.globalize_path(body))
	print("bake_animation_packs: %s: %d clips on its own %d-bone rig to %s (%s)" % [id, kept.get_animation_list().size(),
		names.size(), output(id), error_string(error)])
	return error == OK
