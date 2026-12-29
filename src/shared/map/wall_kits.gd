class_name WallKits
extends RefCounted

const ROOT: String = "res://assets/%s.glb"
const FOLDER: String = "wallkits/"

const OWN_COLOUR := Color.WHITE

const TABLE: String = "res://data/props/wall_kits.json"

static func table() -> Dictionary:
	var parsed: Variant = JsonFile.fixed(TABLE)
	if not parsed is Dictionary:
		push_error("WallKits: %s is missing or not an object" % TABLE)
		return {}
	return parsed

static func kits() -> Dictionary:
	return table()["kits"]

static func row(kit: String) -> Dictionary:
	return kits().get(kit, {})

static func people(kit: String) -> String:
	return str(row(kit).get("people", ""))

static func windows() -> Dictionary:
	return table()["windows"]

static func windowed(kit: String) -> bool:
	var details: Array = [TypedRead.dict(row(kit), "files").get("wall_detail", "")] + variants_of(kit, "wall_detail")
	return details.any(func(file: Variant) -> bool: return windows().has(str(file)))

static func varied_share() -> float:
	return float(table()["varied_share"])

static func whole_files() -> String:
	return str(table()["whole_files"])

static func iron_gate_leaf() -> Leaf:
	return leaf_from({"leaf": "iron_gate"})

static func timber_gate_leaf() -> Leaf:
	return leaf_from({"leaf": "timber_gate"})

static func plain_leaf(stony: bool = false) -> Leaf:
	return leaf_from({"leaf": "plain_stone" if stony else "plain"})

static func look_row(look: String) -> Dictionary:
	return (table()["look_leaves"] as Dictionary).get(look, {})

static func packs() -> Dictionary:
	return table()["packs"]

static func stand_in(family: String) -> String:
	var held: Dictionary = table()["pack_stand_ins"]
	return str(held.get(family, held[DEFAULT_FAMILY]))

static func way_files() -> Dictionary:
	return table()["way_files"]

static func has(kit: String) -> bool:
	return kits().has(kit)

static func base(kit: String) -> String:
	return str(row(kit).get("base", ""))

static func stands_on(kit: String, family: String) -> bool:
	return base(kit) == family or base(kit) == "natural"

static func has_piece(kit: String, piece: String) -> bool:
	return (row(kit).get("files", {}) as Dictionary).has(piece)

static func kit_file(own: String) -> String:
	return (FOLDER + own).simplify_path()

static func kit_path(own: String) -> String:
	return ROOT % kit_file(own)

static func path_of(kit: String, piece: String) -> String:
	var file: String = str((row(kit).get("files", {}) as Dictionary).get(piece, ""))
	return "" if file.is_empty() else kit_path(file)

static func tint_of(kit: String) -> Color:
	var given: Variant = row(kit).get("tint")
	if not given is Array:
		return OWN_COLOUR
	var tint: Array = given
	return Color(tint[0], tint[1], tint[2])

static func stone_of(kit: String) -> String:
	return str(row(kit).get("stone", ""))

static func stone_of_file(path: String) -> String:
	for kit: String in kits():
		var stone: String = stone_of(kit)
		if stone.is_empty():
			continue
		var files: Array = TypedRead.dict(row(kit), "files").values()
		for piece: String in TypedRead.dict(row(kit), "variants"):
			files.append_array(variants_of(kit, piece))
		if files.any(func(file: Variant) -> bool: return kit_path(str(file)) == path):
			return stone
	return ""

static func bare_rock(file: String) -> bool:
	if file.begins_with("cavekit/"):
		return true
	for kit: String in kits():
		if base(kit) != DEFAULT_FAMILY or stone_of(kit) == "hewn":
			continue
		for own: Variant in TypedRead.dict(row(kit), "files").values():
			if kit_file(str(own)) == file:
				return true
	return false

static func even(kit: String) -> bool:
	return bool(row(kit).get("even", false))

static func even_file(path: String) -> bool:
	var wearers: Array = kits().keys().filter(func(kit: String) -> bool:
		return TypedRead.dict(row(kit), "files").values().any(func(file: Variant) -> bool: return kit_path(str(file)) == path))
	return not wearers.is_empty() and wearers.all(even)

static func bare_outside(kit: String) -> bool:
	return bool(row(kit).get("bare_outside", false))

const PILLAR_PARTS: Array[String] = ["foot", "shaft", "head"]

static func pillar_parts(kit: String, key: String = "") -> PackedStringArray:
	var held: Dictionary = row(kit)
	var varied: String = variant(kit, "pillar", key)
	if not varied.is_empty() and (held.get("pillar_parts_of", {}) as Dictionary).has(varied):
		return parts_from(held["pillar_parts_of"][varied])
	return parts_from(held.get("pillar_parts"))

static func look_pillar_parts(look: String) -> PackedStringArray:
	return parts_from(LOOK_PILLARS.get(look))

static func course_of(kit: String, piece: String) -> String:
	var file: String = str((row(kit).get("course", {}) as Dictionary).get(piece, ""))
	return "" if file.is_empty() else kit_path(file)

static func own_colour(kit: String) -> bool:
	return bool(row(kit).get("own_colour", false))

static func hangs_leaf(kit: String) -> bool:
	return leaf_of(kit) != null or str(row(kit).get("leaf", "base")) != "none"

class Leaf extends RefCounted:
	var path: String = ""
	var size: Vector3 = Vector3.ZERO
	var pair: bool = false
	var single: bool = false

	func count_in(opening: Vector2) -> int:
		var wider: float = (opening.x / size.x) / (opening.y / size.y)
		return 2 if pair or (not single and absf(log(wider * 0.5)) < absf(log(wider))) else 1

static func leaf_from(entry: Variant) -> Leaf:
	if not entry is Dictionary:
		return null
	var given: Dictionary = entry
	if given.has("leaf"):
		given = (table()["leaves"] as Dictionary).get(str(given["leaf"]), {})
	var file: String = str(given.get("file", ""))
	var native: Variant = given.get("size")
	if file.is_empty() or not native is Array or (native as Array).size() != 3:
		return null
	var sides: Array = native
	var size := Vector3(sides[0], sides[1], sides[2])
	if size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
		return null
	var leaf := Leaf.new()
	leaf.path = kit_path(file)
	leaf.size = size
	leaf.pair = bool(given.get("pair", false))
	leaf.single = bool(given.get("single", false))
	return leaf

const PLAIN: String = "wall"

static func variant(kit: String, piece: String, key: String) -> String:
	var files: Array = variants_of(kit, piece)
	if files.is_empty() or key.is_empty():
		return ""
	if piece != "wall_detail":
		return str(files[mixed(key) % files.size()])
	var share: float = float(row(kit).get("detail_share", varied_share()))
	if float(mixed(key + ":share") % 1000) >= 1000.0 * share / varied_share():
		return PLAIN
	var cut: int = key.rfind(":")
	var along: int = floori(float(key.substr(cut + 1)) / 4.0) if cut >= 0 else 0
	return str(files[posmod(mixed(key.left(maxi(cut, 0))) + along, files.size())])

static func stone_leaf(kit: String) -> bool:
	return str(row(kit).get("leaf", "base")) == "stone"

const LOOK_PILLARS: Dictionary = {"timber": {"foot": "../house_parts/bree/post-foot", "shaft": "../house_parts/bree/post-shaft", "head": "../house_parts/bree/post-head"},
	"logs": {"foot": "../house_parts/bree/post-foot", "shaft": "../house_parts/bree/post-shaft", "head": "../house_parts/bree/post-head"}}

static func leaf_of(kit: String, name: String = "", gate: String = "") -> WallKits.Leaf:
	var held: Dictionary = row(kit)
	var made_for: Dictionary = TypedRead.dict(held, "gate_leaves")
	if made_for.has(gate):
		return WallKits.leaf_from(made_for[gate])
	var said: String = name.to_lower()
	if not said.is_empty():
		for entry: Variant in held.get("named_leaves", []):
			for word: Variant in (entry as Dictionary).get("has", []):
				if said.contains(str(word)):
					var named: WallKits.Leaf = WallKits.leaf_from(entry)
					return named if named != null else WallKits.leaf_from(held.get("own_leaf"))
	return WallKits.leaf_from(held.get("own_leaf"))

static func mixed(text: String) -> int:
	var stirred: int = (text.hash() * 2654435761) & 0xffffffff
	return (stirred ^ (stirred >> 15)) & 0x7fffffff

static func parts_from(entry: Variant) -> PackedStringArray:
	var found: PackedStringArray = []
	if entry is Dictionary:
		for part: String in WallKits.PILLAR_PARTS:
			if str((entry as Dictionary).get(part, "")).is_empty():
				return PackedStringArray()
			found.append(WallKits.kit_path(str(entry[part])))
	return found

static func variants_of(kit: String, piece: String) -> Array:
	return (row(kit).get("variants", {}) as Dictionary).get(piece, [])

const DEFAULT_FAMILY: String = "natural"

const WALL_FILE: String = "template-wall"

const CAVE_ROOT: String = "res://assets/%s/%s.glb"

static func available(family: String = DEFAULT_FAMILY) -> bool:
	return ResourceLoader.exists(CAVE_ROOT % [str(packs().get(family, packs()[DEFAULT_FAMILY])), WALL_FILE])

static func under_roof(kit: String) -> String:
	return str((table()["roofed"] as Dictionary).get(kit, kit))

static func face_kit(own: String, across_roofed: bool) -> String:
	var instead: String = str(row(own).get("beside_roof", ""))
	return instead if across_roofed and not instead.is_empty() else own

static func side_kit(a: String, a_roofed: bool, b: String, b_roofed: bool) -> String:
	var first: String = face_kit(a, b_roofed)
	var second: String = face_kit(b, a_roofed)
	if first.is_empty() or second.is_empty():
		return first + second
	return first if first < second else second

static func outside_kit(kit: String) -> String:
	return str(row(kit).get("outside", kit))

static func inside_kit(kit: String) -> String:
	return str(row(kit).get("inside", ""))

static func is_inside(kit: String) -> bool:
	if kit.is_empty():
		return false
	for held: Variant in kits().values():
		if held is Dictionary and str((held as Dictionary).get("inside", "")) == kit:
			return true
	return false

static func paired_face(faces: Dictionary) -> String:
	for key: String in ["a", "b"]:
		var face: Dictionary = TypedRead.dict(faces, key)
		if not face.is_empty() and not bool(face.get("inner", false)) and not inside_kit(str(face.get("kit", ""))).is_empty():
			return key
	for key: String in ["a", "b"]:
		var face: Dictionary = TypedRead.dict(faces, key)
		if not face.is_empty() and not bool(face.get("inner", false)) and is_inside(str(face.get("kit", ""))):
			return key
	return ""
