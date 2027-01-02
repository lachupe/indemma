class_name HouseKitParts
extends RefCounted

const PATH: String = "res://data/house_kit/parts.json"
const ERRORS_PATH: String = "res://data/house_kit/level_errors.json"
const SHAPES: StringName = &"house_part_shapes"
const LEAST: float = 0.001
const FLUSH: float = 0.95
const BOLD_ALPHA: float = 0.5
const CORE_ALPHA: float = 0.9

enum Level { BOTH, FAR, RELIEF, FORM }

const LEVEL_ERRORS: Array[float] = [0.02, 0.045]
const DISC_SIDES: int = 16
const DISC_LEAST: float = 0.95
const DISC_MOST: float = 1.1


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

	func take(rows: PackedInt32Array, parts: Array[Dictionary], form: bool = false) -> void:
		var level := HouseKitParts.level_of(parts, false, form)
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
	return TypedRead.dict_of(JsonFile.fixed(PATH))


static func errors_for(part: String, level: String) -> Array[float]:
	var parts := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(ERRORS_PATH)), "parts")
	var recorded := TypedRead.arr(parts, part.trim_suffix("-" + level))
	if recorded.is_empty():
		return LEVEL_ERRORS
	var errors: Array[float] = []
	errors.assign(recorded)
	return errors


static func kit_for(family: String, state: String) -> Dictionary:
	var base := table()
	var own := TypedRead.dict(TypedRead.dict(base, "families"), family)
	if own.is_empty():
		return base
	var worn := TypedRead.dict(own, state) if not state.is_empty() else {}
	var kit := base.duplicate(true)
	var bays := TypedRead.dict(kit, "bays")
	for held: Dictionary in [TypedRead.dict(bays, "slots"), TypedRead.dict(kit, "pieces"), TypedRead.dict(kit, "stacks")]:
		for name: String in held.keys():
			var slot := TypedRead.dict(held, name)
			slot.merge(TypedRead.dict(own, name), true)
			slot.merge(TypedRead.dict(worn, name), true)
	return kit


static func kit_of(plan: Dictionary) -> Dictionary:
	return kit_for(TypedRead.text(plan, "family"), TypedRead.text(plan, "state"))


static func point(row: Dictionary, field: String) -> Vector3:
	return triple(TypedRead.arr(row, field))


static func triple(values: Array) -> Vector3:
	if values.size() < 3:
		return Vector3.ZERO
	return Vector3(TypedRead.num_of(values[0]), TypedRead.num_of(values[1]), TypedRead.num_of(values[2]))


static func turn_of(row: Dictionary) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(TypedRead.num(row, "pitch")), deg_to_rad(TypedRead.num(row, "yaw")),
		deg_to_rad(TypedRead.num(row, "roll"))))


static func piece_mesh(spec: Dictionary) -> Mesh:
	var files := TypedRead.arr(spec, "files")
	return null if files.is_empty() else file_mesh(TypedRead.text_of(files.front()))


static func file_mesh(file: String) -> Mesh:
	return CaveKit.loaded("house_parts/" + file, TypedRead.text(table(), "folder") + file + ".glb")


static func shapes(file: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var mesh := file_mesh(file)
	if mesh == null or ModelMeshes.is_stand_in(mesh):
		return found
	var kept := GpuReadback.shared(mesh, SHAPES)
	if not kept.is_empty():
		found.assign(kept)
		return found
	for surface: int in mesh.get_surface_count():
		var material := mesh.surface_get_material(surface)
		var shape := spread(GpuReadback.arrays(mesh, surface))
		if material == null or shape.is_empty():
			return []
		shape["surface"] = material.resource_name
		_complete(shape, file)
		found.append(shape)
	found.assign(GpuReadback.share(mesh, SHAPES, found.duplicate()))
	return found


static func _complete(shape: Dictionary, file: String) -> void:
	for spec: Dictionary in TypedRead.dict(table(), "pieces").values():
		if not TypedRead.arr(spec, "files").has(file):
			continue
		if TypedRead.arr(spec, "far").has(shape["surface"]):
			shape["outward"] = facing_out(shape)
		var hides := TypedRead.dict(spec, "hides")
		for part: String in TypedRead.arr(hides, "back") + TypedRead.arr(hides, "ends"):
			var held := _bare_name(hides, part)
			if not shape.has(held):
				var out := bare(shape, hides, part)
				out.make_read_only()
				shape[held] = out
	shape.make_read_only()


static func _bare_name(hides: Dictionary, part: String) -> String:
	return "bare_%s_%s" % [TypedRead.arr(hides, "back").has(part), TypedRead.arr(hides, "ends").has(part)]


static func spread(arrays: Array) -> Dictionary:
	if arrays.size() <= Mesh.ARRAY_INDEX or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array \
			or not arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array or not arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
		return {}
	var from: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var facing: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var painted: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var shaded := PackedColorArray()
	if arrays[Mesh.ARRAY_COLOR] is PackedColorArray:
		shaded = arrays[Mesh.ARRAY_COLOR]
	var order := PackedInt32Array(range(from.size()))
	if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		order = arrays[Mesh.ARRAY_INDEX]
	var tones := PackedColorArray()
	var bold := PackedInt32Array()
	var core := PackedInt32Array()
	for at: int in from.size():
		var tone := shaded[at] if at < shaded.size() else Color.WHITE
		tones.append(Color(tone.r, tone.g, tone.b, 0.0))
	for i: int in range(0, order.size(), 3):
		var corners := order.slice(i, i + 3)
		if shaded.is_empty() or Array(corners).all(func(corner: int) -> bool: return shaded[corner].a > BOLD_ALPHA):
			bold.append_array(corners)
		if shaded.is_empty() or Array(corners).all(func(corner: int) -> bool: return shaded[corner].a > CORE_ALPHA):
			core.append_array(corners)
	return {"vertices": from, "normals": facing, "coords": painted, "tones": tones, "index": order, "bold": bold, "core": core}


static func sliced(at: float, made: float, hold: float, want: float) -> float:
	var middle := made * 0.5 - hold
	var more := (want - made) * 0.5
	if absf(at) >= middle:
		return at + signf(at) * more
	return at * (middle + more) / middle


static func fitted(shape: Dictionary, made: Vector3, hold: Vector3, want: Vector3, along: bool = false) -> Dictionary:
	if made.is_equal_approx(want):
		return shape
	var given: PackedVector3Array = shape["vertices"]
	var painted: PackedVector2Array = shape["coords"]
	var vertices := given.duplicate()
	var coords := painted.duplicate()
	for i: int in vertices.size():
		var from := vertices[i]
		var to := Vector3(sliced(from.x, made.x, hold.x, want.x), sliced(from.y, made.y, hold.y, want.y), sliced(from.z, made.z, hold.z, want.z))
		vertices[i] = to
		if along:
			coords[i] += Vector2(to.x - from.x, 0.0)
	return shape.merged({"vertices": vertices, "coords": coords}, true)


static func lay(shape: Dictionary, pose: Transform3D) -> Laid:
	var out := Laid.new()
	var vertices: PackedVector3Array = shape["vertices"]
	var normals: PackedVector3Array = shape["normals"]
	out.coords = shape["coords"]
	out.tones = shape["tones"]
	out.index = shape["index"]
	out.bold = shape["bold"]
	out.core = shape["core"]
	out.vertices = pose * vertices
	out.normals = Transform3D(pose.basis, Vector3.ZERO) * normals
	return out


static func bare(shape: Dictionary, hides: Dictionary, part: String) -> Dictionary:
	var back := TypedRead.arr(hides, "back").has(part)
	var ends := TypedRead.arr(hides, "ends").has(part)
	if not back and not ends:
		return shape
	var held := _bare_name(hides, part)
	if shape.has(held):
		return TypedRead.dict_of(shape[held])
	var out := shape.duplicate()
	out["index"] = in_sight(shape, "index", back, ends)
	out["bold"] = in_sight(shape, "bold", back, ends)
	out["core"] = in_sight(shape, "core", back, ends)
	return out


static func in_sight(shape: Dictionary, field: String, back: bool, ends: bool) -> PackedInt32Array:
	var vertices: PackedVector3Array = shape["vertices"]
	var normals: PackedVector3Array = shape["normals"]
	var index: PackedInt32Array = shape[field]
	var kept := PackedInt32Array()
	for i: int in range(0, index.size(), 3):
		var from := vertices[index[i]]
		var way := (vertices[index[i + 1]] - from).cross(vertices[index[i + 2]] - from).normalized()
		if way.dot(normals[index[i]]) < 0.0:
			way = -way
		if not (back and way.z < -FLUSH) and not (ends and absf(way.x) > FLUSH):
			kept.append_array(index.slice(i, i + 3))
	return kept


static func facing_out(shape: Dictionary) -> PackedInt32Array:
	if shape.has("outward"):
		return shape["outward"]
	var vertices: PackedVector3Array = shape["vertices"]
	var normals: PackedVector3Array = shape["normals"]
	var index: PackedInt32Array = shape["bold"]
	var kept := PackedInt32Array()
	for i: int in range(0, index.size(), 3):
		var from := vertices[index[i]]
		var way := (vertices[index[i + 1]] - from).cross(vertices[index[i + 2]] - from).normalized()
		if way.dot(normals[index[i]]) < 0.0:
			way = -way
		if way.z > FLUSH:
			kept.append_array(index.slice(i, i + 3))
	return kept


static func within(size: Vector3, limits: Array) -> bool:
	if limits.size() != 2:
		return false
	var low := triple(TypedRead.arr_of(limits[0]))
	var high := triple(TypedRead.arr_of(limits[1]))
	for axis: int in 3:
		if size[axis] < low[axis] - LEAST or size[axis] > high[axis] + LEAST:
			return false
	return true


static func holds(size: Vector3, hold: Vector3) -> bool:
	return size.x >= hold.x * 2.0 and size.y >= hold.y * 2.0 and size.z >= hold.z * 2.0


static func fill(plan: Dictionary, stock: Stock = Stock.new()) -> Fill:
	var out := _filled(plan, stock)
	out.waits = stock.waits.duplicate()
	return out


static func _filled(plan: Dictionary, stock: Stock) -> Fill:
	var out := Fill.new()
	var rows := TypedRead.arr(plan, "placements")
	var kit := kit_of(plan)
	var bays := bays_in(rows)
	for key: String in bays:
		_fill_bay(out, rows, bays[key], kit, stock)
	_fill_stacks(out, rows, kit, stock)
	for at: int in rows.size():
		if not out.taken.has(at):
			_fill_piece(out, at, plan, kit, stock)
	return out


static func level_of(parts: Array[Dictionary], flat: bool = false, form: bool = false) -> Level:
	var level: Level = Level.RELIEF if flat else Level.BOTH
	for shape: Dictionary in parts:
		var bold: PackedInt32Array = shape["bold"]
		var whole: PackedInt32Array = shape["index"]
		if bold.size() < whole.size():
			level = Level.FAR
	return Level.FORM if form and level == Level.FAR else level


static func bays_in(rows: Array) -> Dictionary[String, Bay]:
	var bays: Dictionary[String, Bay] = {}
	for at: int in rows.size():
		var row := TypedRead.dict_of(rows[at])
		if TypedRead.text(row, "shape") == "anchor":
			var bay := Bay.new()
			bay.anchor = at
			bays[TypedRead.text(row, "key").get_base_dir()] = bay
	for at: int in rows.size():
		var key := TypedRead.text(TypedRead.dict_of(rows[at]), "key")
		var home := key.get_base_dir()
		while not home.is_empty() and not bays.has(home):
			home = home.get_base_dir()
		if home.is_empty():
			continue
		var tail := key.trim_prefix(home + "/")
		var held: PackedInt32Array = bays[home].tails.get(tail, PackedInt32Array())
		held.append(at)
		bays[home].tails[tail] = held
	return bays


static func matches(tail: String, patterns: Array) -> bool:
	return patterns.any(func(pattern: Variant) -> bool: return tail.match(str(pattern)))


static func row_at(rows: Array, bay: Bay, tail: String) -> Dictionary:
	var held: PackedInt32Array = bay.tails.get(tail, PackedInt32Array())
	return TypedRead.dict_of(rows[held[0]]) if not held.is_empty() else {}


static func _fill_bay(out: Fill, rows: Array, bay: Bay, kit: Dictionary, stock: Stock) -> void:
	var anchor := TypedRead.dict_of(rows[bay.anchor])
	var held := TypedRead.dict(kit, "bays")
	var slot := TypedRead.dict(TypedRead.dict(held, "slots"), TypedRead.text(anchor, "part"))
	if slot.is_empty():
		return
	var takes := TypedRead.arr(slot, "takes")
	var known := takes + TypedRead.arr(held, "kept")
	for piece: Dictionary in TypedRead.dict(kit, "pieces").values():
		if piece.has("tail"):
			known.append(piece["tail"])
	for tail: String in bay.tails:
		if not matches(tail.get_slice("/", 0), known):
			return
	var lintel := row_at(rows, bay, "lintel")
	var sill_tail := TypedRead.text(slot, "sill")
	var sill := row_at(rows, bay, sill_tail) if not sill_tail.is_empty() else {}
	if lintel.is_empty() or (sill.is_empty() and not sill_tail.is_empty()):
		return
	var turn := turn_of(anchor)
	var foot := point(anchor, "origin")
	var over := turn.inverse() * (point(lintel, "origin") - foot)
	var low := 0.0
	if not sill.is_empty():
		low = point(sill, "origin").y - foot.y + point(sill, "size").y * 0.5
	var high := over.y - point(lintel, "size").y * 0.5
	var clear := Vector2(point(lintel, "size").x, high - low)
	var limits := TypedRead.arr(slot, "clear")
	if limits.size() != 2 or not within(Vector3(clear.x, clear.y, 0.0), limits.map(func(pair: Array) -> Array: return pair + [0.0])):
		return
	var given := PackedInt32Array()
	for tail: String in bay.tails:
		if matches(tail, takes):
			given.append_array(bay.tails[tail])
	var file := TypedRead.text_of(TypedRead.arr(slot, "files").front())
	var parts := stock.part(file)
	if stock.short_of(file):
		out.take(given, parts)
	if parts.is_empty():
		return
	var made := triple(TypedRead.arr(slot, "made") + [1.0])
	var hold := triple(TypedRead.arr(slot, "hold") + [0.0])
	var pose := Transform3D(turn, foot + turn * Vector3(over.x, (low + high) * 0.5, 0.0))
	var surfaces := TypedRead.dict(slot, "surfaces")
	var far_surfaces := TypedRead.arr(slot, "far")
	out.take(given, parts, not far_surfaces.is_empty())
	for shape: Dictionary in parts:
		var sized := fitted(shape, made, hold, Vector3(clear.x, clear.y, 1.0))
		var laid := lay(sized, pose)
		if far_surfaces.has(shape["surface"]):
			laid.far = facing_out(sized)
		var source: Variant = surfaces.get(shape["surface"])
		var finish := TypedRead.dict_of(source) if source is Dictionary else row_at(rows, bay, str(source))
		_finish(laid, finish if not finish.is_empty() else lintel)
		out.keep(laid, given)
	for tail: String in bay.tails:
		for at: int in bay.tails[tail]:
			if not matches(tail, takes) and slot.has("glass") and is_pane(TypedRead.dict_of(rows[at])):
				var deep := maxf(point(TypedRead.dict_of(rows[at]), "size").z, 0.08)
				var back := pose * Vector3(0.0, 0.0, TypedRead.num(slot, "glass") - deep * 0.5)
				out.panes[at] = Transform3D(turn * Basis.from_scale(Vector3(clear.x, clear.y, deep)), back)


static func is_pane(row: Dictionary) -> bool:
	return TypedRead.text(row, "part") in ["window_pane", "blind_glass"] or TypedRead.text(row, "material") == "glass"


static func _finish(laid: Laid, row: Dictionary) -> void:
	laid.material = TypedRead.text(row, "material", "timber")
	laid.colour = TypedRead.text(row, "colour")


static func _fill_file(out: Fill, at: int, row: Dictionary, stock: Stock) -> void:
	var given := PackedInt32Array([at])
	var pose := Transform3D(turn_of(row), point(row, "origin"))
	var surfaces := TypedRead.dict(row, "surfaces")
	out.taken[at] = Level.BOTH
	var part := TypedRead.text(row, "part")
	var only := TypedRead.text(row, "only")
	var errors := errors_for(part, only)
	for shape: Dictionary in stock.part(part):
		var laid := lay(shape, pose)
		_finish(laid, TypedRead.dict_of(surfaces.get(shape["surface"], row)))
		laid.alone = true
		laid.only = only
		laid.errors = errors
		out.keep(laid, given)


static func _fill_piece(out: Fill, at: int, plan: Dictionary, kit: Dictionary, stock: Stock) -> void:
	var row := TypedRead.dict_of(TypedRead.arr(plan, "placements")[at])
	if TypedRead.text(row, "shape") not in ["box", "anchor", "profile"]:
		return
	if TypedRead.text(row, "shape") == "anchor" and not TypedRead.text(row, "only").is_empty():
		_fill_file(out, at, row, stock)
		return
	var piece := stock.cuts.piece(plan, row, kit)
	if not piece.drawn():
		return
	var file := TypedRead.text_of(piece.files[absi(TypedRead.text(row, "key").hash()) % piece.files.size()])
	var parts := stock.part(file)
	if parts.is_empty() or not holds(piece.size, piece.hold):
		return
	var pose := piece.posed(row)
	var cut := piece.cut_from(file, parts)
	var given := PackedInt32Array([at])
	out.taken[at] = cut.level
	if piece.spec.has("lantern"):
		out.lanterns.append(pose * triple(TypedRead.arr(piece.spec, "lantern")))
	for surface: int in cut.shapes.size():
		var shape := cut.shapes[surface]
		var laid := lay(shape, pose)
		_finish(laid, TypedRead.dict_of(piece.surfaces.get(shape["surface"], row)))
		laid.alone = TypedRead.text(row, "shape") == "anchor"
		laid.far = cut.far[surface]
		out.keep(laid, given)


static func stand(slot: String, own: String) -> MeshInstance3D:
	var spec := TypedRead.dict(TypedRead.dict(table(), "pieces"), slot)
	var node := MeshInstance3D.new()
	node.mesh = piece_mesh(spec)
	for surface: int in node.mesh.get_surface_count() if node.mesh != null else 0:
		var given := node.mesh.surface_get_material(surface)
		var finish := TypedRead.dict(TypedRead.dict(spec, "surfaces"), given.resource_name if given != null else "")
		node.set_surface_override_material(surface, HouseScans.shared_for(TypedRead.text(finish, "material", own)))
	return node


static func hang_sign(post: Node3D, emblem: String) -> MeshInstance3D:
	var board := stand("inn_sign", emblem)
	board.position = Vector3(0, SignKit.INN_POST_HEIGHT - 0.3, SignKit.POST_WIDTH * 0.5)
	post.add_child(board)
	return board


static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for emblem: String in SignKit.PAINTED:
		var holder := Node3D.new()
		hang_sign(holder, emblem)
		drawn.append({"piece": holder})
	return drawn


static func size_in(row: Dictionary, spec: Dictionary) -> Vector3:
	var size := point(row, "size")
	var made := triple(TypedRead.arr(spec, "made"))
	for axis: int in 3:
		if size[axis] < LEAST:
			size[axis] = made[axis]
	return size


static func piece_for(row: Dictionary, kit: Dictionary) -> Dictionary:
	var part := TypedRead.text(row, "part")
	for spec: Dictionary in TypedRead.dict(kit, "pieces").values():
		if not TypedRead.arr(spec, "takes").has(part) and not TypedRead.dict(spec, "deep").has(part):
			continue
		if spec.has("tail") and TypedRead.text(row, "key").get_file() != spec["tail"]:
			continue
		if spec.has("roles") and not TypedRead.arr(spec, "roles").has(row.get("role")):
			continue
		var size := size_in(row, spec)
		var laid_out := Vector3(maxf(size.x, size.y), minf(size.x, size.y), size.z) if TypedRead.flag(spec, "along") else size
		if within(laid_out, TypedRead.arr(spec, "size")):
			return spec
	return {}


static func leaf(row: Dictionary, size: Vector3, hinge_left: bool, kit: Dictionary) -> Array[Laid]:
	var made: Array[Laid] = []
	if not TypedRead.text(row, "file").is_empty():
		for shape: Dictionary in shapes(TypedRead.text(row, "file")):
			var laid := lay(shape, Transform3D.IDENTITY)
			_finish(laid, TypedRead.dict_of(TypedRead.dict(row, "surfaces").get(shape["surface"], row)))
			made.append(laid)
		return made
	var spec := piece_for(row.merged({"size": [size.x, size.y, size.z]}, true), kit)
	if not TypedRead.flag(spec, "hung"):
		return made
	var hold := triple(TypedRead.arr(spec, "hold"))
	var parts := shapes(TypedRead.text_of(TypedRead.arr(spec, "files")[0 if hinge_left else 1]))
	if parts.is_empty() or not holds(size, hold):
		return made
	var surfaces := TypedRead.dict(spec, "surfaces")
	for shape: Dictionary in parts:
		var laid := lay(fitted(shape, triple(TypedRead.arr(spec, "made")), hold, size), Transform3D.IDENTITY)
		_finish(laid, TypedRead.dict_of(surfaces.get(shape["surface"], row)))
		made.append(laid)
	return made


static func disc(leaf_parts: Array[Laid]) -> Laid:
	if leaf_parts.is_empty() or leaf_parts[0].vertices.is_empty():
		return null
	var box := AABB(leaf_parts[0].vertices[0], Vector3.ZERO)
	for part: Laid in leaf_parts:
		for spot: Vector3 in part.vertices:
			box = box.expand(spot)
	var middle := box.get_center()
	var half := box.size * 0.5
	if half.x < LEAST or half.y < LEAST:
		return null
	var reach := PackedFloat32Array()
	reach.resize(DISC_SIDES)
	var back := INF
	var front := -INF
	for part: Laid in leaf_parts:
		for spot: Vector3 in part.vertices:
			var flat := Vector2((spot.x - middle.x) / half.x, (spot.y - middle.y) / half.y)
			var far := flat.length()
			if far > DISC_MOST:
				return null
			var side := posmod(floori(flat.angle() / TAU * DISC_SIDES), DISC_SIDES)
			reach[side] = maxf(reach[side], far)
			if far > DISC_LEAST:
				back = minf(back, spot.z)
				front = maxf(front, spot.z)
	for far: float in reach:
		if far < DISC_LEAST:
			return null
	return _disc_of(Vector3(middle.x, middle.y, back), Vector3(half.x, half.y, front - back), seen_tone(leaf_parts))


static func seen_tone(parts: Array[Laid]) -> Color:
	var sum := Vector3.ZERO
	var whole := 0.0
	for part: Laid in parts:
		for i: int in range(0, part.index.size(), 3):
			var a := part.index[i]
			var b := part.index[i + 1]
			var c := part.index[i + 2]
			if part.normals[a].z + part.normals[b].z + part.normals[c].z < 1.5:
				continue
			var area := (part.vertices[b] - part.vertices[a]).cross(part.vertices[c] - part.vertices[a]).length()
			for corner: int in [a, b, c]:
				var tone := part.tones[corner]
				sum += Vector3(tone.r, tone.g, tone.b) * area / 3.0
			whole += area
	if whole < LEAST:
		return Color(1.0, 1.0, 1.0, 0.0)
	sum /= whole
	return Color(sum.x, sum.y, sum.z, 0.0)


static func _disc_of(foot: Vector3, reach: Vector3, tone: Color) -> Laid:
	var made := Laid.new()
	for front: bool in [true, false]:
		for rim: bool in [false, true]:
			for k: int in DISC_SIDES:
				var turn := TAU * k / DISC_SIDES
				made.vertices.append(foot + Vector3(cos(turn) * reach.x, sin(turn) * reach.y, reach.z if front else 0.0))
				made.normals.append(Vector3(cos(turn) / reach.x, sin(turn) / reach.y, 0.0).normalized() if rim
					else Vector3.BACK if front else Vector3.FORWARD)
				made.coords.append(Vector2.ZERO)
				made.tones.append(tone)
	var away := 2 * DISC_SIDES
	for k: int in range(1, DISC_SIDES - 1):
		made.far.append_array(PackedInt32Array([0, k + 1, k]))
		made.far.append_array(PackedInt32Array([away, away + k, away + k + 1]))
	for k: int in DISC_SIDES:
		var near := DISC_SIDES + k
		var next := DISC_SIDES + (k + 1) % DISC_SIDES
		made.far.append_array(PackedInt32Array([near, next + away, near + away, near, next, next + away]))
	return made


static func _fill_stacks(out: Fill, rows: Array, kit: Dictionary, stock: Stock) -> void:
	for spec: Dictionary in TypedRead.dict(kit, "stacks").values():
		var takes := TypedRead.arr(spec, "takes")
		var stacks: Dictionary[String, Dictionary] = {}
		for at: int in rows.size():
			var row := TypedRead.dict_of(rows[at])
			var part := TypedRead.text(row, "part")
			if not takes.has(part) and part != spec["socket"]:
				continue
			var key := TypedRead.text(row, "key")
			var root := key if part == takes.front() else key.get_base_dir()
			if not stacks.has(root):
				stacks[root] = {}
			stacks[root][part] = at
		for root: String in stacks:
			_fill_stack(out, rows, stacks[root], spec, stock)


static func rooted(shape: Dictionary, share: float) -> Dictionary:
	if is_equal_approx(share, 1.0):
		return shape
	var short := shape.duplicate()
	var made: PackedVector3Array = shape["vertices"]
	var vertices := made.duplicate()
	for i: int in vertices.size():
		vertices[i].y *= share if vertices[i].y < 0.0 else 1.0
	short["vertices"] = vertices
	return short


static func _fill_stack(out: Fill, rows: Array, stack: Dictionary, spec: Dictionary, stock: Stock) -> void:
	var takes := TypedRead.arr(spec, "takes")
	if not takes.all(func(part: Variant) -> bool: return stack.has(part)):
		return
	var shaft := TypedRead.dict_of(rows[TypedRead.int_of(stack, takes.front())])
	var size := point(shaft, "size")
	var given := PackedInt32Array(takes.map(func(part: Variant) -> int: return TypedRead.int_of(stack, part)))
	var head := stock.part(TypedRead.text(spec, "head"))
	var course := stock.part(TypedRead.text(spec, "course"))
	if stock.short_of(TypedRead.text(spec, "head")) or stock.short_of(TypedRead.text(spec, "course")):
		out.take(given, [])
	if not within(size, TypedRead.arr(spec, "size")) or head.is_empty() or course.is_empty():
		return
	var turn := turn_of(shaft)
	var middle := point(shaft, "origin")
	var top := middle.y + size.y * 0.5
	var bottom := middle.y - size.y * 0.5
	var least := bottom
	var rise := TypedRead.num(spec, "rise")
	var placed: Array[Array] = [[head, top, rise]]
	if stack.has(spec["socket"]):
		var roof := point(TypedRead.dict_of(rows[TypedRead.int_of(stack, spec["socket"])]), "origin").y
		var foot := stock.part(TypedRead.text(spec, "foot"))
		if not foot.is_empty():
			var root := TypedRead.num(spec, "root")
			var share := minf(1.0, (roof - bottom) / root)
			for shape: Dictionary in foot:
				var cut: Array[Dictionary] = [rooted(shape, share)]
				placed.append([cut, roof, rise])
			least = maxf(bottom, roof - TypedRead.num(spec, "sunk"))
	var count := maxi(1, roundi((top - least) / rise))
	var step := (top - least) / count
	for i: int in count:
		placed.append([course, top - (i + 0.5) * step, step])
	out.take(given, [])
	for each: Array in placed:
		var parts: Array[Dictionary] = each[0]
		var height: float = each[1]
		var tall: float = each[2]
		var pose := Transform3D(turn, Vector3(middle.x, height, middle.z))
		for shape: Dictionary in parts:
			var laid := lay(fitted(shape, Vector3(1.0, rise, 1.0), Vector3.ZERO, Vector3(1.0, tall, 1.0)), pose)
			var part := TypedRead.text(TypedRead.dict(spec, "surfaces"), shape["surface"], str(takes.front()))
			_finish(laid, TypedRead.dict_of(rows[TypedRead.int_of(stack, part)]))
			out.keep(laid, given)
