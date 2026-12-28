extends RefCounted

const GreatWay = preload("res://src/runtime/rooms/great_way.gd")
const DwarvenHall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const FOLDER := "res://tools/great_way_stage"


class Built extends RefCounted:
	var root := Node3D.new()
	var data: Dictionary
	var ways: Dictionary[String, GreatWay.Way] = {}
	var stone := GreatWay.Sheet.new()
	var paving := GreatWay.Sheet.new()
	var dressed := GreatWay.Sheet.new()
	var props := SurfaceTool.new()
	var prop_count := 0
	var own_count := 0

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
		var total := stone.count() + paving.count() + dressed.count() + prop_count + own_count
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


static func build(data: Dictionary, versions: Dictionary) -> Built:
	var built := Built.new()
	built.data = data
	for entry: Variant in TypedRead.arr(data, "roads"):
		_road(built, TypedRead.dict_of(entry), versions)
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
	for way: GreatWay.Way in built.ways.values():
		for mesh: ArrayMesh in way.meshes():
			built.add_instance(mesh)
		if way.style.stepped and way.style.trim == "grand":
			_cut_steps(built, way)
	var look := built.look()
	var dressing := GreatWay.Style.from_data(TypedRead.dict(data, "dressed"))
	if built.stone.count() > 0:
		built.add_instance(built.stone.mesh(look.wall_material()))
	if built.paving.count() > 0:
		built.add_instance(built.paving.mesh(dressing.floor_material()))
	if built.dressed.count() > 0:
		built.add_instance(built.dressed.mesh(dressing.wall_material()))
	if built.prop_count > 0:
		built.add_instance(GpuReadback.made(built.props), look.wall_material())
	return built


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


static func _road(built: Built, road: Dictionary, versions: Dictionary) -> void:
	var name := TypedRead.text(road, "name")
	var look := TypedRead.dict(road, "style").duplicate()
	var choices := TypedRead.dict(road, "versions")
	if not choices.is_empty():
		look.merge(TypedRead.dict(choices, TypedRead.text(versions, name, TypedRead.text_of(choices.keys()[0]))), true)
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
	GreatWay.arch_head(built.stone, section, built.way_of(TypedRead.arr(portal, "facing")), TypedRead.num(portal, "band", 0.6), section.centre.y)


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
	var lit := TypedRead.flag(built.data, "lamps_lit")
	for entry: Variant in TypedRead.arr(built.data, "lamps"):
		var lamp := TypedRead.dict_of(entry)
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
		_bracket(built, at, face, lit, lamp.hash() % 7 == 0)


static func _bracket(built: Built, at: Vector3, face: Vector3, lit: bool, lights: bool) -> void:
	var flat := Vector3(absf(face.x), 0.0, absf(face.z))
	var thin := Vector3(0.09, 0.0, 0.09) + flat * 0.46
	_block(built, at + face * 0.27, Vector3(thin.x, 0.09, thin.z), 0.55)
	_block(built, at + face * 0.55 + Vector3.DOWN * 0.025, Vector3(0.34, 0.55, 0.34), 0.42)
	_block(built, at + face * 0.55 + Vector3.UP * 0.305, Vector3(0.52, 0.11, 0.52), 0.62)
	if not lit:
		return
	var glow := MaterialLibrary.standard(Color(1.0, 0.66, 0.3), 1.0, MaterialLibrary.UNSHADED)
	var box := BoxMesh.new()
	box.size = Vector3(0.36, 0.3, 0.36)
	var instance := MeshInstance3D.new()
	instance.mesh = box
	instance.material_override = glow
	instance.position = at + face * 0.55
	built.root.add_child(instance)
	if lights:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.7, 0.4)
		light.omni_range = 8.0
		light.light_energy = 0.8
		light.position = at + face * 0.9
		built.root.add_child(light)


static func _cut_steps(built: Built, way: GreatWay.Way) -> void:
	var part := KitStair.step_of("dwarven")
	if part == null:
		return
	var treads := SurfaceTool.new()
	treads.begin(Mesh.PRIMITIVE_TRIANGLES)
	var laid := 0
	for flight: GreatWay.Flight in way.flights:
		if flight.high <= flight.low:
			continue
		var rise := (flight.high - flight.low) / flight.count
		for i: int in flight.count:
			var middle := way.at(flight.from + flight.going * (i + 0.5))
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			KitStair.lay_steps(tool, part, true, rise, Vector2(2.0 * middle.hw + 0.2, flight.going))
			var made := GpuReadback.made(tool)
			if made.get_surface_count() == 0:
				continue
			var ahead := middle.ahead()
			var foot := Vector3(middle.centre.x, flight.low + rise * i + 0.012, middle.centre.z) - ahead * 0.03
			GpuReadback.append(treads, made, 0, Transform3D(Basis(Vector3.UP, atan2(ahead.x, ahead.z)), foot))
			laid += GreatWay.Way.triangles_of(made)
	if laid > 0:
		built.own_count += laid
		built.add_instance(GpuReadback.made(treads), way.style.floor_material())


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
