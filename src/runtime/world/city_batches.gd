class_name CityBatches
extends RefCounted

const ROW: int = 12
const SECTORS: int = 16
const RING: float = 420.0
const LAWN_CELL: float = 14.0
const FAR_TREE: float = 34.0
const OUTER: int = 1
const INNER: int = 2
const GATE_KIND: String = "a"
const LEAVES_CLEARED: Array[String] = ["mallorn-crown", "mallorn-sprays"]
const GATE_FORMS: Array[Array] = [["gate-frame", false], ["gate-landing", false], ["gate-far", true]]
const TREE_BOX := AABB(Vector3(-22.0, -1.0, -22.0), Vector3(44.0, 52.0, 44.0))
const GATE_BOX := AABB(Vector3(-34.0, -8.0, -34.0), Vector3(68.0, 15.0, 68.0))

class Batch:
	extends RefCounted

	var file: String = ""
	var wear: String = ""
	var curve := Vector3(0.0, 1.0, 1000.0)
	var poses := PackedFloat32Array()
	var custom: bool = false
	var middle := Vector3.ZERO
	var box := AABB()
	var from: float = 0.0
	var until: float = 0.0
	var shadow: bool = true
	var largest: float = 1.0
	var clear: Array[AABB] = []
	var stood := Transform3D.IDENTITY

	func count() -> int:
		return floori(poses.size() / (16.0 if custom else 12.0))

	func add(pose: Transform3D) -> void:
		var b := pose.basis
		var o := pose.origin
		largest = maxf(largest, b.get_scale().x)
		for value: float in [b.x.x, b.y.x, b.z.x, o.x, b.x.y, b.y.y, b.z.y, o.y, b.x.z, b.y.z, b.z.z, o.z]:
			poses.append(value)


class Sheet:
	extends RefCounted

	var kind: String = ""
	var arrays: Array = []
	var inner: bool = false


static func make(path: String) -> Array[RefCounted]:
	var said := TypedRead.dict_of(JsonFile.read(path))
	var out: Array[RefCounted] = []
	if said.is_empty():
		return out
	ground(TypedRead.dict(said, "land"), out)
	wall(said, out)
	lamps(said, out)
	stream(TypedRead.dict(said, "water"), out)
	trees(said, out)
	var forest := TypedRead.dict(said, "forest")
	for group: Variant in TypedRead.arr(said, "lawn"):
		scattered(TypedRead.dict_of(group), 100.0, true, out)
	for group: Variant in TypedRead.arr(forest, "groups"):
		scattered(TypedRead.dict_of(group), 20.0, false, out)
	pictures(TypedRead.text(forest, "picture"), TypedRead.text(forest, "pictures"), out)
	country(TypedRead.dict(forest, "sheet"), out)
	river(TypedRead.arr(forest, "river"), out)
	return out


static func standing(at: Vector3, turn: float, size: float = 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)


static func shorts(text: String) -> PackedByteArray:
	return Marshalls.base64_to_raw(text)


static func ground(land: Dictionary, out: Array[RefCounted]) -> void:
	var spacing := TypedRead.num(land, "spacing")
	var reach := TypedRead.num(land, "reach")
	var per: int = roundi(TypedRead.num(land, "tile") / spacing)
	var wide: int = roundi(2.0 * reach / spacing) + 1
	var level := shorts(TypedRead.text(land, "level"))
	var soil := shorts(TypedRead.text(land, "soil"))
	var paved := shorts(TypedRead.text(land, "paved"))
	var laid := shorts(TypedRead.text(land, "laid"))
	for tile_z: int in ceili((wide - 1) / float(per)):
		for tile_x: int in ceili((wide - 1) / float(per)):
			var points := PackedVector3Array()
			var normals := PackedVector3Array()
			var tones := PackedColorArray()
			var orders: Dictionary[int, PackedInt32Array] = {OUTER: PackedInt32Array(), INNER: PackedInt32Array()}
			var across: int = mini(per, wide - 1 - tile_x * per)
			var down: int = mini(per, wide - 1 - tile_z * per)
			for j: int in down + 1:
				for i: int in across + 1:
					var x: int = tile_x * per + i
					var z: int = tile_z * per + j
					var at: int = z * wide + x
					points.append(Vector3(x * spacing - reach, level.decode_s16(2 * at) / 100.0, z * spacing - reach))
					var west: float = level.decode_s16(2 * (z * wide + maxi(x - 1, 0))) / 100.0
					var east: float = level.decode_s16(2 * (z * wide + mini(x + 1, wide - 1))) / 100.0
					var north: float = level.decode_s16(2 * (maxi(z - 1, 0) * wide + x)) / 100.0
					var south: float = level.decode_s16(2 * (mini(z + 1, wide - 1) * wide + x)) / 100.0
					normals.append(Vector3(west - east, 2.0 * spacing, north - south).normalized())
					tones.append(Color(soil.decode_s16(2 * at) / 100.0, 0.0, 0.0, 1.0 - paved.decode_s16(2 * at) / 100.0))
					var share: int = laid.decode_s16(2 * ((z - 1) * (wide - 1) + x - 1)) if i > 0 and j > 0 else 0
					if share != 0:
						var here: int = j * (across + 1) + i
						orders[share].append_array([here - across - 2, here - across - 1, here, here - across - 2, here, here - 1])
			for share: int in orders:
				if orders[share].is_empty():
					continue
				var sheet := Sheet.new()
				sheet.kind = "turf"
				sheet.inner = share == INNER
				sheet.arrays = surface(points, normals, tones, orders[share])
				out.append(sheet)


static func surface(points: PackedVector3Array, normals: PackedVector3Array, tones: PackedColorArray, order: PackedInt32Array) -> Array:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	if not tones.is_empty():
		arrays[Mesh.ARRAY_COLOR] = tones
	arrays[Mesh.ARRAY_INDEX] = order
	return arrays


static func wall(said: Dictionary, out: Array[RefCounted]) -> void:
	var near := TypedRead.num(said, "wall_near")
	for value: Variant in TypedRead.arr(said, "wall"):
		var row := TypedRead.dict_of(value)
		var spot := MallornFrames.pair(row["at"])
		var bend: Array = TypedRead.arr(row, "curve")
		var kind := TypedRead.text(row, "kind")
		for form: Array in [["rampart-%s", "turf", 0.0, near], ["rampart-%s-far", "turf", near, 0.0], ["rampart-blades-%s", "blades", 0.0, TypedRead.num(said, "blades_to")]]:
			var one := Batch.new()
			one.file = "house_parts/lorien/" + str(form[0]) % kind
			one.wear = form[1]
			one.curve = Vector3(TypedRead.num_of(bend[0]), TypedRead.num_of(bend[1]), TypedRead.num_of(bend[2]))
			one.from = form[2]
			one.until = form[3]
			one.shadow = one.wear != "blades"
			var turn := TypedRead.num(row, "turn")
			one.middle = Vector3(spot.x, 0.0, spot.y) + Vector3(sin(turn), 0.0, cos(turn)) * one.curve.x
			one.box = AABB(Vector3(-13.0, -8.0, -13.0) + Vector3(sin(turn), 0.0, cos(turn)) * 7.5, Vector3(26.0, 15.0, 26.0)).grow(6.0)
			one.add(Transform3D(Basis(Vector3.UP, turn), Vector3(sin(turn), 0.0, cos(turn)) * -one.curve.x))
			out.append(one)
		if kind == GATE_KIND:
			for form: Array in GATE_FORMS:
				var one := Batch.new()
				one.file = "house_parts/lorien/" + str(form[0])
				one.from = near if form[1] else 0.0
				one.until = 0.0 if form[1] else near
				one.middle = Vector3(spot.x, 0.0, spot.y)
				one.box = GATE_BOX
				one.add(Transform3D(Basis(Vector3.UP, TypedRead.num(row, "turn")), Vector3.ZERO))
				out.append(one)


static func lamps(said: Dictionary, out: Array[RefCounted]) -> void:
	for file: String in ["flet-lamp", "flet-crystal"]:
		var one := Batch.new()
		one.file = "house_parts/lorien/" + file
		one.wear = "crystal" if file == "flet-crystal" else ""
		one.until = TypedRead.num(said, "near_to")
		for value: Variant in TypedRead.arr(said, "lamps"):
			var row: Array = value
			var at := Vector3(TypedRead.num_of(row[0]), TypedRead.num_of(row[2]), TypedRead.num_of(row[1]))
			if one.count() == 0:
				one.middle = at
			one.add(Transform3D(Basis.IDENTITY, at - one.middle))
		if one.count() > 0:
			out.append(one)


static func stream(water: Dictionary, out: Array[RefCounted]) -> void:
	var half := TypedRead.num(water, "half")
	var level := TypedRead.num(water, "level")
	for value: Variant in TypedRead.arr(water, "lines"):
		var line := PackedVector2Array()
		for spot: Variant in value as Array:
			line.append(MallornFrames.pair(spot))
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var order := PackedInt32Array()
		var spots := PackedVector2Array()
		for i: int in line.size():
			var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal() * half
			for spot: Vector2 in [line[i] - way, line[i] + way]:
				points.append(Vector3(spot.x, level, spot.y))
				normals.append(Vector3.UP)
				spots.append(spot)
			if i > 0:
				var at: int = i * 2
				order.append_array([at - 2, at, at - 1, at, at + 1, at - 1])
		var tones := PackedColorArray()
		tones.resize(points.size())
		tones.fill(Color.BLACK)
		var sheet := Sheet.new()
		sheet.kind = "water"
		sheet.arrays = surface(points, normals, tones, order)
		sheet.arrays[Mesh.ARRAY_TEX_UV] = spots
		out.append(sheet)


static func trees(said: Dictionary, out: Array[RefCounted]) -> void:
	var near := TypedRead.num(said, "near_to")
	var far := TypedRead.num(said, "mid_to")
	var stair := TypedRead.dict(said, "stair")
	for value: Variant in TypedRead.arr(said, "trees"):
		var row := TypedRead.dict_of(value)
		var spot := MallornFrames.pair(row["at"])
		var winding := TypedRead.flag(row, "stair")
		var forms: Array = [["mallorn-bole", "", 0.0, far], ["mallorn-crown", "mass", 0.0, near], ["mallorn-sprays", "sprays", 0.0, near], ["mallorn-crown-mid", "mass", near, far],
			["mallorn-crown-far", "mass", far, 0.0], ["bole-far-stair" if winding else "bole-far", "", far, 0.0]]
		for form: Array in forms:
			var one := Batch.new()
			one.file = "house_parts/lorien/" + str(form[0])
			one.wear = form[1]
			one.from = form[2]
			one.until = form[3]
			one.middle = Vector3(spot.x, -0.1, spot.y)
			one.box = TREE_BOX
			var turned: float = 0.0 if str(form[0]).begins_with("bole-far") else TypedRead.num(row, "turn")
			var pose := standing(Vector3.ZERO, turned, TypedRead.num(row, "size"))
			one.add(pose)
			if row.has("clear") and str(form[0]) in LEAVES_CLEARED:
				one.stood = Transform3D(pose.basis, one.middle)
				one.clear = boxes(TypedRead.arr(row, "clear"))
			out.append(one)
		if winding:
			var steps := Batch.new()
			steps.file = "house_parts/lorien/flet-step"
			steps.until = far
			steps.middle = Vector3(spot.x, TypedRead.num(stair, "high") * 0.5, spot.y)
			steps.box = AABB(TREE_BOX.position - Vector3.UP * (steps.middle.y + 0.1), TREE_BOX.size)
			for i: int in TypedRead.int_val(stair["steps"]):
				steps.add(standing(Vector3.UP * (TypedRead.num(stair, "high") * 0.5 - (i + 1) * TypedRead.num(stair, "rise")), -(i + 0.5) * TypedRead.num(stair, "turn")))
			out.append(steps)
	for form: Array in [["mallorn-grove-trunk", "", 0.0, near], ["mallorn-grove-crown", "mass", 0.0, near], ["mallorn-grove-sprays", "sprays", 0.0, near], ["mallorn-wood-trunk", "", near, 0.0], ["mallorn-wood-crown", "mass", near, 0.0]]:
		var held: Dictionary[Vector2i, Batch] = {}
		for value: Variant in TypedRead.arr(said, "grove"):
			var row: Array = value
			var at := Vector3(TypedRead.num_of(row[0]), TypedRead.num_of(row[2]), TypedRead.num_of(row[1]))
			var cell := Vector2i(floori(at.x / 32.0), floori(at.z / 32.0))
			if not held.has(cell):
				var one := Batch.new()
				one.file = "house_parts/lorien/" + str(form[0])
				one.wear = form[1]
				one.from = form[2]
				one.until = form[3]
				one.middle = Vector3((cell.x + 0.5) * 32.0, 0.0, (cell.y + 0.5) * 32.0)
				held[cell] = one
				out.append(one)
			held[cell].add(standing(at - held[cell].middle, TypedRead.num_of(row[3]), TypedRead.num_of(row[4])))


static func boxes(rows: Array) -> Array[AABB]:
	var out: Array[AABB] = []
	for value: Variant in rows:
		var row: Array = value
		var low := Vector3(TypedRead.num_of(row[0]), TypedRead.num_of(row[1]), TypedRead.num_of(row[2]))
		out.append(AABB(low, Vector3(TypedRead.num_of(row[3]), TypedRead.num_of(row[4]), TypedRead.num_of(row[5])) - low))
	return out


static func surfaces_of(mesh: Mesh) -> Array[Array]:
	var out: Array[Array] = []
	for surface_at: int in mesh.get_surface_count():
		out.append(GpuReadback.arrays(mesh, surface_at).duplicate())
	return out


static func kept_of(surfaces: Array[Array], stood: Transform3D, keep_out: Array[AABB]) -> Array[PackedInt32Array]:
	var out: Array[PackedInt32Array] = []
	for arrays: Array in surfaces:
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		out.append(kept_leaves(points, order, stood, keep_out))
	return out


static func thinned(mesh: Mesh, surfaces: Array[Array], kept: Array[PackedInt32Array]) -> ArrayMesh:
	var made := ArrayMesh.new()
	for surface_at: int in surfaces.size():
		var arrays: Array = surfaces[surface_at]
		arrays[Mesh.ARRAY_INDEX] = kept[surface_at]
		var packed: int = (mesh as ArrayMesh).surface_get_format(surface_at) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if mesh is ArrayMesh else 0
		GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, packed)
		made.surface_set_material(made.get_surface_count() - 1, mesh.surface_get_material(surface_at))
	return made


static func cleared(mesh: Mesh, stood: Transform3D, keep_out: Array[AABB]) -> ArrayMesh:
	var surfaces := surfaces_of(mesh)
	return thinned(mesh, surfaces, kept_of(surfaces, stood, keep_out))


static func kept_leaves(points: PackedVector3Array, order: PackedInt32Array, stood: Transform3D, keep_out: Array[AABB]) -> PackedInt32Array:
	var seen: Dictionary[Vector3i, int] = {}
	var joined := PackedInt32Array()
	joined.resize(points.size())
	for i: int in points.size():
		var key := Vector3i((points[i] * 1000.0).round())
		if not seen.has(key):
			seen[key] = i
		joined[i] = seen[key]
	var parent := PackedInt32Array(range(points.size()))
	for i: int in range(0, order.size(), 3):
		var first: int = root_of(parent, joined[order[i]])
		for k: int in [1, 2]:
			parent[root_of(parent, joined[order[i + k]])] = first
	var dropped: Dictionary[int, bool] = {}
	for i: int in range(0, order.size(), 3):
		var a := stood * points[order[i]]
		var b := stood * points[order[i + 1]]
		var c := stood * points[order[i + 2]]
		var low := a.min(b).min(c)
		var high := a.max(b).max(c)
		for box: AABB in keep_out:
			if high.x >= box.position.x and high.y >= box.position.y and high.z >= box.position.z and low.x <= box.end.x and low.y <= box.end.y and low.z <= box.end.z:
				dropped[root_of(parent, joined[order[i]])] = true
	var out := PackedInt32Array()
	for i: int in range(0, order.size(), 3):
		if not dropped.has(root_of(parent, joined[order[i]])):
			out.append_array([order[i], order[i + 1], order[i + 2]])
	return out


static func root_of(parent: PackedInt32Array, at: int) -> int:
	while parent[at] != at:
		at = parent[at]
	return at


static func scattered(group: Dictionary, high: float, by_cell: bool, out: Array[RefCounted]) -> void:
	var raw := shorts(TypedRead.text(group, "rows"))
	var held: Dictionary[Vector2i, Batch] = {}
	for i: int in floori(raw.size() / float(ROW)):
		var from: int = i * ROW
		var at := Vector3(raw.decode_s16(from) / 20.0, raw.decode_s16(from + 2) / high, raw.decode_s16(from + 4) / 20.0)
		var key := Vector2i(floori(at.x / LAWN_CELL), floori(at.z / LAWN_CELL)) if by_cell else sector_of(at)
		if not held.has(key):
			var one := Batch.new()
			one.file = TypedRead.text(group, "file")
			one.wear = TypedRead.text(group, "wear")
			one.until = TypedRead.num(group, "until")
			one.shadow = not by_cell
			one.middle = at
			held[key] = one
			out.append(one)
		held[key].add(standing(at - held[key].middle, raw.decode_s16(from + 6) / 1000.0, raw.decode_s16(from + 8) / 1000.0))


static func sector_of(at: Vector3) -> Vector2i:
	return Vector2i(posmod(floori(atan2(at.x, at.z) / TAU * SECTORS), SECTORS), floori(Vector2(at.x, at.z).length() / RING))


static func pictures(picture: String, text: String, out: Array[RefCounted]) -> void:
	var raw := shorts(text)
	var held: Dictionary[Vector2i, Batch] = {}
	for i: int in floori(raw.size() / float(ROW)):
		var from: int = i * ROW
		var at := Vector3(raw.decode_s16(from) / 20.0, raw.decode_s16(from + 2) / 20.0, raw.decode_s16(from + 4) / 20.0)
		var key := sector_of(at)
		if not held.has(key):
			var one := Batch.new()
			one.file = picture
			one.wear = "picture"
			one.custom = true
			one.shadow = false
			one.box = AABB(at, Vector3.ZERO)
			held[key] = one
			out.append(one)
		held[key].box = held[key].box.expand(at)
		held[key].add(Transform3D(Basis.IDENTITY, at))
		held[key].poses.append_array([raw.decode_s16(from + 6) / 1000.0, raw.decode_s16(from + 8) / 1000.0, raw.decode_s16(from + 10) / 1000.0, 0.0])
	for key: Vector2i in held:
		held[key].box = held[key].box.grow(FAR_TREE)


static func country(said: Dictionary, out: Array[RefCounted]) -> void:
	var steps := TypedRead.int_val(said["steps"])
	var rings := TypedRead.arr(said, "rings")
	var level := shorts(TypedRead.text(said, "level"))
	var leafy := shorts(TypedRead.text(said, "leafy"))
	var reaches := PackedFloat32Array()
	for ring: Variant in rings:
		reaches.append(TypedRead.num_of(ring))
	var each: int = floori(steps / float(SECTORS))
	for sector: int in SECTORS:
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var tones := PackedColorArray()
		var order := PackedInt32Array()
		for ring: int in reaches.size():
			for step: int in each + 1:
				var turn: int = sector * each + step
				var way: float = TAU * turn / steps
				var here: int = ring * (steps + 1) + turn
				var inner: int = maxi(ring - 1, 0)
				var outer: int = mini(ring + 1, reaches.size() - 1)
				var out_slope: float = (level.decode_s16(2 * (outer * (steps + 1) + turn)) - level.decode_s16(2 * (inner * (steps + 1) + turn))) / 20.0 / (reaches[outer] - reaches[inner])
				var before: int = ring * (steps + 1) + posmod(turn - 1, steps)
				var after: int = ring * (steps + 1) + posmod(turn + 1, steps)
				var side_slope: float = (level.decode_s16(2 * after) - level.decode_s16(2 * before)) / 20.0 / (2.0 * TAU / steps * reaches[ring])
				var ahead := Vector3(sin(way), 0.0, cos(way))
				points.append(ahead * reaches[ring] + Vector3.UP * (level.decode_s16(2 * here) / 20.0))
				normals.append((Vector3.UP - ahead * out_slope - Vector3(cos(way), 0.0, -sin(way)) * side_slope).normalized())
				tones.append(Color(leafy.decode_s16(2 * here) / 1000.0, 0.0, 0.0))
				if ring > 0 and step > 0:
					var at: int = ring * (each + 1) + step
					order.append_array([at - each - 2, at - each - 1, at, at - each - 2, at, at - 1])
		var sheet := Sheet.new()
		sheet.kind = "country"
		sheet.arrays = surface(points, normals, tones, order)
		out.append(sheet)


static func river(rows: Array, out: Array[RefCounted]) -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var order := PackedInt32Array()
	for i: int in rows.size():
		var row: Array = rows[i]
		var high := TypedRead.num_of(row[2])
		for spot: Vector2 in [Vector2(TypedRead.num_of(row[0]), TypedRead.num_of(row[1])), Vector2(TypedRead.num_of(row[3]), TypedRead.num_of(row[4]))]:
			points.append(Vector3(spot.x, high, spot.y))
			normals.append(Vector3.UP)
		if i > 0:
			var at: int = i * 2
			order.append_array([at - 2, at, at - 1, at, at + 1, at - 1])
	var sheet := Sheet.new()
	sheet.kind = "river"
	sheet.arrays = surface(points, normals, PackedColorArray(), order)
	out.append(sheet)
