extends SceneTree

const RECORD: String = "res://data/render/model_stand_ins.json"
const ROOT: String = "res://assets"
const HOUSES: String = "res://src/runtime/houses"
const SKIPPED: PackedStringArray = ["res://assets/creatures", "res://assets/animations", "res://assets/texture_variants"]
const EXTENSIONS: PackedStringArray = ["glb", "gltf", "fbx", "obj", "tscn", "scn"]
const HASH_CHARS: int = 16
const WHOLE_WORDS: PackedStringArray = ["hatch"]
const FIELDS: Array[Array] = [["tree", "broadleaf"], ["entrance", "house"], ["picture", "panel"], ["gem", "block"],
	["hangs", "post"]]
const FOLDERS: Array[Array] = [["res://assets/town/", "house"], ["res://assets/wallkits/", "wall"],
	["res://assets/weapons/", "item"], ["res://assets/murals/", "panel"], ["res://assets/doors/", "door_leaf"], ["res://src/runtime/houses/", "house"]]
const WORDS: Array[Array] = [
	[["table", "bench", "chair", "stool", "crate", "barrel", "pot", "jug", "cart", "wagon", "altar", "anvil", "workbench",
		"rack", "bed", "chest", "box", "basket", "sack", "bag", "candle", "candelabra", "chandelier", "cauldron", "book",
		"shelf", "cabinet", "throne", "coffin", "tomb", "sarcophagus", "hay", "haystack", "chain"], "block"],
	[["pine", "fir", "spruce", "conifer", "cedar", "larch", "yew"], "conifer"],
	[["tree", "oak", "birch", "willow", "ash", "elm", "beech", "maple", "mallorn", "trunk"], "broadleaf"],
	[["bush", "shrub", "hedge", "bramble", "thicket"], "bush"],
	[["grass", "tuft", "flower", "herb", "fern", "reed", "plant", "mushroom", "fungus", "weed", "clover", "lily", "rosette", "plantain", "thistle", "nettle", "heather", "cattail", "sedge"], "tuft"],
	[["smial", "barrow", "mound", "burrow"], "mound"],
	[["rock", "stone", "boulder", "cliff", "crag", "pebble", "cairn"], "rock"],
	[["log", "stump", "branch", "driftwood", "root"], "log"],
	[["fence", "palisade", "railing"], "fence"],
	[["door", "hatch", "shutter"], "door_leaf"],
	[["arch", "archway", "doorway", "entrance", "portal", "gateway"], "arch"],
	[["wall", "rampart", "battlement"], "wall"],
	[["tower", "keep", "gatehouse", "monument", "obelisk", "spire", "turret"], "tower"],
	[["house", "hut", "cottage", "building", "inn", "shop", "barn", "mill", "shed", "stable", "temple",
		"chapel", "smithy", "roof", "cottage", "treehouse"], "house"],
	[["tent", "yurt", "pavilion", "teepee"], "tent"],
	[["ship", "boat", "raft", "canoe", "barge"], "ship"],
	[["bridge", "pier", "stair", "stairs", "step", "steps", "dock", "jetty", "ladder", "ramp", "plank"], "deck"],
	[["lamp", "lantern", "sign", "signpost", "pole", "statue", "post", "torch", "pillar", "column", "banner", "brazier",
		"milestone"], "post"],
	[["painting", "mural", "picture", "icon", "tapestry", "map", "plaque"], "panel"],
	[["sword", "axe", "spear", "bow", "staff", "dagger", "mace", "hammer", "weapon", "shield", "club", "knife"], "item"],
]

func _initialize() -> void:
	var pieces: Dictionary = _pieces()
	var rows: Dictionary[String, Array] = {}
	var failed: PackedStringArray = []
	var files: PackedStringArray = _files(ROOT)
	files.append_array(_files(HOUSES))
	for path: String in pieces:
		if not files.has(path) and ResourceLoader.exists(path):
			files.append(path)
	files.sort()
	for path: String in files:
		var box: AABB = _box(path)
		if not box.size.is_finite() or box.size == Vector3.ZERO:
			failed.append(path)
			continue
		var piece: Dictionary = pieces.get(path, {})
		rows[path] = [shape_of(str(piece.get("path", path)), piece), _round(box.position), _round(box.size),
			FileAccess.get_sha256(path).left(HASH_CHARS)]
	if not failed.is_empty():
		push_error("no box for %d model files: %s" % [failed.size(), ", ".join(failed)])
		quit(1)
		return
	_write(rows)
	print("model_stand_ins: %d models written to %s" % [rows.size(), RECORD])
	quit(0)

static func shape_of(path: String, piece: Dictionary) -> String:
	var own: String = str(piece.get("stand_in", ""))
	if not own.is_empty():
		return own
	for field: Array in FIELDS:
		if piece.has(field[0]) and _says(piece[field[0]]):
			return _tree_kind(path) if field[1] == "broadleaf" else str(field[1])
	for folder: Array in FOLDERS:
		if path.begins_with(str(folder[0])):
			return str(folder[1])
	for text: String in [path.get_file().get_basename(), str(piece.get("kit", ""))]:
		var tokens: PackedStringArray = _tokens(text)
		tokens.reverse()
		for token: String in tokens:
			var found: String = _word_shape(token)
			if not found.is_empty():
				return found
	return "block"

static func _word_shape(token: String) -> String:
	for rule: Array in WORDS:
		for word: String in rule[0]:
			if token == word or token == word + "s" or token == word + "es" or (word.length() >= 4 and not WHOLE_WORDS.has(word) and token.ends_with(word)):
				return str(rule[1])
	return ""

static func _says(value: Variant) -> bool:
	return value != null and not (value is bool and not value) and not (value is String and str(value).is_empty())

static func _tree_kind(path: String) -> String:
	var tokens: PackedStringArray = _tokens(path.get_file().get_basename())
	for token: String in tokens:
		if _word_shape(token) == "conifer":
			return "conifer"
	return "broadleaf"

static func _tokens(text: String) -> PackedStringArray:
	var spaced: String = ""
	var previous: String = ""
	for character: String in text:
		var upper: bool = character != character.to_lower()
		if upper and not previous.is_empty() and previous != previous.to_upper():
			spaced += " "
		spaced += " " if character in ["_", "-", ".", " ", "(", ")"] else character
		previous = character
	var out: PackedStringArray = []
	for token: String in spaced.to_lower().split(" ", false):
		var bare: String = token.rstrip("0123456789")
		if not bare.is_empty():
			out.append(bare)
	return out

func _pieces() -> Dictionary:
	var by_file: Dictionary = {}
	for table: Dictionary in [NatureKit.PIECES, ImportedPieces.rows()]:
		for piece: String in table:
			var row: Dictionary = table[piece]
			var levels: Array = [str(row.get("path", ""))]
			levels.append_array(row.get("lod", []) as Array)
			for file: String in levels:
				if file.begins_with("res://"):
					by_file[file] = row
	return by_file

func _files(folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	if folder in SKIPPED:
		return found
	var directory := DirAccess.open(folder)
	if directory == null:
		return found
	for sub: String in directory.get_directories():
		if not sub.begins_with("."):
			found.append_array(_files(folder.path_join(sub)))
	for file: String in directory.get_files():
		if file.get_extension().to_lower() in EXTENSIONS:
			found.append(folder.path_join(file))
	return found

func _box(path: String) -> AABB:
	var scene: PackedScene = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as PackedScene
	if scene == null:
		return AABB()
	var root: Node = scene.instantiate()
	if root == null:
		return AABB()
	var bounds := AABB()
	var first: bool = true
	var nodes: Array[Node] = [root]
	nodes.append_array(root.find_children("*", "GeometryInstance3D", true, false))
	for node: Node in nodes:
		if not (node is MeshInstance3D or node is MultiMeshInstance3D):
			continue
		var visual := node as GeometryInstance3D
		var local: AABB = visual.get_aabb()
		var placed: AABB = _in_root(visual, root) * local
		bounds = placed if first else bounds.merge(placed)
		first = false
	root.free()
	return bounds if not first else AABB()

static func _in_root(node: Node, root: Node) -> Transform3D:
	var placement := Transform3D.IDENTITY
	var walker: Node = node
	while walker != null and walker != root:
		if walker is Node3D:
			placement = (walker as Node3D).transform * placement
		walker = walker.get_parent()
	return placement

static func _round(value: Vector3) -> Array:
	return [snappedf(value.x, 0.0001), snappedf(value.y, 0.0001), snappedf(value.z, 0.0001)]

func _write(rows: Dictionary[String, Array]) -> void:
	var lines: PackedStringArray = []
	var paths: Array = rows.keys()
	paths.sort()
	for path: String in paths:
		lines.append("    %s: %s" % [JSON.stringify(path), JSON.stringify(rows[path])])
	var about: String = "Each model file the game can read (world models under assets/, the house scenes under src/runtime/houses/ and room props from otherwise skipped folders) to its loading stand-in: [shape of StandIns.SHAPES, box min, box size in the scene's root space, the file's sha256 first 16 hex]. Written by tools/model_stand_ins.gd; never by hand. A piece's hand choice is a `stand_in` field on its row of data/props/imported_pieces.json."
	var text: String = "{\n  \"_comment\": %s,\n  \"models\": {\n%s\n  }\n}\n" % [JSON.stringify(about),
		",\n".join(lines)]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RECORD.get_base_dir()))
	var out := FileAccess.open(RECORD, FileAccess.WRITE)
	out.store_string(text)
	out.close()
