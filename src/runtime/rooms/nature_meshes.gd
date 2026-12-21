class_name NatureMeshes
extends NatureKit

const FieldFoliage = preload("res://src/runtime/rooms/field_foliage.gd")

static func cached(piece: String) -> bool:
	return ModelMeshes.has(MESH_KEY + piece)

static func mesh(piece: String) -> Mesh:
	var found: Mesh = ModelMeshes.found(MESH_KEY + piece)
	if found != null:
		return found
	var path: String = path_of(piece)
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return ModelMeshes.of(MESH_KEY + piece, _make_mesh.bind(piece, path))

static func _make_mesh(piece: String, path: String) -> Mesh:
	var barrier: bool = barrier_piece(piece)
	var load_label: StringName = &"kit.load.barrier" if barrier else &"kit.load"
	var mesh_label: StringName = &"kit.mesh.barrier" if barrier else &"kit.mesh"
	var scene: PackedScene = KitLoad.scene(path, load_label)
	FrameBudget.begin(mesh_label, path)
	var bytes: int = GpuReadback.gpu_bytes()
	var found: Mesh = from_scene(scene, making_entry(piece))
	GpuReadback.charge(mesh_label, GpuReadback.gpu_bytes() - bytes)
	FrameBudget.end(mesh_label)
	return found

static func forget_made() -> void:
	ModelMeshes.forget(MADE_KEY)

static func follow_kit(kit: String) -> void:
	ModelMeshes.follow(MADE_KEY, kit)

static func from_scene(scene: PackedScene, entry: Dictionary, _lod_scenes: Dictionary = {}) -> Mesh:
	if scene == null:
		return null
	var node: Node3D = scene.instantiate()
	var found: Mesh = null
	if str(entry.get("pack", "")) == "emaceart":
		for child: Node in node.find_children("*_" + TownKit.DETAIL, "MeshInstance3D", true, false):
			found = (child as MeshInstance3D).mesh
			break
	else:
		found = merged_mesh(GemLeaves.body_of(node, entry))
	node.free()
	if found != null and bool(entry.get("centre", false)): found = centred(found)
	if found != null and bool(entry.get("rock", false)): found = as_rock(found, str(entry.get("pack", "")), float(entry.get("tone", 1.0)))
	if found != null and KitLoad.is_stand_in(scene):
		return found
	if found != null:
		var replaced: Mesh = field_replacement(found, entry)
		if replaced != null:
			return replaced
	if found != null:
		found = KitDarken.of(found, entry)
	return FarTree.with_far(found) if found != null and FarTree.wanted(entry) else found

static func field_replacement(full: Mesh, entry: Dictionary) -> Mesh:
	var source: String = str(entry.get("path", "")).get_file()
	if source.is_empty():
		return null
	var made: Dictionary = FieldFoliage.levels(source, full, entry)
	if made.is_empty():
		return null
	var near: Array = made["near"] as Array
	var mid: Array = made["mid"] as Array
	var far: Array = made["far"] as Array
	var material: Material = made["material"] as Material
	var height: float = float(made["height"])
	var reduced: bool = bool(entry.get("reduced", false)) or bool(entry.get("light", false))
	var base: Array = near
	var levels: Array = [mid, far]
	var step: int = 1
	if reduced:
		base = mid
		levels = [far]
		step = 2
	var result: ArrayMesh = with_lod_arrays(base, levels, material, step, height)
	var alone := ArrayMesh.new()
	GpuReadback.add_surface(alone, Mesh.PRIMITIVE_TRIANGLES, far)
	alone.surface_set_material(0, material)
	result.set_meta(FAR, alone)
	return result

const BUSH_LOD_ERROR: float = 0.012
const FAR: StringName = &"far_copy"

static func _is_field_source(source: String) -> bool:
	if source == FieldFoliage.TUSSOCK_FILE or source == FieldFoliage.LARGE_TUFT_FILE \
		or source == FieldFoliage.THICKET_FILE or source == FieldFoliage.THICKET_OPEN_FILE:
		return true
	return source in FieldFoliage.BUSH_FILES

static func making_entry(piece: String) -> Dictionary:
	var entry: Dictionary = entry_of(piece)
	if not _is_field_source(str(entry.get("path", "")).get_file()):
		return entry
	entry = entry.duplicate()
	entry["light"] = GraphicsSettings.live_barrier_detail() == "light"
	return entry

static func geometry_of_scene(scene: PackedScene) -> Mesh:
	if scene == null or KitLoad.is_stand_in(scene):
		return null
	var node: Node3D = scene.instantiate()
	var found: Mesh = merged_mesh(node)
	node.free()
	return found

static func geometry_of(path: String) -> Mesh:
	if not ResourceLoader.exists(path):
		return null
	return geometry_of_scene(KitLoad.scene(path, &"kit.load"))

const LOD_ATTRIBUTES: Array[int] = [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2,
	Mesh.ARRAY_COLOR]
static func with_lod(full: Mesh, levels: Array[Mesh], material: Material, step: int = 1) -> ArrayMesh:
	var whole: Array = GpuReadback.arrays(full, 0)
	var parts: Array = []
	for level: Mesh in levels:
		parts.append(GpuReadback.arrays(level, 0))
	return with_lod_arrays(whole, parts, material, step, full.get_aabb().size.y)

static func with_lod_arrays(full: Array, levels: Array, material: Material, step: int = 1, height: float = 0.0) -> ArrayMesh:
	var whole: Array = full.duplicate(true)
	for kind: int in range(Mesh.ARRAY_MAX):
		if not kind in LOD_ATTRIBUTES and kind != Mesh.ARRAY_INDEX:
			whole[kind] = null
	var first: int = (whole[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	if whole[Mesh.ARRAY_INDEX] == null:
		whole[Mesh.ARRAY_INDEX] = PackedInt32Array(range(first))
	var lods: Dictionary = {}
	if height <= 0.0:
		var points: PackedVector3Array = whole[Mesh.ARRAY_VERTEX]
		if not points.is_empty():
			var box := AABB(points[0], Vector3.ZERO)
			for point: Vector3 in points:
				box = box.expand(point)
			height = box.size.y
	var key: float = height * BUSH_LOD_ERROR * step
	for part: Array in levels:
		var offset: int = (whole[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		var extra: int = (part[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		for kind: int in LOD_ATTRIBUTES:
			if whole[kind] != null:
				whole[kind] = whole[kind] + filled(part[kind], kind, extra)
		var coarse := PackedInt32Array()
		var theirs: PackedInt32Array = part[Mesh.ARRAY_INDEX] if part[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(extra))
		for index: int in theirs:
			coarse.append(offset + index)
		lods[key] = coarse
		key *= 3.0
	var result := ArrayMesh.new()
	GpuReadback.add_surface(result, Mesh.PRIMITIVE_TRIANGLES, whole, [], lods)
	result.surface_set_material(0, material)
	return result

static func filled(given: Variant, kind: int, count: int) -> Variant:
	if given != null:
		return given
	match kind:
		Mesh.ARRAY_TANGENT:
			var tangents := PackedFloat32Array()
			for i: int in range(count):
				tangents.append_array([1.0, 0.0, 0.0, 1.0])
			return tangents
		Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2:
			var uvs := PackedVector2Array()
			uvs.resize(count)
			return uvs
		Mesh.ARRAY_COLOR:
			var colours := PackedColorArray()
			colours.resize(count)
			colours.fill(Color.WHITE)
			return colours
	var normals := PackedVector3Array()
	normals.resize(count)
	normals.fill(Vector3.UP)
	return normals

static func adopt(meshes: Dictionary, crowns: Dictionary, clumps: Dictionary) -> int:
	var taken: int = 0
	for piece: String in meshes:
		taken += 1 if ModelMeshes.adopt(MESH_KEY + piece, meshes[piece]) else 0
	for piece: String in crowns:
		taken += 1 if ModelMeshes.adopt(CROWN_KEY + piece, crowns[piece]) else 0
	for name: String in clumps:
		taken += 1 if ModelMeshes.adopt(CLUMP_KEY + name, clumps[name]) else 0
	return taken

static func crown_cached(piece: String) -> bool:
	return ModelMeshes.has(CROWN_KEY + piece)

static func clump_cached(name: String) -> bool:
	return ModelMeshes.has(CLUMP_KEY + name)

static func barrier_piece(piece: String) -> bool:
	return piece in barrier_pieces()

static func barrier_pieces() -> Array[String]:
	var found: Array[String] = []
	var pools: Array = [BANK_ROCKS, HEDGE_PLANTS, HEDGE_CROWNS, [ModelSet.LEAF_CROWN] if has(ModelSet.LEAF_CROWN) else [], FOOT_STONES]
	for accent: String in RoomBorders.ACCENTS:
		pools.append((RoomBorders.ACCENTS[accent] as Dictionary)["pieces"])
	for name: String in HEDGE_MASSES:
		pools.append((HEDGE_MASSES[name] as Array).map(func(part: Array) -> String: return part[0]))
	for pool: Array in pools:
		for piece: Variant in pool:
			if not str(piece) in found:
				found.append(str(piece))
	return found

static func all_pieces() -> Array[String]:
	var found: Array[String] = []
	var seen: Dictionary[String, bool] = {}
	for piece: String in barrier_pieces():
		if not seen.has(piece):
			seen[piece] = true
			found.append(piece)
	for piece: Variant in PIECES.keys():
		var name: String = str(piece)
		if not seen.has(name):
			seen[name] = true
			found.append(name)
	for piece: Variant in ImportedPieces.names():
		var name: String = str(piece)
		if not seen.has(name):
			seen[name] = true
			found.append(name)
	return found

static func centred(whole: Mesh) -> Mesh:
	var bounds: AABB = whole.get_aabb()
	var shift := Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z)
	var result := ArrayMesh.new()
	for surface: int in range(whole.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(whole, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in range(vertices.size()):
			vertices[i] += shift
		arrays[Mesh.ARRAY_VERTEX] = vertices
		GpuReadback.add_surface(result, whole.surface_get_primitive_type(surface), arrays)
		result.surface_set_material(surface, whole.surface_get_material(surface))
	return result

static func as_rock(whole: Mesh, pack: String, tone: float = 1.0) -> Mesh:
	var copy: Mesh = GpuReadback.copy(whole)
	for surface: int in range(copy.get_surface_count()):
		var source := whole.surface_get_material(surface) as StandardMaterial3D
		if pack == "emaceart":
			source = TownKit.source_material()
		if source == null or source.albedo_texture == null:
			continue
		var rock := source.duplicate() as StandardMaterial3D
		rock.set_meta("detail", Palette.DETAIL_ROCK)
		rock.albedo_color = Color(rock.albedo_color * tone, rock.albedo_color.a)
		copy.surface_set_material(surface, rock)
	return copy

const TRUNK_BAND: float = 0.25
const TRUNKS: StringName = &"trunk_bands"

static func trunk_at(piece: String, height: float) -> Vector2:
	var model: Mesh = mesh(piece)
	if model == null:
		return Vector2.INF
	var band: int = maxi(0, int((height - model.get_aabb().position.y) / TRUNK_BAND))
	var kept: Dictionary = model.get_meta(TRUNKS, {})
	if kept.has(band):
		return kept[band]
	var found := Vector2.INF
	if model.get_surface_count() > 0:
		var points := PackedVector3Array()
		for surface: int in range(model.get_surface_count()):
			var arrays: Array = GpuReadback.arrays(model, surface)
			if arrays.size() > Mesh.ARRAY_VERTEX and arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
				points.append_array(arrays[Mesh.ARRAY_VERTEX])
		var box: AABB = model.get_aabb()
		var reach: float = maxf(box.size.x, box.size.z) * 0.12
		var middle := Vector2.INF
		for step: int in range(band + 1):
			var low: float = box.position.y + step * TRUNK_BAND
			var sum := Vector2.ZERO
			var count: int = 0
			for point: Vector3 in points:
				if point.y < low or point.y >= low + TRUNK_BAND:
					continue
				var flat := Vector2(point.x, point.z)
				if middle != Vector2.INF and flat.distance_to(middle) > reach:
					continue
				sum += flat
				count += 1
			if count > 0:
				middle = sum / float(count)
		found = middle
	kept[band] = found
	model.set_meta(TRUNKS, kept)
	return found

static func crown(piece: String) -> Mesh:
	return ModelMeshes.of(CROWN_KEY + piece, _make_crown.bind(piece))

static func _make_crown(piece: String) -> Mesh:
	var whole: Mesh = mesh(ModelSet.crown_source(piece))
	if whole == null:
		return null
	FrameBudget.begin(&"kit.mesh.barrier")
	var leaves: Mesh = NatureMeshes.crown_of_model(whole, piece)
	FrameBudget.end(&"kit.mesh.barrier")
	return leaves

static func crown_of(whole: Mesh) -> Mesh:
	for surface: int in range(whole.get_surface_count()):
		var material := whole.surface_get_material(surface) as StandardMaterial3D
		if material == null or not material.resource_name.begins_with("leafs"):
			continue
		var arrays: Array = GpuReadback.arrays(whole, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bounds := AABB(vertices[0], Vector3.ZERO)
		for vertex: Vector3 in vertices:
			bounds = bounds.expand(vertex)
		var shift := Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z)
		for i: int in range(vertices.size()):
			vertices[i] += shift
		arrays[Mesh.ARRAY_VERTEX] = vertices
		var leaves := ArrayMesh.new()
		GpuReadback.add_surface(leaves, whole.surface_get_primitive_type(surface), arrays)
		leaves.surface_set_material(0, material)
		return leaves
	return null

static func clump(name: String) -> Mesh:
	return ModelMeshes.of(CLUMP_KEY + name, _make_clump.bind(name))

static func _make_clump(name: String) -> Mesh:
	var parts: Array = HEDGE_MASSES.get(name, [])
	if parts.is_empty():
		return null
	var leaves: Dictionary = {}
	for part: Array in parts:
		var piece: String = part[0]
		leaves[piece] = crown(piece) if piece in HEDGE_CROWNS else mesh(piece)
	FrameBudget.begin(&"kit.mesh.barrier")
	var result: Mesh = clump_of(name, leaves)
	FrameBudget.end(&"kit.mesh.barrier")
	return result

static func clump_of(name: String, leaves_of: Dictionary) -> Mesh:
	var parts: Array = HEDGE_MASSES.get(name, [])
	if parts.is_empty():
		return null
	var base: StandardMaterial3D = null
	var far: bool = true
	for part: Array in parts:
		var leaves: Mesh = leaves_of.get(part[0])
		if leaves == null:
			return null
		var own := leaves.surface_get_material(0) as StandardMaterial3D
		if base == null or tone_light(own) > tone_light(base):
			base = own
		far = far and leaves.has_meta(FAR)
	var textured: bool = base != null and base.albedo_texture != null
	var built: Dictionary = {"vertices": PackedVector3Array(), "normals": PackedVector3Array(), "tangents": PackedFloat32Array(),
		"uvs": PackedVector2Array(), "colours": PackedColorArray()}
	var near: PackedInt32Array = PackedInt32Array()
	for part: Array in parts:
		near.append_array(add_part(built, leaves_of.get(part[0]), part, base, textured))
	var coarse_from: int = (built["vertices"] as PackedVector3Array).size()
	var coarse := PackedInt32Array()
	if far:
		for part: Array in parts:
			coarse.append_array(add_part(built, (leaves_of.get(part[0]) as Mesh).get_meta(FAR), part, base, textured))
	var vertices: PackedVector3Array = built["vertices"]
	var bounds := AABB(vertices[0], Vector3.ZERO)
	for index: int in near:
		bounds = bounds.expand(vertices[index])
	var shift := Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z)
	for i: int in range(vertices.size()):
		vertices[i] += shift
	if far and not coarse.is_empty() and vertices.size() > coarse_from:
		var coarse_bounds: AABB = AABB(vertices[coarse_from], Vector3.ZERO)
		for i: int in range(coarse_from + 1, vertices.size()):
			coarse_bounds = coarse_bounds.expand(vertices[i])
		var near_min: Vector3 = bounds.position + shift
		var near_size: Vector3 = bounds.size
		var coarse_size: Vector3 = coarse_bounds.size
		var scale: Vector3 = Vector3(
			near_size.x / maxf(coarse_size.x, 0.000001) if coarse_size.x > 0.0 else 0.0,
			near_size.y / maxf(coarse_size.y, 0.000001) if coarse_size.y > 0.0 else 0.0,
			near_size.z / maxf(coarse_size.z, 0.000001) if coarse_size.z > 0.0 else 0.0)
		for i: int in range(coarse_from, vertices.size()):
			vertices[i] = near_min + (vertices[i] - coarse_bounds.position) * scale
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = built["normals"]
	arrays[Mesh.ARRAY_COLOR] = built["colours"]
	arrays[Mesh.ARRAY_INDEX] = near
	if textured:
		arrays[Mesh.ARRAY_TEX_UV] = built["uvs"]
		arrays[Mesh.ARRAY_TANGENT] = built["tangents"]
	var result := ArrayMesh.new()
	GpuReadback.add_surface(result, Mesh.PRIMITIVE_TRIANGLES, arrays, [], {bounds.size.y * BUSH_LOD_ERROR * 2.0: coarse} if far else {})
	result.surface_set_material(0, base)
	return result

static func add_part(built: Dictionary, leaves: Mesh, part: Array, base: StandardMaterial3D, textured: bool) -> PackedInt32Array:
	var arrays: Array = GpuReadback.arrays(leaves, 0)
	var place := Transform3D(Basis.from_euler(part[3]) * Basis.from_scale(part[2]), part[1])
	var turn: Basis = place.basis.inverse().transposed()
	var light: float = float(part[4])
	var own := leaves.surface_get_material(0) as StandardMaterial3D
	var tone: Color = Color(light, light, light) if textured \
		else part_tone(own, base, light)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var facing: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var source_colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays.size() > Mesh.ARRAY_COLOR \
		and arrays[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
	var use_source: bool = own != null and own.vertex_color_use_as_albedo \
		and source_colours.size() == points.size()
	var vertices: PackedVector3Array = built["vertices"]
	var normals: PackedVector3Array = built["normals"]
	var colours: PackedColorArray = built["colours"]
	var first: int = vertices.size()
	for i: int in range(points.size()):
		vertices.append(place * points[i])
		normals.append((turn * facing[i]).normalized())
		if use_source:
			var source: Color = source_colours[i]
			colours.append(Color(tone.r * source.r, tone.g * source.g, tone.b * source.b, tone.a * source.a))
		else:
			colours.append(tone)
	built["vertices"] = vertices
	built["normals"] = normals
	built["colours"] = colours
	if textured:
		var uvs: PackedVector2Array = built["uvs"]
		uvs.append_array(filled(arrays[Mesh.ARRAY_TEX_UV], Mesh.ARRAY_TEX_UV, points.size()))
		built["uvs"] = uvs
		var tangents: PackedFloat32Array = built["tangents"]
		var along: PackedFloat32Array = filled(arrays[Mesh.ARRAY_TANGENT], Mesh.ARRAY_TANGENT, points.size())
		for i: int in range(points.size()):
			var t: Vector3 = (place.basis * Vector3(along[i * 4], along[i * 4 + 1], along[i * 4 + 2])).normalized()
			tangents.append_array([t.x, t.y, t.z, along[i * 4 + 3]])
		built["tangents"] = tangents
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
	var indices := PackedInt32Array()
	for index: int in order:
		indices.append(first + index)
	return indices

static func tone_light(material: StandardMaterial3D) -> float:
	if material == null:
		return 0.0
	if material.albedo_texture != null:
		return 1.0
	return Color(str(Palette.TONES.get(material.resource_name, "535c43"))).get_luminance()

static func part_tone(material: StandardMaterial3D, base: StandardMaterial3D, light: float) -> Color:
	var own := Color(str(Palette.TONES.get(material.resource_name if material != null else "", "535c43")))
	var theirs := Color(str(Palette.TONES.get(base.resource_name if base != null else "", "535c43")))
	return Color(clampf(own.r / maxf(theirs.r, 0.01) * light, 0.0, 1.0), clampf(own.g / maxf(theirs.g, 0.01) * light, 0.0, 1.0),
		clampf(own.b / maxf(theirs.b, 0.01) * light, 0.0, 1.0))

static func hedge_mesh(piece: String) -> Mesh:
	if HEDGE_MASSES.has(piece):
		return clump(piece)
	return crown(piece) if piece in HEDGE_CROWNS else mesh(piece)

static func merged_mesh(root: Node3D) -> Mesh:
	var parts: Array[MeshInstance3D] = []
	for child: Node in root.find_children("*", "MeshInstance3D", true, false):
		parts.append(child)
	if parts.is_empty():
		return null
	if parts.size() == 1 and relative_transform(parts[0], root).is_equal_approx(Transform3D.IDENTITY):
		return parts[0].mesh
	var merged := ArrayMesh.new()
	for part: MeshInstance3D in parts:
		var placement: Transform3D = relative_transform(part, root)
		for surface: int in range(part.mesh.get_surface_count()):
			var arrays: Array = GpuReadback.arrays(part.mesh, surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for i: int in range(vertices.size()):
				vertices[i] = placement * vertices[i]
			arrays[Mesh.ARRAY_VERTEX] = vertices
			if arrays[Mesh.ARRAY_NORMAL] != null:
				var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				for i: int in range(normals.size()):
					normals[i] = (placement.basis * normals[i]).normalized()
				arrays[Mesh.ARRAY_NORMAL] = normals
			GpuReadback.add_surface(merged, part.mesh.surface_get_primitive_type(surface), arrays)
			merged.surface_set_material(merged.get_surface_count() - 1, part.mesh.surface_get_material(surface))
	return merged

static func relative_transform(node: Node3D, ancestor: Node3D) -> Transform3D:
	var result := Transform3D()
	var current: Node = node
	while current != null and current != ancestor:
		if current is Node3D:
			result = (current as Node3D).transform * result
		current = current.get_parent()
	return result

static func crown_of_model(whole: Mesh, piece: String) -> Mesh:
	var width: float = ModelSet.crown_width(piece)
	if width <= 0.0 or whole.get_surface_count() == 0:
		return NatureMeshes.crown_of(whole)
	var arrays: Array = GpuReadback.arrays(whole, 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var box := AABB(points[0], Vector3.ZERO)
	for point: Vector3 in points:
		box = box.expand(point)
	var fit: float = width / maxf(maxf(box.size.x, box.size.z), 0.001)
	var foot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	for i: int in range(points.size()):
		points[i] = (points[i] - foot) * fit
	arrays[Mesh.ARRAY_VERTEX] = points
	var own := ArrayMesh.new()
	GpuReadback.add_surface(own, whole.surface_get_primitive_type(0), arrays)
	own.surface_set_material(0, whole.surface_get_material(0))
	return own
