class_name WallKits
extends RefCounted
const LapSpy_wall_kits = preload("res://tools/lap_spy.gd")

const ROOT: String = "res://assets/%s.glb"
const FOLDER: String = "wallkits/"

const OWN_COLOUR := Color.WHITE

const TABLE: String = "res://data/props/wall_kits.json"

static func table() -> Dictionary:
	LapSpy_wall_kits.lap("wall_kits:12")
	var parsed: Variant = JsonFile.fixed(TABLE)
	LapSpy_wall_kits.lap("wall_kits:13")
	if not parsed is Dictionary:
		LapSpy_wall_kits.lap("wall_kits:14")
		push_error("WallKits: %s is missing or not an object" % TABLE)
		LapSpy_wall_kits.lap("wall_kits:15")
		return {}
	LapSpy_wall_kits.lap("wall_kits:16")
	return parsed

static func kits() -> Dictionary:
	LapSpy_wall_kits.lap("wall_kits:19")
	return table()["kits"]

static func row(kit: String) -> Dictionary:
	LapSpy_wall_kits.lap("wall_kits:22")
	return kits().get(kit, {})

static func people(kit: String) -> String:
	LapSpy_wall_kits.lap("wall_kits:25")
	return str(row(kit).get("people", ""))

static func windows() -> Dictionary:
	LapSpy_wall_kits.lap("wall_kits:28")
	return table()["windows"]

static func windowed(kit: String) -> bool:
	LapSpy_wall_kits.lap("wall_kits:31")
	var details: Array = [TypedRead.dict(row(kit), "files").get("wall_detail", "")] + variants_of(kit, "wall_detail")
	LapSpy_wall_kits.lap("wall_kits:32")
	return details.any(func(file: Variant) -> bool: return windows().has(str(file)))

static func varied_share() -> float:
	LapSpy_wall_kits.lap("wall_kits:35")
	return float(table()["varied_share"])

static func whole_files() -> String:
	LapSpy_wall_kits.lap("wall_kits:38")
	return str(table()["whole_files"])

static func iron_gate_leaf() -> Leaf:
	LapSpy_wall_kits.lap("wall_kits:41")
	return leaf_from({"leaf": "iron_gate"})

static func timber_gate_leaf() -> Leaf:
	LapSpy_wall_kits.lap("wall_kits:44")
	return leaf_from({"leaf": "timber_gate"})

static func plain_leaf(stony: bool = false) -> Leaf:
	LapSpy_wall_kits.lap("wall_kits:47")
	return leaf_from({"leaf": "plain_stone" if stony else "plain"})

static func look_row(look: String) -> Dictionary:
	LapSpy_wall_kits.lap("wall_kits:50")
	return (table()["look_leaves"] as Dictionary).get(look, {})

static func packs() -> Dictionary:
	LapSpy_wall_kits.lap("wall_kits:53")
	return table()["packs"]

static func stand_in(family: String) -> String:
	LapSpy_wall_kits.lap("wall_kits:56")
	var held: Dictionary = table()["pack_stand_ins"]
	LapSpy_wall_kits.lap("wall_kits:57")
	return str(held.get(family, held[DEFAULT_FAMILY]))

static func way_files() -> Dictionary:
	LapSpy_wall_kits.lap("wall_kits:60")
	return table()["way_files"]

static func has(kit: String) -> bool:
	LapSpy_wall_kits.lap("wall_kits:63")
	return kits().has(kit)

static func base(kit: String) -> String:
	LapSpy_wall_kits.lap("wall_kits:66")
	return str(row(kit).get("base", ""))

static func stands_on(kit: String, family: String) -> bool:
	LapSpy_wall_kits.lap("wall_kits:69")
	return base(kit) == family or base(kit) == "natural"

static func has_piece(kit: String, piece: String) -> bool:
	LapSpy_wall_kits.lap("wall_kits:72")
	return (row(kit).get("files", {}) as Dictionary).has(piece)

static func kit_file(own: String) -> String:
	LapSpy_wall_kits.lap("wall_kits:75")
	return (FOLDER + own).simplify_path()

static func kit_path(own: String) -> String:
	LapSpy_wall_kits.lap("wall_kits:78")
	return ROOT % kit_file(own)

static func path_of(kit: String, piece: String) -> String:
	LapSpy_wall_kits.lap("wall_kits:81")
	var file: String = str((row(kit).get("files", {}) as Dictionary).get(piece, ""))
	LapSpy_wall_kits.lap("wall_kits:82")
	return "" if file.is_empty() else kit_path(file)

static func tint_of(kit: String) -> Color:
	LapSpy_wall_kits.lap("wall_kits:85")
	var given: Variant = row(kit).get("tint")
	LapSpy_wall_kits.lap("wall_kits:86")
	if not given is Array:
		LapSpy_wall_kits.lap("wall_kits:87")
		return OWN_COLOUR
	LapSpy_wall_kits.lap("wall_kits:88")
	var tint: Array = given
	LapSpy_wall_kits.lap("wall_kits:89")
	return Color(tint[0], tint[1], tint[2])

static func stone_of(kit: String) -> String:
	LapSpy_wall_kits.lap("wall_kits:92")
	return str(row(kit).get("stone", ""))

static func stone_of_file(path: String) -> String:
	LapSpy_wall_kits.lap("wall_kits:95")
	for kit: String in kits():
		LapSpy_wall_kits.lap("wall_kits:96")
		var stone: String = stone_of(kit)
		LapSpy_wall_kits.lap("wall_kits:97")
		if stone.is_empty():
			LapSpy_wall_kits.lap("wall_kits:98")
			continue
		LapSpy_wall_kits.lap("wall_kits:99")
		var files: Array = TypedRead.dict(row(kit), "files").values()
		LapSpy_wall_kits.lap("wall_kits:100")
		for piece: String in TypedRead.dict(row(kit), "variants"):
			LapSpy_wall_kits.lap("wall_kits:101")
			files.append_array(variants_of(kit, piece))
		LapSpy_wall_kits.lap("wall_kits:102")
		if files.any(func(file: Variant) -> bool: return kit_path(str(file)) == path):
			LapSpy_wall_kits.lap("wall_kits:103")
			return stone
	LapSpy_wall_kits.lap("wall_kits:104")
	return ""

static func bare_rock(file: String) -> bool:
	LapSpy_wall_kits.lap("wall_kits:107")
	if file.begins_with("cavekit/"):
		LapSpy_wall_kits.lap("wall_kits:108")
		return true
	LapSpy_wall_kits.lap("wall_kits:109")
	for kit: String in kits():
		LapSpy_wall_kits.lap("wall_kits:110")
		if base(kit) != DEFAULT_FAMILY or stone_of(kit) == "hewn":
			LapSpy_wall_kits.lap("wall_kits:111")
			continue
		LapSpy_wall_kits.lap("wall_kits:112")
		for own: Variant in TypedRead.dict(row(kit), "files").values():
			LapSpy_wall_kits.lap("wall_kits:113")
			if kit_file(str(own)) == file:
				LapSpy_wall_kits.lap("wall_kits:114")
				return true
	LapSpy_wall_kits.lap("wall_kits:115")
	return false

static func even(kit: String) -> bool:
	LapSpy_wall_kits.lap("wall_kits:118")
	return bool(row(kit).get("even", false))

static func even_file(path: String) -> bool:
	LapSpy_wall_kits.lap("wall_kits:121")
	var wearers: Array = kits().keys().filter(func(kit: String) -> bool:
		return TypedRead.dict(row(kit), "files").values().any(func(file: Variant) -> bool: return kit_path(str(file)) == path))
	LapSpy_wall_kits.lap("wall_kits:123")
	return not wearers.is_empty() and wearers.all(even)

static func bare_outside(kit: String) -> bool:
	LapSpy_wall_kits.lap("wall_kits:126")
	return bool(row(kit).get("bare_outside", false))

const PILLAR_PARTS: Array[String] = ["foot", "shaft", "head"]

static func pillar_parts(kit: String, key: String = "") -> PackedStringArray:
	LapSpy_wall_kits.lap("wall_kits:131")
	var held: Dictionary = row(kit)
	LapSpy_wall_kits.lap("wall_kits:132")
	var varied: String = variant(kit, "pillar", key)
	LapSpy_wall_kits.lap("wall_kits:133")
	if not varied.is_empty() and (held.get("pillar_parts_of", {}) as Dictionary).has(varied):
		LapSpy_wall_kits.lap("wall_kits:134")
		return parts_from(held["pillar_parts_of"][varied])
	LapSpy_wall_kits.lap("wall_kits:135")
	return parts_from(held.get("pillar_parts"))

static func look_pillar_parts(look: String) -> PackedStringArray:
	LapSpy_wall_kits.lap("wall_kits:138")
	return parts_from(LOOK_PILLARS.get(look))

static func course_of(kit: String, piece: String) -> String:
	LapSpy_wall_kits.lap("wall_kits:141")
	var file: String = str((row(kit).get("course", {}) as Dictionary).get(piece, ""))
	LapSpy_wall_kits.lap("wall_kits:142")
	return "" if file.is_empty() else kit_path(file)

static func own_colour(kit: String) -> bool:
	LapSpy_wall_kits.lap("wall_kits:145")
	return bool(row(kit).get("own_colour", false))

static func hangs_leaf(kit: String) -> bool:
	LapSpy_wall_kits.lap("wall_kits:148")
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
	LapSpy_wall_kits.lap("wall_kits:161")
	if not entry is Dictionary:
		LapSpy_wall_kits.lap("wall_kits:162")
		return null
	LapSpy_wall_kits.lap("wall_kits:163")
	var given: Dictionary = entry
	LapSpy_wall_kits.lap("wall_kits:164")
	if given.has("leaf"):
		LapSpy_wall_kits.lap("wall_kits:165")
		given = (table()["leaves"] as Dictionary).get(str(given["leaf"]), {})
	LapSpy_wall_kits.lap("wall_kits:166")
	var file: String = str(given.get("file", ""))
	LapSpy_wall_kits.lap("wall_kits:167")
	var native: Variant = given.get("size")
	LapSpy_wall_kits.lap("wall_kits:168")
	if file.is_empty() or not native is Array or (native as Array).size() != 3:
		LapSpy_wall_kits.lap("wall_kits:169")
		return null
	LapSpy_wall_kits.lap("wall_kits:170")
	var sides: Array = native
	LapSpy_wall_kits.lap("wall_kits:171")
	var size := Vector3(sides[0], sides[1], sides[2])
	LapSpy_wall_kits.lap("wall_kits:172")
	if size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
		LapSpy_wall_kits.lap("wall_kits:173")
		return null
	LapSpy_wall_kits.lap("wall_kits:174")
	var leaf := Leaf.new()
	LapSpy_wall_kits.lap("wall_kits:175")
	leaf.path = kit_path(file)
	LapSpy_wall_kits.lap("wall_kits:176")
	leaf.size = size
	LapSpy_wall_kits.lap("wall_kits:177")
	leaf.pair = bool(given.get("pair", false))
	LapSpy_wall_kits.lap("wall_kits:178")
	leaf.single = bool(given.get("single", false))
	LapSpy_wall_kits.lap("wall_kits:179")
	return leaf

const PLAIN: String = "wall"

static func variant(kit: String, piece: String, key: String) -> String:
	LapSpy_wall_kits.lap("wall_kits:184")
	var files: Array = variants_of(kit, piece)
	LapSpy_wall_kits.lap("wall_kits:185")
	if files.is_empty() or key.is_empty():
		LapSpy_wall_kits.lap("wall_kits:186")
		return ""
	LapSpy_wall_kits.lap("wall_kits:187")
	if piece != "wall_detail":
		LapSpy_wall_kits.lap("wall_kits:188")
		return str(files[mixed(key) % files.size()])
	LapSpy_wall_kits.lap("wall_kits:189")
	var share: float = float(row(kit).get("detail_share", varied_share()))
	LapSpy_wall_kits.lap("wall_kits:190")
	if float(mixed(key + ":share") % 1000) >= 1000.0 * share / varied_share():
		LapSpy_wall_kits.lap("wall_kits:191")
		return PLAIN
	LapSpy_wall_kits.lap("wall_kits:192")
	var cut: int = key.rfind(":")
	LapSpy_wall_kits.lap("wall_kits:193")
	var along: int = floori(float(key.substr(cut + 1)) / 4.0) if cut >= 0 else 0
	LapSpy_wall_kits.lap("wall_kits:194")
	return str(files[posmod(mixed(key.left(maxi(cut, 0))) + along, files.size())])

static func stone_leaf(kit: String) -> bool:
	LapSpy_wall_kits.lap("wall_kits:197")
	return str(row(kit).get("leaf", "base")) == "stone"

const LOOK_PILLARS: Dictionary = {"timber": {"foot": "../house_parts/bree/post-foot", "shaft": "../house_parts/bree/post-shaft", "head": "../house_parts/bree/post-head"},
	"logs": {"foot": "../house_parts/bree/post-foot", "shaft": "../house_parts/bree/post-shaft", "head": "../house_parts/bree/post-head"}}

static func leaf_of(kit: String, name: String = "", gate: String = "") -> WallKits.Leaf:
	LapSpy_wall_kits.lap("wall_kits:203")
	var held: Dictionary = row(kit)
	LapSpy_wall_kits.lap("wall_kits:204")
	var made_for: Dictionary = TypedRead.dict(held, "gate_leaves")
	LapSpy_wall_kits.lap("wall_kits:205")
	if made_for.has(gate):
		LapSpy_wall_kits.lap("wall_kits:206")
		return WallKits.leaf_from(made_for[gate])
	LapSpy_wall_kits.lap("wall_kits:207")
	var said: String = name.to_lower()
	LapSpy_wall_kits.lap("wall_kits:208")
	if not said.is_empty():
		LapSpy_wall_kits.lap("wall_kits:209")
		for entry: Variant in held.get("named_leaves", []):
			LapSpy_wall_kits.lap("wall_kits:210")
			for word: Variant in (entry as Dictionary).get("has", []):
				LapSpy_wall_kits.lap("wall_kits:211")
				if said.contains(str(word)):
					LapSpy_wall_kits.lap("wall_kits:212")
					var named: WallKits.Leaf = WallKits.leaf_from(entry)
					LapSpy_wall_kits.lap("wall_kits:213")
					return named if named != null else WallKits.leaf_from(held.get("own_leaf"))
	LapSpy_wall_kits.lap("wall_kits:214")
	return WallKits.leaf_from(held.get("own_leaf"))

static func mixed(text: String) -> int:
	LapSpy_wall_kits.lap("wall_kits:217")
	var stirred: int = (text.hash() * 2654435761) & 0xffffffff
	LapSpy_wall_kits.lap("wall_kits:218")
	return (stirred ^ (stirred >> 15)) & 0x7fffffff

static func parts_from(entry: Variant) -> PackedStringArray:
	LapSpy_wall_kits.lap("wall_kits:221")
	var found: PackedStringArray = []
	LapSpy_wall_kits.lap("wall_kits:222")
	if entry is Dictionary:
		LapSpy_wall_kits.lap("wall_kits:223")
		for part: String in WallKits.PILLAR_PARTS:
			LapSpy_wall_kits.lap("wall_kits:224")
			if str((entry as Dictionary).get(part, "")).is_empty():
				LapSpy_wall_kits.lap("wall_kits:225")
				return PackedStringArray()
			LapSpy_wall_kits.lap("wall_kits:226")
			found.append(WallKits.kit_path(str(entry[part])))
	LapSpy_wall_kits.lap("wall_kits:227")
	return found

static func variants_of(kit: String, piece: String) -> Array:
	LapSpy_wall_kits.lap("wall_kits:230")
	return (row(kit).get("variants", {}) as Dictionary).get(piece, [])

const DEFAULT_FAMILY: String = "natural"

const CAVE_ROOT: String = "res://assets/%s/%s.glb"

static func available(family: String = DEFAULT_FAMILY) -> bool:
	LapSpy_wall_kits.lap("wall_kits:237")
	return ResourceLoader.exists(path_of(stand_in(family), "wall"))

static func under_roof(kit: String) -> String:
	LapSpy_wall_kits.lap("wall_kits:240")
	return str((table()["roofed"] as Dictionary).get(kit, kit))

static func face_kit(own: String, across_roofed: bool) -> String:
	LapSpy_wall_kits.lap("wall_kits:243")
	var instead: String = str(row(own).get("beside_roof", ""))
	LapSpy_wall_kits.lap("wall_kits:244")
	return instead if across_roofed and not instead.is_empty() else own

static func side_kit(a: String, a_roofed: bool, b: String, b_roofed: bool) -> String:
	LapSpy_wall_kits.lap("wall_kits:247")
	var first: String = face_kit(a, b_roofed)
	LapSpy_wall_kits.lap("wall_kits:248")
	var second: String = face_kit(b, a_roofed)
	LapSpy_wall_kits.lap("wall_kits:249")
	if first.is_empty() or second.is_empty():
		LapSpy_wall_kits.lap("wall_kits:250")
		return first + second
	LapSpy_wall_kits.lap("wall_kits:251")
	return first if first < second else second

static func outside_kit(kit: String) -> String:
	LapSpy_wall_kits.lap("wall_kits:254")
	return str(row(kit).get("outside", kit))

static func inside_kit(kit: String) -> String:
	LapSpy_wall_kits.lap("wall_kits:257")
	return str(row(kit).get("inside", ""))

static func is_inside(kit: String) -> bool:
	LapSpy_wall_kits.lap("wall_kits:260")
	if kit.is_empty():
		LapSpy_wall_kits.lap("wall_kits:261")
		return false
	LapSpy_wall_kits.lap("wall_kits:262")
	for held: Variant in kits().values():
		LapSpy_wall_kits.lap("wall_kits:263")
		if held is Dictionary and str((held as Dictionary).get("inside", "")) == kit:
			LapSpy_wall_kits.lap("wall_kits:264")
			return true
	LapSpy_wall_kits.lap("wall_kits:265")
	return false

static func paired_face(faces: Dictionary) -> String:
	LapSpy_wall_kits.lap("wall_kits:268")
	for key: String in ["a", "b"]:
		LapSpy_wall_kits.lap("wall_kits:269")
		var face: Dictionary = TypedRead.dict(faces, key)
		LapSpy_wall_kits.lap("wall_kits:270")
		if not face.is_empty() and not bool(face.get("inner", false)) and not inside_kit(str(face.get("kit", ""))).is_empty():
			LapSpy_wall_kits.lap("wall_kits:271")
			return key
	LapSpy_wall_kits.lap("wall_kits:272")
	for key: String in ["a", "b"]:
		LapSpy_wall_kits.lap("wall_kits:273")
		var face: Dictionary = TypedRead.dict(faces, key)
		LapSpy_wall_kits.lap("wall_kits:274")
		if not face.is_empty() and not bool(face.get("inner", false)) and is_inside(str(face.get("kit", ""))):
			LapSpy_wall_kits.lap("wall_kits:275")
			return key
	LapSpy_wall_kits.lap("wall_kits:276")
	return ""
