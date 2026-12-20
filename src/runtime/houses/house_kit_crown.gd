class_name HouseKitCrown
extends RefCounted

const PATH: String = "res://data/house_kit/bree_crowns.json"
const FORNOST_PATH: String = "res://data/house_kit/fornost_crowns.json"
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


static func _merged_section(section: String) -> Dictionary:
	var merged: Dictionary = {}
	for path: String in [PATH, FORNOST_PATH]:
		var raw: Variant = JsonFile.fixed(path)
		if raw is Dictionary:
			var doc: Dictionary = raw
			var table: Variant = doc.get(section)
			if table is Dictionary:
				var d: Dictionary = table
				for key: Variant in d.keys():
					merged[key] = d[key]
	return merged


static func _crowns_table() -> Dictionary:
	return _merged_section("crowns")


static func _room_groups() -> Dictionary:
	return _merged_section("room_groups")


static func wall_plans() -> Dictionary:
	var doc: Dictionary = JsonFile.fixed(PATH)
	return doc.get("crowns", {})


static func wall_finishes() -> Dictionary:
	var doc: Dictionary = JsonFile.fixed(PATH)
	return doc.get("wall_finishes", {})


static func dry_dike_axis(room: String) -> Vector2:
	var doc: Dictionary = JsonFile.fixed(PATH)
	var direction := TypedRead.text(TypedRead.dict(doc, "dry_dikes"), room)
	var side := Grid.SIDES.find(direction)
	if side < 0:
		return Vector2.ZERO
	var step := Grid.OFFSETS[side]
	return Vector2(absi(step.x), absi(step.y))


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


static func _append_hull(tool: SurfaceTool, points_v: Variant, faces_v: Variant, xform: Transform3D) -> void:
	if not points_v is Array or not faces_v is Array:
		return
	var points_arr: Array = points_v
	var faces_arr: Array = faces_v
	var at: Array[Vector3] = []
	var centre := Vector3.ZERO
	for pv: Variant in points_arr:
		var pt: Vector3 = _as_vec3(pv)
		at.append(pt)
		centre += pt
	centre /= maxf(1.0, float(at.size()))
	var basis: Basis = xform.basis
	for fv: Variant in faces_arr:
		if not fv is Array:
			continue
		var face: Array = fv
		if face.size() < 3:
			continue
		var mid := Vector3.ZERO
		for iv: Variant in face:
			mid += at[_as_int(iv)]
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
			tool.set_normal(wn)
			tool.add_vertex(xform * first)
			tool.set_normal(wn)
			tool.add_vertex(xform * (c if outward else b))
			tool.set_normal(wn)
			tool.add_vertex(xform * (b if outward else c))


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
	return tool.commit() if any else null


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
	return tool.commit()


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


static func has_plan(anchor_id: String) -> bool:
	return _crowns_table().has(anchor_id)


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


static func _append_crown(src: Dictionary, shift: Vector3, builders: Dictionary[String, SurfaceTool],
		key_mats: Dictionary[String, Material], pane_xforms: Array[Transform3D],
		pane_data: Array[Color], rng: RandomNumberGenerator) -> void:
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
			pane_data.append(Color(lit, rng.randf(), 0.0, 0.0))
			continue
		var colour: String = str(p.get("colour", ""))
		var mkey: String = mat_name + "|" + colour
		var tool: SurfaceTool
		if builders.has(mkey):
			tool = builders[mkey]
		else:
			tool = SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			builders[mkey] = tool
			key_mats[mkey] = material_for(mat_name, colour)
		var xform := Transform3D(Basis.from_euler(rot), pos)
		if kind == "box":
			_append_box(tool, sz, xform)
		elif kind == "hull":
			_append_hull(tool, p.get("points"), p.get("faces"), xform)
		else:
			_append_primitive(tool, _primitive_mesh(p, sz), xform)


static func build(roof: Node3D, anchor_id: String) -> bool:
	var crowns: Dictionary = _crowns_table()
	var map_roof := roof as MapRoof
	var targets: Array[Dictionary] = []
	var used: Dictionary[String, bool] = {}
	if map_roof != null and not map_roof.rooms.is_empty() and map_roof.rooms.size() == map_roof.cells.size():
		var anchor_idx: int = map_roof.rooms.find(anchor_id)
		var anchor_cell: Vector3i = map_roof.cells[maxi(anchor_idx, 0)]
		for i: int in range(map_roof.rooms.size()):
			var rid: String = map_roof.rooms[i]
			if used.has(rid) or not crowns.has(rid):
				continue
			var cv: Variant = crowns.get(rid)
			if not cv is Dictionary:
				continue
			var cd: Dictionary = cv
			var rv: Variant = cd.get("rooms")
			if rv is Array:
				var rlist: Array = rv
				for member: Variant in rlist:
					used[str(member)] = true
			else:
				used[rid] = true
			var delta: Vector3i = map_roof.cells[i] - anchor_cell
			var shift := Vector3(float(delta.x) * Grid.SIZE, 0.0, -float(delta.y) * Grid.SIZE)
			targets.append({"crown": cd, "shift": shift})
	elif crowns.has(anchor_id):
		var cv: Variant = crowns.get(anchor_id)
		if cv is Dictionary:
			targets.append({"crown": cv, "shift": Vector3.ZERO})
	if targets.is_empty():
		return false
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
	var bounds := AABB()
	var first: bool = true
	for mkey: String in builders.keys():
		var tool: SurfaceTool = builders[mkey]
		var mesh: ArrayMesh = tool.commit()
		if mesh.get_surface_count() == 0:
			continue
		var mat: Material = key_mats[mkey]
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = mat
		node.set_meta("opaque_material", mat)
		if is_old:
			node.set_instance_shader_parameter("house_age", 0.55)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		holder.add_child(node)
		var b: AABB = node.get_aabb()
		bounds = b if first else bounds.merge(b)
		first = false
		if map_roof != null:
			map_roof.pieces.append(node)
			map_roof.labels.append("HouseKitCrown")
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
		holder.add_child(panes)
		if map_roof != null:
			map_roof.window_panes = panes
	if map_roof != null:
		map_roof.extent = bounds
		if wall_top > 0.0:
			map_roof.base = wall_top
			map_roof.fits_wall_top = true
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
			bucket[mkey] = tool
		if not key_mats.has(mkey):
			key_mats[mkey] = material_for(mat_name, colour)
		var xform := Transform3D(Basis.from_euler(rot), pos)
		if kind == "box":
			_append_box(tool, sz, xform)
		elif kind == "hull":
			_append_hull(tool, p.get("points"), p.get("faces"), xform)
		else:
			_append_primitive(tool, _primitive_mesh(p, sz), xform)


static func build_portal(icon: PortalIcon, space_id: String) -> bool:
	var spaces: Dictionary = _outer_spaces()
	if not spaces.has(space_id):
		return false
	var src_v: Variant = spaces.get(space_id)
	if not src_v is Dictionary:
		return false
	var src: Dictionary = src_v
	if src.has("way") and icon.catalogue_of() != null:
		var row := WayRecords.side_row(icon.catalogue_of(), icon.outside_room(), TypedRead.text(icon.way_in(), "dir"))
		if row.get("key") != src["way"] or WayObject.model_space(row) != space_id:
			return false
		if TypedRead.text(TypedRead.dict(row, "leaf"), "kind") != src["leaf_kind"]:
			return false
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
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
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
		plinth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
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
