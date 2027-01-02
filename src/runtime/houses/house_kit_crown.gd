class_name HouseKitCrown
extends RefCounted

const PATH: String = "res://data/house_kit/bree_crowns.json"
const ROOM_CROWNS_PATH: String = "res://data/house_kit/beorn_crowns.json"
const SHACK_CROWNS_PATH: String = "res://data/house_kit/shack_crowns.json"
const ROOF_CROWNS_PATH: String = "res://data/house_kit/roof_crowns.json"
const FORNOST_PATH: String = "res://data/house_kit/fornost_crowns.json"
const STREETS_PATH := "res://data/house_kit/street_widths.json"
const RING_PATH := "res://data/house_kit/ring_houses.json"
const OUTER_PATH: String = "res://data/house_kit/outer_crowns.json"
const OUTER_FILES: Array[String] = [OUTER_PATH, "res://data/house_kit/outer/forts.json", "res://data/house_kit/outer/homes.json",
	"res://data/house_kit/outer/hobbit.json", "res://data/house_kit/outer/rock_homes.json",
	"res://data/house_kit/outer/ruins.json"]
const PLAIN_FOLDER: String = "res://data/house_kit/plain/"
const HOBBIT_FOLDER: String = "res://data/house_kit/hobbit/"
const PLAN_FOLDERS: Array[String] = [PLAIN_FOLDER, HOBBIT_FOLDER]
const DETAIL_PATH: String = "res://data/house_kit/detail_levels.json"
const PLOT_FOLDER: String = "res://data/house_kit/plots/"
const SHELL_FOLDER: String = "res://data/house_kit/shells/"
const DOOR_SIDE_META: StringName = &"house_kit_door_side"
const DOOR_FOOT_META: StringName = &"house_kit_door_foot"
const NO_LAMP_META: StringName = &"house_kit_no_lamp"
const PLAN_FOOT_META: StringName = &"house_kit_plan_foot"
const TURF_SHADER: Shader = preload("res://src/runtime/houses/shaders/house_turf.gdshader")
const TURF_FALLBACK: Color = Color("6f8a4a")
const WINDOW_SHADER: Shader = preload("res://src/runtime/world/shaders/window_glow.gdshader")
const PROUD: float = 0.46
const OLD: float = 0.55
const GROUND_PARTS: Array[String] = ["home_foot", "home_foot_corner", "home_wood_stack", "home_fallen_boards"]
const GROUND_STONE: String = "home_stone"
const GOLDEN: float = 0.6180339887498949
const LAP: float = 0.01
const LAP_STEP: float = 0.016
const ROOM_WALL_PARTS: Array[String] = ["tower_wall", "ashlar"]
const ROOM_WALL: float = 2.0
const BESIDE := "beside_the_roof"
const WALLED := "walls_its_room"
const ANNEX: String = "TowerAnnex"
const WALL_BODY_PARTS: Array[String] = [
	"wall", "wall_half", "base_course", "ashlar", "ashlar_half", "ashlar_end",
	"pier_corner", "pier_wall", "pier_inner",
]


static func detail_levels() -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(DETAIL_PATH)), "levels")


static func _as_float(v: Variant, fallback: float = 0.0) -> float:
	if v is float:
		var fv: float = v
		return fv
	if v is int:
		var iv: int = v
		return float(iv)
	return fallback


static func _as_int(v: Variant, fallback: int = 0) -> int:
	if v is int:
		var iv: int = v
		return iv
	if v is float:
		var fv: float = v
		return int(fv)
	return fallback


static func _as_vec3(v: Variant) -> Vector3:
	if v is Array:
		var a: Array = v
		if a.size() >= 3:
			return Vector3(_as_float(a[0]), _as_float(a[1]), _as_float(a[2]))
	return Vector3.ZERO


static func _room_groups() -> Dictionary:
	var doc: Dictionary = JsonFile.fixed(FORNOST_PATH)
	return TypedRead.dict(doc, "room_groups")


static func wall_plans(map_data: MapCatalogue) -> Dictionary:
	var plans := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PATH)), "crowns").duplicate()
	for row: Variant in BakedEdges.plots_on(map_data):
		var plot := TypedRead.dict_of(row)
		var rooms := TypedRead.arr(plot, "rooms")
		var plan := stood_on(rooms, TypedRead.dict_of(JsonFile.fixed(PLOT_FOLDER + TypedRead.text(plot, "design") + ".json")))
		if not plan.is_empty():
			plans[rooms[0]] = plan
	plans.merge(WholeHouse.plans(), true)
	plans.merge(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(ROOM_CROWNS_PATH)), "crowns"), true)
	plans.merge(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(SHACK_CROWNS_PATH)), "crowns"), true)
	return plans


static func stood_on(rooms: Array, design: Dictionary) -> Dictionary:
	var cells := TypedRead.arr(design, "rooms")
	if rooms.is_empty() or cells.size() != rooms.size():
		push_error("a plot house of %d rooms stands on %s" % [cells.size(), rooms])
		return {}
	var plan := design.duplicate()
	var made := TypedRead.dict(design, "frames")
	var frames := {}
	for i: int in rooms.size():
		if made.has(cells[i]):
			frames[rooms[i]] = made[cells[i]]
	plan["rooms"] = rooms
	plan["frames"] = frames
	if design.has(HouseWays.DOORS):
		plan[HouseWays.DOORS] = HouseWays.on_rooms(design, rooms)
	if design.has(HouseWays.PAINTED):
		plan[HouseWays.PAINTED] = HouseWays.part_on_rooms(TypedRead.dict(design, HouseWays.PAINTED), cells, rooms)
	return plan


static func town_crowns(space: StringName) -> Dictionary:
	for path: String in [PATH, FORNOST_PATH]:
		var doc := TypedRead.dict_of(JsonFile.fixed(path))
		if TypedRead.text(doc, "space") == space:
			return TypedRead.dict(doc, "crowns")
	return {}


# Authored widths in metres at each end and the centre. An unspecified
# end opens into the adjoining square. The floor and both curbs share this profile.
static func street_profile(room: String) -> Dictionary:
	var doc: Dictionary = JsonFile.fixed(STREETS_PATH)
	return TypedRead.dict(doc, room)

static func street_widths(room: String) -> Vector4:
	var profile := street_profile(room)
	if profile.is_empty():
		return Vector4.ZERO
	var east_west := TypedRead.text(profile, "axis") == "ew"
	return Vector4(TypedRead.num(profile, "west" if east_west else "north"), TypedRead.num(profile, "centre"),
		TypedRead.num(profile, "east" if east_west else "south"), 1.0 if east_west else 0.0)


static func gate_models() -> Dictionary:
	var doc: Dictionary = JsonFile.fixed(PATH)
	return TypedRead.dict(doc, "gate_models")


static func gate_model(edge: String) -> Dictionary:
	return TypedRead.dict(gate_models(), edge)


static func ironwork(size: Vector3, bars: int) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rail := size.z
	var pitch := (size.x - rail) / (bars - 1)
	for i: int in bars:
		var x := pitch * (i - (bars - 1) * 0.5)
		var width := rail if i == 0 or i == bars - 1 else rail * 0.72
		_append_box(tool, Vector3(width, size.y, rail * 0.62), Transform3D(Basis.IDENTITY, Vector3(x, size.y * 0.5, 0)))
		for y: float in [0.19, 0.76]:
			_append_box(tool, Vector3(rail, rail * 1.38, rail), Transform3D(Basis.IDENTITY, Vector3(x, size.y * y, 0)))
	for y: float in [0.07, 0.19, 0.76, 0.95]:
		_append_box(tool, Vector3(size.x, rail, rail * 0.8), Transform3D(Basis.IDENTITY, Vector3(0, size.y * y, 0)))
	var mesh := GpuReadback.made(tool)
	mesh.surface_set_material(0, MaterialLibrary.standard(Color("484448"), 0.64, 0, 0.55))
	return mesh


static func outer_row(key: String) -> Dictionary:
	for path: String in OUTER_FILES:
		var spaces := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(path)), "spaces")
		if spaces.has(key):
			return WholeHouse.drawn_outside(key, TypedRead.dict(spaces, key))
	return {}


static func portal_plan(space_id: String, way: String = "", whole: bool = true) -> Dictionary:
	var of_way := outer_row(space_id + "|" + way)
	var row := outer_row(space_id) if whole and of_way.is_empty() else of_way
	return {} if TypedRead.flag(row, "legend") else row


static func gem_plan(space_id: String) -> Dictionary:
	var src := outer_row(space_id)
	return src if TypedRead.flag(src, "gem") else {}


static func portal_ids() -> Array[String]:
	var found: Array[String] = []
	for path: String in OUTER_FILES:
		var spaces := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(path)), "spaces")
		for key: String in spaces:
			if not TypedRead.flag(TypedRead.dict(spaces, key), "gem"):
				found.append(key)
	return found


static func way_ids() -> Array[String]:
	var found: Array[String] = []
	for key: String in portal_ids():
		if not key.contains("|") and portal_plan(key).has("way"):
			found.append(key)
	return found


static func has_space(space_id: String) -> bool:
	return not portal_plan(space_id).is_empty()


static func _roof_cap(tool: SurfaceTool, size: Vector3, pose: Transform3D, straw: bool) -> void:
	var profile := PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, -0.3),
		Vector2(0.35, 1), Vector2(-0.35, 1), Vector2(-1, -0.3)])
	if straw:
		profile.clear()
		for i: int in 10:
			var angle := TAU * i / 10.0
			profile.append(Vector2(cos(angle), sin(angle) / sin(TAU * 0.2)))
	var verts: Array[Vector3] = []
	var faces: Array = []
	var count := profile.size()
	for sign_x: float in [-1.0, 1.0]:
		var end: Array[int] = []
		for pt: Vector2 in profile:
			end.append(verts.size())
			verts.append(size * Vector3(sign_x, pt.y, pt.x) * 0.5)
		faces.append(end)
	for i: int in count:
		var j := (i + 1) % count
		faces.append([i, j, count + j, count + i])
	_hull_faces(tool, verts, faces, pose, size.x)


static func _append_hull(tool: SurfaceTool, points_v: Variant, faces_v: Variant, xform: Transform3D, fall: Dictionary, face_uv: Array) -> void:
	if not points_v is Array or not faces_v is Array:
		return
	var points_arr: Array = points_v
	var at: Array[Vector3] = []
	for pv: Variant in points_arr:
		at.append(_as_vec3(pv))
	var faces: Array = faces_v
	_hull_faces(tool, at, faces, xform, 0.0, fall, face_uv)


static func _hull_faces(tool: SurfaceTool, at: Array[Vector3], faces_arr: Array, xform: Transform3D, cap_length: float, fall: Dictionary = {}, face_uv: Array = []) -> void:
	if at.is_empty():
		return
	var centre := Vector3.ZERO
	for pt: Vector3 in at:
		centre += pt
	centre /= float(at.size())
	var ties := maxf(1.0, roundf(cap_length / 0.92))
	var basis: Basis = xform.basis
	for index: int in faces_arr.size():
		var fv: Variant = faces_arr[index]
		if not fv is Array:
			continue
		var face: Array = fv
		if face.size() < 3:
			continue
		var marks: Array = []
		if not face_uv.is_empty():
			marks = face_uv[index]
		var mid := Vector3.ZERO
		var low := INF
		var high := -INF
		for iv: Variant in face:
			var vertex := at[_as_int(iv)]
			mid += vertex
			low = minf(low, vertex.y)
			high = maxf(high, vertex.y)
		mid /= float(face.size())
		var top := high
		if not fall.is_empty():
			low = _as_float(fall["eave"])
			high = _as_float(fall["ridge"])
		var first: Vector3 = at[_as_int(face[0])]
		for k: int in range(1, face.size() - 1):
			var b: Vector3 = at[_as_int(face[k])]
			var c: Vector3 = at[_as_int(face[k + 1])]
			var normal: Vector3 = (b - first).cross(c - first)
			if normal.length() < 1e-9:
				continue
			normal = normal.normalized()
			var outward: bool = normal.dot(mid - centre) > 0.0
			if not outward:
				normal = -normal
			var wn: Vector3 = (basis * normal).normalized()
			for corner: int in [0, k + 1 if outward else k, k if outward else k + 1]:
				var pt: Vector3 = at[_as_int(face[corner])]
				tool.set_normal(wn)
				if cap_length > 0.0:
					tool.set_uv2(Vector2(-1, (pt.x / cap_length + 0.5) * ties))
				else:
					tool.set_uv2(Vector2(pt.y - low, high - pt.y))
				if not fall.is_empty():
					tool.set_uv(_course_mark(fall, pt, xform * pt, top, wn))
				elif not marks.is_empty():
					var mark: Array = marks[corner]
					tool.set_uv(Vector2(_as_float(mark[0]), _as_float(mark[1])))
				tool.add_vertex(xform * pt)
	tool.set_uv2(Vector2.ZERO)
	if not fall.is_empty() or not face_uv.is_empty():
		tool.set_uv(Vector2.ZERO)


static func _course_mark(fall: Dictionary, at: Vector3, laid: Vector3, top: float, normal: Vector3) -> Vector2:
	if normal.y < 0.05 or normal.y > 0.999:
		return Vector2.ZERO
	var down := Vector3.UP.cross(normal).normalized().cross(normal)
	var along := _as_float(fall["run"]) + (top - at.y) / -down.y
	var valley := TypedRead.arr(fall, "valley")
	var near := _as_float(valley[0]) + _as_float(valley[1]) * at.x + _as_float(valley[2]) * at.z if valley.size() == 3 else 0.0
	return Vector2(near, along - laid.dot(down))


static func _append_primitive(tool: SurfaceTool, arrays: Array, xform: Transform3D) -> void:
	if arrays.size() <= Mesh.ARRAY_NORMAL:
		return
	var verts_v: Variant = arrays[Mesh.ARRAY_VERTEX]
	var norms_v: Variant = arrays[Mesh.ARRAY_NORMAL]
	if not verts_v is PackedVector3Array or not norms_v is PackedVector3Array:
		return
	var verts: PackedVector3Array = verts_v
	var norms: PackedVector3Array = norms_v
	var idx_v: Variant = arrays[Mesh.ARRAY_INDEX]
	var basis: Basis = xform.basis
	if idx_v is PackedInt32Array:
		var idx: PackedInt32Array = idx_v
		if idx.size() > 0:
			for i: int in range(idx.size()):
				var k: int = idx[i]
				tool.set_normal((basis * norms[k]).normalized())
				tool.add_vertex(xform * verts[k])
			return
	for k: int in range(verts.size()):
		tool.set_normal((basis * norms[k]).normalized())
		tool.add_vertex(xform * verts[k])


const HEAD_DEEP: float = 0.32
const HEAD_BACK: float = 0.18


static func bearing_mesh(roof: MapRoof) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anchor := roof.cells[roof.rooms.find(roof.anchor_id)]
	var any := false
	var gable := TypedRead.num(roof.wall_head, "deep")
	var deep := gable if gable > 0.0 else HEAD_DEEP
	var back := 0.0 if gable > 0.0 else HEAD_BACK
	var plan := TypedRead.dict(BuildingIndex.resolved(roof.map_catalogue, "crowns"), roof.anchor_id)
	for i: int in roof.rooms.size():
		var ground := BuildingIndex.room_rect(plan, roof.rooms[i])
		var planned := ground.has_area()
		if planned and roof.rooms.find(roof.rooms[i]) != i:
			continue
		var plot := (ground.size if planned else BuildingIndex.plot_of(plan)) * Grid.SIZE / Vector2(roof.own_measure.x, roof.own_measure.z)
		var heights: PackedFloat32Array = roof.bearings.get(roof.rooms[i], PackedFloat32Array())
		for side: int in heights.size():
			var foot := heights[side]
			if foot <= 0.0 or foot >= roof.base or is_equal_approx(foot, roof.base):
				continue
			var step := Grid.OFFSETS[side]
			if BuildingIndex.room_beyond(plan, roof.rooms[i], side) if planned else roof.cells.has(roof.cells[i] + step):
				continue
			var out := MapRoof.offset(step).normalized()
			var middle := Vector3(ground.get_center().x, 0.0, -ground.get_center().y) * Grid.SIZE if planned else MapRoof.offset(roof.cells[i] - anchor)
			middle.y = (roof.base + foot) * 0.5
			middle += out * ((plot.x if step.x else plot.y) * 0.5 - back)
			var size := Vector3(deep, roof.base - foot, plot.y) if step.x else Vector3(plot.x, roof.base - foot, deep)
			_append_box(tool, size, Transform3D(Basis.IDENTITY, middle))
			any = true
	return GpuReadback.made(tool) if any else null


static func lapped(boards: Array[AABB], out: Vector3) -> Array[AABB]:
	var laid: Array[AABB] = []
	for i: int in boards.size():
		var before := maxi(i - 1, 0)
		var after := mini(i + 1, boards.size() - 1)
		var way := (boards[after].get_center() - boards[before].get_center()).abs()
		var axis := Vector3.AXIS_X if way.x > way.z else Vector3.AXIS_Z
		var board := boards[i]
		var wide := maxf(board.size[axis], way[axis] / maxi(after - before, 1) + LAP)
		var lap := (wide - board.size[axis]) * 0.5
		var rising := boards[after].get_center()[axis] > boards[before].get_center()[axis]
		var below := (i > 0) if rising else (i < boards.size() - 1)
		var above := (i < boards.size() - 1) if rising else (i > 0)
		if below:
			board.position[axis] -= lap
			board.size[axis] += lap
		if above:
			board.size[axis] += lap
		board.position += out * LAP_STEP * (i % 2)
		laid.append(board)
	return laid


static func add_course(holder: Node3D, label: String, boxes: Array[AABB], material: Material) -> void:
	var beams: Array[Transform3D] = []
	for box: AABB in boxes:
		beams.append(Transform3D(Basis.from_scale(box.size), box.get_center()))
	add_beams(holder, label, beams, material)

static func add_beams(holder: Node3D, label: String, beams: Array[Transform3D], material: Material) -> void:
	add_shared(holder, label, beams_mesh(beams), material)

static func beams_mesh(beams: Array[Transform3D]) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for beam: Transform3D in beams:
		_append_box(tool, Vector3.ONE, beam)
	return GpuReadback.made(tool)

static func add_shared(holder: Node3D, label: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var course := MeshInstance3D.new()
	course.name = label
	course.mesh = mesh
	course.material_override = material
	course.set_meta("opaque_material", material)
	holder.add_child(course)
	return course

const LEAF_RINGS: String = "res://data/house_kit/leaf_rings.json"
static func leaf_ring(path: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(LEAF_RINGS)), "leaves"), path)

const LEAF_METALS: Array[String] = ["iron", "brass"]
const BOARDS: String = "boards"
const METALS_MESH: StringName = &"leaf_metals"
static func leaf_metals(mesh: Mesh) -> Dictionary[String, Mesh]:
	var made: Dictionary[String, Mesh] = {}
	if mesh.has_meta(METALS_MESH):
		made.assign(TypedRead.dict_of(mesh.get_meta(METALS_MESH)))
		return made
	var kinds: Array[String] = []
	for surface: int in mesh.get_surface_count():
		var said := mesh.surface_get_material(surface)
		kinds.append(said.resource_name if said != null else "")
	if not kinds.any(func(said: String) -> bool: return said in LEAF_METALS):
		return made
	var boards := ArrayMesh.new()
	for surface: int in mesh.get_surface_count():
		var kind := kinds[surface]
		var part := ArrayMesh.new() if kind in LEAF_METALS else boards
		GpuReadback.add_held(part, Mesh.PRIMITIVE_TRIANGLES, GpuReadback.arrays(mesh, surface))
		part.surface_set_material(part.get_surface_count() - 1, mesh.surface_get_material(surface))
		if part != boards:
			made[kind] = part
	made[BOARDS] = boards
	mesh.set_meta(METALS_MESH, made)
	return made


static func ring_mesh(ring: Dictionary) -> ArrayMesh:
	var out := _as_vec3(ring.get("at")).z
	var beams: Array[Transform3D] = []
	for face: float in [1.0, -1.0]:
		for each: Variant in TypedRead.arr(ring, "fittings"):
			var row := TypedRead.dict_of(each)
			var at := _as_vec3(row.get("at"))
			beams.append(Transform3D(Basis(Vector3.BACK, deg_to_rad(_as_float(row.get("turn")))) * Basis.from_scale(_as_vec3(row.get("size"))),
					Vector3(at.x, at.y, face * (out + at.z))))
	return beams_mesh(beams)

static func append_box(tool: SurfaceTool, size: Vector3, xform: Transform3D) -> void:
	_append_box(tool, size, xform)


static func _append_box(tool: SurfaceTool, size: Vector3, xform: Transform3D) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var c0: Vector3 = xform * Vector3(-hx, -hy, -hz)
	var c1: Vector3 = xform * Vector3(hx, -hy, -hz)
	var c2: Vector3 = xform * Vector3(hx, hy, -hz)
	var c3: Vector3 = xform * Vector3(-hx, hy, -hz)
	var c4: Vector3 = xform * Vector3(-hx, -hy, hz)
	var c5: Vector3 = xform * Vector3(hx, -hy, hz)
	var c6: Vector3 = xform * Vector3(hx, hy, hz)
	var c7: Vector3 = xform * Vector3(-hx, hy, hz)
	var b: Basis = xform.basis
	var nx: Vector3 = (b * Vector3.RIGHT).normalized()
	var ny: Vector3 = (b * Vector3.UP).normalized()
	var nz: Vector3 = (b * Vector3.BACK).normalized()
	_emit_quad(tool, c4, c5, c6, c7, nz)
	_emit_quad(tool, c1, c0, c3, c2, -nz)
	_emit_quad(tool, c5, c1, c2, c6, nx)
	_emit_quad(tool, c0, c4, c7, c3, -nx)
	_emit_quad(tool, c7, c6, c2, c3, ny)
	_emit_quad(tool, c0, c1, c5, c4, -ny)


static func storey_shade(shade: Array, y: float) -> Color:
	var up := fposmod(y + 0.001, Grid.LEVEL_HEIGHT) / Grid.LEVEL_HEIGHT
	var tone := lerpf(_as_float(shade[0]), _as_float(shade[1]), up)
	return Color(tone, tone, tone)


static func _append_shaded(tool: SurfaceTool, size: Vector3, pose: Transform3D, shade: Array) -> void:
	var half := size * 0.5
	for axis: int in 3:
		for hand: float in [-1.0, 1.0]:
			var out := Vector3.ZERO
			out[axis] = hand
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := out.cross(u)
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var at := pose * ((out + u * corner.x + v * corner.y) * half)
				tool.set_color(storey_shade(shade, at.y))
				tool.set_normal((pose.basis * out).normalized())
				tool.add_vertex(at)
	tool.set_color(Color.WHITE)


static func _pane_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var f0 := Vector3(-0.5, -0.5, 0.5)
	var f1 := Vector3(0.5, -0.5, 0.5)
	var f2 := Vector3(0.5, 0.5, 0.5)
	var f3 := Vector3(-0.5, 0.5, 0.5)
	var b0 := Vector3(-0.5, -0.5, -0.5)
	var b1 := Vector3(0.5, -0.5, -0.5)
	var b2 := Vector3(0.5, 0.5, -0.5)
	var b3 := Vector3(-0.5, 0.5, -0.5)
	_emit_uv_quad(tool, f0, f1, f2, f3, Vector3.BACK)
	_emit_uv_quad(tool, b1, b0, b3, b2, Vector3.FORWARD)
	return GpuReadback.made(tool)


static func _emit_uv_quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	tool.set_normal(n)
	tool.set_uv(Vector2(0.0, 1.0))
	tool.add_vertex(a)
	tool.set_normal(n)
	tool.set_uv(Vector2(1.0, 0.0))
	tool.add_vertex(c)
	tool.set_normal(n)
	tool.set_uv(Vector2(1.0, 1.0))
	tool.add_vertex(b)
	tool.set_normal(n)
	tool.set_uv(Vector2(0.0, 1.0))
	tool.add_vertex(a)
	tool.set_normal(n)
	tool.set_uv(Vector2(0.0, 0.0))
	tool.add_vertex(d)
	tool.set_normal(n)
	tool.set_uv(Vector2(1.0, 0.0))
	tool.add_vertex(c)


static func emit_quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	_emit_quad(tool, a, b, c, d, n)


static func _emit_quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	tool.set_normal(n)
	tool.add_vertex(a)
	tool.set_normal(n)
	tool.add_vertex(c)
	tool.set_normal(n)
	tool.add_vertex(b)
	tool.set_normal(n)
	tool.add_vertex(a)
	tool.set_normal(n)
	tool.add_vertex(d)
	tool.set_normal(n)
	tool.add_vertex(c)


static func owns_room(room_id: String) -> bool:
	return _room_groups().has(room_id)


static func stone_crown(room_id: String) -> bool:
	var crowns := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(FORNOST_PATH)), "crowns")
	for member: Variant in TypedRead.arr(_room_groups(), room_id):
		if TypedRead.text(TypedRead.dict(crowns, str(member)), "family") == "castle":
			return true
	return false


static func owned_in(room_ids: PackedStringArray) -> PackedStringArray:
	var groups: Dictionary = _room_groups()
	var seen: Dictionary[String, bool] = {}
	var out := PackedStringArray()
	for rid: String in room_ids:
		var gv: Variant = groups.get(rid)
		if gv is Array:
			var glist: Array = gv
			for member_v: Variant in glist:
				var member: String = str(member_v)
				if not seen.has(member):
					seen[member] = true
					out.append(member)
	return out


const SHADE_STEPS: int = 16

static func shade_of(house: String) -> float:
	var spread := TypedRead.num(TypedRead.dict(HouseScans.spec_doc(), "variation"), "house")
	var step: float = minf(floorf(fposmod(house.hash() * GOLDEN, 1.0) * SHADE_STEPS), SHADE_STEPS - 1)
	return spread * (2.0 * step / (SHADE_STEPS - 1) - 1.0)


static func turf_material(crowned: bool = false) -> Material:
	var maps: Dictionary[String, Variant] = {}
	for parameter: String in LandTable.GROUND_MAPS:
		var layers := MaterialLibrary.texture_layers(LandTable.GROUND_MAPS[parameter])
		if layers == null:
			return Smial.turf_material(TURF_FALLBACK)
		maps[parameter] = layers
	if crowned:
		maps["crowned"] = 1.0
	return MaterialLibrary.shaded_with(TURF_SHADER, maps)


static func crown_material(kind: String, colour: String) -> Material:
	if kind == "turf":
		return turf_material()
	var mat := HouseScans.material_for(kind, colour)
	if mat is ShaderMaterial:
		var values := course_values(kind)
		for field: String in values:
			(mat as ShaderMaterial).set_shader_parameter(field, values[field])
	return mat


static func shared_crown_material(kind: String, colour: String) -> Material:
	if kind == "turf":
		return turf_material()
	var values := HouseScans.scan_values(kind, colour)
	if values.is_empty():
		return HouseScans.plain_for(kind, colour)
	return MaterialLibrary.shaded_with(HouseScans.RELIEF_SHADER, values.merged(course_values(kind), true))


static func course_values(kind: String) -> Dictionary:
	var entry := TypedRead.dict(TypedRead.dict(HouseScans.spec_doc(), "materials"), kind)
	var values: Dictionary = {}
	if TypedRead.flag(entry, "courses"):
		values["roof_courses"] = true
		values["scatter"] = TypedRead.num(entry, "scatter")
		values["course_height"] = TypedRead.num(entry, "course_height")
	if TypedRead.flag(entry, "own_grain"):
		values["own_grain"] = true
	return values


static func _emit_piece(tool: SurfaceTool, p: Dictionary, part: String, kind: String, sz: Vector3, xform: Transform3D,
		stock: HouseKitParts.Stock) -> void:
	if kind == "box" and part in ["thatch_eave", "thatch_ridge", "ridge"]:
		_roof_cap(tool, sz, xform, part != "ridge")
	elif kind == "box":
		var shades := TypedRead.dict(HouseScans.spec_doc(), "shades")
		if shades.has(part):
			_append_shaded(tool, sz, xform, TypedRead.arr(shades, part))
		else:
			_append_box(tool, sz, xform)
	elif kind in ["hull", "profile"]:
		_append_hull(tool, p.get("points"), p.get("faces"), xform, TypedRead.dict(p, "fall"), TypedRead.arr(p, "face_uv"))
	else:
		_append_primitive(tool, stock.solid(p, sz), xform)


class Pour:
	extends RefCounted

	var tools: Dictionary[String, SurfaceTool] = {}
	var plain: Dictionary[String, SurfaceTool] = {}
	var middle: Dictionary[String, SurfaceTool] = {}
	var far: Dictionary[String, SurfaceTool] = {}
	var only_near: Dictionary[String, SurfaceTool] = {}
	var near_middle: Dictionary[String, SurfaceTool] = {}
	var parts: Dictionary[String, Array] = {}
	var kinds: Dictionary[String, PackedStringArray] = {}
	var materials: Dictionary[String, Material] = {}
	var pressed: Dictionary[String, Sheet] = {}
	var meshes: Dictionary[String, ArrayMesh] = {}
	var waits := PackedStringArray()
	var lanterns := PackedVector3Array()
	var only_shown: bool = false
	var lod_scale: float = 1.0
	var unseen: float = 0.0
	var beside: bool = false

	func _init(shown: bool = false) -> void:
		only_shown = shown

	func key_of(kind: String, colour: String, stands: bool = false) -> String:
		var marks := PackedStringArray([kind, colour])
		if stands:
			marks.append("stands")
		if beside:
			marks.append(HouseKitCrown.BESIDE)
		var key := "|".join(marks)
		if not kinds.has(key):
			kinds[key] = marks
		return key

	func material_of(key: String) -> Material:
		if not materials.has(key):
			materials[key] = HouseKitCrown.crown_material(kinds[key][0], kinds[key][1])
		return materials[key]

	func tool_of(kind: String, colour: String, held: Dictionary[String, SurfaceTool] = tools, stands: bool = false) -> SurfaceTool:
		var key := key_of(kind, colour, stands)
		if not held.has(key):
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tool.set_uv(Vector2.ZERO)
			tool.set_uv2(Vector2.ZERO)
			tool.set_color(Color.WHITE)
			held[key] = tool
		return held[key]

	func lay(laid: HouseKitParts.Laid, stands: bool = false) -> void:
		var key := key_of(laid.material, laid.colour, stands)
		if not parts.has(key):
			parts[key] = []
		parts[key].append(laid)

	func press() -> void:
		for key: String in kinds:
			pressed[key] = Sheet.new(self, key)

	func mesh_of(key: String) -> ArrayMesh:
		if not meshes.has(key):
			var sheet: Sheet = pressed[key] if pressed.has(key) else Sheet.new(self, key)
			pressed.erase(key)
			meshes[key] = sheet.mesh(only_shown)
			ModelMeshes.mark(meshes[key], waits)
		return meshes[key]

	func nodes() -> Array[MeshInstance3D]:
		var made: Array[MeshInstance3D] = []
		for key: String in kinds:
			var mesh := mesh_of(key)
			if mesh.get_surface_count() == 0:
				continue
			var node := MeshInstance3D.new()
			node.mesh = mesh
			node.material_override = material_of(key)
			node.set_meta("opaque_material", material_of(key))
			if kinds[key].has("stands"):
				node.set_meta(MapRoof.STANDS_WALL, true)
			if kinds[key].has(HouseKitCrown.BESIDE):
				node.set_meta(HouseKitCrown.BESIDE, true)
			DrawReach.cast(node)
			made.append(node)
		return made


class Sheet:
	extends RefCounted

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var coords := PackedVector2Array()
	var marks := PackedVector2Array()
	var tones := PackedColorArray()
	var arrays: Array = []
	var levels: Dictionary = {}
	var lod: float = 1.0
	var middle_error: float = 0.0
	var far_error: float = 0.0

	func _init(pour: Pour, key: String) -> void:
		if pour.tools.has(key) and not (pour.parts.has(key) or pour.plain.has(key) or pour.middle.has(key) or pour.far.has(key) or pour.only_near.has(key) or pour.near_middle.has(key)):
			arrays = pour.tools[key].commit_to_arrays()
		else:
			layer(pour, key)

	func mesh(only_shown: bool) -> ArrayMesh:
		var made := ArrayMesh.new()
		if arrays.is_empty() or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			return made
		if only_shown:
			GpuReadback.add_shown(made, Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels)
		elif levels.is_empty():
			GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
		else:
			GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels)
		return made

	func reach(errors: Array[float]) -> void:
		middle_error = maxf(middle_error, errors[0])
		far_error = maxf(far_error, errors[1])

	func boxes(held: Dictionary[String, SurfaceTool], key: String) -> PackedInt32Array:
		var from := vertices.size()
		if held.has(key):
			var drawn: Array = held[key].commit_to_arrays()
			if drawn[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				var points: PackedVector3Array = drawn[Mesh.ARRAY_VERTEX]
				var facing: PackedVector3Array = drawn[Mesh.ARRAY_NORMAL]
				var slides: PackedVector2Array = drawn[Mesh.ARRAY_TEX_UV]
				var courses: PackedVector2Array = drawn[Mesh.ARRAY_TEX_UV2]
				var painted: PackedColorArray = drawn[Mesh.ARRAY_COLOR]
				vertices.append_array(points)
				normals.append_array(facing)
				marks.append_array(courses)
				coords.append_array(slides)
				tones.append_array(painted)
				reach(HouseKitParts.LEVEL_ERRORS)
		return PackedInt32Array(range(from, vertices.size()))

	static func drawable(index: PackedInt32Array) -> PackedInt32Array:
		return PackedInt32Array([0, 0, 0]) if index.is_empty() else index

	func layer(pour: Pour, key: String) -> void:
		lod = pour.lod_scale
		var whole := boxes(pour.tools, key)
		var held_middle := boxes(pour.near_middle, key)
		var held_near := boxes(pour.only_near, key)
		var near := whole.duplicate()
		near.append_array(held_middle)
		near.append_array(held_near)
		var middle := whole.duplicate()
		middle.append_array(held_middle)
		var far := whole.duplicate()
		var held: Array = pour.parts.get(key, [])
		for laid: HouseKitParts.Laid in held:
			var from := vertices.size()
			vertices.append_array(laid.vertices)
			normals.append_array(laid.normals)
			coords.append_array(laid.coords)
			tones.append_array(laid.tones)
			match laid.only:
				"near":
					reach(laid.errors)
					for at: int in laid.index:
						near.append(from + at)
					continue
				"middle":
					for at: int in laid.index:
						middle.append(from + at)
					continue
				"far":
					for at: int in laid.index:
						far.append(from + at)
					continue
			reach(laid.errors)
			for at: int in laid.index:
				near.append(from + at)
			for at: int in laid.bold:
				middle.append(from + at)
			for at: int in laid.core if laid.alone else PackedInt32Array():
				far.append(from + at)
			for at: int in laid.far:
				far.append(from + at)
		marks.resize(vertices.size())
		var simple := boxes(pour.plain, key)
		middle.append_array(simple)
		middle.append_array(boxes(pour.middle, key))
		far.append_array(simple)
		far.append_array(boxes(pour.far, key))
		if vertices.is_empty():
			return
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = coords
		arrays[Mesh.ARRAY_TEX_UV2] = marks
		arrays[Mesh.ARRAY_COLOR] = tones
		arrays[Mesh.ARRAY_INDEX] = drawable(near)
		var under := drawable(near).size()
		for level: Array in [[middle_error * lod, drawable(middle)], [far_error * lod, drawable(far)]]:
			var index: PackedInt32Array = level[1]
			if index.size() >= under:
				continue
			under = index.size()
			if level[0] <= pour.unseen:
				arrays[Mesh.ARRAY_INDEX] = index
			else:
				levels[level[0]] = index


class Panes:
	extends RefCounted

	var poses: Array[Transform3D] = []
	var data: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	var all_lit: bool = false
	var house: String
	var use := WindowLight.Use.HOME
	var glass_rooms: Dictionary[String, String] = {}
	var outlooks: Dictionary[String, Outlook] = {}

	func _init(name: String, lit: bool) -> void:
		rng.seed = (name + "|kitwin").hash()
		all_lit = lit
		house = name

	func lodge(crown: Dictionary, fallback: String, wanted: WindowLight.Use) -> void:
		house = WindowLight.house_name(crown, fallback)
		use = wanted
		glass_rooms = WindowLight.rooms_of(crown)

	func add(pose: Transform3D, row: Dictionary) -> void:
		var view := WindowLight.view_of(row)
		if WindowLight.VIEWS.has(view):
			if not outlooks.has(view):
				outlooks[view] = Outlook.new()
			outlooks[view].poses.append(pose)
			outlooks[view].data.append(WindowLight.view_place(row))
			return
		if not view.is_empty():
			push_error("a window of %s asks for the view %s, which nobody drew" % [house, view])
		poses.append(pose)
		var light: Color = Color(1.0, rng.randf(), 0.0, 0.0) if all_lit else WindowLight.kit_pane(house, use, row, glass_rooms)
		data.append(light)

	func node() -> MultiMeshInstance3D:
		return laid("HouseKitWindowPanes", poses, data, WINDOW_SHADER)

	func nodes() -> Array[MultiMeshInstance3D]:
		var found: Array[MultiMeshInstance3D] = []
		if not poses.is_empty():
			found.append(node())
		for view: String in outlooks:
			found.append(laid("HouseKitWindowView", outlooks[view].poses, outlooks[view].data, WindowLight.VIEWS[view]))
		return found

	static func laid(title: String, stood: Array[Transform3D], lights: Array[Color], shader: Shader) -> MultiMeshInstance3D:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = HouseKitCrown._pane_mesh()
		var rows := WindowLight.lay(batch, stood, lights)
		var view: MultiMeshInstance3D = DrawReach.batch(batch, FarLevels.bias_of(stood))
		view.name = title
		view.material_override = MaterialLibrary.shaded(shader)
		WindowLight.follow_night(view, rows)
		return view

	func mesh() -> ArrayMesh:
		var one: Array = GpuReadback.arrays(HouseKitCrown._pane_mesh(), 0)
		var corners: PackedVector3Array = one[Mesh.ARRAY_VERTEX]
		var facings: PackedVector3Array = one[Mesh.ARRAY_NORMAL]
		var marks: PackedVector2Array = one[Mesh.ARRAY_TEX_UV]
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var places := PackedVector2Array()
		for pose: Transform3D in poses:
			points.append_array(pose * corners)
			places.append_array(marks)
			var turned: Basis = pose.basis.inverse().transposed()
			for facing: Vector3 in facings:
				normals.append((turned * facing).normalized())
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = places
		arrays[Mesh.ARRAY_TEX_UV2] = WindowLight.lights_on(WindowLight.rows_of(poses, data), points.size())
		var glass := ArrayMesh.new()
		GpuReadback.add_held(glass, Mesh.PRIMITIVE_TRIANGLES, arrays)
		return glass


class Outlook:
	extends RefCounted

	var poses: Array[Transform3D] = []
	var data: Array[Color] = []


static func piece_pose(piece: Dictionary, shift: Vector3) -> Transform3D:
	var turn := Vector3(
		deg_to_rad(_as_float(piece.get("pitch", 0.0))),
		deg_to_rad(_as_float(piece.get("yaw", 0.0))),
		deg_to_rad(_as_float(piece.get("roll", 0.0))),
	)
	return Transform3D(Basis.from_euler(turn), _as_vec3(piece.get("origin")) + shift)


static func append_plan(src: Dictionary, shift: Vector3, body: Pour, foot: Pour, panes: Panes, leaves: bool = true,
		stock: HouseKitParts.Stock = HouseKitParts.Stock.new()) -> void:
	var placements := TypedRead.arr(src, "placements")
	var filled := HouseKitParts.fill(src, stock)
	if not stock.parts_short.is_empty():
		return
	var levels := detail_levels()
	body.waits.append_array(filled.waits)
	foot.waits.append_array(filled.waits)
	for at: Vector3 in filled.lanterns:
		body.lanterns.append(at + shift)
	for laid: HouseKitParts.Laid in filled.laid:
		laid.vertices = Transform3D(Basis.IDENTITY, shift) * laid.vertices
		var row := TypedRead.dict_of(placements[laid.rows[0]])
		var held_by := TypedRead.text(row, "part")
		(foot if held_by in GROUND_PARTS or laid.material == GROUND_STONE else body).lay(laid, curtain_wall(src, row))
	for at: int in placements.size():
		var p := TypedRead.dict_of(placements[at])
		var sz: Vector3 = _as_vec3(p.get("size"))
		var kind: String = str(p.get("shape", "box"))
		if kind == "anchor" and filled.taken.has(at):
			continue
		if kind != "hull" and (sz.x <= 0.001 or sz.y <= 0.001 or sz.z <= 0.001):
			continue
		var part: String = str(p.get("part", ""))
		if part == "door_leaf" and not leaves:
			continue
		var pose := piece_pose(p, shift)
		var mat_name: String = str(p.get("material", "plaster"))
		if HouseKitParts.is_pane(p):
			if filled.panes.has(at):
				panes.add(Transform3D(Basis.IDENTITY, shift) * filled.panes[at], p)
				continue
			var scale_v := Vector3(maxf(sz.x, 0.08), maxf(sz.y, 0.08), maxf(sz.z, 0.08))
			panes.add(Transform3D(pose.basis * Basis.from_scale(scale_v), pose.origin), p)
			continue
		var pour := foot if part == "plinth" else body
		var held := pour.tools
		var colour := str(p.get("colour", ""))
		var stands := curtain_wall(src, p)
		if filled.taken.has(at):
			if filled.taken[at] == HouseKitParts.Level.RELIEF:
				_append_relief(pour.tool_of(mat_name, colour, pour.middle, stands), sz, pose, true)
				_append_relief(pour.tool_of(mat_name, colour, pour.far, stands), sz, pose, false)
				continue
			if filled.taken[at] == HouseKitParts.Level.FORM:
				continue
			held = pour.far if filled.taken[at] == HouseKitParts.Level.FAR else pour.plain
		else:
			var level := TypedRead.int_of(p, "detail", TypedRead.int_of(levels, "whole"))
			if level == TypedRead.int_of(levels, "near"):
				held = pour.only_near
			elif level == TypedRead.int_of(levels, "middle"):
				held = pour.near_middle
		_emit_piece(pour.tool_of(mat_name, colour, held, stands), p, part, kind, sz, pose, stock)


static func walls_a_room(src: Dictionary) -> bool:
	return TypedRead.arr(src, "placements").any(func(item: Variant) -> bool:
		var piece := TypedRead.dict_of(item)
		return curtain_wall(src, piece) and TypedRead.text(piece, "part") in ROOM_WALL_PARTS \
			and _vertical_span(piece, _as_vec3(piece.get("origin"))).y >= ROOM_WALL)


static func curtain_wall(src: Dictionary, piece: Dictionary) -> bool:
	return TypedRead.text(src, "family") == "castle" and TypedRead.text(piece, "layer") in ["wall", "walls"]


static func _append_relief(tool: SurfaceTool, size: Vector3, pose: Transform3D, sides: bool) -> void:
	var half := size * 0.5
	var back := -half.z if sides else half.z
	var corners: Array[Vector3] = []
	for at: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(pose * Vector3(at.x * half.x, at.y * half.y, half.z))
	_emit_quad(tool, corners[0], corners[1], corners[2], corners[3], pose.basis.z.normalized())
	if not sides:
		return
	var deep := pose.basis.z * (back - half.z)
	var upright := size.y > size.x
	for i: int in ([1, 3] if upright else [0, 2]):
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var facing := (pose.basis.x if upright else -pose.basis.y) * (1.0 if i < 2 else -1.0)
		_emit_quad(tool, a + deep, b + deep, b, a, facing.normalized())


static func _room_offset(catalogue: MapCatalogue, anchor: String, room: String) -> Vector3:
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if layout == null or not layout.room_table.has(anchor) or not layout.room_table.has(room):
		return Vector3.ZERO
	var delta: Vector2 = layout.centre_of(room) - layout.centre_of(anchor)
	return Vector3(delta.x * Grid.SIZE, 0.0, -delta.y * Grid.SIZE)

static func _home_in(key: String, homes: Dictionary) -> String:
	var home := key.get_base_dir()
	while not home.is_empty() and not homes.has(home):
		home = home.get_base_dir()
	return home


static func _storey_box(piece: Dictionary) -> AABB:
	var size := _as_vec3(piece.get("size"))
	var centre := _as_vec3(piece.get("origin")) + Vector3.UP * Grid.LEVEL_HEIGHT
	return Transform3D(HouseKitParts.turn_of(piece), centre) * AABB(-size * 0.5, size)


static func shut_bays(catalogue: MapCatalogue, crown: Dictionary) -> Dictionary:
	var homes: Dictionary[String, bool] = {}
	for twin: Dictionary in TypedRead.arr(crown, "shut"):
		var way := TypedRead.arr(twin, "way")
		if way.size() == 2 and HouseDoor.kept_from_outside(catalogue, str(way[0]), str(way[1])):
			homes[TypedRead.text(twin, "key").get_base_dir()] = false
	if homes.is_empty():
		return crown
	var dropped: Array = []
	for twin: Dictionary in TypedRead.arr(crown, "shut"):
		if homes.has(TypedRead.text(twin, "key").get_base_dir()):
			dropped.append_array(TypedRead.arr(twin, "drops"))
	var kept: Array = []
	for piece: Dictionary in TypedRead.arr(crown, "placements"):
		var key := TypedRead.text(piece, "key")
		var home := _home_in(key, homes)
		if not home.is_empty() and key.get_file() != "backing":
			homes[home] = true
		elif not dropped.has(key):
			kept.append(piece)
	for twin: Dictionary in TypedRead.arr(crown, "shut"):
		var home := _home_in(TypedRead.text(twin, "key"), homes)
		if not home.is_empty() and homes[home]:
			kept.append(twin)
	return crown.merged({"placements": kept}, true)


const ROOM_LEAVES: String = "res://data/house_kit/room_leaves.json"
static func room_fittings(room: String) -> Array:
	return TypedRead.arr(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(ROOM_LEAVES)), "rooms"), room)


static func hang_fittings(leaf: MeshInstance3D, rows: Array, board: Dictionary, wide: float, hinge_left: bool) -> void:
	var courses: Dictionary[String, Array] = {}
	for each: Variant in rows:
		var row := TypedRead.dict_of(each)
		var laid: Array = courses.get_or_add("/".join(fitting_stuff(row, board)), [])
		laid.append(fitting_pose(row, wide, hinge_left) * Transform3D(Basis.from_scale(_as_vec3(row.get("size"))), Vector3.ZERO))
	for stuff: String in courses:
		var beams: Array[Transform3D] = []
		beams.assign(courses[stuff])
		var material := HouseScans.material_for(stuff.get_slice("/", 0), stuff.get_slice("/", 1))
		add_shared(leaf, "Fittings", beams_mesh(beams), material).set_meta(WayLid.OUTSIDE_BOUNDS, true)


static func fitting_stuff(row: Dictionary, board: Dictionary) -> PackedStringArray:
	if TypedRead.flag(row, "wood"):
		return PackedStringArray([TypedRead.text(board, "material"), TypedRead.text(board, "colour")])
	return PackedStringArray([TypedRead.text(row, "material", "iron"), TypedRead.text(row, "colour")])


static func fitting_pose(row: Dictionary, wide: float, hinge_left: bool) -> Transform3D:
	var hand := 1.0 if hinge_left else -1.0
	var at := _as_vec3(row.get("at"))
	return Transform3D(Basis(Vector3.BACK, deg_to_rad(_as_float(row.get("turn"))) * hand), Vector3((at.x - wide * 0.5) * hand, at.y, at.z))


static func room_leaf(plan: Dictionary, rooms: Array) -> Dictionary:
	var more: Array = []
	for room: Variant in rooms:
		more.append_array(room_fittings(str(room)))
	if more.is_empty():
		return plan
	var rows := TypedRead.arr(plan, "placements").map(func(piece: Dictionary) -> Dictionary:
		var fronts: bool = TypedRead.text(piece, "part") == "door_leaf" and TypedRead.text(piece, "face") == "front"
		return piece.merged({"fittings": TypedRead.arr(piece, "fittings") + more}, true) if fronts else piece)
	return plan.merged({"placements": rows}, true)


static func front_shut(catalogue: MapCatalogue, plan: Dictionary, front: Array) -> Dictionary:
	if front.size() < 5 or not plan.has("shut"):
		return plan
	var way := [str(front[4]), Grid.SIDES[TypedRead.int_val(front[1])]]
	var twins := TypedRead.arr(plan, "shut").map(func(twin: Dictionary) -> Dictionary: return twin.merged({"way": way}) if twin.get("face") == "front" else twin)
	return shut_bays(catalogue, plan.merged({"shut": twins}, true))


static func shut_seen(catalogue: MapCatalogue, space_id: String) -> Array:
	return TypedRead.arr(outer_row(space_id), "shut").filter(func(twin: Dictionary) -> bool: return twin.has("way")) \
			.map(func(twin: Dictionary) -> bool: return HouseDoor.kept_from_outside(catalogue, str(twin["way"][0]), str(twin["way"][1])))


static func _model_ways_seen(catalogue: MapCatalogue, room: String) -> Array:
	var model := BakedEdges.model_on(catalogue, room)
	if not is_plan(model) or not TypedRead.dict_of(JsonFile.fixed(model)).has("shut"):
		return []
	return Grid.SIDES.map(func(side: String) -> bool: return HouseDoor.kept_from_outside(catalogue, room, side))


static func ways_seen(catalogue: MapCatalogue, rooms: Array) -> Array:
	if catalogue == null or not catalogue.discovering():
		return []
	var fornost := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(FORNOST_PATH)), "crowns")
	return rooms.filter(func(room: String) -> bool: return fornost.has(room)).map(func(room: String) -> Array: return crown_openings(catalogue, TypedRead.dict(fornost, room))) \
			+ rooms.map(func(room: String) -> Array: return TowerWays.doorways(catalogue, TypedRead.dict(BuildingIndex.tower_bodies(), room))) \
			+ rooms.map(func(room: String) -> Array: return _model_ways_seen(catalogue, room))


static func crown_openings(catalogue: MapCatalogue, crown: Dictionary) -> Array[AABB]:
	var openings: Array[AABB] = []
	var members := TypedRead.arr(crown, "rooms")
	for member: String in members:
		var delta := _room_offset(catalogue, str(members[0]), member)
		for gap: AABB in storey_openings(catalogue, member):
			openings.append(AABB(gap.position + delta, gap.size))
	return openings


static func storey_target(catalogue: MapCatalogue, crown: Dictionary, offset: Vector3) -> Dictionary:
	var openings := crown_openings(catalogue, crown)
	return storey_plan(shut_bays(catalogue, crown), offset, openings)


static func storey_plan(crown: Dictionary, offset: Vector3, openings: Array[AABB]) -> Dictionary:
	var skin := crown.duplicate()
	var rows := TypedRead.arr(crown, "placements")
	var fitted := _fitted_bays(rows, openings)
	var pieces: Array = []
	var broken: Dictionary[String, bool] = {}
	for home: String in fitted:
		pieces.append_array(fitted[home])
	for piece: Dictionary in rows:
		if TypedRead.flag(piece, "ground"):
			var key := TypedRead.text(piece, "key")
			if not _home_in(key, fitted).is_empty():
				continue
			if TypedRead.text(piece, "shape") == "anchor":
				pieces.append(piece)
				continue
			var box := _storey_box(piece).grow(-HouseKitParts.LEAST)
			if openings.any(func(gap: AABB) -> bool: return gap.intersects(box)):
				broken[key.get_base_dir()] = true
				continue
		pieces.append(piece)
	skin["placements"] = pieces.filter(func(piece: Dictionary) -> bool:
		return TypedRead.text(piece, "shape") != "anchor" or not broken.has(TypedRead.text(piece, "key").get_base_dir()))
	return {"crown": skin, "shift": offset + Vector3.UP * Grid.LEVEL_HEIGHT}


static func _fitted_bays(rows: Array, openings: Array[AABB]) -> Dictionary[String, Array]:
	var fitted: Dictionary[String, Array] = {}
	var bays := HouseKitParts.bays_in(rows)
	for home: String in bays:
		var bay := bays[home]
		var anchor := TypedRead.dict_of(rows[bay.anchor])
		var part := TypedRead.text(anchor, "part")
		var field := HouseKitParts.row_at(rows, bay, "field-left")
		var portal := part == "portal"
		var tall := HouseKitParts.row_at(rows, bay, "jamb-left") if portal else field
		if not TypedRead.flag(anchor, "ground") or not part in ["window", "door", "portal"] or tall.is_empty():
			continue
		var turn := HouseKitParts.turn_of(anchor)
		var foot := HouseKitParts.point(anchor, "origin")
		var half := HouseKitParts.point(anchor, "size").x * 0.5
		var top := HouseKitParts.point(tall, "origin").y + HouseKitParts.point(tall, "size").y * 0.5 - foot.y
		var span := AABB(Vector3(-half, 0.0, -1.0), Vector3(half * 2.0, top, 2.0))
		var way := AABB()
		for gap: AABB in openings:
			var here := Transform3D(turn, foot + Vector3.UP * Grid.LEVEL_HEIGHT).affine_inverse() * gap
			if here.intersects(span):
				way = here
		if not way.has_volume():
			continue
		var lintel := HouseKitParts.row_at(rows, bay, "lintel")
		var post := HouseKitParts.point(HouseKitParts.row_at(rows, bay, "jamb-left"), "size").x
		var beam := HouseKitParts.point(lintel, "size")
		var over := turn.inverse() * (HouseKitParts.point(lintel, "origin") - foot)
		var clear := AABB(Vector3(over.x - beam.x * 0.5, 0.0, -1.0), Vector3(beam.x, over.y - beam.y * 0.5, 2.0))
		if lintel.is_empty() or part != "window" and clear.grow(HouseKitParts.LEAST).encloses(way):
			continue
		var areas := _portal_areas(half, top, way) if portal else _doorway_areas(half, top, way, post, beam.y)
		anchor = anchor.duplicate()
		anchor["part"] = part if portal else "door"
		var made: Array = [anchor]
		for tail: String in areas:
			var area := areas[tail]
			var source := HouseKitParts.row_at(rows, bay, tail)
			if source.is_empty() or area.size.x <= HouseKitParts.LEAST or area.size.y <= HouseKitParts.LEAST:
				continue
			made.append(_fitted_row(source, anchor, area))
			var plinth := HouseKitParts.row_at(rows, bay, tail + "/plinth")
			if is_zero_approx(area.position.y) and not plinth.is_empty():
				var deep := HouseKitParts.point(plinth, "size").y
				var low := HouseKitParts.point(plinth, "origin").y - foot.y - deep * 0.5
				made.append(_fitted_row(plinth, anchor, Rect2(area.position.x, low, area.size.x, deep)))
		fitted[home] = made
	return fitted


static func _doorway_areas(half: float, top: float, way: AABB, post: float, beam: float) -> Dictionary[String, Rect2]:
	var left := way.position.x
	var right := way.end.x
	var head := way.end.y + beam
	return {
		"jamb-left": Rect2(left - post, 0.0, post, head),
		"jamb-right": Rect2(right, 0.0, post, head),
		"lintel": Rect2(left, way.end.y, right - left, beam),
		"field-left": Rect2(-half, 0.0, left - post + half, top),
		"field-right": Rect2(right + post, 0.0, half - right - post, top),
		"field-head": Rect2(left - post, head, right - left + post * 2.0, top - head),
	}


static func _portal_areas(half: float, top: float, way: AABB) -> Dictionary[String, Rect2]:
	return {
		"jamb-left": Rect2(-half, 0.0, way.position.x + half, top),
		"jamb-right": Rect2(way.end.x, 0.0, half - way.end.x, top),
		"lintel": Rect2(way.position.x, way.end.y, way.size.x, top - way.end.y),
	}


static func _fitted_row(row: Dictionary, anchor: Dictionary, area: Rect2) -> Dictionary:
	var turn := HouseKitParts.turn_of(anchor)
	var foot := HouseKitParts.point(anchor, "origin")
	var out := (turn.inverse() * (HouseKitParts.point(row, "origin") - foot)).z
	var at := foot + turn * Vector3(area.get_center().x, area.get_center().y, out)
	var made := row.duplicate()
	made["origin"] = [at.x, at.y, at.z]
	made["size"] = [area.size.x, area.size.y, HouseKitParts.point(row, "size").z]
	return made


static func storey_openings(catalogue: MapCatalogue, room: String) -> Array[AABB]:
	var openings: Array[AABB] = []
	if catalogue == null or not WayRecords.ours(catalogue):
		return openings
	var dims := catalogue.layout.dims_of(room) if catalogue.layout != null else Vector2.ONE
	for side: String in Grid.SIDES:
		if HouseDoor.kept_from_outside(catalogue, room, side):
			continue
		var face := HouseDoor.entry_face(catalogue, room, side)
		var window := TypedRead.dict(face, "window")
		var size := Vector2(TypedRead.num(window, "width"), TypedRead.num(window, "height"))
		if size.x > 0.0 and size.y > 0.0:
			var pose := WayObject.window_transform(face)
			pose.origin *= Vector3(dims.x, 1.0, dims.y)
			openings.append(pose * AABB(Vector3(-size.x * 0.5, 0, -1), Vector3(size.x, size.y, 2)))
	return openings


static func roofs_over(roof: MapRoof, anchor_id: String) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	return none if BuildingIndex.resolved(roof.map_catalogue, "crowns").has(anchor_id) else HouseKitRoofs.over(roof)


static func build(roof: MapRoof, anchor_id: String) -> bool:
	var over := roofs_over(roof, anchor_id)
	var targets := plans_on(roof, anchor_id, over)
	roof.is_ceiling = over.is_empty() and not targets.is_empty() and TypedRead.flag(TypedRead.dict(targets[0], "crown"), WholeHouse.OPEN_ROOF)
	var drawn := not targets.is_empty() and draw_plans(roof, HouseKitRoofs.block_of(over, anchor_id), targets)
	HouseKitRoofs.keep_true(roof, over)
	return drawn and not leaves_cells(roof, targets)


static func plans_on(roof: MapRoof, anchor_id: String, over: Array[Dictionary]) -> Array[Dictionary]:
	var targets := (over if not over.is_empty() else crowns_on(roof, anchor_id)).duplicate()
	targets.append_array(bodies_beside(roof, anchor_id, over, targets))
	if leaves_cells(roof, targets):
		for target: Dictionary in targets:
			target[BESIDE] = true
	return targets


static func annex_of(anchor_id: String) -> Array:
	return TypedRead.arr(TypedRead.dict(BuildingIndex.tower_bodies(), anchor_id), "annex")


static func draw_annex(roof: MapRoof, anchor_id: String) -> void:
	var rows := annex_of(anchor_id)
	if rows.is_empty():
		return
	var plan: Array[Dictionary] = [{"crown": {"rooms": [anchor_id], "family": "castle", "placements": rows}, "shift": Vector3.ZERO}]
	var holder := Node3D.new()
	holder.name = ANNEX
	roof.add_child(holder)
	for node: MeshInstance3D in HouseDraft.ready_for(null, anchor_id, HouseDraft.used_by(roof, plan), true).pour.nodes():
		PieceSurfaces.dress(node, {&"house_shade": shade_of(anchor_id)})
		holder.add_child(node)
		roof.pieces.append(node)
		roof.labels.append(ANNEX)
		roof.annex_stands = roof.annex_stands or node.has_meta(MapRoof.STANDS_WALL)


static func bodies_beside(roof: MapRoof, anchor_id: String, over: Array[Dictionary], primary: Array[Dictionary]) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if roof.anchor_id != anchor_id or roof.rooms.size() != roof.cells.size() or roof.rooms.size() < 2 \
			or BuildingIndex.resolved(roof.map_catalogue, "crowns").has(anchor_id):
		return found
	var drawn: Dictionary[String, bool] = {}
	var lidded := TypedRead.dict(TypedRead.dict(over[0], "crown"), "at") if not over.is_empty() else {}
	if not lidded.is_empty():
		for room: String in lidded:
			drawn[room] = true
	elif not over.is_empty():
		for cell: Vector3i in roof.covered_cells:
			drawn[roof.rooms[roof.cells.find(cell)]] = true
	else:
		for target: Dictionary in primary:
			for room: String in TypedRead.arr(TypedRead.dict(target, "crown"), "rooms"):
				drawn[room] = true
	var shown: Dictionary[String, bool] = {}
	for target: Dictionary in primary:
		not_yet_shown(TypedRead.arr(TypedRead.dict(target, "crown"), "placements"), shown)
	var towers := BuildingIndex.tower_bodies()
	var anchor := roof.cells[roof.rooms.find(anchor_id)]
	for i: int in roof.rooms.size():
		var room := roof.rooms[i]
		var tower := TypedRead.dict(towers, room)
		if drawn.has(room) or TypedRead.arr(tower, "placements").is_empty():
			continue
		drawn[room] = true
		var shift := MapRoof.offset(roof.cells[i] - anchor)
		if not lidded.is_empty() and TypedRead.flag(TypedRead.dict(over[0], "crown"), "true_size"):
			var layout := roof.map_catalogue.layout
			var from_origin := layout.centre_of(room) - Vector2(anchor.x, anchor.y) - LidPlacement.drawn_over(layout, roof.rooms, roof.cells, anchor).position
			shift = Vector3(from_origin.x * Grid.SIZE, shift.y, -from_origin.y * Grid.SIZE)
		var body := shut_plan(roof.map_catalogue, TowerWays.opened(roof.map_catalogue, tower), house_under(roof, anchor_id))
		var own := body.merged({"placements": not_yet_shown(TypedRead.arr(body, "placements"), shown)}, true)
		found.append({"crown": own, "shift": shift, BESIDE: true, "body_of": room, WALLED: walls_a_room(body)})
		var annex := TypedRead.arr(tower, "annex")
		if room != anchor_id and not annex.is_empty():
			found.append({"crown": {"rooms": [room], "family": "castle", "placements": annex}, "shift": shift, BESIDE: true, "body_of": room})
	return found


static func not_yet_shown(rows: Array, shown: Dictionary[String, bool]) -> Array:
	var fresh := rows.filter(func(row: Variant) -> bool: return not shown.has(TypedRead.text(TypedRead.dict_of(row), "of")))
	for row: Variant in fresh:
		var of := TypedRead.text(TypedRead.dict_of(row), "of")
		if not of.is_empty():
			shown[of] = true
	return fresh


static func leaves_cells(roof: MapRoof, targets: Array[Dictionary]) -> bool:
	if targets.is_empty() or roof.rooms.size() != roof.cells.size() or roof.rooms.size() < 2:
		return false
	var towers := BuildingIndex.tower_bodies()
	var bodied: Dictionary[String, bool] = {}
	for target: Dictionary in targets:
		var crown := TypedRead.dict(target, "crown")
		var room := TypedRead.text(target, "body_of", roof.anchor_id)
		if not target.has("body_of") and crown != TowerWays.opened(roof.map_catalogue, TypedRead.dict(towers, roof.anchor_id)) \
				and TypedRead.arr(crown, "placements") != TypedRead.arr(TypedRead.dict(towers, roof.anchor_id), "annex"):
			return false
		bodied[room] = true
	return roof.covered_cells.any(func(cell: Vector3i) -> bool: return not bodied.has(roof.rooms[roof.cells.find(cell)]))


static func crowns_on(roof: MapRoof, anchor_id: String) -> Array[Dictionary]:
	var crowns := BuildingIndex.resolved(roof.map_catalogue, "crowns")
	var targets: Array[Dictionary] = []
	if crowns.has(anchor_id):
		targets.append({"crown": TypedRead.dict(crowns, anchor_id), "shift": Vector3.ZERO})
	else:
		var roof_plan := TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(ROOF_CROWNS_PATH)), "crowns"), anchor_id)
		if not roof_plan.is_empty() and roof.map_catalogue != null and roof.anchor_id == anchor_id and roof.rooms.size() == 1 and roof.rooms[0] == anchor_id \
				and roof.cells.size() == 1 and roof.covered_cells.size() == 1 and not roof.dug_in and not roof.model_over and roof.named_model.is_empty() \
				and TypedRead.arr(roof_plan, "rooms") == [anchor_id] and not TypedRead.arr(roof_plan, "placements").is_empty() \
				and HouseKitRoofs.fits(roof.map_catalogue.layout, anchor_id, roof_plan):
			targets.append({"crown": roof_plan, "shift": Vector3.ZERO})
			return targets
		var tower := TypedRead.dict(BuildingIndex.tower_bodies(), anchor_id)
		if roof.anchor_id == anchor_id and not TypedRead.arr(tower, "placements").is_empty():
			targets.append({"crown": TowerWays.opened(roof.map_catalogue, tower), "shift": Vector3.ZERO})
			return targets
		var legacy: Dictionary = JsonFile.fixed(FORNOST_PATH)
		var outside := TypedRead.dict(legacy, "crowns")
		var used: Dictionary[String, bool] = {}
		if not roof.rooms.is_empty() and roof.rooms.size() == roof.cells.size():
			var anchor_cell: Vector3i = roof.cells[maxi(roof.rooms.find(anchor_id), 0)]
			for i: int in roof.rooms.size():
				var rid: String = roof.rooms[i]
				if used.has(rid) or not outside.has(rid):
					continue
				var crown := TypedRead.dict(outside, rid)
				for member: String in TypedRead.arr(crown, "rooms"):
					used[member] = true
				var delta: Vector3i = roof.cells[i] - anchor_cell
				var shift := Vector3(float(delta.x) * Grid.SIZE, 0.0, -float(delta.y) * Grid.SIZE)
				targets.append(storey_target(roof.map_catalogue, crown, shift))
		elif outside.has(anchor_id):
			targets.append(storey_target(roof.map_catalogue, TypedRead.dict(outside, anchor_id), Vector3.ZERO))
	for target: Dictionary in targets:
		target["crown"] = shut_plan(roof.map_catalogue, TypedRead.dict(target, "crown"), house_under(roof, anchor_id))
	return targets


static func house_under(roof: MapRoof, anchor_id: String) -> Array:
	if roof.rooms.is_empty():
		return [anchor_id]
	return roof.rooms


static func shut_plan(catalogue: MapCatalogue, crown: Dictionary, rooms: Array) -> Dictionary:
	var board := TypedRead.arr(crown, "board")
	if board.is_empty() or not unknown_under(catalogue, rooms):
		return crown
	return crown.merged({"placements": TypedRead.arr(crown, "placements") + board}, true)


static func unknown_under(catalogue: MapCatalogue, rooms: Array) -> bool:
	return catalogue != null and rooms.any(func(room: String) -> bool: return HouseWays.inside_unknown(catalogue, room))


static func boarded(catalogue: MapCatalogue, rooms: Array) -> bool:
	if not unknown_under(catalogue, rooms):
		return false
	var planned := BuildingIndex.resolved(catalogue, "crowns")
	var fornost := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(FORNOST_PATH)), "crowns")
	return rooms.any(func(room: String) -> bool:
		return not TypedRead.arr(TypedRead.dict(planned if planned.has(room) else fornost, room), "board").is_empty() \
				or not TypedRead.arr(HouseKitRoofs.lid_plan(room), "board").is_empty())


static func ring_plan(design: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(RING_PATH)), design)


static func ring_draft(design: String, edge: String) -> HouseDraft:
	var house := MapRoof.new()
	var draft := HouseDraft.planned(house, edge, [{"crown": ring_plan(design), "shift": Vector3.ZERO}])
	house.free()
	return draft


static func stand_house(holder: Node3D, design: String, centre: Vector3, edge: String,
		stretch: Vector3 = Vector3(0.85, 1.0, 0.85), finish: String = "", ahead: HouseDraft = null) -> void:
	var plan := ring_plan(design)
	if plan.is_empty():
		push_error("Missing ring house design " + design)
		return
	var house := MapRoof.new()
	house.name = "RingHouse"
	house.position = centre
	house.scale = stretch
	if not finish.is_empty():
		plan = plan.duplicate(true)
		for piece: Dictionary in TypedRead.arr(plan, "placements"):
			if TypedRead.text(piece, "part") in ["base_course", "backing", "gable"]:
				piece["material"] = finish
				piece.erase("colour")
	holder.add_child(house)
	house.add_to_group(MapRoof.STANDING_HOUSE)
	house.draft = ahead
	draw_plans(house, edge, [{"crown": plan, "shift": Vector3.ZERO}])
	house.draft = null


static func _vertical_span(p: Dictionary, origin: Vector3) -> Vector2:
	if str(p.get("shape", "box")) == "hull":
		var lo: float = INF
		var hi: float = -INF
		var points_v: Variant = p.get("points")
		if points_v is Array:
			for point_v: Variant in points_v:
				var point: Vector3 = _as_vec3(point_v)
				lo = minf(lo, origin.y + point.y)
				hi = maxf(hi, origin.y + point.y)
		return Vector2(lo, hi)
	var size: Vector3 = _as_vec3(p.get("size"))
	return Vector2(origin.y - size.y * 0.5, origin.y + size.y * 0.5)


static func warm_drawn() -> Array[Dictionary]:
	var doc: Dictionary = JsonFile.fixed(PATH)
	var crowns := TypedRead.dict(doc, "crowns")
	var designs: Dictionary = JsonFile.fixed(RING_PATH)
	var drawn: Array[Dictionary] = []
	for faded: bool in [false, true]:
		var holder := Node3D.new()
		for anchor: String in crowns:
			var roof := MapRoof.new()
			holder.add_child(roof)
			draw_plans(roof, anchor, [{"crown": TypedRead.dict(crowns, anchor), "shift": Vector3.ZERO}])
		for design: String in designs:
			stand_house(holder, design, Vector3.ZERO, design)
		for row: String in TypedRead.dict_of(JsonFile.fixed(StreetRow.ROWS)):
			StreetRow.stand(holder, row, Vector3.ZERO)
		for node: Node in holder.find_children("*", "Node3D", true, false):
			if node is MapRoof:
				(node as MapRoof).set_faded(faded)
		drawn.append({"piece": holder, "bare": true})
	var leaves := Node3D.new()
	for folder: String in PLAN_FOLDERS:
		for file: String in DirAccess.get_files_at(folder):
			if file.get_extension() != "json":
				continue
			var plan: Dictionary = JsonFile.fixed(folder + file)
			for part: Array in plan_parts(plan, Pour.new()):
				if str(part[3]).is_empty():
					continue
				var mesh: Mesh = part[0]
				var material: Material = part[2]
				var leaf := MeshInstance3D.new()
				leaf.mesh = mesh
				leaf.material_override = material
				leaves.add_child(leaf)
	drawn.append({"piece": leaves})
	for faded: bool in [false, true]:
		var portal := PortalIcon.new()
		for path: String in OUTER_FILES:
			for space_id: String in TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(path)), "spaces"):
				build_portal(portal, space_id)
		for file: String in DirAccess.get_files_at(SHELL_FOLDER):
			if file.get_extension() == "json":
				portal.place_shell(SHELL_FOLDER + file, null, "Shell")
		portal.set_faded(faded)
		drawn.append({"piece": portal})
	return drawn


static func frame_of(finish: Dictionary, room: String, side: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(TypedRead.dict(TypedRead.dict(finish, "plan"), "frames"), room), side)


static func frame_out(finish: Dictionary, room: String, side: String) -> float:
	return TypedRead.num(frame_of(finish, room, side), "out")


static func ground_frame(finish: Dictionary, room: String, side: String, window: Dictionary) -> Array:
	var plan := TypedRead.dict(finish, "plan")
	var frame := frame_of(finish, room, side)
	var planned := TypedRead.arr(frame, "way")
	var way: Array = [] if window.is_empty() else TypedRead.arr(window, "at") + [window.get("width"), window.get("height")]
	if frame.is_empty() or way.size() != planned.size():
		return []
	for i: int in way.size():
		if absf(TypedRead.num_of(way[i]) - TypedRead.num_of(planned[i])) > 0.01:
			return []
	var ground := TypedRead.arr(plan, "miniature_ground")
	return TypedRead.arr(frame, "rows").map(func(at: Variant) -> Dictionary: return TypedRead.dict_of(ground[_as_int(at)]))


static func stand_frame(holder: Node3D, finish: Dictionary, rows: Array, centre: Vector3, cuts := HouseKitParts.Cuts.new()) -> void:
	stand_rows(holder, finish, rows, centre, "GroundFrame", cuts)


static func stand_rows(holder: Node3D, finish: Dictionary, rows: Array, centre: Vector3, label: String, cuts := HouseKitParts.Cuts.new()) -> void:
	var offset := TypedRead.arr(finish, "offset")
	var pour := Pour.new(true)
	var shift := centre - Vector3(_as_float(offset[0]), 0.0, -_as_float(offset[1])) * Grid.SIZE
	append_plan({"placements": rows, "family": TypedRead.dict(finish, "plan").get("family", "")}, shift, pour, pour, Panes.new("", false), true,
		HouseKitParts.Stock.new(true, cuts))
	for node: MeshInstance3D in pour.nodes():
		node.name = label
		holder.add_child(node, true)


static func draw_plans(roof: MapRoof, anchor_id: String, targets: Array[Dictionary]) -> bool:
	var holder := Node3D.new()
	holder.name = "HouseKitCrown"
	roof.add_child(holder)
	var draft := HouseDraft.ready_under(roof, anchor_id, targets)
	var pour := draft.pour
	var panes := draft.panes
	var is_old: bool = false
	var wall_top: float = 0.0
	var grounded: bool = false
	roof.stands_walls = false
	roof.walls_room = false
	roof.walled_rooms.clear()
	roof.bodied.clear()
	for entry: Dictionary in targets:
		var src: Dictionary = entry["crown"]
		var beside := TypedRead.flag(entry, BESIDE)
		if beside:
			var room := TypedRead.text(entry, "body_of", roof.anchor_id)
			roof.bodied.append(room)
			if TypedRead.flag(entry, WALLED) or walls_a_room(src):
				roof.walled_rooms.append(room)
		else:
			roof.walls_room = roof.walls_room or walls_a_room(src)
			wall_top = maxf(wall_top, _as_float(src.get("wall_top", 0.0)))
		if not beside and src.has("wall_head"):
			roof.wall_head = TypedRead.dict(src, "wall_head")
		var shift: Vector3 = entry["shift"]
		if src.get("old", false) == true:
			is_old = true
		var rows := TypedRead.arr(src, "placements")
		var ground_crown: bool = rows.any(func(item: Variant) -> bool:
			return TypedRead.flag(TypedRead.dict_of(item), "ground"))
		for item: Variant in ([] if beside else rows):
			if not item is Dictionary:
				continue
			var piece: Dictionary = item
			if not ground_crown and not TypedRead.flag(piece, "ground"):
				continue
			if TypedRead.flag(piece, "ground"):
				grounded = true
			var part: String = str(piece.get("part", ""))
			if part in WALL_BODY_PARTS:
				wall_top = maxf(wall_top, _vertical_span(piece, _as_vec3(piece.get("origin")) + shift).y)
	var bounds := AABB()
	var first: bool = true
	for node: MeshInstance3D in pour.nodes():
		if is_old:
			PieceSurfaces.dress(node, {&"house_age": OLD})
		PieceSurfaces.dress(node, {&"house_shade": shade_of(anchor_id)})
		holder.add_child(node)
		var b: AABB = node.get_aabb()
		bounds = b if first else bounds.merge(b)
		first = false
		roof.pieces.append(node)
		roof.labels.append("HouseKitCrown")
		roof.stands_walls = roof.stands_walls or node.has_meta(MapRoof.STANDS_WALL)
	for at: Vector3 in pour.lanterns:
		roof.glows.append(PropLights.attach_porch(holder, at))
	for entry: Dictionary in targets:
		var crown := TypedRead.dict(entry, "crown")
		var own := TypedRead.arr(crown, "rooms")
		var lived := ChimneySmoke.hearth_of(roof.map_catalogue, house_under(roof, anchor_id) if own.is_empty() else own)
		var laid_at: Vector3 = entry["shift"]
		roof.glows.append_array(ChimneySmoke.of_plan(holder, crown, Transform3D(Basis.IDENTITY, laid_at), lived, anchor_id))
	if not panes.poses.is_empty():
		roof.window_panes = panes.node()
		holder.add_child(roof.window_panes)
	roof.extent = bounds
	if wall_top > 0.0:
		roof.base = wall_top
		roof.fits_wall_top = not grounded
	return true


static func portal_leaf(icon: PortalIcon, src: Dictionary, piece: Dictionary, size: Vector3, pose: Transform3D) -> void:
	for part: Array in leaf_parts(src, piece, size, pose):
		var mesh: Mesh = part[0]
		var hung: Transform3D = part[1]
		var material: Material = part[2]
		var leaf := icon.add_piece(mesh, hung, material, "HouseKitDoor")
		leaf.set_meta(HouseDoor.LEAF, part[3])
		leaf.set_meta(HouseDoor.AXIS, part[4])
		var way := TypedRead.arr(piece, "way")
		if way.size() == 2:
			leaf.set_meta(HouseDoor.OUT, part[5])
			var adopted: Array[MeshInstance3D] = [leaf]
			var catalogue := icon.catalogue_of()
			if catalogue != null:
				HouseDoor.adopt_leaves(catalogue, icon, str(way[0]), str(way[1]), icon.drop_piece, adopted)


static func leaf_count(kind: String, piece: Dictionary, width: float) -> int:
	if not TypedRead.text(piece, "file").is_empty():
		return 1
	return DoorwayOpenings.leaves(kind, width)


static func leaf_parts(src: Dictionary, piece: Dictionary, size: Vector3, pose: Transform3D) -> Array[Array]:
	var made: Array[Array] = []
	var kind := TypedRead.text(src, "leaf_kind")
	if kind in ["", "none"]:
		return made
	var count := leaf_count(kind, piece, size.x)
	var hinge := _as_vec3(piece.get("pivot"))
	var axis := _as_float(piece["axis"])
	var across := pose.basis.x * axis
	for i: int in count:
		var pivot := hinge if i == 0 else hinge + across * size.x
		var centre := pose.origin + across * size.x * ((float(i) + 0.5) / count - 0.5)
		for each: Array in _leaf_meshes(src, piece, Vector3(size.x / count, size.y, size.z), (axis > 0.0) == (i == 0),
				Transform3D(pose.basis, centre - pivot)):
			made.append([each[0], Transform3D(Basis.IDENTITY, pivot), HouseScans.material_for(str(each[1]), str(each[2])), str(piece["key"]),
				Vector3.UP * (axis if i == 0 else -axis), pose.basis.z])
	return made


static func is_plan(path: String) -> bool:
	for folder: String in PLAN_FOLDERS:
		if path.begins_with(folder):
			return true
	return false


static func is_shell(path: String) -> bool:
	return path.begins_with(SHELL_FOLDER)


static func plan_foot(plan: Dictionary) -> Vector3:
	return _as_vec3(plan.get("door_foot"))


static func plan_box(plan: Dictionary) -> AABB:
	return AABB(_as_vec3(plan.get("low")), _as_vec3(plan.get("size")))


static func plan_walls(plan: Dictionary) -> Array[Dictionary]:
	var walls := plan.duplicate()
	walls["placements"] = TypedRead.arr(plan, "placements").filter(func(row: Variant) -> bool:
		return TypedRead.text(TypedRead.dict_of(row), "part") != "door_leaf")
	return [{"crown": walls, "shift": Vector3.ZERO}]


static func plan_parts(plan: Dictionary, pour: Pour) -> Array[Array]:
	var made: Array[Array] = []
	for row_v: Variant in TypedRead.arr(plan, "placements"):
		var row := TypedRead.dict_of(row_v)
		if TypedRead.text(row, "part") == "door_leaf":
			var turn := Basis(Vector3.UP, deg_to_rad(_as_float(row.get("yaw"))))
			made.append_array(leaf_parts(plan, row, _as_vec3(row.get("size")), Transform3D(turn, _as_vec3(row.get("origin")))))
	for leaf: Array in made:
		var mesh: Mesh = leaf[0]
		ModelMeshes.mark(mesh, pour.waits)
	for key: String in pour.kinds:
		var mesh := pour.mesh_of(key)
		if mesh.get_surface_count() > 0:
			made.append([mesh, Transform3D.IDENTITY, pour.material_of(key), ""])
	return made


static func _leaf_meshes(src: Dictionary, piece: Dictionary, size: Vector3, hinge_left: bool, pose: Transform3D) -> Array[Array]:
	var pour := Pour.new()
	var kind := TypedRead.text(piece, "material")
	var colour := TypedRead.text(piece, "colour")
	KitLoad.open_scope()
	var laid := HouseKitParts.leaf(piece, size, hinge_left, HouseKitParts.kit_of(src))
	pour.waits = KitLoad.close_scope()
	var keys: Array[String] = []
	if laid.is_empty():
		_append_box(pour.tool_of(kind, colour), size, pose)
		keys.append(pour.key_of(kind, colour))
	else:
		var disc := HouseKitParts.disc(laid)
		if disc != null:
			disc.material = kind
			disc.colour = colour
			laid.append(disc)
		for each: HouseKitParts.Laid in laid:
			each.vertices = pose * each.vertices
			each.normals = Transform3D(pose.basis, Vector3.ZERO) * each.normals
			pour.lay(each)
			var key := pour.key_of(each.material, each.colour)
			if not keys.has(key):
				keys.append(key)
		if disc == null:
			_append_box(pour.tool_of(kind, colour, pour.far), size, pose)
		if not keys.has(pour.key_of(kind, colour)):
			keys.append(pour.key_of(kind, colour))
	for key: String in _mount_fittings(pour, piece, size, hinge_left, pose):
		if not keys.has(key):
			keys.append(key)
	var made: Array[Array] = []
	for key: String in keys:
		made.append([pour.mesh_of(key), pour.kinds[key][0], pour.kinds[key][1]])
	return made


static func _mount_fittings(pour: Pour, piece: Dictionary, size: Vector3, hinge_left: bool, pose: Transform3D) -> Array[String]:
	var keys: Array[String] = []
	for each: Variant in TypedRead.arr(piece, "fittings"):
		var row := TypedRead.dict_of(each)
		var stuff := fitting_stuff(row, piece)
		var held: Dictionary[String, SurfaceTool] = pour.only_near if TypedRead.flag(row, "near") else pour.tools
		_append_box(pour.tool_of(stuff[0], stuff[1], held), _as_vec3(row.get("size")), pose * fitting_pose(row, size.x, hinge_left))
		var key := pour.key_of(stuff[0], stuff[1])
		if not keys.has(key):
			keys.append(key)
	return keys


static func slab_finish(row: Dictionary) -> Dictionary:
	var space_id := WayObject.model_space(row)
	var plan := {} if space_id.is_empty() else portal_plan(space_id, TypedRead.text(row, "key"))
	if TypedRead.text(plan, "leaf_kind") != "slab":
		return {}
	var faces := TypedRead.dict(row, "faces")
	for each: Variant in TypedRead.arr(plan, "placements"):
		var piece := TypedRead.dict_of(each)
		if TypedRead.text(piece, "part") != "door_leaf" or TypedRead.text(piece, "file").is_empty():
			continue
		for key: String in faces:
			var face := TypedRead.dict(faces, key)
			if TypedRead.arr(piece, "way") == [TypedRead.text(face, "room"), TypedRead.text(face, "dir")]:
				return piece
	return {}


static func slab_parts(finish: Dictionary) -> Array[Array]:
	return _leaf_meshes({}, finish, _as_vec3(finish.get("size")), true, Transform3D.IDENTITY)


static func portal_fits(src: Dictionary, row: Dictionary, space_id: String, catalogue: MapCatalogue) -> bool:
	if not src.has("way") or row.get("key") != src["way"] or WayObject.model_space(row) != space_id or not WayRecords.shuts(row):
		return false
	if TypedRead.text(TypedRead.dict(row, "leaf"), "kind") != src["leaf_kind"]:
		return false
	var panels := TypedRead.arr(src, "placements").filter(func(p: Dictionary) -> bool: return p.get("part") == "door_leaf")
	if panels.size() != 1:
		return false
	var planned := TypedRead.arr(src, "way_opening") if src.has("way_opening") else TypedRead.arr(TypedRead.dict_of(panels[0]), "size")
	var faces := TypedRead.dict(row, "faces")
	var inside := false
	for key: String in faces:
		var face := TypedRead.dict(faces, key)
		if TypedRead.arr(src, "rooms").has(face.get("room")):
			inside = face.get("dir") == src["door_side"] and TypedRead.flag(face, "exit")
		var opening := WayObject.opening_of(row, key, catalogue)
		if not is_equal_approx(TypedRead.num_of(planned[0]), _as_float(opening.get("width"))) or not is_equal_approx(TypedRead.num_of(planned[1]), _as_float(opening.get("height"))):
			return false
	return inside and faces.size() == 2


const GEM_LOD: float = 0.5
static func gem_draft(kept: Dictionary, space_id: String) -> HouseDraft:
	if not kept.has(space_id):
		var src := gem_plan(space_id)
		if src.is_empty():
			return null
		var made := HouseDraft.new(space_id, plan_walls(src), false)
		made.lay_scale = GEM_LOD
		made.meshes_ahead = true
		kept[space_id] = made
	return kept[space_id]


static func warm_gems(kept: Dictionary, spaces: Array[String], until: int) -> Array[String]:
	var left: Array[String] = []
	for space_id: String in spaces:
		var draft := gem_draft(kept, space_id)
		if draft != null and not draft.step(until):
			left.append(space_id)
	return left


static func gem_ids() -> Array[String]:
	var found: Array[String] = []
	for path: String in OUTER_FILES:
		var spaces := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(path)), "spaces")
		for key: String in spaces:
			if not key.contains("|") and TypedRead.flag(TypedRead.dict(spaces, key), "gem"):
				found.append(key)
	return found


class Hang:
	extends Node3D

	const BUDGET: StringName = &"gem.hang"
	var draft: HouseDraft
	var aged: bool = false

	func start(held: HouseDraft, old: bool) -> void:
		draft = held
		aged = old
		set_process(not _hung())

	func _process(_delta: float) -> void:
		var began: int = Time.get_ticks_usec()
		if _hung():
			set_process(false)
		FrameBudget.charge(BUDGET, Time.get_ticks_usec() - began)

	func _hung() -> bool:
		if not draft.step(Time.get_ticks_usec() + FrameBudget.left_now(BUDGET)):
			return false
		for node: MeshInstance3D in draft.pour.nodes():
			if aged:
				PieceSurfaces.dress(node, {&"house_age": HouseKitCrown.OLD})
			add_child(node)
		return true


static func stand_gem(kept: Dictionary, space_id: String) -> Node3D:
	var src := gem_plan(space_id)
	if src.is_empty():
		return null
	var holder := Hang.new()
	holder.name = "Fort"
	holder.start(gem_draft(kept, space_id), TypedRead.flag(src, "old"))
	return holder


static func plan_foot_depth(src: Dictionary) -> float:
	var deep := 0.0
	for item: Variant in TypedRead.arr(src, "placements"):
		var row := TypedRead.dict_of(item)
		if TypedRead.text(row, "part") != "plinth":
			continue
		var origin := _as_vec3(row.get("origin"))
		var size := _as_vec3(row.get("size"))
		deep = maxf(deep, size.y * 0.5 - origin.y)
	return deep


static func sink_plan_foot(icon: PortalIcon, depth: float) -> void:
	for child: Node in icon.get_children():
		if child is MeshInstance3D and Placement.is_foot(child) and child.has_meta(PLAN_FOOT_META):
			var node := child as MeshInstance3D
			var built := _as_float(node.get_meta(PLAN_FOOT_META))
			if depth > built:
				node.mesh = _deepened(node.mesh as ArrayMesh, depth / built)
				node.set_meta(PLAN_FOOT_META, depth)


static func _deepened(built: ArrayMesh, factor: float) -> ArrayMesh:
	var made := ArrayMesh.new()
	for surface: int in built.get_surface_count():
		var arrays := GpuReadback.arrays(built, surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in points.size():
			if points[i].y < 0.0:
				points[i].y *= factor
		arrays[Mesh.ARRAY_VERTEX] = points
		var levels := GpuReadback.held_levels(built, surface)
		if levels.is_empty():
			GpuReadback.add_held(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
		else:
			GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, arrays, [], levels)
	ModelMeshes.mark(made, KitLoad.paths_of(built))
	return made


static func _place_props(icon: PortalIcon, src: Dictionary) -> void:
	for prop: Variant in TypedRead.arr(src, "props"):
		if not prop is Dictionary:
			continue
		var row: Dictionary = prop
		var at: Array = TypedRead.arr(row, "at")
		var shift := Vector2(_as_float(at[0]), _as_float(at[1])) if at.size() >= 2 else Vector2.ZERO
		icon.place_model(TypedRead.text(row, "model"), TypedRead.num(row, "across"), TypedRead.num(row, "deep"),
			TypedRead.num(row, "tall"), 0.0, false, "Prop", shift, false)


static func await_parts(holder: Node3D, waits: PackedStringArray) -> void:
	var held := MeshInstance3D.new()
	held.mesh = ArrayMesh.new()
	ModelMeshes.mark(held.mesh, waits)
	holder.add_child(held)

static func portal_source(catalogue: MapCatalogue, space_id: String, way: Dictionary, whole: bool) -> Dictionary:
	var room := TypedRead.text(way, "room")
	var dir := TypedRead.text(way, "dir")
	var src := portal_plan(space_id, "%s:%s" % [room, dir], whole)
	if src.has("way") and catalogue != null and not portal_fits(src, WayRecords.side_row(catalogue, room, dir), space_id, catalogue):
		return {}
	return shut_bays(catalogue, src)


static func hang_leaves(icon: PortalIcon, src: Dictionary) -> bool:
	var found := false
	for piece: Dictionary in TypedRead.arr(src, "placements"):
		if piece.get("part") != "door_leaf":
			continue
		found = true
		var size := _as_vec3(piece.get("size"))
		if size.x > 0.001 and size.y > 0.001 and size.z > 0.001:
			portal_leaf(icon, src, piece, size, piece_pose(piece, Vector3.ZERO))
	return found


static func build_portal(icon: PortalIcon, space_id: String) -> bool:
	var src := portal_source(icon.catalogue_of(), space_id, icon.way_in(), icon.kind != PortalIcon.WAYMARK)
	if src.is_empty():
		return false
	var walled := not hang_leaves(icon, src) and src.has("way")
	var draft := HouseDraft.portal_ready(icon.take_portal_ahead(), space_id, src)
	var body := draft.pour
	var foot := draft.foot
	var panes := draft.panes
	if body.kinds.is_empty() and body.waits.is_empty():
		return false
	var is_old: bool = src.get("old", false) == true
	for mkey: String in body.kinds:
		var mesh := body.mesh_of(mkey)
		if mesh.get_surface_count() == 0:
			continue
		var node: MeshInstance3D = icon.add_piece(mesh, Transform3D.IDENTITY, body.material_of(mkey), "HouseKit")
		DrawReach.cast(node)
		if is_old:
			PieceSurfaces.dress(node, {&"house_age": OLD})
	var sunk := plan_foot_depth(src)
	for mkey: String in foot.kinds:
		var mesh := foot.mesh_of(mkey)
		if mesh.get_surface_count() == 0:
			continue
		var plinth := MeshInstance3D.new()
		plinth.name = Placement.FOOT
		plinth.mesh = mesh
		plinth.material_override = foot.material_of(mkey)
		plinth.set_meta("opaque_material", foot.material_of(mkey))
		plinth.set_meta("label", Placement.FOOT)
		DrawReach.cast(plinth)
		if is_old:
			PieceSurfaces.dress(plinth, {&"house_age": OLD})
		icon.add_child(plinth)
		if sunk > 0.0:
			plinth.set_meta(PLAN_FOOT_META, sunk)
			icon.set_meta(PLAN_FOOT_META, sunk)
	icon.add_glass(panes, Transform3D.IDENTITY)
	icon.glows.append_array(ChimneySmoke.of_plan(icon, src, Transform3D.IDENTITY, icon.hearth(), space_id))
	_place_props(icon, src)
	if walled or src.get("lamp", true) == false:
		icon.set_meta(NO_LAMP_META, true)
	if src.has("door_foot"):
		icon.set_meta(DOOR_SIDE_META, TypedRead.text(src, "door_side"))
		icon.set_meta(DOOR_FOOT_META, _as_vec3(src.get("door_foot")))
		PorchLantern.mark(icon, space_id)
	if not body.waits.is_empty():
		await_parts(icon, body.waits)
	return true
