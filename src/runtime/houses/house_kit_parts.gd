class_name HouseKitParts
extends RefCounted
const LapSpy_house_kit_parts = preload("res://tools/lap_spy.gd")

const PATH: String = "res://data/house_kit/parts.json"
const ERRORS_PATH: String = "res://data/house_kit/level_errors.json"
const SHAPES: StringName = &"house_part_shapes"
const LEAST: float = 0.001
const FLUSH: float = 0.95
const BOLD_ALPHA: float = 0.5
const CORE_ALPHA: float = 0.9

enum Level { BOTH, FAR, RELIEF, FORM }

const LEVEL_ERRORS: Array[float] = [0.02, 0.045]


class Laid:
	extends RefCounted

	var material: String = ""
	var colour: String = ""
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var coords := PackedVector2Array()
	var tones := PackedColorArray()
	var index := PackedInt32Array()
	var bold := PackedInt32Array()
	var far := PackedInt32Array()
	var core := PackedInt32Array()
	var rows := PackedInt32Array()
	var alone: bool = false
	var only: String = ""
	var errors: Array[float] = LEVEL_ERRORS


class Fill:
	extends RefCounted

	var taken: Dictionary[int, Level] = {}
	var panes: Dictionary[int, Transform3D] = {}
	var laid: Array[Laid] = []
	var lanterns := PackedVector3Array()
	var waits := PackedStringArray()

	func take(rows: PackedInt32Array, parts: Array[Dictionary]) -> void:
		var level := HouseKitParts.level_of(parts)
		for at: int in rows:
			taken[at] = level

	func keep(part: Laid, rows: PackedInt32Array) -> void:
		part.rows = rows
		if taken[rows[0]] not in [Level.FAR, Level.FORM] and not part.alone:
			part.bold = PackedInt32Array()
		laid.append(part)


class Cut:
	extends RefCounted

	var shapes: Array[Dictionary] = []
	var far: Array[PackedInt32Array] = []
	var level: Level = Level.BOTH


class Piece:
	extends RefCounted

	var spec: Dictionary
	var size: Vector3
	var set_in: float
	var upright: bool
	var hold: Vector3
	var files: Array
	var surfaces: Dictionary
	var _part: String
	var _flat: bool
	var _cuts: Dictionary[String, Cut] = {}

	func _init(row: Dictionary, kit: Dictionary) -> void:
		spec = HouseKitParts.piece_for(row, kit)
		_part = TypedRead.text(row, "part")
		size = HouseKitParts.size_in(row, spec)
		var deep := TypedRead.num(TypedRead.dict(spec, "deep"), _part, size.z)
		set_in = (deep - size.z) * 0.5
		size.z = deep
		upright = TypedRead.flag(spec, "along") and size.y > size.x
		if upright:
			size = Vector3(size.y, size.x, size.z)
		var grow := TypedRead.num(spec, "grow") * 2.0
		size += Vector3(grow, 0.0, grow)
		hold = HouseKitParts.triple(TypedRead.arr(spec, "hold"))
		files = TypedRead.arr(spec, "files")
		surfaces = TypedRead.dict(spec, "surfaces")
		_flat = TypedRead.flag(spec, "along") and TypedRead.text(row, "role") == "detail"

	func posed(row: Dictionary) -> Transform3D:
		var pose := Transform3D(HouseKitParts.turn_of(row), HouseKitParts.point(row, "origin")).translated_local(Vector3(0.0, 0.0, set_in))
		return pose.rotated_local(Vector3.BACK, PI * 0.5) if upright else pose

	func drawn() -> bool:
		return not spec.is_empty() and not TypedRead.flag(spec, "hung")

	func cut_from(file: String, parts: Array[Dictionary]) -> Cut:
		if not _cuts.has(file):
			_cuts[file] = _cut(parts)
		return _cuts[file]

	func _cut(parts: Array[Dictionary]) -> Cut:
		var made := Cut.new()
		var far_surfaces := TypedRead.arr(spec, "far")
		made.level = HouseKitParts.level_of(parts, _flat, not far_surfaces.is_empty())
		for shape: Dictionary in parts:
			var bared := HouseKitParts.bare(shape, TypedRead.dict(spec, "hides"), _part)
			made.shapes.append(HouseKitParts.fitted(bared, HouseKitParts.triple(TypedRead.arr(spec, "made")), hold, size, TypedRead.flag(spec, "along")))
			made.far.append(HouseKitParts.facing_out(shape) if far_surfaces.has(shape["surface"]) else PackedInt32Array())
		return made


class Cuts:
	extends RefCounted

	var pieces: Dictionary[Array, Piece] = {}

	func piece(plan: Dictionary, row: Dictionary, kit: Dictionary) -> Piece:
		var key: Array = [plan.get("family"), plan.get("state"), row.get("part"), row.get("role"), row.get("size"), TypedRead.text(row, "key").get_file()]
		if not pieces.has(key):
			pieces[key] = Piece.new(row, kit)
		return pieces[key]


class Stock:
	extends RefCounted

	var live: bool
	var cuts: Cuts
	var parts: Dictionary[String, Array] = {}
	var solids: Dictionary[Array, Array] = {}
	var parts_short: Dictionary[String, bool] = {}
	var solids_short: Dictionary[Array, PrimitiveShape] = {}
	var in_memory: Dictionary[String, Resource] = {}
	var waits := PackedStringArray()
	var fetched_on_main: int = 0

	func _init(at_hand: bool = true, kept: Cuts = Cuts.new()) -> void:
		live = at_hand
		cuts = kept

	func part(file: String) -> Array[Dictionary]:
		var found: Array[Dictionary] = []
		if not parts.has(file):
			if not live:
				parts_short[file] = true
				return found
			fetch(file)
		found.assign(parts[file])
		return found

	func short_of(file: String) -> bool:
		return parts_short.has(file)

	func solid(row: Dictionary, size: Vector3) -> Array:
		var shape := PrimitiveShape.new(row, size)
		var key := shape.key()
		if not solids.has(key):
			if not live:
				solids_short[key] = shape
				return []
			solids[key] = GpuReadback.arrays(shape.mesh(), 0)
		return solids[key]

	func fetch(file: String) -> void:
		if Threads.main():
			fetched_on_main += 1
		KitLoad.open_scope()
		var kept := HouseKitParts.shapes(file)
		waits.append_array(KitLoad.close_scope())
		var own: Array[Dictionary] = []
		for shape: Dictionary in kept:
			own.append(shape if live else shape.duplicate())
		parts[file] = own

	func complete() -> bool:
		return parts_short.is_empty() and solids_short.is_empty()

	func files_there() -> bool:
		var there := true
		for file: String in parts_short:
			var path := TypedRead.text(HouseKitParts.table(), "folder") + file + ".glb"
			KitLoad.ask(path)
			if KitLoad.has(path):
				in_memory[file] = KitLoad.loaded(path)
			else:
				there = false
		return there

	func supply_all() -> void:
		while supply():
			pass

	func supply() -> bool:
		if not parts_short.is_empty():
			var file: String = parts_short.keys()[0]
			fetch(file)
			parts_short.erase(file)
			return true
		if not solids_short.is_empty():
			var key: Array = solids_short.keys()[0]
			solids[key] = GpuReadback.arrays(solids_short[key].mesh(), 0)
			solids_short.erase(key)
			return true
		return false


class PrimitiveShape:
	extends RefCounted

	var kind: String
	var apex: float
	var size: Vector3

	func _init(row: Dictionary, wanted: Vector3) -> void:
		kind = TypedRead.text(row, "shape", "box")
		apex = TypedRead.num(row, "apex", 0.5)
		size = wanted

	func key() -> Array:
		return [kind, apex, size]

	func mesh() -> PrimitiveMesh:
		if kind == "cylinder" or kind == "frustum":
			return ShapeLibrary.make_cylinder(size.x * 0.5, size.x * 0.5 * (apex if kind == "frustum" else 1.0), size.y, 12)
		if kind == "prism":
			var prism := PrismMesh.new()
			prism.size = size
			prism.left_to_right = apex
			return prism
		var box := BoxMesh.new()
		box.size = size
		return box


class Bay:
	extends RefCounted

	var anchor: int = -1
	var tails: Dictionary[String, PackedInt32Array] = {}


static func table() -> Dictionary:
	LapSpy_house_kit_parts.lap("house_kit_parts:250")
	return TypedRead.dict_of(JsonFile.fixed(PATH))


static func errors_for(part: String, level: String) -> Array[float]:
	LapSpy_house_kit_parts.lap("house_kit_parts:254")
	var parts := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(ERRORS_PATH)), "parts")
	LapSpy_house_kit_parts.lap("house_kit_parts:255")
	var recorded := TypedRead.arr(parts, part.trim_suffix("-" + level))
	LapSpy_house_kit_parts.lap("house_kit_parts:256")
	if recorded.is_empty():
		LapSpy_house_kit_parts.lap("house_kit_parts:257")
		return LEVEL_ERRORS
	LapSpy_house_kit_parts.lap("house_kit_parts:258")
	var errors: Array[float] = []
	LapSpy_house_kit_parts.lap("house_kit_parts:259")
	errors.assign(recorded)
	LapSpy_house_kit_parts.lap("house_kit_parts:260")
	return errors


static func kit_for(family: String, state: String) -> Dictionary:
	LapSpy_house_kit_parts.lap("house_kit_parts:264")
	var base := table()
	LapSpy_house_kit_parts.lap("house_kit_parts:265")
	var own := TypedRead.dict(TypedRead.dict(base, "families"), family)
	LapSpy_house_kit_parts.lap("house_kit_parts:266")
	if own.is_empty():
		LapSpy_house_kit_parts.lap("house_kit_parts:267")
		return base
	LapSpy_house_kit_parts.lap("house_kit_parts:268")
	var worn := TypedRead.dict(own, state) if not state.is_empty() else {}
	LapSpy_house_kit_parts.lap("house_kit_parts:269")
	var kit := base.duplicate(true)
	LapSpy_house_kit_parts.lap("house_kit_parts:270")
	var bays := TypedRead.dict(kit, "bays")
	LapSpy_house_kit_parts.lap("house_kit_parts:271")
	for held: Dictionary in [TypedRead.dict(bays, "slots"), TypedRead.dict(kit, "pieces"), TypedRead.dict(kit, "stacks")]:
		LapSpy_house_kit_parts.lap("house_kit_parts:272")
		for name: String in held.keys():
			LapSpy_house_kit_parts.lap("house_kit_parts:273")
			var slot := TypedRead.dict(held, name)
			LapSpy_house_kit_parts.lap("house_kit_parts:274")
			slot.merge(TypedRead.dict(own, name), true)
			LapSpy_house_kit_parts.lap("house_kit_parts:275")
			slot.merge(TypedRead.dict(worn, name), true)
	LapSpy_house_kit_parts.lap("house_kit_parts:276")
	return kit


static func kit_of(plan: Dictionary) -> Dictionary:
	LapSpy_house_kit_parts.lap("house_kit_parts:280")
	return kit_for(TypedRead.text(plan, "family"), TypedRead.text(plan, "state"))


static func point(row: Dictionary, field: String) -> Vector3:
	LapSpy_house_kit_parts.lap("house_kit_parts:284")
	return triple(TypedRead.arr(row, field))


static func triple(values: Array) -> Vector3:
	LapSpy_house_kit_parts.lap("house_kit_parts:288")
	if values.size() < 3:
		LapSpy_house_kit_parts.lap("house_kit_parts:289")
		return Vector3.ZERO
	LapSpy_house_kit_parts.lap("house_kit_parts:290")
	return Vector3(TypedRead.num_of(values[0]), TypedRead.num_of(values[1]), TypedRead.num_of(values[2]))


static func turn_of(row: Dictionary) -> Basis:
	LapSpy_house_kit_parts.lap("house_kit_parts:294")
	return Basis.from_euler(Vector3(deg_to_rad(TypedRead.num(row, "pitch")), deg_to_rad(TypedRead.num(row, "yaw")),
		deg_to_rad(TypedRead.num(row, "roll"))))


static func piece_mesh(spec: Dictionary) -> Mesh:
	LapSpy_house_kit_parts.lap("house_kit_parts:299")
	var files := TypedRead.arr(spec, "files")
	LapSpy_house_kit_parts.lap("house_kit_parts:300")
	return null if files.is_empty() else file_mesh(TypedRead.text_of(files.front()))


static func file_mesh(file: String) -> Mesh:
	LapSpy_house_kit_parts.lap("house_kit_parts:304")
	return CaveKit.loaded("house_parts/" + file, TypedRead.text(table(), "folder") + file + ".glb")


static func shapes(file: String) -> Array[Dictionary]:
	LapSpy_house_kit_parts.lap("house_kit_parts:308")
	var found: Array[Dictionary] = []
	LapSpy_house_kit_parts.lap("house_kit_parts:309")
	var mesh := file_mesh(file)
	LapSpy_house_kit_parts.lap("house_kit_parts:310")
	if mesh == null or ModelMeshes.is_stand_in(mesh):
		LapSpy_house_kit_parts.lap("house_kit_parts:311")
		return found
	LapSpy_house_kit_parts.lap("house_kit_parts:312")
	var kept := GpuReadback.shared(mesh, SHAPES)
	LapSpy_house_kit_parts.lap("house_kit_parts:313")
	if not kept.is_empty():
		LapSpy_house_kit_parts.lap("house_kit_parts:314")
		found.assign(kept)
		LapSpy_house_kit_parts.lap("house_kit_parts:315")
		return found
	LapSpy_house_kit_parts.lap("house_kit_parts:316")
	for surface: int in mesh.get_surface_count():
		LapSpy_house_kit_parts.lap("house_kit_parts:317")
		var material := mesh.surface_get_material(surface)
		LapSpy_house_kit_parts.lap("house_kit_parts:318")
		var shape := spread(GpuReadback.arrays(mesh, surface))
		LapSpy_house_kit_parts.lap("house_kit_parts:319")
		if material == null or shape.is_empty():
			LapSpy_house_kit_parts.lap("house_kit_parts:320")
			return []
		LapSpy_house_kit_parts.lap("house_kit_parts:321")
		shape["surface"] = material.resource_name
		LapSpy_house_kit_parts.lap("house_kit_parts:322")
		_complete(shape, file)
		LapSpy_house_kit_parts.lap("house_kit_parts:323")
		found.append(shape)
	LapSpy_house_kit_parts.lap("house_kit_parts:324")
	found.assign(GpuReadback.share(mesh, SHAPES, found.duplicate()))
	LapSpy_house_kit_parts.lap("house_kit_parts:325")
	return found


static func _complete(shape: Dictionary, file: String) -> void:
	LapSpy_house_kit_parts.lap("house_kit_parts:329")
	for spec: Dictionary in TypedRead.dict(table(), "pieces").values():
		LapSpy_house_kit_parts.lap("house_kit_parts:330")
		if not TypedRead.arr(spec, "files").has(file):
			LapSpy_house_kit_parts.lap("house_kit_parts:331")
			continue
		LapSpy_house_kit_parts.lap("house_kit_parts:332")
		if TypedRead.arr(spec, "far").has(shape["surface"]):
			LapSpy_house_kit_parts.lap("house_kit_parts:333")
			shape["outward"] = facing_out(shape)
		LapSpy_house_kit_parts.lap("house_kit_parts:334")
		var hides := TypedRead.dict(spec, "hides")
		LapSpy_house_kit_parts.lap("house_kit_parts:335")
		for part: String in TypedRead.arr(hides, "back") + TypedRead.arr(hides, "ends"):
			LapSpy_house_kit_parts.lap("house_kit_parts:336")
			var held := _bare_name(hides, part)
			LapSpy_house_kit_parts.lap("house_kit_parts:337")
			if not shape.has(held):
				LapSpy_house_kit_parts.lap("house_kit_parts:338")
				var out := bare(shape, hides, part)
				LapSpy_house_kit_parts.lap("house_kit_parts:339")
				out.make_read_only()
				LapSpy_house_kit_parts.lap("house_kit_parts:340")
				shape[held] = out
	LapSpy_house_kit_parts.lap("house_kit_parts:341")
	shape.make_read_only()


static func _bare_name(hides: Dictionary, part: String) -> String:
	LapSpy_house_kit_parts.lap("house_kit_parts:345")
	return "bare_%s_%s" % [TypedRead.arr(hides, "back").has(part), TypedRead.arr(hides, "ends").has(part)]


static func spread(arrays: Array) -> Dictionary:
	LapSpy_house_kit_parts.lap("house_kit_parts:349")
	if arrays.size() <= Mesh.ARRAY_INDEX or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array \
			or not arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array or not arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
		LapSpy_house_kit_parts.lap("house_kit_parts:351")
		return {}
	LapSpy_house_kit_parts.lap("house_kit_parts:352")
	var from: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_house_kit_parts.lap("house_kit_parts:353")
	var facing: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	LapSpy_house_kit_parts.lap("house_kit_parts:354")
	var painted: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	LapSpy_house_kit_parts.lap("house_kit_parts:355")
	var shaded := PackedColorArray()
	LapSpy_house_kit_parts.lap("house_kit_parts:356")
	if arrays[Mesh.ARRAY_COLOR] is PackedColorArray:
		LapSpy_house_kit_parts.lap("house_kit_parts:357")
		shaded = arrays[Mesh.ARRAY_COLOR]
	LapSpy_house_kit_parts.lap("house_kit_parts:358")
	var order := PackedInt32Array(range(from.size()))
	LapSpy_house_kit_parts.lap("house_kit_parts:359")
	if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		LapSpy_house_kit_parts.lap("house_kit_parts:360")
		order = arrays[Mesh.ARRAY_INDEX]
	LapSpy_house_kit_parts.lap("house_kit_parts:361")
	var tones := PackedColorArray()
	LapSpy_house_kit_parts.lap("house_kit_parts:362")
	var bold := PackedInt32Array()
	LapSpy_house_kit_parts.lap("house_kit_parts:363")
	var core := PackedInt32Array()
	LapSpy_house_kit_parts.lap("house_kit_parts:364")
	for at: int in from.size():
		LapSpy_house_kit_parts.lap("house_kit_parts:365")
		var tone := shaded[at] if at < shaded.size() else Color.WHITE
		LapSpy_house_kit_parts.lap("house_kit_parts:366")
		tones.append(Color(tone.r, tone.g, tone.b, 0.0))
	LapSpy_house_kit_parts.lap("house_kit_parts:367")
	for i: int in range(0, order.size(), 3):
		LapSpy_house_kit_parts.lap("house_kit_parts:368")
		var corners := order.slice(i, i + 3)
		LapSpy_house_kit_parts.lap("house_kit_parts:369")
		if shaded.is_empty() or Array(corners).all(func(corner: int) -> bool: return shaded[corner].a > BOLD_ALPHA):
			LapSpy_house_kit_parts.lap("house_kit_parts:370")
			bold.append_array(corners)
		LapSpy_house_kit_parts.lap("house_kit_parts:371")
		if shaded.is_empty() or Array(corners).all(func(corner: int) -> bool: return shaded[corner].a > CORE_ALPHA):
			LapSpy_house_kit_parts.lap("house_kit_parts:372")
			core.append_array(corners)
	LapSpy_house_kit_parts.lap("house_kit_parts:373")
	return {"vertices": from, "normals": facing, "coords": painted, "tones": tones, "index": order, "bold": bold, "core": core}


static func sliced(at: float, made: float, hold: float, want: float) -> float:
	LapSpy_house_kit_parts.lap("house_kit_parts:377")
	var middle := made * 0.5 - hold
	LapSpy_house_kit_parts.lap("house_kit_parts:378")
	var more := (want - made) * 0.5
	LapSpy_house_kit_parts.lap("house_kit_parts:379")
	if absf(at) >= middle:
		LapSpy_house_kit_parts.lap("house_kit_parts:380")
		return at + signf(at) * more
	LapSpy_house_kit_parts.lap("house_kit_parts:381")
	return at * (middle + more) / middle


static func fitted(shape: Dictionary, made: Vector3, hold: Vector3, want: Vector3, along: bool = false) -> Dictionary:
	LapSpy_house_kit_parts.lap("house_kit_parts:385")
	if made.is_equal_approx(want):
		LapSpy_house_kit_parts.lap("house_kit_parts:386")
		return shape
	LapSpy_house_kit_parts.lap("house_kit_parts:387")
	var given: PackedVector3Array = shape["vertices"]
	LapSpy_house_kit_parts.lap("house_kit_parts:388")
	var painted: PackedVector2Array = shape["coords"]
	LapSpy_house_kit_parts.lap("house_kit_parts:389")
	var vertices := given.duplicate()
	LapSpy_house_kit_parts.lap("house_kit_parts:390")
	var coords := painted.duplicate()
	LapSpy_house_kit_parts.lap("house_kit_parts:391")
	for i: int in vertices.size():
		LapSpy_house_kit_parts.lap("house_kit_parts:392")
		var from := vertices[i]
		LapSpy_house_kit_parts.lap("house_kit_parts:393")
		var to := Vector3(sliced(from.x, made.x, hold.x, want.x), sliced(from.y, made.y, hold.y, want.y), sliced(from.z, made.z, hold.z, want.z))
		LapSpy_house_kit_parts.lap("house_kit_parts:394")
		vertices[i] = to
		LapSpy_house_kit_parts.lap("house_kit_parts:395")
		if along:
			LapSpy_house_kit_parts.lap("house_kit_parts:396")
			coords[i] += Vector2(to.x - from.x, 0.0)
	LapSpy_house_kit_parts.lap("house_kit_parts:397")
	return shape.merged({"vertices": vertices, "coords": coords}, true)


static func lay(shape: Dictionary, pose: Transform3D) -> Laid:
	LapSpy_house_kit_parts.lap("house_kit_parts:401")
	var out := Laid.new()
	LapSpy_house_kit_parts.lap("house_kit_parts:402")
	var vertices: PackedVector3Array = shape["vertices"]
	LapSpy_house_kit_parts.lap("house_kit_parts:403")
	var normals: PackedVector3Array = shape["normals"]
	LapSpy_house_kit_parts.lap("house_kit_parts:404")
	out.coords = shape["coords"]
	LapSpy_house_kit_parts.lap("house_kit_parts:405")
	out.tones = shape["tones"]
	LapSpy_house_kit_parts.lap("house_kit_parts:406")
	out.index = shape["index"]
	LapSpy_house_kit_parts.lap("house_kit_parts:407")
	out.bold = shape["bold"]
	LapSpy_house_kit_parts.lap("house_kit_parts:408")
	out.core = shape["core"]
	LapSpy_house_kit_parts.lap("house_kit_parts:409")
	out.vertices = pose * vertices
	LapSpy_house_kit_parts.lap("house_kit_parts:410")
	out.normals = Transform3D(pose.basis, Vector3.ZERO) * normals
	LapSpy_house_kit_parts.lap("house_kit_parts:411")
	return out


static func bare(shape: Dictionary, hides: Dictionary, part: String) -> Dictionary:
	LapSpy_house_kit_parts.lap("house_kit_parts:415")
	var back := TypedRead.arr(hides, "back").has(part)
	LapSpy_house_kit_parts.lap("house_kit_parts:416")
	var ends := TypedRead.arr(hides, "ends").has(part)
	LapSpy_house_kit_parts.lap("house_kit_parts:417")
	if not back and not ends:
		LapSpy_house_kit_parts.lap("house_kit_parts:418")
		return shape
	LapSpy_house_kit_parts.lap("house_kit_parts:419")
	var held := _bare_name(hides, part)
	LapSpy_house_kit_parts.lap("house_kit_parts:420")
	if shape.has(held):
		LapSpy_house_kit_parts.lap("house_kit_parts:421")
		return TypedRead.dict_of(shape[held])
	LapSpy_house_kit_parts.lap("house_kit_parts:422")
	var out := shape.duplicate()
	LapSpy_house_kit_parts.lap("house_kit_parts:423")
	out["index"] = in_sight(shape, "index", back, ends)
	LapSpy_house_kit_parts.lap("house_kit_parts:424")
	out["bold"] = in_sight(shape, "bold", back, ends)
	LapSpy_house_kit_parts.lap("house_kit_parts:425")
	out["core"] = in_sight(shape, "core", back, ends)
	LapSpy_house_kit_parts.lap("house_kit_parts:426")
	return out


static func in_sight(shape: Dictionary, field: String, back: bool, ends: bool) -> PackedInt32Array:
	LapSpy_house_kit_parts.lap("house_kit_parts:430")
	var vertices: PackedVector3Array = shape["vertices"]
	LapSpy_house_kit_parts.lap("house_kit_parts:431")
	var normals: PackedVector3Array = shape["normals"]
	LapSpy_house_kit_parts.lap("house_kit_parts:432")
	var index: PackedInt32Array = shape[field]
	LapSpy_house_kit_parts.lap("house_kit_parts:433")
	var kept := PackedInt32Array()
	LapSpy_house_kit_parts.lap("house_kit_parts:434")
	for i: int in range(0, index.size(), 3):
		LapSpy_house_kit_parts.lap("house_kit_parts:435")
		var from := vertices[index[i]]
		LapSpy_house_kit_parts.lap("house_kit_parts:436")
		var way := (vertices[index[i + 1]] - from).cross(vertices[index[i + 2]] - from).normalized()
		LapSpy_house_kit_parts.lap("house_kit_parts:437")
		if way.dot(normals[index[i]]) < 0.0:
			LapSpy_house_kit_parts.lap("house_kit_parts:438")
			way = -way
		LapSpy_house_kit_parts.lap("house_kit_parts:439")
		if not (back and way.z < -FLUSH) and not (ends and absf(way.x) > FLUSH):
			LapSpy_house_kit_parts.lap("house_kit_parts:440")
			kept.append_array(index.slice(i, i + 3))
	LapSpy_house_kit_parts.lap("house_kit_parts:441")
	return kept


static func facing_out(shape: Dictionary) -> PackedInt32Array:
	LapSpy_house_kit_parts.lap("house_kit_parts:445")
	if shape.has("outward"):
		LapSpy_house_kit_parts.lap("house_kit_parts:446")
		return shape["outward"]
	LapSpy_house_kit_parts.lap("house_kit_parts:447")
	var vertices: PackedVector3Array = shape["vertices"]
	LapSpy_house_kit_parts.lap("house_kit_parts:448")
	var normals: PackedVector3Array = shape["normals"]
	LapSpy_house_kit_parts.lap("house_kit_parts:449")
	var index: PackedInt32Array = shape["bold"]
	LapSpy_house_kit_parts.lap("house_kit_parts:450")
	var kept := PackedInt32Array()
	LapSpy_house_kit_parts.lap("house_kit_parts:451")
	for i: int in range(0, index.size(), 3):
		LapSpy_house_kit_parts.lap("house_kit_parts:452")
		var from := vertices[index[i]]
		LapSpy_house_kit_parts.lap("house_kit_parts:453")
		var way := (vertices[index[i + 1]] - from).cross(vertices[index[i + 2]] - from).normalized()
		LapSpy_house_kit_parts.lap("house_kit_parts:454")
		if way.dot(normals[index[i]]) < 0.0:
			LapSpy_house_kit_parts.lap("house_kit_parts:455")
			way = -way
		LapSpy_house_kit_parts.lap("house_kit_parts:456")
		if way.z > FLUSH:
			LapSpy_house_kit_parts.lap("house_kit_parts:457")
			kept.append_array(index.slice(i, i + 3))
	LapSpy_house_kit_parts.lap("house_kit_parts:458")
	return kept


static func within(size: Vector3, limits: Array) -> bool:
	LapSpy_house_kit_parts.lap("house_kit_parts:462")
	if limits.size() != 2:
		LapSpy_house_kit_parts.lap("house_kit_parts:463")
		return false
	LapSpy_house_kit_parts.lap("house_kit_parts:464")
	var low := triple(TypedRead.arr_of(limits[0]))
	LapSpy_house_kit_parts.lap("house_kit_parts:465")
	var high := triple(TypedRead.arr_of(limits[1]))
	LapSpy_house_kit_parts.lap("house_kit_parts:466")
	for axis: int in 3:
		LapSpy_house_kit_parts.lap("house_kit_parts:467")
		if size[axis] < low[axis] - LEAST or size[axis] > high[axis] + LEAST:
			LapSpy_house_kit_parts.lap("house_kit_parts:468")
			return false
	LapSpy_house_kit_parts.lap("house_kit_parts:469")
	return true


static func holds(size: Vector3, hold: Vector3) -> bool:
	LapSpy_house_kit_parts.lap("house_kit_parts:473")
	return size.x >= hold.x * 2.0 and size.y >= hold.y * 2.0 and size.z >= hold.z * 2.0


static func fill(plan: Dictionary, stock: Stock = Stock.new()) -> Fill:
	LapSpy_house_kit_parts.lap("house_kit_parts:477")
	var out := _filled(plan, stock)
	LapSpy_house_kit_parts.lap("house_kit_parts:478")
	out.waits = stock.waits.duplicate()
	LapSpy_house_kit_parts.lap("house_kit_parts:479")
	return out


static func _filled(plan: Dictionary, stock: Stock) -> Fill:
	LapSpy_house_kit_parts.lap("house_kit_parts:483")
	var out := Fill.new()
	LapSpy_house_kit_parts.lap("house_kit_parts:484")
	var rows := TypedRead.arr(plan, "placements")
	LapSpy_house_kit_parts.lap("house_kit_parts:485")
	var kit := kit_of(plan)
	LapSpy_house_kit_parts.lap("house_kit_parts:486")
	var bays := bays_in(rows)
	LapSpy_house_kit_parts.lap("house_kit_parts:487")
	for key: String in bays:
		LapSpy_house_kit_parts.lap("house_kit_parts:488")
		_fill_bay(out, rows, bays[key], kit, stock)
	LapSpy_house_kit_parts.lap("house_kit_parts:489")
	_fill_stacks(out, rows, kit, stock)
	LapSpy_house_kit_parts.lap("house_kit_parts:490")
	for at: int in rows.size():
		LapSpy_house_kit_parts.lap("house_kit_parts:491")
		if not out.taken.has(at):
			LapSpy_house_kit_parts.lap("house_kit_parts:492")
			_fill_piece(out, at, plan, kit, stock)
	LapSpy_house_kit_parts.lap("house_kit_parts:493")
	return out


static func level_of(parts: Array[Dictionary], flat: bool = false, form: bool = false) -> Level:
	LapSpy_house_kit_parts.lap("house_kit_parts:497")
	var level: Level = Level.RELIEF if flat else Level.BOTH
	LapSpy_house_kit_parts.lap("house_kit_parts:498")
	for shape: Dictionary in parts:
		LapSpy_house_kit_parts.lap("house_kit_parts:499")
		var bold: PackedInt32Array = shape["bold"]
		LapSpy_house_kit_parts.lap("house_kit_parts:500")
		var whole: PackedInt32Array = shape["index"]
		LapSpy_house_kit_parts.lap("house_kit_parts:501")
		if bold.size() < whole.size():
			LapSpy_house_kit_parts.lap("house_kit_parts:502")
			level = Level.FAR
	LapSpy_house_kit_parts.lap("house_kit_parts:503")
	return Level.FORM if form and level == Level.FAR else level


static func bays_in(rows: Array) -> Dictionary[String, Bay]:
	LapSpy_house_kit_parts.lap("house_kit_parts:507")
	var bays: Dictionary[String, Bay] = {}
	LapSpy_house_kit_parts.lap("house_kit_parts:508")
	for at: int in rows.size():
		LapSpy_house_kit_parts.lap("house_kit_parts:509")
		var row := TypedRead.dict_of(rows[at])
		LapSpy_house_kit_parts.lap("house_kit_parts:510")
		if TypedRead.text(row, "shape") == "anchor":
			LapSpy_house_kit_parts.lap("house_kit_parts:511")
			var bay := Bay.new()
			LapSpy_house_kit_parts.lap("house_kit_parts:512")
			bay.anchor = at
			LapSpy_house_kit_parts.lap("house_kit_parts:513")
			bays[TypedRead.text(row, "key").get_base_dir()] = bay
	LapSpy_house_kit_parts.lap("house_kit_parts:514")
	for at: int in rows.size():
		LapSpy_house_kit_parts.lap("house_kit_parts:515")
		var key := TypedRead.text(TypedRead.dict_of(rows[at]), "key")
		LapSpy_house_kit_parts.lap("house_kit_parts:516")
		var home := key.get_base_dir()
		LapSpy_house_kit_parts.lap("house_kit_parts:517")
		while not home.is_empty() and not bays.has(home):
			LapSpy_house_kit_parts.lap("house_kit_parts:518")
			home = home.get_base_dir()
		LapSpy_house_kit_parts.lap("house_kit_parts:519")
		if home.is_empty():
			LapSpy_house_kit_parts.lap("house_kit_parts:520")
			continue
		LapSpy_house_kit_parts.lap("house_kit_parts:521")
		var tail := key.trim_prefix(home + "/")
		LapSpy_house_kit_parts.lap("house_kit_parts:522")
		var held: PackedInt32Array = bays[home].tails.get(tail, PackedInt32Array())
		LapSpy_house_kit_parts.lap("house_kit_parts:523")
		held.append(at)
		LapSpy_house_kit_parts.lap("house_kit_parts:524")
		bays[home].tails[tail] = held
	LapSpy_house_kit_parts.lap("house_kit_parts:525")
	return bays


static func matches(tail: String, patterns: Array) -> bool:
	LapSpy_house_kit_parts.lap("house_kit_parts:529")
	return patterns.any(func(pattern: Variant) -> bool: return tail.match(str(pattern)))


static func _row_at(rows: Array, bay: Bay, tail: String) -> Dictionary:
	LapSpy_house_kit_parts.lap("house_kit_parts:533")
	var held: PackedInt32Array = bay.tails.get(tail, PackedInt32Array())
	LapSpy_house_kit_parts.lap("house_kit_parts:534")
	return TypedRead.dict_of(rows[held[0]]) if not held.is_empty() else {}


static func _fill_bay(out: Fill, rows: Array, bay: Bay, kit: Dictionary, stock: Stock) -> void:
	LapSpy_house_kit_parts.lap("house_kit_parts:538")
	var anchor := TypedRead.dict_of(rows[bay.anchor])
	LapSpy_house_kit_parts.lap("house_kit_parts:539")
	var held := TypedRead.dict(kit, "bays")
	LapSpy_house_kit_parts.lap("house_kit_parts:540")
	var slot := TypedRead.dict(TypedRead.dict(held, "slots"), TypedRead.text(anchor, "part"))
	LapSpy_house_kit_parts.lap("house_kit_parts:541")
	if slot.is_empty():
		LapSpy_house_kit_parts.lap("house_kit_parts:542")
		return
	LapSpy_house_kit_parts.lap("house_kit_parts:543")
	var takes := TypedRead.arr(slot, "takes")
	LapSpy_house_kit_parts.lap("house_kit_parts:544")
	var known := takes + TypedRead.arr(held, "kept")
	LapSpy_house_kit_parts.lap("house_kit_parts:545")
	for piece: Dictionary in TypedRead.dict(kit, "pieces").values():
		LapSpy_house_kit_parts.lap("house_kit_parts:546")
		if piece.has("tail"):
			LapSpy_house_kit_parts.lap("house_kit_parts:547")
			known.append(piece["tail"])
	LapSpy_house_kit_parts.lap("house_kit_parts:548")
	for tail: String in bay.tails:
		LapSpy_house_kit_parts.lap("house_kit_parts:549")
		if not matches(tail.get_slice("/", 0), known):
			LapSpy_house_kit_parts.lap("house_kit_parts:550")
			return
	LapSpy_house_kit_parts.lap("house_kit_parts:551")
	var lintel := _row_at(rows, bay, "lintel")
	LapSpy_house_kit_parts.lap("house_kit_parts:552")
	var sill_tail := TypedRead.text(slot, "sill")
	LapSpy_house_kit_parts.lap("house_kit_parts:553")
	var sill := _row_at(rows, bay, sill_tail) if not sill_tail.is_empty() else {}
	LapSpy_house_kit_parts.lap("house_kit_parts:554")
	if lintel.is_empty() or (sill.is_empty() and not sill_tail.is_empty()):
		LapSpy_house_kit_parts.lap("house_kit_parts:555")
		return
	LapSpy_house_kit_parts.lap("house_kit_parts:556")
	var turn := turn_of(anchor)
	LapSpy_house_kit_parts.lap("house_kit_parts:557")
	var foot := point(anchor, "origin")
	LapSpy_house_kit_parts.lap("house_kit_parts:558")
	var over := turn.inverse() * (point(lintel, "origin") - foot)
	LapSpy_house_kit_parts.lap("house_kit_parts:559")
	var low := 0.0
	LapSpy_house_kit_parts.lap("house_kit_parts:560")
	if not sill.is_empty():
		LapSpy_house_kit_parts.lap("house_kit_parts:561")
		low = point(sill, "origin").y - foot.y + point(sill, "size").y * 0.5
	LapSpy_house_kit_parts.lap("house_kit_parts:562")
	var high := over.y - point(lintel, "size").y * 0.5
	LapSpy_house_kit_parts.lap("house_kit_parts:563")
	var clear := Vector2(point(lintel, "size").x, high - low)
	LapSpy_house_kit_parts.lap("house_kit_parts:564")
	var limits := TypedRead.arr(slot, "clear")
	LapSpy_house_kit_parts.lap("house_kit_parts:565")
	if limits.size() != 2 or not within(Vector3(clear.x, clear.y, 0.0), limits.map(func(pair: Array) -> Array: return pair + [0.0])):
		LapSpy_house_kit_parts.lap("house_kit_parts:566")
		return
	LapSpy_house_kit_parts.lap("house_kit_parts:567")
	var given := PackedInt32Array()
	LapSpy_house_kit_parts.lap("house_kit_parts:568")
	for tail: String in bay.tails:
		LapSpy_house_kit_parts.lap("house_kit_parts:569")
		if matches(tail, takes):
			LapSpy_house_kit_parts.lap("house_kit_parts:570")
			given.append_array(bay.tails[tail])
	LapSpy_house_kit_parts.lap("house_kit_parts:571")
	var file := TypedRead.text_of(TypedRead.arr(slot, "files").front())
	LapSpy_house_kit_parts.lap("house_kit_parts:572")
	var parts := stock.part(file)
	LapSpy_house_kit_parts.lap("house_kit_parts:573")
	if stock.short_of(file):
		LapSpy_house_kit_parts.lap("house_kit_parts:574")
		out.take(given, parts)
	LapSpy_house_kit_parts.lap("house_kit_parts:575")
	if parts.is_empty():
		LapSpy_house_kit_parts.lap("house_kit_parts:576")
		return
	LapSpy_house_kit_parts.lap("house_kit_parts:577")
	var made := triple(TypedRead.arr(slot, "made") + [1.0])
	LapSpy_house_kit_parts.lap("house_kit_parts:578")
	var hold := triple(TypedRead.arr(slot, "hold") + [0.0])
	LapSpy_house_kit_parts.lap("house_kit_parts:579")
	var pose := Transform3D(turn, foot + turn * Vector3(over.x, (low + high) * 0.5, 0.0))
	LapSpy_house_kit_parts.lap("house_kit_parts:580")
	var surfaces := TypedRead.dict(slot, "surfaces")
	LapSpy_house_kit_parts.lap("house_kit_parts:581")
	out.take(given, parts)
	LapSpy_house_kit_parts.lap("house_kit_parts:582")
	for shape: Dictionary in parts:
		LapSpy_house_kit_parts.lap("house_kit_parts:583")
		var laid := lay(fitted(shape, made, hold, Vector3(clear.x, clear.y, 1.0)), pose)
		LapSpy_house_kit_parts.lap("house_kit_parts:584")
		var source: Variant = surfaces.get(shape["surface"])
		LapSpy_house_kit_parts.lap("house_kit_parts:585")
		var finish := TypedRead.dict_of(source) if source is Dictionary else _row_at(rows, bay, str(source))
		LapSpy_house_kit_parts.lap("house_kit_parts:586")
		_finish(laid, finish if not finish.is_empty() else lintel)
		LapSpy_house_kit_parts.lap("house_kit_parts:587")
		out.keep(laid, given)
	LapSpy_house_kit_parts.lap("house_kit_parts:588")
	for tail: String in bay.tails:
		LapSpy_house_kit_parts.lap("house_kit_parts:589")
		for at: int in bay.tails[tail]:
			LapSpy_house_kit_parts.lap("house_kit_parts:590")
			if not matches(tail, takes) and slot.has("glass") and is_pane(TypedRead.dict_of(rows[at])):
				LapSpy_house_kit_parts.lap("house_kit_parts:591")
				var deep := maxf(point(TypedRead.dict_of(rows[at]), "size").z, 0.08)
				LapSpy_house_kit_parts.lap("house_kit_parts:592")
				var back := pose * Vector3(0.0, 0.0, TypedRead.num(slot, "glass") - deep * 0.5)
				LapSpy_house_kit_parts.lap("house_kit_parts:593")
				out.panes[at] = Transform3D(turn * Basis.from_scale(Vector3(clear.x, clear.y, deep)), back)


static func is_pane(row: Dictionary) -> bool:
	LapSpy_house_kit_parts.lap("house_kit_parts:597")
	return TypedRead.text(row, "part") in ["window_pane", "blind_glass"] or TypedRead.text(row, "material") == "glass"


static func _finish(laid: Laid, row: Dictionary) -> void:
	LapSpy_house_kit_parts.lap("house_kit_parts:601")
	laid.material = TypedRead.text(row, "material", "timber")
	LapSpy_house_kit_parts.lap("house_kit_parts:602")
	laid.colour = TypedRead.text(row, "colour")


static func _fill_file(out: Fill, at: int, row: Dictionary, stock: Stock) -> void:
	LapSpy_house_kit_parts.lap("house_kit_parts:606")
	var given := PackedInt32Array([at])
	LapSpy_house_kit_parts.lap("house_kit_parts:607")
	var pose := Transform3D(turn_of(row), point(row, "origin"))
	LapSpy_house_kit_parts.lap("house_kit_parts:608")
	var surfaces := TypedRead.dict(row, "surfaces")
	LapSpy_house_kit_parts.lap("house_kit_parts:609")
	out.taken[at] = Level.BOTH
	LapSpy_house_kit_parts.lap("house_kit_parts:610")
	var part := TypedRead.text(row, "part")
	LapSpy_house_kit_parts.lap("house_kit_parts:611")
	var only := TypedRead.text(row, "only")
	LapSpy_house_kit_parts.lap("house_kit_parts:612")
	var errors := errors_for(part, only)
	LapSpy_house_kit_parts.lap("house_kit_parts:613")
	for shape: Dictionary in stock.part(part):
		LapSpy_house_kit_parts.lap("house_kit_parts:614")
		var laid := lay(shape, pose)
		LapSpy_house_kit_parts.lap("house_kit_parts:615")
		_finish(laid, TypedRead.dict_of(surfaces.get(shape["surface"], row)))
		LapSpy_house_kit_parts.lap("house_kit_parts:616")
		laid.alone = true
		LapSpy_house_kit_parts.lap("house_kit_parts:617")
		laid.only = only
		LapSpy_house_kit_parts.lap("house_kit_parts:618")
		laid.errors = errors
		LapSpy_house_kit_parts.lap("house_kit_parts:619")
		out.keep(laid, given)


static func _fill_piece(out: Fill, at: int, plan: Dictionary, kit: Dictionary, stock: Stock) -> void:
	LapSpy_house_kit_parts.lap("house_kit_parts:623")
	var row := TypedRead.dict_of(TypedRead.arr(plan, "placements")[at])
	LapSpy_house_kit_parts.lap("house_kit_parts:624")
	if TypedRead.text(row, "shape") not in ["box", "anchor", "profile"]:
		LapSpy_house_kit_parts.lap("house_kit_parts:625")
		return
	LapSpy_house_kit_parts.lap("house_kit_parts:626")
	if TypedRead.text(row, "shape") == "anchor" and not TypedRead.text(row, "only").is_empty():
		LapSpy_house_kit_parts.lap("house_kit_parts:627")
		_fill_file(out, at, row, stock)
		LapSpy_house_kit_parts.lap("house_kit_parts:628")
		return
	LapSpy_house_kit_parts.lap("house_kit_parts:629")
	var piece := stock.cuts.piece(plan, row, kit)
	LapSpy_house_kit_parts.lap("house_kit_parts:630")
	if not piece.drawn():
		LapSpy_house_kit_parts.lap("house_kit_parts:631")
		return
	LapSpy_house_kit_parts.lap("house_kit_parts:632")
	var file := TypedRead.text_of(piece.files[absi(TypedRead.text(row, "key").hash()) % piece.files.size()])
	LapSpy_house_kit_parts.lap("house_kit_parts:633")
	var parts := stock.part(file)
	LapSpy_house_kit_parts.lap("house_kit_parts:634")
	if parts.is_empty() or not holds(piece.size, piece.hold):
		LapSpy_house_kit_parts.lap("house_kit_parts:635")
		return
	LapSpy_house_kit_parts.lap("house_kit_parts:636")
	var pose := piece.posed(row)
	LapSpy_house_kit_parts.lap("house_kit_parts:637")
	var cut := piece.cut_from(file, parts)
	LapSpy_house_kit_parts.lap("house_kit_parts:638")
	var given := PackedInt32Array([at])
	LapSpy_house_kit_parts.lap("house_kit_parts:639")
	out.taken[at] = cut.level
	LapSpy_house_kit_parts.lap("house_kit_parts:640")
	if piece.spec.has("lantern"):
		LapSpy_house_kit_parts.lap("house_kit_parts:641")
		out.lanterns.append(pose * triple(TypedRead.arr(piece.spec, "lantern")))
	LapSpy_house_kit_parts.lap("house_kit_parts:642")
	for surface: int in cut.shapes.size():
		LapSpy_house_kit_parts.lap("house_kit_parts:643")
		var shape := cut.shapes[surface]
		LapSpy_house_kit_parts.lap("house_kit_parts:644")
		var laid := lay(shape, pose)
		LapSpy_house_kit_parts.lap("house_kit_parts:645")
		_finish(laid, TypedRead.dict_of(piece.surfaces.get(shape["surface"], row)))
		LapSpy_house_kit_parts.lap("house_kit_parts:646")
		laid.alone = TypedRead.text(row, "shape") == "anchor"
		LapSpy_house_kit_parts.lap("house_kit_parts:647")
		laid.far = cut.far[surface]
		LapSpy_house_kit_parts.lap("house_kit_parts:648")
		out.keep(laid, given)


static func stand(slot: String, own: String) -> MeshInstance3D:
	LapSpy_house_kit_parts.lap("house_kit_parts:652")
	var spec := TypedRead.dict(TypedRead.dict(table(), "pieces"), slot)
	LapSpy_house_kit_parts.lap("house_kit_parts:653")
	var node := MeshInstance3D.new()
	LapSpy_house_kit_parts.lap("house_kit_parts:654")
	node.mesh = piece_mesh(spec)
	LapSpy_house_kit_parts.lap("house_kit_parts:655")
	for surface: int in node.mesh.get_surface_count() if node.mesh != null else 0:
		LapSpy_house_kit_parts.lap("house_kit_parts:656")
		var given := node.mesh.surface_get_material(surface)
		LapSpy_house_kit_parts.lap("house_kit_parts:657")
		var finish := TypedRead.dict(TypedRead.dict(spec, "surfaces"), given.resource_name if given != null else "")
		LapSpy_house_kit_parts.lap("house_kit_parts:658")
		node.set_surface_override_material(surface, HouseScans.shared_for(TypedRead.text(finish, "material", own)))
	LapSpy_house_kit_parts.lap("house_kit_parts:659")
	return node


static func hang_sign(post: Node3D, emblem: String) -> MeshInstance3D:
	LapSpy_house_kit_parts.lap("house_kit_parts:663")
	var board := stand("inn_sign", emblem)
	LapSpy_house_kit_parts.lap("house_kit_parts:664")
	board.position = Vector3(0, SignKit.INN_POST_HEIGHT - 0.3, SignKit.POST_WIDTH * 0.5)
	LapSpy_house_kit_parts.lap("house_kit_parts:665")
	post.add_child(board)
	LapSpy_house_kit_parts.lap("house_kit_parts:666")
	return board


static func warm_drawn() -> Array[Dictionary]:
	LapSpy_house_kit_parts.lap("house_kit_parts:670")
	var drawn: Array[Dictionary] = []
	LapSpy_house_kit_parts.lap("house_kit_parts:671")
	for emblem: String in SignKit.PAINTED:
		LapSpy_house_kit_parts.lap("house_kit_parts:672")
		var holder := Node3D.new()
		LapSpy_house_kit_parts.lap("house_kit_parts:673")
		hang_sign(holder, emblem)
		LapSpy_house_kit_parts.lap("house_kit_parts:674")
		drawn.append({"piece": holder})
	LapSpy_house_kit_parts.lap("house_kit_parts:675")
	return drawn


static func size_in(row: Dictionary, spec: Dictionary) -> Vector3:
	LapSpy_house_kit_parts.lap("house_kit_parts:679")
	var size := point(row, "size")
	LapSpy_house_kit_parts.lap("house_kit_parts:680")
	var made := triple(TypedRead.arr(spec, "made"))
	LapSpy_house_kit_parts.lap("house_kit_parts:681")
	for axis: int in 3:
		LapSpy_house_kit_parts.lap("house_kit_parts:682")
		if size[axis] < LEAST:
			LapSpy_house_kit_parts.lap("house_kit_parts:683")
			size[axis] = made[axis]
	LapSpy_house_kit_parts.lap("house_kit_parts:684")
	return size


static func piece_for(row: Dictionary, kit: Dictionary) -> Dictionary:
	LapSpy_house_kit_parts.lap("house_kit_parts:688")
	var part := TypedRead.text(row, "part")
	LapSpy_house_kit_parts.lap("house_kit_parts:689")
	for spec: Dictionary in TypedRead.dict(kit, "pieces").values():
		LapSpy_house_kit_parts.lap("house_kit_parts:690")
		if not TypedRead.arr(spec, "takes").has(part) and not TypedRead.dict(spec, "deep").has(part):
			LapSpy_house_kit_parts.lap("house_kit_parts:691")
			continue
		LapSpy_house_kit_parts.lap("house_kit_parts:692")
		if spec.has("tail") and TypedRead.text(row, "key").get_file() != spec["tail"]:
			LapSpy_house_kit_parts.lap("house_kit_parts:693")
			continue
		LapSpy_house_kit_parts.lap("house_kit_parts:694")
		if spec.has("roles") and not TypedRead.arr(spec, "roles").has(row.get("role")):
			LapSpy_house_kit_parts.lap("house_kit_parts:695")
			continue
		LapSpy_house_kit_parts.lap("house_kit_parts:696")
		var size := size_in(row, spec)
		LapSpy_house_kit_parts.lap("house_kit_parts:697")
		var laid_out := Vector3(maxf(size.x, size.y), minf(size.x, size.y), size.z) if TypedRead.flag(spec, "along") else size
		LapSpy_house_kit_parts.lap("house_kit_parts:698")
		if within(laid_out, TypedRead.arr(spec, "size")):
			LapSpy_house_kit_parts.lap("house_kit_parts:699")
			return spec
	LapSpy_house_kit_parts.lap("house_kit_parts:700")
	return {}


static func leaf(row: Dictionary, size: Vector3, hinge_left: bool, kit: Dictionary) -> Array[Laid]:
	LapSpy_house_kit_parts.lap("house_kit_parts:704")
	var made: Array[Laid] = []
	LapSpy_house_kit_parts.lap("house_kit_parts:705")
	if not TypedRead.text(row, "file").is_empty():
		LapSpy_house_kit_parts.lap("house_kit_parts:706")
		for shape: Dictionary in shapes(TypedRead.text(row, "file")):
			LapSpy_house_kit_parts.lap("house_kit_parts:707")
			var laid := lay(shape, Transform3D.IDENTITY)
			LapSpy_house_kit_parts.lap("house_kit_parts:708")
			_finish(laid, TypedRead.dict_of(TypedRead.dict(row, "surfaces").get(shape["surface"], row)))
			LapSpy_house_kit_parts.lap("house_kit_parts:709")
			made.append(laid)
		LapSpy_house_kit_parts.lap("house_kit_parts:710")
		return made
	LapSpy_house_kit_parts.lap("house_kit_parts:711")
	var spec := piece_for(row.merged({"size": [size.x, size.y, size.z]}, true), kit)
	LapSpy_house_kit_parts.lap("house_kit_parts:712")
	if not TypedRead.flag(spec, "hung"):
		LapSpy_house_kit_parts.lap("house_kit_parts:713")
		return made
	LapSpy_house_kit_parts.lap("house_kit_parts:714")
	var hold := triple(TypedRead.arr(spec, "hold"))
	LapSpy_house_kit_parts.lap("house_kit_parts:715")
	var parts := shapes(TypedRead.text_of(TypedRead.arr(spec, "files")[0 if hinge_left else 1]))
	LapSpy_house_kit_parts.lap("house_kit_parts:716")
	if parts.is_empty() or not holds(size, hold):
		LapSpy_house_kit_parts.lap("house_kit_parts:717")
		return made
	LapSpy_house_kit_parts.lap("house_kit_parts:718")
	var surfaces := TypedRead.dict(spec, "surfaces")
	LapSpy_house_kit_parts.lap("house_kit_parts:719")
	for shape: Dictionary in parts:
		LapSpy_house_kit_parts.lap("house_kit_parts:720")
		var laid := lay(fitted(shape, triple(TypedRead.arr(spec, "made")), hold, size), Transform3D.IDENTITY)
		LapSpy_house_kit_parts.lap("house_kit_parts:721")
		_finish(laid, TypedRead.dict_of(surfaces.get(shape["surface"], row)))
		LapSpy_house_kit_parts.lap("house_kit_parts:722")
		made.append(laid)
	LapSpy_house_kit_parts.lap("house_kit_parts:723")
	return made


static func _fill_stacks(out: Fill, rows: Array, kit: Dictionary, stock: Stock) -> void:
	LapSpy_house_kit_parts.lap("house_kit_parts:727")
	for spec: Dictionary in TypedRead.dict(kit, "stacks").values():
		LapSpy_house_kit_parts.lap("house_kit_parts:728")
		var takes := TypedRead.arr(spec, "takes")
		LapSpy_house_kit_parts.lap("house_kit_parts:729")
		var stacks: Dictionary[String, Dictionary] = {}
		LapSpy_house_kit_parts.lap("house_kit_parts:730")
		for at: int in rows.size():
			LapSpy_house_kit_parts.lap("house_kit_parts:731")
			var row := TypedRead.dict_of(rows[at])
			LapSpy_house_kit_parts.lap("house_kit_parts:732")
			var part := TypedRead.text(row, "part")
			LapSpy_house_kit_parts.lap("house_kit_parts:733")
			if not takes.has(part) and part != spec["socket"]:
				LapSpy_house_kit_parts.lap("house_kit_parts:734")
				continue
			LapSpy_house_kit_parts.lap("house_kit_parts:735")
			var key := TypedRead.text(row, "key")
			LapSpy_house_kit_parts.lap("house_kit_parts:736")
			var root := key if part == takes.front() else key.get_base_dir()
			LapSpy_house_kit_parts.lap("house_kit_parts:737")
			if not stacks.has(root):
				LapSpy_house_kit_parts.lap("house_kit_parts:738")
				stacks[root] = {}
			LapSpy_house_kit_parts.lap("house_kit_parts:739")
			stacks[root][part] = at
		LapSpy_house_kit_parts.lap("house_kit_parts:740")
		for root: String in stacks:
			LapSpy_house_kit_parts.lap("house_kit_parts:741")
			_fill_stack(out, rows, stacks[root], spec, stock)


static func rooted(shape: Dictionary, share: float) -> Dictionary:
	LapSpy_house_kit_parts.lap("house_kit_parts:745")
	if is_equal_approx(share, 1.0):
		LapSpy_house_kit_parts.lap("house_kit_parts:746")
		return shape
	LapSpy_house_kit_parts.lap("house_kit_parts:747")
	var short := shape.duplicate()
	LapSpy_house_kit_parts.lap("house_kit_parts:748")
	var made: PackedVector3Array = shape["vertices"]
	LapSpy_house_kit_parts.lap("house_kit_parts:749")
	var vertices := made.duplicate()
	LapSpy_house_kit_parts.lap("house_kit_parts:750")
	for i: int in vertices.size():
		LapSpy_house_kit_parts.lap("house_kit_parts:751")
		vertices[i].y *= share if vertices[i].y < 0.0 else 1.0
	LapSpy_house_kit_parts.lap("house_kit_parts:752")
	short["vertices"] = vertices
	LapSpy_house_kit_parts.lap("house_kit_parts:753")
	return short


static func _fill_stack(out: Fill, rows: Array, stack: Dictionary, spec: Dictionary, stock: Stock) -> void:
	LapSpy_house_kit_parts.lap("house_kit_parts:757")
	var takes := TypedRead.arr(spec, "takes")
	LapSpy_house_kit_parts.lap("house_kit_parts:758")
	if not takes.all(func(part: Variant) -> bool: return stack.has(part)):
		LapSpy_house_kit_parts.lap("house_kit_parts:759")
		return
	LapSpy_house_kit_parts.lap("house_kit_parts:760")
	var shaft := TypedRead.dict_of(rows[TypedRead.int_of(stack, takes.front())])
	LapSpy_house_kit_parts.lap("house_kit_parts:761")
	var size := point(shaft, "size")
	LapSpy_house_kit_parts.lap("house_kit_parts:762")
	var given := PackedInt32Array(takes.map(func(part: Variant) -> int: return TypedRead.int_of(stack, part)))
	LapSpy_house_kit_parts.lap("house_kit_parts:763")
	var head := stock.part(TypedRead.text(spec, "head"))
	LapSpy_house_kit_parts.lap("house_kit_parts:764")
	var course := stock.part(TypedRead.text(spec, "course"))
	LapSpy_house_kit_parts.lap("house_kit_parts:765")
	if stock.short_of(TypedRead.text(spec, "head")) or stock.short_of(TypedRead.text(spec, "course")):
		LapSpy_house_kit_parts.lap("house_kit_parts:766")
		out.take(given, [])
	LapSpy_house_kit_parts.lap("house_kit_parts:767")
	if not within(size, TypedRead.arr(spec, "size")) or head.is_empty() or course.is_empty():
		LapSpy_house_kit_parts.lap("house_kit_parts:768")
		return
	LapSpy_house_kit_parts.lap("house_kit_parts:769")
	var turn := turn_of(shaft)
	LapSpy_house_kit_parts.lap("house_kit_parts:770")
	var middle := point(shaft, "origin")
	LapSpy_house_kit_parts.lap("house_kit_parts:771")
	var top := middle.y + size.y * 0.5
	LapSpy_house_kit_parts.lap("house_kit_parts:772")
	var bottom := middle.y - size.y * 0.5
	LapSpy_house_kit_parts.lap("house_kit_parts:773")
	var least := bottom
	LapSpy_house_kit_parts.lap("house_kit_parts:774")
	var rise := TypedRead.num(spec, "rise")
	LapSpy_house_kit_parts.lap("house_kit_parts:775")
	var placed: Array[Array] = [[head, top, rise]]
	LapSpy_house_kit_parts.lap("house_kit_parts:776")
	if stack.has(spec["socket"]):
		LapSpy_house_kit_parts.lap("house_kit_parts:777")
		var roof := point(TypedRead.dict_of(rows[TypedRead.int_of(stack, spec["socket"])]), "origin").y
		LapSpy_house_kit_parts.lap("house_kit_parts:778")
		var foot := stock.part(TypedRead.text(spec, "foot"))
		LapSpy_house_kit_parts.lap("house_kit_parts:779")
		if not foot.is_empty():
			LapSpy_house_kit_parts.lap("house_kit_parts:780")
			var root := TypedRead.num(spec, "root")
			LapSpy_house_kit_parts.lap("house_kit_parts:781")
			var share := minf(1.0, (roof - bottom) / root)
			LapSpy_house_kit_parts.lap("house_kit_parts:782")
			for shape: Dictionary in foot:
				LapSpy_house_kit_parts.lap("house_kit_parts:783")
				var cut: Array[Dictionary] = [rooted(shape, share)]
				LapSpy_house_kit_parts.lap("house_kit_parts:784")
				placed.append([cut, roof, rise])
			LapSpy_house_kit_parts.lap("house_kit_parts:785")
			least = maxf(bottom, roof - TypedRead.num(spec, "sunk"))
	LapSpy_house_kit_parts.lap("house_kit_parts:786")
	var count := maxi(1, roundi((top - least) / rise))
	LapSpy_house_kit_parts.lap("house_kit_parts:787")
	var step := (top - least) / count
	LapSpy_house_kit_parts.lap("house_kit_parts:788")
	for i: int in count:
		LapSpy_house_kit_parts.lap("house_kit_parts:789")
		placed.append([course, top - (i + 0.5) * step, step])
	LapSpy_house_kit_parts.lap("house_kit_parts:790")
	out.take(given, [])
	LapSpy_house_kit_parts.lap("house_kit_parts:791")
	for each: Array in placed:
		LapSpy_house_kit_parts.lap("house_kit_parts:792")
		var parts: Array[Dictionary] = each[0]
		LapSpy_house_kit_parts.lap("house_kit_parts:793")
		var height: float = each[1]
		LapSpy_house_kit_parts.lap("house_kit_parts:794")
		var tall: float = each[2]
		LapSpy_house_kit_parts.lap("house_kit_parts:795")
		var pose := Transform3D(turn, Vector3(middle.x, height, middle.z))
		LapSpy_house_kit_parts.lap("house_kit_parts:796")
		for shape: Dictionary in parts:
			LapSpy_house_kit_parts.lap("house_kit_parts:797")
			var laid := lay(fitted(shape, Vector3(1.0, rise, 1.0), Vector3.ZERO, Vector3(1.0, tall, 1.0)), pose)
			LapSpy_house_kit_parts.lap("house_kit_parts:798")
			var part := TypedRead.text(TypedRead.dict(spec, "surfaces"), shape["surface"], str(takes.front()))
			LapSpy_house_kit_parts.lap("house_kit_parts:799")
			_finish(laid, TypedRead.dict_of(rows[TypedRead.int_of(stack, part)]))
			LapSpy_house_kit_parts.lap("house_kit_parts:800")
			out.keep(laid, given)
