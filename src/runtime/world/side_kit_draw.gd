class_name SideKitDraw
extends RefCounted

const FADE_REACH: float = 48.0
const EDGE_PREFIX: String = "Kit_"
const EDGE_META: StringName = &"side_kit_edge"
const FIELD: float = 0.92
const MODULE_END: float = 0.1
const INNER_FRONT: float = 0.44
const GLASS_BACK: float = 0.15
const CORNER_WALL: float = 0.7
const POST_SHORT: float = 0.05
const WALL_DEEP: float = 1.0
const CLOSED_META: StringName = &"side_kit_closed"
const KEY_META: StringName = &"side_kit_key"
const MASKED_META: StringName = &"side_kit_masked"
const NATURAL_STONE: String = "natural"

const BUILT_META: StringName = &"side_kit_built_meshes"
var _built: Dictionary = {}
var _looks_done: bool = false
var _meshes: Dictionary[String, Mesh] = {}
var _materials: Dictionary[String, ShaderMaterial] = {}
var _even_paths: Dictionary[String, bool] = {}
var _cuts: Dictionary[String, Dictionary] = {}
var here: String = ""
var standing: String = ""
var undrawn := Callable()
var frame_cuts := HouseKitParts.Cuts.new()


static func is_kit(mesh_name: String) -> bool:
	return mesh_name.begins_with("kit:")

func use(pieces: SidePieces) -> void:
	cuts_done(true)
	_built = built_meshes(pieces) if pieces != null else {}
	_looks_done = false

func mesh_of(mesh_name: String, facts: Dictionary) -> Mesh:
	if facts.has("look"):
		return ModelMeshes.keep(_built, mesh_name, make_mesh.bind(mesh_name, facts))
	return ModelMeshes.keep(_meshes, mesh_name, make_mesh.bind(mesh_name, facts))

static func built_meshes(pieces: SidePieces) -> Dictionary:
	if not pieces.has_meta(BUILT_META):
		pieces.set_meta(BUILT_META, {})
	return pieces.get_meta(BUILT_META)

func looks_waiting() -> bool:
	return not _looks_done

func build_looks(pieces: SidePieces, until: int) -> void:
	if pieces == null or _looks_done:
		return
	for mesh_name: String in pieces.kit_meshes:
		var facts: Dictionary = pieces.kit_meshes[mesh_name]
		if facts.has("look") and not _built.has(mesh_name):
			ModelMeshes.keep(_built, mesh_name, make_mesh.bind(mesh_name, facts))
			if Time.get_ticks_usec() >= until:
				return
	_looks_done = true

static func make_mesh(mesh_name: String, facts: Dictionary) -> Mesh:
	var base_name: String = mesh_name.trim_suffix(":m")
	var base: Mesh
	if facts.has("look"):
		base = WallPieces.mesh(str(facts.get("piece", "")), str(facts["look"]))
	else:
		base = CaveKit.loaded(CaveKit.DRAWN_KEY + base_name.get_slice(":", 1), str(facts.get("path", "")))
	if base != null and facts.has("cut") and not bool(facts.get("box", false)):
		base = cut_piece(base, facts)
	if base != null and facts.has("flat"):
		base = flattened(base, float(facts["flat"]))
	return ModelMeshes.mirrored(base) if base != null and bool(facts.get("mirror", false)) else base

static func cut_piece(source: Mesh, facts: Dictionary) -> Mesh:
	var box: AABB = source.get_aabb()
	var made: ArrayMesh = WayObject.cut_to_window(source, Vector2(TypedRead.num(facts, "width"), TypedRead.num(facts, "height")),
			Vector2(box.position.z, box.end.z), TypedRead.num(facts, "cut"), 1, true)
	return ModelMeshes.named_as(source, made) if made != null else null

static func flattened(source: Mesh, share: float) -> Mesh:
	var made := ArrayMesh.new()
	var across: float = maxf(share, 0.001)
	for surface: int in range(source.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(source, surface)
		if arrays.is_empty():
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in range(vertices.size()):
			vertices[i].z *= across
		arrays[Mesh.ARRAY_VERTEX] = vertices
		if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i: int in range(normals.size()):
				normals[i] = Vector3(normals[i].x, normals[i].y, normals[i].z / across).normalized()
			arrays[Mesh.ARRAY_NORMAL] = normals
		if arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array:
			var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
			for i: int in range(0, tangents.size(), 4):
				var turned := Vector3(tangents[i], tangents[i + 1], tangents[i + 2] * across).normalized()
				tangents[i] = turned.x
				tangents[i + 1] = turned.y
				tangents[i + 2] = turned.z
			arrays[Mesh.ARRAY_TANGENT] = tangents
		GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(made.get_surface_count() - 1, source.surface_get_material(surface))
	return ModelMeshes.named_as(source, made)

static func box_sizes(rows: PackedFloat32Array) -> Dictionary:
	var out: Dictionary = {}
	for pose: Transform3D in poses_of(rows):
		var size: Vector3 = pose.basis.get_scale().abs().snappedf(0.01)
		if not out.has(size):
			var poses: Array[Transform3D] = []
			out[size] = poses
		(out[size] as Array[Transform3D]).append(Transform3D(pose.basis.orthonormalized(), pose.origin))
	return out

func box_of(mesh_name: String, facts: Dictionary, size: Vector3) -> Mesh:
	var key := box_key(mesh_name, size)
	if _cuts.has(key):
		_take_cut(key)
	return ModelMeshes.keep(_built if facts.has("look") else _meshes, key,
			func() -> Mesh: return cut_module(mesh_of(mesh_name, facts), facts.has("look"), size))

static func box_key(mesh_name: String, size: Vector3) -> String:
	return "%s|%s" % [mesh_name, size]

func cut_ahead(mesh_name: String, facts: Dictionary, sizes: Array) -> void:
	var cache: Dictionary = _built if facts.has("look") else _meshes
	for size: Vector3 in sizes:
		var key := box_key(mesh_name, size)
		if cache.has(key) or _cuts.has(key):
			continue
		KitLoad.open_scope()
		var module: Mesh = mesh_of(mesh_name, facts)
		if not KitLoad.close_scope().is_empty() or module == null or ModelMeshes.is_stand_in(module):
			return
		var out: Array[Mesh] = [null]
		var task: int = Workers.start(_cut_into.bind(out, module, facts.has("look"), size), null, true, "SideKitDraw.box")
		Workers.owe(task)
		_cuts[key] = {"task": task, "out": out, "cache": cache}

func cuts_done(block: bool = false) -> bool:
	for key: String in _cuts.keys():
		if not block and not Workers.is_done(int(_cuts[key]["task"])):
			return false
		_take_cut(key)
	return true

func _take_cut(key: String) -> void:
	var cut: Dictionary = _cuts[key]
	_cuts.erase(key)
	Workers.wait_and_forget(int(cut["task"]))
	var cache: Dictionary = cut["cache"]
	if not cache.has(key):
		cache[key] = (cut["out"] as Array[Mesh])[0]

static func _cut_into(out: Array[Mesh], module: Mesh, built: bool, size: Vector3) -> void:
	out[0] = ModelMeshes.leveled(cut_module(module, built, size))

static func cut_box(mesh_name: String, facts: Dictionary, size: Vector3) -> Mesh:
	return cut_module(make_mesh(mesh_name, facts), facts.has("look"), size)

static func cut_module(whole: Mesh, built: bool, size: Vector3) -> Mesh:
	var module: Mesh = whole
	if module != null and (not built or WallPieces.is_model(module)):
		module = ended_square(module)
	if module == null:
		return null
	var depth: float = minf(size.z, module.get_aabb().size.z)
	var high: float = module.get_aabb().size.y
	var stretch: float = size.y / (roundi(size.y / high) * high) if size.y > high else 1.0
	var made: ArrayMesh = WayObject.cut_to_window(module, Vector2(size.x, size.y), Vector2(-depth * 0.5, depth * 0.5), 0.0, 1, true, stretch)
	return ModelMeshes.named_as(module, made) if made != null else null

static func ended_square(module: Mesh) -> Mesh:
	var box := module.get_aabb()
	var core := WayObject.cut_to_window(module, Vector2(box.size.x - MODULE_END * 2.0, box.size.y), Vector2(box.position.z, box.end.z), 0.0, 1, true)
	return ModelMeshes.named_as(module, core) if core != null else null

func material_of(mesh: Mesh, mesh_name: String, look: Array, shade: int, facts: Dictionary = {}, hone: bool = false) -> ShaderMaterial:
	var key: String = "%s|%s|%d" % [mesh_name.trim_suffix(":m"), str(look), shade]
	if hone:
		key += "|honed"
	return ModelMeshes.keep(_materials, key, _make_material.bind(mesh, look, shade, facts, hone)) as ShaderMaterial

func _make_material(mesh: Mesh, look: Array, shade: int, facts: Dictionary, hone: bool = false) -> ShaderMaterial:
	KitLoad.note_stand_ins(KitLoad.paths_of(mesh))
	var colours: Array = SideFinish.look_colour(look)
	if natural_look(look):
		return RockSkin.shared(colours[0], NATURAL_STONE)
	var scanned := HouseScans.piece_material(mesh)
	if scanned != null:
		return scanned
	var path: String = TypedRead.text(facts, "path")
	if not _even_paths.has(path):
		_even_paths[path] = WallKits.even_file(path)
	var even: bool = _even_paths[path]
	var step: Color = Color.WHITE if even else Palette.WALL_SHADES[clampi(shade, 0, Palette.WALL_SHADES.size() - 1)]
	var tone: Color = SideFinish.tone_of(look)
	var made: ShaderMaterial
	if facts.has("look") and not WallPieces.is_model(mesh):
		made = WallPieces.material(str(facts["look"]), (colours[0] as Color) * step, float(colours[1]))
	else:
		var own: bool = facts.get("own") is Array and (facts["own"] as Array).size() >= 3
		var tint: Color = colours[0]
		var saturation: float = float(colours[1])
		if own:
			var rgb: Array = facts["own"]
			tint = Color(float(rgb[0]), float(rgb[1]), float(rgb[2]))
			saturation = 1.0
		var stone: String = WallKits.stone_of_file(TypedRead.text(facts, "path"))
		if look.size() > 4:
			stone = str(look[4])
		if hone and stone.is_empty():
			var honed := HavensCarving.honed(mesh)
			if honed != null:
				return Palette.shade(honed, tint * step * tone, saturation, 0.0, Palette.DETAIL_NONE)
		made = SideFinish.face_material(mesh, path, stone, tint * step * tone, saturation)
	return made

static func natural_look(look: Array) -> bool:
	return look.size() > 4 and str(look[4]) == NATURAL_STONE

static func cave_look(look: Array, rock: String, facts: Dictionary) -> Array:
	if rock.is_empty() or natural_look(look):
		return look
	var path := TypedRead.text(facts, "path")
	if WallKits.stone_of_file(path).is_empty() or WallKits.bare_rock(path.trim_prefix("res://assets/").get_basename()):
		return look
	return worn_look(look, rock)

static func worn_look(look: Array, rock: String) -> Array:
	var worn: Array = look.duplicate()
	worn.resize(4)
	worn[0] = rock
	worn[1] = look[1] if look.size() > 1 else -1.0
	worn[2] = look[2] if look.size() > 2 else ""
	worn[3] = [1.0, 1.0, 1.0]
	return worn

static func cave_faces(groups: Dictionary, meshes: Dictionary, edge: String, shells: TileStore, rock: String, line: Vector3) -> Dictionary:
	var outward := Vector3.ZERO
	for face: Array in SidePieces.sides_of(edge):
		if shells.owns(str(face[0])):
			outward = RectIndex.side_normal(int(face[1]))
	if rock.is_empty() or outward == Vector3.ZERO:
		return groups
	var spur := WallKits.path_of(WallKits.stand_in(WallKits.DEFAULT_FAMILY), "spur")
	var out: Dictionary = {}
	for group: String in groups:
		var row: Array = groups[group]
		var path: String = TypedRead.text(SidePieces.row_facts(row, meshes), "path")
		var file: String = path.trim_prefix("res://assets/").get_basename()
		if not WallKits.bare_rock(file):
			out[group] = row
			continue
		var way: bool = path.get_file().begins_with("gate")
		var lone: bool = path == spur or file == "cavekit/template-detail" or path.get_file() in FREE_STANDING
		var towards: Array = []
		var away: Array = []
		for pose: Transform3D in poses_of(row[4]):
			var into: float = (line - pose.origin).dot(outward) if lone else body_back(pose, path).dot(outward)
			(towards if way or into > 0.0 else away).append(pose)
		if not away.is_empty():
			out[group] = ClosedBays.laid(row, str(row[0]), away)
		if not towards.is_empty():
			var made: Array = ClosedBays.laid(row, str(row[0]), towards)
			var worn: Array = worn_look(made[1], rock)
			worn.append(NATURAL_STONE)
			made[1] = worn
			out[group + "|cave"] = made
	return out

static func body_back(pose: Transform3D, path: String) -> Vector3:
	return pose.basis.z + pose.basis.x if path.get_file().contains("corner") else pose.basis.z

static func lining_of(finish: Dictionary, side: String) -> Dictionary:
	return TypedRead.dict(finish, "faces").get(side, finish)

func wall_finish(edge: String, finishes: Dictionary) -> ShaderMaterial:
	var faces := SidePieces.sides_of(edge)
	for face: Array in faces:
		var room := str(face[0])
		if not finishes.has(room):
			continue
		var side := int(face[1])
		if side < 0:
			continue
		var finish: Dictionary = finishes[room]
		var inside := lining_of(finish, Grid.SIDES[side])
		var kind := TypedRead.text(inside, "lining")
		var paint := TypedRead.text(inside, "inside_colour")
		var boards := Vector2(TypedRead.num(inside, "wainscot"), 0.0)
		var coat := TypedRead.text(finish, "colour")
		var reverse_kind := TypedRead.text(finish, "material")
		var exterior := true
		for other: Array in faces:
			if other != face and finishes.has(other[0]):
				var reverse := lining_of(TypedRead.dict(finishes, other[0]), RectIndex.side_name(int(other[1])))
				reverse_kind = TypedRead.text(reverse, "lining")
				coat = TypedRead.text(reverse, "inside_colour")
				boards.y = TypedRead.num(reverse, "wainscot")
				exterior = false
		# Framing belongs to a single exterior. A party wall cannot borrow
		# one neighbour's paint simply because its side was visited first.
		var timber := TypedRead.text(finish, "frame_colour") if exterior else ""
		var key := "house|%s|%s|%s|%s|%d|%s|%s|%s" % [kind, paint, reverse_kind, coat, side, exterior, boards, timber]
		if not _materials.has(key):
			var mat := HouseScans.material_for(kind, paint, Palette.HOUSE_WALL) as ShaderMaterial
			if mat == null:
				return null
			var frame := frame_material(timber)
			if frame != null:
				for field: String in ["layer", "metres", "bump", "rough", "tint"]:
					mat.set_shader_parameter("frame_" + field, frame.get_shader_parameter(field))
				mat.set_shader_parameter("frame_paint", frame.get_shader_parameter("painted_coat"))
			var step: Vector3i = Grid.OFFSETS[side]
			mat.set_shader_parameter("outer_normal", Vector3(step.x, 0, -step.y))
			var reverse_mat: ShaderMaterial = mat
			if reverse_kind != kind or coat != paint:
				reverse_mat = HouseScans.material_for(reverse_kind, coat) as ShaderMaterial
			if reverse_mat == null:
				return null
			for field: String in ["layer", "metres", "bump", "rough", "tint"]:
				mat.set_shader_parameter("outer_" + field, reverse_mat.get_shader_parameter(field))
			mat.set_shader_parameter("wainscot", boards)
			mat.set_shader_parameter("outer_paint", reverse_mat.get_shader_parameter("painted_coat"))
			mat.set_shader_parameter("exterior", exterior)
			mat.set_shader_parameter("plank_siding", exterior and reverse_kind in ["plank", "boards"])
			_materials[key] = mat
		return _materials[key]
	return null

static func panel_facts(facts: Dictionary) -> bool:
	return facts.get("piece", "") in ["wall", "wall_half", "wall_detail"] and not facts.has("flat") \
			and not facts.get("box", false) and float(facts.get("depth", 0.0)) > 0.0

static func paired_panels(groups: Dictionary, meshes: Dictionary) -> bool:
	var supports: Dictionary[Vector3, int] = {}
	for row: Array in groups.values():
		var key := str(row[0])
		var lining := key.ends_with(":lining")
		if not lining and not panel_facts(meshes.get(key, {})):
			continue
		for pose: Transform3D in poses_of(row[4]):
			supports[pose.origin] = supports.get(pose.origin, 0) + (-1 if lining else 1)
	return not supports.is_empty() and supports.values().all(func(balance: int) -> bool: return balance == 0)

static func bay_box(tool: SurfaceTool, clip: Rect2, part: Rect2, depth: float, channel: float, front: float = 1.0) -> void:
	var area := part.intersection(clip)
	if not area.has_area():
		return
	tool.set_uv2(Vector2(channel, 0))
	var at := area.get_center()
	var face := minf(depth * 0.5, front)
	HouseKitCrown._append_box(tool, Vector3(area.size.x, area.size.y, face + depth * 0.5), Transform3D(Basis.IDENTITY, Vector3(at.x, at.y, (face - depth * 0.5) * 0.5)))

static func set_back(planned: bool) -> float:
	return HouseKitCrown.LAP_STEP if planned else 0.0

static func glazed_field(tool: SurfaceTool, field: Vector3, glass: Rect2, height: float, front: float, face: float) -> void:
	var bay := Rect2(-field.x * 0.5, (height - field.y) * 0.5, field.x, field.y)
	var rim := glass.grow(0.13)
	bay_box(tool, bay, Rect2(bay.position.x, bay.position.y, bay.size.x, rim.position.y - bay.position.y), field.z, 0, face)
	bay_box(tool, bay, Rect2(bay.position.x, rim.end.y, bay.size.x, bay.end.y - rim.end.y), field.z, 0, face)
	if rim.position.x > bay.position.x:
		bay_box(tool, bay, Rect2(bay.position.x, rim.position.y, rim.position.x - bay.position.x, rim.size.y), field.z, 0, face)
	if rim.end.x < bay.end.x:
		bay_box(tool, bay, Rect2(rim.end.x, rim.position.y, bay.end.x - rim.end.x, rim.size.y), field.z, 0, face)
	bay_box(tool, bay, Rect2(rim.position.x - 0.09, rim.position.y - 0.08, rim.size.x + 0.18, 0.08), 1.0, -1, front)
	bay_box(tool, bay, Rect2(rim.position.x - 0.06, rim.end.y, rim.size.x + 0.12, 0.09), 1.0, -1, front)
	for x: float in [rim.position.x, glass.end.x]:
		bay_box(tool, bay, Rect2(x, glass.position.y, 0.13, glass.size.y), 0.96, -1, front)
	for y: float in [rim.position.y, glass.end.y]:
		bay_box(tool, bay, Rect2(rim.position.x, y, rim.size.x, 0.13), 1.0, -1, front)
	for x: float in [rim.position.x - 0.065, rim.end.x]:
		bay_box(tool, bay, Rect2(x, rim.position.y, 0.065, rim.size.y), 0.99, -1, front)
	for x: float in [rim.position.x, rim.end.x - 0.16]:
		bay_box(tool, bay, Rect2(x, rim.position.y - 0.26, 0.16, 0.18), 0.98, -1, front)
		bay_box(tool, bay, Rect2(x + 0.03, rim.position.y - 0.35, 0.10, 0.09), 0.96, -1, front)
	bay_box(tool, bay, Rect2(rim.position.x - 0.13, rim.end.y + 0.09, rim.size.x + 0.26, 0.075), 0.97, -1, front)
	var mid := glass.get_center()
	var pane := glass.size / Vector2(2, 3)
	for col: int in 2:
		for row: int in 3:
			var corner := glass.position + pane * Vector2(col, row)
			bay_box(tool, bay, Rect2(corner, pane), 0.58, -2.0 - (row * 2 + col) * 0.125)
	bay_box(tool, bay, Rect2(mid.x - 0.045, glass.position.y, 0.09, glass.size.y), 0.75, -1, front)
	for fraction: float in [0.33, 0.67]:
		bay_box(tool, bay, Rect2(glass.position.x, glass.position.y + fraction * glass.size.y - 0.035, glass.size.x, 0.07), 0.70, -1, front)

static func knee_brace(tool: SurfaceTool, size: Vector3, beam: float, hand: float, back: float) -> void:
	var shoulder := beam * 0.5
	var top := size.y - beam
	var reach := minf(0.90, minf(size.x * 0.5 - shoulder - beam, top - beam * 2.0))
	var half_cut := beam * 0.68
	if reach <= half_cut:
		return
	var corners: Array[Vector3] = [
		Vector3(shoulder, top - reach - half_cut, 0),
		Vector3(shoulder + reach + half_cut, top, 0),
		Vector3(shoulder + reach - half_cut, top, 0),
		Vector3(shoulder, top - reach + half_cut, 0)]
	if hand < 0:
		corners.reverse()
		for i: int in corners.size():
			corners[i].x *= -1.0
	var depth := Vector3.BACK * size.z * 0.495
	for i: int in corners.size():
		corners[i].z = back
	var a := corners[0]
	var b := corners[1]
	var c := corners[2]
	var d := corners[3]
	HouseKitCrown._emit_quad(tool, a + depth, b + depth, c + depth, d + depth, Vector3.BACK)
	HouseKitCrown._emit_quad(tool, d - depth, c - depth, b - depth, a - depth, Vector3.FORWARD)
	for i: int in corners.size():
		var start := corners[i]
		var end := corners[(i + 1) % corners.size()]
		var normal := (end - start).cross(Vector3.BACK).normalized()
		HouseKitCrown._emit_quad(tool, start - depth, end - depth, end + depth, start + depth, normal)

func wall_panel(facts: Dictionary) -> Mesh:
	var size := Vector3(float(facts["width"]), float(facts["height"]), 1.0 / float(facts["depth"]))
	var framing: Array = facts.get("framing", ["stud", "brace"] if str(facts["piece"]) == "wall_detail" else [])
	var glass: Rect2 = facts.get("glass", Rect2())
	var key := "house|panel|%s|%s|%s" % [size, framing, glass]
	if not _meshes.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var beam := 0.16
		var field := Vector3(size.x, size.y - 2.0 * beam, size.z * FIELD)
		var planned := "planned" in framing
		var behind := set_back(planned)
		var face := field.z * 0.5 - behind
		var inner := Vector3(size.x, size.y, size.z * (0.5 + INNER_FRONT) - behind) if planned else size
		var back := (inner.z - size.z) * 0.5
		if glass.has_area():
			glazed_field(tool, field, glass, size.y, GLASS_BACK if planned else 1.0, face)
		else:
			tool.set_uv2(Vector2.ZERO)
			HouseKitCrown._append_box(tool, field - Vector3.BACK * behind, Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, -behind * 0.5)))
		tool.set_uv2(Vector2(-1, 0))
		for y: float in [beam * 0.5, size.y - beam * 0.5]:
			HouseKitCrown._append_box(tool, Vector3(size.x, beam, size.z - behind), Transform3D(Basis.IDENTITY, Vector3(0, y, -behind * 0.5)))
		if "battens" in framing:
			for hand: float in [-1.0, 1.0]:
				var x := hand * (size.x * 0.5 - 0.055)
				var rect := Rect2(x - 0.055, beam, 0.11, field.y)
				if glass.has_area() and glass.grow(0.27).intersects(rect):
					continue
				var at := Vector3(x, size.y * 0.5, size.z * 0.475 - behind)
				HouseKitCrown._append_box(tool, Vector3(0.11, field.y, size.z * 0.05), Transform3D(Basis.IDENTITY, at))
		if glass.has_area():
			framing = []
		if "stud" in framing or "brace" in framing:
			HouseKitCrown._append_box(tool, Vector3(beam, field.y, inner.z), Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, back)))
		if "mid_rail" in framing:
			var width := (size.x - beam) * 0.5
			for hand: float in [-1.0, 1.0]:
				var middle := Vector3(hand * (width + beam) * 0.5, size.y * 0.45, back)
				HouseKitCrown._append_box(tool, Vector3(width, beam, inner.z * 0.98), Transform3D(Basis.IDENTITY, middle))
		if "brace" in framing:
			for hand: float in [-1.0, 1.0]:
				knee_brace(tool, inner, beam, hand, back)
		_meshes[key] = GpuReadback.made(tool)
	return _meshes[key]

func piece_finish(finish: ShaderMaterial, mesh_name: String) -> ShaderMaterial:
	if finish == null or mesh_name.trim_suffix(":m").get_file() != "gate":
		return finish
	return frame_material()

func frame_material(paint: String = "") -> ShaderMaterial:
	var key := "house|gate|" + paint
	if not _materials.has(key):
		_materials[key] = HouseScans.material_for("timber", paint, Palette.HOUSE_WALL) as ShaderMaterial
	return _materials[key]

static func warm_drawn() -> Array[Dictionary]:
	var kit := SideKitDraw.new()
	var finish := HouseScans.material_for("plaster", "", Palette.HOUSE_WALL) as ShaderMaterial
	var drawn: Array[Dictionary] = []
	for faded: bool in [false, true]:
		var holder := Node3D.new()
		for glass: Rect2 in [Rect2(), Rect2(-0.5, 1.0, 1.0, 1.2)]:
			var poses: Array[Transform3D] = [Transform3D.IDENTITY]
			kit.panel_batch(holder, poses, 1, finish, [], glass)
		HouseKitCrown.add_course(holder, "HouseFrame", [AABB(Vector3.ZERO, Vector3.ONE)], kit.frame_material())
		HouseKitCrown.add_course(holder, "Foundation", [AABB(Vector3.ZERO, Vector3.ONE)], HouseScans.material_for("stone"))
		for look: String in BakedRooms.PIECE_LOOKS:
			for piece: String in WallPieces.PIECES:
				var name: String = "%s/%s" % [look, piece]
				warm_layer(holder, kit.mesh_of(name, {"piece": piece, "look": look}), kit.piece_finish(finish, name))
		kit.add_carving(holder, "bay-window", 0, 1.0, PackedFloat32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0]), FarLevels.bias_of([Transform3D.IDENTITY]))
		kit.warm_baked(holder, finish)
		for layer: Node in holder.get_children():
			var opaque: Material = Chamber.opaque_of(layer)
			if faded and opaque != null:
				(layer as GeometryInstance3D).material_override = PieceSurfaces.translucent_copy(opaque)
		drawn.append({"piece": holder, "bare": true})
	return drawn

func warm_baked(holder: Node3D, finish: ShaderMaterial) -> void:
	var pieces := SidePieces.new()
	if not pieces.read(BakeFolder.folder().path_join(SidePieces.FILE)):
		push_error("SideKitDraw: " + pieces.reason)
		return
	for mesh_name: String in pieces.kit_meshes:
		var facts: Dictionary = pieces.kit_meshes[mesh_name]
		var shape: Mesh = box_of(mesh_name, facts, Vector3(1.0, 1.0, TypedRead.num(facts, "depth"))) if TypedRead.flag(facts, "box") else mesh_of(mesh_name, facts)
		warm_layer(holder, shape, piece_finish(finish, mesh_name))
		if shape != null:
			warm_layer(holder, shape, material_of(shape, mesh_name, [], 0, facts))
		if not WallKits.stone_of_file(TypedRead.text(facts, "path")).is_empty():
			warm_layer(holder, shape, RockSkin.shared(Color.WHITE, NATURAL_STONE))
		if panel_facts(facts):
			var panel: Mesh = wall_panel(facts)
			warm_layer(holder, panel, piece_finish(finish, mesh_name))
			warm_layer(holder, panel, _make_material(panel, [], 0, facts))

static func warm_layer(holder: Node3D, shape: Mesh, material: Material) -> void:
	if shape == null:
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = shape
	multi.instance_count = 1
	var layer: MultiMeshInstance3D = DrawReach.batch(multi, FarLevels.bias_of([Transform3D.IDENTITY]))
	BatchPoses.keep(layer, [Transform3D.IDENTITY])
	layer.material_override = material
	layer.set_meta("opaque_material", material)
	holder.add_child(layer)

static func site_facts(catalogue: MapCatalogue, sockets: Dictionary) -> Dictionary:
	var beds: Dictionary[String, float] = {}
	for id: String in sockets:
		var socket: Vector2 = sockets[id]
		beds[id] = ModelFooting.storey_bed(catalogue, id, socket.x)
	var courses := planned_courses(catalogue, sockets)
	return {"beds": beds, "courses": courses, UNTILED: untiled_sides(catalogue, courses)}

const UNTILED := "untiled"

static func untiled_sides(catalogue: MapCatalogue, courses: Dictionary) -> Dictionary[Vector4i, PackedStringArray]:
	var found: Dictionary[Vector4i, PackedStringArray] = {}
	if courses.is_empty():
		return found
	var pieces := SidePieces.of(BakedEdges.of(catalogue))
	var whole := WholeHouse.all_rooms()
	for edge: String in courses:
		if pieces.in_tile(edge):
			continue
		for face: Array in SidePieces.sides_of(edge):
			var id := str(face[0])
			var side := TypedRead.int_val(face[1])
			if side < 0 or not whole.has(id):
				continue
			var tile: Variant = tile_under(pieces, pieces.way_middle(catalogue.layout, edge, id, side), id)
			if tile == null:
				push_error("no tile of sides holds the %s wall of the whole house of %s" % [Grid.SIDES[side], id])
				continue
			var key: Vector4i = tile
			var listed: PackedStringArray = found.get(key, PackedStringArray())
			if not listed.has(edge):
				listed.append(edge)
			found[key] = listed
	return found

static func tile_under(pieces: SidePieces, middle: Vector3, id: String) -> Variant:
	for tile: Vector4i in pieces.tiles_of_room(id):
		if tile.z == floori(middle.x / SidePieces.TILE) and tile.w == floori(-middle.z / SidePieces.TILE):
			return tile
	return null

static func planned_courses(catalogue: MapCatalogue, sockets: Dictionary) -> Dictionary:
	var result := {}
	if sockets.is_empty():
		return result
	var edges := BakedEdges.of(catalogue)
	if edges == null or not edges.loaded():
		return result
	var pieces := SidePieces.of(edges)
	if pieces == null:
		return result
	var whole := {}
	for id: String in WholeHouse.all_rooms():
		if sockets.has(id):
			whole[id] = true
	for id: String in sockets:
		for side: int in Grid.SIDES.size():
			var stands := not whole.has(id)
			for key: String in pieces.keys_along(edges, catalogue.layout, id, side):
				var planned := whole.has(id) or not pieces.held.has(key) and pieces.wall_layout(key).is_empty()
				if not pieces.draws(key) or not planned or not pieces.covered_rooms(catalogue, key).is_empty():
					continue
				if not whole.has(id) and SidePieces.sides_of(key).any(func(face: Array) -> bool: return TypedRead.int_val(face[1]) >= 0 and whole.has(str(face[0]))):
					continue
				stands = true
				var way := way_on(pieces, catalogue, key, id, side)
				var stretch := pieces.stretch_of(catalogue.layout, key, id)
				var offset := stretch_offset(catalogue.layout, id, side, stretch)
				var length := (stretch.y - stretch.x) * Grid.SIZE
				var spans := WholeHouse.spans_on(way, id, length, offset) if whole.has(id) else course_spans(way, id, length, offset)
				if not spans.is_empty():
					result[key] = {"spans": spans, "way": way}
					var beside := SharedSides.name_on(pieces, catalogue, key, sockets, whole, length) if whole.has(id) else {}
					if not beside.is_empty():
						result[key][SharedSides.BESIDE] = beside
			if not stands:
				push_error("the whole house of %s has no edge to stand its %s wall on" % [id, Grid.SIDES[side]])
	SharedSides.keep_piers(pieces, catalogue, result, whole)
	return result

static func way_on(pieces: SidePieces, catalogue: MapCatalogue, edge: String, id: String, side: int) -> Dictionary:
	return WayRecords.side_row(catalogue, id, Grid.SIDES[side]) if edge == pieces.key_of(BakedEdges.of(catalogue), id, side) else TypedRead.dict(WayRecords.sides(catalogue), edge)

static func stretch_offset(layout: MapLayout, id: String, side: int, stretch: Vector2) -> Vector2:
	var whole := RectIndex.side_span(layout.rect_of(id), side)
	var along := (stretch.x + stretch.y - whole.x - whole.y) * 0.5 * Grid.SIZE / (whole.y - whole.x)
	return Vector2(0.0, along) if side % 2 == 0 else Vector2(along, 0.0)

static func course_spans(way: Dictionary, id: String, length := Grid.SIZE, offset := Vector2.ZERO) -> Array:
	var half := length * 0.5
	var face := Grid.SIZE * 0.5 - 0.5
	if way.is_empty():
		return [{"from":-half, "to":half, "kind":"wall", "face":face}]
	for side: Dictionary in TypedRead.dict(way, "faces").values():
		if TypedRead.text(side, "room") != id or TypedRead.flag(side, "secret") or WayRecords.unseen(side) or TypedRead.text(way, "drawer") != WayObject.DRAWER:
			continue
		var window := TypedRead.dict(side, "window")
		var at := TypedRead.arr(window, "at")
		var width := TypedRead.num(window, "width", 0.0)
		var gap := maxf(2.0, width * 0.5 + 0.2)
		if at.size() != 2 or width <= 0.0 or width >= Grid.SIZE * 0.5 or gap > half \
				or minf(absf(TypedRead.num_of(at[0]) - offset.x), absf(TypedRead.num_of(at[1]) - offset.y)) > 0.01:
			return []
		return [{"from":-half, "to":-gap, "kind":"wall", "face":face}, {"from":-gap, "to":gap, "kind":"gate", "face":face},
			{"from":gap, "to":half, "kind":"wall", "face":face}]
	return []

static func wall_seats(edge: String, sockets: Dictionary, level: int) -> Array[Vector3]:
	var seats: Array[Vector3] = []
	for face: Array in SidePieces.sides_of(edge):
		var socket: Vector2 = sockets.get(face[0], Vector2.ZERO)
		var side := int(face[1])
		if socket.y <= 0.0 or side < 0:
			continue
		var seat := Vector3(socket.x - level * Grid.LEVEL_HEIGHT, socket.y, side)
		if seats.is_empty() or not Vector2(seats[0].x, seats[0].y).is_equal_approx(Vector2(seat.x, seat.y)):
			seats.append(seat)
	return seats

static func wall_line(pieces: SidePieces, edge: String, sockets: Dictionary, layout: MapLayout, tile: Vector4i) -> Vector4:
	for face: Array in SidePieces.sides_of(edge):
		var id := str(face[0])
		if sockets.has(id):
			var stretch := pieces.stretch_of(layout, edge, id)
			var middle := pieces.way_middle(layout, edge, id, int(face[1])) - Vector3(tile.z * SidePieces.TILE, 0, -tile.w * SidePieces.TILE)
			return Vector4(middle.x, middle.y, middle.z, (stretch.y - stretch.x) * Grid.SIZE * 0.5)
	return Vector4.ZERO

static func along_side(layout: MapLayout, id: String, side: int, line: Vector3, tile: Vector4i, windows: Array) -> Array:
	var rect := layout.rect_of(id)
	var middle := RectIndex.stretch_middle(rect, side, RectIndex.side_span(rect, side)) - Vector3(tile.z * SidePieces.TILE, 0, -tile.w * SidePieces.TILE)
	var shift := (line - middle).dot(Vector3.UP.cross(RectIndex.side_normal(side)))
	return windows.map(func(glass: Rect2) -> Rect2: return Rect2(glass.position - Vector2(shift, 0.0), glass.size))

static func shifted_spans(spans: Array, shift: float) -> Array:
	return spans.map(func(span: Dictionary) -> Dictionary: return span.merged({"from": TypedRead.num(span, "from") + shift, "to": TypedRead.num(span, "to") + shift}, true))

static func spans_beside(pieces: SidePieces, catalogue: MapCatalogue, edge: String, id: String, side: int, line: Vector3, tile: Vector4i, neighbours: Array[String]) -> Array:
	var house_finishes := BuildingIndex.resolved(catalogue, "finishes")
	var tangent := Vector3.UP.cross(RectIndex.side_normal(side))
	var beside: Array = []
	for key: String in pieces.keys_along(BakedEdges.of(catalogue), catalogue.layout, id, side):
		if key == edge or not pieces.draws(key) or not pieces.covered_rooms(catalogue, key).is_empty():
			continue
		var finishes := HouseWays.finishes_on(catalogue, key, house_finishes)
		if SidePieces.sides_of(key).any(func(face: Array) -> bool: return str(face[0]) != id and finishes.has(face[0])):
			continue
		var middle := pieces.way_middle(catalogue.layout, key, id, side) - Vector3(tile.z * SidePieces.TILE, 0, -tile.w * SidePieces.TILE)
		neighbours.append(key)
		beside.append_array(shifted_spans(edge_spans(catalogue, pieces, key, false, id), (middle - line).dot(tangent)))
	return beside

static func frame_edge(pieces: SidePieces, catalogue: MapCatalogue, id: String, side: int, shared := false) -> String:
	var courses := BuildingIndex.resolved(catalogue, "courses")
	var owners := BuildingIndex.resolved(catalogue, "owners")
	for key: String in pieces.keys_along(BakedEdges.of(catalogue), catalogue.layout, id, side):
		var alone := shared or SidePieces.sides_of(key).all(func(face: Array) -> bool: return str(face[0]) == id or not owners.has(face[0]))
		if alone and pieces.draws(key) and pieces.covered_rooms(catalogue, key).is_empty() \
				and (courses.has(key) or not pieces.wall_spans(pieces.wall_layout(key)).is_empty()):
			return key
	return ""

static func frame_centre(layout: MapLayout, id: String, side: int, tile: Vector4i) -> Vector3:
	var rect := layout.rect_of(id)
	var deep := (rect.size.x if side % 2 == 0 else rect.size.y) * Grid.SIZE * 0.5
	var middle := RectIndex.stretch_middle(rect, side, RectIndex.side_span(rect, side))
	return middle - Vector3(tile.z * SidePieces.TILE, 0, -tile.w * SidePieces.TILE) - RectIndex.side_normal(side) * (deep - HouseKitCrown.PROUD)

static func panel_runs(spans: Array, seats: Array[Vector3], line: Vector3, bed: float, bases: Array[AABB], tiled := true, sharers := 1) -> Array[Transform3D]:
	var poses: Array[Transform3D] = []
	for seat: Vector3 in seats:
		var normal := RectIndex.side_normal(int(seat.z))
		var tangent := Vector3.UP.cross(normal)
		var thickness := 1.0 / maxi(seats.size(), sharers)
		var centre := line - normal * (1.0 - thickness) * 0.5
		var foot := foundation_top(seat.x)
		centre.y = foot
		for span: Dictionary in spans:
			if span["kind"] != "wall":
				continue
			var start := float(span["from"])
			var length := float(span["to"]) - start
			var bays := ceili(length / 4.0)
			if bays <= 0:
				continue
			var width := length / bays
			for i: int in bays:
				var at := centre + tangent * (start + (i + 0.5) * width)
				var along := at.x if absf(tangent.x) > 0.5 else -at.z
				if tiled and (along < 0.0 or along >= SidePieces.TILE):
					continue
				var basis := Basis(tangent * width, Vector3.UP * (seat.y + foundation_drop()), normal * thickness)
				poses.append(Transform3D(basis, at))
				var depth := foot - bed
				if depth > 0.001:
					var size := tangent.abs() * width + normal.abs() * thickness + Vector3.UP * depth
					bases.append(AABB(at - Vector3.UP * depth * 0.5 - size * 0.5, size))
	return poses

static func foundation_drop() -> float:
	return -SurfaceRank.offset(SurfaceRank.Layer.FOUNDATION)

static func foundation_top(floor_y: float) -> float:
	return floor_y - foundation_drop()

static func corner_blocks(joint: Vector3, outward: Vector3, height: float, drop: float, timber: bool,
		bases: Array[AABB], posts: Array[AABB]) -> void:
	var corner := joint + outward * 0.16
	var top := foundation_top(joint.y)
	var base := maxf(0.0, drop - foundation_drop())
	var stone := base if timber else drop + height
	var courses := clampi(roundi(stone / 0.39), 1, 64)
	var rise := stone / courses
	if base > 0.0:
		bases.append(AABB(corner - Vector3(0.36, drop, 0.36), Vector3(0.72, base, 0.72)))
	if stone > 0.0:
		if not timber:
			bases.append(AABB(Vector3(corner.x - 0.36, top, corner.z - 0.36), Vector3(0.72, height + foundation_drop(), 0.72)))
		for i: int in courses:
			var size := Vector3(0.90, rise * 0.97, 0.78) if i % 2 == 0 else Vector3(0.78, rise * 0.97, 0.90)
			var at := corner + Vector3.UP * ((i + 0.5) * rise - drop)
			bases.append(AABB(at - size * 0.5, size))
	if timber:
		for section: Vector2 in [Vector2(0.80, 0.72), Vector2(0.72, 0.80)]:
			var size := Vector3(section.x, height * 0.98, section.y)
			posts.append(AABB(corner + Vector3.UP * height * 0.01 - Vector3(section.x, 0, section.y) * 0.5, size))
		var collar := minf(0.18, height * 0.2)
		posts.append(AABB(corner + Vector3(-0.44, -foundation_drop(), -0.44), Vector3(0.88, collar + foundation_drop(), 0.88)))
		posts.append(AABB(corner + Vector3(-0.44, height - collar, -0.44), Vector3(0.88, collar, 0.88)))

static func wall_bed(catalogue: MapCatalogue, rooms: PackedStringArray, level: int, seat: float) -> float:
	var beds := BuildingIndex.resolved(catalogue, "beds")
	var layout := catalogue.layout
	var bed := seat
	for room: String in rooms:
		if layout.room_table.has(room):
			var foot := float(beds[room]) if beds.has(room) else SpaceRead.floor_in_frame(layout, room, layout.frame_of(room))
			bed = minf(bed, foot - level * Grid.LEVEL_HEIGHT)
	return bed

static func join_corner(holder: Node3D, pieces: SidePieces, catalogue: MapCatalogue, id: String,
		seat: Vector3, line: Vector3, half: float, stretch: Vector2, spans: Array, bed: float, tile: Vector4i, bases: Array[AABB], finish: Dictionary, neighbours: Array[String]) -> PackedStringArray:
	var relied := PackedStringArray()
	var side := int(seat.z)
	var rect := catalogue.layout.rect_of(id)
	var timber := TypedRead.text(finish, "material") not in ["stone", "brick", "rubble"]
	var posts: Array[AABB] = []
	var head := seat.x + seat.y
	for turn: int in [3, 1]:
		var next := (side + turn) % 4
		var end := RectIndex.side_line(rect, next)
		if not ends_at(stretch, end) or not walled_at(spans, stretch, side, end):
			continue
		var edge := corner_edge(pieces, catalogue, id, side, next)
		if edge.is_empty() or not pieces.covered_rooms(catalogue, edge).is_empty():
			continue
		var borrowed := pieces.lent(edge)
		var rooms := corner_rooms(pieces, catalogue, id, edge, next)
		if turn == 1 and not borrowed or holds_house(catalogue, rooms, id):
			continue
		var open := PackedStringArray()
		if borrowed:
			var across := walls_across(catalogue, pieces, id, side, next)
			neighbours.append_array(across.keys())
			if across.is_empty():
				continue
			for key: String in across:
				if not across[key]:
					open.append(key)
		else:
			neighbours.append(edge)
			if not walled_at(edge_spans(catalogue, pieces, edge, false, id), pieces.stretch_of(catalogue.layout, edge, id), next, RectIndex.side_line(rect, side)):
				continue
		var corner := line + RectIndex.side_normal(next) * half
		if not tile_holds(corner, next):
			continue
		var posts_there := baked_posts(pieces, catalogue, tile, corner, seat.x)
		relied.append_array(open)
		for row: int in posts_there:
			relied.append(pieces.edge_of_row(row))
		var laid := baked_top(pieces, catalogue, posts_there, seat.x)
		if any_stands(pieces, catalogue, open) or laid >= head - POST_SHORT:
			continue
		corner.y = maxf(seat.x, laid)
		var foot := maxf(wall_bed(catalogue, rooms, tile.y, bed), laid)
		corner_blocks(corner, RectIndex.side_normal(side) + RectIndex.side_normal(next), head - corner.y, maxf(0.0, seat.x - foot), timber, bases, posts)
	if not posts.is_empty():
		HouseKitCrown.add_course(holder, "CornerPost", posts, HouseScans.material_for("timber", TypedRead.text(finish, "frame_colour")))
	return relied

static func tile_holds(corner: Vector3, next: int) -> bool:
	var inside := corner - RectIndex.side_normal(next) * 0.3
	return Rect2(Vector2.ZERO, Vector2.ONE * SidePieces.TILE).has_point(Vector2(inside.x, -inside.z))

static func baked_posts(pieces: SidePieces, catalogue: MapCatalogue, tile: Vector4i, corner: Vector3, floor_y: float) -> PackedInt32Array:
	var rows: Array[int] = []
	for row: int in pieces.posts_near(tile, corner, JoinedWalls.PIER_REACH):
		if pieces.width_of_row(row) >= WALL_DEEP and pieces.top_of_row(row) > floor_y and lays_baked(pieces, catalogue, pieces.edge_of_row(row)):
			rows.append(row)
	return stacked(pieces, rows, floor_y)

static func stacked(pieces: SidePieces, rows: Array[int], floor_y: float) -> PackedInt32Array:
	var found := PackedInt32Array()
	var ordered := rows.duplicate()
	ordered.sort_custom(func(one: int, other: int) -> bool: return pieces.foot_of_row(one) < pieces.foot_of_row(other))
	var top := floor_y
	for row: int in ordered:
		if pieces.foot_of_row(row) > top + POST_SHORT:
			break
		found.append(row)
		top = maxf(top, pieces.top_of_row(row))
	return found

static func baked_top(pieces: SidePieces, catalogue: MapCatalogue, rows: PackedInt32Array, floor_y: float) -> float:
	var shown: Array[int] = []
	for row: int in rows:
		if pieces.stands(pieces.edge_index[pieces.edge_of_row(row)], catalogue):
			shown.append(row)
	var top := -INF
	for row: int in stacked(pieces, shown, floor_y):
		top = maxf(top, pieces.top_of_row(row))
	return top

static func any_stands(pieces: SidePieces, catalogue: MapCatalogue, keys: PackedStringArray) -> bool:
	for key: String in keys:
		if pieces.stands(pieces.edge_index[key], catalogue):
			return true
	return false

static func low_side(catalogue: MapCatalogue, edge: String) -> bool:
	if catalogue == null or not BakedEdges.stands(catalogue):
		return false
	var ways := BakedEdges.of(catalogue)
	for face: Array in SidePieces.sides_of(edge):
		var way := ways.record_at(str(face[0]), int(face[1]))
		if way == null or way.key != edge:
			continue
		for field: String in ["kit_a", "kit_b"]:
			if TypedRead.num(TypedRead.dict(way.kit_facts, field), "low") > 0.0:
				return true
	return false

static func row_stands(edge: String, pieces: SidePieces, catalogue: MapCatalogue, warns := true) -> bool:
	for side: String in StreetRow.edges_of(StreetRow.on(edge)):
		if not hidden_ways(catalogue, side).is_empty():
			return false
	return StreetRow.stands(edge, pieces, catalogue, warns)

static func lays_baked(pieces: SidePieces, catalogue: MapCatalogue, edge: String) -> bool:
	var whole := not WholeHouse.faces_on(edge, BuildingIndex.resolved(catalogue, "finishes")).is_empty()
	if whole and not SharedSides.lays_baked(catalogue, edge):
		return false
	if not pieces.draws(edge) or not pieces.seen_outside(pieces.edge_index[edge], catalogue) or not whole and not pieces.inside_rooms(catalogue, edge).is_empty():
		return false
	if TypedRead.dict_of(JsonFile.fixed(StreetDressing.FENCES)).has(edge) and StreetDressing.fence_side(catalogue, edge, edge.get_slice(":", 0)) >= 0:
		return false
	if row_stands(edge, pieces, catalogue, false):
		return false
	return whole or wall_seats(edge, BuildingIndex.resolved(catalogue, "sockets"), 0).is_empty() or low_side(catalogue, edge) or edge_spans(catalogue, pieces, edge).is_empty()

static func corner_edge(pieces: SidePieces, catalogue: MapCatalogue, id: String, side: int, next: int) -> String:
	var line := RectIndex.side_line(catalogue.layout.rect_of(id), side)
	for key: String in pieces.keys_along(BakedEdges.of(catalogue), catalogue.layout, id, next):
		if not key.is_empty() and ends_at(pieces.stretch_of(catalogue.layout, key, id), line):
			return key
	return ""

static func corner_rooms(pieces: SidePieces, catalogue: MapCatalogue, id: String, edge: String, next: int) -> PackedStringArray:
	if pieces.lent(edge):
		return PackedStringArray(catalogue.layout.beside(id, next))
	return PackedStringArray(SidePieces.sides_of(edge).map(func(face: Array) -> String: return str(face[0])))

static func holds_house(catalogue: MapCatalogue, rooms: PackedStringArray, own: String) -> bool:
	var sockets := BuildingIndex.resolved(catalogue, "sockets")
	for room: String in rooms:
		if room != own and sockets.has(room):
			return true
	return false

static func walls_across(catalogue: MapCatalogue, pieces: SidePieces, id: String, side: int, next: int) -> Dictionary[String, bool]:
	var layout := catalogue.layout
	var corner := RectIndex.side_line(layout.rect_of(id), side)
	var walls: Dictionary[String, bool] = {}
	var back := (next + 2) % 4
	for other: String in layout.beside(id, next):
		for key: String in pieces.keys_along(BakedEdges.of(catalogue), layout, other, back):
			if not pieces.draws(key) or pieces.held.has(key):
				continue
			var stretch := pieces.stretch_of(layout, key, other)
			if corner >= stretch.x - MapLayout.RECT_EPSILON and corner <= stretch.y + MapLayout.RECT_EPSILON:
				walls[key] = walled_at(edge_spans(catalogue, pieces, key, false, other), stretch, back, corner)
	return walls

static func walled_at(spans: Array, stretch: Vector2, side: int, corner: float) -> bool:
	if spans.is_empty():
		return false
	var from := TypedRead.num(TypedRead.dict_of(spans[0]), "from")
	var to := TypedRead.num(TypedRead.dict_of(spans[-1]), "to")
	var share := (corner - stretch.x) / (stretch.y - stretch.x)
	var at := lerpf(from, to, share if side >= 2 else 1.0 - share)
	return RoomBuild.wall_run({"walled": true, "stretches": spans}, maxf(from, at - CORNER_WALL), minf(to, at + CORNER_WALL))

static func ends_at(stretch: Vector2, corner: float) -> bool:
	return minf(absf(stretch.x - corner), absf(stretch.y - corner)) <= MapLayout.RECT_EPSILON

static func bay_glass(pose: Transform3D, line: Vector3, windows: Array, spans: Array) -> Rect2:
	var width := pose.basis.x.length()
	var height := pose.basis.y.length()
	var x := (pose.origin - line).dot(pose.basis.x.normalized())
	var bay := Rect2(x - width * 0.5, 0.0, width, height)
	for glass: Rect2 in windows:
		var raised := Rect2(glass.position + Vector2(0.0, foundation_drop()), glass.size)
		var frame := raised.grow(0.13)
		if not frame.intersects(bay) or frame.position.y < 0.16 or frame.end.y > height - 0.16:
			continue
		if not RoomBuild.wall_run({"walled": true, "stretches": spans}, frame.position.x, frame.end.x):
			continue
		var scale := Vector2(4.0 / width, 4.0 / height)
		return Rect2((raised.position - Vector2(x, 0)) * scale, raised.size * scale)
	return Rect2()

func planned_panels(holder: Node3D, poses: Array[Transform3D], spans: Array, seats: Array[Vector3], line: Vector3, finish: Material, framing: Array, windows: Array, more: Array = []) -> Vector2i:
	var groups := {}
	for pose: Transform3D in poses:
		var glass := bay_glass(pose, line, windows, spans + more)
		if not groups.has(glass):
			groups[glass] = [] as Array[Transform3D]
		(groups[glass] as Array[Transform3D]).append(pose)
	for glass: Rect2 in groups:
		panel_batch(holder, groups[glass] as Array[Transform3D], seats.size(), finish, framing, glass)
	return Vector2i(poses.size(), groups.size())

func panel_batch(holder: Node3D, poses: Array[Transform3D], seats: int, finish: Material, framing: Array, glass: Rect2) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = wall_panel({"width":4.0, "height":4.0, "depth":1.0, "piece":"wall_detail", "framing":framing, "glass":glass})
	multi.instance_count = poses.size()
	for i: int in poses.size():
		var pose := HouseWays.lined(poses[i], framing).scaled_local(Vector3(0.25, 0.25, 1.0))
		poses[i] = pose
		multi.set_instance_transform(i, pose)
	var scale: float = FarLevels.bias_of(poses)
	var layer: MultiMeshInstance3D = DrawReach.batch(multi, scale)
	layer.name = "HousePanels"
	layer.material_override = finish
	layer.set_meta("opaque_material", finish)
	layer.set_meta("house_panels", seats)
	BatchPoses.keep(layer, poses)
	DrawReach.far(layer, scale, FarLevels.plan_of(poses))
	DrawReach.cast(layer)
	layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	holder.add_child(layer)

static func slimmed(box: AABB, normal: Vector3) -> AABB:
	var behind := set_back(true)
	var size := box.size + normal.abs() * (FIELD - behind - box.size.dot(normal.abs()))
	return AABB(box.get_center() - normal * behind * 0.5 - size * 0.5, size)

static func behind_frame(box: AABB, line: Vector3, normal: Vector3) -> AABB:
	var slim := slimmed(box, normal)
	var lap := set_back(true)
	var tangent := Vector3.UP.cross(normal).abs()
	var beside := (slim.get_center() - line).dot(tangent)
	if absf(beside) < 0.001:
		return AABB(slim.position + Vector3.UP * lap, slim.size - Vector3.UP * lap)
	var cut := minf(lap, slim.size.dot(tangent) * 0.5)
	return AABB(slim.position + tangent * (cut if beside > 0.0 else 0.0), slim.size - tangent * cut + Vector3.UP * lap)

static func along_tile(line: Vector3, normal: Vector3) -> bool:
	var along := line.x if absf(normal.z) > 0.5 else -line.z
	return along >= 0.0 and along < SidePieces.TILE

static func doorway(spans: Array, seat: Vector3, line: Vector3, window: Dictionary, bed: float, bases: Array[AABB], frame: Array[AABB]) -> void:
	var normal := RectIndex.side_normal(int(seat.z))
	var tangent := Vector3.UP.cross(normal)
	if not along_tile(line, normal):
		return
	var foot := foundation_top(seat.x)
	for span: Dictionary in spans:
		if span["kind"] != "gate":
			continue
		var gap := float(span["to"]) - float(span["from"])
		var width := TypedRead.num(window, "width", gap)
		var height := TypedRead.num(window, "height", seat.y)
		var jamb := (gap - width) * 0.5
		line.y = seat.x
		var section := tangent.abs() * gap + normal.abs()
		var depth := foot - bed
		if depth > 0.001:
			bases.append(AABB(Vector3(line.x, bed, line.z) - section * 0.5, section + Vector3.UP * depth))
		if jamb > 0.001:
			var rise := height + foundation_drop()
			var size := tangent.abs() * jamb + Vector3.UP * rise + normal.abs() * 1.04
			for hand: float in [-1.0, 1.0]:
				var centre := Vector3(line.x, foot, line.z) + tangent * hand * (gap - jamb) * 0.5 + Vector3.UP * rise * 0.5
				frame.append(AABB(centre - size * 0.5, size))
		if seat.y > height:
			var beam := section + Vector3.UP * (seat.y - height)
			frame.append(AABB(line + Vector3.UP * (height + beam.y * 0.5) - beam * 0.5, beam))

static func room_apron(run: AABB, centre: Vector3, normal: Vector3, cells: Vector2) -> AABB:
	var half := Vector3(cells.x, 0, cells.y) * (Grid.SIZE * 0.5)
	return wall_apron(run, centre + normal * half, normal, Vector3.UP.cross(normal).abs().dot(half))


static func wall_apron(run: AABB, edge: Vector3, normal: Vector3, half_span := Grid.SIZE * 0.5) -> AABB:
	var axis := normal.abs().max_axis_index()
	var along := Vector3.UP.cross(normal).abs().max_axis_index()
	var beyond := (run.get_center() - edge).dot(normal)
	if beyond <= run.size[axis] * 0.5 or beyond > Grid.SIZE * 0.25 or run.position.y > edge.y or run.end.y < edge.y:
		return AABB()
	var low := maxf(run.position[along], edge[along] - half_span)
	var high := minf(run.end[along], edge[along] + half_span)
	if low >= high:
		return AABB()
	var start := edge
	start[axis] += minf(0.0, beyond * normal[axis])
	start[along] = low
	start.y -= 0.32
	var size := Vector3.UP * 0.31
	size[axis] = beyond
	size[along] = high - low
	return AABB(start, size)

static func gate_threshold(apron: AABB, centre: Vector3, normal: Vector3, opening: Vector2) -> AABB:
	if not opening.is_finite() or opening.y <= 0.0 or not is_zero_approx(opening.x):
		return apron
	var along := Vector3.UP.cross(normal).abs().max_axis_index()
	var seam := centre[along]
	var near := clampf(seam, apron.position[along], apron.end[along])
	if absf(near - seam) > opening.y * 0.5 + 0.3:
		return apron
	var point := apron.position
	point[along] = seam
	return apron.expand(point)


static func ring_foot(apron: AABB, gate: bool, run: AABB) -> AABB:
	var bottom := run.position.y
	var foot := apron.expand(Vector3(apron.position.x, bottom, apron.position.z)) if bottom < apron.position.y else apron
	if not gate:
		var walk := minf(apron.end.y + Grid.LEVEL_HEIGHT - 0.5, run.end.y - run.size.y * 0.25)
		foot.size.y = maxf(foot.size.y, walk - foot.position.y)
	return foot


const INNER_FACE: Array[String] = ["house_parts/tharbad/inner-face-a", "house_parts/tharbad/inner-face-b"]
const FACE_LONG: float = 4.0
const FACE_TOP: float = 4.1
const FACE_BEHIND: float = 0.1


static func face_poses(foot: AABB, normal: Vector3, floor_y: float) -> Array[Transform3D]:
	var poses: Array[Transform3D] = []
	var along := Vector3.UP.cross(-normal)
	var length := foot.size.dot(along.abs())
	var tall := (foot.end.y - floor_y) / FACE_TOP
	if tall <= 0.0:
		return poses
	var count := maxi(1, roundi(length / FACE_LONG))
	var front := foot.get_center() - normal * foot.size.dot(normal.abs()) * 0.5
	front.y = floor_y
	var turned := Basis(along, Vector3.UP, -normal) * Basis.from_scale(Vector3(length / (count * FACE_LONG), tall, 1.0))
	for i: int in count:
		poses.append(Transform3D(turned, front + along * length * ((i + 0.5) / count - 0.5)))
	return poses


static func behind_face(foot: AABB, normal: Vector3) -> AABB:
	var core := foot
	core.size -= normal.abs() * FACE_BEHIND + Vector3.UP * FACE_BEHIND
	core.position += normal.max(Vector3.ZERO) * FACE_BEHIND
	return core


func stand_face(holder: Node3D, foot: AABB, normal: Vector3, floor_y: float) -> void:
	var poses := face_poses(foot, normal, floor_y)
	for kind: int in INNER_FACE.size():
		var laid: Array[Transform3D] = []
		for i: int in range(kind, poses.size(), INNER_FACE.size()):
			laid.append(poses[i])
		var file := INNER_FACE[kind]
		var facts := {"path": "res://assets/%s.glb" % file, "own": [1.0, 1.0, 1.0]}
		var shape := mesh_of("kit:" + file, facts)
		if laid.is_empty() or shape == null:
			continue
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = shape
		multi.instance_count = laid.size()
		for i: int in laid.size():
			multi.set_instance_transform(i, laid[i])
		var layer := DrawReach.batch(multi, FarLevels.bias_of(laid))
		layer.name = "InnerFace%d" % kind
		BatchPoses.keep(layer, laid)
		layer.material_override = material_of(shape, "kit:" + file, [], 0, facts)
		layer.set_meta("opaque_material", layer.material_override)
		DrawReach.cast(layer)
		layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		holder.add_child(layer)


func wall_runs(groups: Dictionary, pieces: SidePieces, paired: bool, merged: bool) -> Array[AABB]:
	var runs: Array[AABB] = []
	for group: String in groups:
		var row: Array = groups[group]
		if row.size() <= 7 or not bool(row[7]):
			continue
		if paired and str(row[0]).ends_with(":lining"):
			continue
		var facts: Dictionary = row[8] if row.size() > 8 else pieces.kit_meshes.get(str(row[0]), {})
		var bounds := AABB(Vector3(-0.5, 0.0, -0.5), Vector3.ONE)
		if not TypedRead.flag(facts, "box"):
			var shape: Mesh = wall_panel(facts) if paired and panel_facts(facts) else mesh_of(str(row[0]), facts)
			if shape == null:
				continue
			bounds = shape.get_aabb()
		var rows: PackedFloat32Array = row[4]
		if rows.is_empty():
			continue
		var run := BatchPoses.from_rows(rows, 0) * bounds
		for at: int in range(12, rows.size(), 12):
			run = run.merge(BatchPoses.from_rows(rows, at) * bounds)
		if merged and not runs.is_empty():
			runs[0] = runs[0].merge(run)
		else:
			runs.append(run)
	return runs


func pave_wall(catalogue: MapCatalogue, edge: String, tile: Vector4i, run: AABB,
		holder: Node3D, ring: Array, pieces: SidePieces) -> AABB:
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if tile.x == 0 or layout == null or not run.has_volume() or pieces.stands_in_earth(edge) or (ring.is_empty() and SidePieces.is_ring(edge)):
		return AABB()
	var boundary := edge if ring.is_empty() else str(ring[0])
	for face: String in boundary.trim_prefix(SidePieces.REST).split("|", false):
		var id := face.get_slice(":", 0)
		var side := Grid.SIDES.find(face.get_slice(":", 1))
		if side < 0 or not layout.room_table.has(id):
			continue
		if not ring.is_empty():
			if str(layout.frame_of(id)) != str(ring[2]):
				continue
		elif BakedRooms.sky(catalogue, id) != BakedRooms.OPEN:
			continue
		if layout.storey_of(id) != tile.y:
			continue
		var cells := layout.rect_of(id).size
		if cells != Vector2.ONE and ring.is_empty():
			continue
		var normal := RectIndex.side_normal(side)
		var centre := RectIndex.room_transform(layout, id, layout.frame_of(id)).origin
		centre -= Vector3(tile.z * SidePieces.TILE, tile.y * Grid.LEVEL_HEIGHT, -tile.w * SidePieces.TILE)
		var apron := room_apron(run, centre, normal, cells)
		if apron.has_volume():
			if ring.is_empty():
				return apron
			var gate := bool(ring[1])
			if gate:
				var opening := pieces.entrance_of(BakedEdges.of(catalogue), id, side)
				apron = gate_threshold(apron, centre, normal, opening)
			var foot := ring_foot(apron, gate, run)
			if gate:
				return foot
			stand_face(holder, foot, normal, apron.end.y)
			return behind_face(foot, normal)
	return AABB()

# Closed outdoor boundaries can have a surveyed fence instead of house
# panels. Seat the two faces together, including the drop on the low side.
static func yard_fence(holder: Node3D, centre: Vector3, normal: Vector3, height: float, drop: float, half := Grid.SIZE * 0.5, ground := Callable(), open_posts := false) -> void:
	var tangent := Vector3.UP.cross(normal)
	var pales: Array[AABB] = []
	var posts: Array[AABB] = []
	var rails: Array[Transform3D] = []
	var stand := func(along: float) -> Vector3:
		var point := centre + tangent * along
		return point + Vector3.UP * float(ground.call(point)) if ground.is_valid() else point
	var depth := height + drop + 0.22
	var sunk := Vector3.UP * (drop + 0.22)
	if not open_posts:
		var count := maxi(1, roundi(half * 8.0))
		var step := half * 2.0 / count
		for i: int in count:
			var tall := depth + 0.045 * sin(i * 7.4)
			var size := tangent.abs() * (step - 0.008) + normal.abs() * 0.13 + Vector3.UP * tall
			var point: Vector3 = stand.call((i + 0.5) * step - half) - sunk
			pales.append(AABB(point - size * 0.5 + Vector3.UP * tall * 0.5, size))
	var gaps := maxi(1, roundi(half * 0.625))
	var rail_levels: Array[float] = [0.17, 0.78, 1.0]
	if open_posts:
		rail_levels = [0.22, 0.58, 0.94]
	var last := Vector3.ZERO
	for i: int in gaps + 1:
		var size := Vector3(0.30, depth + 0.11, 0.30)
		var top: Vector3 = stand.call(lerpf(0.15 - half, half - 0.15, i / float(gaps)))
		posts.append(AABB(top - sunk - size * 0.5 + Vector3.UP * size.y * 0.5, size))
		if i > 0:
			var span := top - last
			var face := Basis(span, normal.cross(span.normalized()) * 0.14, normal * 0.24)
			for level: float in rail_levels:
				rails.append(Transform3D(face, (top + last) * 0.5 + Vector3.UP * height * level))
		last = top
	if not pales.is_empty():
		HouseKitCrown.add_course(holder, "FenceBoards", HouseKitCrown.lapped(pales, normal), HouseScans.material_for("boards", "987854"))
	HouseKitCrown.add_course(holder, "FencePosts", posts, HouseScans.material_for("oak", "664932"))
	HouseKitCrown.add_beams(holder, "FenceRails", rails, HouseScans.material_for("oak", "664932"))

static func stand_fence(holder: Node3D, pieces: SidePieces, edge: String, tile: Vector4i, catalogue: MapCatalogue, height: float, open_posts := false) -> bool:
	if catalogue == null:
		return false
	var layout := catalogue.layout
	var room := edge.get_slice(":", 0)
	var side := StreetDressing.fence_side(catalogue, edge, room)
	if side < 0:
		return false
	if height <= 0.0:
		return true
	var line := wall_line(pieces, edge, {room: true}, layout, tile)
	var centre := Vector3(line.x, line.y, line.z)
	var normal := -RectIndex.side_normal(side)
	var levels: Array[float] = []
	for face: String in edge.split("|", false):
		var id := face.get_slice(":", 0)
		levels.append(SpaceRead.floor_in_frame(layout, id, layout.frame_of(id)) - tile.y * Grid.LEVEL_HEIGHT)
	centre.y = maxf(levels[0], levels[1])
	yard_fence(holder, centre, normal, height, absf(levels[0] - levels[1]), line.w, Callable(), open_posts)
	holder.set_meta("plane_center", centre + Vector3.UP * height * 0.5)
	return true

const BROW_DROP: float = 3.0
const BROW_RAIL: float = 1.1
const BROW_OUT: float = 0.16

static func brow_room(catalogue: MapCatalogue, edge: String, sockets: Dictionary) -> String:
	var above := ""
	var house := ""
	var walled := closes_edge(catalogue, edge)
	for face: Array in SidePieces.sides_of(edge):
		var id := str(face[0])
		if not catalogue.room_table.has(id) or not (walled or catalogue.room_table.leads(id, RectIndex.side_name(int(face[1]))).is_empty()):
			return ""
		if sockets.has(id):
			house = id
		elif BakedRooms.sky(catalogue, id) == BakedRooms.OPEN:
			above = id
	if above.is_empty() or house.is_empty():
		return ""
	var ground := SpaceRead.floor_in_frame(catalogue.layout, above, catalogue.layout.frame_of(above))
	return above if ground - (sockets[house] as Vector2).x >= BROW_DROP else ""

static func rail_brow(holder: Node3D, catalogue: MapCatalogue, edge: String, sockets: Dictionary, seat: Vector3, line: Vector4, tile: Vector4i) -> void:
	var above := brow_room(catalogue, edge, sockets)
	var normal := RectIndex.side_normal(int(seat.z))
	var along := line.x if absf(normal.z) > 0.5 else -line.z
	if above.is_empty() or along < 0.0 or along >= SidePieces.TILE:
		return
	var centre := Vector3(line.x, line.y, line.z) + normal * BROW_OUT
	var layout := catalogue.layout
	var placed := RectIndex.room_transform(layout, above, layout.frame_of(above))
	centre.y = placed.origin.y - tile.y * Grid.LEVEL_HEIGHT
	var into := placed.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(tile.z * SidePieces.TILE, 0.0, -tile.w * SidePieces.TILE))
	yard_fence(holder, centre, normal, BROW_RAIL, 0.0, line.w, func(point: Vector3) -> float: return layout.ground.drawn_floor(above, into * point))

static func upper_inside(edge_rooms: PackedStringArray, finishes: Dictionary) -> PackedStringArray:
	var rooms := PackedStringArray()
	for id: String in edge_rooms:
		if finishes.has(id) and TypedRead.flag(TypedRead.dict(finishes, id), "upper"):
			rooms.append(id)
	return rooms if not rooms.is_empty() and rooms.size() == edge_rooms.size() else PackedStringArray()

func carving_of(part: String, pick: int, flat: float) -> Mesh:
	var key := "carving|%s|%d|%s" % [part, pick, str(flat)]
	if not _meshes.has(key):
		_meshes[key] = HavensCarving.new().carving(part, pick, flat)
	return _meshes[key]

func add_carving(holder: Node3D, part: String, pick: int, flat: float, rows: PackedFloat32Array, scale: float) -> Vector2i:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = carving_of(part, pick, flat)
	multi.instance_count = rows.size() / 12
	multi.buffer = rows
	var layer := DrawReach.batch(multi, scale)
	layer.name = "Carving_" + part
	DrawReach.decor(layer, 0.28)
	var material := Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE)
	layer.material_override = material
	layer.set_meta("opaque_material", material)
	layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	holder.add_child(layer)
	return Vector2i(multi.instance_count, 1)

static func stand_whole(holder: Node3D, pieces: SidePieces, catalogue: MapCatalogue, edge: String, tile: Vector4i, faces: Array[Array], finishes: Dictionary, blind: bool) -> void:
	var sockets := BuildingIndex.resolved(catalogue, "sockets")
	var marked := false
	hold_state(holder, catalogue, edge)
	for face: Array in faces:
		var room := str(face[0])
		var side := TypedRead.int_val(face[1])
		var normal := RectIndex.side_normal(side)
		var seat: Vector2 = sockets[room]
		var line := wall_line(pieces, edge, sockets, catalogue.layout, tile)
		if not along_tile(Vector3(line.x, line.y, line.z), normal) or frame_edge(pieces, catalogue, room, side, true) != edge:
			continue
		var finish := TypedRead.dict(finishes, room)
		var plan := TypedRead.dict(finish, "plan")
		var middle := frame_centre(catalogue.layout, room, side, tile) - normal * HouseKitCrown.PROUD
		var centre := Vector3(middle.x, seat.x - tile.y * Grid.LEVEL_HEIGHT, middle.z)
		var window := {} if blind else TypedRead.dict(HouseDoor.drawn_face(catalogue, room, Grid.SIDES[side]), "window")
		WholeHouse.pour(holder, catalogue, plan, side, window, WholeHouse.rows_of(finish, room, side, window), centre)
		if not marked:
			marked = true
			var span := WholeHouse.span_of(TypedRead.arr(plan, "body"), side, centre)
			holder.set_meta("plane_center", (span[0] + span[1]) * 0.5 + Vector3.UP * seat.y * 0.5)
			holder.set_meta("plane_span", span)
			holder.set_meta("plane_normal", normal)

const PIECES_META: StringName = &"side_kit_pieces"

static func counted(holder: Node3D, count: int) -> Vector2i:
	holder.set_meta(PIECES_META, count)
	return Vector2i(count, count)

func build(pieces: SidePieces, node: Node3D, prepared: Dictionary, catalogue: MapCatalogue) -> Vector2i:
	var all_finishes := BuildingIndex.resolved(catalogue, "finishes")
	var all_sockets := BuildingIndex.resolved(catalogue, "sockets")
	var fences: Dictionary = JsonFile.fixed(StreetDressing.FENCES)
	var by_edge: Dictionary = prepared["groups"]
	var lines: Dictionary = prepared["lines"]
	var locals: Dictionary = prepared["locals"]
	var made := Vector2i.ZERO
	for reading: Array in owned_readings(catalogue, readings(catalogue, by_edge.keys()), prepared):
		var edge: String = reading[0]
		var neighbour: String = reading[4]
		var shared := not neighbour.is_empty()
		var house_finishes := SharedSides.only(all_finishes, neighbour) if shared else all_finishes
		var sockets := SharedSides.only(all_sockets, neighbour) if shared else all_sockets
		var own_groups: Dictionary = reading[5]
		if row_stands(edge, pieces, catalogue):
			if shared:
				continue
			made += StreetRow.join(node, edge, int(locals.get(edge, -1)), prepared.get("tile", Vector4i.ZERO), catalogue)
			continue
		var walled: bool = reading[2]
		var holder := Node3D.new()
		holder.name = EDGE_PREFIX + edge.replace(":", "_").replace("|", "__") + (WALLED_READING if walled else "") + ("_beside_" + neighbour if shared else "")
		holder.set_meta(KEY_META, edge)
		holder.set_meta(SharedSides.OWNER_META, neighbour)
		if shared:
			holder.set_meta(SharedSides.SHOWN_META, SharedSides.bit_of(catalogue, edge, neighbour))
		if locals.has(edge):
			holder.set_meta(EDGE_META, int(locals[edge]))
		if pieces.frame_ways.has(edge):
			holder.set_meta(SideDraw.FRAME_EDGE_META, str(pieces.frame_ways[edge]))
			holder.set_meta(InsideOnly.STANDING, true)
		var edge_rooms := PackedStringArray(SidePieces.sides_of(edge).map(func(face: Array) -> String: return str(face[0])))
		holder.set_meta("rooms", edge_rooms)
		var split := shared or not SharedSides.besides(catalogue, edge).is_empty()
		var kit_rooms := HouseKitCrown.owned_in(PackedStringArray([neighbour])) if split else pieces.inside_rooms(catalogue, edge)
		if not kit_rooms.is_empty():
			holder.set_meta(InsideOnly.META, kit_rooms)
			mark_wall(holder, edge_rooms)
			holder.visible = inside_shows(holder, here, "", undrawn)
		if lines.has(edge):
			var line: Array = lines[edge]
			var middle: Vector3 = (line[0] as Vector3) / maxf(float(line[1]), 1.0)
			var run: Vector3 = line[3]
			var foot: Vector3 = middle - run * middle.dot(run)
			holder.set_meta("plane_center", middle)
			holder.set_meta("plane_normal", line[2])
			holder.set_meta("plane_span", [foot + run * float(line[4]), foot + run * float(line[5])])
		var tile: Vector4i = prepared.get("tile", Vector4i.ZERO)
		var fence_entry := TypedRead.dict(fences, edge) if fences.has(edge) else {}
		var fence_height := TypedRead.num(fence_entry, "height") if fences.has(edge) else -1.0
		var fence_open := TypedRead.flag(fence_entry, "open") if fences.has(edge) else false
		InsideOnly.blind(holder, reading[1], walled, reading[3])
		if not shared and fences.has(edge) and stand_fence(holder, pieces, edge, tile, catalogue, fence_height, fence_open):
			if fence_height > 0.0:
				holder.visible = inside_shows(holder, here, standing, undrawn)
				node.add_child(holder)
				made += counted(holder, 2)
			else:
				holder.free()
			continue
		var finishes := HouseWays.finishes_on(catalogue, edge, house_finishes)
		var whole := WholeHouse.faces_on(edge, house_finishes)
		if not whole.is_empty():
			var blind := walled and not (reading[1] as PackedStringArray).is_empty()
			stand_whole(holder, pieces, catalogue, edge, tile, whole, house_finishes, blind)
			holder.visible = inside_shows(holder, here, standing, undrawn)
			node.add_child(holder)
			made += counted(holder, holder.get_child_count())
			continue
		if not OldKit.wall_stands(catalogue, edge, own_groups, pieces.kit_meshes, neighbour):
			holder.free()
			continue
		var upper_rooms := upper_inside(edge_rooms, finishes) if kit_rooms.is_empty() else PackedStringArray()
		if not upper_rooms.is_empty():
			holder.set_meta(InsideOnly.META, upper_rooms)
			mark_wall(holder, edge_rooms)
			holder.visible = inside_shows(holder, here, "", undrawn)
		var finish: ShaderMaterial = wall_finish(edge, finishes) if kit_rooms.is_empty() else null
		if finish != null and low_side(catalogue, edge):
			finish = null
		var paired := false
		var seats: Array[Vector3] = []
		if finish != null:
			seats = wall_seats(edge, sockets, tile.y)
		var line_at := wall_line(pieces, edge, sockets, catalogue.layout, tile) if not seats.is_empty() else Vector4.ZERO
		var boundary := Vector3(line_at.x, line_at.y, line_at.z)
		var bases: Array[AABB] = []
		var headers: Array[AABB] = []
		var timbers: Array = []
		var course := HouseDoor.course_of(catalogue, edge, neighbour)
		var spans := edge_spans(catalogue, pieces, edge, walled, neighbour) if not seats.is_empty() else []
		var hides_way := seats.is_empty() and pieces.entrances.has(edge) and (walled or not hidden_ways(catalogue, edge).is_empty())
		var paints := seats.is_empty() and not holder.has_meta(InsideOnly.META) and not PaintedArch.face_on(catalogue, edge).is_empty()
		var joins := seats.is_empty() and JoinedWalls.joined_on(edge)
		if not seats.is_empty() or hides_way or paints or joins:
			hold_state(holder, catalogue, edge)
		if not spans.is_empty():
			var bed := wall_bed(catalogue, edge_rooms, tile.y, seats[0].x)
			var way := TypedRead.dict(WayRecords.sides(catalogue), edge) if course.is_empty() else TypedRead.dict(course, "way")
			var faces := TypedRead.dict(way, "faces")
			var opening := {}
			for face: Dictionary in faces.values():
				if sockets.has(TypedRead.text(face, "room")):
					opening = TypedRead.dict(face, "window")
					doorway(spans, seats[0], boundary, opening, bed, bases, headers)
					break
			var framing: Array = []
			var windows: Array = []
			var owner := ""
			var owners := 0
			for id: String in edge_rooms:
				if finishes.has(id):
					owners += 1
					if owners == 1:
						owner = id
						framing = TypedRead.arr(TypedRead.dict(finishes, id), "framing")
						windows = TypedRead.arr(TypedRead.dict(TypedRead.dict(finishes, id), "windows"), int(seats[0].z))
			var beside: Array = []
			var relied := PackedStringArray()
			var neighbours: Array[String] = []
			if shared:
				windows = []
			elif owners == 1:
				windows = along_side(catalogue.layout, owner, int(seats[0].z), boundary, tile, windows)
				if not windows.is_empty():
					beside = spans_beside(pieces, catalogue, edge, owner, int(seats[0].z), boundary, tile, neighbours)
			if owners == 1 and not shared and seats.size() == 1 and upper_rooms.is_empty():
				relied = join_corner(holder, pieces, catalogue, owner, seats[0], boundary, line_at.w,
					pieces.stretch_of(catalogue.layout, edge, owner), spans, bed, tile, bases, TypedRead.dict(finishes, owner), neighbours)
			var closing := PackedStringArray(neighbours.filter(func(key: String) -> bool: return not hidden_ways(catalogue, key).is_empty()))
			if not relied.is_empty() or not closing.is_empty():
				hold_state(holder, catalogue, edge, relied, closing)
				follow_edges(pieces, relied + closing, tile)
			if owners == 1 and finish.get_shader_parameter("plank_siding") == true and framing.is_empty():
				framing = ["battens"]
			if owners == 1 and not shared and seats.size() == 1:
				var side := int(seats[0].z)
				var plan_finish := TypedRead.dict(finishes, owner)
				var kept := walled and not (reading[1] as PackedStringArray).is_empty()
				var window := {} if kept else TypedRead.dict(HouseDoor.drawn_face(catalogue, owner, Grid.SIDES[side]), "window")
				timbers = HouseKitCrown.ground_frame(plan_finish, owner, Grid.SIDES[side], window)
				var normal := RectIndex.side_normal(side)
				if not timbers.is_empty():
					framing = HouseWays.planned_framing(framing, plan_finish)
					var set_back_by := float(plan_finish.get("recess", false))
					headers.assign(headers.map(func(box: AABB) -> AABB: return LogWalls.set_in(behind_frame(box, boundary, normal), normal, set_back_by, 0.0)))
					if along_tile(boundary, normal) and frame_edge(pieces, catalogue, owner, side) == edge:
						var centre := frame_centre(catalogue.layout, owner, side, tile) - normal * HouseKitCrown.frame_out(plan_finish, owner, Grid.SIDES[side])
						HouseKitCrown.stand_frame(holder, plan_finish, timbers, Vector3(centre.x, seats[0].x, centre.z), frame_cuts)
				if plan_finish.has("part") and along_tile(boundary, normal) and frame_edge(pieces, catalogue, owner, side) == edge:
					var spot := frame_centre(catalogue.layout, owner, side, tile) - normal * TypedRead.num(TypedRead.dict(plan_finish, "part"), "out")
					HouseWays.hang_front(holder, plan_finish, owner, Vector3(spot.x, seats[0].x, spot.z))
			var shown := opening
			if shared:
				var kept := walled and not (reading[1] as PackedStringArray).is_empty()
				shown = {} if kept else TypedRead.dict(HouseDoor.drawn_face(catalogue, owner, Grid.SIDES[int(seats[0].z)]), "window")
			if owners == 2 or shared:
				var logged := LogWalls.log_wall(holder, pieces, catalogue, edge, finishes, seats, boundary, tile, spans, shown, headers, frame_cuts)
				if not logged.is_empty():
					framing = logged + ["halved"] if shared else logged
					timbers = logged
			if shared:
				var own_finish := TypedRead.dict(finishes, owner)
				var rows := SharedSides.outer_rows(own_finish, owner, int(seats[0].z), shown)
				SharedSides.stand_outer(holder, pieces, catalogue, edge, own_finish, owner, seats[0], boundary, tile, rows, frame_cuts)
				if not rows.is_empty() and timbers.is_empty():
					framing = framing + ["planned"]
					timbers = rows
			var poses := panel_runs(spans, seats, boundary, bed, bases, true, SharedSides.SHARERS if shared else 1)
			made += planned_panels(holder, poses, spans, seats, boundary, finish, framing, windows if owners == 1 else [], beside)
			if shared:
				bases = SharedSides.own_half(bases, boundary, RectIndex.side_normal(int(seats[0].z)))
				headers = SharedSides.own_half(headers, boundary, RectIndex.side_normal(int(seats[0].z)))
			if owners == 1:
				var plan := TypedRead.dict(TypedRead.dict(finishes, owner), "plan")
				for piece: Node in holder.get_children():
					if piece is GeometryInstance3D and TypedRead.arr(plan, "rooms").size() > 0:
						PieceSurfaces.dress(piece as GeometryInstance3D, {&"house_shade": HouseKitCrown.shade_of(str(TypedRead.arr(plan, "rooms")[0]))})
			var tangent := Vector3.UP.cross(RectIndex.side_normal(int(seats[0].z)))
			boundary.y = seats[0].x + seats[0].y * 0.5
			holder.set_meta("plane_center", boundary)
			holder.set_meta("plane_span", [boundary - tangent * line_at.w, boundary + tangent * line_at.w])
			holder.set_meta("plane_normal", RectIndex.side_normal(int(seats[0].z)))
			if upper_rooms.is_empty():
				rail_brow(holder, catalogue, edge, sockets, seats[0], line_at, tile)
		elif finish != null:
			paired = paired_panels(own_groups, pieces.kit_meshes)
		var groups := own_groups
		var cave_rock: String = pieces.cave_rock(TileStore.of(catalogue), pieces.edge_index[edge]) if pieces.edge_index.has(edge) else ""
		if hides_way and (walled or closes_edge(catalogue, edge)):
			groups = ClosedBays.of_side(pieces, catalogue, edge, tile).over(groups)
		if paints and PaintedArch.shown_on(catalogue, edge):
			var arch := PaintedArch.of_side(pieces, catalogue, edge, tile)
			groups = arch.over(groups) if arch != null else groups
		if joins:
			groups = JoinedWalls.of_side(pieces, catalogue, edge, tile).over(groups)
		if spans.is_empty() and not holder.has_meta(InsideOnly.META):
			var ring := TypedRead.arr(pieces.ring_faces, edge)
			for run: AABB in wall_runs(groups, pieces, paired, not ring.is_empty()):
				var apron := pave_wall(catalogue, edge, tile, run, holder, ring, pieces)
				if apron.has_volume():
					bases.append(apron)
		if not cave_rock.is_empty():
			var shells := TileStore.of(catalogue)
			var run := wall_line(pieces, edge, shells.owned, catalogue.layout, tile)
			groups = cave_faces(groups, pieces.kit_meshes, edge, shells, cave_rock, Vector3(run.x, run.y, run.z))
		for group: String in groups:
			var row: Array = groups[group]
			var facts: Dictionary = SidePieces.row_facts(row, pieces.kit_meshes)
			if not spans.is_empty():
				continue
			if paired and str(row[0]).ends_with(":lining"):
				continue
			var laid_rows: Array = []
			if TypedRead.flag(facts, "box"):
				var sizes := box_sizes(row[4])
				for size: Vector3 in sizes:
					laid_rows.append([box_of(str(row[0]), facts, size), ClosedBays.laid(row, str(row[0]), sizes[size])])
			else:
				laid_rows.append([wall_panel(facts) if paired and panel_facts(facts) else mesh_of(str(row[0]), facts), row])
			for laid: Array in laid_rows:
				var shape: Mesh = laid[0]
				if shape == null:
					continue
				var rows: PackedFloat32Array = (laid[1] as Array)[4]
				var count := rows.size() / 12
				var multi := MultiMesh.new()
				multi.transform_format = MultiMesh.TRANSFORM_3D
				multi.mesh = shape
				multi.instance_count = count
				multi.buffer = rows
				var batch_scale := TypedRead.num_of(laid[1][5])
				var layer: MultiMeshInstance3D = DrawReach.batch(multi, batch_scale)
				BatchPoses.keep_rows(layer, rows, 12)
				layer.name = "Side_" + str(row[0]).replace(":", "_").replace("/", "_")
				DrawReach.far(layer, batch_scale, laid[1][6])
				var material := piece_finish(finish, str(row[0]))
				var profile := ""
				if material == null:
					if str(row[0]).begins_with("kit:house_parts/") and not ModelMeshes.is_stand_in(shape):
						profile = HavensCarving.profile(facts, catalogue.layout, edge_rooms)
					var hone := not profile.is_empty() and TypedRead.text(facts, "path").begins_with(HavensCarving.STONE)
					material = material_of(shape, str(row[0]), cave_look(row[1], cave_rock, facts), int(row[2]), facts, hone)
				layer.material_override = material
				layer.set_meta("opaque_material", material)
				DrawReach.cast(layer)
				layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
				for name_part: String in FADE_OVER:
					if str(row[0]).contains(name_part):
						mark_over(holder, layer, FADE_OVER[name_part])
						BatchPoses.keep(layer, poses_of(rows))
				holder.add_child(layer, true)
				made += Vector2i(count, 1)
				for name_part: String in OPEN_FORMS:
					if str(row[0]).contains(name_part):
						made += add_open_form(holder, layer, str(row[0]), facts, OPEN_FORMS[name_part], laid[1])
				if not profile.is_empty():
					var pick := HavensCarving.variant(edge, TypedRead.flag(facts, "mirror"))
					made += add_carving(holder, profile, pick, TypedRead.num(facts, "flat", 1.0), rows, batch_scale)
		if not bases.is_empty():
			HouseKitCrown.add_course(holder, "Foundation", bases, HouseScans.material_for("stone"))
		if not headers.is_empty():
			HouseKitCrown.add_course(holder, "HouseFrame", headers, frame_material() if timbers.is_empty() else finish)
		holder.visible = inside_shows(holder, here, standing, undrawn)
		node.add_child(holder)
	return made

const WALLED_READING: String = "_walled"

static func readings(catalogue: MapCatalogue, edges: Array) -> Array:
	var out: Array = []
	for edge: String in edges:
		var rooms := blind_rooms(catalogue, edge)
		var facing: InsideOnly = null
		if edge.ends_with("|") and not SidePieces.pseudo(edge):
			facing = InsideOnly.of_exit(catalogue, edge.get_slice(":", 0), edge.trim_suffix("|").get_slice(":", 1))
		out.append([edge, rooms, false, facing])
		if facing != null or not rooms.is_empty():
			out.append([edge, rooms, true, facing])
	return out

static func owned_readings(catalogue: MapCatalogue, read: Array, prepared: Dictionary) -> Array:
	var asked: Variant = prepared.get("owner")
	var groups := TypedRead.dict(prepared, "groups")
	var beside := TypedRead.dict(prepared, SharedSides.BESIDE)
	var out: Array = []
	for reading: Array in read:
		for owner: String in SharedSides.owners_on(catalogue, str(reading[0])):
			if asked == null or owner == asked:
				out.append(reading + [owner, TypedRead.dict(groups, reading[0]) if owner.is_empty() else TypedRead.dict(TypedRead.dict(beside, reading[0]), owner)])
	return out

static func blind_rooms(catalogue: MapCatalogue, edge: String) -> PackedStringArray:
	var rooms := PackedStringArray()
	for row: Dictionary in hidden_ways(catalogue, edge):
		for room: String in HouseDoor.walled_for(catalogue, row):
			if not room in rooms:
				rooms.append(room)
	return rooms

const BAY: float = 4.0

static func hidden_ways(catalogue: MapCatalogue, edge: String) -> Array[Dictionary]:
	var ways: Array[Dictionary] = []
	if catalogue == null:
		return ways
	var own := TypedRead.dict(WayRecords.sides(catalogue), edge)
	for face: Array in SidePieces.sides_of(edge):
		var id := str(face[0])
		var side := TypedRead.int_val(face[1])
		if side < 0:
			continue
		var row := own if not own.is_empty() else WayRecords.side_row(catalogue, id, Grid.SIDES[side])
		if DiscoveryPolicy.row_conceals(row) and HouseDoor.in_whole_wall(catalogue, row, id):
			ways.append(row)
	return ways

static func closes_edge(catalogue: MapCatalogue, edge: String) -> bool:
	return catalogue.discovering() and hidden_ways(catalogue, edge).any(catalogue.side_concealed)

static func closed_spans(spans: Array) -> Array:
	var first: Dictionary = spans[0]
	var from := TypedRead.num(first, "from")
	var length := TypedRead.num(TypedRead.dict_of(spans[-1]), "to") - from
	var bays := maxi(1, ceili(length / BAY))
	var closed: Array = []
	for i: int in bays:
		closed.append(first.merged({"kind": "wall", "from": from + length * i / bays, "to": from + length * (i + 1) / bays}, true))
	return closed

static func edge_spans(catalogue: MapCatalogue, pieces: SidePieces, edge: String, walled: bool = false, room: String = "") -> Array:
	var spans := HouseDoor.laid_spans(catalogue, pieces, edge, room)
	if spans.all(func(span: Dictionary) -> bool: return span["kind"] == "wall") or not (walled or closes_edge(catalogue, edge)):
		return spans
	return closed_spans(spans)

static func hold_state(holder: Node, catalogue: MapCatalogue, edge: String, relied := PackedStringArray(), closing := PackedStringArray()) -> void:
	holder.set_meta(CLOSED_META, [edge, side_state(catalogue, edge, relied, closing), relied, closing])

static func outdated(node: Node3D, catalogue: MapCatalogue) -> bool:
	return node.get_children().any(func(holder: Node) -> bool: return holder_outdated(holder, catalogue))

static func outdated_edges(node: Node3D, catalogue: MapCatalogue) -> PackedStringArray:
	var edges := PackedStringArray()
	for holder: Node in node.get_children():
		if holder_outdated(holder, catalogue):
			var edge: String = holder.get_meta(KEY_META)
			if edge not in edges:
				edges.append(edge)
	return edges

static func holder_outdated(holder: Node, catalogue: MapCatalogue) -> bool:
	if not holder.has_meta(CLOSED_META):
		return false
	var held: Array = holder.get_meta(CLOSED_META)
	var relied: PackedStringArray = held[2]
	var closing: PackedStringArray = held[3]
	return side_state(catalogue, str(held[0]), relied, closing) != held[1]

static func follow_edges(pieces: SidePieces, keys: PackedStringArray, tile: Vector4i) -> void:
	for key: String in keys:
		var edge: int = pieces.edge_index.get(key, -1)
		if edge < 0:
			continue
		pieces.add_room_tile(pieces.room_a[edge], tile)
		pieces.add_room_tile(pieces.room_b[edge], tile)

static func standing_of(catalogue: MapCatalogue, keys: PackedStringArray) -> Array:
	if keys.is_empty():
		return []
	var pieces := SidePieces.of(BakedEdges.of(catalogue))
	return Array(keys).map(func(key: String) -> bool: return pieces.stands(pieces.edge_index[key], catalogue))

static func side_state(catalogue: MapCatalogue, edge: String, relied := PackedStringArray(), closing := PackedStringArray()) -> Array:
	return standing_of(catalogue, relied) + Array(closing).map(func(key: String) -> bool: return closes_edge(catalogue, key)) + [closes_edge(catalogue, edge), blind_rooms(catalogue, edge), PaintedArch.shown_on(catalogue, edge)] \
		+ JoinedWalls.whole_on(catalogue, edge) + HouseWays.side_state(catalogue, edge)

func add_open_form(holder: Node3D, whole: MultiMeshInstance3D, mesh_name: String, facts: Dictionary, form: Dictionary, row: Array) -> Vector2i:
	var shapes: Dictionary[String, Mesh] = {}
	for part: String in form:
		var own: Dictionary = facts.duplicate()
		own["path"] = "%s-%s.glb" % [TypedRead.text(facts, "path").get_basename(), part]
		var shape: Mesh = mesh_of("%s-%s" % [mesh_name, part], own)
		if shape == null:
			return Vector2i.ZERO
		shapes[part] = shape
	var rows: PackedFloat32Array = row[4]
	var batch_scale := TypedRead.num_of(row[5])
	var open: Array[MultiMeshInstance3D] = []
	for part: String in shapes:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = shapes[part]
		multi.instance_count = whole.multimesh.instance_count
		multi.buffer = rows
		multi.visible_instance_count = 0
		var layer: MultiMeshInstance3D = DrawReach.batch(multi, batch_scale)
		BatchPoses.keep_rows(layer, rows, 12)
		layer.name = "Open_" + part
		DrawReach.far(layer, batch_scale, row[6])
		layer.material_override = whole.material_override
		layer.set_meta("opaque_material", whole.material_override)
		layer.set_meta("open_part", form[part])
		DrawReach.cast(layer)
		layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		holder.add_child(layer, true)
		open.append(layer)
	whole.set_meta("open_form", open)
	return Vector2i(whole.multimesh.instance_count * open.size(), open.size())

static func poses_of(rows: PackedFloat32Array) -> Array:
	var out: Array = []
	for at: int in range(0, rows.size(), 12):
		out.append(BatchPoses.from_rows(rows, at))
	return out

static func mark_wall(holder: Node, edge_rooms: PackedStringArray) -> void:
	if not holder.has_meta(SideDraw.FRAME_EDGE_META):
		holder.set_meta(InsideOnly.WALL, edge_rooms)

static func inside_shows(holder: Node, room: String, standing_in: String = "", undrawn_by: Callable = Callable()) -> bool:
	return InsideOnly.shows(holder, room, standing_in, undrawn_by)

static func follow_inside(built: Dictionary, room: String, standing_in: String = "", undrawn_by: Callable = Callable()) -> void:
	for tile: Variant in built:
		for holder: Node in (built[tile] as Node).get_children():
			if holder.has_meta(InsideOnly.META) or holder.has_meta(InsideOnly.BLIND):
				(holder as Node3D).visible = inside_shows(holder, room, standing_in, undrawn_by)
				InsideOnly.look_again(holder)

const FADE_OVER: Dictionary[String, Array] = {"tharbad/gate-tower": [Vector3(0.74, 1.0, 1.0), Vector3(1.0, 0.46, 0.32)]}
const OPEN_FORMS: Dictionary[String, Dictionary] = {"tharbad/gate-tower": {
	"front": [AABB(Vector3(-11.36, 0.0, 8.9), Vector3(8.01, 10.75, 2.8)), AABB(Vector3(3.35, 0.0, 8.9), Vector3(8.01, 10.75, 2.8)),
		AABB(Vector3(-3.35, 8.4, 8.9), Vector3(6.7, 2.35, 2.8))],
	"back": [AABB(Vector3(-11.36, 0.0, -11.7), Vector3(8.01, 10.75, 2.8)), AABB(Vector3(3.35, 0.0, -11.7), Vector3(8.01, 10.75, 2.8)),
		AABB(Vector3(-3.35, 8.4, -11.7), Vector3(6.7, 2.35, 2.8))],
	"right": [AABB(Vector3(3.35, 0.0, -8.9), Vector3(8.01, 10.75, 17.8)), AABB(Vector3(10.4, 0.0, -3.67), Vector3(5.01, 7.8, 7.34))],
	"left": [AABB(Vector3(-11.36, 0.0, -8.9), Vector3(8.01, 10.75, 17.8)), AABB(Vector3(-15.41, 0.0, -3.67), Vector3(5.01, 7.8, 7.34))],
	"floor": [],
}}

const FADE_BODY: float = 1.0
const FADE_ORTHO: float = 200.0
const FREE_STANDING: Array[String] = ["cave-detail.glb", "corner-stone.glb"]

static func stands_before(box: AABB, subject: Vector3, body: Vector3, eye: Vector3) -> bool:
	if subject.x >= box.position.x and subject.x <= box.end.x and subject.z >= box.position.z and subject.z <= box.end.z and subject.y <= box.end.y:
		return true
	return eye.is_finite() and (box.has_point(eye) or box.intersects_segment(eye, body) != null)

static func parts_of(box: AABB, shares: Array) -> Array[AABB]:
	var parts: Array[AABB] = []
	for share: Vector3 in shares:
		var size: Vector3 = box.size * share
		parts.append(AABB(box.position + Vector3((box.size.x - size.x) * 0.5, 0.0, (box.size.z - size.z) * 0.5), size))
	return parts

static func eye_of(camera: Camera3D, body: Vector3) -> Vector3:
	if camera == null:
		return Vector3.INF
	return body + camera.global_basis.z * FADE_ORTHO if camera.projection == Camera3D.PROJECTION_ORTHOGONAL else camera.global_position

const OVER_HOLDER: StringName = &"fades_over_inside"

static func mark_over(holder: Node3D, layer: Node3D, parts: Array) -> void:
	layer.set_meta("fades_over", parts)
	holder.set_meta(OVER_HOLDER, true)

static func fade_over(built: Dictionary, subject: Vector3, camera: Camera3D = null) -> void:
	var body := subject + Vector3.UP * FADE_BODY
	var eye := eye_of(camera, body)
	for tile: Variant in built:
		var node: Node3D = built[tile]
		for holder: Node in node.get_children():
			if not holder.has_meta(OVER_HOLDER):
				continue
			var shown: bool = node.visible and (holder as Node3D).visible
			for child: Node in holder.get_children():
				if not child.has_meta("fades_over"):
					continue
				var layer := child as MultiMeshInstance3D
				var inside: bool = false
				var under: bool = false
				var open: Array = TypedRead.arr_of(child.get_meta("open_form", []))
				var sights: Array[PackedVector3Array] = []
				var multi: MultiMesh = layer.multimesh if layer != null else null
				var box: AABB = multi.mesh.get_aabb() if multi != null and multi.mesh != null else AABB()
				var parts: Array[AABB] = parts_of(box, TypedRead.arr_of(child.get_meta("fades_over")))
				var poses: Array[Transform3D] = []
				if shown:
					poses.assign(BatchPoses.of(layer))
				for pose: Transform3D in poses:
					var into: Transform3D = (layer.global_transform * pose).affine_inverse()
					var seen: Vector3 = into * eye if eye.is_finite() else eye
					under = under or (not open.is_empty() and stands_before(parts[0], into * subject, into * body, Vector3.INF))
					if eye.is_finite():
						sights.append(PackedVector3Array([seen, into * body]))
					for part: AABB in parts:
						inside = inside or stands_before(part, into * subject, into * body, seen)
				if not open.is_empty():
					lift_lid(layer, open, under, sights)
					inside = inside and not under
				if inside == bool(layer.get_meta("over_faded", false)):
					continue
				layer.set_meta("over_faded", inside)
				if Chamber.opaque_of(layer) != null:
					PieceSurfaces.fade(layer, PieceSurfaces.IN_WAY, inside)

static func lift_lid(whole: MultiMeshInstance3D, open: Array, under: bool, sights: Array[PackedVector3Array]) -> void:
	whole.multimesh.visible_instance_count = 0 if under else -1
	for piece: MultiMeshInstance3D in open:
		piece.multimesh.visible_instance_count = -1 if under else 0
		var between: bool = false
		for box: AABB in TypedRead.arr_of(piece.get_meta("open_part")):
			for sight: PackedVector3Array in sights:
				between = between or under and box.intersects_segment(sight[0], sight[1]) != null
		PieceSurfaces.fade(piece, PieceSurfaces.IN_WAY, between)

const FADE_MARKS: StringName = &"fade_marks"

static func count_faded(holder: Node, faded: bool, rooms: Dictionary) -> bool:
	var changed: bool = false
	for id: String in holder.get_meta("rooms", PackedStringArray()):
		var n: int = int(rooms.get(id, 0)) + (1 if faded else -1)
		if n > 0:
			rooms[id] = n
		else:
			rooms.erase(id)
		changed = changed or (n == 1 and faded) or (n <= 0 and not faded)
	return changed

static func fade(built: Dictionary, camera: Camera3D, subject: Vector3, transparent: bool, rooms: Dictionary = {}, layout: MapLayout = null,
		over_rooms: Dictionary = {}, cut_rooms: Dictionary = {}, crowned: Dictionary[String, bool] = {}) -> bool:
	var changed: bool = false
	for tile: Variant in built:
		var node: Node3D = built[tile]
		for child: Node in node.get_children():
			var holder := child as Node3D
			if holder == null:
				continue
			var masked: bool = bool(holder.get_meta(MASKED_META, false))
			var drawn: bool = node.visible and holder.visible and not masked
			var was_marked: bool = holder.has_meta(FADE_MARKS)
			var near: bool = drawn and camera != null and holder.has_meta("plane_span")
			if near:
				var at: Vector3 = holder.to_global(holder.get_meta("plane_center"))
				near = Vector2(at.x - subject.x, at.z - subject.z).length() <= FADE_REACH
			if not near and not was_marked and (not drawn or (over_rooms.is_empty() and cut_rooms.is_empty())):
				continue
			var holder_rooms: PackedStringArray = holder.get_meta("rooms", PackedStringArray())
			var over: bool = false
			if drawn and not over_rooms.is_empty():
				for id: String in holder_rooms:
					if over_rooms.has(id):
						over = true
						break
			var cut_y: float = WallFade.STOREY_UNCUT
			if drawn and not cut_rooms.is_empty():
				for id: String in holder_rooms:
					if cut_rooms.has(id):
						cut_y = minf(cut_y, float(cut_rooms[id]))
			var was_cut: float = float(holder.get_meta("storey_cut_y", WallFade.STOREY_UNCUT)) if was_marked else WallFade.STOREY_UNCUT
			var cut_changed: bool = not is_equal_approx(cut_y, was_cut)
			var was: bool = was_marked and bool(holder.get_meta("faded", false))
			var was_over: bool = was_marked and bool(holder.get_meta("over_deck", false))
			var faded: bool = false
			if near:
				var span: Array = holder.get_meta("plane_span")
				faded = SightCone.Wall.fades(camera, holder.to_global(span[0]), holder.to_global(span[1]), holder.get_meta("plane_normal"), subject,
					transparent, drawn_scale(holder, layout)) and not SightCone.under_feet(side_top(holder), subject, drawn_scale(holder, layout))
			var doubled: bool = faded and not over and crowned_once(holder_rooms, crowned)
			var was_doubled: bool = holder.has_meta("crown_owns")
			if faded == was and over == was_over and doubled == was_doubled and not cut_changed:
				continue
			if doubled:
				holder.set_meta("crown_owns", true)
			elif was_doubled:
				holder.remove_meta("crown_owns")
			if cut_changed:
				holder.set_meta("storey_cut_y", cut_y)
			if faded != was:
				holder.set_meta("faded", faded)
				changed = count_faded(holder, faded, rooms) or changed
			if over != was_over:
				holder.set_meta("over_deck", over)
			var cut_active: bool = cut_y < WallFade.STOREY_UNCUT * 0.5
			if faded or over or doubled or cut_active:
				holder.set_meta(FADE_MARKS, true)
			elif was_marked:
				holder.remove_meta(FADE_MARKS)
			for layer: Node in holder.get_children():
				var mesh := layer as GeometryInstance3D
				if mesh != null and fades_itself(mesh):
					continue
				if mesh != null and mesh.has_meta(SidePieces.GLASS_META):
					mesh.visible = not (faded or over or doubled or masked)
					continue
				var opaque: Material = Chamber.opaque_of(mesh) if mesh != null else null
				if opaque == null:
					continue
				if doubled and mesh.visible:
					mesh.set_meta("crown_owns", true)
					mesh.visible = false
				elif not doubled and mesh.has_meta("crown_owns"):
					mesh.remove_meta("crown_owns")
					mesh.visible = not masked
				var cuts: bool = cut_active and (over or faded or Palette.cuts(opaque as ShaderMaterial))
				PieceSurfaces.claim(mesh, PieceSurfaces.DECK, WallFade.DECK_OPACITY if over else null)
				PieceSurfaces.fade(mesh, PieceSurfaces.IN_WAY, faded)
				PieceSurfaces.claim(mesh, PieceSurfaces.CUT_AT, cut_y if cuts else null)
	return changed

static func crowned_once(holder_rooms: PackedStringArray, crowned: Dictionary) -> bool:
	var found: int = 0
	for id: String in holder_rooms:
		if crowned.has(id):
			found += 1
	return found == 1

static func fades_itself(piece: Node) -> bool:
	return piece.has_meta("fades_over") or piece.has_meta("open_part")

static func side_top(holder: Node3D) -> float:
	var held: Vector2 = holder.get_meta("side_top", Vector2(-1.0, 0.0))
	if int(held.x) != holder.get_child_count():
		var walls := holder.find_children("*", "GeometryInstance3D", true, false).filter(func(piece: Node) -> bool:
			return not fades_itself(piece))
		var top: float = SightCone.Wall.top_of(walls)
		held = Vector2(holder.get_child_count(), INF if top == INF else holder.to_local(Vector3(holder.global_position.x, top, holder.global_position.z)).y)
		holder.set_meta("side_top", held)
	return INF if held.y == INF else holder.to_global(Vector3(0.0, held.y, 0.0)).y

static func drawn_scale(holder: Node3D, layout: MapLayout) -> float:
	if holder.has_meta("drawn_scale"):
		return float(holder.get_meta("drawn_scale"))
	if layout == null:
		return 1.0
	var scale: float = 1.0
	for id: String in holder.get_meta("rooms", PackedStringArray()):
		if layout.room_table.has(id):
			scale = minf(scale, MapLayout.room_scale(layout, id))
	holder.set_meta("drawn_scale", scale)
	return scale
