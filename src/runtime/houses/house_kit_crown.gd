class_name HouseKitCrown
extends RefCounted

const ACTIVITY_PATH := "res://data/house_kit/activity.json"
const FIRES := {
	"forge": {"profile": 1, "warmth": 0.08, "wisps": 18, "width": 1.65, "rise": 3.8, "colour": Color(0.32, 0.31, 0.30)},
	"oven": {"profile": 2, "warmth": 0.53, "wisps": 12, "width": 1.25, "rise": 2.8, "colour": Color(1.15, 1.10, 1.00)},
	"hearth": {"profile": 3, "warmth": 0.36, "wisps": 8, "width": 1.05, "rise": 2.3, "colour": Color(1.30, 1.26, 1.20)}
}

const PATH: String = "res://data/house_kit/bree_crowns.json"
const FORNOST_PATH: String = "res://data/house_kit/fornost_crowns.json"
const STREETS_PATH := "res://data/house_kit/street_widths.json"
const RING_PATH := "res://data/house_kit/ring_houses.json"
const OUTER_PATH: String = "res://data/house_kit/outer_crowns.json"
const MATERIALS_PATH: String = "res://data/house_kit/materials.json"
const DOOR_SIDE_META: StringName = &"house_kit_door_side"
const DOOR_FOOT_META: StringName = &"house_kit_door_foot"
const RELIEF_SHADER: Shader = preload("res://src/runtime/houses/shaders/house_relief.gdshader")
const WINDOW_SHADER: Shader = preload("res://src/runtime/world/shaders/window_glow.gdshader")
const ALBEDO_ATLAS: TextureLayered = preload("res://assets/house_materials/house_albedo_height.webp")
const NORMAL_ATLAS: TextureLayered = preload("res://assets/house_materials/house_normal_rough.webp")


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


static func wall_plans() -> Dictionary:
	var doc: Dictionary = JsonFile.fixed(PATH)
	return doc.get("crowns", {})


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
	var widths := Vector4(TypedRead.num(profile, "west" if east_west else "north"), TypedRead.num(profile, "centre"),
		TypedRead.num(profile, "east" if east_west else "south"), 1.0 if east_west else 0.0)
	if TypedRead.flag(profile, "between_faces"):
		for i: int in 3:
			if widths[i] > 0.0:
				widths[i] = maxf(1.5, widths[i] - 2.0 * StreetDressing.FRONT_MARGIN)
	return widths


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
	if ALBEDO_ATLAS != null and NORMAL_ATLAS != null and layer_idx >= 0:
		var mat: ShaderMaterial = MaterialLibrary.shaded(shader).duplicate() as ShaderMaterial
		mat.set_shader_parameter("albedo_height", ALBEDO_ATLAS)
		mat.set_shader_parameter("normal_rough", NORMAL_ATLAS)
		mat.set_shader_parameter("layer", float(layer_idx))
		mat.set_shader_parameter("metres", _as_float(entry.get("metres", 2.0), 2.0))
		var base_tint := Color(str(entry.get("tint", "ffffff")))
		var tint: Color = Color(painted) if not painted.is_empty() else base_tint
		mat.set_shader_parameter("tint", tint)
		mat.set_shader_parameter("rough", _as_float(entry.get("rough", 0.9), 0.9))
		mat.set_shader_parameter("bump", _as_float(entry.get("bump", 1.0), 1.0))
		mat.set_shader_parameter("painted_coat", 0.72 if not painted.is_empty() else 0.0)
		return mat
	var col_str: String = painted if not painted.is_empty() else str(entry.get("colour", entry.get("tint", "8a857c")))
	return MaterialLibrary.standard(Color(col_str))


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


static func _append_hull(tool: SurfaceTool, points_v: Variant, faces_v: Variant, xform: Transform3D) -> void:
	if not points_v is Array or not faces_v is Array:
		return
	var points_arr: Array = points_v
	var at: Array[Vector3] = []
	for pv: Variant in points_arr:
		at.append(_as_vec3(pv))
	var faces: Array = faces_v
	_hull_faces(tool, at, faces, xform, 0.0)


static func _hull_faces(tool: SurfaceTool, at: Array[Vector3], faces_arr: Array, xform: Transform3D, cap_length: float) -> void:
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
				tool.add_vertex(xform * pt)
	tool.set_uv2(Vector2.ZERO)


static func _append_primitive(tool: SurfaceTool, mesh: PrimitiveMesh, xform: Transform3D) -> void:
	var arrays: Array = mesh.get_mesh_arrays()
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


static func bearing_mesh(roof: MapRoof) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var anchor := roof.cells[roof.rooms.find(roof.anchor_id)]
	var any := false
	for i: int in roof.rooms.size():
		var heights: PackedFloat32Array = roof.bearings.get(roof.rooms[i], PackedFloat32Array())
		for side: int in heights.size():
			var foot := heights[side]
			if foot <= 0.0 or foot >= roof.base or is_equal_approx(foot, roof.base):
				continue
			var step := Grid.OFFSETS[side]
			if roof.cells.has(roof.cells[i] + step):
				continue
			var out := MapRoof.offset(step).normalized()
			var middle := MapRoof.offset(roof.cells[i] - anchor)
			middle.y = (roof.base + foot) * 0.5
			middle += out * (Grid.SIZE * 0.5 - 0.18)
			var size := Vector3(0.32, roof.base - foot, Grid.SIZE) if step.x else Vector3(Grid.SIZE, roof.base - foot, 0.32)
			_append_box(tool, size, Transform3D(Basis.IDENTITY, middle))
			any = true
	return GpuReadback.made(tool) if any else null


static func add_course(holder: Node3D, label: String, boxes: Array[AABB], material: Material) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for box: AABB in boxes:
		_append_box(tool, box.size, Transform3D(Basis.IDENTITY, box.get_center()))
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


static func _primitive_mesh(p: Dictionary, size: Vector3) -> PrimitiveMesh:
	var kind: String = str(p.get("shape", "box"))
	var apex: float = _as_float(p.get("apex", 0.5), 0.5)
	if kind == "cylinder" or kind == "frustum":
		var cyl := CylinderMesh.new()
		cyl.height = size.y
		cyl.bottom_radius = size.x * 0.5
		cyl.top_radius = size.x * 0.5 * (apex if kind == "frustum" else 1.0)
		cyl.radial_segments = 12
		return cyl
	if kind == "prism":
		var prism := PrismMesh.new()
		prism.size = size
		prism.left_to_right = apex
		return prism
	var box := BoxMesh.new()
	box.size = size
	return box


static func owns_room(room_id: String) -> bool:
	return _room_groups().has(room_id)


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


static func _crown_material(kind: String, colour: String, building: String = "") -> Material:
	var mat := material_for(kind, colour)
	if kind in ["shingle", "thatch", "slate", "ridge"] and mat is ShaderMaterial:
		var shader := mat as ShaderMaterial
		shader.set_shader_parameter("roof_courses", true)
		shader.set_shader_parameter("roof_pattern", ["ridge", "shingle", "slate", "thatch"].find(kind))
		var roof_seed := building.hash()
		shader.set_shader_parameter("roof_offset", Vector2(roof_seed & 1023, (roof_seed >> 10) & 1023) * 0.125)
	return mat


static func _emit_piece(tool: SurfaceTool, p: Dictionary, part: String, kind: String, sz: Vector3, xform: Transform3D) -> void:
	if kind == "box" and part in ["thatch_eave", "thatch_ridge", "ridge"]:
		_roof_cap(tool, sz, xform, part != "ridge")
	elif kind == "box":
		_append_box(tool, sz, xform)
	elif kind == "hull":
		_append_hull(tool, p.get("points"), p.get("faces"), xform)
	else:
		_append_primitive(tool, _primitive_mesh(p, sz), xform)


static func _append_crown(src: Dictionary, shift: Vector3, builders: Dictionary[String, SurfaceTool],
		key_mats: Dictionary[String, Material], pane_xforms: Array[Transform3D],
		pane_data: Array[Color], rng: RandomNumberGenerator) -> void:
	var fire := activity(src)
	var profile := TypedRead.int_of(fire, "profile")
	var placements_v: Variant = src.get("placements")
	if not placements_v is Array:
		return
	var placements: Array = placements_v
	for item: Variant in placements:
		if not item is Dictionary:
			continue
		var p: Dictionary = item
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
		var mat_name: String = str(p.get("material", "plaster"))
		if part == "mid_rail" and mat_name == "plaster":
			mat_name = "timber"
		if part == "window_pane" or part == "blind_glass" or mat_name == "glass":
			var scale_v := Vector3(maxf(sz.x, 0.08), maxf(sz.y, 0.08), maxf(sz.z, 0.08))
			var basis := Basis.from_euler(rot) * Basis.from_scale(scale_v)
			pane_xforms.append(Transform3D(basis, pos))
			var lit: float = 1.0 if rng.randf() <= 0.85 else 0.0
			var warmth := rng.randf()
			if profile > 0:
				lit = rng.randf()
				warmth = lerpf(TypedRead.num(fire, "warmth"), warmth, 0.25)
			pane_data.append(Color(lit, warmth, 0.0, profile * 0.25))
			continue
		var colour: String = str(p.get("colour", ""))
		var mkey: String = mat_name + "|" + colour
		var tool: SurfaceTool
		if builders.has(mkey):
			tool = builders[mkey]
		else:
			tool = SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tool.set_uv2(Vector2.ZERO)
			builders[mkey] = tool
			key_mats[mkey] = _crown_material(mat_name, colour, TypedRead.text(src, "key"))
		var xform := Transform3D(Basis.from_euler(rot), pos)
		_emit_piece(tool, p, part, kind, sz, xform)


static func storey_plan(crown: Dictionary, offset: Vector3, openings: Array[AABB]) -> Dictionary:
	var skin := crown.duplicate()
	var pieces: Array = []
	for piece: Dictionary in TypedRead.arr(crown, "placements"):
		if TypedRead.flag(piece, "ground") and not openings.is_empty():
			var size := _as_vec3(piece.get("size"))
			var turn := Basis(Vector3.UP, deg_to_rad(TypedRead.num(piece, "yaw")))
			var centre := _as_vec3(piece.get("origin")) + Vector3.UP * Grid.LEVEL_HEIGHT
			var box := Transform3D(turn, centre) * AABB(-size * 0.5, size)
			if openings.any(func(gap: AABB) -> bool: return gap.intersects(box)):
				continue
		pieces.append(piece)
	skin["placements"] = pieces
	return {"crown": skin, "shift": offset + Vector3.UP * Grid.LEVEL_HEIGHT}


static func storey_openings(catalogue: MapCatalogue, room: String) -> Array[AABB]:
	var openings: Array[AABB] = []
	if catalogue == null or not WayRecords.ours(catalogue):
		return openings
	for side: String in Grid.SIDES:
		var face := HouseDoor.entry_face(catalogue, room, side)
		if face.is_empty() or TypedRead.flag(face, "secret"):
			continue
		var width := TypedRead.num(TypedRead.dict(face, "window"), "width")
		if width > 0.0:
			var gap := AABB(Vector3(-width * 0.5, 0, -1), Vector3(width, Grid.LEVEL_HEIGHT, 2))
			openings.append(WayObject.window_transform(face) * gap)
	return openings


static func build(roof: MapRoof, anchor_id: String) -> bool:
	var crowns := BuildingIndex.resolved(roof.map_catalogue, "crowns")
	var targets: Array[Dictionary] = []
	if crowns.has(anchor_id):
		targets.append({"crown": crowns[anchor_id], "shift": Vector3.ZERO})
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
				targets.append(storey_plan(crown, shift, storey_openings(roof.map_catalogue, rid)))
		elif outside.has(anchor_id):
			targets.append(storey_plan(TypedRead.dict(outside, anchor_id), Vector3.ZERO, storey_openings(roof.map_catalogue, anchor_id)))
	if targets.is_empty():
		return false
	return draw_plans(roof, anchor_id, targets)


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
	var exterior := plan.duplicate()
	exterior["key"] = edge
	draw_plans(house, edge, [{"crown": exterior, "shift": Vector3.ZERO}], true)


static func activity(crown: Dictionary) -> Dictionary:
	var buildings: Dictionary = JsonFile.fixed(ACTIVITY_PATH)
	return TypedRead.dict(FIRES, TypedRead.text(buildings, TypedRead.text(crown, "key")))

static func chimney_activity(holder: Node3D, crown: Dictionary, shift: Vector3) -> void:
	var fire := activity(crown)
	if fire.is_empty():
		return
	for piece: Dictionary in TypedRead.arr(crown, "placements"):
		if TypedRead.text(piece, "part") != "chimney_pot":
			continue
		var size := _as_vec3(piece.get("size"))
		var smoke := FireView.smoke_emitter(TypedRead.int_of(fire, "wisps"), TypedRead.num(fire, "width"), TypedRead.num(fire, "rise"))
		smoke.name = "ChimneySmoke"
		smoke.local_coords = true
		smoke.position = shift + _as_vec3(piece.get("origin")) + Vector3.UP * size.y * 0.5
		smoke.emission_sphere_radius = minf(size.x, size.z) * 0.32
		smoke.emitting = false
		smoke.set_meta(&"fire_profile", TypedRead.int_of(fire, "profile"))
		smoke.add_to_group(&"house_chimneys")
		smoke.color = fire["colour"]
		holder.add_child(smoke)

static func draw_plans(roof: MapRoof, anchor_id: String, targets: Array[Dictionary], sealed: bool = false) -> bool:
	var holder := Node3D.new()
	holder.name = "HouseKitCrown"
	roof.add_child(holder)
	var builders: Dictionary[String, SurfaceTool] = {}
	var key_mats: Dictionary[String, Material] = {}
	var pane_xforms: Array[Transform3D] = []
	var pane_data: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = (anchor_id + "|kitwin").hash()
	var is_old: bool = false
	var wall_top: float = 0.0
	for entry: Dictionary in targets:
		var src: Dictionary = entry["crown"]
		wall_top = maxf(wall_top, _as_float(src.get("wall_top", 0.0)))
		var shift: Vector3 = entry["shift"]
		if src.get("old", false) == true:
			is_old = true
		_append_crown(src, shift, builders, key_mats, pane_xforms, pane_data, rng)
		chimney_activity(holder, src, shift)
	var bounds := AABB()
	var first: bool = true
	for mkey: String in builders.keys():
		var tool: SurfaceTool = builders[mkey]
		var mesh: ArrayMesh = GpuReadback.made(tool)
		if mesh.get_surface_count() == 0:
			continue
		var mat: Material = key_mats[mkey]
		if sealed and mat is ShaderMaterial:
			var kind := mkey.get_slice("|", 0)
			if kind in ["boards", "plank", "stone", "rubble"]:
				(mat as ShaderMaterial).set_shader_parameter("sealed_wall", true)
				(mat as ShaderMaterial).set_shader_parameter("plank_siding", kind in ["boards", "plank"])
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = mat
		node.set_meta("opaque_material", mat)
		if is_old:
			node.set_instance_shader_parameter("house_age", 0.55)
		DrawReach.cast(node)
		holder.add_child(node)
		var b: AABB = node.get_aabb()
		bounds = b if first else bounds.merge(b)
		first = false
		roof.pieces.append(node)
		roof.labels.append("HouseKitCrown")
	if not pane_xforms.is_empty():
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = _pane_mesh()
		batch.instance_count = pane_xforms.size()
		for i: int in range(pane_xforms.size()):
			batch.set_instance_transform(i, pane_xforms[i])
			batch.set_instance_custom_data(i, pane_data[i])
		var panes := MultiMeshInstance3D.new()
		panes.name = "HouseKitWindowPanes"
		panes.multimesh = batch
		if DisplayServer.get_name() == "headless":
			panes.set_meta("pane_transforms", pane_xforms)
		panes.material_override = MaterialLibrary.shaded(WINDOW_SHADER)
		holder.add_child(panes)
		roof.window_panes = panes
	roof.extent = bounds
	if wall_top > 0.0:
		roof.base = wall_top
		roof.fits_wall_top = true
	return true


static func portal_leaf(icon: PortalIcon, src: Dictionary, piece: Dictionary, size: Vector3, pose: Transform3D) -> void:
	var kind := TypedRead.text(src, "leaf_kind")
	if kind in ["", "none"]:
		return
	var count := DoorwayOpenings.leaves(kind, size.x)
	var hinge := _as_vec3(piece.get("pivot"))
	var axis := _as_float(piece["axis"])
	var across := pose.basis.x * axis
	var material := material_for(TypedRead.text(piece, "material"), TypedRead.text(piece, "colour"))
	for i: int in count:
		var pivot := hinge if i == 0 else hinge + across * size.x
		var centre := pose.origin + across * size.x * ((float(i) + 0.5) / count - 0.5)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_append_box(tool, Vector3(size.x / count, size.y, size.z), Transform3D(pose.basis, centre - pivot))
		var leaf := icon.add_piece(GpuReadback.made(tool), Transform3D(Basis.IDENTITY, pivot), material, "HouseKitDoor")
		leaf.set_meta(HouseDoor.LEAF, piece["key"])
		leaf.set_meta(HouseDoor.AXIS, Vector3.UP * (axis if i == 0 else -axis))


static func _append_portal_crown(icon: PortalIcon, src: Dictionary, body_builders: Dictionary[String, SurfaceTool],
		foot_builders: Dictionary[String, SurfaceTool], key_mats: Dictionary[String, Material],
		pane_xforms: Array[Transform3D], pane_data: Array[Color], rng: RandomNumberGenerator) -> void:
	var placements_v: Variant = src.get("placements")
	if not placements_v is Array:
		return
	var placements: Array = placements_v
	for item: Variant in placements:
		if not item is Dictionary:
			continue
		var p: Dictionary = item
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
		var pos: Vector3 = _as_vec3(p.get("origin"))
		if part == "door_leaf":
			portal_leaf(icon, src, p, sz, Transform3D(Basis.from_euler(rot), pos))
			continue
		var mat_name: String = str(p.get("material", "plaster"))
		if part == "mid_rail" and mat_name == "plaster":
			mat_name = "timber"
		if part == "window_pane" or part == "blind_glass" or mat_name == "glass":
			var scale_v := Vector3(maxf(sz.x, 0.08), maxf(sz.y, 0.08), maxf(sz.z, 0.08))
			var basis := Basis.from_euler(rot) * Basis.from_scale(scale_v)
			pane_xforms.append(Transform3D(basis, pos))
			pane_data.append(Color(1.0, rng.randf(), 0.0, 0.0))
			continue
		var colour: String = str(p.get("colour", ""))
		var mkey: String = mat_name + "|" + colour
		var bucket: Dictionary[String, SurfaceTool] = foot_builders if part == "plinth" else body_builders
		var tool: SurfaceTool
		if bucket.has(mkey):
			tool = bucket[mkey]
		else:
			tool = SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			tool.set_uv2(Vector2.ZERO)
			bucket[mkey] = tool
		if not key_mats.has(mkey):
			key_mats[mkey] = _crown_material(mat_name, colour, TypedRead.text(src, "key"))
		var xform := Transform3D(Basis.from_euler(rot), pos)
		_emit_piece(tool, p, part, kind, sz, xform)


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
	if src.is_empty() or src.has("socket"):
		return false
	if src.has("way") and icon.catalogue_of() != null:
		var row := WayRecords.side_row(icon.catalogue_of(), icon.outside_room(), TypedRead.text(icon.way_in(), "dir"))
		if not portal_fits(src, row, space_id, icon.catalogue_of()):
			return false
	return build_exterior(icon, space_id, src)


static func build_exterior(icon: PortalIcon, space_id: String, src: Dictionary) -> bool:
	var body_builders: Dictionary[String, SurfaceTool] = {}
	var foot_builders: Dictionary[String, SurfaceTool] = {}
	var key_mats: Dictionary[String, Material] = {}
	var pane_xforms: Array[Transform3D] = []
	var pane_data: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = (space_id + "|kitwin").hash()
	_append_portal_crown(icon, src, body_builders, foot_builders, key_mats, pane_xforms, pane_data, rng)
	if body_builders.is_empty():
		return false
	var is_old: bool = src.get("old", false) == true
	for mkey: String in body_builders.keys():
		var mesh: ArrayMesh = GpuReadback.made(body_builders[mkey])
		if mesh.get_surface_count() == 0:
			continue
		var node: MeshInstance3D = icon.add_piece(mesh, Transform3D.IDENTITY, key_mats[mkey], "HouseKit")
		DrawReach.cast(node)
		if is_old:
			node.set_instance_shader_parameter("house_age", 0.55)
	for mkey: String in foot_builders.keys():
		var mesh: ArrayMesh = GpuReadback.made(foot_builders[mkey])
		if mesh.get_surface_count() == 0:
			continue
		var plinth := MeshInstance3D.new()
		plinth.name = Placement.FOOT
		plinth.mesh = mesh
		plinth.material_override = key_mats[mkey]
		plinth.set_meta("opaque_material", key_mats[mkey])
		plinth.set_meta("label", Placement.FOOT)
		DrawReach.cast(plinth)
		if is_old:
			plinth.set_instance_shader_parameter("house_age", 0.55)
		icon.add_child(plinth)
	if not pane_xforms.is_empty():
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_custom_data = true
		batch.mesh = _pane_mesh()
		batch.instance_count = pane_xforms.size()
		for i: int in range(pane_xforms.size()):
			batch.set_instance_transform(i, pane_xforms[i])
			batch.set_instance_custom_data(i, pane_data[i])
		var panes := MultiMeshInstance3D.new()
		panes.name = "HouseKitWindowPanes"
		panes.multimesh = batch
		panes.material_override = MaterialLibrary.shaded(WINDOW_SHADER)
		icon.add_child(panes)
	if src.has("door_foot"):
		icon.set_meta(DOOR_SIDE_META, TypedRead.text(src, "door_side"))
		icon.set_meta(DOOR_FOOT_META, _as_vec3(src.get("door_foot")))
	return true
