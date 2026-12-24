class_name HouseKitCrown
extends RefCounted

const PATH: String = "res://data/house_kit/bree_crowns.json"
const MASSING_PATH: String = "res://data/house_kit/small_massing.json"
const FORNOST_PATH: String = "res://data/house_kit/fornost_crowns.json"
const STREETS_PATH := "res://data/house_kit/street_widths.json"
const RING_PATH := "res://data/house_kit/ring_houses.json"
const OUTER_PATH: String = "res://data/house_kit/outer_crowns.json"
const PLAIN_FOLDER: String = "res://data/house_kit/plain/"
const PLOT_FOLDER: String = "res://data/house_kit/plots/"
const SHELL_FOLDER: String = "res://data/house_kit/shells/"
const MATERIALS_PATH: String = "res://data/house_kit/materials.json"
const DOOR_SIDE_META: StringName = &"house_kit_door_side"
const DOOR_FOOT_META: StringName = &"house_kit_door_foot"
const RELIEF_SHADER: Shader = preload("res://src/runtime/houses/shaders/house_relief.gdshader")
const BOARDS: Dictionary[String, Texture2D] = {"prancing_pony": preload("res://assets/house_parts/sign-prancing-pony.webp")}
const WINDOW_SHADER: Shader = preload("res://src/runtime/world/shaders/window_glow.gdshader")
const ALBEDO_PATH: String = "res://assets/house_materials/house_albedo_height.webp"
const NORMAL_PATH: String = "res://assets/house_materials/house_normal_rough.webp"
const PIECE_SLOTS: Array[String] = ["base", "outer", "frame"]
const PROUD: float = 0.46
const GOLDEN: float = 0.6180339887498949
const LAP: float = 0.01
const LAP_STEP: float = 0.016
const WALL_BODY_PARTS: Array[String] = [
	"wall", "wall_half", "base_course", "ashlar", "ashlar_half", "ashlar_end",
	"pier_corner", "pier_wall", "pier_inner",
]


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


static func town_plans(map_data: MapCatalogue, space: StringName) -> Dictionary:
	var plans := town_crowns(space).duplicate()
	var owned: Dictionary[String, bool] = {}
	for anchor: String in plans:
		for room: Variant in TypedRead.arr(TypedRead.dict(plans, anchor), "rooms"):
			owned[TypedRead.text_of(room)] = true
	var layout := map_data.layout
	var massed := TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(MASSING_PATH)), "spaces"), str(space))
	for room: String in massed:
		if not owned.has(room) and layout.rooms.has(room):
			plans[room] = TypedRead.dict(massed, room)
			owned[room] = true
	for row: Variant in BakedEdges.plots_on(map_data):
		var plot := TypedRead.dict_of(row)
		var rooms := TypedRead.arr(plot, "rooms")
		if rooms.is_empty() or owned.has(TypedRead.text_of(rooms[0])) or not layout.rooms.has(TypedRead.text_of(rooms[0])):
			continue
		if not SpaceRead.within(layout, layout.frame_of(TypedRead.text_of(rooms[0])), space):
			continue
		var design := TypedRead.dict_of(JsonFile.fixed(PLOT_FOLDER + TypedRead.text(plot, "design") + ".json"))
		if TypedRead.dict(design, "small").is_empty():
			continue
		var plan := stood_on(rooms, design)
		if not plan.is_empty():
			plans[TypedRead.text_of(rooms[0])] = plan
	return plans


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


static func gate_model(edge: String) -> Dictionary:
	var doc: Dictionary = JsonFile.fixed(PATH)
	return TypedRead.dict(TypedRead.dict(doc, "gate_models"), edge)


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


static func _outer_spaces() -> Dictionary:
	var raw: Variant = JsonFile.fixed(OUTER_PATH)
	if raw is Dictionary:
		var root: Dictionary = raw
		var table: Variant = root.get("spaces")
		if table is Dictionary:
			var d: Dictionary = table
			return d
	return {}


static func portal_plan(space_id: String) -> Dictionary:
	return TypedRead.dict(_outer_spaces(), space_id)


static func has_space(space_id: String) -> bool:
	return _outer_spaces().has(space_id)


static func _spec_doc() -> Dictionary:
	var raw: Variant = JsonFile.fixed(MATERIALS_PATH)
	if raw is Dictionary:
		var d: Dictionary = raw
		return d
	return {}


static func _layer_index_of(spec: Dictionary, layer_name: String) -> int:
	var layers_v: Variant = spec.get("layers")
	if layers_v is Array:
		var layers: Array = layers_v
		for i: int in range(layers.size()):
			var item: Variant = layers[i]
			if item is Dictionary:
				var d: Dictionary = item
				if str(d.get("id", "")) == layer_name:
					return i
	return -1


static func material_layer(kind: String) -> int:
	var spec := _spec_doc()
	var entry := TypedRead.dict(TypedRead.dict(spec, "materials"), kind)
	return _layer_index_of(spec, TypedRead.text(entry, "layer"))


static func albedo_atlas() -> TextureLayered:
	return MaterialLibrary.texture_layers(ALBEDO_PATH)


static func material_for(kind: String, painted: String = "", shader: Shader = RELIEF_SHADER) -> Material:
	var spec: Dictionary = _spec_doc()
	var table_v: Variant = spec.get("materials")
	var entry: Dictionary = {}
	if table_v is Dictionary:
		var table: Dictionary = table_v
		var ev: Variant = table.get(kind)
		if ev is Dictionary:
			entry = ev
	var layer_name: String = str(entry.get("layer", ""))
	var layer_idx: int = _layer_index_of(spec, layer_name)
	if layer_idx >= 0:
		var albedo := MaterialLibrary.texture_layers(ALBEDO_PATH)
		var normals := MaterialLibrary.texture_layers(NORMAL_PATH)
		if albedo != null and normals != null:
			var mat: ShaderMaterial = MaterialLibrary.shaded(shader).duplicate() as ShaderMaterial
			mat.set_shader_parameter("albedo_height", albedo)
			mat.set_shader_parameter("normal_rough", normals)
			mat.set_shader_parameter("layer", float(layer_idx))
			mat.set_shader_parameter("metres", _as_float(entry.get("metres", 2.0), 2.0))
			var base_tint := Color(str(entry.get("tint", "ffffff")))
			var tint: Color = Color(painted) if not painted.is_empty() else base_tint
			tint *= TypedRead.num(entry, "gain", 1.0)
			mat.set_shader_parameter("tint", tint)
			mat.set_shader_parameter("rough", _as_float(entry.get("rough", 0.9), 0.9))
			mat.set_shader_parameter("bump", _as_float(entry.get("bump", 1.0), 1.0))
			mat.set_shader_parameter("painted_coat", _as_float(entry.get("coat")) if not painted.is_empty() else 0.0)
			return mat
	if BOARDS.has(kind):
		return MaterialLibrary.textured(kind, BOARDS[kind])
	var col_str: String = painted if not painted.is_empty() else str(entry.get("colour", entry.get("tint", "8a857c")))
	return MaterialLibrary.standard(Color(col_str), _as_float(entry.get("rough", 1.0), 1.0), 0, _as_float(entry.get("metal", 0.0)))


static func piece_finish(mesh: Mesh) -> Dictionary:
	var said: Material = mesh.surface_get_material(0) if mesh != null and mesh.get_surface_count() > 0 else null
	return TypedRead.dict(TypedRead.dict(_spec_doc(), "pieces"), said.resource_name) if said != null else {}


static func piece_material(mesh: Mesh, turns: bool = false) -> ShaderMaterial:
	var finish := piece_finish(mesh)
	if finish.is_empty():
		return null
	var values: Dictionary = {}
	for slot: String in PIECE_SLOTS:
		var worn := TypedRead.dict(finish, slot)
		if worn.is_empty():
			continue
		var scan := material_for(TypedRead.text(worn, "material"), TypedRead.text(worn, "colour"), Palette.HOUSE_WALL) as ShaderMaterial
		if scan == null:
			return null
		if values.is_empty():
			for field: String in ["albedo_height", "normal_rough", "layer", "metres", "tint", "rough", "bump", "painted_coat"]:
				values[field] = scan.get_shader_parameter(field)
			continue
		for field: String in ["layer", "metres", "bump", "rough", "tint"]:
			values["%s_%s" % [slot, field]] = scan.get_shader_parameter(field)
		values[slot + "_paint"] = scan.get_shader_parameter("painted_coat")
	values["piece"] = true
	values["piece_turns"] = turns
	return MaterialLibrary.shaded_with(RELIEF_SHADER, values)


static func mean_tone(kind: String, painted: String = "") -> Color:
	var spec := _spec_doc()
	var entry := TypedRead.dict(TypedRead.dict(spec, "materials"), kind)
	var layer := _layer_index_of(spec, TypedRead.text(entry, "layer"))
	if layer < 0:
		return Color(painted if not painted.is_empty() else TypedRead.text(entry, "colour", TypedRead.text(entry, "tint", "8a857c")))
	var tint := Color(painted if not painted.is_empty() else TypedRead.text(entry, "tint", "ffffff")).srgb_to_linear()
	var mean := Color(TypedRead.text(TypedRead.dict_of(TypedRead.arr(spec, "layers")[layer]), "mean")).srgb_to_linear()
	if not painted.is_empty():
		var grain := lerpf(mean.r * 0.299 + mean.g * 0.587 + mean.b * 0.114, 0.78, 0.5)
		mean = mean.lerp(Color(grain, grain, grain), TypedRead.num(entry, "coat"))
	return (mean * tint).linear_to_srgb()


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


static func _append_hull(tool: SurfaceTool, points_v: Variant, faces_v: Variant, xform: Transform3D, fall: Dictionary = {}) -> void:
	if not points_v is Array or not faces_v is Array:
		return
	var points_arr: Array = points_v
	var at: Array[Vector3] = []
	for pv: Variant in points_arr:
		at.append(_as_vec3(pv))
	var faces: Array = faces_v
	_hull_faces(tool, at, faces, xform, 0.0, fall)


static func _hull_faces(tool: SurfaceTool, at: Array[Vector3], faces_arr: Array, xform: Transform3D, cap_length: float, fall: Dictionary = {}) -> void:
	if at.is_empty():
		return
	var centre := Vector3.ZERO
	for pt: Vector3 in at:
		centre += pt
	centre /= float(at.size())
	var ties := maxf(1.0, roundf(cap_length / 0.92))
	var basis: Basis = xform.basis
	for fv: Variant in faces_arr:
		if not fv is Array:
			continue
		var face: Array = fv
		if face.size() < 3:
			continue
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
			for pt: Vector3 in [first, c if outward else b, b if outward else c]:
				tool.set_normal(wn)
				if cap_length > 0.0:
					tool.set_uv2(Vector2(-1, (pt.x / cap_length + 0.5) * ties))
				else:
					tool.set_uv2(Vector2(pt.y - low, high - pt.y))
				if not fall.is_empty():
					tool.set_uv(_course_mark(fall, pt, xform * pt, top, wn))
				tool.add_vertex(xform * pt)
	tool.set_uv2(Vector2.ZERO)
	if not fall.is_empty():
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
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for beam: Transform3D in beams:
		_append_box(tool, Vector3.ONE, beam)
	var course := MeshInstance3D.new()
	course.name = label
	course.mesh = GpuReadback.made(tool)
	course.material_override = material
	course.set_meta("opaque_material", material)
	holder.add_child(course)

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


static func shade_of(house: String) -> float:
	var spread := TypedRead.num(TypedRead.dict(_spec_doc(), "variation"), "house")
	return spread * (2.0 * fposmod(house.hash() * GOLDEN, 1.0) - 1.0)


static func _crown_material(kind: String, colour: String) -> Material:
	var mat := material_for(kind, colour)
	if TypedRead.flag(TypedRead.dict(TypedRead.dict(_spec_doc(), "materials"), kind), "courses") and mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("roof_courses", true)
	return mat


static func _emit_piece(tool: SurfaceTool, p: Dictionary, part: String, kind: String, sz: Vector3, xform: Transform3D,
		stock: HouseKitParts.Stock) -> void:
	if kind == "box" and part in ["thatch_eave", "thatch_ridge", "ridge"]:
		_roof_cap(tool, sz, xform, part != "ridge")
	elif kind == "box":
		var shades := TypedRead.dict(_spec_doc(), "shades")
		if shades.has(part):
			_append_shaded(tool, sz, xform, TypedRead.arr(shades, part))
		else:
			_append_box(tool, sz, xform)
	elif kind in ["hull", "profile"]:
		_append_hull(tool, p.get("points"), p.get("faces"), xform, TypedRead.dict(p, "fall"))
	else:
		_append_primitive(tool, stock.solid(p, sz), xform)


class Pour:
	extends RefCounted

	var tools: Dictionary[String, SurfaceTool] = {}
	var plain: Dictionary[String, SurfaceTool] = {}
	var middle: Dictionary[String, SurfaceTool] = {}
	var far: Dictionary[String, SurfaceTool] = {}
	var parts: Dictionary[String, Array] = {}
	var kinds: Dictionary[String, PackedStringArray] = {}
	var materials: Dictionary[String, Material] = {}
	var pressed: Dictionary[String, Sheet] = {}
	var meshes: Dictionary[String, ArrayMesh] = {}
	var waits := PackedStringArray()
	var lanterns := PackedVector3Array()
	var only_shown: bool = false

	func _init(shown: bool = false) -> void:
		only_shown = shown

	func key_of(kind: String, colour: String) -> String:
		var key := kind + "|" + colour
		if not kinds.has(key):
			kinds[key] = PackedStringArray([kind, colour])
		return key

	func material_of(key: String) -> Material:
		if not materials.has(key):
			materials[key] = HouseKitCrown._crown_material(kinds[key][0], kinds[key][1])
		return materials[key]

	func tool_of(kind: String, colour: String, held: Dictionary[String, SurfaceTool] = tools) -> SurfaceTool:
		var key := key_of(kind, colour)
		if not held.has(key):
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tool.set_uv(Vector2.ZERO)
			tool.set_uv2(Vector2.ZERO)
			tool.set_color(Color.WHITE)
			held[key] = tool
		return held[key]

	func lay(laid: HouseKitParts.Laid) -> void:
		var key := key_of(laid.material, laid.colour)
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
			DrawReach.cast(node)
			made.append(node)
		return made


class Sheet:
	extends RefCounted

	const MIDDLE_ERROR: float = 0.02
	const FAR_ERROR: float = 0.045

	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var coords := PackedVector2Array()
	var marks := PackedVector2Array()
	var tones := PackedColorArray()
	var arrays: Array = []
	var levels: Dictionary = {}

	func _init(pour: Pour, key: String) -> void:
		if pour.tools.has(key) and not (pour.parts.has(key) or pour.plain.has(key) or pour.middle.has(key) or pour.far.has(key)):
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
		return PackedInt32Array(range(from, vertices.size()))

	static func drawable(index: PackedInt32Array) -> PackedInt32Array:
		return PackedInt32Array([0, 0, 0]) if index.is_empty() else index

	func layer(pour: Pour, key: String) -> void:
		var near := boxes(pour.tools, key)
		var middle := near.duplicate()
		var far := near.duplicate()
		var held: Array = pour.parts.get(key, [])
		for laid: HouseKitParts.Laid in held:
			var from := vertices.size()
			vertices.append_array(laid.vertices)
			normals.append_array(laid.normals)
			coords.append_array(laid.coords)
			tones.append_array(laid.tones)
			for at: int in laid.index:
				near.append(from + at)
			for at: int in laid.bold:
				middle.append(from + at)
				if laid.alone:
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
		for level: Array in [[MIDDLE_ERROR, drawable(middle)], [FAR_ERROR, drawable(far)]]:
			var index: PackedInt32Array = level[1]
			if index.size() < under:
				levels[level[0]] = index
				under = index.size()


class Panes:
	extends RefCounted

	var poses: Array[Transform3D] = []
	var data: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	var all_lit: bool = false

	func _init(name: String, lit: bool) -> void:
		rng.seed = (name + "|kitwin").hash()
		all_lit = lit

	func add(pose: Transform3D) -> void:
		poses.append(pose)
		var lit := 1.0 if all_lit or rng.randf() <= 0.85 else 0.0
		data.append(Color(lit, rng.randf(), 0.0, 0.0))

	func node() -> MultiMeshInstance3D:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = HouseKitCrown._pane_mesh()
		batch.instance_count = poses.size()
		var rows := PackedFloat32Array()
		for i: int in poses.size():
			var pose := poses[i]
			var seen := data[i]
			var b := pose.basis
			rows.append_array(PackedFloat32Array([
				b.x.x, b.y.x, b.z.x, pose.origin.x,
				b.x.y, b.y.y, b.z.y, pose.origin.y,
				b.x.z, b.y.z, b.z.z, pose.origin.z,
				seen.r, seen.g, seen.b, seen.a]))
		batch.buffer = rows
		var view: MultiMeshInstance3D = DrawReach.batch(batch, FarLevels.bias_of(poses))
		view.name = "HouseKitWindowPanes"
		view.material_override = MaterialLibrary.shaded(WINDOW_SHADER)
		return view


static func _append_plan(src: Dictionary, shift: Vector3, body: Pour, foot: Pour, panes: Panes, icon: PortalIcon = null,
		stock: HouseKitParts.Stock = HouseKitParts.Stock.new()) -> void:
	var placements := TypedRead.arr(src, "placements")
	var filled := HouseKitParts.fill(src, stock)
	if not stock.parts_short.is_empty():
		return
	body.waits.append_array(filled.waits)
	foot.waits.append_array(filled.waits)
	for at: Vector3 in filled.lanterns:
		body.lanterns.append(at + shift)
	for laid: HouseKitParts.Laid in filled.laid:
		laid.vertices = Transform3D(Basis.IDENTITY, shift) * laid.vertices
		body.lay(laid)
	for at: int in placements.size():
		var p := TypedRead.dict_of(placements[at])
		var sz: Vector3 = _as_vec3(p.get("size"))
		var kind: String = str(p.get("shape", "box"))
		if kind != "hull" and (sz.x <= 0.001 or sz.y <= 0.001 or sz.z <= 0.001):
			continue
		var part: String = str(p.get("part", ""))
		var rot := Vector3(
			deg_to_rad(_as_float(p.get("pitch", 0.0))),
			deg_to_rad(_as_float(p.get("yaw", 0.0))),
			deg_to_rad(_as_float(p.get("roll", 0.0))),
		)
		var pos: Vector3 = _as_vec3(p.get("origin")) + shift
		if part == "door_leaf" and icon != null:
			portal_leaf(icon, src, p, sz, Transform3D(Basis.from_euler(rot), pos))
			continue
		var mat_name: String = str(p.get("material", "plaster"))
		if HouseKitParts.is_pane(p):
			if filled.panes.has(at):
				panes.add(Transform3D(Basis.IDENTITY, shift) * filled.panes[at])
				continue
			var scale_v := Vector3(maxf(sz.x, 0.08), maxf(sz.y, 0.08), maxf(sz.z, 0.08))
			panes.add(Transform3D(Basis.from_euler(rot) * Basis.from_scale(scale_v), pos))
			continue
		var pour := foot if part == "plinth" else body
		var held := pour.tools
		var colour := str(p.get("colour", ""))
		var pose := Transform3D(Basis.from_euler(rot), pos)
		if filled.taken.has(at):
			if filled.taken[at] == HouseKitParts.Level.RELIEF:
				_append_relief(pour.tool_of(mat_name, colour, pour.middle), sz, pose, true)
				_append_relief(pour.tool_of(mat_name, colour, pour.far), sz, pose, false)
				continue
			held = pour.far if filled.taken[at] == HouseKitParts.Level.FAR else pour.plain
		_emit_piece(pour.tool_of(mat_name, colour, held), p, part, kind, sz, pose, stock)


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
	if layout == null or not layout.rooms.has(anchor) or not layout.rooms.has(room):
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
		if way.size() == 2 and WayRecords.side_concealed(catalogue, str(way[0]), str(way[1])):
			homes[TypedRead.text(twin, "key").get_base_dir()] = false
	if homes.is_empty():
		return crown
	var kept: Array = []
	for piece: Dictionary in TypedRead.arr(crown, "placements"):
		var home := _home_in(TypedRead.text(piece, "key"), homes)
		if home.is_empty() or TypedRead.text(piece, "key").get_file() == "backing":
			kept.append(piece)
		else:
			homes[home] = true
	for twin: Dictionary in TypedRead.arr(crown, "shut"):
		var home := _home_in(TypedRead.text(twin, "key"), homes)
		if not home.is_empty() and homes[home]:
			kept.append(twin)
	return crown.merged({"placements": kept}, true)


static func ways_seen(catalogue: MapCatalogue, rooms: Array) -> Array:
	if catalogue == null or not catalogue.discovering():
		return []
	var fornost := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(FORNOST_PATH)), "crowns")
	return rooms.filter(func(room: String) -> bool: return fornost.has(room)).map(func(room: String) -> Array: return crown_openings(catalogue, TypedRead.dict(fornost, room)))


static func crown_openings(catalogue: MapCatalogue, crown: Dictionary) -> Array[AABB]:
	var openings: Array[AABB] = []
	var members := TypedRead.arr(crown, "rooms")
	for member: String in members:
		var delta := _room_offset(catalogue, str(members[0]), member)
		for gap: AABB in storey_openings(catalogue, member):
			openings.append(AABB(gap.position + delta, gap.size))
	return openings


static func storey_target(catalogue: MapCatalogue, crown: Dictionary, room: String, offset: Vector3) -> Dictionary:
	var openings := crown_openings(catalogue, crown)
	return storey_plan(shut_bays(catalogue, crown), offset, openings, storey_blind(catalogue, room))


static func storey_plan(crown: Dictionary, offset: Vector3, openings: Array[AABB], blind := PackedStringArray()) -> Dictionary:
	var skin := crown.duplicate()
	var rows := TypedRead.arr(crown, "placements")
	var fitted := _fitted_bays(rows, openings, blind)
	var pieces: Array = []
	var broken: Dictionary[String, bool] = {}
	for home: String in fitted:
		pieces.append_array(fitted[home])
	for piece: Dictionary in rows:
		if TypedRead.flag(piece, "ground"):
			var key := TypedRead.text(piece, "key")
			if not _home_in(key, fitted).is_empty():
				continue
			var box := _storey_box(piece).grow(-HouseKitParts.LEAST)
			if openings.any(func(gap: AABB) -> bool: return gap.intersects(box)):
				broken[key.get_base_dir()] = true
				continue
		pieces.append(piece)
	skin["placements"] = pieces.filter(func(piece: Dictionary) -> bool:
		return TypedRead.text(piece, "shape") != "anchor" or not broken.has(TypedRead.text(piece, "key").get_base_dir()))
	return {"crown": skin, "shift": offset + Vector3.UP * Grid.LEVEL_HEIGHT}


static func _fitted_bays(rows: Array, openings: Array[AABB], blind: PackedStringArray) -> Dictionary[String, Array]:
	var fitted: Dictionary[String, Array] = {}
	var bays := HouseKitParts.bays_in(rows)
	for home: String in bays:
		var bay := bays[home]
		var anchor := TypedRead.dict_of(rows[bay.anchor])
		var part := TypedRead.text(anchor, "part")
		var field := HouseKitParts._row_at(rows, bay, "field-left")
		if not TypedRead.flag(anchor, "ground") or not part in ["window", "door"] or field.is_empty():
			continue
		var turn := HouseKitParts.turn_of(anchor)
		var foot := HouseKitParts.point(anchor, "origin")
		var half := HouseKitParts.point(anchor, "size").x * 0.5
		var top := HouseKitParts.point(field, "origin").y + HouseKitParts.point(field, "size").y * 0.5 - foot.y
		var span := AABB(Vector3(-half, 0.0, -1.0), Vector3(half * 2.0, top, 2.0))
		var way := AABB()
		for gap: AABB in openings:
			var here := Transform3D(turn, foot + Vector3.UP * Grid.LEVEL_HEIGHT).affine_inverse() * gap
			if here.intersects(span):
				way = here
		var areas: Dictionary[String, Rect2] = {}
		if way.has_volume():
			var lintel := HouseKitParts._row_at(rows, bay, "lintel")
			var post := HouseKitParts.point(HouseKitParts._row_at(rows, bay, "jamb-left"), "size").x
			var beam := HouseKitParts.point(lintel, "size")
			var over := turn.inverse() * (HouseKitParts.point(lintel, "origin") - foot)
			var clear := AABB(Vector3(over.x - beam.x * 0.5, 0.0, -1.0), Vector3(beam.x, over.y - beam.y * 0.5, 2.0))
			if lintel.is_empty() or part == "door" and clear.grow(HouseKitParts.LEAST).encloses(way):
				continue
			areas = _doorway_areas(half, top, way, post, beam.y)
		elif blind.has(facing_side(turn)):
			areas["field-left"] = Rect2(-half, 0.0, half * 2.0, top)
		else:
			continue
		var made: Array = []
		if way.has_volume():
			anchor = anchor.duplicate()
			anchor["part"] = "door"
			made.append(anchor)
		for tail: String in areas:
			var area := areas[tail]
			var source := HouseKitParts._row_at(rows, bay, tail)
			if source.is_empty() or area.size.x <= HouseKitParts.LEAST or area.size.y <= HouseKitParts.LEAST:
				continue
			made.append(_fitted_row(source, anchor, area))
			var plinth := HouseKitParts._row_at(rows, bay, tail + "/plinth")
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


static func _fitted_row(row: Dictionary, anchor: Dictionary, area: Rect2) -> Dictionary:
	var turn := HouseKitParts.turn_of(anchor)
	var foot := HouseKitParts.point(anchor, "origin")
	var out := (turn.inverse() * (HouseKitParts.point(row, "origin") - foot)).z
	var at := foot + turn * Vector3(area.get_center().x, area.get_center().y, out)
	var made := row.duplicate()
	made["origin"] = [at.x, at.y, at.z]
	made["size"] = [area.size.x, area.size.y, HouseKitParts.point(row, "size").z]
	return made


static func facing_side(turn: Basis) -> String:
	for side: int in Grid.SIDES.size():
		if RectIndex.side_normal(side).dot(turn.z) > 0.99:
			return Grid.SIDES[side]
	return ""


static func storey_blind(catalogue: MapCatalogue, room: String) -> PackedStringArray:
	var blind := PackedStringArray()
	if catalogue == null or catalogue.layout == null or not WayRecords.ours(catalogue):
		return blind
	for side: int in Grid.SIDES.size():
		for other: String in catalogue.layout.beside(room, side):
			if BakedRooms.look_sky(catalogue, other) != BakedRooms.OPEN and not blind.has(Grid.SIDES[side]):
				blind.append(Grid.SIDES[side])
	return blind


static func storey_openings(catalogue: MapCatalogue, room: String) -> Array[AABB]:
	var openings: Array[AABB] = []
	if catalogue == null or not WayRecords.ours(catalogue):
		return openings
	var dims := catalogue.layout.dims_of(room) if catalogue.layout != null else Vector2.ONE
	for side: String in Grid.SIDES:
		var face := HouseDoor.known_face(catalogue, room, side)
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
	if not over.is_empty():
		var drawn := draw_plans(roof, HouseKitRoofs.block_of(over, anchor_id), over)
		HouseKitRoofs.keep_true(roof, over)
		return drawn
	var targets := crowns_on(roof, anchor_id)
	return not targets.is_empty() and draw_plans(roof, anchor_id, targets)


static func crowns_on(roof: MapRoof, anchor_id: String) -> Array[Dictionary]:
	var crowns := BuildingIndex.resolved(roof.map_catalogue, "crowns")
	var targets: Array[Dictionary] = []
	if crowns.has(anchor_id):
		targets.append({"crown": TypedRead.dict(crowns, anchor_id), "shift": Vector3.ZERO})
	else:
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
				targets.append(storey_target(roof.map_catalogue, crown, rid, shift))
		elif outside.has(anchor_id):
			targets.append(storey_target(roof.map_catalogue, TypedRead.dict(outside, anchor_id), anchor_id, Vector3.ZERO))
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
		return not TypedRead.arr(TypedRead.dict(planned if planned.has(room) else fornost, room), "board").is_empty())


static func stand_house(holder: Node3D, design: String, centre: Vector3, edge: String,
		stretch: Vector3 = Vector3(0.85, 1.0, 0.85), finish: String = "") -> void:
	var designs: Dictionary = JsonFile.fixed(RING_PATH)
	var plan := TypedRead.dict(designs, design)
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
	draw_plans(house, edge, [{"crown": plan, "shift": Vector3.ZERO}])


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
		for node: Node in holder.find_children("*", "Node3D", true, false):
			if node is MapRoof:
				(node as MapRoof).set_faded(faded)
		drawn.append({"piece": holder, "bare": true})
	var leaves := Node3D.new()
	for file: String in DirAccess.get_files_at(PLAIN_FOLDER):
		if file.get_extension() != "json":
			continue
		var plan: Dictionary = JsonFile.fixed(PLAIN_FOLDER + file)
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
	var portal := PortalIcon.new()
	for space_id: String in _outer_spaces():
		build_portal(portal, space_id)
	for file: String in DirAccess.get_files_at(SHELL_FOLDER):
		if file.get_extension() == "json":
			portal.place_shell(SHELL_FOLDER + file, null, "Shell")
	portal.set_faded(true)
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


static func stand_frame(holder: Node3D, finish: Dictionary, rows: Array, centre: Vector3) -> void:
	stand_rows(holder, finish, rows, centre, "GroundFrame")


static func stand_rows(holder: Node3D, finish: Dictionary, rows: Array, centre: Vector3, label: String) -> void:
	var offset := TypedRead.arr(finish, "offset")
	var pour := Pour.new(true)
	var shift := centre - Vector3(_as_float(offset[0]), 0.0, -_as_float(offset[1])) * Grid.SIZE
	_append_plan({"placements": rows, "family": TypedRead.dict(finish, "plan").get("family", "")}, shift, pour, pour, Panes.new("", false))
	for node: MeshInstance3D in pour.nodes():
		node.name = label
		holder.add_child(node)


static func draw_plans(roof: MapRoof, anchor_id: String, targets: Array[Dictionary]) -> bool:
	var holder := Node3D.new()
	holder.name = "HouseKitCrown"
	roof.add_child(holder)
	var draft := HouseDraft.ready_for(roof.draft, anchor_id, targets, true)
	var pour := draft.pour
	var panes := draft.panes
	var is_old: bool = false
	var wall_top: float = 0.0
	var grounded: bool = false
	for entry: Dictionary in targets:
		var src: Dictionary = entry["crown"]
		wall_top = maxf(wall_top, _as_float(src.get("wall_top", 0.0)))
		roof.wall_head = TypedRead.dict(src, "wall_head")
		var shift: Vector3 = entry["shift"]
		if src.get("old", false) == true:
			is_old = true
		var rows := TypedRead.arr(src, "placements")
		var ground_crown: bool = rows.any(func(item: Variant) -> bool:
			return TypedRead.flag(TypedRead.dict_of(item), "ground"))
		for item: Variant in rows:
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
			node.set_instance_shader_parameter("house_age", 0.55)
		node.set_instance_shader_parameter("house_shade", shade_of(anchor_id))
		holder.add_child(node)
		var b: AABB = node.get_aabb()
		bounds = b if first else bounds.merge(b)
		first = false
		roof.pieces.append(node)
		roof.labels.append("HouseKitCrown")
	for at: Vector3 in pour.lanterns:
		roof.glows.append(PropLights.attach_porch(holder, at))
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


static func leaf_parts(src: Dictionary, piece: Dictionary, size: Vector3, pose: Transform3D) -> Array[Array]:
	var made: Array[Array] = []
	var kind := TypedRead.text(src, "leaf_kind")
	if kind in ["", "none"]:
		return made
	var count := DoorwayOpenings.leaves(kind, size.x)
	var hinge := _as_vec3(piece.get("pivot"))
	var axis := _as_float(piece["axis"])
	var across := pose.basis.x * axis
	var material := material_for(TypedRead.text(piece, "material"), TypedRead.text(piece, "colour"))
	for i: int in count:
		var pivot := hinge if i == 0 else hinge + across * size.x
		var centre := pose.origin + across * size.x * ((float(i) + 0.5) / count - 0.5)
		var mesh := _leaf_mesh(src, piece, Vector3(size.x / count, size.y, size.z), (axis > 0.0) == (i == 0),
			Transform3D(pose.basis, centre - pivot))
		made.append([mesh, Transform3D(Basis.IDENTITY, pivot), material, str(piece["key"]), Vector3.UP * (axis if i == 0 else -axis),
			pose.basis.z])
	return made


static func is_plan(path: String) -> bool:
	return path.begins_with(PLAIN_FOLDER)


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
	for key: String in pour.kinds:
		var mesh := pour.mesh_of(key)
		if mesh.get_surface_count() > 0:
			made.append([mesh, Transform3D.IDENTITY, pour.material_of(key), ""])
	return made


static func _leaf_mesh(src: Dictionary, piece: Dictionary, size: Vector3, hinge_left: bool, pose: Transform3D) -> ArrayMesh:
	var pour := Pour.new()
	var kind := TypedRead.text(piece, "material")
	var colour := TypedRead.text(piece, "colour")
	KitLoad.open_scope()
	var laid := HouseKitParts.leaf(piece, size, hinge_left, HouseKitParts.kit_of(src))
	pour.waits = KitLoad.close_scope()
	if laid == null:
		_append_box(pour.tool_of(kind, colour), size, pose)
	else:
		laid.vertices = pose * laid.vertices
		laid.normals = Transform3D(pose.basis, Vector3.ZERO) * laid.normals
		laid.material = kind
		laid.colour = colour
		pour.lay(laid)
		_append_box(pour.tool_of(kind, colour, pour.far), size, pose)
	return pour.mesh_of(pour.key_of(kind, colour))


static func portal_fits(src: Dictionary, row: Dictionary, space_id: String, catalogue: MapCatalogue) -> bool:
	if row.get("key") != src["way"] or WayObject.model_space(row) != space_id or not WayRecords.shuts(row):
		return false
	if TypedRead.text(TypedRead.dict(row, "leaf"), "kind") != src["leaf_kind"]:
		return false
	var panels := TypedRead.arr(src, "placements").filter(func(p: Dictionary) -> bool: return p.get("part") == "door_leaf")
	if panels.size() != 1:
		return false
	var size := _as_vec3(TypedRead.arr(TypedRead.dict_of(panels[0]), "size"))
	var faces := TypedRead.dict(row, "faces")
	var inside := false
	for key: String in faces:
		var face := TypedRead.dict(faces, key)
		if TypedRead.arr(src, "rooms").has(face.get("room")):
			inside = face.get("dir") == src["door_side"] and TypedRead.flag(face, "exit")
		var opening := WayObject.opening_of(row, key, catalogue)
		if not is_equal_approx(size.x, _as_float(opening.get("width"))) or not is_equal_approx(size.y, _as_float(opening.get("height"))):
			return false
	return inside and faces.size() == 2


static func build_portal(icon: PortalIcon, space_id: String) -> bool:
	var src := portal_plan(space_id)
	if src.is_empty():
		return false
	if src.has("way") and icon.catalogue_of() != null:
		var row := WayRecords.side_row(icon.catalogue_of(), icon.outside_room(), TypedRead.text(icon.way_in(), "dir"))
		if not portal_fits(src, row, space_id, icon.catalogue_of()):
			return false
	var body := Pour.new()
	var foot := Pour.new()
	var panes := Panes.new(space_id, true)
	_append_plan(src, Vector3.ZERO, body, foot, panes, icon)
	if body.kinds.is_empty():
		return false
	var is_old: bool = src.get("old", false) == true
	for mkey: String in body.kinds:
		var mesh := body.mesh_of(mkey)
		if mesh.get_surface_count() == 0:
			continue
		var node: MeshInstance3D = icon.add_piece(mesh, Transform3D.IDENTITY, body.material_of(mkey), "HouseKit")
		DrawReach.cast(node)
		if is_old:
			node.set_instance_shader_parameter("house_age", 0.55)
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
			plinth.set_instance_shader_parameter("house_age", 0.55)
		icon.add_child(plinth)
	if not panes.poses.is_empty():
		icon.add_child(panes.node())
	if src.has("door_foot"):
		icon.set_meta(DOOR_SIDE_META, TypedRead.text(src, "door_side"))
		icon.set_meta(DOOR_FOOT_META, _as_vec3(src.get("door_foot")))
	return true
