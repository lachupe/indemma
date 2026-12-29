extends RefCounted

const GreatWay = preload("res://src/runtime/rooms/great_way.gd")
const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const FOLDER := "res://tools/great_way_stage"
const THICK := 0.6
const LOW := 1.2
const ROAD_HIGH := 2.4
const HALL_HIGH := 4.4
const DEEP := 1.6
const CAP := 1.05
const LEAST_STUB := 0.3
const WHOLE_OVER := 0.2
const ON_WALL := 3.5


class Built extends RefCounted:
	var root := Node3D.new()
	var data: Dictionary
	var ways: Dictionary[String, GreatWay.Way] = {}
	var stone := GreatWay.Sheet.new()
	var paving := GreatWay.Sheet.new()
	var dressed := GreatWay.Sheet.new()
	var arches := GreatWay.Sheet.new()
	var props := SurfaceTool.new()
	var prop_count := 0
	var own_count := 0
	var gilded := GreatWay.Sheet.new()
	var solids: Array[PackedVector3Array] = []

	func _init() -> void:
		props.begin(Mesh.PRIMITIVE_TRIANGLES)

	func origin() -> Vector3:
		return point(TypedRead.arr(data, "origin"))

	func point(plan: Array) -> Vector3:
		var values: Array[float] = []
		values.assign(plan)
		return Vector3(values[0], values[2], -values[1])

	func way_of(plan: Array) -> Vector3:
		var values: Array[float] = []
		values.assign(plan)
		return Vector3(values[0], 0.0, -values[1])

	func triangles() -> int:
		var total := stone.count() + paving.count() + dressed.count() + arches.count() + prop_count + own_count
		for way: GreatWay.Way in ways.values():
			total += way.triangles()
		return total

	func add_prop(mesh: Mesh, xform: Transform3D) -> void:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.append_from(mesh, 0, xform)
		var made := GpuReadback.made(tool)
		prop_count += GreatWay.Way.triangles_of(made)
		GpuReadback.append_arrays(props, GreatWay.Sheet.seated(made), Transform3D.IDENTITY)

	func look() -> GreatWay.Style:
		return GreatWay.Style.from_data(TypedRead.dict(data, "stone"))

	func add_instance(mesh: Mesh, material: Material = null) -> void:
		var instance := MeshInstance3D.new()
		instance.mesh = mesh
		instance.material_override = material
		root.add_child(instance)


static func read(name: String) -> Dictionary:
	return TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string("%s/%s.json" % [FOLDER, name])))


static func build(data: Dictionary) -> Built:
	var built := Built.new()
	built.data = data
	for entry: Variant in TypedRead.arr(data, "roads"):
		_road(built, TypedRead.dict_of(entry))
	if data.has("helix"):
		_helix(built)
	if data.has("span"):
		_span(built)
	for entry: Variant in TypedRead.arr(data, "walls"):
		_wall(built, TypedRead.dict_of(entry))
	for entry: Variant in TypedRead.arr(data, "portals"):
		_portal(built, TypedRead.dict_of(entry))
	_floors(built)
	_blocks(built)
	_lamps(built)
	_finish(built)
	return built


static func _finish(built: Built) -> void:
	for way: GreatWay.Way in built.ways.values():
		for mesh: ArrayMesh in way.meshes():
			built.add_instance(mesh)
	var look := built.look()
	var dressing := GreatWay.Style.from_data(TypedRead.dict(built.data, "dressed"))
	if built.stone.count() > 0:
		built.add_instance(built.stone.mesh(look.wall_material()))
	if built.arches.count() > 0:
		built.add_instance(built.arches.mesh(look.arch_material()))
	if built.paving.count() > 0:
		built.add_instance(built.paving.mesh(dressing.floor_material()))
	if built.dressed.count() > 0:
		built.add_instance(built.dressed.mesh(dressing.wall_material()))
	if built.prop_count > 0:
		built.add_instance(GpuReadback.made(built.props), look.wall_material())
	if built.gilded.count() > 0:
		built.own_count += built.gilded.count()
		built.add_instance(built.gilded.mesh(DwarvenHall.stone()))


static func _add_solid(cut: Built, sheet: GreatWay.Sheet, foot: PackedVector3Array, top: PackedVector3Array, tone: float,
		colour: Color = Color.WHITE) -> void:
	GreatWay.solid(sheet, foot, top, tone, CAP if colour == Color.WHITE else 1.0, colour)
	var held := foot.duplicate()
	held.append_array(top)
	cut.solids.append(held)


static func _upright(cut: Built, sheet: GreatWay.Sheet, foot: PackedVector3Array, low: float, high: float, tone: float,
		colour: Color = Color.WHITE) -> void:
	var base := PackedVector3Array()
	var top := PackedVector3Array()
	for spot: Vector3 in foot:
		base.append(Vector3(spot.x, low, spot.z))
		top.append(Vector3(spot.x, high, spot.z))
	_add_solid(cut, sheet, base, top, tone, colour)


static func stop_road(data: Dictionary, room: int) -> String:
	for entry: Variant in TypedRead.arr(data, "stops"):
		var stop := TypedRead.dict_of(entry)
		if TypedRead.int_of(stop, "room") == room:
			return TypedRead.text(stop, "road")
	return ""


static func cutaway(built: Built, stand_road: String, stand: Vector3, eye: Vector3) -> Built:
	var cut := Built.new()
	cut.data = built.data
	var plane := stand.y + TypedRead.num(built.data, "cut")
	for entry: Variant in TypedRead.arr(built.data, "roads"):
		_cut_road(cut, built, TypedRead.dict_of(entry), INF if TypedRead.text(TypedRead.dict_of(entry), "name") == stand_road else plane + 0.3, eye)
	if plane > 0.0:
		var hall_top := minf(plane, HALL_HIGH)
		for entry: Variant in TypedRead.arr(built.data, "walls"):
			_cut_wall(cut, built, TypedRead.dict_of(entry), hall_top, eye)
		for entry: Variant in TypedRead.arr(built.data, "portals"):
			_cut_portal(cut, built, TypedRead.dict_of(entry), hall_top, eye)
		_floors(cut)
		_cut_blocks(cut, hall_top, eye)
	_cut_lamps(cut, built, minf(plane, HALL_HIGH), eye)
	_finish(cut)
	return cut


static func _cut_road(cut: Built, built: Built, road: Dictionary, limit: float, eye: Vector3) -> void:
	var name := TypedRead.text(road, "name")
	var whole := built.ways[name]
	var from := INF
	var to := -INF
	for k: int in whole.knots.size():
		if whole.levels[k] <= limit:
			from = minf(from, whole.knots[k])
			to = maxf(to, whole.knots[k])
	if to <= from:
		return
	if whole.style.floored:
		var look := TypedRead.dict(road, "style").duplicate()
		look.merge({"ribs": 0.0, "courses": 0.0, "shelled": false}, true)
		var way := GreatWay.Way.new(whole.sections, GreatWay.Style.from_data(look))
		way.shown_from = from
		way.shown_to = to
		way.build()
		cut.ways[name] = way
	var wall_from := maxf(from, whole.style.apron)
	var wall_to := to
	for entry: Variant in TypedRead.arr(built.data, "walls"):
		for pair: Variant in TypedRead.arr(TypedRead.dict_of(entry), "openings"):
			var values := TypedRead.arr_of(pair)
			if TypedRead.text_of(values[0]) != name:
				continue
			var s := TypedRead.num_of(values[1])
			if s < whole.length * 0.5:
				wall_from = maxf(wall_from, s + THICK)
			else:
				wall_to = minf(wall_to, s - THICK)
	var stations := PackedFloat32Array([wall_from])
	for s: float in whole.along:
		if s > wall_from + 1e-3 and s < wall_to - 1e-3:
			stations.append(s)
	stations.append(wall_to)
	for hand: float in [-1.0, 1.0]:
		if (0 if hand < 0.0 else 4) in whole.style.skip_edges:
			continue
		for i: int in stations.size() - 1:
			if stations[i + 1] - stations[i] < 1e-3:
				_cut_jamb(cut, whole, stations[i], hand, eye)
			else:
				_cut_side(cut, whole, stations[i], stations[i + 1], hand, eye)
	for s: float in whole.rib_stations:
		if s > wall_from + GreatWay.RIB_HALF and s < wall_to - GreatWay.RIB_HALF:
			_cut_rib(cut, whole, s, eye)
	if to < whole.length - 1e-3:
		_cut_end(cut, whole, to - THICK, to)
	if from > 1e-3:
		_cut_end(cut, whole, from, from + THICK)


static func _side_high(way: GreatWay.Way, s: float, hand: float, eye: Vector3) -> float:
	var section := way.at(s)
	var out := section.side * hand
	if (eye - section.centre - out * section.hw).dot(out) > 0.0:
		return LOW
	return minf(ROAD_HIGH if way.style.floored else HALL_HIGH, section.s)


static func _cut_side(cut: Built, way: GreatWay.Way, a: float, b: float, hand: float, eye: Vector3) -> void:
	var high := _side_high(way, (a + b) * 0.5, hand, eye)
	var foot := PackedVector3Array()
	var top := PackedVector3Array()
	for corner: Vector2 in [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, THICK), Vector2(0.0, THICK)]:
		var s := lerpf(a, b, corner.x)
		var section := way.at(s, corner.x < 0.5)
		var spot := section.centre + section.side * hand * (section.hw + corner.y)
		foot.append(Vector3(spot.x, way.floor_at(s) - DEEP, spot.z))
		top.append(Vector3(spot.x, way.floor_at(s) + high, spot.z))
	_add_solid(cut, cut.stone, foot, top, 0.9 * way.shade_at((a + b) * 0.5))


static func _cut_jamb(cut: Built, way: GreatWay.Way, s: float, hand: float, eye: Vector3) -> void:
	var before := way.at(s, false)
	var after := way.at(s)
	var ahead := after.ahead() * signf(after.hw - before.hw)
	var near := minf(before.hw, after.hw)
	var wide := maxf(before.hw, after.hw) + THICK
	var foot := PackedVector3Array()
	for corner: Vector2 in [Vector2(near, 0.0), Vector2(wide, 0.0), Vector2(wide, -THICK), Vector2(near, -THICK)]:
		foot.append(after.centre + after.side * hand * corner.x + ahead * corner.y)
	var level := way.floor_at(s)
	var high := LOW if (eye - after.centre).dot(ahead) < 0.0 else ROAD_HIGH
	_upright(cut, cut.stone, foot, level - DEEP, level + high, 0.9 * way.shade_at(s))


static func _cut_rib(cut: Built, way: GreatWay.Way, s: float, eye: Vector3) -> void:
	var section := way.at(s)
	var ahead := section.ahead()
	for hand: float in [-1.0, 1.0]:
		var high := _side_high(way, s, hand, eye)
		if high <= LOW:
			continue
		for order: Vector2 in [Vector2(0.45, 0.6), Vector2(0.24, 1.15)]:
			var foot := PackedVector3Array()
			for corner: Vector2 in [Vector2(0.0, -0.5), Vector2(0.0, 0.5), Vector2(order.x, 0.5), Vector2(order.x, -0.5)]:
				foot.append(section.centre + section.side * hand * (section.hw - corner.x) + ahead * corner.y * order.y)
			var level := way.floor_at(s)
			_upright(cut, cut.stone, foot, level - THICK, level + high + order.x * 0.6, 1.1 * way.shade_at(s))


static func _cut_end(cut: Built, way: GreatWay.Way, a: float, b: float) -> void:
	var foot := PackedVector3Array()
	var top := PackedVector3Array()
	for corner: Vector2 in [Vector2(a, -1.0), Vector2(b, -1.0), Vector2(b, 1.0), Vector2(a, 1.0)]:
		var section := way.at(corner.x)
		var spot := section.centre + section.side * corner.y * section.hw
		foot.append(Vector3(spot.x, way.floor_at(corner.x) - DEEP, spot.z))
		top.append(Vector3(spot.x, way.floor_at(corner.x) - 0.12, spot.z))
	_add_solid(cut, cut.stone, foot, top, 0.7 * way.shade_at(a))


static func _seen_behind(wall: Dictionary, built: Built, eye: Vector3) -> bool:
	return (eye - built.point(TypedRead.arr(wall, "at"))).dot(built.way_of(TypedRead.arr(wall, "facing"))) < 0.0


static func _cut_wall(cut: Built, built: Built, wall: Dictionary, high: float, eye: Vector3) -> void:
	var at := built.point(TypedRead.arr(wall, "at"))
	var across := built.way_of(TypedRead.arr(wall, "across"))
	var back := -built.way_of(TypedRead.arr(wall, "facing"))
	var ends := TypedRead.arr(wall, "top")
	var over := THICK if absf(back.x) > 0.5 else 0.0
	var breaks: Array[float] = [TypedRead.num_of(TypedRead.arr_of(ends[0])[0]) - over, TypedRead.num_of(TypedRead.arr_of(ends[ends.size() - 1])[0]) + over]
	for pair: Variant in TypedRead.arr(wall, "openings"):
		var values := TypedRead.arr_of(pair)
		var opening := _opening(built.ways[TypedRead.text_of(values[0])], TypedRead.num_of(values[1]))
		var middle := (opening.centre - at).dot(across)
		breaks.append(middle - opening.hw)
		breaks.append(middle + opening.hw)
	breaks.sort()
	var top := LOW if _seen_behind(wall, built, eye) else high
	for i: int in range(0, breaks.size() - 1, 2):
		var foot := PackedVector3Array([at + across * breaks[i], at + across * breaks[i + 1], at + across * breaks[i + 1] + back * THICK,
			at + across * breaks[i] + back * THICK])
		_upright(cut, cut.stone, foot, TypedRead.num(wall, "base"), top, 0.85)


static func _cut_portal(cut: Built, built: Built, portal: Dictionary, high: float, eye: Vector3) -> void:
	var section := _opening(built.ways[TypedRead.text(portal, "road")], TypedRead.num(portal, "s"))
	var facing := built.way_of(TypedRead.arr(portal, "facing"))
	var band := TypedRead.num(portal, "band", 0.6)
	var behind := (eye - section.centre).dot(facing) < 0.0
	var top := maxf(0.0, section.centre.y) + LOW if behind else minf(high, section.centre.y + section.s)
	var low := minf(0.0, section.centre.y) - 0.3
	var courses := maxi(1, roundi((top - low) / 1.1))
	for hand: float in [-1.0, 1.0]:
		for order: int in 3:
			var reach := 0.55 + 0.6 * order if order < 2 else 0.95
			for j: int in courses:
				var out := reach + 0.03 * ((j + order) % 2)
				var foot := PackedVector3Array()
				for corner: Vector2 in [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]:
					foot.append(section.centre + section.side.normalized() * hand * (section.hw + band * (order + corner.x)) + facing * out * corner.y)
				var tone := 1.0 + 0.16 * ((j + order) % 2) - (0.1 if order == 1 else 0.0)
				_upright(cut, cut.stone, foot, lerpf(low, top, float(j) / courses), lerpf(low, top, float(j + 1) / courses), tone)


static func _held_top(cut: Built, spot: Vector3, high: float, eye: Vector3) -> float:
	for entry: Variant in TypedRead.arr(cut.data, "walls"):
		var wall := TypedRead.dict_of(entry)
		if absf((spot - cut.point(TypedRead.arr(wall, "at"))).dot(cut.way_of(TypedRead.arr(wall, "facing")))) < ON_WALL and _seen_behind(wall, cut, eye):
			return LOW
	return high


static func _cut_box(cut: Built, sheet: GreatWay.Sheet, centre: Vector3, size: Vector3, high: float, tone: float, colour: Color = Color.WHITE) -> void:
	var low := centre.y - size.y * 0.5
	var top := centre.y + size.y * 0.5
	if top > high + WHOLE_OVER:
		top = high
		if top - low < LEAST_STUB:
			return
	var foot := PackedVector3Array()
	for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		foot.append(centre + Vector3(corner.x * size.x, 0.0, corner.y * size.z))
	_upright(cut, sheet, foot, low, top, tone, colour)


static func _cut_blocks(cut: Built, high: float, eye: Vector3) -> void:
	for kind: String in ["blocks", "gilt"]:
		for entry: Variant in TypedRead.arr(cut.data, kind):
			var v: Array[float] = []
			v.assign(TypedRead.arr_of(entry))
			var centre := Vector3(v[0], v[2], -v[1])
			var top := _held_top(cut, centre, high, eye)
			if kind == "gilt":
				_cut_box(cut, cut.gilded, centre, Vector3(v[3], v[5], v[4]), top - 0.02, 1.0, GreatWay.GILT)
			else:
				_cut_box(cut, cut.stone, centre, Vector3(v[3], v[5], v[4]), top, v[6])


static func _cut_lamps(cut: Built, built: Built, high: float, eye: Vector3) -> void:
	for entry: Variant in TypedRead.arr(cut.data, "lamps"):
		var lamp := TypedRead.dict_of(entry)
		var pose := _lamp_pose(built, lamp)
		var top := high
		if lamp.has("road"):
			var name := TypedRead.text(lamp, "road")
			var s := TypedRead.num(lamp, "along")
			if not cut.ways.has(name) or not cut.ways[name].shows(s, s):
				continue
			top = built.ways[name].floor_at(s) + _side_high(built.ways[name], s, TypedRead.num(lamp, "hand"), eye)
		elif high < 0.0:
			continue
		else:
			top = _held_top(cut, pose.origin, high, eye)
		if pose.origin.y + 0.4 <= top:
			_bracket(cut, pose.origin, pose.basis.z, TypedRead.flag(lamp, "lit"))
		if TypedRead.flag(lamp, "light"):
			_lamp_light(cut, pose)


static func _span(built: Built) -> void:
	var span := TypedRead.dict(built.data, "span")
	var rift := TypedRead.dict(built.data, "rift")
	var half := TypedRead.num(span, "half", 7.5)
	var rough := TypedRead.num(rift, "rough", 1.4)
	GreatWay.span(built.paving, built.dressed, half, TypedRead.num(span, "rise", 0.9), rough + 0.9,
		Vector2(TypedRead.num(span, "width_crown", 1.05), TypedRead.num(span, "width_foot", 1.25)),
		Vector2(TypedRead.num(span, "thick_crown", 0.42), TypedRead.num(span, "thick_foot", 2.2)), TypedRead.num(span, "wear", 0.04))
	GreatWay.rift(built.stone, built.paving, half, TypedRead.num(rift, "reach", 30.0), TypedRead.num(rift, "halls", 12.0),
		TypedRead.num(rift, "low", -36.0), TypedRead.num(rift, "high", 16.0), rough,
		Vector2(TypedRead.num(rift, "west_floor", 9.0), TypedRead.num(rift, "east_floor", 4.0)))


static func _road(built: Built, road: Dictionary) -> void:
	var name := TypedRead.text(road, "name")
	var look := TypedRead.dict(road, "style")
	var sections: Array[GreatWay.Section] = []
	for row: Variant in TypedRead.arr(road, "rows"):
		sections.append(GreatWay.Section.from_row(TypedRead.arr_of(row)))
	built.ways[name] = GreatWay.way(sections, GreatWay.Style.from_data(look))


static func _opening(way: GreatWay.Way, s: float) -> GreatWay.Section:
	var section := way.at(s)
	var floor_y := way.floor_at(s)
	var drop := section.centre.y - floor_y
	section.centre.y = floor_y
	section.h += drop
	section.s += drop
	return section


static func _wall(built: Built, wall: Dictionary) -> void:
	var top := PackedVector2Array()
	for pair: Variant in TypedRead.arr(wall, "top"):
		var values: Array[float] = []
		values.assign(TypedRead.arr_of(pair))
		top.append(Vector2(values[0], values[1]))
	var openings: Array[GreatWay.Section] = []
	for pair: Variant in TypedRead.arr(wall, "openings"):
		var values := TypedRead.arr_of(pair)
		openings.append(_opening(built.ways[TypedRead.text_of(values[0])], TypedRead.num_of(values[1])))
	GreatWay.end_wall(built.stone, built.point(TypedRead.arr(wall, "at")), built.way_of(TypedRead.arr(wall, "across")),
		built.way_of(TypedRead.arr(wall, "facing")), top, TypedRead.num(wall, "base"), openings, 0.85)


static func _portal(built: Built, portal: Dictionary) -> void:
	var way := built.ways[TypedRead.text(portal, "road")]
	var section := _opening(way, TypedRead.num(portal, "s"))
	GreatWay.arch_head(built.arches, section, built.way_of(TypedRead.arr(portal, "facing")), TypedRead.num(portal, "band", 0.6),
		minf(0.0, section.centre.y))


static func _worn(worn: Dictionary, x: float, n: float) -> float:
	if worn.is_empty():
		return 0.0
	var mid := TypedRead.num(worn, "mid_n")
	var clip := TypedRead.num(worn, "clip")
	if absf(n - mid) >= clip:
		return 0.0
	var t := (n - mid) / TypedRead.num(worn, "half")
	var centre := TypedRead.num(worn, "x") - TypedRead.num(worn, "bow") * maxf(0.0, 1.0 - t * t)
	var off := (x - centre) / TypedRead.num(worn, "width")
	var edge := clampf(minf((TypedRead.num(worn, "east") - x) / 1.5, (x - TypedRead.num(worn, "west")) / 1.5), 0.0, 1.0)
	return exp(-off * off) * minf(1.0, (clip - absf(n - mid)) / 2.0) * edge


static func _floors(built: Built) -> void:
	var worn := TypedRead.dict(built.data, "worn")
	var depth := TypedRead.num(worn, "depth")
	for entry: Variant in TypedRead.arr(built.data, "floors"):
		var rect: Array[float] = []
		rect.assign(TypedRead.arr_of(entry))
		var wide := ceili(rect[1] - rect[0])
		var long := ceili(rect[3] - rect[2])
		for i: int in wide:
			for j: int in long:
				var corners: Array[Vector3] = []
				var tones: Array[float] = []
				for seat: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
					var x := lerpf(rect[0], rect[1], float(seat.x) / wide)
					var n := lerpf(rect[2], rect[3], float(seat.y) / long)
					var worked := _worn(worn, x, n)
					corners.append(Vector3(x, rect[4] - depth * worked, -n))
					tones.append(1.0 + 0.3 * worked)
				built.paving.triangle(corners[0], corners[1], corners[2], Vector3.UP, Vector3(tones[0], tones[1], tones[2]))
				built.paving.triangle(corners[0], corners[2], corners[3], Vector3.UP, Vector3(tones[0], tones[2], tones[3]))


static func _block(built: Built, centre: Vector3, size: Vector3, shade: float) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	DwarvenHall.block(tool, centre, size, shade)
	built.add_prop(GpuReadback.made(tool), Transform3D.IDENTITY)


static func _canted(built: Built, centre: Vector3, size: Vector3, shade: float, cant: float, top_only: bool) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	DwarvenHall.block(tool, centre, size, shade)
	var faces := GpuReadback.made(tool).surface_get_arrays(0)
	var points: PackedVector3Array = faces[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = faces[Mesh.ARRAY_NORMAL]
	for i: int in points.size():
		if not top_only or points[i].y > centre.y:
			points[i].y -= cant * (points[i].z - centre.z)
		if not top_only or normals[i].y > 0.5:
			normals[i] = Vector3(normals[i].x, normals[i].y, normals[i].z + cant * normals[i].y).normalized()
	faces[Mesh.ARRAY_VERTEX] = points
	faces[Mesh.ARRAY_NORMAL] = normals
	var shaped := SurfaceTool.new()
	shaped.begin(Mesh.PRIMITIVE_TRIANGLES)
	GpuReadback.append_arrays(shaped, faces, Transform3D.IDENTITY)
	built.add_prop(GpuReadback.made(shaped), Transform3D.IDENTITY)


static func _blocks(built: Built) -> void:
	for entry: Variant in TypedRead.arr(built.data, "blocks"):
		var v: Array[float] = []
		v.assign(TypedRead.arr_of(entry))
		var centre := Vector3(v[0], v[2], -v[1])
		if v.size() == 7:
			_block(built, centre, Vector3(v[3], v[5], v[4]), v[6])
		else:
			_canted(built, centre, Vector3(v[3], v[5], v[4]), v[6], v[7], v.size() > 8)
	for entry: Variant in TypedRead.arr(built.data, "gilt"):
		var v: Array[float] = []
		v.assign(TypedRead.arr_of(entry))
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		HouseKitCrown.append_box(tool, Vector3(v[3], v[5], v[4]), Transform3D(Basis.IDENTITY, Vector3(v[0], v[2], -v[1])))
		var made := GpuReadback.made(tool)
		var coloured := GreatWay.Sheet.new()
		var faces := made.surface_get_arrays(0)
		var points: PackedVector3Array = faces[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = faces[Mesh.ARRAY_NORMAL]
		var order := PackedInt32Array()
		if faces[Mesh.ARRAY_INDEX] != null:
			order = faces[Mesh.ARRAY_INDEX]
		if order.is_empty():
			for i: int in points.size():
				order.append(i)
		for i: int in range(0, order.size(), 3):
			coloured.triangle(points[order[i]], points[order[i + 1]], points[order[i + 2]], normals[order[i]], Vector3.ONE, GreatWay.GILT)
		built.own_count += coloured.count()
		built.add_instance(coloured.mesh(DwarvenHall.stone()))
	for entry: Variant in TypedRead.arr(built.data, "ornaments"):
		var ornament := TypedRead.dict_of(entry)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		DwarvenHall.lozenge(tool, built.point(TypedRead.arr(ornament, "at")), built.way_of(TypedRead.arr(ornament, "face")),
			TypedRead.num(ornament, "band", 1.0))
		built.add_prop(GpuReadback.made(tool), Transform3D.IDENTITY)


static func _lamps(built: Built) -> void:
	for entry: Variant in TypedRead.arr(built.data, "lamps"):
		var lamp := TypedRead.dict_of(entry)
		if lamp.has("road"):
			var s := TypedRead.num(lamp, "along")
			var length := built.ways[TypedRead.text(lamp, "road")].length
			if s < 0.0 or s > length:
				push_error("A lamp at %.2f lies outside its road of %.2f" % [s, length])
				continue
		var pose := _lamp_pose(built, lamp)
		_bracket(built, pose.origin, pose.basis.z, TypedRead.flag(lamp, "lit"))
		if TypedRead.flag(lamp, "light"):
			_lamp_light(built, pose)


static func _lamp_pose(built: Built, lamp: Dictionary) -> Transform3D:
	var at := Vector3.ZERO
	var face := Vector3.ZERO
	if lamp.has("road"):
		var way := built.ways[TypedRead.text(lamp, "road")]
		var s := TypedRead.num(lamp, "along")
		var section := way.at(s)
		var hand := TypedRead.num(lamp, "hand")
		at = section.centre + section.side * hand * section.hw
		at.y = way.floor_at(s) + TypedRead.num(lamp, "up")
		face = -section.side.normalized() * hand
	else:
		at = built.point(TypedRead.arr(lamp, "at"))
		face = built.way_of(TypedRead.arr(lamp, "face"))
	return Transform3D(Basis(Vector3.UP.cross(face), Vector3.UP, face), at)


static func _lamp_light(built: Built, pose: Transform3D) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.4)
	light.omni_range = 11.0
	light.light_energy = 0.9
	light.position = pose.origin + pose.basis.z * 1.1
	built.root.add_child(light)


static func _bracket(built: Built, at: Vector3, face: Vector3, lit: bool) -> void:
	var flat := Vector3(absf(face.x), 0.0, absf(face.z))
	var thin := Vector3(0.09, 0.0, 0.09) + flat * 0.46
	_block(built, at + face * 0.27, Vector3(thin.x, 0.09, thin.z), 0.55)
	_block(built, at + face * 0.55 + Vector3.DOWN * 0.025, Vector3(0.34, 0.55, 0.34), 0.42)
	_block(built, at + face * 0.55 + Vector3.UP * 0.305, Vector3(0.52, 0.11, 0.52), 0.62)
	if not lit:
		return
	var box := BoxMesh.new()
	box.size = Vector3(0.36, 0.3, 0.36)
	var instance := MeshInstance3D.new()
	instance.mesh = box
	instance.material_override = MaterialLibrary.standard(Color(1.0, 0.66, 0.3), 1.0, MaterialLibrary.UNSHADED)
	instance.position = at + face * 0.55
	built.root.add_child(instance)


static func _helix(built: Built) -> void:
	var helix := TypedRead.dict(built.data, "helix")
	var radius := TypedRead.num(helix, "radius", 9.4)
	var half := TypedRead.num(helix, "half", 0.9)
	var height := TypedRead.num(helix, "height", 6.0)
	var segments := TypedRead.int_of(helix, "segments", 96)
	var grade := TypedRead.num(helix, "rise", 0.24) / TypedRead.num(helix, "going", 0.26)
	var landing := TypedRead.num(helix, "landing", 2.4) / radius
	var below := TypedRead.num(helix, "turns_below", 2.0) * TAU
	var above := TypedRead.num(helix, "turns_above", 2.0) * TAU
	var step := TAU / segments
	var angles: Array[float] = []
	var count_below := ceili(below / step)
	for i: int in count_below:
		angles.append(-below + below * i / count_below)
	angles.append(0.0)
	angles.append(landing)
	var count_above := ceili(above / step)
	for i: int in count_above:
		angles.append(landing + above * (i + 1) / count_above)
	var sections: Array[GreatWay.Section] = []
	for angle: float in angles:
		var out := Vector3(cos(angle), 0.0, -sin(angle))
		var z := radius * grade * (minf(angle, 0.0) + maxf(angle - landing, 0.0))
		sections.append(GreatWay.Section.of(out * radius + Vector3.UP * z, -out, half, height, height * 0.6, half * 0.5))
	built.ways["stair"] = GreatWay.way(sections, GreatWay.Style.from_data(TypedRead.dict(built.data, "helix_style")))
	_shaft(built, sections)


static func _shaft(built: Built, sections: Array[GreatWay.Section]) -> void:
	var shaft := TypedRead.dict(built.data, "shaft")
	var radius := TypedRead.num(shaft, "radius", 10.0)
	var rough := TypedRead.num(shaft, "rough", 0.25)
	var beyond := TypedRead.num(shaft, "beyond", 30.0)
	var low := sections[0].centre.y - beyond
	var high := sections[sections.size() - 1].centre.y + beyond
	GreatWay.shaft(built.stone, Vector3.ZERO, radius, low, high, rough, TypedRead.num(shaft, "fade", 24.0))
	var cracks := TypedRead.int_of(built.data, "cracks")
	for i: int in cracks:
		var section := sections[floori(fposmod(sin(i * 31.7) * 917.3, 1.0) * sections.size())]
		var angle := atan2(-section.centre.z, section.centre.x) + i * 0.013
		var tall := 0.8 + 3.7 * fposmod(sin(i * 7.9) * 331.1, 1.0)
		var foot := section.centre.y - 1.5 + 4.0 * fposmod(sin(i * 3.3) * 129.7, 1.0)
		GreatWay.crack(built.stone, Vector3.ZERO, radius, angle, foot, tall, 0.012 + 0.038 * fposmod(sin(i * 5.1) * 71.3, 1.0))
	_dado(built, sections, radius - 0.015, TypedRead.num(shaft, "dado", 0.0), low, high, TypedRead.num(shaft, "fade", 24.0))


static func _dado(built: Built, sections: Array[GreatWay.Section], radius: float, height: float, low: float, high: float, fade: float) -> void:
	if height <= 0.0:
		return
	for i: int in sections.size() - 1:
		if fposmod(sin(float(i / 9) * 23.7) * 611.9, 1.0) < 0.4:
			continue
		var corners: Array[Vector3] = []
		for section: GreatWay.Section in [sections[i], sections[i + 1]]:
			var spot := Vector3(section.centre.x, 0.0, section.centre.z).normalized() * radius + Vector3.UP * section.centre.y
			corners.append(spot + Vector3.DOWN * 0.3)
			corners.append(spot + Vector3.UP * height)
		var y := sections[i].centre.y
		var tone := 0.85 * minf(smoothstep(0.0, fade, y - low), smoothstep(0.0, fade, high - y))
		built.dressed.quad(corners[0], corners[1], corners[3], corners[2], -Vector3(corners[0].x, 0.0, corners[0].z), tone)
		var back0 := Vector3(corners[1].x, 0.0, corners[1].z).normalized() * (radius + 0.4)
		var back1 := Vector3(corners[3].x, 0.0, corners[3].z).normalized() * (radius + 0.4)
		built.dressed.quad(corners[1], Vector3(back0.x, corners[1].y, back0.z), Vector3(back1.x, corners[3].y, back1.z), corners[3],
			Vector3.UP, tone)
