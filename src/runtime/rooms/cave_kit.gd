class_name CaveKit
extends RefCounted

const PIECES: Dictionary = {
	"wall": WallKits.WALL_FILE,
	"wall_half": "template-wall-half",
	"wall_detail": "template-wall-detail-a",
	"corner": "template-wall-corner",
	"pillar": "template-detail",
	"rubble": "template-floor-detail",
	"shelf": "template-floor-layer-raised",
	"gate": "gate",
	"gate_hewn": "gate",
	"gate_open": "gate-open",
	"gate_small": "gate-small",
	"gate_carved": "gate-carved",
	"gate_rock": "gate-rock",
	"stairs": "stairs",
}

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
	var file: String = str(PIECES.get(piece, ""))
	if file.is_empty():
		return ""
	var stand: String = WallKits.stand_in(family)
	for own: String in [piece, "gate" if file.begins_with("gate") else piece]:
		if WallKits.has_piece(stand, own):
			return WallKits.path_of(stand, own)
	var pack: String = str(WallKits.packs().get(family, WallKits.packs()[WallKits.DEFAULT_FAMILY]))
	return WallKits.CAVE_ROOT % [pack, file]

static func mesh(piece: String, family: String = WallKits.DEFAULT_FAMILY, kit: String = "", at: String = "") -> Mesh:
	if not at.is_empty() and not kit.is_empty() and WallKits.stands_on(kit, family):
		var file: String = WallKits.variant(kit, piece, at)
		if file == WallKits.PLAIN:
			return mesh(WallKits.PLAIN, family, kit)
		if not file.is_empty():
			var varied: Mesh = loaded("%s/%s/%s" % [kit, piece, file], WallKits.kit_path(file))
			if varied != null:
				return varied
	if not kit.is_empty() and WallKits.stands_on(kit, family) and WallKits.has_piece(kit, piece):
		var own: Mesh = loaded(kit + "/" + piece, WallKits.path_of(kit, piece))
		if own != null:
			return own
	return loaded(family + "/" + piece, path_of(piece, family))

static func loaded(key: String, path: String) -> Mesh:
	if _cache.has(key):
		return _cache[key]
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var owner: String = key.get_slice("/", 0)
	var claimed: String = owner_of(ModelMeshes.found(FILE_KEY + path)) if ModelMeshes.has(FILE_KEY + path) else ""
	var first: String = owner if claimed.is_empty() else claimed
	var open: bool = key.ends_with("/gate_open") and not claimed.is_empty()
	var made: String = (OPEN_KEY if open else FILE_KEY) + ("" if first == owner else owner + "|") + path
	var found: Mesh = ModelMeshes.of(made, _file_mesh.bind(path, open or first != owner))
	if found == null or ModelMeshes.is_stand_in(found):
		return found
	if Threads.main():
		_cache[key] = found
	return found

static func _file_mesh(path: String, copied: bool) -> Mesh:
	var row: Dictionary = ImportedPieces.leveled_row(path)
	var found: Mesh = NatureMeshes.from_scene(KitLoad.scene(path), row) if not row.is_empty() else _first_mesh(path, "*")
	if found == null:
		return null
	return GpuReadback.copy(found) if copied else found

static func from_scene(scene: PackedScene, named: String = "*") -> Mesh:
	if scene == null:
		return null
	var node: Node3D = scene.instantiate()
	var found: Mesh = null
	for child: Node in node.find_children(named, "MeshInstance3D", true, false):
		found = (child as MeshInstance3D).mesh
		break
	node.free()
	return found

static func _first_mesh(path: String, named: String) -> Mesh:
	return from_scene(KitLoad.scene(path), named)

static func _add_preload(entries: Array[Array], seen: Dictionary[String, bool], key: String, path: String, named: String = "*") -> void:
	if not path.is_empty() and not seen.has(key) and ResourceLoader.exists(path):
		seen[key] = true
		entries.append([key, path, named])

static func _retired_file(own: Variant) -> bool:
	var file := WallKits.kit_file(str(own))
	if file.begins_with(WallKits.FOLDER):
		return not file.begins_with("wallkits/eaves/") and not file.begins_with("wallkits/low_walls/")
	return file.begins_with("cavekit/") or file.begins_with("dungeonkit/")

static func preload_entries() -> Array[Array]:
	var entries: Array[Array] = []
	var seen: Dictionary[String, bool] = {}
	for family: String in WallKits.packs():
		for piece: String in PIECES:
			var path: String = path_of(piece, family)
			_add_preload(entries, seen, FILE_KEY + path, path)
	for kit: String in WallKits.kits():
		var held: Dictionary = WallKits.row(kit)
		var files := TypedRead.dict(held, "files")
		if files.values().any(_retired_file):
			continue
		for piece: String in files:
			var path: String = WallKits.path_of(kit, piece)
			_add_preload(entries, seen, FILE_KEY + path, path)
		for list: Variant in TypedRead.dict_of(held.get("variants", {})).values():
			if list is Array:
				for file: Variant in list as Array:
					var path: String = WallKits.kit_path(str(file))
					_add_preload(entries, seen, FILE_KEY + path, path)
		for path: String in WallKits.parts_from(held.get("pillar_parts")):
			_add_preload(entries, seen, FILE_KEY + path, path)
		for parts: Variant in TypedRead.dict_of(held.get("pillar_parts_of", {})).values():
			for path: String in WallKits.parts_from(parts):
				_add_preload(entries, seen, FILE_KEY + path, path)
		for piece: String in TypedRead.dict_of(held.get("course", {})):
			var path: String = WallKits.course_of(kit, piece)
			_add_preload(entries, seen, FILE_KEY + path, path)
		var own_leaf: WallKits.Leaf = WallKits.leaf_from(held.get("own_leaf"))
		if own_leaf != null:
			_add_preload(entries, seen, FILE_KEY + own_leaf.path, own_leaf.path)
		for leaf_row: Variant in (held.get("named_leaves", []) as Array) + TypedRead.dict(held, "gate_leaves").values():
			var named_leaf: WallKits.Leaf = WallKits.leaf_from(leaf_row)
			if named_leaf != null:
				_add_preload(entries, seen, FILE_KEY + named_leaf.path, named_leaf.path)
	for parts: Variant in WallKits.LOOK_PILLARS.values():
		for path: String in WallKits.parts_from(parts):
			_add_preload(entries, seen, FILE_KEY + path, path)
	for leaf_row: Variant in TypedRead.dict_of(WallKits.table().get("leaves", {})).values():
		var leaf: WallKits.Leaf = WallKits.leaf_from(leaf_row)
		if leaf != null:
			_add_preload(entries, seen, FILE_KEY + leaf.path, leaf.path)
	for piece: String in WAY_PIECES:
		var path: String = WAY_ROOT % str(WAY_PIECES[piece])
		_add_preload(entries, seen, FILE_KEY + path, path)
	for path: String in KitStair.all_files():
		_add_preload(entries, seen, FILE_KEY + path, path)
	return entries

static func adopt(meshes: Dictionary) -> int:
	var taken: int = 0
	for key: String in meshes:
		taken += 1 if ModelMeshes.adopt(key, meshes[key]) else 0
	return taken

static func piece_of(found: Mesh) -> String:
	if found == null:
		return ""
	return key_of(found).get_slice("/", 1)

static func owner_of(found: Mesh) -> String:
	if found == null:
		return ""
	var key: String = key_of(found)
	return key.get_slice("/", 0) if key.contains("/") else ""

static func key_of(found: Mesh) -> String:
	var other: String = ""
	for key: String in _cache:
		if _cache[key] != found or key.begins_with(DRAWN_KEY) or key.begins_with(FILE_KEY):
			continue
		var owner: String = key.get_slice("/", 0)
		if key.contains("/") and (WallKits.packs().has(owner) or (WallKits.has(owner) and (WallKits.has_piece(owner, key.get_slice("/", 1)) or key.get_slice("/", 1).begins_with("pillar_")))):
			return key
		if other.is_empty():
			other = key
	return other

const DRAWN_KEY: String = "side_"

static func family_of(found: Mesh) -> String:
	var owner: String = owner_of(found)
	return WallKits.base(owner) if WallKits.has(owner) else owner

static func kit_of(found: Mesh) -> String:
	var owner: String = owner_of(found)
	return owner if WallKits.has(owner) else ""

static func pillar_parts(kit: String, key: String = "") -> Array[Mesh]:
	return parts_loaded(kit, WallKits.pillar_parts(kit, key))

static func look_pillar_parts(look: String) -> Array[Mesh]:
	return parts_loaded(look, WallKits.look_pillar_parts(look))

static func parts_loaded(owner: String, paths: PackedStringArray) -> Array[Mesh]:
	var found: Array[Mesh] = []
	for index: int in range(paths.size()):
		var part: Mesh = loaded("%s/pillar_%s/%s" % [owner, WallKits.PILLAR_PARTS[index], paths[index].get_file()], paths[index])
		if part == null:
			return []
		found.append(part)
	return found

static func course(kit: String, piece: String) -> Mesh:
	var path: String = WallKits.course_of(kit, piece)
	return null if path.is_empty() else loaded("%s/%s_course/%s" % [kit, piece, path.get_file()], path)

static func pillar_stack(parts: Array[Mesh], height: float) -> Array:
	var stack: Array = []
	if parts.size() != 3 or height <= 0.0:
		return stack
	var foot: float = parts[0].get_aabb().end.y
	var shaft: float = parts[1].get_aabb().end.y
	var head: float = parts[2].get_aabb().end.y
	var between: float = height - foot - head
	if between < 0.05 or shaft <= 0.01:
		var squeeze: float = height / (foot + head)
		return [[parts[0], 0.0, squeeze], [parts[2], foot * squeeze, squeeze]]
	stack.append([parts[0], 0.0, 1.0])
	var count: int = maxi(1, roundi(between / shaft))
	for at: int in range(count):
		stack.append([parts[1], foot + between * at / count, between / (count * shaft)])
	stack.append([parts[2], height - head, 1.0])
	return stack

static func facing(normal: Vector3) -> float:
	return atan2(normal.x, normal.z)

static func segments(opening: bool, piece: String = "", wide: bool = false) -> Array[Dictionary]:
	if not opening:
		return [
			{"piece": "wall", "offset": -6.0, "scale": 1.0},
			{"piece": "wall", "offset": -2.0, "scale": 1.0},
			{"piece": "wall", "offset": 2.0, "scale": 1.0},
			{"piece": "wall", "offset": 6.0, "scale": 1.0},
		]
	if not piece.is_empty():
		return [
			{"piece": "wall", "offset": -6.0, "scale": 1.0},
			{"piece": "wall_half", "offset": -3.0, "scale": 1.0},
			{"piece": piece, "offset": 0.0, "scale": 1.0, "single": true},
			{"piece": "wall_half", "offset": 3.0, "scale": 1.0},
			{"piece": "wall", "offset": 6.0, "scale": 1.0},
		]
	if wide:
		return [
			{"piece": "wall", "offset": -6.0, "scale": 1.0},
			{"piece": "wall", "offset": 6.0, "scale": 1.0},
		]
	return [
		{"piece": "wall", "offset": -6.0, "scale": 1.0},
		{"piece": "wall_half", "offset": -3.0, "scale": 1.0},
		{"piece": "wall_half", "offset": 3.0, "scale": 1.0},
		{"piece": "wall", "offset": 6.0, "scale": 1.0},
	]

const SLIVER: float = 1.0
static func segments_about(centre: float, width: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var half: float = SEGMENT * 2.0
	for end: float in [-1.0, 1.0]:
		var outer: float = end * half
		var inner: float = clampf(centre + end * width * 0.5, -half, half)
		var left: float = absf(outer - inner)
		var at: float = outer
		while left >= SEGMENT - 0.001:
			result.append({"piece": "wall", "offset": at - end * SEGMENT * 0.5, "scale": 1.0})
			at -= end * SEGMENT
			left -= SEGMENT
		if left >= SEGMENT * 0.75:
			result.append({"piece": "wall", "offset": at - end * left * 0.5, "scale": left / SEGMENT})
		elif left >= SLIVER:
			result.append({"piece": "wall_half", "offset": at - end * left * 0.5, "scale": left / (SEGMENT * 0.5)})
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
	if not WAY_PIECES.has(piece):
		return null
	return loaded("ways/" + piece, WAY_ROOT % str(WAY_PIECES[piece]))

static func way_source(doorway: Dictionary) -> Dictionary:
	var file: String = str(doorway.get("file", ""))
	var piece: String = str(doorway.get("of", ""))
	if file.is_empty() or piece.is_empty():
		return {}
	var kit: String = str(doorway.get("kit", ""))
	if not kit.is_empty():
		return {"piece": piece, "family": WallKits.base(kit), "kit": kit, "file": file}
	if file.begins_with("house_parts/"):
		return {"piece": piece, "family": str(doorway.get("family", "")), "kit": "", "file": file}
	if file.begins_with("look/"):
		return {"piece": piece, "family": str(doorway.get("family", "")), "kit": ""}
	for pack_family: String in WallKits.packs():
		if file.get_slice("/", 0) == str(WallKits.packs()[pack_family]):
			return {"piece": piece, "family": pack_family, "kit": ""}
	return {}

const OPENING_STEP: float = 0.05

const OPENING_META: StringName = &"doorway_opening"
static func opening(mesh: Mesh) -> Dictionary:
	if mesh == null:
		return {}
	if mesh.has_meta(OPENING_META):
		return mesh.get_meta(OPENING_META)
	var box: AABB = mesh.get_aabb()
	var shape: TriangleMesh = GpuReadback.triangles(mesh)
	var columns: int = maxi(1, ceili(box.size.x / OPENING_STEP))
	var rows: int = maxi(1, ceili(box.size.y / OPENING_STEP))
	var open: Dictionary[Vector2i, bool] = {}
	for row: int in range(rows):
		for column: int in range(columns):
			var at := Vector3(box.position.x + (column + 0.5) * OPENING_STEP, box.position.y + (row + 0.5) * OPENING_STEP, box.position.z - 1.0)
			if shape == null or shape.intersect_ray(at, Vector3.BACK).is_empty():
				open[Vector2i(column, row)] = true
	var found: Dictionary = {}
	var cells: Dictionary[Vector2i, bool] = doorway_cells(open, columns, rows)
	if not cells.is_empty():
		var half: float = 0.0
		var low: int = rows
		var high: int = -1
		for cell: Vector2i in cells:
			half = maxf(half, absf(box.position.x + (cell.x + 0.5) * OPENING_STEP) + OPENING_STEP * 0.5)
			low = mini(low, cell.y)
			high = maxi(high, cell.y)
		found = {"half": half, "top": box.position.y + (high + 1) * OPENING_STEP, "foot": box.position.y + low * OPENING_STEP}
	mesh.set_meta(OPENING_META, found)
	return found

static func doorway_cells(open: Dictionary[Vector2i, bool], columns: int, rows: int) -> Dictionary[Vector2i, bool]:
	var cells: Dictionary[Vector2i, bool] = {}
	var middle: int = columns / 2
	var row: int = 0
	while row < maxi(rows / 4, 1) and not open.has(Vector2i(middle, row)):
		row += 1
	while open.has(Vector2i(middle, row)):
		var left: int = middle
		while open.has(Vector2i(left - 1, row)):
			left -= 1
		var right: int = middle
		while open.has(Vector2i(right + 1, row)):
			right += 1
		if left > 0 and right < columns - 1:
			for column: int in range(left, right + 1):
				cells[Vector2i(column, row)] = true
		row += 1
	return cells

static func kit_leaf(kit: String, name: String = "") -> Mesh:
	var own: WallKits.Leaf = WallKits.leaf_of(kit, name)
	return loaded("%s/leaf/%s" % [kit, own.path.get_file()], own.path) if own != null else null

static func leaf_fit(door: Mesh, size: Vector2, thickness: float) -> Transform3D:
	var bounds: AABB = door.get_aabb()
	var stretch := Vector3(size.x / maxf(bounds.size.x, 0.01), size.y / maxf(bounds.size.y, 0.01), thickness / maxf(bounds.size.z, 0.01))
	return Transform3D(Basis.from_scale(stretch), Vector3(-bounds.get_center().x * stretch.x, -bounds.position.y * stretch.y, -bounds.position.z * stretch.z))

static func door_leaf(stony: bool = false) -> Mesh:
	var plain: WallKits.Leaf = WallKits.plain_leaf(stony)
	return loaded("plain/leaf/%s" % plain.path.get_file(), plain.path)
