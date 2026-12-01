extends RefCounted

# The animation lab's models (tools/animation_lab.gd): every rigged body under assets/creatures, with
# what can be said of it without loading it. A glTF's own JSON names its skins' joints, so
# the rig (which of RetargetedBody.TARGET_RIGS, or an own rig), the fingers and the clips it ships are read straight from
# the file; an FBX is loaded. The animal sets' bodies kept beside their clips are listed too. Whether the game uses a body, and as what, is gathered the way the demo studio does
# (DemoStudio.game_bodies()): the creature catalogue's archetype pools, the notables, the races, and every model path
# named in data/mobs/mobs.json. The texture variants under a "low" folder are left out: they are the same bodies.

const ROOTS: PackedStringArray = ["res://assets/creatures"]
const PACKS: String = "res://data/animation_packs.json"
const RACES: String = "res://data/races.json"
const NOTABLES: String = "res://data/mobs/notables.json"
const MOBS: String = "res://data/mobs/mobs.json"
## The profile names of the finger bones (the second and later bones of SkeletonProfileHumanoid's hands).
const FINGER_WORDS: PackedStringArray = ["Thumb", "Index", "Middle", "Ring", "Little"]

## One entry a model: path, stem, source (the folder under the root: meshy, tripo, quaternius, ...), rig ("humanoid" or
## "own"), rig_bone (the TARGET_RIGS bone that matched), fingers (bool), bones (PackedStringArray), clips (count it
## ships), uses (Array of strings, empty when the game uses it nowhere), height (the game's, 0 where none).
var models: Array[Dictionary] = []

func scan() -> void:
	models.clear()
	var uses: Dictionary[String, Array] = {}
	var heights: Dictionary[String, float] = {}
	game_uses(uses, heights)
	var paths: PackedStringArray = []
	for root: String in ROOTS:
		paths.append_array(files_under(root))
	# The animal sets' own bodies, kept beside their clips (data/animation_packs.json 'body').
	var table: Variant = JsonFile.read(PACKS)
	if table is Dictionary:
		for pack: Variant in (table as Dictionary).get("packs", []):
			var body: String = str((pack as Dictionary).get("body", "")) if pack is Dictionary else ""
			if not body.is_empty() and FileAccess.file_exists(body):
				paths.append(body)
	for path: String in paths:
		var entry: Dictionary = read_model(path)
		if entry.is_empty():
			continue
		entry["source"] = source_of(path)
		entry["uses"] = uses.get(path, [])
		entry["height"] = heights.get(path, 0.0)
		models.append(entry)
	models.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a["stem"]) < str(b["stem"]))

static func files_under(root: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var folders: Array[String] = [root]
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for sub: String in DirAccess.get_directories_at(folder):
			if sub != "low" and not sub.begins_with("."):
				folders.append(folder.path_join(sub))
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension().to_lower() in ["glb", "gltf", "fbx"]:
				found.append(folder.path_join(file))
	return found

static func source_of(path: String) -> String:
	for root: String in ROOTS:
		if path.begins_with(root + "/"):
			var rest: String = path.trim_prefix(root + "/")
			var first: String = rest.get_slice("/", 0) if "/" in rest else "?"
			return first
	if path.begins_with("res://assets/animations/m2m_"):
		return "mesh2motion"
	return "?"

## The model's entry, or {} for one with no skeleton.
static func read_model(path: String) -> Dictionary:
	var bones := PackedStringArray()
	var clips: int = 0
	var extension: String = path.get_extension().to_lower()
	if extension == "fbx":
		if not ResourceLoader.exists(path):
			return {}
		var scene: Node = (load(path) as PackedScene).instantiate()
		var skeleton: Skeleton3D = RetargetedBody.first_skeleton(scene)
		if skeleton != null:
			for bone: int in range(skeleton.get_bone_count()):
				bones.append(skeleton.get_bone_name(bone))
		var player: AnimationPlayer = RetargetedBody.first_player(scene)
		clips = player.get_animation_list().size() if player != null else 0
		scene.free()
	else:
		var json: Dictionary = gltf_json(path)
		var nodes: Array = json.get("nodes", [])
		for skin: Variant in json.get("skins", []):
			for joint: Variant in (skin as Dictionary).get("joints", []):
				var index: int = int(joint)
				if index >= 0 and index < nodes.size():
					var name: String = str((nodes[index] as Dictionary).get("name", ""))
					# As Godot's importer spells it: a node name holds no ":".
					name = name.replace(":", "_")
					if not name in bones:
						bones.append(name)
		clips = (json.get("animations", []) as Array).size()
	if bones.is_empty():
		return {}
	var entry: Dictionary = {"path": path, "stem": path.get_file().get_basename(), "bones": bones, "clips": clips,
		"rig": "own", "rig_bone": "", "fingers": false}
	for rig: Array in RetargetedBody.TARGET_RIGS:
		if str(rig[0]) in bones:
			entry["rig"] = "humanoid"
			entry["rig_bone"] = str(rig[0])
			var mapping: Dictionary = rig[1]
			for bone: String in bones:
				var profile: String = str(mapping.get(bone, ""))
				for word: String in FINGER_WORDS:
					if profile.contains(word):
						entry["fingers"] = true
			break
	return entry

## A glTF's JSON, from a .gltf or the first chunk of a .glb; {} where it does not read.
static func gltf_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text: String = ""
	if path.get_extension().to_lower() == "glb":
		if file.get_32() != 0x46546C67:
			return {}
		file.get_32()
		file.get_32()
		var length: int = file.get_32()
		if file.get_32() != 0x4E4F534A:
			return {}
		text = file.get_buffer(length).get_string_from_utf8()
	else:
		text = file.get_as_text()
	var parsed: Variant = JSON.parse_string(text)
	return parsed as Dictionary if parsed is Dictionary else {}

## What the game uses each model for, as DemoStudio.game_bodies() gathers it, and the height it gives the model.
static func game_uses(uses: Dictionary[String, Array], heights: Dictionary[String, float]) -> void:
	var catalogue: CreatureCatalogue = CreatureCatalogue.load_default()
	for key: String in catalogue.archetypes:
		var entry: Dictionary = catalogue.archetypes[key]
		var pool: PackedStringArray = catalogue.pool_of(entry.get("models", []), entry.get("exclude", []))
		pool.append_array(catalogue.pool_of(entry.get("female_models", []), entry.get("exclude", [])))
		for path: String in pool:
			note(uses, heights, path, "kind " + key, float(entry.get("height", 0.0)))
		var stand_in: Variant = entry.get("stand_in", {})
		if stand_in is Dictionary:
			for path: String in catalogue.pool_of((stand_in as Dictionary).get("models", []),
					(stand_in as Dictionary).get("exclude", [])):
				note(uses, heights, path, "kind %s stand-in" % key, float(entry.get("height", 0.0)))
	for path: String in catalogue.fallback_models:
		note(uses, heights, path, "townsfolk", float(catalogue.neutral.get("height", 0.0)))
	var notables: Variant = JsonFile.read(NOTABLES)
	if notables is Dictionary:
		var table: Dictionary = (notables as Dictionary).get("notables", {})
		for key: String in table:
			var entry: Dictionary = table[key]
			for path: Variant in entry.get("models", []):
				note(uses, heights, str(path), "named " + key, float(entry.get("height", 0.0)))
	var races: Variant = JsonFile.read(RACES)
	if races is Dictionary:
		for race: Variant in (races as Dictionary).get("races", []):
			if not race is Dictionary:
				continue
			for field: String in ["bodies", "female_bodies"]:
				for path: Variant in (race as Dictionary).get(field, []):
					note(uses, heights, str(path), "player " + str((race as Dictionary).get("id", "")),
						float((race as Dictionary).get("height", 0.0)))
	# The mob database pins some mobs to a model by path.
	var mobs: String = FileAccess.get_file_as_string(MOBS)
	var pattern := RegEx.create_from_string("res://assets/creatures[^\"]+\\.(glb|gltf|fbx)")
	for found: RegExMatch in pattern.search_all(mobs):
		note(uses, heights, found.get_string(), "mob pin", 0.0)

static func note(uses: Dictionary[String, Array], heights: Dictionary[String, float], path: String, use: String,
		height: float) -> void:
	if path.is_empty():
		return
	if not uses.has(path):
		uses[path] = []
	if not use in uses[path]:
		uses[path].append(use)
	if height > 0.0 and not heights.has(path):
		heights[path] = height

## The sources present, sorted.
func sources() -> PackedStringArray:
	var found: PackedStringArray = []
	for entry: Dictionary in models:
		if not str(entry["source"]) in found:
			found.append(str(entry["source"]))
	found.sort()
	return found

## The models passing the filters: `text` (in the stem or a use), `game` ("", "used", "unused"), `source` ("" for any),
## `rig` ("", "humanoid", "fingers", "own").
func filtered(text: String, game: String, source: String, rig: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var lower: String = text.strip_edges().to_lower()
	for entry: Dictionary in models:
		var used: bool = not (entry["uses"] as Array).is_empty()
		if (game == "used" and not used) or (game == "unused" and used):
			continue
		if not source.is_empty() and str(entry["source"]) != source:
			continue
		if rig == "fingers" and not bool(entry["fingers"]):
			continue
		if (rig == "humanoid" or rig == "own") and str(entry["rig"]) != rig:
			continue
		if not lower.is_empty():
			var haystack: String = (str(entry["stem"]) + " " + " ".join(entry["uses"])).to_lower()
			if not lower in haystack:
				continue
		found.append(entry)
	return found

static func label(entry: Dictionary) -> String:
	var uses: Array = entry["uses"]
	var marks: PackedStringArray = [str(entry["source"])]
	if bool(entry["fingers"]):
		marks.append("fingers")
	if str(entry["rig"]) == "own":
		marks.append("own rig")
	var text: String = "%s  (%s)" % [str(entry["stem"]), ", ".join(marks)]
	if not uses.is_empty():
		text += "  - " + ", ".join(uses.slice(0, 2)) + (", ..." if uses.size() > 2 else "")
	return text
