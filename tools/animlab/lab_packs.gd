extends RefCounted

# The animation lab's packs (data/animation_packs.json; tools/animation_lab.gd): which a figure can play, their clips
# with their lengths, and the libraries put on a figure's player. The game's own library is the "" library every
# RetargetedBody already has; a baked humanoid pack (tools/bake_animation_packs.gd) is added beside it under its id,
# its tracks addressing the library's skeleton as the game library's do; an animal set ('own') is added to a body on
# its own rig, its tracks pointed at that body's skeleton. "body" is a pseudo-pack: the clips the body ships itself.

const BakePacks = preload("res://tools/bake_animation_packs.gd")

const TABLE: String = "res://data/animation_packs.json"
const BODY: String = "body"

## The table's entries, in its order, then the body's own clips.
var packs: Array[Dictionary] = []
var _libraries: Dictionary[String, AnimationLibrary] = {}
var _names: Dictionary[String, PackedStringArray] = {}

func load_table() -> void:
	packs.clear()
	var parsed: Variant = JsonFile.read(TABLE)
	if parsed is Dictionary:
		for entry: Variant in (parsed as Dictionary).get("packs", []):
			if entry is Dictionary:
				packs.append(entry)
	packs.append({"id": BODY, "title": "The body's own clips", "kind": BODY})

func entry(id: String) -> Dictionary:
	for pack: Dictionary in packs:
		if str(pack["id"]) == id:
			return pack
	return {}

static func output(id: String) -> String:
	return "res://assets/animations/%s/%s.res" % [id, id]

## The baked library of a pack, loaded once; null where it is not baked.
func library(id: String) -> AnimationLibrary:
	if _libraries.has(id):
		return _libraries[id]
	var found: AnimationLibrary = null
	if ResourceLoader.exists(output(id)):
		found = load(output(id)) as AnimationLibrary
	_libraries[id] = found
	return found

## Whether `pack` can play on a figure whose model entry (LabModels) is `model`: a humanoid pack on a humanoid body, an
## animal set on a body with (nearly) all of its bones, the body's own clips where it ships some.
func fits(pack: Dictionary, model: Dictionary) -> bool:
	match str(pack.get("kind", "")):
		"game":
			return str(model.get("rig", "")) == "humanoid"
		"fbx", "gltf":
			return str(model.get("rig", "")) == "humanoid" and library(str(pack["id"])) != null
		"own":
			var baked: AnimationLibrary = library(str(pack["id"]))
			if baked == null:
				return false
			var wanted: PackedStringArray = baked.get_meta(&"bones", PackedStringArray())
			var bones: PackedStringArray = model.get("bones", PackedStringArray())
			var have: int = 0
			for bone: String in wanted:
				if bone in bones:
					have += 1
			return not wanted.is_empty() and have >= int(wanted.size() * 0.9)
		BODY:
			return int(model.get("clips", 0)) > 0
	return false

## Whether a figure plays `pack` through the retarget (true) or on the body as it is (false).
static func retargeted(pack: Dictionary) -> bool:
	return str(pack.get("kind", "")) in ["game", "fbx", "gltf"]

## The clip names of a 'game' pack, as the figure's "" library has them: all, or those of the pack's source.
func game_names(pack: Dictionary, player: AnimationPlayer) -> PackedStringArray:
	var all: PackedStringArray = player.get_animation_library(&"").get_animation_list() if player.has_animation_library(&"") \
		else PackedStringArray()
	var source: String = str(pack.get("names_from", ""))
	if source.is_empty() and not pack.has("names"):
		return all
	var key: String = str(pack["id"])
	if not _names.has(key):
		var wanted: PackedStringArray = []
		for name: Variant in pack.get("names", []):
			wanted.append(str(name))
		if not source.is_empty() and ResourceLoader.exists(source):
			var loaded: Resource = load(source)
			if loaded is AnimationLibrary:
				wanted.append_array((loaded as AnimationLibrary).get_animation_list())
			elif loaded is PackedScene:
				var scene: Node = (loaded as PackedScene).instantiate()
				var found: AnimationPlayer = RetargetedBody.first_player(scene)
				if found != null:
					wanted.append_array(found.get_animation_list())
				scene.free()
		_names[key] = wanted
	var names: PackedStringArray = []
	for name: String in _names[key]:
		if name in all and not name in names:
			names.append(name)
	return names

## Puts `pack`'s library on `player` (once) and returns the names to play its clips by ("<id>/<clip>", or the bare
## name in the game's "" library or the body's own). `skeleton_path` is the body's skeleton from the player's root,
## for an animal set.
func prepare(pack: Dictionary, player: AnimationPlayer, skeleton_path: String = "") -> PackedStringArray:
	var id: String = str(pack.get("id", ""))
	var names: PackedStringArray = []
	match str(pack.get("kind", "")):
		"game":
			names = game_names(pack, player)
		"fbx", "gltf", "own":
			var baked: AnimationLibrary = library(id)
			if baked == null:
				return names
			if not player.has_animation_library(StringName(id)):
				player.add_animation_library(StringName(id), baked if str(pack["kind"]) != "own"
					else rebased(baked, skeleton_path))
			for name: StringName in baked.get_animation_list():
				names.append("%s/%s" % [id, name])
		BODY:
			for name: String in player.get_animation_list():
				if not "/" in name and name != "RESET":
					names.append(name)
	return names

## An animal set's library with its tracks ("Skeleton3D:<bone>") pointed at the skeleton at `skeleton_path`.
static func rebased(baked: AnimationLibrary, skeleton_path: String) -> AnimationLibrary:
	var copy := AnimationLibrary.new()
	for name: StringName in baked.get_animation_list():
		var animation: Animation = baked.get_animation(name).duplicate(true)
		for track: int in range(animation.get_track_count()):
			var path: NodePath = animation.track_get_path(track)
			if path.get_subname_count() > 0:
				animation.track_set_path(track, NodePath("%s:%s" % [skeleton_path, path.get_subname(0)]))
		copy.add_animation(name, animation)
	return copy

## A clip's line in the list: its name (without the pack's prefix), its length and whether its fingers move.
static func clip_label(player: AnimationPlayer, name: String) -> String:
	var animation: Animation = player.get_animation(name)
	var short: String = name.get_slice("/", 1) if "/" in name else name
	if not animation.has_meta(&"fingers"):
		animation.set_meta(&"fingers", BakePacks.fingers_move(animation))
	var marks: String = "  fingers" if bool(animation.get_meta(&"fingers", false)) else ""
	if animation.loop_mode != Animation.LOOP_NONE:
		marks += "  loop"
	return "%s   %.2f s%s" % [short, animation.length, marks]
