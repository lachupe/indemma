class_name NatureMeshes
extends NatureKit

const FieldFoliage = preload("res://src/runtime/rooms/field_foliage.gd")
const TreeFoliage = preload("res://src/runtime/rooms/tree_foliage.gd")
const RockDetail = preload("res://src/runtime/rooms/rock_detail.gd")
const ShrubDetail = preload("res://src/runtime/rooms/shrub_detail.gd")
const ThornMeshes = preload("res://src/runtime/rooms/thorn_meshes.gd")
const OUTSIDE_PIECES: String = "res://data/render/outside_pieces.json"

static func cached(piece: String) -> bool:
	if ModelMeshes.has(MESH_KEY + piece):
		return true
	var thorn_species: String = ThornMeshes.species_of(piece)
	return not thorn_species.is_empty() and ModelMeshes.has(MESH_KEY + thorn_species)

static func mesh(piece: String, reduced: bool = false) -> Mesh:
	var key: String = (REDUCED_KEY if reduced else MESH_KEY) + piece
	var found: Mesh = ModelMeshes.found(key)
	if found != null:
		return found
	var thorn_species: String = ThornMeshes.species_of(piece)
	if not thorn_species.is_empty() and ThornMeshes.available():
		var thorn_key: String = (REDUCED_KEY if reduced else MESH_KEY) + thorn_species
		if thorn_key == key:
			return ModelMeshes.of(thorn_key, func() -> Mesh: return ThornMeshes.mesh(thorn_species, reduced))
		return ModelMeshes.of(key, func() -> Mesh:
			return ModelMeshes.of(thorn_key, func() -> Mesh: return ThornMeshes.mesh(thorn_species, reduced)))
	var path: String = model_path(piece)
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return ModelMeshes.of(key, _make_mesh.bind(piece, path, reduced))

static func installed(piece: String) -> Mesh:
	var found: Mesh = mesh(piece)
	if found == null:
		KitLoad.missing(piece)
	return found

static func leaf_crown(piece: String, sparing: bool) -> ArrayMesh:
	if not sparing:
		return mesh(piece) as ArrayMesh
	var entry: Dictionary = TreeFoliage.for_full(entry_of(piece, false))
	if not entry.has(TreeFoliage.PATH):
		return null
	return ModelMeshes.of(MESH_KEY + "crown:" + piece, _make_sparing_crown.bind(entry)) as ArrayMesh

static func _make_sparing_crown(entry: Dictionary) -> Mesh:
	var path: String = TypedRead.text(entry, TreeFoliage.PATH)
	var scene: PackedScene = KitLoad.scene(TypedRead.text(entry, "path"), &"kit.load")
	var whole := from_scene(scene, entry, {path: level_resource(path, &"kit.load")}) as ArrayMesh
	if whole == null or not whole.has_meta(Palette.CANOPY_CUTOUT):
		return whole
	return TreeFoliage.sparing(whole)

static func _make_mesh(piece: String, path: String, reduced: bool) -> Mesh:
	var barrier: bool = barrier_piece(piece)
	var load_label: StringName = &"kit.load.barrier" if barrier else &"kit.load"
	var mesh_label: StringName = &"kit.mesh.barrier" if barrier else &"kit.mesh"
	var entry: Dictionary = making_entry(piece, reduced)
	var scene: PackedScene = KitLoad.scene(path, load_label)
	FrameBudget.begin(mesh_label, path)
	var bytes: int = GpuReadback.gpu_bytes()
	var lod_scenes: Dictionary[String, Resource] = {}
	for lod_path: String in level_files_of(entry):
		if ResourceLoader.exists(lod_path):
			lod_scenes[lod_path] = level_resource(lod_path, load_label)
	var found: Mesh = from_scene(scene, entry, lod_scenes)
	if found == null and KitLoad.playing() and light_from_own_levels(piece):
		var standing: Mesh = KitLoad.stand_in_mesh(path)
		found = _stood(standing, entry, centring_shift(standing) if bool(entry.get("centre", false)) else Vector3.ZERO)
	GpuReadback.charge(mesh_label, GpuReadback.gpu_bytes() - bytes)
	FrameBudget.end(mesh_label)
	return found

static func _mark_leaves(tree: Mesh, entry: Dictionary) -> void:
	if tree.has_meta(Palette.CANOPY_CUTOUT):
		return
	for surface: int in range(tree.get_surface_count()):
		var own := tree.surface_get_material(surface) as StandardMaterial3D
		if own == null:
			continue
		if light_levels(entry) and own.albedo_texture != null:
			var model := PlantColours.key_of(TypedRead.text(entry, "path"))
			if PlantColours.models().has(model):
				own.set_meta(PlantColours.MODEL, model)
		if own.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and Palette.is_leaves(tree, surface):
			own.set_meta(Palette.CANOPY_CUTOUT, true)
			tree.set_meta(Palette.CANOPY_CUTOUT, true)

static func forget_made() -> void:
	ModelMeshes.forget(MADE_KEY)

static func made_for() -> String:
	var build: Dictionary = GraphicsSettings.room_build()
	return "%s %s" % [build["trees"], build["level_pixels"]]

static func follow_build() -> void:
	ModelMeshes.follow(MADE_KEY, made_for())

static func lod_paths_of(entry: Dictionary) -> Array[String]:
	var paths: Array[String] = []
	paths.assign(entry.get("lod", []) as Array)
	return paths

static func level_files_of(entry: Dictionary) -> Array[String]:
	var paths: Array[String] = lod_paths_of(entry)
	if entry.has(TreeFoliage.PATH):
		paths.append(TypedRead.text(entry, TreeFoliage.PATH))
	return paths

static func level_resource(path: String, label: StringName) -> Resource:
	if not path.ends_with(".res"):
		return KitLoad.scene(path, label)
	var found: Resource = KitLoad.loaded(path)
	if found == null and KitLoad.playing() and not KitLoad.failed(path):
		KitLoad.note_stand_in(path)
	return found

static func _scene_mesh(scene: PackedScene, entry: Dictionary) -> Mesh:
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
	return found

static func from_scene(scene: PackedScene, entry: Dictionary, lod_scenes: Dictionary = {}) -> Mesh:
	var made: Mesh = _made_from(scene, entry, lod_scenes)
	if made != null and (light_levels(entry) or (TypedRead.flag(entry, "tree") and made.get_surface_count() >= 2)):
		_mark_leaves(made, entry)
	return made

static func _made_from(scene: PackedScene, entry: Dictionary, lod_scenes: Dictionary) -> Mesh:
	if scene == null:
		return null
	var full: Mesh = _scene_mesh(scene, entry)
	if full == null:
		return null
	var shift: Vector3 = centring_shift(full) if bool(entry.get("centre", false)) else Vector3.ZERO
	if KitLoad.is_stand_in(scene):
		return _stood(full, entry, shift)
	if entry.has(TreeFoliage.PATH) and not starts_reduced(entry):
		var path: String = TypedRead.text(entry, TreeFoliage.PATH)
		var crown := (level_resource(path, &"kit.load") if lod_scenes.is_empty() else lod_scenes.get(path)) as ArrayMesh
		var source: String = TypedRead.text(entry, "path")
		var sizes: Array[float] = LEVEL_PIXELS.slice(0, TreeFoliage.LEVELS)
		if TreeFoliage.fits(crown, full, source, sizes):
			var grown: float = TypedRead.num(entry, GROWN, 1.0)
			var measure: float = level_size(full.get_aabb().size) * grown
			var tree: Mesh = TreeFoliage.build(crown, full, source, shift, grown, lod_keys(measure, sizes.size(), sizes))
			if tree != null:
				return KitDarken.of(tree, entry)
	var basename: String = str(entry.get("path", "")).get_file()
	var levels: Array[Mesh] = _own_levels(entry, lod_scenes)
	if not levels.is_empty():
		levels = ShrubDetail.authored_levels(basename, full, levels)
		return _with_own_levels(full, levels, entry, shift)
	if starts_reduced(entry) and not lod_paths_of(entry).is_empty():
		return null
	var found: Mesh = _stood(full, entry, shift)
	var replaced: Mesh = field_replacement(found, entry)
	if replaced != null:
		return replaced
	found = ShrubDetail.scrub(basename, found)
	found = RockDetail.refine(str(entry.get("source_form", basename)), found, float(entry.get("source_aspect", 0.0)))
	found = KitDarken.of(found, entry)
	return FarTree.with_far(found) if FarTree.wanted(entry) else found

static func _own_levels(entry: Dictionary, lod_scenes: Dictionary) -> Array[Mesh]:
	var levels: Array[Mesh] = []
	var paths: Array[String] = lod_paths_of(entry)
	for path: String in paths:
		var scene: PackedScene = lod_scenes.get(path) as PackedScene
		if scene == null and lod_scenes.is_empty() and ResourceLoader.exists(path):
			scene = KitLoad.scene(path, &"kit.load")
		var level: Mesh = null if KitLoad.is_stand_in(scene) else _scene_mesh(scene, entry)
		if level != null:
			levels.append(level)
	if levels.size() < paths.size():
		levels.clear()
	return levels

static func _with_own_levels(full: Mesh, levels: Array[Mesh], entry: Dictionary, shift: Vector3) -> Mesh:
	var skipped: int = 1 if starts_reduced(entry) else 0
	var base: Mesh = full
	if skipped > 0:
		base = _wearing(levels[0], full)
	var drawn: Array[Mesh] = [_stood(base, entry, shift)]
	for level: Mesh in levels.slice(skipped):
		drawn.append(_stood(level, entry, shift))
	for index: int in range(drawn.size()):
		drawn[index] = KitDarken.of(drawn[index], entry)
	var near: Mesh = drawn.pop_front()
	var measure: float = level_measure(full.get_aabb().size, entry) * float(entry.get(GROWN, 1.0))
	var sizes: Array[float] = PIXELS_FROM_MIDDLE if skipped > 0 or light_levels(entry) else LEVEL_PIXELS
	return with_lod_surfaces(near, drawn, lod_keys(measure, drawn.size(), sizes))

static func _stood(whole: Mesh, entry: Dictionary, shift: Vector3) -> Mesh:
	var grown: float = float(entry.get(GROWN, 1.0))
	var stood: Mesh = centred_by(whole, shift, grown) if bool(entry.get("centre", false)) or grown != 1.0 else whole
	if TypedRead.flag(entry, "rock") or TypedRead.flag(entry, "rock_grain"):
		return as_rock(stood, entry)
	return stood

static func _wearing(level: Mesh, full: Mesh) -> Mesh:
	var worn: Mesh = GpuReadback.copy(level)
	var materials: Dictionary[String, Material] = {}
	for surface: int in range(full.get_surface_count()):
		materials[_surface_role(full, surface)] = full.surface_get_material(surface)
	for surface: int in range(worn.get_surface_count()):
		var role: String = _surface_role(level, surface)
		if materials.has(role):
			worn.surface_set_material(surface, materials[role])
	return worn

static func field_replacement(full: Mesh, entry: Dictionary) -> Mesh:
	var source: String = str(entry.get("path", "")).get_file()
	if source.is_empty():
		return null
	if source == FieldFoliage.THICKET_FILE and entry.has("wood_profile"):
		return _woodland(str(entry["wood_profile"]), full.get_aabb(), entry)
	var made: Dictionary = FieldFoliage.levels(source, full, entry)
	return null if made.is_empty() else _field_levels(made, starts_reduced(entry))

static func _field_levels(made: Dictionary, reduced: bool) -> Mesh:
	var near: Array = made["near"] as Array
	var mid: Array = made["mid"] as Array
	var far: Array = made["far"] as Array
	var material: Material = made["material"] as Material
	var height: float = float(made["height"])
	var base: Array = near
	var levels: Array = [mid, far]
	var sizes: Array[float] = BUSH_PIXELS
	if reduced:
		base = mid
		levels = [far]
		sizes = BUSH_PIXELS_FROM_MIDDLE
	var result: ArrayMesh = with_lod_arrays(base, levels, material, sizes, height)
	var alone := ArrayMesh.new()
	GpuReadback.add_surface(alone, Mesh.PRIMITIVE_TRIANGLES, far)
	alone.surface_set_material(0, material)
	result.set_meta(FAR, alone)
	return result

const BUSH_PIXELS: Array[float] = [1.0 / 0.012, 1.0 / 0.036]
const BUSH_PIXELS_FROM_MIDDLE: Array[float] = [1.0 / 0.024]
const FAR: StringName = &"far_copy"
const GROWN: StringName = &"grown"
const LEVEL_PIXELS: Array[float] = [200.0, 66.0, 25.0]
const PIXELS_FROM_MIDDLE: Array[float] = [130.0, 50.0]
const FLAT_SHARE: float = 0.5
const BY_SIDE: StringName = &"levels_by_side"

static func _is_field_source(source: String) -> bool:
	return FieldFoliage.is_field_source(source)

static func light_levels(entry: Dictionary) -> bool:
	return TypedRead.flag(entry, "light_levels")

static func starts_reduced(entry: Dictionary) -> bool:
	return not light_levels(entry) and (TypedRead.flag(entry, "reduced") or TypedRead.flag(entry, "light"))

static func drawn_piece(piece: String, light: bool = GraphicsSettings.room_build()["trees"] == "light") -> String:
	if not light:
		return piece
	var models := PropNames.model_set()
	var full := TypedRead.text(TypedRead.dict(models, "replaced"), piece, piece)
	var placed := TypedRead.text(TypedRead.dict(models, "light_of"), full, full)
	var pairs := TypedRead.dict(models, "light_pairs")
	return TypedRead.text(pairs, full, TypedRead.text(pairs, placed, piece))

static func light_from_own_levels(piece: String) -> bool:
	var entry := entry_of(piece, false)
	var levels := lod_paths_of(entry)
	return not levels.is_empty() and GraphicsSettings.room_build()["trees"] == "light" \
		and not light_levels(entry) and drawn_piece(piece, true) == piece \
		and levels.all(func(path: String) -> bool: return ResourceLoader.exists(path))

static func _grown(piece: String) -> float:
	return height_of(piece) / height_of(piece, false)

static func drawn_width_of(piece: String) -> float:
	return width_of(piece, false) * _grown(piece) if light_from_own_levels(piece) else width_of(drawn_piece(piece))

static func drawn_depth_of(piece: String) -> float:
	return depth_of(piece, false) * _grown(piece) if light_from_own_levels(piece) else depth_of(drawn_piece(piece))

static func drawn_radius_of(piece: String) -> float:
	return drawn_width_of(piece) * 0.5

static func outside_entry(piece: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(OUTSIDE_PIECES)), piece)

static func model_path(piece: String) -> String:
	var own: Dictionary = outside_entry(piece)
	if not own.is_empty():
		return TypedRead.text(own, "path")
	return path_of(piece, false) if light_from_own_levels(piece) else path_of(drawn_piece(piece))

static func making_entry(piece: String, reduced: bool = false) -> Dictionary:
	if reduced:
		var shorter: Dictionary = making_entry(piece).duplicate()
		shorter.erase(TreeFoliage.PATH)
		shorter["reduced"] = true
		return shorter
	var outside: Dictionary = outside_entry(piece)
	if not outside.is_empty():
		return outside.duplicate()
	if light_from_own_levels(piece):
		var own: Dictionary = entry_of(piece, false).duplicate()
		own["light"] = true
		own[GROWN] = _grown(piece)
		return own
	var entry := entry_of(drawn_piece(piece))
	if str(entry.get("path", "")).get_file() == "Light_Boulder.glb":
		entry = entry.duplicate()
		entry["source_form"] = path_of(piece, false).get_file()
		entry["source_aspect"] = width_of(piece, false) / depth_of(piece, false)
	if not _is_field_source(str(entry.get("path", "")).get_file()):
		var selected := TreeFoliage.for_full(entry)
		if not selected.has(TreeFoliage.PATH) or GraphicsSettings.room_build()["trees"] == "light":
			return entry
		return selected
	entry = entry.duplicate()
	entry["light"] = GraphicsSettings.live_barrier_detail() == "light"
	entry[FieldFoliage.MATERIAL] = FieldFoliage.material_of(entry)
	entry[FieldFoliage.SHARE] = FieldFoliage.bush_share(str(entry["path"]))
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

static func level_size(size: Vector3) -> float:
	var side: float = maxf(size.x, size.z)
	return side if size.y < side * FLAT_SHARE else size.y

static func level_measure(size: Vector3, entry: Dictionary) -> float:
	return maxf(size.x, size.z) if TypedRead.flag(entry, BY_SIDE) else level_size(size)

static func lod_keys(measure: float, count: int, sizes: Array[float] = LEVEL_PIXELS) -> Array[float]:
	var keys: Array[float] = []
	var pixels: float = sizes[0]
	for index: int in range(count):
		pixels = sizes[index] if index < sizes.size() else pixels * 0.5
		keys.append(measure * DrawReach.lod_pixels() / pixels)
	return keys

static func _lod_arrays(source: Array) -> Array:
	var whole: Array = source.duplicate(true)
	if whole.size() < Mesh.ARRAY_MAX:
		whole.resize(Mesh.ARRAY_MAX)
	for kind: int in range(Mesh.ARRAY_MAX):
		if not kind in LOD_ATTRIBUTES and kind != Mesh.ARRAY_INDEX:
			whole[kind] = null
	return whole

static func _degenerate_indices(vertices: int) -> PackedInt32Array:
	if vertices <= 0:
		return PackedInt32Array()
	return PackedInt32Array([0, 0, 0])

static func with_lod_blocks(full_surfaces: Array, level_surfaces: Array, materials: Array, primitives: Array,
		keys: Array[float], names: Array) -> ArrayMesh:
	var result := ArrayMesh.new()
	for surface: int in range(full_surfaces.size()):
		var whole: Array = _lod_arrays(full_surfaces[surface] as Array)
		var first: int = (whole[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if whole[Mesh.ARRAY_INDEX] == null:
			whole[Mesh.ARRAY_INDEX] = PackedInt32Array(range(first))
		var lods: Dictionary = {}
		for level_index: int in range(level_surfaces.size()):
			var level: Array = level_surfaces[level_index] as Array
			var part: Variant = level[surface] if surface < level.size() else null
			var key: float = keys[level_index]
			if part == null:
				lods[key] = _degenerate_indices(first)
				continue
			var block: Array = _lod_arrays(part as Array)
			var extra: int = (block[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			if extra <= 0:
				lods[key] = _degenerate_indices(first)
				continue
			var offset: int = (whole[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			for kind: int in LOD_ATTRIBUTES:
				if whole[kind] != null:
					whole[kind] = whole[kind] + filled(block[kind], kind, extra)
			var coarse := PackedInt32Array()
			var theirs: PackedInt32Array = block[Mesh.ARRAY_INDEX] if block[Mesh.ARRAY_INDEX] != null \
				else PackedInt32Array(range(extra))
			for index: int in theirs:
				coarse.append(offset + index)
			lods[key] = coarse
		var primitive: Mesh.PrimitiveType = primitives[surface] as Mesh.PrimitiveType
		GpuReadback.add_surface(result, primitive, whole, [], lods)
		result.surface_set_material(surface, materials[surface] as Material)
		var name: String = str(names[surface]) if surface < names.size() else ""
		if not name.is_empty():
			result.surface_set_name(surface, name)
	return result

static func _material_name(material: Material) -> String:
	return "" if material == null else material.resource_name

static func _surface_role(mesh: Mesh, surface: int) -> String:
	var role: String = _material_name(mesh.surface_get_material(surface))
	if role.is_empty():
		return ""
	var seen: int = 0
	for earlier: int in range(surface):
		if _material_name(mesh.surface_get_material(earlier)) == role:
			seen += 1
	return "%s#%d" % [role, seen]

static func _matched_surfaces(full: Mesh, level: Mesh) -> Array:
	var matched: Array = []
	if full == null or level == null:
		return matched
	var by_role: Dictionary[String, int] = {}
	for level_surface: int in range(level.get_surface_count()):
		var role: String = _surface_role(level, level_surface)
		if not role.is_empty() and not by_role.has(role):
			by_role[role] = level_surface
	for full_surface: int in range(full.get_surface_count()):
		var role: String = _surface_role(full, full_surface)
		if not role.is_empty() and by_role.has(role):
			matched.append(GpuReadback.arrays(level, by_role[role]))
		elif role.is_empty() and full_surface < level.get_surface_count():
			matched.append(GpuReadback.arrays(level, full_surface))
		else:
			matched.append(null)
	return matched

static func with_lod_surfaces(full: Mesh, levels: Array[Mesh], keys: Array[float]) -> ArrayMesh:
	var full_surfaces: Array = []
	var materials: Array = []
	var primitives: Array = []
	var names: Array = []
	for surface: int in range(full.get_surface_count()):
		full_surfaces.append(GpuReadback.arrays(full, surface))
		materials.append(full.surface_get_material(surface))
		primitives.append(full.surface_get_primitive_type(surface))
		names.append(full.surface_get_name(surface))
	var level_surfaces: Array = []
	for level: Mesh in levels:
		level_surfaces.append(_matched_surfaces(full, level))
	return with_lod_blocks(full_surfaces, level_surfaces, materials, primitives, keys, names)

static func with_lod(full: Mesh, levels: Array[Mesh], material: Material, sizes: Array[float] = BUSH_PIXELS) -> ArrayMesh:
	var whole: Array = GpuReadback.arrays(full, 0)
	var parts: Array = []
	for level: Mesh in levels:
		parts.append(GpuReadback.arrays(level, 0))
	return with_lod_arrays(whole, parts, material, sizes, full.get_aabb().size.y)

static func with_lod_arrays(full: Array, levels: Array, material: Material, sizes: Array[float] = BUSH_PIXELS, height: float = 0.0) -> ArrayMesh:
	var whole: Array = _lod_arrays(full)
	var points: PackedVector3Array = whole[Mesh.ARRAY_VERTEX]
	if height <= 0.0:
		if not points.is_empty():
			var box := AABB(points[0], Vector3.ZERO)
			for point: Vector3 in points:
				box = box.expand(point)
			height = box.size.y
	var keys: Array[float] = lod_keys(height, levels.size(), sizes)
	var surface_levels: Array = []
	for part: Variant in levels:
		surface_levels.append([part])
	return with_lod_blocks([whole], surface_levels, [material], [Mesh.PRIMITIVE_TRIANGLES], keys, [""])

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

static func centring_shift(whole: Mesh) -> Vector3:
	var bounds: AABB = whole.get_aabb()
	return Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z)

static func centred_by(whole: Mesh, shift: Vector3, grown: float = 1.0) -> Mesh:
	var result := ArrayMesh.new()
	for surface: int in range(whole.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(whole, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in range(vertices.size()):
			vertices[i] = (vertices[i] + shift) * grown
		arrays[Mesh.ARRAY_VERTEX] = vertices
		GpuReadback.add_surface(result, whole.surface_get_primitive_type(surface), arrays)
		result.surface_set_material(surface, whole.surface_get_material(surface))
	return result

static func centred(whole: Mesh) -> Mesh:
	return centred_by(whole, centring_shift(whole))

static func as_rock(whole: Mesh, entry: Dictionary) -> Mesh:
	var pack: String = TypedRead.text(entry, "pack")
	var tone: float = TypedRead.num(entry, "tone", 1.0)
	var copy: Mesh = GpuReadback.copy(whole)
	for surface: int in range(copy.get_surface_count()):
		var source := whole.surface_get_material(surface) as StandardMaterial3D
		if pack == "emaceart":
			source = TownKit.source_material()
		if source == null or (source.albedo_texture == null and not TypedRead.flag(entry, "rock_grain")):
			continue
		var rock := source.duplicate() as StandardMaterial3D
		rock.set_meta("detail", Palette.DETAIL_ROCK)
		rock.albedo_color = Color(rock.albedo_color * tone, rock.albedo_color.a)
		copy.surface_set_material(surface, rock)
	return copy

const TRUNK_BAND: float = 0.25
const TRUNKS: StringName = &"trunk_bands"

static func full_points(arrays: Array) -> PackedVector3Array:
	if arrays.size() <= Mesh.ARRAY_VERTEX or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
		return PackedVector3Array()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if arrays.size() <= Mesh.ARRAY_INDEX or not arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		return points
	var last: int = -1
	for index: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
		last = maxi(last, index)
	return points.slice(0, last + 1) if last >= 0 else points

static func trunk_at(piece: String, height: float) -> Vector2:
	var model: Mesh = mesh(piece)
	if model == null:
		return Vector2.INF
	if not model.has_meta(TRUNKS):
		model.set_meta(TRUNKS, trunk_middles(model))
	var middles: PackedVector2Array = model.get_meta(TRUNKS)
	if middles.is_empty():
		return Vector2.INF
	return middles[clampi(int((height - model.get_aabb().position.y) / TRUNK_BAND), 0, middles.size() - 1)]

static func trunk_middles(model: Mesh) -> PackedVector2Array:
	var box: AABB = model.get_aabb()
	var bands: Array[PackedVector2Array] = []
	for surface: int in range(model.get_surface_count()):
		for point: Vector3 in full_points(GpuReadback.arrays(model, surface)):
			var band: int = maxi(0, int((point.y - box.position.y) / TRUNK_BAND))
			while bands.size() <= band:
				bands.append(PackedVector2Array())
			bands[band].append(Vector2(point.x, point.z))
	var reach: float = maxf(box.size.x, box.size.z) * 0.12
	var middles := PackedVector2Array()
	var middle := Vector2.INF
	for band: PackedVector2Array in bands:
		var sum := Vector2.ZERO
		var count: int = 0
		for flat: Vector2 in band:
			if middle != Vector2.INF and flat.distance_to(middle) > reach:
				continue
			sum += flat
			count += 1
		if count > 0:
			middle = sum / float(count)
		middles.append(middle)
	return middles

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

const WOODLAND: Array[String] = ["wood_fir", "wood_mixed", "wood_dark"]

static func woodland_entry(light: bool = GraphicsSettings.room_build()["trees"] == "light", reduced: bool = GraphicsSettings.live_barrier_detail() == "light") -> Dictionary:
	if light:
		return {}
	var entry: Dictionary = entry_of("urgent_forest_edge_thicket_dark", false).duplicate()
	var material: StandardMaterial3D = FieldFoliage.material_of(entry)
	if not material.has_meta(Palette.BUSH_CARDS):
		return {}
	entry[FieldFoliage.MATERIAL] = material
	entry[FieldFoliage.SHARE] = FieldFoliage.bush_share()
	entry["reduced"] = reduced
	return entry

static func _part_transform(part: Array) -> Transform3D:
	return Transform3D(Basis.from_euler(part[3]) * Basis.from_scale(part[2]), part[1])

static func _woodland_frame(parts: Array, leaves_of: Dictionary) -> AABB:
	var bounds := AABB()
	var started := false
	for part: Array in parts:
		var leaves: Mesh = leaves_of[part[0]]
		var arrays: Array = GpuReadback.arrays(leaves, 0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		var place: Transform3D = _part_transform(part)
		for index: int in order:
			var point := place * points[index]
			bounds = bounds.expand(point) if started else AABB(point, Vector3.ZERO)
			started = true
	return AABB(Vector3(-bounds.size.x * 0.5, 0.0, -bounds.size.z * 0.5), bounds.size)

static func _woodland_shape(name: String, frame: AABB, data: Array) -> void:
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	var colours: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var shade := 0.84 if name == "wood_dark" else (0.93 if name == "wood_fir" else 1.0)
	var peak := 0.0
	for i: int in points.size():
		var p := points[i]
		var x := 2.0 * p.x / frame.size.x
		var z := 2.0 * p.z / frame.size.z
		var height: float
		var slope: Vector2
		match name:
			"wood_fir":
				height = 1.0 - 0.29 * (x * x + z * z)
				slope = Vector2(-0.58 * x, -0.58 * z)
			"wood_mixed":
				var lobes := 2.0 * x * x - 0.68
				height = 1.0 - 0.19 * lobes * lobes - 0.055 * x - 0.05 * z * z
				slope = Vector2(-1.52 * lobes * x - 0.055, -0.10 * z)
			"wood_thorn":
				height = 0.91 + 0.085 * sin(9.0 * x + 1.5 * z) - 0.075 * z * z
				slope = Vector2(0.765 * cos(9.0 * x + 1.5 * z), 0.1275 * cos(9.0 * x + 1.5 * z) - 0.15 * z)
			_:
				height = 1.0 + 0.045 * x - 0.065 * (x * x + z * z)
				slope = Vector2(0.045 - 0.13 * x, -0.13 * z)
		var n := normals[i]
		n.y /= height
		n.x -= n.y * p.y * slope.x * 2.0 / frame.size.x
		n.z -= n.y * p.y * slope.y * 2.0 / frame.size.z
		normals[i] = n
		p.y *= height
		points[i] = p
		peak = maxf(peak, p.y)
		colours[i] *= Color(shade, shade, shade)
	var scale := frame.size.y / peak
	for i: int in points.size():
		points[i] *= Vector3(1.0, scale, 1.0)
		normals[i] = (normals[i] * Vector3(1.0, 1.0 / scale, 1.0)).normalized()
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colours

static func _woodland(name: String, frame: AABB, entry: Dictionary) -> Mesh:
	var made: Dictionary = FieldFoliage.levels_in(FieldFoliage.DARK_THICKET_FILE, frame, entry, name)
	if made.is_empty():
		return null
	var near: Array = made["near"]
	var middle: Array = made["mid"]
	var far: Array = made["far"]
	var material: Material = made["material"]
	_woodland_shape(name, frame, middle)
	_woodland_shape(name, frame, far)
	if not near.is_empty():
		_woodland_shape(name, frame, near)
	if entry.has("wood_profile"):
		return _field_levels(made, near.is_empty())
	if near.is_empty():
		return with_lod_arrays(middle, [far], material, BUSH_PIXELS_FROM_MIDDLE, level_size(frame.size))
	return with_lod_arrays(near, [middle, far], material, BUSH_PIXELS, level_size(frame.size))

static func clump_of(name: String, leaves_of: Dictionary) -> Mesh:
	return prepared_clump(name, leaves_of, woodland_entry() if name in WOODLAND else {})

static func prepared_clump(name: String, leaves_of: Dictionary, woods: Dictionary) -> Mesh:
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
	if name in WOODLAND and not woods.is_empty():
		var mass := _woodland(name, _woodland_frame(parts, leaves_of), woods)
		if mass != null:
			return mass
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
	GpuReadback.add_surface(result, Mesh.PRIMITIVE_TRIANGLES, arrays, [], {lod_keys(bounds.size.y, 1, BUSH_PIXELS_FROM_MIDDLE)[0]: coarse} if far else {})
	result.surface_set_material(0, base)
	return result

static func add_part(built: Dictionary, leaves: Mesh, part: Array, base: StandardMaterial3D, textured: bool) -> PackedInt32Array:
	var arrays: Array = GpuReadback.arrays(leaves, 0)
	var place := _part_transform(part)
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
