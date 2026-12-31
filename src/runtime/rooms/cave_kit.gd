class_name CaveKit
extends RefCounted
const LapSpy_cave_kit = preload("res://tools/lap_spy.gd")

const PIECES: Array[String] = [
	"wall", "wall_half", "wall_detail", "corner", "pillar", "spur", "rubble", "shelf", "stairs",
	"gate", "gate_hewn", "gate_open", "gate_small", "gate_carved", "gate_rock",
]

const FACE_DEPTH: float = 0.5

const WALL_DEPTH: float = 2.16

const STAIRS_RISE: float = 8.6
const STAIRS_WIDTH: float = 4.0
const STAIRS_DEPTH: float = 8.0

const SEGMENT: float = 4.0

static var _cache: Dictionary[String, Mesh] = {}
const FILE_KEY: String = "cave_file:"
const OPEN_KEY: String = "cave_open:"

static func path_of(piece: String, family: String) -> String:
	LapSpy_cave_kit.lap("cave_kit:24")
	if piece not in PIECES:
		LapSpy_cave_kit.lap("cave_kit:25")
		return ""
	LapSpy_cave_kit.lap("cave_kit:26")
	var stand: String = WallKits.stand_in(family)
	LapSpy_cave_kit.lap("cave_kit:27")
	if WallKits.has_piece(stand, piece):
		LapSpy_cave_kit.lap("cave_kit:28")
		return WallKits.path_of(stand, piece)
	LapSpy_cave_kit.lap("cave_kit:29")
	if piece.begins_with("gate_"):
		LapSpy_cave_kit.lap("cave_kit:30")
		return WallKits.path_of(stand, "gate")
	LapSpy_cave_kit.lap("cave_kit:31")
	return WallKits.path_of(stand, "corner") if piece == "spur" else ""

static func mesh(piece: String, family: String = WallKits.DEFAULT_FAMILY, kit: String = "", at: String = "") -> Mesh:
	LapSpy_cave_kit.lap("cave_kit:34")
	if not at.is_empty() and not kit.is_empty() and WallKits.stands_on(kit, family):
		LapSpy_cave_kit.lap("cave_kit:35")
		var file: String = WallKits.variant(kit, piece, at)
		LapSpy_cave_kit.lap("cave_kit:36")
		if file == WallKits.PLAIN:
			LapSpy_cave_kit.lap("cave_kit:37")
			return mesh(WallKits.PLAIN, family, kit)
		LapSpy_cave_kit.lap("cave_kit:38")
		if not file.is_empty():
			LapSpy_cave_kit.lap("cave_kit:39")
			var varied: Mesh = loaded("%s/%s/%s" % [kit, piece, file], WallKits.kit_path(file))
			LapSpy_cave_kit.lap("cave_kit:40")
			if varied != null:
				LapSpy_cave_kit.lap("cave_kit:41")
				return varied
	LapSpy_cave_kit.lap("cave_kit:42")
	if not kit.is_empty() and WallKits.stands_on(kit, family) and WallKits.has_piece(kit, piece):
		LapSpy_cave_kit.lap("cave_kit:43")
		var own: Mesh = loaded(kit + "/" + piece, WallKits.path_of(kit, piece))
		LapSpy_cave_kit.lap("cave_kit:44")
		if own != null:
			LapSpy_cave_kit.lap("cave_kit:45")
			return own
	LapSpy_cave_kit.lap("cave_kit:46")
	return loaded(family + "/" + piece, path_of(piece, family))

static func loaded(key: String, path: String) -> Mesh:
	LapSpy_cave_kit.lap("cave_kit:49")
	if _cache.has(key):
		LapSpy_cave_kit.lap("cave_kit:50")
		return _cache[key]
	LapSpy_cave_kit.lap("cave_kit:51")
	if path.is_empty() or not ResourceLoader.exists(path):
		LapSpy_cave_kit.lap("cave_kit:52")
		return null
	LapSpy_cave_kit.lap("cave_kit:53")
	var owner: String = key.get_slice("/", 0)
	LapSpy_cave_kit.lap("cave_kit:54")
	var claimed: String = owner_of(ModelMeshes.found(FILE_KEY + path)) if ModelMeshes.has(FILE_KEY + path) else ""
	LapSpy_cave_kit.lap("cave_kit:55")
	var first: String = owner if claimed.is_empty() else claimed
	LapSpy_cave_kit.lap("cave_kit:56")
	var open: bool = key.ends_with("/gate_open") and not claimed.is_empty()
	LapSpy_cave_kit.lap("cave_kit:57")
	var made: String = (OPEN_KEY if open else FILE_KEY) + ("" if first == owner else owner + "|") + path
	LapSpy_cave_kit.lap("cave_kit:58")
	var found: Mesh = ModelMeshes.of(made, _file_mesh.bind(path, open or first != owner))
	LapSpy_cave_kit.lap("cave_kit:59")
	if found == null or ModelMeshes.is_stand_in(found):
		LapSpy_cave_kit.lap("cave_kit:60")
		return found
	LapSpy_cave_kit.lap("cave_kit:61")
	if Threads.main():
		LapSpy_cave_kit.lap("cave_kit:62")
		_cache[key] = found
	LapSpy_cave_kit.lap("cave_kit:63")
	return found

static func _file_mesh(path: String, copied: bool) -> Mesh:
	LapSpy_cave_kit.lap("cave_kit:66")
	var row: Dictionary = ImportedPieces.leveled_row(path)
	LapSpy_cave_kit.lap("cave_kit:67")
	var found: Mesh = NatureMeshes.from_scene(KitLoad.scene(path), row) if not row.is_empty() else _first_mesh(path, "*")
	LapSpy_cave_kit.lap("cave_kit:68")
	if found == null:
		LapSpy_cave_kit.lap("cave_kit:69")
		return null
	LapSpy_cave_kit.lap("cave_kit:70")
	return GpuReadback.copy(found) if copied else found

static func from_scene(scene: PackedScene, named: String = "*") -> Mesh:
	LapSpy_cave_kit.lap("cave_kit:73")
	if scene == null:
		LapSpy_cave_kit.lap("cave_kit:74")
		return null
	LapSpy_cave_kit.lap("cave_kit:75")
	var node: Node3D = scene.instantiate()
	LapSpy_cave_kit.lap("cave_kit:76")
	var found: Mesh = null
	LapSpy_cave_kit.lap("cave_kit:77")
	for child: Node in node.find_children(named, "MeshInstance3D", true, false):
		LapSpy_cave_kit.lap("cave_kit:78")
		found = (child as MeshInstance3D).mesh
		LapSpy_cave_kit.lap("cave_kit:79")
		break
	LapSpy_cave_kit.lap("cave_kit:80")
	node.free()
	LapSpy_cave_kit.lap("cave_kit:81")
	return found

static func _first_mesh(path: String, named: String) -> Mesh:
	LapSpy_cave_kit.lap("cave_kit:84")
	return from_scene(KitLoad.scene(path), named)

static func _add_preload(entries: Array[Array], seen: Dictionary[String, bool], key: String, path: String, named: String = "*") -> void:
	LapSpy_cave_kit.lap("cave_kit:87")
	if not path.is_empty() and not seen.has(key) and not _retired_file(path) and ResourceLoader.exists(path):
		LapSpy_cave_kit.lap("cave_kit:88")
		seen[key] = true
		LapSpy_cave_kit.lap("cave_kit:89")
		entries.append([key, path, named])

static func _retired_file(path: String) -> bool:
	LapSpy_cave_kit.lap("cave_kit:92")
	var file := path.simplify_path().trim_prefix("res://assets/")
	LapSpy_cave_kit.lap("cave_kit:93")
	if file.begins_with(WallKits.FOLDER):
		LapSpy_cave_kit.lap("cave_kit:94")
		return not file.begins_with("wallkits/eaves/")
	LapSpy_cave_kit.lap("cave_kit:95")
	return file.begins_with("cavekit/") or file.begins_with("dungeonkit/")

static func preload_entries() -> Array[Array]:
	LapSpy_cave_kit.lap("cave_kit:98")
	var entries: Array[Array] = []
	LapSpy_cave_kit.lap("cave_kit:99")
	var seen: Dictionary[String, bool] = {}
	LapSpy_cave_kit.lap("cave_kit:100")
	for family: String in WallKits.packs():
		LapSpy_cave_kit.lap("cave_kit:101")
		for piece: String in PIECES:
			LapSpy_cave_kit.lap("cave_kit:102")
			var path: String = path_of(piece, family)
			LapSpy_cave_kit.lap("cave_kit:103")
			_add_preload(entries, seen, FILE_KEY + path, path)
	LapSpy_cave_kit.lap("cave_kit:104")
	for kit: String in WallKits.kits():
		LapSpy_cave_kit.lap("cave_kit:105")
		var held: Dictionary = WallKits.row(kit)
		LapSpy_cave_kit.lap("cave_kit:106")
		for piece: String in TypedRead.dict_of(held.get("files", {})):
			LapSpy_cave_kit.lap("cave_kit:107")
			var path: String = WallKits.path_of(kit, piece)
			LapSpy_cave_kit.lap("cave_kit:108")
			_add_preload(entries, seen, FILE_KEY + path, path)
		LapSpy_cave_kit.lap("cave_kit:109")
		for list: Variant in TypedRead.dict_of(held.get("variants", {})).values():
			LapSpy_cave_kit.lap("cave_kit:110")
			if list is Array:
				LapSpy_cave_kit.lap("cave_kit:111")
				for file: Variant in list as Array:
					LapSpy_cave_kit.lap("cave_kit:112")
					var path: String = WallKits.kit_path(str(file))
					LapSpy_cave_kit.lap("cave_kit:113")
					_add_preload(entries, seen, FILE_KEY + path, path)
		LapSpy_cave_kit.lap("cave_kit:114")
		for path: String in WallKits.parts_from(held.get("pillar_parts")):
			LapSpy_cave_kit.lap("cave_kit:115")
			_add_preload(entries, seen, FILE_KEY + path, path)
		LapSpy_cave_kit.lap("cave_kit:116")
		for parts: Variant in TypedRead.dict_of(held.get("pillar_parts_of", {})).values():
			LapSpy_cave_kit.lap("cave_kit:117")
			for path: String in WallKits.parts_from(parts):
				LapSpy_cave_kit.lap("cave_kit:118")
				_add_preload(entries, seen, FILE_KEY + path, path)
		LapSpy_cave_kit.lap("cave_kit:119")
		for piece: String in TypedRead.dict_of(held.get("course", {})):
			LapSpy_cave_kit.lap("cave_kit:120")
			var path: String = WallKits.course_of(kit, piece)
			LapSpy_cave_kit.lap("cave_kit:121")
			_add_preload(entries, seen, FILE_KEY + path, path)
		LapSpy_cave_kit.lap("cave_kit:122")
		var own_leaf: WallKits.Leaf = WallKits.leaf_from(held.get("own_leaf"))
		LapSpy_cave_kit.lap("cave_kit:123")
		if own_leaf != null:
			LapSpy_cave_kit.lap("cave_kit:124")
			_add_preload(entries, seen, FILE_KEY + own_leaf.path, own_leaf.path)
		LapSpy_cave_kit.lap("cave_kit:125")
		for leaf_row: Variant in (held.get("named_leaves", []) as Array) + TypedRead.dict(held, "gate_leaves").values():
			LapSpy_cave_kit.lap("cave_kit:126")
			var named_leaf: WallKits.Leaf = WallKits.leaf_from(leaf_row)
			LapSpy_cave_kit.lap("cave_kit:127")
			if named_leaf != null:
				LapSpy_cave_kit.lap("cave_kit:128")
				_add_preload(entries, seen, FILE_KEY + named_leaf.path, named_leaf.path)
	LapSpy_cave_kit.lap("cave_kit:129")
	for parts: Variant in WallKits.LOOK_PILLARS.values():
		LapSpy_cave_kit.lap("cave_kit:130")
		for path: String in WallKits.parts_from(parts):
			LapSpy_cave_kit.lap("cave_kit:131")
			_add_preload(entries, seen, FILE_KEY + path, path)
	LapSpy_cave_kit.lap("cave_kit:132")
	for leaf_row: Variant in TypedRead.dict_of(WallKits.table().get("leaves", {})).values():
		LapSpy_cave_kit.lap("cave_kit:133")
		var leaf: WallKits.Leaf = WallKits.leaf_from(leaf_row)
		LapSpy_cave_kit.lap("cave_kit:134")
		if leaf != null:
			LapSpy_cave_kit.lap("cave_kit:135")
			_add_preload(entries, seen, FILE_KEY + leaf.path, leaf.path)
	LapSpy_cave_kit.lap("cave_kit:136")
	for piece: String in WAY_PIECES:
		LapSpy_cave_kit.lap("cave_kit:137")
		var path: String = WAY_ROOT % str(WAY_PIECES[piece])
		LapSpy_cave_kit.lap("cave_kit:138")
		_add_preload(entries, seen, FILE_KEY + path, path)
	LapSpy_cave_kit.lap("cave_kit:139")
	for path: String in KitStair.all_files():
		LapSpy_cave_kit.lap("cave_kit:140")
		_add_preload(entries, seen, FILE_KEY + path, path)
	LapSpy_cave_kit.lap("cave_kit:141")
	return entries

static func adopt(meshes: Dictionary) -> int:
	LapSpy_cave_kit.lap("cave_kit:144")
	var taken: int = 0
	LapSpy_cave_kit.lap("cave_kit:145")
	for key: String in meshes:
		LapSpy_cave_kit.lap("cave_kit:146")
		taken += 1 if ModelMeshes.adopt(key, meshes[key]) else 0
	LapSpy_cave_kit.lap("cave_kit:147")
	return taken

static func piece_of(found: Mesh) -> String:
	LapSpy_cave_kit.lap("cave_kit:150")
	if found == null:
		LapSpy_cave_kit.lap("cave_kit:151")
		return ""
	LapSpy_cave_kit.lap("cave_kit:152")
	return key_of(found).get_slice("/", 1)

static func owner_of(found: Mesh) -> String:
	LapSpy_cave_kit.lap("cave_kit:155")
	if found == null:
		LapSpy_cave_kit.lap("cave_kit:156")
		return ""
	LapSpy_cave_kit.lap("cave_kit:157")
	var key: String = key_of(found)
	LapSpy_cave_kit.lap("cave_kit:158")
	return key.get_slice("/", 0) if key.contains("/") else ""

static func key_of(found: Mesh) -> String:
	LapSpy_cave_kit.lap("cave_kit:161")
	var other: String = ""
	LapSpy_cave_kit.lap("cave_kit:162")
	for key: String in _cache:
		LapSpy_cave_kit.lap("cave_kit:163")
		if _cache[key] != found or key.begins_with(DRAWN_KEY) or key.begins_with(FILE_KEY):
			LapSpy_cave_kit.lap("cave_kit:164")
			continue
		LapSpy_cave_kit.lap("cave_kit:165")
		var owner: String = key.get_slice("/", 0)
		LapSpy_cave_kit.lap("cave_kit:166")
		if key.contains("/") and (WallKits.packs().has(owner) or (WallKits.has(owner) and (WallKits.has_piece(owner, key.get_slice("/", 1)) or key.get_slice("/", 1).begins_with("pillar_")))):
			LapSpy_cave_kit.lap("cave_kit:167")
			return key
		LapSpy_cave_kit.lap("cave_kit:168")
		if other.is_empty():
			LapSpy_cave_kit.lap("cave_kit:169")
			other = key
	LapSpy_cave_kit.lap("cave_kit:170")
	return other

const DRAWN_KEY: String = "side_"

static func family_of(found: Mesh) -> String:
	LapSpy_cave_kit.lap("cave_kit:175")
	var owner: String = owner_of(found)
	LapSpy_cave_kit.lap("cave_kit:176")
	return WallKits.base(owner) if WallKits.has(owner) else owner

static func kit_of(found: Mesh) -> String:
	LapSpy_cave_kit.lap("cave_kit:179")
	var owner: String = owner_of(found)
	LapSpy_cave_kit.lap("cave_kit:180")
	return owner if WallKits.has(owner) else ""

static func pillar_parts(kit: String, key: String = "") -> Array[Mesh]:
	LapSpy_cave_kit.lap("cave_kit:183")
	return parts_loaded(kit, WallKits.pillar_parts(kit, key))

static func look_pillar_parts(look: String) -> Array[Mesh]:
	LapSpy_cave_kit.lap("cave_kit:186")
	return parts_loaded(look, WallKits.look_pillar_parts(look))

static func parts_loaded(owner: String, paths: PackedStringArray) -> Array[Mesh]:
	LapSpy_cave_kit.lap("cave_kit:189")
	var found: Array[Mesh] = []
	LapSpy_cave_kit.lap("cave_kit:190")
	for index: int in range(paths.size()):
		LapSpy_cave_kit.lap("cave_kit:191")
		var part: Mesh = loaded("%s/pillar_%s/%s" % [owner, WallKits.PILLAR_PARTS[index], paths[index].get_file()], paths[index])
		LapSpy_cave_kit.lap("cave_kit:192")
		if part == null:
			LapSpy_cave_kit.lap("cave_kit:193")
			return []
		LapSpy_cave_kit.lap("cave_kit:194")
		found.append(part)
	LapSpy_cave_kit.lap("cave_kit:195")
	return found

static func course(kit: String, piece: String) -> Mesh:
	LapSpy_cave_kit.lap("cave_kit:198")
	var path: String = WallKits.course_of(kit, piece)
	LapSpy_cave_kit.lap("cave_kit:199")
	return null if path.is_empty() else loaded("%s/%s_course/%s" % [kit, piece, path.get_file()], path)

static func pillar_stack(parts: Array[Mesh], height: float) -> Array:
	LapSpy_cave_kit.lap("cave_kit:202")
	var stack: Array = []
	LapSpy_cave_kit.lap("cave_kit:203")
	if parts.size() != 3 or height <= 0.0:
		LapSpy_cave_kit.lap("cave_kit:204")
		return stack
	LapSpy_cave_kit.lap("cave_kit:205")
	var foot: float = parts[0].get_aabb().end.y
	LapSpy_cave_kit.lap("cave_kit:206")
	var shaft: float = parts[1].get_aabb().end.y
	LapSpy_cave_kit.lap("cave_kit:207")
	var head: float = parts[2].get_aabb().end.y
	LapSpy_cave_kit.lap("cave_kit:208")
	var between: float = height - foot - head
	LapSpy_cave_kit.lap("cave_kit:209")
	if between < 0.05 or shaft <= 0.01:
		LapSpy_cave_kit.lap("cave_kit:210")
		var squeeze: float = height / (foot + head)
		LapSpy_cave_kit.lap("cave_kit:211")
		return [[parts[0], 0.0, squeeze], [parts[2], foot * squeeze, squeeze]]
	LapSpy_cave_kit.lap("cave_kit:212")
	stack.append([parts[0], 0.0, 1.0])
	LapSpy_cave_kit.lap("cave_kit:213")
	var count: int = maxi(1, roundi(between / shaft))
	LapSpy_cave_kit.lap("cave_kit:214")
	for at: int in range(count):
		LapSpy_cave_kit.lap("cave_kit:215")
		stack.append([parts[1], foot + between * at / count, between / (count * shaft)])
	LapSpy_cave_kit.lap("cave_kit:216")
	stack.append([parts[2], height - head, 1.0])
	LapSpy_cave_kit.lap("cave_kit:217")
	return stack

static func facing(normal: Vector3) -> float:
	LapSpy_cave_kit.lap("cave_kit:220")
	return atan2(normal.x, normal.z)

static func segments(opening: bool, piece: String = "", wide: bool = false) -> Array[Dictionary]:
	LapSpy_cave_kit.lap("cave_kit:223")
	if not opening:
		LapSpy_cave_kit.lap("cave_kit:224")
		return [
			{"piece": "wall", "offset": -6.0, "scale": 1.0},
			{"piece": "wall", "offset": -2.0, "scale": 1.0},
			{"piece": "wall", "offset": 2.0, "scale": 1.0},
			{"piece": "wall", "offset": 6.0, "scale": 1.0},
		]
	LapSpy_cave_kit.lap("cave_kit:230")
	if not piece.is_empty():
		LapSpy_cave_kit.lap("cave_kit:231")
		return [
			{"piece": "wall", "offset": -6.0, "scale": 1.0},
			{"piece": "wall_half", "offset": -3.0, "scale": 1.0},
			{"piece": piece, "offset": 0.0, "scale": 1.0, "single": true},
			{"piece": "wall_half", "offset": 3.0, "scale": 1.0},
			{"piece": "wall", "offset": 6.0, "scale": 1.0},
		]
	LapSpy_cave_kit.lap("cave_kit:238")
	if wide:
		LapSpy_cave_kit.lap("cave_kit:239")
		return [
			{"piece": "wall", "offset": -6.0, "scale": 1.0},
			{"piece": "wall", "offset": 6.0, "scale": 1.0},
		]
	LapSpy_cave_kit.lap("cave_kit:243")
	return [
		{"piece": "wall", "offset": -6.0, "scale": 1.0},
		{"piece": "wall_half", "offset": -3.0, "scale": 1.0},
		{"piece": "wall_half", "offset": 3.0, "scale": 1.0},
		{"piece": "wall", "offset": 6.0, "scale": 1.0},
	]

const SLIVER: float = 1.0
static func segments_about(centre: float, width: float) -> Array[Dictionary]:
	LapSpy_cave_kit.lap("cave_kit:252")
	var result: Array[Dictionary] = []
	LapSpy_cave_kit.lap("cave_kit:253")
	var half: float = SEGMENT * 2.0
	LapSpy_cave_kit.lap("cave_kit:254")
	for end: float in [-1.0, 1.0]:
		LapSpy_cave_kit.lap("cave_kit:255")
		var outer: float = end * half
		LapSpy_cave_kit.lap("cave_kit:256")
		var inner: float = clampf(centre + end * width * 0.5, -half, half)
		LapSpy_cave_kit.lap("cave_kit:257")
		var left: float = absf(outer - inner)
		LapSpy_cave_kit.lap("cave_kit:258")
		var at: float = outer
		LapSpy_cave_kit.lap("cave_kit:259")
		while left >= SEGMENT - 0.001:
			LapSpy_cave_kit.lap("cave_kit:260")
			result.append({"piece": "wall", "offset": at - end * SEGMENT * 0.5, "scale": 1.0})
			LapSpy_cave_kit.lap("cave_kit:261")
			at -= end * SEGMENT
			LapSpy_cave_kit.lap("cave_kit:262")
			left -= SEGMENT
		LapSpy_cave_kit.lap("cave_kit:263")
		if left >= SEGMENT * 0.75:
			LapSpy_cave_kit.lap("cave_kit:264")
			result.append({"piece": "wall", "offset": at - end * left * 0.5, "scale": left / SEGMENT})
		elif left >= SLIVER:
			LapSpy_cave_kit.lap("cave_kit:266")
			result.append({"piece": "wall_half", "offset": at - end * left * 0.5, "scale": left / (SEGMENT * 0.5)})
	LapSpy_cave_kit.lap("cave_kit:267")
	return result

const WAY_ROOT: String = "res://assets/props/meshy-ways/%s.glb"
const WAY_PIECES: Dictionary = {
	"way_mouth": "Way_Cave_Mouth_Narrow",
	"way_mouth_wide": "Way_Cave_Mouth_Wide",
	"way_cleft": "Way_Cave_Cleft_Tall",
	"way_lintel": "Way_Rock_Lintel",
	"way_timber": "Way_Mine_Timber_Opening",
	"way_arch": "Way_Stone_Arch_Plain",
}

static func way_mesh(piece: String) -> Mesh:
	LapSpy_cave_kit.lap("cave_kit:280")
	if not WAY_PIECES.has(piece):
		LapSpy_cave_kit.lap("cave_kit:281")
		return null
	LapSpy_cave_kit.lap("cave_kit:282")
	return loaded("ways/" + piece, WAY_ROOT % str(WAY_PIECES[piece]))

const OPENING_STEP: float = 0.05

const OPENING_META: StringName = &"doorway_opening"
static func opening(mesh: Mesh) -> Dictionary:
	LapSpy_cave_kit.lap("cave_kit:288")
	if mesh == null:
		LapSpy_cave_kit.lap("cave_kit:289")
		return {}
	LapSpy_cave_kit.lap("cave_kit:290")
	if mesh.has_meta(OPENING_META):
		LapSpy_cave_kit.lap("cave_kit:291")
		return mesh.get_meta(OPENING_META)
	LapSpy_cave_kit.lap("cave_kit:292")
	var box: AABB = mesh.get_aabb()
	LapSpy_cave_kit.lap("cave_kit:293")
	var shape: TriangleMesh = GpuReadback.triangles(mesh)
	LapSpy_cave_kit.lap("cave_kit:294")
	var columns: int = maxi(1, ceili(box.size.x / OPENING_STEP))
	LapSpy_cave_kit.lap("cave_kit:295")
	var rows: int = maxi(1, ceili(box.size.y / OPENING_STEP))
	LapSpy_cave_kit.lap("cave_kit:296")
	var open: Dictionary[Vector2i, bool] = {}
	LapSpy_cave_kit.lap("cave_kit:297")
	for row: int in range(rows):
		LapSpy_cave_kit.lap("cave_kit:298")
		for column: int in range(columns):
			LapSpy_cave_kit.lap("cave_kit:299")
			var at := Vector3(box.position.x + (column + 0.5) * OPENING_STEP, box.position.y + (row + 0.5) * OPENING_STEP, box.position.z - 1.0)
			LapSpy_cave_kit.lap("cave_kit:300")
			if shape == null or shape.intersect_ray(at, Vector3.BACK).is_empty():
				LapSpy_cave_kit.lap("cave_kit:301")
				open[Vector2i(column, row)] = true
	LapSpy_cave_kit.lap("cave_kit:302")
	var found: Dictionary = {}
	LapSpy_cave_kit.lap("cave_kit:303")
	var cells: Dictionary[Vector2i, bool] = doorway_cells(open, columns, rows)
	LapSpy_cave_kit.lap("cave_kit:304")
	if not cells.is_empty():
		LapSpy_cave_kit.lap("cave_kit:305")
		var half: float = 0.0
		LapSpy_cave_kit.lap("cave_kit:306")
		var low: int = rows
		LapSpy_cave_kit.lap("cave_kit:307")
		var high: int = -1
		LapSpy_cave_kit.lap("cave_kit:308")
		for cell: Vector2i in cells:
			LapSpy_cave_kit.lap("cave_kit:309")
			half = maxf(half, absf(box.position.x + (cell.x + 0.5) * OPENING_STEP) + OPENING_STEP * 0.5)
			LapSpy_cave_kit.lap("cave_kit:310")
			low = mini(low, cell.y)
			LapSpy_cave_kit.lap("cave_kit:311")
			high = maxi(high, cell.y)
		LapSpy_cave_kit.lap("cave_kit:312")
		found = {"half": half, "top": box.position.y + (high + 1) * OPENING_STEP, "foot": box.position.y + low * OPENING_STEP}
	LapSpy_cave_kit.lap("cave_kit:313")
	mesh.set_meta(OPENING_META, found)
	LapSpy_cave_kit.lap("cave_kit:314")
	return found

static func doorway_cells(open: Dictionary[Vector2i, bool], columns: int, rows: int) -> Dictionary[Vector2i, bool]:
	LapSpy_cave_kit.lap("cave_kit:317")
	var cells: Dictionary[Vector2i, bool] = {}
	LapSpy_cave_kit.lap("cave_kit:318")
	var middle: int = columns / 2
	LapSpy_cave_kit.lap("cave_kit:319")
	var row: int = 0
	LapSpy_cave_kit.lap("cave_kit:320")
	while row < maxi(rows / 4, 1) and not open.has(Vector2i(middle, row)):
		LapSpy_cave_kit.lap("cave_kit:321")
		row += 1
	LapSpy_cave_kit.lap("cave_kit:322")
	while open.has(Vector2i(middle, row)):
		LapSpy_cave_kit.lap("cave_kit:323")
		var left: int = middle
		LapSpy_cave_kit.lap("cave_kit:324")
		while open.has(Vector2i(left - 1, row)):
			LapSpy_cave_kit.lap("cave_kit:325")
			left -= 1
		LapSpy_cave_kit.lap("cave_kit:326")
		var right: int = middle
		LapSpy_cave_kit.lap("cave_kit:327")
		while open.has(Vector2i(right + 1, row)):
			LapSpy_cave_kit.lap("cave_kit:328")
			right += 1
		LapSpy_cave_kit.lap("cave_kit:329")
		if left > 0 and right < columns - 1:
			LapSpy_cave_kit.lap("cave_kit:330")
			for column: int in range(left, right + 1):
				LapSpy_cave_kit.lap("cave_kit:331")
				cells[Vector2i(column, row)] = true
		LapSpy_cave_kit.lap("cave_kit:332")
		row += 1
	LapSpy_cave_kit.lap("cave_kit:333")
	return cells

static func kit_leaf(kit: String, name: String = "") -> Mesh:
	LapSpy_cave_kit.lap("cave_kit:336")
	var own: WallKits.Leaf = WallKits.leaf_of(kit, name)
	LapSpy_cave_kit.lap("cave_kit:337")
	return loaded("%s/leaf/%s" % [kit, own.path.get_file()], own.path) if own != null else null

static func leaf_fit(door: Mesh, size: Vector2, thickness: float) -> Transform3D:
	LapSpy_cave_kit.lap("cave_kit:340")
	var bounds: AABB = door.get_aabb()
	LapSpy_cave_kit.lap("cave_kit:341")
	var stretch := Vector3(size.x / maxf(bounds.size.x, 0.01), size.y / maxf(bounds.size.y, 0.01), thickness / maxf(bounds.size.z, 0.01))
	LapSpy_cave_kit.lap("cave_kit:342")
	return Transform3D(Basis.from_scale(stretch), Vector3(-bounds.get_center().x * stretch.x, -bounds.position.y * stretch.y, -bounds.position.z * stretch.z))

static func door_leaf(stony: bool = false) -> Mesh:
	LapSpy_cave_kit.lap("cave_kit:345")
	var plain: WallKits.Leaf = WallKits.plain_leaf(stony)
	LapSpy_cave_kit.lap("cave_kit:346")
	return loaded("plain/leaf/%s" % plain.path.get_file(), plain.path)
