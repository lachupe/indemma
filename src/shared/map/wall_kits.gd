class_name WallKits
extends RefCounted

const ROOT: String = "res://assets/wallkits/%s.glb"

const OWN_COLOUR := Color.WHITE

const TABLE: String = "res://data/props/wall_kits.json"

static var _table: Dictionary = read_table()
static var KITS: Dictionary = _table["kits"]
static var ROOFED_KITS: Dictionary = _table["roofed"]
static var VARIED_SHARE: float = float(_table["varied_share"])
static var DESOLATION: String = str(_table["whole_files"])
static var IRON_GATE_LEAF: Dictionary = (_table["leaves"] as Dictionary)["iron_gate"]
static var TIMBER_GATE_LEAF: Dictionary = (_table["leaves"] as Dictionary)["timber_gate"]
static var LOOK_LEAVES: Dictionary = _table["look_leaves"]

static func read_table() -> Dictionary:
	return table_of(JsonFile.read(TABLE))

static func table_of(parsed: Dictionary) -> Dictionary:
	var leaves: Dictionary = parsed["leaves"]
	for name: String in leaves.keys():
		leaves[name] = leaf_entry(leaves[name], {})
	var looks: Dictionary = parsed["look_leaves"]
	for look: String in looks.keys():
		looks[look] = leaf_entry(looks[look], leaves)
	var kits: Dictionary = parsed["kits"]
	for kit: String in kits:
		var row: Dictionary = kits[kit]
		if row.has("tint"):
			var tint: Array = row["tint"]
			row["tint"] = Color(tint[0], tint[1], tint[2])
		if row.has("own_leaf"):
			row["own_leaf"] = leaf_entry(row["own_leaf"], leaves)
		var named: Array = row.get("named_leaves", [])
		for at: int in range(named.size()):
			named[at] = leaf_entry(named[at], leaves)
	return parsed

static func leaf_entry(entry: Dictionary, leaves: Dictionary) -> Dictionary:
	var made: Dictionary = entry.duplicate()
	if made.has("leaf"):
		made.merge(leaves[str(made["leaf"])] as Dictionary)
		made.erase("leaf")
	if made.get("size") is Array:
		var size: Array = made["size"]
		made["size"] = Vector3(size[0], size[1], size[2])
	return made

static func look_row(look: String) -> Dictionary:
	return LOOK_LEAVES.get(look, {})

static func has(kit: String) -> bool:
	return KITS.has(kit)

static func base(kit: String) -> String:
	return str((KITS.get(kit, {}) as Dictionary).get("base", ""))

static func has_piece(kit: String, piece: String) -> bool:
	return ((KITS.get(kit, {}) as Dictionary).get("files", {}) as Dictionary).has(piece)

static func path_of(kit: String, piece: String) -> String:
	var file: String = str(((KITS.get(kit, {}) as Dictionary).get("files", {}) as Dictionary).get(piece, ""))
	return "" if file.is_empty() else ROOT % file

static func tint_of(kit: String) -> Color:
	var given: Variant = (KITS.get(kit, {}) as Dictionary).get("tint")
	return given if given is Color else OWN_COLOUR

static func bare_outside(kit: String) -> bool:
	return bool((KITS.get(kit, {}) as Dictionary).get("bare_outside", false))

const PILLAR_PARTS: Array[String] = ["foot", "shaft", "head"]

static func pillar_parts(kit: String, key: String = "") -> PackedStringArray:
	var row: Dictionary = KITS.get(kit, {})
	var varied: String = variant(kit, "pillar", key)
	if not varied.is_empty() and (row.get("pillar_parts_of", {}) as Dictionary).has(varied):
		return parts_from(row["pillar_parts_of"][varied])
	return parts_from(row.get("pillar_parts"))

static func look_pillar_parts(look: String) -> PackedStringArray:
	return parts_from(LOOK_PILLARS.get(look))

static func course_of(kit: String, piece: String) -> String:
	var file: String = str(((KITS.get(kit, {}) as Dictionary).get("course", {}) as Dictionary).get(piece, ""))
	return "" if file.is_empty() else ROOT % file

static func own_colour(kit: String) -> bool:
	return bool((KITS.get(kit, {}) as Dictionary).get("own_colour", false))

static func hangs_leaf(kit: String) -> bool:
	return leaf_of(kit) != null or str((KITS.get(kit, {}) as Dictionary).get("leaf", "base")) != "none"

class Leaf extends RefCounted:
	var path: String = ""
	var size: Vector3 = Vector3.ZERO
	var pair: bool = false

static func leaf_from(entry: Variant) -> Leaf:
	if not entry is Dictionary:
		return null
	var given: Dictionary = entry
	var file: String = str(given.get("file", ""))
	var native: Variant = given.get("size")
	if file.is_empty() or not native is Vector3:
		return null
	var size: Vector3 = native
	if size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
		return null
	var leaf := Leaf.new()
	leaf.path = ROOT % file
	leaf.size = size
	leaf.pair = bool(given.get("pair", false))
	return leaf

const PLAIN: String = "wall"

static func variant(kit: String, piece: String, key: String) -> String:
	var files: Array = variants_of(kit, piece)
	if files.is_empty() or key.is_empty():
		return ""
	if piece != "wall_detail":
		return str(files[mixed(key) % files.size()])
	var share: float = float((KITS.get(kit, {}) as Dictionary).get("detail_share", VARIED_SHARE))
	if float(mixed(key + ":share") % 1000) >= 1000.0 * share / VARIED_SHARE:
		return PLAIN
	var cut: int = key.rfind(":")
	var along: int = floori(float(key.substr(cut + 1)) / 4.0) if cut >= 0 else 0
	return str(files[posmod(mixed(key.left(maxi(cut, 0))) + along, files.size())])

static func stone_leaf(kit: String) -> bool:
	return str((KITS.get(kit, {}) as Dictionary).get("leaf", "base")) == "stone"

const LOOK_PILLARS: Dictionary = {"timber": {"foot": "timber/post-foot", "shaft": "timber/post-shaft", "head": "timber/post-head"}}

static func leaf_of(kit: String, name: String = "") -> WallKits.Leaf:
	var row: Dictionary = WallKits.KITS.get(kit, {})
	var said: String = name.to_lower()
	if not said.is_empty():
		for entry: Variant in row.get("named_leaves", []):
			for word: Variant in (entry as Dictionary).get("has", []):
				if said.contains(str(word)):
					var named: WallKits.Leaf = WallKits.leaf_from(entry)
					return named if named != null else WallKits.leaf_from(row.get("own_leaf"))
	return WallKits.leaf_from(row.get("own_leaf"))

static func mixed(text: String) -> int:
	var stirred: int = (text.hash() * 2654435761) & 0xffffffff
	return (stirred ^ (stirred >> 15)) & 0x7fffffff

static func parts_from(entry: Variant) -> PackedStringArray:
	var found: PackedStringArray = []
	if entry is Dictionary:
		for part: String in WallKits.PILLAR_PARTS:
			if str((entry as Dictionary).get(part, "")).is_empty():
				return PackedStringArray()
			found.append(WallKits.ROOT % str(entry[part]))
	return found

static func variants_of(kit: String, piece: String) -> Array:
	return ((WallKits.KITS.get(kit, {}) as Dictionary).get("variants", {}) as Dictionary).get(piece, [])

const FAMILIES: Dictionary = {"natural": "cavekit", "worked": "dungeonkit"}

const DEFAULT_FAMILY: String = "natural"

const WALL_FILE: String = "template-wall"

const CAVE_ROOT: String = "res://assets/%s/%s.glb"

static func available(family: String = DEFAULT_FAMILY) -> bool:
	return ResourceLoader.exists(CAVE_ROOT % [str(FAMILIES.get(family, FAMILIES[DEFAULT_FAMILY])), WALL_FILE])

static func under_roof(kit: String) -> String:
	return str(ROOFED_KITS.get(kit, kit))

static func face_kit(own: String, across_roofed: bool) -> String:
	var instead: String = str((WallKits.KITS.get(own, {}) as Dictionary).get("beside_roof", ""))
	return instead if across_roofed and not instead.is_empty() else own

static func side_kit(a: String, a_roofed: bool, b: String, b_roofed: bool) -> String:
	var first: String = face_kit(a, b_roofed)
	var second: String = face_kit(b, a_roofed)
	if first.is_empty() or second.is_empty():
		return first + second
	return first if first < second else second

static func outside_kit(kit: String) -> String:
	return str((WallKits.KITS.get(kit, {}) as Dictionary).get("outside", kit))
