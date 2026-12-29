extends RefCounted

const GreatWay = preload("res://src/runtime/rooms/great_way.gd")
const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const NEWEL := "res://assets/house_parts/dwarven/stair-newel.glb"
const FOLDER := "res://tools/great_way_stage"
const THICK := 0.6
const LOW := 1.2
const ROAD_HIGH := 2.4
const HALL_HIGH := 4.4
const DEEP := 1.6
const CUT := 0.2
const CAP := 1.05
const ARMS: Array[String] = ["Arm", "ForeArm", "Hand"]
const FOREGROUND := 0.6
const BORDER_HALF := 0.03
const BORDER: Array[Vector2] = [Vector2(0.0, -1.0), Vector2(0.18, -1.0), Vector2(0.18, 0.0), Vector2(0.34, 0.0), Vector2(0.34, 1.0),
	Vector2(0.66, 1.0), Vector2(0.66, 0.0), Vector2(0.82, 0.0), Vector2(0.82, -1.0), Vector2(1.0, -1.0)]
const LEAST_STUB := 0.3
const WHOLE_OVER := 0.2
const ON_WALL := 3.5
const COPING := 0.16
const COPING_OUT := 0.07
const FACING := 0.06
const STONE_ROWS: Array[Vector4] = [Vector4(0.0, 0.0, 1.9, 0.0), Vector4(1.93, 0.45, 2.6, 0.1), Vector4(4.56, 1.1, 3.4, 0.2)]
const STONE_LONG := 7.5
const STONE_TONES: Array[float] = [0.3, 0.17, 0.08]
const BAY_SIGHT := 4.0
const BAY_SILL := 0.25
const BAY_JAMB := 0.45
const STONE_GAP := 0.03
const STONE_REACH := 32.0
const WARM := Color(1.0, 0.86, 0.7)
const FLAG_LIFT := 0.008
const MARK_LIFT := 0.014
const SOCKET := Color(0.1, 0.1, 0.11)
const DAUB := Color(0.34, 0.07, 0.05)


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
	var carved := GreatWay.Sheet.new()
	var solids: Array[PackedVector3Array] = []
	var figure: Figure = null
	var eye := Vector3.INF
	var stand := Vector3.ZERO

	func _init() -> void:
		props.begin(Mesh.PRIMITIVE_TRIANGLES)
		carved.gain = GreatWay.BRIGHT_GAIN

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
		var total := stone.count() + paving.count() + dressed.count() + arches.count() + carved.count() + prop_count + own_count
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

	func hold(points: PackedVector3Array) -> void:
		var box := AABB(points[0], Vector3.ZERO)
		for point: Vector3 in points:
			box = box.expand(point)
		var held := PackedVector3Array()
		for level: float in [box.position.y, box.end.y]:
			for corner: Vector2 in [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]:
				held.append(Vector3(box.position.x + box.size.x * corner.x, level, box.position.z + box.size.z * corner.y))
		solids.append(held)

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
	_dress(built, built, INF)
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
	if built.carved.count() > 0:
		built.add_instance(built.carved.mesh(look.bright_material()))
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
		colour: Color = Color.WHITE, cap: float = CUT) -> void:
	GreatWay.solid(sheet, foot, top, tone, cap if colour == Color.WHITE else 1.0, colour)
	var held := foot.duplicate()
	held.append_array(top)
	cut.solids.append(held)


static func _upright(cut: Built, sheet: GreatWay.Sheet, foot: PackedVector3Array, low: float, high: float, tone: float,
		colour: Color = Color.WHITE, cap: float = CUT) -> void:
	var base := PackedVector3Array()
	var top := PackedVector3Array()
	for spot: Vector3 in foot:
		base.append(Vector3(spot.x, low, spot.z))
		top.append(Vector3(spot.x, high, spot.z))
	_add_solid(cut, sheet, base, top, tone, colour, cap)


static func stop_road(data: Dictionary, room: int) -> String:
	for entry: Variant in TypedRead.arr(data, "stops"):
		var stop := TypedRead.dict_of(entry)
		if TypedRead.int_of(stop, "room") == room:
			return TypedRead.text(stop, "road")
	return ""


static func cutaway(built: Built, stand_road: String, stand: Vector3, eye: Vector3) -> Built:
	var cut := Built.new()
	cut.data = built.data
	cut.figure = built.figure
	cut.eye = eye
	cut.stand = stand
	var plane := stand.y + TypedRead.num(built.data, "cut")
	for entry: Variant in TypedRead.arr(built.data, "roads"):
		_cut_road(cut, built, TypedRead.dict_of(entry), INF if TypedRead.text(TypedRead.dict_of(entry), "name") == stand_road else plane + 0.3, eye, stand)
	if plane > 0.0:
		var hall_top := minf(plane, HALL_HIGH)
		for entry: Variant in TypedRead.arr(built.data, "walls"):
			_cut_wall(cut, built, TypedRead.dict_of(entry), hall_top, eye)
		for entry: Variant in TypedRead.arr(built.data, "portals"):
			_cut_portal(cut, built, TypedRead.dict_of(entry), hall_top, eye)
		_floors(cut)
		_cut_blocks(cut, hall_top, eye)
	_cut_lamps(cut, built, minf(plane, HALL_HIGH), eye)
	_dress(cut, built, plane + WHOLE_OVER)
	_finish(cut)
	return cut


static func _cut_road(cut: Built, built: Built, road: Dictionary, limit: float, eye: Vector3, stand: Vector3) -> void:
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
	if whole.style.floored or limit == INF:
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
	var marks := whole.along.duplicate()
	if whole.style.fissure.y > 0.0:
		marks.append(whole.wall_crack().x)
		marks.append(whole.wall_crack().y)
		marks.sort()
	for s: float in marks:
		if s > wall_from + 1e-3 and s < wall_to - 1e-3:
			stations.append(s)
	stations.append(wall_to)
	for hand: float in [-1.0, 1.0]:
		if (0 if hand < 0.0 else 4) in whole.style.skip_edges:
			continue
		for i: int in stations.size() - 1:
			if whole.style.fissure.y > 0.0 and stations[i] >= whole.wall_crack().x - 1e-3 and stations[i + 1] <= whole.wall_crack().y + 1e-3:
				continue
			if stations[i + 1] - stations[i] < 1e-3:
				_cut_jamb(cut, whole, stations[i], hand, eye)
			else:
				_cut_side(cut, whole, stations[i], stations[i + 1], hand, eye)
	if whole.style.floored and limit == INF:
		_cut_stonework(cut, built, name, Vector2(wall_from, wall_to), eye, stand)
	if whole.style.bay.y > 0.0:
		for hand: float in [-1.0, 1.0]:
			for ends: Vector2 in [Vector2(whole.style.bay.x - BAY_JAMB, whole.style.bay.x), Vector2(whole.style.bay.y, wall_to)]:
				var inner := whole.at(ends.x).hw
				_length(cut, whole, ends, hand, Vector2(0.0, whole.style.bay.z + THICK - inner), Vector2(-DEEP, BAY_SILL if _before_bay(whole, ends.y, eye) else ROAD_HIGH), 0.9)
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
		var spot := section.centre + section.side * hand * ((way.style.bay.z if way.in_bay((a + b) * 0.5) else section.hw) + corner.y)
		foot.append(Vector3(spot.x, way.floor_at(s) - DEEP, spot.z))
		top.append(Vector3(spot.x, way.floor_at(s) + high, spot.z))
	_add_solid(cut, cut.stone, foot, top, 0.9 * way.shade_at((a + b) * 0.5))


static func _chance(at: Vector3, salt: float) -> float:
	return fposmod(sin(at.x * 12.9898 + at.z * 78.233 + at.y * 37.719 + salt) * 43758.5453, 1.0)


static func _cut_stonework(cut: Built, built: Built, name: String, span: Vector2, eye: Vector3, stand: Vector3) -> void:
	var way := built.ways[name]
	for hand: float in [-1.0, 1.0]:
		for row: int in STONE_ROWS.size():
			var look := STONE_ROWS[row]
			var s := span.x - STONE_LONG * fposmod(row * 0.4, 1.0)
			while s < span.y:
				var jamb := way.style.bay.x - BAY_JAMB
				var next := jamb if s < jamb - 1e-3 and s + STONE_LONG > jamb else s + STONE_LONG
				var a := maxf(span.x, s)
				var b := minf(span.y, next) - STONE_GAP
				s = next
				if b - a < 0.4:
					continue
				var middle := way.at((a + b) * 0.5)
				var chance := _chance(middle.centre.snappedf(0.01), row * 3.0 + hand)
				var fallen := chance < look.w
				if fallen and row == STONE_ROWS.size() - 1 or Vector2(middle.centre.x - stand.x, middle.centre.z - stand.z).length() > STONE_REACH:
					continue
				var bays := a > jamb - 1e-3 and a < way.style.bay.y
				var level := way.floor_at((a + b) * 0.5)
				var top := level + _side_high(way, (a + b) * 0.5, hand, eye) - 0.1 - look.y - look.y * 0.5 * chance - (0.5 if fallen else 0.0)
				if _before_bay(way, b, eye) and a < way.style.bay.x:
					top = minf(top, level + BAY_SILL)
				var foot := PackedVector3Array()
				for corner: Vector2 in [Vector2(a, look.x), Vector2(b, look.x), Vector2(b, look.x + look.z), Vector2(a, look.x + look.z)]:
					var section := way.at(corner.x)
					foot.append(section.centre + section.side * hand * (maxf(section.hw, way.style.bay.z if bays else 0.0) + THICK + corner.y))
				if not _clear(built, foot, level - DEEP, top):
					continue
				var tone := STONE_TONES[row] * (0.75 + 0.5 * chance)
				_level(cut, foot, level - DEEP, top, tone, WARM, tone * 0.7)


static func _before_bay(way: GreatWay.Way, s: float, eye: Vector3) -> bool:
	if way.style.bay.y <= 0.0 or s < way.style.bay.x - BAY_SIGHT or s > way.style.bay.x + 1e-3:
		return false
	var section := way.at(s)
	return (eye - section.centre).dot(section.ahead()) < 0.0


static func _level(built: Built, spots: PackedVector3Array, low: float, high: float, tone: float, colour: Color = Color.WHITE,
		cap: float = -1.0) -> void:
	var foot := PackedVector3Array()
	var top := PackedVector3Array()
	for spot: Vector3 in spots:
		foot.append(Vector3(spot.x, low, spot.z))
		top.append(Vector3(spot.x, high, spot.z))
	_carve(built, foot, top, tone, colour, cap)


static func _clear(built: Built, foot: PackedVector3Array, low: float, high: float) -> bool:
	for way: GreatWay.Way in built.ways.values():
		for i: int in range(0, way.line.size(), 5):
			var here := way.line[i]
			if high < here.y - 0.1 or low > here.y + 4.0:
				continue
			var section := way.at(way.line_along[i])
			for spot: Vector3 in foot:
				var off := spot - here
				if absf(off.dot(section.ahead())) < 0.3 and absf(off.dot(section.side.normalized())) < section.hw + 0.5:
					return false
	return true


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
		var inward := -section.side.normalized() * hand
		var frame := Transform3D(Basis(Vector3.UP.cross(inward), Vector3.UP, inward), section.centre + section.side * hand * section.hw)
		frame.origin.y = way.floor_at(s)
		for part: Array in [[0.0, 0.31, -0.3, 0.42, 1.5, 0.62, 1.5, 0.62, 0.95], [0.0, 0.28, 0.42, 0.6, 1.36, 0.56, 1.24, 0.5, 1.3]]:
			_part(cut, frame, part, way.shade_at(s))
		_fret(cut, frame * Vector3(0.0, high - 0.75, 0.46), inward, Vector2(0.17, 0.42))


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
	var cap := CAP
	if top > high + WHOLE_OVER:
		top = high
		cap = CUT
		if top - low < LEAST_STUB:
			return
	var foot := PackedVector3Array()
	for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		foot.append(centre + Vector3(corner.x * size.x, 0.0, corner.y * size.z))
	_upright(cut, sheet, foot, low, top, tone, colour, cap)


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
		if built.data.has("flags"):
			_flags(built, rect, worn, TypedRead.dict(built.data, "flags"))
			continue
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


static func _lines(from: float, to: float, start: float, size: float, part: float) -> PackedFloat32Array:
	var found := PackedFloat32Array([from])
	var k := floori((from - start) / size * part) + 1
	while start + k * size / part < to - 1e-3:
		if start + k * size / part > from + 1e-3:
			found.append(start + k * size / part)
		k += 1
	found.append(to)
	return found


static func _hall_spot(worn: Dictionary, x: float, n: float, level: float) -> Vector3:
	return Vector3(x, level - TypedRead.num(worn, "depth") * _worn(worn, x, n), -n)


static func _flags(built: Built, rect: Array[float], worn: Dictionary, flags: Dictionary) -> void:
	var size := Vector2(TypedRead.num(flags, "wide"), TypedRead.num(flags, "long"))
	var start := Vector2(TypedRead.num(flags, "x"), TypedRead.num(flags, "n"))
	var joint := TypedRead.num(flags, "joint") * 0.5
	var dark := TypedRead.num(flags, "tone")
	var xs := _lines(rect[0], rect[1], start.x, size.x, 3.0)
	for i: int in xs.size() - 1:
		var row := floori(((xs[i] + xs[i + 1]) * 0.5 - start.x) / size.x)
		var shift := start.y - size.y * fposmod(row * 0.382, 1.0)
		if absf(xs[i] - start.x - roundf((xs[i] - start.x) / size.x) * size.x) < 1e-3:
			for n: float in _lines(rect[2], rect[3], shift, size.y, 6.0):
				if n < rect[3] - 1e-3:
					_floor_strip(built, worn, Rect2(xs[i] - joint, n, joint * 2.0, minf(size.y / 6.0, rect[3] - n)), rect[4], FLAG_LIFT, dark)
		var ns := _lines(rect[2], rect[3], shift, size.y, 6.0)
		for j: int in ns.size() - 1:
			var stone := floori(((ns[j] + ns[j + 1]) * 0.5 - shift) / size.y)
			var tone := 0.72 + 0.16 * _chance(Vector3(row, 0.0, stone), 1.7)
			var spots: Array[Vector3] = []
			var tones: Array[float] = []
			for seat: Vector2 in [Vector2(xs[i], ns[j]), Vector2(xs[i + 1], ns[j]), Vector2(xs[i + 1], ns[j + 1]), Vector2(xs[i], ns[j + 1])]:
				spots.append(_hall_spot(worn, seat.x, seat.y, rect[4]))
				tones.append(tone * (1.0 + 0.3 * _worn(worn, seat.x, seat.y)))
			built.carved.triangle(spots[0], spots[1], spots[2], Vector3.UP, Vector3(tones[0], tones[1], tones[2]))
			built.carved.triangle(spots[0], spots[2], spots[3], Vector3.UP, Vector3(tones[0], tones[2], tones[3]))
			if absf(ns[j] - shift - roundf((ns[j] - shift) / size.y) * size.y) < 1e-3:
				_floor_strip(built, worn, Rect2(xs[i], ns[j] - joint, xs[i + 1] - xs[i], joint * 2.0), rect[4], FLAG_LIFT, dark)


static func _border(built: Built, border: Dictionary) -> void:
	var worn := TypedRead.dict(built.data, "worn")
	var from := built.point(TypedRead.arr(border, "from"))
	var to := built.point(TypedRead.arr(border, "to"))
	var half := TypedRead.num(border, "half")
	var ahead := (to - from).normalized()
	var aside := ahead.cross(Vector3.UP) * half
	var parts := roundi(from.distance_to(to) / TypedRead.num(border, "long"))
	var going := (to - from) / parts
	var lift := Vector3.UP * (FLAG_LIFT + 0.004)
	for i: int in parts:
		var middle := from + going * (i + 0.5)
		if _chance(middle.snappedf(0.01), 4.1) < TypedRead.num(border, "lost"):
			continue
		for j: int in BORDER.size() - 1:
			var a := from + going * (i + BORDER[j].x) + aside * BORDER[j].y
			var b := from + going * (i + BORDER[j + 1].x) + aside * BORDER[j + 1].y
			var fade := _worn(worn, (a.x + b.x) * 0.5, -(a.z + b.z) * 0.5)
			if fade > 0.4:
				continue
			var run := (b - a).normalized() * BORDER_HALF
			var wide := run.cross(Vector3.UP)
			var spots: Array[Vector3] = []
			for spot: Vector3 in [a - run - wide, a - run + wide, b + run + wide, b + run - wide]:
				spots.append(_hall_spot(worn, spot.x, -spot.z, from.y) + lift)
			built.carved.quad(spots[0], spots[1], spots[2], spots[3], Vector3.UP, 0.36 + 0.8 * fade)


static func _sign(built: Built, from: Built, sign_: Dictionary, plane: float) -> void:
	var way := from.ways[TypedRead.text(sign_, "road")]
	var s := TypedRead.num(sign_, "along")
	var hand := TypedRead.num(sign_, "hand")
	var size := TypedRead.num(sign_, "size")
	var section := way.at(s)
	var at := section.centre + section.side * hand * section.hw
	at.y = way.floor_at(s) + TypedRead.num(sign_, "up")
	if at.y + size * 1.3 > plane:
		return
	var face := -section.side.normalized() * hand
	var pose := Transform3D(Basis(Vector3.UP.cross(face), Vector3.UP, face), at)
	built.carved.incise(pose, PackedVector2Array([Vector2(0.0, -size * 0.3), Vector2(0.0, size * 0.3)]), size, 0.3)
	pose.origin += face * 0.008
	for entry: Variant in TypedRead.arr(TypedRead.dict(built.data, "signs"), TypedRead.text(sign_, "sign")):
		var path := PackedVector2Array()
		for spot: Variant in TypedRead.arr_of(entry):
			var corner := TypedRead.arr_of(spot)
			path.append(Vector2(TypedRead.num_of(corner[0]), TypedRead.num_of(corner[1])) * size)
		built.carved.incise(pose, path, size * 0.06, 1.4)


static func _floor_strip(built: Built, worn: Dictionary, area: Rect2, level: float, lift: float, tone: float, colour: Color = Color.WHITE) -> void:
	var up := Vector3.UP * lift
	built.carved.quad(_hall_spot(worn, area.position.x, area.position.y, level) + up, _hall_spot(worn, area.end.x, area.position.y, level) + up,
		_hall_spot(worn, area.end.x, area.end.y, level) + up, _hall_spot(worn, area.position.x, area.end.y, level) + up, Vector3.UP, tone, colour)


static func _dress(built: Built, from: Built, plane: float) -> void:
	for entry: Variant in TypedRead.arr(from.data, "cheeks"):
		_cheek(built, from, TypedRead.dict_of(entry), plane)
	for entry: Variant in TypedRead.arr(from.data, "flights"):
		_flight(built, from, TypedRead.dict_of(entry), plane)
	for entry: Variant in TypedRead.arr(from.data, "soffits"):
		_soffit(built, from, TypedRead.dict_of(entry), plane)
	for entry: Variant in TypedRead.arr(from.data, "guardians"):
		_guardian(built, TypedRead.dict_of(entry), plane)
	if plane > 0.0:
		for entry: Variant in TypedRead.arr(from.data, "borders"):
			_border(built, TypedRead.dict_of(entry))
	for entry: Variant in TypedRead.arr(from.data, "piers"):
		_pier(built, TypedRead.dict_of(entry), plane)
	for entry: Variant in TypedRead.arr(from.data, "newels"):
		var newel := TypedRead.dict_of(entry)
		var foot := from.point(TypedRead.arr(newel, "at"))
		if foot.y + 1.5 < plane:
			_newel(built, foot)
			_lantern(built, foot + Vector3.UP * 1.16, TypedRead.num(newel, "lantern"))
	for entry: Variant in TypedRead.arr(from.data, "rubble"):
		_rubble(built, from, TypedRead.dict_of(entry), plane)
	for entry: Variant in TypedRead.arr(from.data, "rents"):
		_rent(built, TypedRead.arr_of(entry), plane)
	for entry: Variant in TypedRead.arr(from.data, "carvings"):
		_sign(built, from, TypedRead.dict_of(entry), plane)
	for entry: Variant in TypedRead.arr(from.data, "marks"):
		_mark(built, TypedRead.dict_of(entry), plane)


static func _carve(built: Built, foot: PackedVector3Array, top: PackedVector3Array, tone: float, colour: Color = Color.WHITE,
		cap: float = -1.0) -> void:
	GreatWay.solid(built.carved, foot, top, tone, tone * 1.15 if cap < 0.0 else cap, colour)
	var held := foot.duplicate()
	held.append_array(top)
	built.solids.append(held)


static func _part(built: Built, frame: Transform3D, entry: Array, shade: float = 1.0) -> void:
	var corners := _corners(frame, entry)
	_carve(built, corners.slice(0, 4), corners.slice(4), TypedRead.num_of(entry[8]) * shade)


static func _corners(frame: Transform3D, entry: Array) -> PackedVector3Array:
	var v: Array[float] = []
	v.assign(entry)
	var shift := Vector3(v[9], 0.0, v[10]) if v.size() > 10 else Vector3.ZERO
	var foot := PackedVector3Array()
	var top := PackedVector3Array()
	for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		foot.append(frame * Vector3(v[0] + corner.x * v[4], v[2], v[1] + corner.y * v[5]))
		top.append(frame * (Vector3(v[0] + corner.x * v[6], v[3], v[1] + corner.y * v[7]) + shift))
	foot.append_array(top)
	return foot


static func _fret(built: Built, at: Vector3, face: Vector3, size: Vector2, tone: float = 0.3) -> void:
	built.carved.fret(Transform3D(Basis(Vector3.UP.cross(face), Vector3.UP, face), at), size, tone)


static func _faced(built: Built, entry: Dictionary) -> Transform3D:
	var face := built.way_of(TypedRead.arr(entry, "face")).normalized()
	return Transform3D(Basis(Vector3.UP.cross(face), Vector3.UP, face), built.point(TypedRead.arr(entry, "at")))


static func _lying(built: Built, lie: Dictionary) -> Basis:
	var along := built.way_of(TypedRead.arr(lie, "along")).normalized()
	var flat := Basis(along.cross(Vector3.UP), along, Vector3.UP)
	return Basis(flat.x, deg_to_rad(TypedRead.num(lie, "pitch", 0.0))) * Basis(along, deg_to_rad(TypedRead.num(lie, "roll", 0.0))) * flat


static func _guardian(built: Built, guardian: Dictionary, plane: float) -> void:
	var seat := _faced(built, guardian)
	if seat.origin.y > plane:
		return
	if built.figure == null:
		built.figure = Figure.new(TypedRead.dict(built.data, "statue"))
	var models := TypedRead.dict(built.data, "models")
	var high := TypedRead.num(guardian, "high")
	var near := built.eye.is_finite() and _flat(built.eye, seat.origin) < _flat(built.eye, built.stand) * FOREGROUND
	for part: Variant in TypedRead.arr(models, "plinth"):
		_part(built, seat, TypedRead.arr_of(part))
	_fret(built, seat * Vector3(0.0, 0.31, 1.43), seat.basis.z, Vector2(0.9, 0.2))
	seat.origin.y += TypedRead.num(guardian, "plinth")
	var grown := Transform3D(seat.basis.scaled(Vector3.ONE * high), seat.origin)
	for entry: Variant in TypedRead.arr(guardian, "pieces"):
		var piece := TypedRead.dict_of(entry)
		if not piece.has("lie"):
			var within: Array[Plane] = []
			if near:
				within.append(Plane(Vector3.UP, (LOW - seat.origin.y) / high))
			built.figure.joined(TypedRead.arr(piece, "parts"), within).draw(built, grown, TypedRead.num(guardian, "tone", 1.0))
			continue
		var held := built.figure.joined(TypedRead.arr(piece, "parts"), [])
		var lie := TypedRead.dict(piece, "lie")
		var pose := Transform3D(_lying(built, lie).scaled(Vector3.ONE * high), Vector3.ZERO)
		var box := held.bounds(pose)
		var centre := box.get_center()
		pose.origin = built.point(TypedRead.arr(lie, "at")) - Vector3(centre.x, box.position.y + TypedRead.num(lie, "sink", 0.06), centre.z)
		held.draw(built, pose, TypedRead.num(guardian, "tone", 1.0))
	if guardian.has("tool") and not near:
		var tool := TypedRead.dict(guardian, "tool")
		var pose := grown * Transform3D(Basis(Vector3.UP, deg_to_rad(TypedRead.num(tool, "turn"))), Vector3(TypedRead.num(tool, "x"), 0.0, TypedRead.num(tool, "z")))
		if tool.has("lie"):
			var lie := TypedRead.dict(tool, "lie")
			pose = Transform3D(_lying(built, lie).scaled(Vector3.ONE * high), built.point(TypedRead.arr(lie, "at")))
		var whole := PackedVector3Array()
		for part: Variant in TypedRead.arr(models, TypedRead.text(tool, "model")):
			var entry := TypedRead.arr_of(part)
			var corners := _corners(pose, entry)
			var tone := TypedRead.num_of(entry[8])
			GreatWay.solid(built.carved, corners.slice(0, 4), corners.slice(4), tone, tone)
			whole.append_array(corners)
		built.hold(whole)


static func _flat(from: Vector3, to: Vector3) -> float:
	return Vector2(to.x - from.x, to.z - from.z).length()


static func _drum(built: Built, foot: Vector3, radii: Vector2, heights: Vector2, tone: float) -> void:
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	for i: int in 8:
		var spoke := Vector3(cos(TAU * (i + 0.5) / 8.0), 0.0, sin(TAU * (i + 0.5) / 8.0))
		low.append(foot + spoke * radii.x + Vector3.UP * heights.x)
		high.append(foot + spoke * radii.y + Vector3.UP * heights.y)
	var crown := foot + Vector3.UP * heights.y
	for i: int in 8:
		var j := (i + 1) % 8
		built.carved.quad(low[i], low[j], high[j], high[i], (low[i] + low[j]) * 0.5 - foot - Vector3.UP * heights.x, tone)
		built.carved.triangle(crown, high[i], high[j], Vector3.UP, Vector3.ONE * tone * 1.15)
	built.solids.append(PackedVector3Array([low[0], low[2], low[4], low[6], high[0], high[2], high[4], high[6]]))


static func _pier(built: Built, pier: Dictionary, plane: float) -> void:
	var foot := built.point(TypedRead.arr(pier, "at"))
	var height := TypedRead.num(pier, "height")
	var radius := TypedRead.num(pier, "radius")
	var broken := TypedRead.flag(pier, "broken")
	if foot.y + height > plane:
		return
	_drum(built, foot, Vector2(1.0, 0.98) * radius, Vector2(-0.1, 0.3), 0.85)
	_drum(built, foot, Vector2(0.92, 0.88) * radius, Vector2(0.3, 0.52), 1.3)
	_drum(built, foot, Vector2(0.84, 0.7) * radius, Vector2(0.52, 0.72), 0.95)
	var top := height if broken else height - 0.62
	_drum(built, foot, Vector2(0.6, 0.6) * radius, Vector2(0.72, top), 0.8)
	for i: int in 8:
		var spoke := Vector3(cos(TAU * (i + 0.5) / 8.0), 0.0, sin(TAU * (i + 0.5) / 8.0))
		var frame := Transform3D(Basis(Vector3.UP.cross(spoke), Vector3.UP, spoke), foot)
		var reach := top - (0.35 * _chance(foot, i) if broken else 0.0)
		_part(built, frame, [0.0, radius * 0.6, 0.7, reach, radius * 0.17, radius * 0.17, radius * 0.17, radius * 0.17, 1.2])
	if broken:
		for i: int in 3:
			var turn := TAU * (i + _chance(foot, i * 3.1)) / 3.0
			var side := foot + Vector3(cos(turn), 0.0, sin(turn)) * radius * 0.24
			_part(built, Transform3D(Basis(Vector3.UP, turn), side), [0.0, 0.0, top - 0.1, top + 0.12 + 0.3 * _chance(foot, i * 5.7),
				radius * 0.62, radius * 0.5, radius * 0.24, radius * 0.16, 1.7])
		return
	_drum(built, foot, Vector2(0.72, 0.72) * radius, Vector2(top - 0.5, top), 1.1)
	_drum(built, foot, Vector2(0.72, 0.9) * radius, Vector2(top, top + 0.26), 0.9)
	_drum(built, foot, Vector2(0.96, 0.96) * radius, Vector2(top + 0.26, height), 1.4)
	for face: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		_fret(built, foot + Vector3.UP * (top - 0.25) + face * radius * 0.72 * cos(PI / 8.0), face, Vector2(0.2, 0.2))
	if pier.has("lantern"):
		_lantern(built, foot + Vector3.UP * height, TypedRead.num(pier, "lantern"))


static func _newel(built: Built, foot: Vector3) -> void:
	var scene := (load(NEWEL) as PackedScene).instantiate()
	var instance := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var faces := GpuReadback.arrays(instance.mesh, 0)
	var points: PackedVector3Array = faces[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = faces[Mesh.ARRAY_NORMAL]
	var order := PackedInt32Array()
	if faces[Mesh.ARRAY_INDEX] != null:
		order = faces[Mesh.ARRAY_INDEX]
	if order.is_empty():
		for i: int in points.size():
			order.append(i)
	for i: int in range(0, order.size(), 3):
		built.carved.triangle(foot + points[order[i]], foot + points[order[i + 1]], foot + points[order[i + 2]],
			normals[order[i]] + normals[order[i + 1]] + normals[order[i + 2]], Vector3.ONE * 1.5)
	scene.free()


static func _lantern(built: Built, foot: Vector3, energy: float) -> void:
	_block(built, foot + Vector3.UP * 0.05, Vector3(0.4, 0.1, 0.4), 0.6)
	_block(built, foot + Vector3.UP * 0.47, Vector3(0.4, 0.1, 0.4), 1.0)
	_glow(built, foot + Vector3.UP * 0.26, 0.3)
	if energy > 0.0:
		_light(built, foot + Vector3.UP * 0.75, energy)


static func _cheek(built: Built, from: Built, cheek: Dictionary, plane: float) -> void:
	var way := from.ways[TypedRead.text(cheek, "road")]
	var hand := TypedRead.num(cheek, "hand")
	var start := TypedRead.num(cheek, "from")
	var finish := TypedRead.num(cheek, "to")
	var steps := TypedRead.int_of(cheek, "steps")
	var over := TypedRead.num(cheek, "over")
	var reach := Vector2(TypedRead.num(cheek, "in"), TypedRead.num(cheek, "out"))
	var relief := TypedRead.num(cheek, "relief", 0.0)
	var courses := TypedRead.num(cheek, "courses", 0.0)
	var broken := TypedRead.arr(cheek, "broken")
	var lanterns := TypedRead.dict(cheek, "lanterns")
	for i: int in steps:
		var s0 := lerpf(start, finish, float(i) / steps)
		var s1 := lerpf(start, finish, float(i + 1) / steps)
		var low := minf(way.floor_at(s0), way.floor_at(s1))
		var high := TypedRead.num(cheek, "level") if cheek.has("level") else way.floor_at(s1) + over
		if high > plane:
			continue
		var base := minf(low, way.style.apron_level) - 0.3 if s0 < way.style.apron else low - 0.3
		var middle := way.at((s0 + s1) * 0.5)
		var out := middle.side.normalized() * hand
		_length(built, way, Vector2(s0, s1), hand, reach, Vector2(base, high - COPING), TypedRead.num(cheek, "tone", 1.0))
		var chipped := false
		for entry: Variant in broken:
			chipped = chipped or roundi(TypedRead.num_of(entry)) == i
		if not chipped:
			_length(built, way, Vector2(s0, s1), hand, reach + Vector2(-COPING_OUT, COPING_OUT), Vector2(high - COPING, high), 1.2)
		var stand := middle.centre + middle.side * hand * middle.hw + out * (reach.x + reach.y) * 0.5
		stand.y = high
		if lanterns.has(str(i)):
			_lantern(built, stand, TypedRead.num(lanterns, str(i)))
		if is_zero_approx(relief):
			continue
		var bottom := way.style.apron_level if relief > 0.0 else low
		var face := reach.y if relief > 0.0 else reach.x
		var off := Vector2(face, face + FACING) if relief > 0.0 else Vector2(face - FACING, face)
		var y := bottom + courses
		while courses > 0.0 and y < high - COPING - 0.1:
			_length(built, way, Vector2(s0, s1), hand, off, Vector2(y - 0.045, y + 0.045), 1.35)
			y += courses
		if high - COPING - bottom > 0.6:
			var spot := middle.centre + middle.side * hand * middle.hw + out * (off.y if relief > 0.0 else off.x)
			_fret(built, Vector3(spot.x, high - COPING - 0.3, spot.z), out * relief, Vector2(0.42, 0.22))


static func _flight(built: Built, from: Built, flight: Dictionary, plane: float) -> void:
	var way := from.ways[TypedRead.text(flight, "road")]
	var start := TypedRead.num(flight, "from")
	var steps := TypedRead.int_of(flight, "steps")
	var going := (TypedRead.num(flight, "to") - start) / steps
	for i: int in steps:
		var span := Vector2(start + going * i, start + going * (i + 1))
		var top := way.floor_at(span.y) + 0.03
		if top > plane:
			return
		for hand: float in [-1.0, 1.0]:
			_length(built, way, span, hand, Vector2(TypedRead.num(flight, "in"), TypedRead.num(flight, "out")),
				Vector2(way.floor_at(span.x) - 0.2, top), 1.15, 0.6)


static func _soffit(built: Built, from: Built, soffit: Dictionary, plane: float) -> void:
	var way := from.ways[TypedRead.text(soffit, "road")]
	var deep := TypedRead.num(soffit, "deep")
	var tall := TypedRead.num(soffit, "tall")
	for tier: int in TypedRead.int_of(soffit, "tiers"):
		var span := Vector2(tier, tier + 1) * deep + Vector2.ONE * TypedRead.num(soffit, "from")
		var bottom := way.floor_at(span.x) + TypedRead.num(soffit, "clear")
		if bottom + tall > plane:
			continue
		var section := way.at(span.x)
		var wide := section.hw * 2.0 + THICK
		_length(built, way, span, -1.0, Vector2(-wide, THICK), Vector2(bottom, bottom + tall), 0.62, 0.12)
		for hand: float in [-1.0, 1.0]:
			_length(built, way, span, hand, Vector2(0.0, THICK), Vector2(way.floor_at(span.y) - 0.3, bottom), 0.5, 0.12)
			for order: int in 3:
				_length(built, way, span + Vector2(-0.1, 0.0), hand, Vector2(-0.5 * (order + 1), 0.0),
					Vector2(bottom - 0.4 * (3 - order), bottom - 0.4 * (2 - order)), 0.95 - 0.12 * order, 0.3)
		if tier > 0:
			continue
		var face := -section.ahead()
		var front := section.centre + face * 0.02
		for order: int in 3:
			var high := bottom + 0.12 + 0.42 * order
			for hand: float in [-1.0, 1.0]:
				_length(built, way, Vector2(span.x - 0.3 + 0.1 * order, span.x), hand, Vector2(-section.hw, -0.7 - 0.7 * order), Vector2(high, high + 0.3), 0.85, 0.5)
		front.y = bottom + tall - 0.32
		_fret(built, front, face, Vector2(0.9, 0.24))


static func _length(built: Built, way: GreatWay.Way, span: Vector2, hand: float, reach: Vector2, heights: Vector2, tone: float,
		cap: float = -1.0) -> void:
	var foot := PackedVector3Array()
	var top := PackedVector3Array()
	for corner: Vector2 in [Vector2(span.x, reach.x), Vector2(span.y, reach.x), Vector2(span.y, reach.y), Vector2(span.x, reach.y)]:
		var section := way.at(corner.x, corner.x < span.y)
		var spot := section.centre + section.side * hand * section.hw + section.side.normalized() * hand * corner.y
		foot.append(Vector3(spot.x, heights.x, spot.z))
		top.append(Vector3(spot.x, heights.y, spot.z))
	_carve(built, foot, top, tone, Color.WHITE, cap)


static func _rubble(built: Built, from: Built, heap: Dictionary, plane: float) -> void:
	var at := Vector3.ZERO
	if heap.has("road"):
		var way := from.ways[TypedRead.text(heap, "road")]
		var s := TypedRead.num(heap, "along")
		var section := way.at(s)
		at = section.point(section.hw * TypedRead.num(heap, "across"), 0.0)
		at.y = way.floor_at(s)
	else:
		at = built.point(TypedRead.arr(heap, "at"))
	if at.y + 1.0 > plane:
		return
	var spread := TypedRead.num(heap, "spread")
	var fall := built.way_of(TypedRead.arr(heap, "fall")) if heap.has("fall") else Vector3.ZERO
	var largest := TypedRead.num(heap, "size")
	for i: int in TypedRead.int_of(heap, "count"):
		var turn := TAU * _chance(at, i * 1.3)
		var far := sqrt(_chance(at, i * 2.7 + 0.4))
		var size := largest * lerpf(1.0, 0.16, far) * (0.6 + 0.6 * _chance(at, i * 3.9))
		var lean := Basis(Vector3(cos(turn), 0.0, sin(turn)), 0.4 * _chance(at, i * 5.3)) * Basis(Vector3.UP, turn * 2.0)
		var spot := at + Vector3(cos(turn), 0.0, sin(turn)) * far * spread + fall * far * far
		var deep := size * (0.6 + 0.4 * _chance(at, i * 7.1))
		var tall := size * (0.45 + 0.35 * _chance(at, i * 8.7))
		var foot := PackedVector3Array()
		var top := PackedVector3Array()
		for j: int in 4:
			var corner := Vector3((0.5 if j in [1, 2] else -0.5) * size, 0.0, (0.5 if j > 1 else -0.5) * deep)
			var chip := 0.75 + 0.45 * _chance(at, i * 4.3 + j)
			foot.append(spot + lean * (corner * chip + Vector3.DOWN * size * 0.12))
			top.append(spot + lean * (corner * chip * (0.45 + 0.4 * _chance(at, i * 6.1 + j)) + Vector3.UP * tall * (0.7 + 0.5 * _chance(at, i * 2.9 + j))))
		_carve(built, foot, top, 0.45 + 0.6 * _chance(at, i * 9.9))


static func _rent(built: Built, rent: Array, plane: float) -> void:
	if plane < 0.0:
		return
	var worn := TypedRead.dict(built.data, "worn")
	for i: int in rent.size() - 1:
		var from := built.way_of(TypedRead.arr_of(rent[i]))
		var to := built.way_of(TypedRead.arr_of(rent[i + 1]))
		var across := (to - from).normalized().cross(Vector3.UP)
		var wide := 0.02 + 0.05 * _chance(from, 2.0)
		var next := 0.02 + 0.05 * _chance(to, 2.0) if i < rent.size() - 2 else 0.005
		var spots: Array[Vector3] = []
		for spot: Vector3 in [from - across * wide, from + across * wide, to + across * next, to - across * next]:
			spots.append(_hall_spot(worn, spot.x, -spot.z, 0.0) + Vector3.UP * 0.026)
		built.carved.quad(spots[0], spots[1], spots[2], spots[3], Vector3.UP, 1.0, SOCKET)


static func _mark(built: Built, mark: Dictionary, plane: float) -> void:
	var at := built.point(TypedRead.arr(mark, "at"))
	if at.y > plane:
		return
	var up := Vector3.UP
	var face := built.way_of(TypedRead.arr(mark, "face"))
	if face.is_zero_approx():
		face = Vector3.UP
		up = Vector3.RIGHT
	var across := up.cross(face).normalized()
	var wide := TypedRead.num(mark, "wide")
	var tall := TypedRead.num(mark, "tall")
	var seat := at + face * MARK_LIFT
	var daub := TypedRead.text(mark, "kind") == "daub"
	var count := TypedRead.int_of(mark, "count")
	for i: int in count:
		var slant := (0.7 if i % 2 == 0 else -0.5) if daub else 0.18 * (1.0 + _chance(at, i * 2.3))
		var middle := seat + across * wide * ((i + 0.5) / count - 0.5 + 0.12 * (_chance(at, i) - 0.5)) + up * tall * 0.2 * (_chance(at, i + 0.5) - 0.5)
		var run := (up * tall * (0.6 + 0.4 * _chance(at, i * 1.7)) + across * wide * slant) * 0.5
		var edge := across * minf(0.09, wide / count * 0.32)
		var seen := face * 0.002 * i
		for side: float in [-1.0, 1.0]:
			var tone := 1.0 if daub else 0.08 if side < 0.0 else 0.55
			built.carved.triangle(middle - run + seen, middle + run + seen, middle + edge * side + run * 0.3 + seen, face, Vector3.ONE * tone,
				DAUB if daub else Color.WHITE)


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
	_light(built, pose.origin + pose.basis.z * 1.1, 0.9)


static func _light(built: Built, at: Vector3, energy: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.4)
	light.omni_range = 11.0
	light.light_energy = energy
	light.position = at
	built.root.add_child(light)


static func _glow(built: Built, at: Vector3, size: float) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(size, 0.3, size)
	var instance := MeshInstance3D.new()
	instance.mesh = box
	instance.material_override = MaterialLibrary.standard(Color(1.0, 0.66, 0.3), 1.0, MaterialLibrary.UNSHADED)
	instance.position = at
	built.root.add_child(instance)


static func _bracket(built: Built, at: Vector3, face: Vector3, lit: bool) -> void:
	var flat := Vector3(absf(face.x), 0.0, absf(face.z))
	var thin := Vector3(0.09, 0.0, 0.09) + flat * 0.46
	_block(built, at + face * 0.27, Vector3(thin.x, 0.09, thin.z), 0.55)
	_block(built, at + face * 0.55 + Vector3.DOWN * 0.025, Vector3(0.34, 0.55, 0.34), 0.8)
	_block(built, at + face * 0.55 + Vector3.UP * 0.305, Vector3(0.42, 0.11, 0.42), 1.0)
	if not lit:
		return
	_glow(built, at + face * 0.55, 0.36)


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


class Piece extends RefCounted:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var fresh := PackedByteArray()
	var material: Material

	func add(spots: PackedVector3Array, facings: PackedVector3Array, seats: PackedVector2Array, raw: int) -> void:
		for i: int in range(1, spots.size() - 1):
			for corner: int in [0, i, i + 1]:
				points.append(spots[corner])
				normals.append(facings[corner])
				uvs.append(seats[corner])
			fresh.append(raw)

	func kept(plane: Plane) -> Piece:
		var made := Piece.new()
		made.material = material
		var rim := PackedVector3Array()
		for i: int in fresh.size():
			var spots := PackedVector3Array()
			var facings := PackedVector3Array()
			var seats := PackedVector2Array()
			var crossed := PackedVector3Array()
			for corner: int in 3:
				var a := i * 3 + corner
				var b := i * 3 + (corner + 1) % 3
				var here := plane.distance_to(points[a])
				var next := plane.distance_to(points[b])
				if here <= 0.0:
					spots.append(points[a])
					facings.append(normals[a])
					seats.append(uvs[a])
				if (here <= 0.0) != (next <= 0.0):
					var share := here / (here - next)
					spots.append(points[a].lerp(points[b], share))
					facings.append(normals[a].lerp(normals[b], share).normalized())
					seats.append(uvs[a].lerp(uvs[b], share))
					crossed.append(spots[spots.size() - 1])
			if spots.size() > 2:
				made.add(spots, facings, seats, fresh[i])
			if crossed.size() == 2 and not crossed[0].is_equal_approx(crossed[1]):
				rim.append_array(crossed)
		made.cap(rim, plane.normal)
		return made

	func cap(rim: PackedVector3Array, normal: Vector3) -> void:
		var parent: Dictionary[Vector3i, Vector3i] = {}
		for i: int in range(0, rim.size(), 2):
			var a := root_of(parent, seat_of(rim[i]))
			var b := root_of(parent, seat_of(rim[i + 1]))
			parent[a] = b
		var loops: Dictionary[Vector3i, PackedVector3Array] = {}
		for i: int in range(0, rim.size(), 2):
			var key := root_of(parent, seat_of(rim[i]))
			var held: PackedVector3Array = loops.get(key, PackedVector3Array())
			held.append(rim[i])
			held.append(rim[i + 1])
			loops[key] = held
		for loop: PackedVector3Array in loops.values():
			var centre := Vector3.ZERO
			for spot: Vector3 in loop:
				centre += spot / loop.size()
			for i: int in range(0, loop.size(), 2):
				raw_face(loop[i], loop[i + 1], centre, normal)

	func raw_face(a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
		var spots := PackedVector3Array([a, b, c])
		if (c - a).cross(b - a).dot(normal) < 0.0:
			spots = PackedVector3Array([a, c, b])
		add(spots, PackedVector3Array([normal, normal, normal]), PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]), 1)

	static func seat_of(spot: Vector3) -> Vector3i:
		return Vector3i((spot * 4000.0).round())

	static func root_of(parent: Dictionary[Vector3i, Vector3i], seat: Vector3i) -> Vector3i:
		var found := seat
		while parent.has(found) and parent[found] != found:
			found = parent[found]
		parent[seat] = found
		return found

	func bounds(pose: Transform3D) -> AABB:
		var box := AABB(pose * points[0], Vector3.ZERO)
		for point: Vector3 in points:
			box = box.expand(pose * point)
		return box

	func draw(built: Built, pose: Transform3D, tone: float) -> void:
		if points.is_empty():
			return
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var turn := pose.basis.orthonormalized()
		var count := 0
		for i: int in fresh.size():
			var a := pose * points[i * 3]
			var b := pose * points[i * 3 + 1]
			var c := pose * points[i * 3 + 2]
			if fresh[i] == 1:
				var toward := (c - a).cross(b - a)
				built.carved.triangle(a, b, c, toward, Vector3.ONE * (1.0 + 0.3 * normals[i * 3].z))
				continue
			count += 1
			for corner: int in 3:
				tool.set_color(Color(tone, tone, tone))
				tool.set_uv(uvs[i * 3 + corner])
				tool.set_normal(turn * normals[i * 3 + corner])
				tool.add_vertex(pose * points[i * 3 + corner])
		if count > 0:
			built.add_instance(GpuReadback.made(tool), material)
			built.own_count += count
		built.hold(pose * points)


class Figure extends RefCounted:
	var whole := Piece.new()

	func _init(held: Dictionary) -> void:
		var model := BodyModel.load_scene(TypedRead.text(held, "model")).instantiate()
		var instance := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		var faces := GpuReadback.arrays(instance.mesh, 0)
		var points: PackedVector3Array = faces[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = faces[Mesh.ARRAY_NORMAL]
		var uvs: PackedVector2Array = faces[Mesh.ARRAY_TEX_UV]
		var order: PackedInt32Array = faces[Mesh.ARRAY_INDEX]
		for side: String in ["Left", "Right"]:
			var turned := _lowered(instance.skin, skeleton, faces, side, deg_to_rad(TypedRead.num(held, "arms_down")))
			for i: int in points.size():
				normals[i] = turned[i].basis * normals[i]
				points[i] = turned[i] * points[i]
		var low := INF
		var top := -INF
		for point: Vector3 in points:
			low = minf(low, point.y)
			top = maxf(top, point.y)
		for i: int in order.size():
			whole.points.append((points[order[i]] - Vector3.UP * low) / (top - low))
			whole.normals.append(normals[order[i]])
			whole.uvs.append(uvs[order[i]])
		whole.fresh.resize(floori(order.size() / 3.0))
		whole.material = Palette.shade(instance.mesh.surface_get_material(0) as StandardMaterial3D, Color.WHITE)
		model.free()

	static func _lowered(skin: Skin, skeleton: Skeleton3D, faces: Array, side: String, angle: float) -> Array[Transform3D]:
		var bones: PackedInt32Array = faces[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = faces[Mesh.ARRAY_WEIGHTS]
		var spots: PackedVector3Array = faces[Mesh.ARRAY_VERTEX]
		var per := floori(float(weights.size()) / spots.size())
		var chain := PackedInt32Array()
		var pivot := Vector3.ZERO
		for bind: int in skin.get_bind_count():
			var bone := String(skin.get_bind_name(bind))
			if bone.is_empty():
				bone = skeleton.get_bone_name(skin.get_bind_bone(bind))
			for part: String in ARMS:
				if bone == side + part:
					chain.append(bind)
					if part == "Arm":
						pivot = skin.get_bind_pose(bind).affine_inverse().origin
		var found: Array[Transform3D] = []
		for i: int in spots.size():
			var share := 0.0
			for k: int in per:
				if bones[i * per + k] in chain:
					share += weights[i * per + k]
			var bent := Basis(Vector3.BACK, angle * -signf(pivot.x) * share)
			found.append(Transform3D(bent, pivot - bent * pivot))
		return found

	func part(planes: Array[Plane]) -> Piece:
		var held := whole
		for plane: Plane in planes:
			held = held.kept(plane)
		return held

	static func planes_of(entries: Array) -> Array[Plane]:
		var found: Array[Plane] = []
		for entry: Variant in entries:
			var v: Array[float] = []
			v.assign(TypedRead.arr_of(entry))
			var normal := Vector3(v[0], v[1], v[2])
			found.append(Plane(normal.normalized(), v[3] / normal.length()))
		return found

	func joined(parts: Array, within: Array[Plane]) -> Piece:
		var made := Piece.new()
		made.material = whole.material
		for entry: Variant in parts:
			var planes := planes_of(TypedRead.arr_of(entry))
			planes.append_array(within)
			var held := part(planes)
			made.points.append_array(held.points)
			made.normals.append_array(held.normals)
			made.uvs.append_array(held.uvs)
			made.fresh.append_array(held.fresh)
		return made
