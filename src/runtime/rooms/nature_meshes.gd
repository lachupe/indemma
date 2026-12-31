class_name NatureMeshes
extends NatureKit
const LapSpy_nature_meshes = preload("res://tools/lap_spy.gd")

const FieldFoliage = preload("res://src/runtime/rooms/field_foliage.gd")
const TreeFoliage = preload("res://src/runtime/rooms/tree_foliage.gd")
const RockDetail = preload("res://src/runtime/rooms/rock_detail.gd")
const ShrubDetail = preload("res://src/runtime/rooms/shrub_detail.gd")
const ThornMeshes = preload("res://src/runtime/rooms/thorn_meshes.gd")

static func cached(piece: String) -> bool:
	LapSpy_nature_meshes.lap("nature_meshes:11")
	if ModelMeshes.has(MESH_KEY + piece):
		LapSpy_nature_meshes.lap("nature_meshes:12")
		return true
	LapSpy_nature_meshes.lap("nature_meshes:13")
	var thorn_species: String = ThornMeshes.species_of(piece)
	LapSpy_nature_meshes.lap("nature_meshes:14")
	return not thorn_species.is_empty() and ModelMeshes.has(MESH_KEY + thorn_species)

static func mesh(piece: String, reduced: bool = false) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:17")
	var key: String = (REDUCED_KEY if reduced else MESH_KEY) + piece
	LapSpy_nature_meshes.lap("nature_meshes:18")
	var found: Mesh = ModelMeshes.found(key)
	LapSpy_nature_meshes.lap("nature_meshes:19")
	if found != null:
		LapSpy_nature_meshes.lap("nature_meshes:20")
		return found
	LapSpy_nature_meshes.lap("nature_meshes:21")
	var thorn_species: String = ThornMeshes.species_of(piece)
	LapSpy_nature_meshes.lap("nature_meshes:22")
	if not thorn_species.is_empty() and ThornMeshes.available():
		LapSpy_nature_meshes.lap("nature_meshes:23")
		var thorn_key: String = (REDUCED_KEY if reduced else MESH_KEY) + thorn_species
		LapSpy_nature_meshes.lap("nature_meshes:24")
		if thorn_key == key:
			LapSpy_nature_meshes.lap("nature_meshes:25")
			return ModelMeshes.of(thorn_key, func() -> Mesh: return ThornMeshes.mesh(thorn_species, reduced))
		LapSpy_nature_meshes.lap("nature_meshes:26")
		return ModelMeshes.of(key, func() -> Mesh:
			return ModelMeshes.of(thorn_key, func() -> Mesh: return ThornMeshes.mesh(thorn_species, reduced)))
	LapSpy_nature_meshes.lap("nature_meshes:28")
	var path: String = model_path(piece)
	LapSpy_nature_meshes.lap("nature_meshes:29")
	if path.is_empty() or not ResourceLoader.exists(path):
		LapSpy_nature_meshes.lap("nature_meshes:30")
		return null
	LapSpy_nature_meshes.lap("nature_meshes:31")
	return ModelMeshes.of(key, _make_mesh.bind(piece, path, reduced))

static func installed(piece: String) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:34")
	var found: Mesh = mesh(piece)
	LapSpy_nature_meshes.lap("nature_meshes:35")
	if found == null:
		LapSpy_nature_meshes.lap("nature_meshes:36")
		KitLoad.missing(piece)
	LapSpy_nature_meshes.lap("nature_meshes:37")
	return found

static func leaf_crown(piece: String, sparing: bool) -> ArrayMesh:
	LapSpy_nature_meshes.lap("nature_meshes:40")
	if not sparing:
		LapSpy_nature_meshes.lap("nature_meshes:41")
		return mesh(piece) as ArrayMesh
	LapSpy_nature_meshes.lap("nature_meshes:42")
	var entry: Dictionary = TreeFoliage.for_full(entry_of(piece, false))
	LapSpy_nature_meshes.lap("nature_meshes:43")
	if not entry.has(TreeFoliage.PATH):
		LapSpy_nature_meshes.lap("nature_meshes:44")
		return null
	LapSpy_nature_meshes.lap("nature_meshes:45")
	return ModelMeshes.of(MESH_KEY + "crown:" + piece, _make_sparing_crown.bind(entry)) as ArrayMesh

static func _make_sparing_crown(entry: Dictionary) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:48")
	var path: String = TypedRead.text(entry, TreeFoliage.PATH)
	LapSpy_nature_meshes.lap("nature_meshes:49")
	var scene: PackedScene = KitLoad.scene(TypedRead.text(entry, "path"), &"kit.load")
	LapSpy_nature_meshes.lap("nature_meshes:50")
	var whole := from_scene(scene, entry, {path: level_resource(path, &"kit.load")}) as ArrayMesh
	LapSpy_nature_meshes.lap("nature_meshes:51")
	if whole == null or not whole.has_meta(Palette.CANOPY_CUTOUT):
		LapSpy_nature_meshes.lap("nature_meshes:52")
		return whole
	LapSpy_nature_meshes.lap("nature_meshes:53")
	return TreeFoliage.sparing(whole)

static func _make_mesh(piece: String, path: String, reduced: bool) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:56")
	var barrier: bool = barrier_piece(piece)
	LapSpy_nature_meshes.lap("nature_meshes:57")
	var load_label: StringName = &"kit.load.barrier" if barrier else &"kit.load"
	LapSpy_nature_meshes.lap("nature_meshes:58")
	var mesh_label: StringName = &"kit.mesh.barrier" if barrier else &"kit.mesh"
	LapSpy_nature_meshes.lap("nature_meshes:59")
	var entry: Dictionary = making_entry(piece, reduced)
	LapSpy_nature_meshes.lap("nature_meshes:60")
	var scene: PackedScene = KitLoad.scene(path, load_label)
	LapSpy_nature_meshes.lap("nature_meshes:61")
	FrameBudget.begin(mesh_label, path)
	LapSpy_nature_meshes.lap("nature_meshes:62")
	var bytes: int = GpuReadback.gpu_bytes()
	LapSpy_nature_meshes.lap("nature_meshes:63")
	var lod_scenes: Dictionary[String, Resource] = {}
	LapSpy_nature_meshes.lap("nature_meshes:64")
	for lod_path: String in level_files_of(entry):
		LapSpy_nature_meshes.lap("nature_meshes:65")
		if ResourceLoader.exists(lod_path):
			LapSpy_nature_meshes.lap("nature_meshes:66")
			lod_scenes[lod_path] = level_resource(lod_path, load_label)
	LapSpy_nature_meshes.lap("nature_meshes:67")
	var found: Mesh = from_scene(scene, entry, lod_scenes)
	LapSpy_nature_meshes.lap("nature_meshes:68")
	if found == null and KitLoad.playing() and light_from_own_levels(piece):
		LapSpy_nature_meshes.lap("nature_meshes:69")
		var standing: Mesh = KitLoad.stand_in_mesh(path)
		LapSpy_nature_meshes.lap("nature_meshes:70")
		found = _stood(standing, entry, centring_shift(standing) if bool(entry.get("centre", false)) else Vector3.ZERO)
	LapSpy_nature_meshes.lap("nature_meshes:71")
	GpuReadback.charge(mesh_label, GpuReadback.gpu_bytes() - bytes)
	LapSpy_nature_meshes.lap("nature_meshes:72")
	FrameBudget.end(mesh_label)
	LapSpy_nature_meshes.lap("nature_meshes:73")
	return found

static func _mark_leaves(tree: Mesh, entry: Dictionary) -> void:
	LapSpy_nature_meshes.lap("nature_meshes:76")
	if tree.has_meta(Palette.CANOPY_CUTOUT):
		LapSpy_nature_meshes.lap("nature_meshes:77")
		return
	LapSpy_nature_meshes.lap("nature_meshes:78")
	for surface: int in range(tree.get_surface_count()):
		LapSpy_nature_meshes.lap("nature_meshes:79")
		var own := tree.surface_get_material(surface) as StandardMaterial3D
		LapSpy_nature_meshes.lap("nature_meshes:80")
		if own == null:
			LapSpy_nature_meshes.lap("nature_meshes:81")
			continue
		LapSpy_nature_meshes.lap("nature_meshes:82")
		if light_levels(entry) and own.albedo_texture != null:
			LapSpy_nature_meshes.lap("nature_meshes:83")
			var model := PlantColours.key_of(TypedRead.text(entry, "path"))
			LapSpy_nature_meshes.lap("nature_meshes:84")
			if PlantColours.models().has(model):
				LapSpy_nature_meshes.lap("nature_meshes:85")
				own.set_meta(PlantColours.MODEL, model)
		LapSpy_nature_meshes.lap("nature_meshes:86")
		if own.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and Palette.is_leaves(tree, surface):
			LapSpy_nature_meshes.lap("nature_meshes:87")
			own.set_meta(Palette.CANOPY_CUTOUT, true)
			LapSpy_nature_meshes.lap("nature_meshes:88")
			tree.set_meta(Palette.CANOPY_CUTOUT, true)

static func forget_made() -> void:
	LapSpy_nature_meshes.lap("nature_meshes:91")
	ModelMeshes.forget(MADE_KEY)

static func made_for() -> String:
	LapSpy_nature_meshes.lap("nature_meshes:94")
	var build: Dictionary = GraphicsSettings.room_build()
	LapSpy_nature_meshes.lap("nature_meshes:95")
	return "%s %s" % [build["trees"], build["level_pixels"]]

static func follow_build() -> void:
	LapSpy_nature_meshes.lap("nature_meshes:98")
	ModelMeshes.follow(MADE_KEY, made_for())

static func lod_paths_of(entry: Dictionary) -> Array[String]:
	LapSpy_nature_meshes.lap("nature_meshes:101")
	var paths: Array[String] = []
	LapSpy_nature_meshes.lap("nature_meshes:102")
	paths.assign(entry.get("lod", []) as Array)
	LapSpy_nature_meshes.lap("nature_meshes:103")
	return paths

static func level_files_of(entry: Dictionary) -> Array[String]:
	LapSpy_nature_meshes.lap("nature_meshes:106")
	var paths: Array[String] = lod_paths_of(entry)
	LapSpy_nature_meshes.lap("nature_meshes:107")
	if entry.has(TreeFoliage.PATH):
		LapSpy_nature_meshes.lap("nature_meshes:108")
		paths.append(TypedRead.text(entry, TreeFoliage.PATH))
	LapSpy_nature_meshes.lap("nature_meshes:109")
	return paths

static func level_resource(path: String, label: StringName) -> Resource:
	LapSpy_nature_meshes.lap("nature_meshes:112")
	if not path.ends_with(".res"):
		LapSpy_nature_meshes.lap("nature_meshes:113")
		return KitLoad.scene(path, label)
	LapSpy_nature_meshes.lap("nature_meshes:114")
	var found: Resource = KitLoad.loaded(path)
	LapSpy_nature_meshes.lap("nature_meshes:115")
	if found == null and KitLoad.playing() and not KitLoad.failed(path):
		LapSpy_nature_meshes.lap("nature_meshes:116")
		KitLoad.note_stand_in(path)
	LapSpy_nature_meshes.lap("nature_meshes:117")
	return found

static func _scene_mesh(scene: PackedScene, entry: Dictionary) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:120")
	if scene == null:
		LapSpy_nature_meshes.lap("nature_meshes:121")
		return null
	LapSpy_nature_meshes.lap("nature_meshes:122")
	var node: Node3D = scene.instantiate()
	LapSpy_nature_meshes.lap("nature_meshes:123")
	var found: Mesh = null
	LapSpy_nature_meshes.lap("nature_meshes:124")
	if str(entry.get("pack", "")) == "emaceart":
		LapSpy_nature_meshes.lap("nature_meshes:125")
		for child: Node in node.find_children("*_" + TownKit.DETAIL, "MeshInstance3D", true, false):
			LapSpy_nature_meshes.lap("nature_meshes:126")
			found = (child as MeshInstance3D).mesh
			LapSpy_nature_meshes.lap("nature_meshes:127")
			break
	else:
		LapSpy_nature_meshes.lap("nature_meshes:129")
		found = merged_mesh(GemLeaves.body_of(node, entry))
	LapSpy_nature_meshes.lap("nature_meshes:130")
	node.free()
	LapSpy_nature_meshes.lap("nature_meshes:131")
	return found

static func from_scene(scene: PackedScene, entry: Dictionary, lod_scenes: Dictionary = {}) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:134")
	var made: Mesh = _made_from(scene, entry, lod_scenes)
	LapSpy_nature_meshes.lap("nature_meshes:135")
	if made != null and (light_levels(entry) or (TypedRead.flag(entry, "tree") and made.get_surface_count() >= 2)):
		LapSpy_nature_meshes.lap("nature_meshes:136")
		_mark_leaves(made, entry)
	LapSpy_nature_meshes.lap("nature_meshes:137")
	return made

static func _made_from(scene: PackedScene, entry: Dictionary, lod_scenes: Dictionary) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:140")
	if scene == null:
		LapSpy_nature_meshes.lap("nature_meshes:141")
		return null
	LapSpy_nature_meshes.lap("nature_meshes:142")
	var full: Mesh = _scene_mesh(scene, entry)
	LapSpy_nature_meshes.lap("nature_meshes:143")
	if full == null:
		LapSpy_nature_meshes.lap("nature_meshes:144")
		return null
	LapSpy_nature_meshes.lap("nature_meshes:145")
	var shift: Vector3 = centring_shift(full) if bool(entry.get("centre", false)) else Vector3.ZERO
	LapSpy_nature_meshes.lap("nature_meshes:146")
	if KitLoad.is_stand_in(scene):
		LapSpy_nature_meshes.lap("nature_meshes:147")
		return _stood(full, entry, shift)
	LapSpy_nature_meshes.lap("nature_meshes:148")
	if entry.has(TreeFoliage.PATH) and not starts_reduced(entry):
		LapSpy_nature_meshes.lap("nature_meshes:149")
		var path: String = TypedRead.text(entry, TreeFoliage.PATH)
		LapSpy_nature_meshes.lap("nature_meshes:150")
		var crown := (level_resource(path, &"kit.load") if lod_scenes.is_empty() else lod_scenes.get(path)) as ArrayMesh
		LapSpy_nature_meshes.lap("nature_meshes:151")
		var source: String = TypedRead.text(entry, "path")
		LapSpy_nature_meshes.lap("nature_meshes:152")
		var sizes: Array[float] = LEVEL_PIXELS.slice(0, TreeFoliage.LEVELS)
		LapSpy_nature_meshes.lap("nature_meshes:153")
		if TreeFoliage.fits(crown, full, source, sizes):
			LapSpy_nature_meshes.lap("nature_meshes:154")
			var grown: float = TypedRead.num(entry, GROWN, 1.0)
			LapSpy_nature_meshes.lap("nature_meshes:155")
			var measure: float = level_size(full.get_aabb().size) * grown
			LapSpy_nature_meshes.lap("nature_meshes:156")
			var tree: Mesh = TreeFoliage.build(crown, full, source, shift, grown, lod_keys(measure, sizes.size(), sizes))
			LapSpy_nature_meshes.lap("nature_meshes:157")
			if tree != null:
				LapSpy_nature_meshes.lap("nature_meshes:158")
				return KitDarken.of(tree, entry)
	LapSpy_nature_meshes.lap("nature_meshes:159")
	var basename: String = str(entry.get("path", "")).get_file()
	LapSpy_nature_meshes.lap("nature_meshes:160")
	var levels: Array[Mesh] = _own_levels(entry, lod_scenes)
	LapSpy_nature_meshes.lap("nature_meshes:161")
	if not levels.is_empty():
		LapSpy_nature_meshes.lap("nature_meshes:162")
		levels = ShrubDetail.authored_levels(basename, full, levels)
		LapSpy_nature_meshes.lap("nature_meshes:163")
		return _with_own_levels(full, levels, entry, shift)
	LapSpy_nature_meshes.lap("nature_meshes:164")
	if starts_reduced(entry) and not lod_paths_of(entry).is_empty():
		LapSpy_nature_meshes.lap("nature_meshes:165")
		return null
	LapSpy_nature_meshes.lap("nature_meshes:166")
	var found: Mesh = _stood(full, entry, shift)
	LapSpy_nature_meshes.lap("nature_meshes:167")
	var replaced: Mesh = field_replacement(found, entry)
	LapSpy_nature_meshes.lap("nature_meshes:168")
	if replaced != null:
		LapSpy_nature_meshes.lap("nature_meshes:169")
		return replaced
	LapSpy_nature_meshes.lap("nature_meshes:170")
	found = ShrubDetail.scrub(basename, found)
	LapSpy_nature_meshes.lap("nature_meshes:171")
	found = RockDetail.refine(str(entry.get("source_form", basename)), found, float(entry.get("source_aspect", 0.0)))
	LapSpy_nature_meshes.lap("nature_meshes:172")
	found = KitDarken.of(found, entry)
	LapSpy_nature_meshes.lap("nature_meshes:173")
	return FarTree.with_far(found) if FarTree.wanted(entry) else found

static func _own_levels(entry: Dictionary, lod_scenes: Dictionary) -> Array[Mesh]:
	LapSpy_nature_meshes.lap("nature_meshes:176")
	var levels: Array[Mesh] = []
	LapSpy_nature_meshes.lap("nature_meshes:177")
	var paths: Array[String] = lod_paths_of(entry)
	LapSpy_nature_meshes.lap("nature_meshes:178")
	for path: String in paths:
		LapSpy_nature_meshes.lap("nature_meshes:179")
		var scene: PackedScene = lod_scenes.get(path) as PackedScene
		LapSpy_nature_meshes.lap("nature_meshes:180")
		if scene == null and lod_scenes.is_empty() and ResourceLoader.exists(path):
			LapSpy_nature_meshes.lap("nature_meshes:181")
			scene = KitLoad.scene(path, &"kit.load")
		LapSpy_nature_meshes.lap("nature_meshes:182")
		var level: Mesh = null if KitLoad.is_stand_in(scene) else _scene_mesh(scene, entry)
		LapSpy_nature_meshes.lap("nature_meshes:183")
		if level != null:
			LapSpy_nature_meshes.lap("nature_meshes:184")
			levels.append(level)
	LapSpy_nature_meshes.lap("nature_meshes:185")
	if levels.size() < paths.size():
		LapSpy_nature_meshes.lap("nature_meshes:186")
		levels.clear()
	LapSpy_nature_meshes.lap("nature_meshes:187")
	return levels

static func _with_own_levels(full: Mesh, levels: Array[Mesh], entry: Dictionary, shift: Vector3) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:190")
	var skipped: int = 1 if starts_reduced(entry) else 0
	LapSpy_nature_meshes.lap("nature_meshes:191")
	var base: Mesh = full
	LapSpy_nature_meshes.lap("nature_meshes:192")
	if skipped > 0:
		LapSpy_nature_meshes.lap("nature_meshes:193")
		base = _wearing(levels[0], full)
	LapSpy_nature_meshes.lap("nature_meshes:194")
	var drawn: Array[Mesh] = [_stood(base, entry, shift)]
	LapSpy_nature_meshes.lap("nature_meshes:195")
	for level: Mesh in levels.slice(skipped):
		LapSpy_nature_meshes.lap("nature_meshes:196")
		drawn.append(_stood(level, entry, shift))
	LapSpy_nature_meshes.lap("nature_meshes:197")
	for index: int in range(drawn.size()):
		LapSpy_nature_meshes.lap("nature_meshes:198")
		drawn[index] = KitDarken.of(drawn[index], entry)
	LapSpy_nature_meshes.lap("nature_meshes:199")
	var near: Mesh = drawn.pop_front()
	LapSpy_nature_meshes.lap("nature_meshes:200")
	var measure: float = level_measure(full.get_aabb().size, entry) * float(entry.get(GROWN, 1.0))
	LapSpy_nature_meshes.lap("nature_meshes:201")
	var sizes: Array[float] = PIXELS_FROM_MIDDLE if skipped > 0 or light_levels(entry) else LEVEL_PIXELS
	LapSpy_nature_meshes.lap("nature_meshes:202")
	return with_lod_surfaces(near, drawn, lod_keys(measure, drawn.size(), sizes))

static func _stood(whole: Mesh, entry: Dictionary, shift: Vector3) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:205")
	var grown: float = float(entry.get(GROWN, 1.0))
	LapSpy_nature_meshes.lap("nature_meshes:206")
	var stood: Mesh = centred_by(whole, shift, grown) if bool(entry.get("centre", false)) or grown != 1.0 else whole
	LapSpy_nature_meshes.lap("nature_meshes:207")
	if TypedRead.flag(entry, "rock") or TypedRead.flag(entry, "rock_grain"):
		LapSpy_nature_meshes.lap("nature_meshes:208")
		return as_rock(stood, entry)
	LapSpy_nature_meshes.lap("nature_meshes:209")
	return stood

static func _wearing(level: Mesh, full: Mesh) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:212")
	var worn: Mesh = GpuReadback.copy(level)
	LapSpy_nature_meshes.lap("nature_meshes:213")
	var materials: Dictionary[String, Material] = {}
	LapSpy_nature_meshes.lap("nature_meshes:214")
	for surface: int in range(full.get_surface_count()):
		LapSpy_nature_meshes.lap("nature_meshes:215")
		materials[_surface_role(full, surface)] = full.surface_get_material(surface)
	LapSpy_nature_meshes.lap("nature_meshes:216")
	for surface: int in range(worn.get_surface_count()):
		LapSpy_nature_meshes.lap("nature_meshes:217")
		var role: String = _surface_role(level, surface)
		LapSpy_nature_meshes.lap("nature_meshes:218")
		if materials.has(role):
			LapSpy_nature_meshes.lap("nature_meshes:219")
			worn.surface_set_material(surface, materials[role])
	LapSpy_nature_meshes.lap("nature_meshes:220")
	return worn

static func field_replacement(full: Mesh, entry: Dictionary) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:223")
	var source: String = str(entry.get("path", "")).get_file()
	LapSpy_nature_meshes.lap("nature_meshes:224")
	if source.is_empty():
		LapSpy_nature_meshes.lap("nature_meshes:225")
		return null
	LapSpy_nature_meshes.lap("nature_meshes:226")
	if source == FieldFoliage.THICKET_FILE and entry.has("wood_profile"):
		LapSpy_nature_meshes.lap("nature_meshes:227")
		return _woodland(str(entry["wood_profile"]), full.get_aabb(), entry)
	LapSpy_nature_meshes.lap("nature_meshes:228")
	var made: Dictionary = FieldFoliage.levels(source, full, entry)
	LapSpy_nature_meshes.lap("nature_meshes:229")
	return null if made.is_empty() else _field_levels(made, starts_reduced(entry))

static func _field_levels(made: Dictionary, reduced: bool) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:232")
	var near: Array = made["near"] as Array
	LapSpy_nature_meshes.lap("nature_meshes:233")
	var mid: Array = made["mid"] as Array
	LapSpy_nature_meshes.lap("nature_meshes:234")
	var far: Array = made["far"] as Array
	LapSpy_nature_meshes.lap("nature_meshes:235")
	var material: Material = made["material"] as Material
	LapSpy_nature_meshes.lap("nature_meshes:236")
	var height: float = float(made["height"])
	LapSpy_nature_meshes.lap("nature_meshes:237")
	var base: Array = near
	LapSpy_nature_meshes.lap("nature_meshes:238")
	var levels: Array = [mid, far]
	LapSpy_nature_meshes.lap("nature_meshes:239")
	var sizes: Array[float] = BUSH_PIXELS
	LapSpy_nature_meshes.lap("nature_meshes:240")
	if reduced:
		LapSpy_nature_meshes.lap("nature_meshes:241")
		base = mid
		LapSpy_nature_meshes.lap("nature_meshes:242")
		levels = [far]
		LapSpy_nature_meshes.lap("nature_meshes:243")
		sizes = BUSH_PIXELS_FROM_MIDDLE
	LapSpy_nature_meshes.lap("nature_meshes:244")
	var result: ArrayMesh = with_lod_arrays(base, levels, material, sizes, height)
	LapSpy_nature_meshes.lap("nature_meshes:245")
	var alone := ArrayMesh.new()
	LapSpy_nature_meshes.lap("nature_meshes:246")
	GpuReadback.add_surface(alone, Mesh.PRIMITIVE_TRIANGLES, far)
	LapSpy_nature_meshes.lap("nature_meshes:247")
	alone.surface_set_material(0, material)
	LapSpy_nature_meshes.lap("nature_meshes:248")
	result.set_meta(FAR, alone)
	LapSpy_nature_meshes.lap("nature_meshes:249")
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
	LapSpy_nature_meshes.lap("nature_meshes:261")
	return FieldFoliage.is_field_source(source)

static func light_levels(entry: Dictionary) -> bool:
	LapSpy_nature_meshes.lap("nature_meshes:264")
	return TypedRead.flag(entry, "light_levels")

static func starts_reduced(entry: Dictionary) -> bool:
	LapSpy_nature_meshes.lap("nature_meshes:267")
	return not light_levels(entry) and (TypedRead.flag(entry, "reduced") or TypedRead.flag(entry, "light"))

static func drawn_piece(piece: String, light: bool = GraphicsSettings.room_build()["trees"] == "light") -> String:
	LapSpy_nature_meshes.lap("nature_meshes:270")
	if not light:
		LapSpy_nature_meshes.lap("nature_meshes:271")
		return piece
	LapSpy_nature_meshes.lap("nature_meshes:272")
	var models := PropNames.model_set()
	LapSpy_nature_meshes.lap("nature_meshes:273")
	var full := TypedRead.text(TypedRead.dict(models, "replaced"), piece, piece)
	LapSpy_nature_meshes.lap("nature_meshes:274")
	var placed := TypedRead.text(TypedRead.dict(models, "light_of"), full, full)
	LapSpy_nature_meshes.lap("nature_meshes:275")
	var pairs := TypedRead.dict(models, "light_pairs")
	LapSpy_nature_meshes.lap("nature_meshes:276")
	return TypedRead.text(pairs, full, TypedRead.text(pairs, placed, piece))

static func light_from_own_levels(piece: String) -> bool:
	LapSpy_nature_meshes.lap("nature_meshes:279")
	var entry := entry_of(piece, false)
	LapSpy_nature_meshes.lap("nature_meshes:280")
	var levels := lod_paths_of(entry)
	LapSpy_nature_meshes.lap("nature_meshes:281")
	return not levels.is_empty() and GraphicsSettings.room_build()["trees"] == "light" \
		and not light_levels(entry) and drawn_piece(piece, true) == piece \
		and levels.all(func(path: String) -> bool: return ResourceLoader.exists(path))

static func _grown(piece: String) -> float:
	LapSpy_nature_meshes.lap("nature_meshes:286")
	return height_of(piece) / height_of(piece, false)

static func drawn_width_of(piece: String) -> float:
	LapSpy_nature_meshes.lap("nature_meshes:289")
	return width_of(piece, false) * _grown(piece) if light_from_own_levels(piece) else width_of(drawn_piece(piece))

static func drawn_depth_of(piece: String) -> float:
	LapSpy_nature_meshes.lap("nature_meshes:292")
	return depth_of(piece, false) * _grown(piece) if light_from_own_levels(piece) else depth_of(drawn_piece(piece))

static func drawn_radius_of(piece: String) -> float:
	LapSpy_nature_meshes.lap("nature_meshes:295")
	return drawn_width_of(piece) * 0.5

static func model_path(piece: String) -> String:
	LapSpy_nature_meshes.lap("nature_meshes:298")
	return path_of(piece, false) if light_from_own_levels(piece) else path_of(drawn_piece(piece))

static func making_entry(piece: String, reduced: bool = false) -> Dictionary:
	LapSpy_nature_meshes.lap("nature_meshes:301")
	if reduced:
		LapSpy_nature_meshes.lap("nature_meshes:302")
		var shorter: Dictionary = making_entry(piece).duplicate()
		LapSpy_nature_meshes.lap("nature_meshes:303")
		shorter.erase(TreeFoliage.PATH)
		LapSpy_nature_meshes.lap("nature_meshes:304")
		shorter["reduced"] = true
		LapSpy_nature_meshes.lap("nature_meshes:305")
		return shorter
	LapSpy_nature_meshes.lap("nature_meshes:306")
	if light_from_own_levels(piece):
		LapSpy_nature_meshes.lap("nature_meshes:307")
		var own: Dictionary = entry_of(piece, false).duplicate()
		LapSpy_nature_meshes.lap("nature_meshes:308")
		own["light"] = true
		LapSpy_nature_meshes.lap("nature_meshes:309")
		own[GROWN] = _grown(piece)
		LapSpy_nature_meshes.lap("nature_meshes:310")
		return own
	LapSpy_nature_meshes.lap("nature_meshes:311")
	var entry := entry_of(drawn_piece(piece))
	LapSpy_nature_meshes.lap("nature_meshes:312")
	if str(entry.get("path", "")).get_file() == "Light_Boulder.glb":
		LapSpy_nature_meshes.lap("nature_meshes:313")
		entry = entry.duplicate()
		LapSpy_nature_meshes.lap("nature_meshes:314")
		entry["source_form"] = path_of(piece, false).get_file()
		LapSpy_nature_meshes.lap("nature_meshes:315")
		entry["source_aspect"] = width_of(piece, false) / depth_of(piece, false)
	LapSpy_nature_meshes.lap("nature_meshes:316")
	if not _is_field_source(str(entry.get("path", "")).get_file()):
		LapSpy_nature_meshes.lap("nature_meshes:317")
		var selected := TreeFoliage.for_full(entry)
		LapSpy_nature_meshes.lap("nature_meshes:318")
		if not selected.has(TreeFoliage.PATH) or GraphicsSettings.room_build()["trees"] == "light":
			LapSpy_nature_meshes.lap("nature_meshes:319")
			return entry
		LapSpy_nature_meshes.lap("nature_meshes:320")
		return selected
	LapSpy_nature_meshes.lap("nature_meshes:321")
	entry = entry.duplicate()
	LapSpy_nature_meshes.lap("nature_meshes:322")
	entry["light"] = GraphicsSettings.live_barrier_detail() == "light"
	LapSpy_nature_meshes.lap("nature_meshes:323")
	entry[FieldFoliage.MATERIAL] = FieldFoliage.material_of(entry)
	LapSpy_nature_meshes.lap("nature_meshes:324")
	entry[FieldFoliage.SHARE] = FieldFoliage.bush_share(str(entry["path"]))
	LapSpy_nature_meshes.lap("nature_meshes:325")
	return entry

static func geometry_of_scene(scene: PackedScene) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:328")
	if scene == null or KitLoad.is_stand_in(scene):
		LapSpy_nature_meshes.lap("nature_meshes:329")
		return null
	LapSpy_nature_meshes.lap("nature_meshes:330")
	var node: Node3D = scene.instantiate()
	LapSpy_nature_meshes.lap("nature_meshes:331")
	var found: Mesh = merged_mesh(node)
	LapSpy_nature_meshes.lap("nature_meshes:332")
	node.free()
	LapSpy_nature_meshes.lap("nature_meshes:333")
	return found

static func geometry_of(path: String) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:336")
	if not ResourceLoader.exists(path):
		LapSpy_nature_meshes.lap("nature_meshes:337")
		return null
	LapSpy_nature_meshes.lap("nature_meshes:338")
	return geometry_of_scene(KitLoad.scene(path, &"kit.load"))

const LOD_ATTRIBUTES: Array[int] = [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2,
	Mesh.ARRAY_COLOR]

static func level_size(size: Vector3) -> float:
	LapSpy_nature_meshes.lap("nature_meshes:344")
	var side: float = maxf(size.x, size.z)
	LapSpy_nature_meshes.lap("nature_meshes:345")
	return side if size.y < side * FLAT_SHARE else size.y

static func level_measure(size: Vector3, entry: Dictionary) -> float:
	LapSpy_nature_meshes.lap("nature_meshes:348")
	return maxf(size.x, size.z) if TypedRead.flag(entry, BY_SIDE) else level_size(size)

static func lod_keys(measure: float, count: int, sizes: Array[float] = LEVEL_PIXELS) -> Array[float]:
	LapSpy_nature_meshes.lap("nature_meshes:351")
	var keys: Array[float] = []
	LapSpy_nature_meshes.lap("nature_meshes:352")
	var pixels: float = sizes[0]
	LapSpy_nature_meshes.lap("nature_meshes:353")
	for index: int in range(count):
		LapSpy_nature_meshes.lap("nature_meshes:354")
		pixels = sizes[index] if index < sizes.size() else pixels * 0.5
		LapSpy_nature_meshes.lap("nature_meshes:355")
		keys.append(measure * DrawReach.lod_pixels() / pixels)
	LapSpy_nature_meshes.lap("nature_meshes:356")
	return keys

static func _lod_arrays(source: Array) -> Array:
	LapSpy_nature_meshes.lap("nature_meshes:359")
	var whole: Array = source.duplicate(true)
	LapSpy_nature_meshes.lap("nature_meshes:360")
	if whole.size() < Mesh.ARRAY_MAX:
		LapSpy_nature_meshes.lap("nature_meshes:361")
		whole.resize(Mesh.ARRAY_MAX)
	LapSpy_nature_meshes.lap("nature_meshes:362")
	for kind: int in range(Mesh.ARRAY_MAX):
		LapSpy_nature_meshes.lap("nature_meshes:363")
		if not kind in LOD_ATTRIBUTES and kind != Mesh.ARRAY_INDEX:
			LapSpy_nature_meshes.lap("nature_meshes:364")
			whole[kind] = null
	LapSpy_nature_meshes.lap("nature_meshes:365")
	return whole

static func _degenerate_indices(vertices: int) -> PackedInt32Array:
	LapSpy_nature_meshes.lap("nature_meshes:368")
	if vertices <= 0:
		LapSpy_nature_meshes.lap("nature_meshes:369")
		return PackedInt32Array()
	LapSpy_nature_meshes.lap("nature_meshes:370")
	return PackedInt32Array([0, 0, 0])

static func with_lod_blocks(full_surfaces: Array, level_surfaces: Array, materials: Array, primitives: Array,
		keys: Array[float], names: Array) -> ArrayMesh:
	LapSpy_nature_meshes.lap("nature_meshes:374")
	var result := ArrayMesh.new()
	LapSpy_nature_meshes.lap("nature_meshes:375")
	for surface: int in range(full_surfaces.size()):
		LapSpy_nature_meshes.lap("nature_meshes:376")
		var whole: Array = _lod_arrays(full_surfaces[surface] as Array)
		LapSpy_nature_meshes.lap("nature_meshes:377")
		var first: int = (whole[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		LapSpy_nature_meshes.lap("nature_meshes:378")
		if whole[Mesh.ARRAY_INDEX] == null:
			LapSpy_nature_meshes.lap("nature_meshes:379")
			whole[Mesh.ARRAY_INDEX] = PackedInt32Array(range(first))
		LapSpy_nature_meshes.lap("nature_meshes:380")
		var lods: Dictionary = {}
		LapSpy_nature_meshes.lap("nature_meshes:381")
		for level_index: int in range(level_surfaces.size()):
			LapSpy_nature_meshes.lap("nature_meshes:382")
			var level: Array = level_surfaces[level_index] as Array
			LapSpy_nature_meshes.lap("nature_meshes:383")
			var part: Variant = level[surface] if surface < level.size() else null
			LapSpy_nature_meshes.lap("nature_meshes:384")
			var key: float = keys[level_index]
			LapSpy_nature_meshes.lap("nature_meshes:385")
			if part == null:
				LapSpy_nature_meshes.lap("nature_meshes:386")
				lods[key] = _degenerate_indices(first)
				LapSpy_nature_meshes.lap("nature_meshes:387")
				continue
			LapSpy_nature_meshes.lap("nature_meshes:388")
			var block: Array = _lod_arrays(part as Array)
			LapSpy_nature_meshes.lap("nature_meshes:389")
			var extra: int = (block[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			LapSpy_nature_meshes.lap("nature_meshes:390")
			if extra <= 0:
				LapSpy_nature_meshes.lap("nature_meshes:391")
				lods[key] = _degenerate_indices(first)
				LapSpy_nature_meshes.lap("nature_meshes:392")
				continue
			LapSpy_nature_meshes.lap("nature_meshes:393")
			var offset: int = (whole[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			LapSpy_nature_meshes.lap("nature_meshes:394")
			for kind: int in LOD_ATTRIBUTES:
				LapSpy_nature_meshes.lap("nature_meshes:395")
				if whole[kind] != null:
					LapSpy_nature_meshes.lap("nature_meshes:396")
					whole[kind] = whole[kind] + filled(block[kind], kind, extra)
			LapSpy_nature_meshes.lap("nature_meshes:397")
			var coarse := PackedInt32Array()
			LapSpy_nature_meshes.lap("nature_meshes:398")
			var theirs: PackedInt32Array = block[Mesh.ARRAY_INDEX] if block[Mesh.ARRAY_INDEX] != null \
				else PackedInt32Array(range(extra))
			LapSpy_nature_meshes.lap("nature_meshes:400")
			for index: int in theirs:
				LapSpy_nature_meshes.lap("nature_meshes:401")
				coarse.append(offset + index)
			LapSpy_nature_meshes.lap("nature_meshes:402")
			lods[key] = coarse
		LapSpy_nature_meshes.lap("nature_meshes:403")
		var primitive: Mesh.PrimitiveType = primitives[surface] as Mesh.PrimitiveType
		LapSpy_nature_meshes.lap("nature_meshes:404")
		GpuReadback.add_surface(result, primitive, whole, [], lods)
		LapSpy_nature_meshes.lap("nature_meshes:405")
		result.surface_set_material(surface, materials[surface] as Material)
		LapSpy_nature_meshes.lap("nature_meshes:406")
		var name: String = str(names[surface]) if surface < names.size() else ""
		LapSpy_nature_meshes.lap("nature_meshes:407")
		if not name.is_empty():
			LapSpy_nature_meshes.lap("nature_meshes:408")
			result.surface_set_name(surface, name)
	LapSpy_nature_meshes.lap("nature_meshes:409")
	return result

static func _material_name(material: Material) -> String:
	LapSpy_nature_meshes.lap("nature_meshes:412")
	return "" if material == null else material.resource_name

static func _surface_role(mesh: Mesh, surface: int) -> String:
	LapSpy_nature_meshes.lap("nature_meshes:415")
	var role: String = _material_name(mesh.surface_get_material(surface))
	LapSpy_nature_meshes.lap("nature_meshes:416")
	if role.is_empty():
		LapSpy_nature_meshes.lap("nature_meshes:417")
		return ""
	LapSpy_nature_meshes.lap("nature_meshes:418")
	var seen: int = 0
	LapSpy_nature_meshes.lap("nature_meshes:419")
	for earlier: int in range(surface):
		LapSpy_nature_meshes.lap("nature_meshes:420")
		if _material_name(mesh.surface_get_material(earlier)) == role:
			LapSpy_nature_meshes.lap("nature_meshes:421")
			seen += 1
	LapSpy_nature_meshes.lap("nature_meshes:422")
	return "%s#%d" % [role, seen]

static func _matched_surfaces(full: Mesh, level: Mesh) -> Array:
	LapSpy_nature_meshes.lap("nature_meshes:425")
	var matched: Array = []
	LapSpy_nature_meshes.lap("nature_meshes:426")
	if full == null or level == null:
		LapSpy_nature_meshes.lap("nature_meshes:427")
		return matched
	LapSpy_nature_meshes.lap("nature_meshes:428")
	var by_role: Dictionary[String, int] = {}
	LapSpy_nature_meshes.lap("nature_meshes:429")
	for level_surface: int in range(level.get_surface_count()):
		LapSpy_nature_meshes.lap("nature_meshes:430")
		var role: String = _surface_role(level, level_surface)
		LapSpy_nature_meshes.lap("nature_meshes:431")
		if not role.is_empty() and not by_role.has(role):
			LapSpy_nature_meshes.lap("nature_meshes:432")
			by_role[role] = level_surface
	LapSpy_nature_meshes.lap("nature_meshes:433")
	for full_surface: int in range(full.get_surface_count()):
		LapSpy_nature_meshes.lap("nature_meshes:434")
		var role: String = _surface_role(full, full_surface)
		LapSpy_nature_meshes.lap("nature_meshes:435")
		if not role.is_empty() and by_role.has(role):
			LapSpy_nature_meshes.lap("nature_meshes:436")
			matched.append(GpuReadback.arrays(level, by_role[role]))
		elif role.is_empty() and full_surface < level.get_surface_count():
			LapSpy_nature_meshes.lap("nature_meshes:438")
			matched.append(GpuReadback.arrays(level, full_surface))
		else:
			LapSpy_nature_meshes.lap("nature_meshes:440")
			matched.append(null)
	LapSpy_nature_meshes.lap("nature_meshes:441")
	return matched

static func with_lod_surfaces(full: Mesh, levels: Array[Mesh], keys: Array[float]) -> ArrayMesh:
	LapSpy_nature_meshes.lap("nature_meshes:444")
	var full_surfaces: Array = []
	LapSpy_nature_meshes.lap("nature_meshes:445")
	var materials: Array = []
	LapSpy_nature_meshes.lap("nature_meshes:446")
	var primitives: Array = []
	LapSpy_nature_meshes.lap("nature_meshes:447")
	var names: Array = []
	LapSpy_nature_meshes.lap("nature_meshes:448")
	for surface: int in range(full.get_surface_count()):
		LapSpy_nature_meshes.lap("nature_meshes:449")
		full_surfaces.append(GpuReadback.arrays(full, surface))
		LapSpy_nature_meshes.lap("nature_meshes:450")
		materials.append(full.surface_get_material(surface))
		LapSpy_nature_meshes.lap("nature_meshes:451")
		primitives.append(full.surface_get_primitive_type(surface))
		LapSpy_nature_meshes.lap("nature_meshes:452")
		names.append(full.surface_get_name(surface))
	LapSpy_nature_meshes.lap("nature_meshes:453")
	var level_surfaces: Array = []
	LapSpy_nature_meshes.lap("nature_meshes:454")
	for level: Mesh in levels:
		LapSpy_nature_meshes.lap("nature_meshes:455")
		level_surfaces.append(_matched_surfaces(full, level))
	LapSpy_nature_meshes.lap("nature_meshes:456")
	return with_lod_blocks(full_surfaces, level_surfaces, materials, primitives, keys, names)

static func with_lod(full: Mesh, levels: Array[Mesh], material: Material, sizes: Array[float] = BUSH_PIXELS) -> ArrayMesh:
	LapSpy_nature_meshes.lap("nature_meshes:459")
	var whole: Array = GpuReadback.arrays(full, 0)
	LapSpy_nature_meshes.lap("nature_meshes:460")
	var parts: Array = []
	LapSpy_nature_meshes.lap("nature_meshes:461")
	for level: Mesh in levels:
		LapSpy_nature_meshes.lap("nature_meshes:462")
		parts.append(GpuReadback.arrays(level, 0))
	LapSpy_nature_meshes.lap("nature_meshes:463")
	return with_lod_arrays(whole, parts, material, sizes, full.get_aabb().size.y)

static func with_lod_arrays(full: Array, levels: Array, material: Material, sizes: Array[float] = BUSH_PIXELS, height: float = 0.0) -> ArrayMesh:
	LapSpy_nature_meshes.lap("nature_meshes:466")
	var whole: Array = _lod_arrays(full)
	LapSpy_nature_meshes.lap("nature_meshes:467")
	var points: PackedVector3Array = whole[Mesh.ARRAY_VERTEX]
	LapSpy_nature_meshes.lap("nature_meshes:468")
	if height <= 0.0:
		LapSpy_nature_meshes.lap("nature_meshes:469")
		if not points.is_empty():
			LapSpy_nature_meshes.lap("nature_meshes:470")
			var box := AABB(points[0], Vector3.ZERO)
			LapSpy_nature_meshes.lap("nature_meshes:471")
			for point: Vector3 in points:
				LapSpy_nature_meshes.lap("nature_meshes:472")
				box = box.expand(point)
			LapSpy_nature_meshes.lap("nature_meshes:473")
			height = box.size.y
	LapSpy_nature_meshes.lap("nature_meshes:474")
	var keys: Array[float] = lod_keys(height, levels.size(), sizes)
	LapSpy_nature_meshes.lap("nature_meshes:475")
	var surface_levels: Array = []
	LapSpy_nature_meshes.lap("nature_meshes:476")
	for part: Variant in levels:
		LapSpy_nature_meshes.lap("nature_meshes:477")
		surface_levels.append([part])
	LapSpy_nature_meshes.lap("nature_meshes:478")
	return with_lod_blocks([whole], surface_levels, [material], [Mesh.PRIMITIVE_TRIANGLES], keys, [""])

static func filled(given: Variant, kind: int, count: int) -> Variant:
	LapSpy_nature_meshes.lap("nature_meshes:481")
	if given != null:
		LapSpy_nature_meshes.lap("nature_meshes:482")
		return given
	LapSpy_nature_meshes.lap("nature_meshes:483")
	match kind:
		Mesh.ARRAY_TANGENT:
			LapSpy_nature_meshes.lap("nature_meshes:485")
			var tangents := PackedFloat32Array()
			LapSpy_nature_meshes.lap("nature_meshes:486")
			for i: int in range(count):
				LapSpy_nature_meshes.lap("nature_meshes:487")
				tangents.append_array([1.0, 0.0, 0.0, 1.0])
			LapSpy_nature_meshes.lap("nature_meshes:488")
			return tangents
		Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2:
			LapSpy_nature_meshes.lap("nature_meshes:490")
			var uvs := PackedVector2Array()
			LapSpy_nature_meshes.lap("nature_meshes:491")
			uvs.resize(count)
			LapSpy_nature_meshes.lap("nature_meshes:492")
			return uvs
		Mesh.ARRAY_COLOR:
			LapSpy_nature_meshes.lap("nature_meshes:494")
			var colours := PackedColorArray()
			LapSpy_nature_meshes.lap("nature_meshes:495")
			colours.resize(count)
			LapSpy_nature_meshes.lap("nature_meshes:496")
			colours.fill(Color.WHITE)
			LapSpy_nature_meshes.lap("nature_meshes:497")
			return colours
	LapSpy_nature_meshes.lap("nature_meshes:498")
	var normals := PackedVector3Array()
	LapSpy_nature_meshes.lap("nature_meshes:499")
	normals.resize(count)
	LapSpy_nature_meshes.lap("nature_meshes:500")
	normals.fill(Vector3.UP)
	LapSpy_nature_meshes.lap("nature_meshes:501")
	return normals

static func adopt(meshes: Dictionary, crowns: Dictionary, clumps: Dictionary) -> int:
	LapSpy_nature_meshes.lap("nature_meshes:504")
	var taken: int = 0
	LapSpy_nature_meshes.lap("nature_meshes:505")
	for piece: String in meshes:
		LapSpy_nature_meshes.lap("nature_meshes:506")
		taken += 1 if ModelMeshes.adopt(MESH_KEY + piece, meshes[piece]) else 0
	LapSpy_nature_meshes.lap("nature_meshes:507")
	for piece: String in crowns:
		LapSpy_nature_meshes.lap("nature_meshes:508")
		taken += 1 if ModelMeshes.adopt(CROWN_KEY + piece, crowns[piece]) else 0
	LapSpy_nature_meshes.lap("nature_meshes:509")
	for name: String in clumps:
		LapSpy_nature_meshes.lap("nature_meshes:510")
		taken += 1 if ModelMeshes.adopt(CLUMP_KEY + name, clumps[name]) else 0
	LapSpy_nature_meshes.lap("nature_meshes:511")
	return taken

static func crown_cached(piece: String) -> bool:
	LapSpy_nature_meshes.lap("nature_meshes:514")
	return ModelMeshes.has(CROWN_KEY + piece)

static func clump_cached(name: String) -> bool:
	LapSpy_nature_meshes.lap("nature_meshes:517")
	return ModelMeshes.has(CLUMP_KEY + name)

static func barrier_piece(piece: String) -> bool:
	LapSpy_nature_meshes.lap("nature_meshes:520")
	return piece in barrier_pieces()

static func barrier_pieces() -> Array[String]:
	LapSpy_nature_meshes.lap("nature_meshes:523")
	var found: Array[String] = []
	LapSpy_nature_meshes.lap("nature_meshes:524")
	var pools: Array = [BANK_ROCKS, HEDGE_PLANTS, HEDGE_CROWNS, [ModelSet.LEAF_CROWN] if has(ModelSet.LEAF_CROWN) else [], FOOT_STONES]
	LapSpy_nature_meshes.lap("nature_meshes:525")
	for accent: String in RoomBorders.ACCENTS:
		LapSpy_nature_meshes.lap("nature_meshes:526")
		pools.append((RoomBorders.ACCENTS[accent] as Dictionary)["pieces"])
	LapSpy_nature_meshes.lap("nature_meshes:527")
	for name: String in HEDGE_MASSES:
		LapSpy_nature_meshes.lap("nature_meshes:528")
		pools.append((HEDGE_MASSES[name] as Array).map(func(part: Array) -> String: return part[0]))
	LapSpy_nature_meshes.lap("nature_meshes:529")
	for pool: Array in pools:
		LapSpy_nature_meshes.lap("nature_meshes:530")
		for piece: Variant in pool:
			LapSpy_nature_meshes.lap("nature_meshes:531")
			if not str(piece) in found:
				LapSpy_nature_meshes.lap("nature_meshes:532")
				found.append(str(piece))
	LapSpy_nature_meshes.lap("nature_meshes:533")
	return found

static func all_pieces() -> Array[String]:
	LapSpy_nature_meshes.lap("nature_meshes:536")
	var found: Array[String] = []
	LapSpy_nature_meshes.lap("nature_meshes:537")
	var seen: Dictionary[String, bool] = {}
	LapSpy_nature_meshes.lap("nature_meshes:538")
	for piece: String in barrier_pieces():
		LapSpy_nature_meshes.lap("nature_meshes:539")
		if not seen.has(piece):
			LapSpy_nature_meshes.lap("nature_meshes:540")
			seen[piece] = true
			LapSpy_nature_meshes.lap("nature_meshes:541")
			found.append(piece)
	LapSpy_nature_meshes.lap("nature_meshes:542")
	for piece: Variant in PIECES.keys():
		LapSpy_nature_meshes.lap("nature_meshes:543")
		var name: String = str(piece)
		LapSpy_nature_meshes.lap("nature_meshes:544")
		if not seen.has(name):
			LapSpy_nature_meshes.lap("nature_meshes:545")
			seen[name] = true
			LapSpy_nature_meshes.lap("nature_meshes:546")
			found.append(name)
	LapSpy_nature_meshes.lap("nature_meshes:547")
	for piece: Variant in ImportedPieces.names():
		LapSpy_nature_meshes.lap("nature_meshes:548")
		var name: String = str(piece)
		LapSpy_nature_meshes.lap("nature_meshes:549")
		if not seen.has(name):
			LapSpy_nature_meshes.lap("nature_meshes:550")
			seen[name] = true
			LapSpy_nature_meshes.lap("nature_meshes:551")
			found.append(name)
	LapSpy_nature_meshes.lap("nature_meshes:552")
	return found

static func centring_shift(whole: Mesh) -> Vector3:
	LapSpy_nature_meshes.lap("nature_meshes:555")
	var bounds: AABB = whole.get_aabb()
	LapSpy_nature_meshes.lap("nature_meshes:556")
	return Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z)

static func centred_by(whole: Mesh, shift: Vector3, grown: float = 1.0) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:559")
	var result := ArrayMesh.new()
	LapSpy_nature_meshes.lap("nature_meshes:560")
	for surface: int in range(whole.get_surface_count()):
		LapSpy_nature_meshes.lap("nature_meshes:561")
		var arrays: Array = GpuReadback.arrays(whole, surface)
		LapSpy_nature_meshes.lap("nature_meshes:562")
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_nature_meshes.lap("nature_meshes:563")
		for i: int in range(vertices.size()):
			LapSpy_nature_meshes.lap("nature_meshes:564")
			vertices[i] = (vertices[i] + shift) * grown
		LapSpy_nature_meshes.lap("nature_meshes:565")
		arrays[Mesh.ARRAY_VERTEX] = vertices
		LapSpy_nature_meshes.lap("nature_meshes:566")
		GpuReadback.add_surface(result, whole.surface_get_primitive_type(surface), arrays)
		LapSpy_nature_meshes.lap("nature_meshes:567")
		result.surface_set_material(surface, whole.surface_get_material(surface))
	LapSpy_nature_meshes.lap("nature_meshes:568")
	return result

static func centred(whole: Mesh) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:571")
	return centred_by(whole, centring_shift(whole))

static func as_rock(whole: Mesh, entry: Dictionary) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:574")
	var pack: String = TypedRead.text(entry, "pack")
	LapSpy_nature_meshes.lap("nature_meshes:575")
	var tone: float = TypedRead.num(entry, "tone", 1.0)
	LapSpy_nature_meshes.lap("nature_meshes:576")
	var copy: Mesh = GpuReadback.copy(whole)
	LapSpy_nature_meshes.lap("nature_meshes:577")
	for surface: int in range(copy.get_surface_count()):
		LapSpy_nature_meshes.lap("nature_meshes:578")
		var source := whole.surface_get_material(surface) as StandardMaterial3D
		LapSpy_nature_meshes.lap("nature_meshes:579")
		if pack == "emaceart":
			LapSpy_nature_meshes.lap("nature_meshes:580")
			source = TownKit.source_material()
		LapSpy_nature_meshes.lap("nature_meshes:581")
		if source == null or (source.albedo_texture == null and not TypedRead.flag(entry, "rock_grain")):
			LapSpy_nature_meshes.lap("nature_meshes:582")
			continue
		LapSpy_nature_meshes.lap("nature_meshes:583")
		var rock := source.duplicate() as StandardMaterial3D
		LapSpy_nature_meshes.lap("nature_meshes:584")
		rock.set_meta("detail", Palette.DETAIL_ROCK)
		LapSpy_nature_meshes.lap("nature_meshes:585")
		rock.albedo_color = Color(rock.albedo_color * tone, rock.albedo_color.a)
		LapSpy_nature_meshes.lap("nature_meshes:586")
		copy.surface_set_material(surface, rock)
	LapSpy_nature_meshes.lap("nature_meshes:587")
	return copy

const TRUNK_BAND: float = 0.25
const TRUNKS: StringName = &"trunk_bands"

static func full_points(arrays: Array) -> PackedVector3Array:
	LapSpy_nature_meshes.lap("nature_meshes:593")
	if arrays.size() <= Mesh.ARRAY_VERTEX or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
		LapSpy_nature_meshes.lap("nature_meshes:594")
		return PackedVector3Array()
	LapSpy_nature_meshes.lap("nature_meshes:595")
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_nature_meshes.lap("nature_meshes:596")
	if arrays.size() <= Mesh.ARRAY_INDEX or not arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		LapSpy_nature_meshes.lap("nature_meshes:597")
		return points
	LapSpy_nature_meshes.lap("nature_meshes:598")
	var last: int = -1
	LapSpy_nature_meshes.lap("nature_meshes:599")
	for index: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
		LapSpy_nature_meshes.lap("nature_meshes:600")
		last = maxi(last, index)
	LapSpy_nature_meshes.lap("nature_meshes:601")
	return points.slice(0, last + 1) if last >= 0 else points

static func trunk_at(piece: String, height: float) -> Vector2:
	LapSpy_nature_meshes.lap("nature_meshes:604")
	var model: Mesh = mesh(piece)
	LapSpy_nature_meshes.lap("nature_meshes:605")
	if model == null:
		LapSpy_nature_meshes.lap("nature_meshes:606")
		return Vector2.INF
	LapSpy_nature_meshes.lap("nature_meshes:607")
	var band: int = maxi(0, int((height - model.get_aabb().position.y) / TRUNK_BAND))
	LapSpy_nature_meshes.lap("nature_meshes:608")
	var kept: Dictionary = model.get_meta(TRUNKS, {})
	LapSpy_nature_meshes.lap("nature_meshes:609")
	if kept.has(band):
		LapSpy_nature_meshes.lap("nature_meshes:610")
		return kept[band]
	LapSpy_nature_meshes.lap("nature_meshes:611")
	var found := Vector2.INF
	LapSpy_nature_meshes.lap("nature_meshes:612")
	if model.get_surface_count() > 0:
		LapSpy_nature_meshes.lap("nature_meshes:613")
		var points := PackedVector3Array()
		LapSpy_nature_meshes.lap("nature_meshes:614")
		for surface: int in range(model.get_surface_count()):
			LapSpy_nature_meshes.lap("nature_meshes:615")
			var arrays: Array = GpuReadback.arrays(model, surface)
			LapSpy_nature_meshes.lap("nature_meshes:616")
			points.append_array(full_points(arrays))
		LapSpy_nature_meshes.lap("nature_meshes:617")
		var box: AABB = model.get_aabb()
		LapSpy_nature_meshes.lap("nature_meshes:618")
		var reach: float = maxf(box.size.x, box.size.z) * 0.12
		LapSpy_nature_meshes.lap("nature_meshes:619")
		var middle := Vector2.INF
		LapSpy_nature_meshes.lap("nature_meshes:620")
		for step: int in range(band + 1):
			LapSpy_nature_meshes.lap("nature_meshes:621")
			var low: float = box.position.y + step * TRUNK_BAND
			LapSpy_nature_meshes.lap("nature_meshes:622")
			var sum := Vector2.ZERO
			LapSpy_nature_meshes.lap("nature_meshes:623")
			var count: int = 0
			LapSpy_nature_meshes.lap("nature_meshes:624")
			for point: Vector3 in points:
				LapSpy_nature_meshes.lap("nature_meshes:625")
				if point.y < low or point.y >= low + TRUNK_BAND:
					LapSpy_nature_meshes.lap("nature_meshes:626")
					continue
				LapSpy_nature_meshes.lap("nature_meshes:627")
				var flat := Vector2(point.x, point.z)
				LapSpy_nature_meshes.lap("nature_meshes:628")
				if middle != Vector2.INF and flat.distance_to(middle) > reach:
					LapSpy_nature_meshes.lap("nature_meshes:629")
					continue
				LapSpy_nature_meshes.lap("nature_meshes:630")
				sum += flat
				LapSpy_nature_meshes.lap("nature_meshes:631")
				count += 1
			LapSpy_nature_meshes.lap("nature_meshes:632")
			if count > 0:
				LapSpy_nature_meshes.lap("nature_meshes:633")
				middle = sum / float(count)
		LapSpy_nature_meshes.lap("nature_meshes:634")
		found = middle
	LapSpy_nature_meshes.lap("nature_meshes:635")
	kept[band] = found
	LapSpy_nature_meshes.lap("nature_meshes:636")
	model.set_meta(TRUNKS, kept)
	LapSpy_nature_meshes.lap("nature_meshes:637")
	return found

static func crown(piece: String) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:640")
	return ModelMeshes.of(CROWN_KEY + piece, _make_crown.bind(piece))

static func _make_crown(piece: String) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:643")
	var whole: Mesh = mesh(ModelSet.crown_source(piece))
	LapSpy_nature_meshes.lap("nature_meshes:644")
	if whole == null:
		LapSpy_nature_meshes.lap("nature_meshes:645")
		return null
	LapSpy_nature_meshes.lap("nature_meshes:646")
	FrameBudget.begin(&"kit.mesh.barrier")
	LapSpy_nature_meshes.lap("nature_meshes:647")
	var leaves: Mesh = NatureMeshes.crown_of_model(whole, piece)
	LapSpy_nature_meshes.lap("nature_meshes:648")
	FrameBudget.end(&"kit.mesh.barrier")
	LapSpy_nature_meshes.lap("nature_meshes:649")
	return leaves

static func crown_of(whole: Mesh) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:652")
	for surface: int in range(whole.get_surface_count()):
		LapSpy_nature_meshes.lap("nature_meshes:653")
		var material := whole.surface_get_material(surface) as StandardMaterial3D
		LapSpy_nature_meshes.lap("nature_meshes:654")
		if material == null or not material.resource_name.begins_with("leafs"):
			LapSpy_nature_meshes.lap("nature_meshes:655")
			continue
		LapSpy_nature_meshes.lap("nature_meshes:656")
		var arrays: Array = GpuReadback.arrays(whole, surface)
		LapSpy_nature_meshes.lap("nature_meshes:657")
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_nature_meshes.lap("nature_meshes:658")
		var bounds := AABB(vertices[0], Vector3.ZERO)
		LapSpy_nature_meshes.lap("nature_meshes:659")
		for vertex: Vector3 in vertices:
			LapSpy_nature_meshes.lap("nature_meshes:660")
			bounds = bounds.expand(vertex)
		LapSpy_nature_meshes.lap("nature_meshes:661")
		var shift := Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z)
		LapSpy_nature_meshes.lap("nature_meshes:662")
		for i: int in range(vertices.size()):
			LapSpy_nature_meshes.lap("nature_meshes:663")
			vertices[i] += shift
		LapSpy_nature_meshes.lap("nature_meshes:664")
		arrays[Mesh.ARRAY_VERTEX] = vertices
		LapSpy_nature_meshes.lap("nature_meshes:665")
		var leaves := ArrayMesh.new()
		LapSpy_nature_meshes.lap("nature_meshes:666")
		GpuReadback.add_surface(leaves, whole.surface_get_primitive_type(surface), arrays)
		LapSpy_nature_meshes.lap("nature_meshes:667")
		leaves.surface_set_material(0, material)
		LapSpy_nature_meshes.lap("nature_meshes:668")
		return leaves
	LapSpy_nature_meshes.lap("nature_meshes:669")
	return null

static func clump(name: String) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:672")
	return ModelMeshes.of(CLUMP_KEY + name, _make_clump.bind(name))

static func _make_clump(name: String) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:675")
	var parts: Array = HEDGE_MASSES.get(name, [])
	LapSpy_nature_meshes.lap("nature_meshes:676")
	if parts.is_empty():
		LapSpy_nature_meshes.lap("nature_meshes:677")
		return null
	LapSpy_nature_meshes.lap("nature_meshes:678")
	var leaves: Dictionary = {}
	LapSpy_nature_meshes.lap("nature_meshes:679")
	for part: Array in parts:
		LapSpy_nature_meshes.lap("nature_meshes:680")
		var piece: String = part[0]
		LapSpy_nature_meshes.lap("nature_meshes:681")
		leaves[piece] = crown(piece) if piece in HEDGE_CROWNS else mesh(piece)
	LapSpy_nature_meshes.lap("nature_meshes:682")
	FrameBudget.begin(&"kit.mesh.barrier")
	LapSpy_nature_meshes.lap("nature_meshes:683")
	var result: Mesh = clump_of(name, leaves)
	LapSpy_nature_meshes.lap("nature_meshes:684")
	FrameBudget.end(&"kit.mesh.barrier")
	LapSpy_nature_meshes.lap("nature_meshes:685")
	return result

const WOODLAND: Array[String] = ["wood_fir", "wood_mixed", "wood_dark"]

static func woodland_entry(light: bool = GraphicsSettings.room_build()["trees"] == "light", reduced: bool = GraphicsSettings.live_barrier_detail() == "light") -> Dictionary:
	LapSpy_nature_meshes.lap("nature_meshes:690")
	if light:
		LapSpy_nature_meshes.lap("nature_meshes:691")
		return {}
	LapSpy_nature_meshes.lap("nature_meshes:692")
	var entry: Dictionary = entry_of("urgent_forest_edge_thicket_dark", false).duplicate()
	LapSpy_nature_meshes.lap("nature_meshes:693")
	var material: StandardMaterial3D = FieldFoliage.material_of(entry)
	LapSpy_nature_meshes.lap("nature_meshes:694")
	if not material.has_meta(Palette.BUSH_CARDS):
		LapSpy_nature_meshes.lap("nature_meshes:695")
		return {}
	LapSpy_nature_meshes.lap("nature_meshes:696")
	entry[FieldFoliage.MATERIAL] = material
	LapSpy_nature_meshes.lap("nature_meshes:697")
	entry[FieldFoliage.SHARE] = FieldFoliage.bush_share()
	LapSpy_nature_meshes.lap("nature_meshes:698")
	entry["reduced"] = reduced
	LapSpy_nature_meshes.lap("nature_meshes:699")
	return entry

static func _part_transform(part: Array) -> Transform3D:
	LapSpy_nature_meshes.lap("nature_meshes:702")
	return Transform3D(Basis.from_euler(part[3]) * Basis.from_scale(part[2]), part[1])

static func _woodland_frame(parts: Array, leaves_of: Dictionary) -> AABB:
	LapSpy_nature_meshes.lap("nature_meshes:705")
	var bounds := AABB()
	LapSpy_nature_meshes.lap("nature_meshes:706")
	var started := false
	LapSpy_nature_meshes.lap("nature_meshes:707")
	for part: Array in parts:
		LapSpy_nature_meshes.lap("nature_meshes:708")
		var leaves: Mesh = leaves_of[part[0]]
		LapSpy_nature_meshes.lap("nature_meshes:709")
		var arrays: Array = GpuReadback.arrays(leaves, 0)
		LapSpy_nature_meshes.lap("nature_meshes:710")
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		LapSpy_nature_meshes.lap("nature_meshes:711")
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		LapSpy_nature_meshes.lap("nature_meshes:712")
		var place: Transform3D = _part_transform(part)
		LapSpy_nature_meshes.lap("nature_meshes:713")
		for index: int in order:
			LapSpy_nature_meshes.lap("nature_meshes:714")
			var point := place * points[index]
			LapSpy_nature_meshes.lap("nature_meshes:715")
			bounds = bounds.expand(point) if started else AABB(point, Vector3.ZERO)
			LapSpy_nature_meshes.lap("nature_meshes:716")
			started = true
	LapSpy_nature_meshes.lap("nature_meshes:717")
	return AABB(Vector3(-bounds.size.x * 0.5, 0.0, -bounds.size.z * 0.5), bounds.size)

static func _woodland_shape(name: String, frame: AABB, data: Array) -> void:
	LapSpy_nature_meshes.lap("nature_meshes:720")
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	LapSpy_nature_meshes.lap("nature_meshes:721")
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
	LapSpy_nature_meshes.lap("nature_meshes:722")
	var colours: PackedColorArray = data[Mesh.ARRAY_COLOR]
	LapSpy_nature_meshes.lap("nature_meshes:723")
	var shade := 0.84 if name == "wood_dark" else (0.93 if name == "wood_fir" else 1.0)
	LapSpy_nature_meshes.lap("nature_meshes:724")
	var peak := 0.0
	LapSpy_nature_meshes.lap("nature_meshes:725")
	for i: int in points.size():
		LapSpy_nature_meshes.lap("nature_meshes:726")
		var p := points[i]
		LapSpy_nature_meshes.lap("nature_meshes:727")
		var x := 2.0 * p.x / frame.size.x
		LapSpy_nature_meshes.lap("nature_meshes:728")
		var z := 2.0 * p.z / frame.size.z
		LapSpy_nature_meshes.lap("nature_meshes:729")
		var height: float
		LapSpy_nature_meshes.lap("nature_meshes:730")
		var slope: Vector2
		LapSpy_nature_meshes.lap("nature_meshes:731")
		match name:
			"wood_fir":
				LapSpy_nature_meshes.lap("nature_meshes:733")
				height = 1.0 - 0.29 * (x * x + z * z)
				LapSpy_nature_meshes.lap("nature_meshes:734")
				slope = Vector2(-0.58 * x, -0.58 * z)
			"wood_mixed":
				LapSpy_nature_meshes.lap("nature_meshes:736")
				var lobes := 2.0 * x * x - 0.68
				LapSpy_nature_meshes.lap("nature_meshes:737")
				height = 1.0 - 0.19 * lobes * lobes - 0.055 * x - 0.05 * z * z
				LapSpy_nature_meshes.lap("nature_meshes:738")
				slope = Vector2(-1.52 * lobes * x - 0.055, -0.10 * z)
			"wood_thorn":
				LapSpy_nature_meshes.lap("nature_meshes:740")
				height = 0.91 + 0.085 * sin(9.0 * x + 1.5 * z) - 0.075 * z * z
				LapSpy_nature_meshes.lap("nature_meshes:741")
				slope = Vector2(0.765 * cos(9.0 * x + 1.5 * z), 0.1275 * cos(9.0 * x + 1.5 * z) - 0.15 * z)
			_:
				LapSpy_nature_meshes.lap("nature_meshes:743")
				height = 1.0 + 0.045 * x - 0.065 * (x * x + z * z)
				LapSpy_nature_meshes.lap("nature_meshes:744")
				slope = Vector2(0.045 - 0.13 * x, -0.13 * z)
		LapSpy_nature_meshes.lap("nature_meshes:745")
		var n := normals[i]
		LapSpy_nature_meshes.lap("nature_meshes:746")
		n.y /= height
		LapSpy_nature_meshes.lap("nature_meshes:747")
		n.x -= n.y * p.y * slope.x * 2.0 / frame.size.x
		LapSpy_nature_meshes.lap("nature_meshes:748")
		n.z -= n.y * p.y * slope.y * 2.0 / frame.size.z
		LapSpy_nature_meshes.lap("nature_meshes:749")
		normals[i] = n
		LapSpy_nature_meshes.lap("nature_meshes:750")
		p.y *= height
		LapSpy_nature_meshes.lap("nature_meshes:751")
		points[i] = p
		LapSpy_nature_meshes.lap("nature_meshes:752")
		peak = maxf(peak, p.y)
		LapSpy_nature_meshes.lap("nature_meshes:753")
		colours[i] *= Color(shade, shade, shade)
	LapSpy_nature_meshes.lap("nature_meshes:754")
	var scale := frame.size.y / peak
	LapSpy_nature_meshes.lap("nature_meshes:755")
	for i: int in points.size():
		LapSpy_nature_meshes.lap("nature_meshes:756")
		points[i] *= Vector3(1.0, scale, 1.0)
		LapSpy_nature_meshes.lap("nature_meshes:757")
		normals[i] = (normals[i] * Vector3(1.0, 1.0 / scale, 1.0)).normalized()
	LapSpy_nature_meshes.lap("nature_meshes:758")
	data[Mesh.ARRAY_VERTEX] = points
	LapSpy_nature_meshes.lap("nature_meshes:759")
	data[Mesh.ARRAY_NORMAL] = normals
	LapSpy_nature_meshes.lap("nature_meshes:760")
	data[Mesh.ARRAY_COLOR] = colours

static func _woodland(name: String, frame: AABB, entry: Dictionary) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:763")
	var made: Dictionary = FieldFoliage.levels_in(FieldFoliage.DARK_THICKET_FILE, frame, entry, name)
	LapSpy_nature_meshes.lap("nature_meshes:764")
	if made.is_empty():
		LapSpy_nature_meshes.lap("nature_meshes:765")
		return null
	LapSpy_nature_meshes.lap("nature_meshes:766")
	var near: Array = made["near"]
	LapSpy_nature_meshes.lap("nature_meshes:767")
	var middle: Array = made["mid"]
	LapSpy_nature_meshes.lap("nature_meshes:768")
	var far: Array = made["far"]
	LapSpy_nature_meshes.lap("nature_meshes:769")
	var material: Material = made["material"]
	LapSpy_nature_meshes.lap("nature_meshes:770")
	_woodland_shape(name, frame, middle)
	LapSpy_nature_meshes.lap("nature_meshes:771")
	_woodland_shape(name, frame, far)
	LapSpy_nature_meshes.lap("nature_meshes:772")
	if not near.is_empty():
		LapSpy_nature_meshes.lap("nature_meshes:773")
		_woodland_shape(name, frame, near)
	LapSpy_nature_meshes.lap("nature_meshes:774")
	if entry.has("wood_profile"):
		LapSpy_nature_meshes.lap("nature_meshes:775")
		return _field_levels(made, near.is_empty())
	LapSpy_nature_meshes.lap("nature_meshes:776")
	if near.is_empty():
		LapSpy_nature_meshes.lap("nature_meshes:777")
		return with_lod_arrays(middle, [far], material, BUSH_PIXELS_FROM_MIDDLE, level_size(frame.size))
	LapSpy_nature_meshes.lap("nature_meshes:778")
	return with_lod_arrays(near, [middle, far], material, BUSH_PIXELS, level_size(frame.size))

static func clump_of(name: String, leaves_of: Dictionary) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:781")
	return prepared_clump(name, leaves_of, woodland_entry() if name in WOODLAND else {})

static func prepared_clump(name: String, leaves_of: Dictionary, woods: Dictionary) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:784")
	var parts: Array = HEDGE_MASSES.get(name, [])
	LapSpy_nature_meshes.lap("nature_meshes:785")
	if parts.is_empty():
		LapSpy_nature_meshes.lap("nature_meshes:786")
		return null
	LapSpy_nature_meshes.lap("nature_meshes:787")
	var base: StandardMaterial3D = null
	LapSpy_nature_meshes.lap("nature_meshes:788")
	var far: bool = true
	LapSpy_nature_meshes.lap("nature_meshes:789")
	for part: Array in parts:
		LapSpy_nature_meshes.lap("nature_meshes:790")
		var leaves: Mesh = leaves_of.get(part[0])
		LapSpy_nature_meshes.lap("nature_meshes:791")
		if leaves == null:
			LapSpy_nature_meshes.lap("nature_meshes:792")
			return null
		LapSpy_nature_meshes.lap("nature_meshes:793")
		var own := leaves.surface_get_material(0) as StandardMaterial3D
		LapSpy_nature_meshes.lap("nature_meshes:794")
		if base == null or tone_light(own) > tone_light(base):
			LapSpy_nature_meshes.lap("nature_meshes:795")
			base = own
		LapSpy_nature_meshes.lap("nature_meshes:796")
		far = far and leaves.has_meta(FAR)
	LapSpy_nature_meshes.lap("nature_meshes:797")
	if name in WOODLAND and not woods.is_empty():
		LapSpy_nature_meshes.lap("nature_meshes:798")
		var mass := _woodland(name, _woodland_frame(parts, leaves_of), woods)
		LapSpy_nature_meshes.lap("nature_meshes:799")
		if mass != null:
			LapSpy_nature_meshes.lap("nature_meshes:800")
			return mass
	LapSpy_nature_meshes.lap("nature_meshes:801")
	var textured: bool = base != null and base.albedo_texture != null
	LapSpy_nature_meshes.lap("nature_meshes:802")
	var built: Dictionary = {"vertices": PackedVector3Array(), "normals": PackedVector3Array(), "tangents": PackedFloat32Array(),
		"uvs": PackedVector2Array(), "colours": PackedColorArray()}
	LapSpy_nature_meshes.lap("nature_meshes:804")
	var near: PackedInt32Array = PackedInt32Array()
	LapSpy_nature_meshes.lap("nature_meshes:805")
	for part: Array in parts:
		LapSpy_nature_meshes.lap("nature_meshes:806")
		near.append_array(add_part(built, leaves_of.get(part[0]), part, base, textured))
	LapSpy_nature_meshes.lap("nature_meshes:807")
	var coarse_from: int = (built["vertices"] as PackedVector3Array).size()
	LapSpy_nature_meshes.lap("nature_meshes:808")
	var coarse := PackedInt32Array()
	LapSpy_nature_meshes.lap("nature_meshes:809")
	if far:
		LapSpy_nature_meshes.lap("nature_meshes:810")
		for part: Array in parts:
			LapSpy_nature_meshes.lap("nature_meshes:811")
			coarse.append_array(add_part(built, (leaves_of.get(part[0]) as Mesh).get_meta(FAR), part, base, textured))
	LapSpy_nature_meshes.lap("nature_meshes:812")
	var vertices: PackedVector3Array = built["vertices"]
	LapSpy_nature_meshes.lap("nature_meshes:813")
	var bounds := AABB(vertices[0], Vector3.ZERO)
	LapSpy_nature_meshes.lap("nature_meshes:814")
	for index: int in near:
		LapSpy_nature_meshes.lap("nature_meshes:815")
		bounds = bounds.expand(vertices[index])
	LapSpy_nature_meshes.lap("nature_meshes:816")
	var shift := Vector3(-bounds.get_center().x, -bounds.position.y, -bounds.get_center().z)
	LapSpy_nature_meshes.lap("nature_meshes:817")
	for i: int in range(vertices.size()):
		LapSpy_nature_meshes.lap("nature_meshes:818")
		vertices[i] += shift
	LapSpy_nature_meshes.lap("nature_meshes:819")
	if far and not coarse.is_empty() and vertices.size() > coarse_from:
		LapSpy_nature_meshes.lap("nature_meshes:820")
		var coarse_bounds: AABB = AABB(vertices[coarse_from], Vector3.ZERO)
		LapSpy_nature_meshes.lap("nature_meshes:821")
		for i: int in range(coarse_from + 1, vertices.size()):
			LapSpy_nature_meshes.lap("nature_meshes:822")
			coarse_bounds = coarse_bounds.expand(vertices[i])
		LapSpy_nature_meshes.lap("nature_meshes:823")
		var near_min: Vector3 = bounds.position + shift
		LapSpy_nature_meshes.lap("nature_meshes:824")
		var near_size: Vector3 = bounds.size
		LapSpy_nature_meshes.lap("nature_meshes:825")
		var coarse_size: Vector3 = coarse_bounds.size
		LapSpy_nature_meshes.lap("nature_meshes:826")
		var scale: Vector3 = Vector3(
			near_size.x / maxf(coarse_size.x, 0.000001) if coarse_size.x > 0.0 else 0.0,
			near_size.y / maxf(coarse_size.y, 0.000001) if coarse_size.y > 0.0 else 0.0,
			near_size.z / maxf(coarse_size.z, 0.000001) if coarse_size.z > 0.0 else 0.0)
		LapSpy_nature_meshes.lap("nature_meshes:830")
		for i: int in range(coarse_from, vertices.size()):
			LapSpy_nature_meshes.lap("nature_meshes:831")
			vertices[i] = near_min + (vertices[i] - coarse_bounds.position) * scale
	LapSpy_nature_meshes.lap("nature_meshes:832")
	var arrays: Array = []
	LapSpy_nature_meshes.lap("nature_meshes:833")
	arrays.resize(Mesh.ARRAY_MAX)
	LapSpy_nature_meshes.lap("nature_meshes:834")
	arrays[Mesh.ARRAY_VERTEX] = vertices
	LapSpy_nature_meshes.lap("nature_meshes:835")
	arrays[Mesh.ARRAY_NORMAL] = built["normals"]
	LapSpy_nature_meshes.lap("nature_meshes:836")
	arrays[Mesh.ARRAY_COLOR] = built["colours"]
	LapSpy_nature_meshes.lap("nature_meshes:837")
	arrays[Mesh.ARRAY_INDEX] = near
	LapSpy_nature_meshes.lap("nature_meshes:838")
	if textured:
		LapSpy_nature_meshes.lap("nature_meshes:839")
		arrays[Mesh.ARRAY_TEX_UV] = built["uvs"]
		LapSpy_nature_meshes.lap("nature_meshes:840")
		arrays[Mesh.ARRAY_TANGENT] = built["tangents"]
	LapSpy_nature_meshes.lap("nature_meshes:841")
	var result := ArrayMesh.new()
	LapSpy_nature_meshes.lap("nature_meshes:842")
	GpuReadback.add_surface(result, Mesh.PRIMITIVE_TRIANGLES, arrays, [], {lod_keys(bounds.size.y, 1, BUSH_PIXELS_FROM_MIDDLE)[0]: coarse} if far else {})
	LapSpy_nature_meshes.lap("nature_meshes:843")
	result.surface_set_material(0, base)
	LapSpy_nature_meshes.lap("nature_meshes:844")
	return result

static func add_part(built: Dictionary, leaves: Mesh, part: Array, base: StandardMaterial3D, textured: bool) -> PackedInt32Array:
	LapSpy_nature_meshes.lap("nature_meshes:847")
	var arrays: Array = GpuReadback.arrays(leaves, 0)
	LapSpy_nature_meshes.lap("nature_meshes:848")
	var place := _part_transform(part)
	LapSpy_nature_meshes.lap("nature_meshes:849")
	var turn: Basis = place.basis.inverse().transposed()
	LapSpy_nature_meshes.lap("nature_meshes:850")
	var light: float = float(part[4])
	LapSpy_nature_meshes.lap("nature_meshes:851")
	var own := leaves.surface_get_material(0) as StandardMaterial3D
	LapSpy_nature_meshes.lap("nature_meshes:852")
	var tone: Color = Color(light, light, light) if textured \
		else part_tone(own, base, light)
	LapSpy_nature_meshes.lap("nature_meshes:854")
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_nature_meshes.lap("nature_meshes:855")
	var facing: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	LapSpy_nature_meshes.lap("nature_meshes:856")
	var source_colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays.size() > Mesh.ARRAY_COLOR \
		and arrays[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
	LapSpy_nature_meshes.lap("nature_meshes:858")
	var use_source: bool = own != null and own.vertex_color_use_as_albedo \
		and source_colours.size() == points.size()
	LapSpy_nature_meshes.lap("nature_meshes:860")
	var vertices: PackedVector3Array = built["vertices"]
	LapSpy_nature_meshes.lap("nature_meshes:861")
	var normals: PackedVector3Array = built["normals"]
	LapSpy_nature_meshes.lap("nature_meshes:862")
	var colours: PackedColorArray = built["colours"]
	LapSpy_nature_meshes.lap("nature_meshes:863")
	var first: int = vertices.size()
	LapSpy_nature_meshes.lap("nature_meshes:864")
	for i: int in range(points.size()):
		LapSpy_nature_meshes.lap("nature_meshes:865")
		vertices.append(place * points[i])
		LapSpy_nature_meshes.lap("nature_meshes:866")
		normals.append((turn * facing[i]).normalized())
		LapSpy_nature_meshes.lap("nature_meshes:867")
		if use_source:
			LapSpy_nature_meshes.lap("nature_meshes:868")
			var source: Color = source_colours[i]
			LapSpy_nature_meshes.lap("nature_meshes:869")
			colours.append(Color(tone.r * source.r, tone.g * source.g, tone.b * source.b, tone.a * source.a))
		else:
			LapSpy_nature_meshes.lap("nature_meshes:871")
			colours.append(tone)
	LapSpy_nature_meshes.lap("nature_meshes:872")
	built["vertices"] = vertices
	LapSpy_nature_meshes.lap("nature_meshes:873")
	built["normals"] = normals
	LapSpy_nature_meshes.lap("nature_meshes:874")
	built["colours"] = colours
	LapSpy_nature_meshes.lap("nature_meshes:875")
	if textured:
		LapSpy_nature_meshes.lap("nature_meshes:876")
		var uvs: PackedVector2Array = built["uvs"]
		LapSpy_nature_meshes.lap("nature_meshes:877")
		uvs.append_array(filled(arrays[Mesh.ARRAY_TEX_UV], Mesh.ARRAY_TEX_UV, points.size()))
		LapSpy_nature_meshes.lap("nature_meshes:878")
		built["uvs"] = uvs
		LapSpy_nature_meshes.lap("nature_meshes:879")
		var tangents: PackedFloat32Array = built["tangents"]
		LapSpy_nature_meshes.lap("nature_meshes:880")
		var along: PackedFloat32Array = filled(arrays[Mesh.ARRAY_TANGENT], Mesh.ARRAY_TANGENT, points.size())
		LapSpy_nature_meshes.lap("nature_meshes:881")
		for i: int in range(points.size()):
			LapSpy_nature_meshes.lap("nature_meshes:882")
			var t: Vector3 = (place.basis * Vector3(along[i * 4], along[i * 4 + 1], along[i * 4 + 2])).normalized()
			LapSpy_nature_meshes.lap("nature_meshes:883")
			tangents.append_array([t.x, t.y, t.z, along[i * 4 + 3]])
		LapSpy_nature_meshes.lap("nature_meshes:884")
		built["tangents"] = tangents
	LapSpy_nature_meshes.lap("nature_meshes:885")
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
	LapSpy_nature_meshes.lap("nature_meshes:886")
	var indices := PackedInt32Array()
	LapSpy_nature_meshes.lap("nature_meshes:887")
	for index: int in order:
		LapSpy_nature_meshes.lap("nature_meshes:888")
		indices.append(first + index)
	LapSpy_nature_meshes.lap("nature_meshes:889")
	return indices

static func tone_light(material: StandardMaterial3D) -> float:
	LapSpy_nature_meshes.lap("nature_meshes:892")
	if material == null:
		LapSpy_nature_meshes.lap("nature_meshes:893")
		return 0.0
	LapSpy_nature_meshes.lap("nature_meshes:894")
	if material.albedo_texture != null:
		LapSpy_nature_meshes.lap("nature_meshes:895")
		return 1.0
	LapSpy_nature_meshes.lap("nature_meshes:896")
	return Color(str(Palette.TONES.get(material.resource_name, "535c43"))).get_luminance()

static func part_tone(material: StandardMaterial3D, base: StandardMaterial3D, light: float) -> Color:
	LapSpy_nature_meshes.lap("nature_meshes:899")
	var own := Color(str(Palette.TONES.get(material.resource_name if material != null else "", "535c43")))
	LapSpy_nature_meshes.lap("nature_meshes:900")
	var theirs := Color(str(Palette.TONES.get(base.resource_name if base != null else "", "535c43")))
	LapSpy_nature_meshes.lap("nature_meshes:901")
	return Color(clampf(own.r / maxf(theirs.r, 0.01) * light, 0.0, 1.0), clampf(own.g / maxf(theirs.g, 0.01) * light, 0.0, 1.0),
		clampf(own.b / maxf(theirs.b, 0.01) * light, 0.0, 1.0))

static func hedge_mesh(piece: String) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:905")
	if HEDGE_MASSES.has(piece):
		LapSpy_nature_meshes.lap("nature_meshes:906")
		return clump(piece)
	LapSpy_nature_meshes.lap("nature_meshes:907")
	return crown(piece) if piece in HEDGE_CROWNS else mesh(piece)

static func merged_mesh(root: Node3D) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:910")
	var parts: Array[MeshInstance3D] = []
	LapSpy_nature_meshes.lap("nature_meshes:911")
	for child: Node in root.find_children("*", "MeshInstance3D", true, false):
		LapSpy_nature_meshes.lap("nature_meshes:912")
		parts.append(child)
	LapSpy_nature_meshes.lap("nature_meshes:913")
	if parts.is_empty():
		LapSpy_nature_meshes.lap("nature_meshes:914")
		return null
	LapSpy_nature_meshes.lap("nature_meshes:915")
	if parts.size() == 1 and relative_transform(parts[0], root).is_equal_approx(Transform3D.IDENTITY):
		LapSpy_nature_meshes.lap("nature_meshes:916")
		return parts[0].mesh
	LapSpy_nature_meshes.lap("nature_meshes:917")
	var merged := ArrayMesh.new()
	LapSpy_nature_meshes.lap("nature_meshes:918")
	for part: MeshInstance3D in parts:
		LapSpy_nature_meshes.lap("nature_meshes:919")
		var placement: Transform3D = relative_transform(part, root)
		LapSpy_nature_meshes.lap("nature_meshes:920")
		for surface: int in range(part.mesh.get_surface_count()):
			LapSpy_nature_meshes.lap("nature_meshes:921")
			var arrays: Array = GpuReadback.arrays(part.mesh, surface)
			LapSpy_nature_meshes.lap("nature_meshes:922")
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			LapSpy_nature_meshes.lap("nature_meshes:923")
			for i: int in range(vertices.size()):
				LapSpy_nature_meshes.lap("nature_meshes:924")
				vertices[i] = placement * vertices[i]
			LapSpy_nature_meshes.lap("nature_meshes:925")
			arrays[Mesh.ARRAY_VERTEX] = vertices
			LapSpy_nature_meshes.lap("nature_meshes:926")
			if arrays[Mesh.ARRAY_NORMAL] != null:
				LapSpy_nature_meshes.lap("nature_meshes:927")
				var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
				LapSpy_nature_meshes.lap("nature_meshes:928")
				for i: int in range(normals.size()):
					LapSpy_nature_meshes.lap("nature_meshes:929")
					normals[i] = (placement.basis * normals[i]).normalized()
				LapSpy_nature_meshes.lap("nature_meshes:930")
				arrays[Mesh.ARRAY_NORMAL] = normals
			LapSpy_nature_meshes.lap("nature_meshes:931")
			GpuReadback.add_surface(merged, part.mesh.surface_get_primitive_type(surface), arrays)
			LapSpy_nature_meshes.lap("nature_meshes:932")
			merged.surface_set_material(merged.get_surface_count() - 1, part.mesh.surface_get_material(surface))
	LapSpy_nature_meshes.lap("nature_meshes:933")
	return merged

static func relative_transform(node: Node3D, ancestor: Node3D) -> Transform3D:
	LapSpy_nature_meshes.lap("nature_meshes:936")
	var result := Transform3D()
	LapSpy_nature_meshes.lap("nature_meshes:937")
	var current: Node = node
	LapSpy_nature_meshes.lap("nature_meshes:938")
	while current != null and current != ancestor:
		LapSpy_nature_meshes.lap("nature_meshes:939")
		if current is Node3D:
			LapSpy_nature_meshes.lap("nature_meshes:940")
			result = (current as Node3D).transform * result
		LapSpy_nature_meshes.lap("nature_meshes:941")
		current = current.get_parent()
	LapSpy_nature_meshes.lap("nature_meshes:942")
	return result

static func crown_of_model(whole: Mesh, piece: String) -> Mesh:
	LapSpy_nature_meshes.lap("nature_meshes:945")
	var width: float = ModelSet.crown_width(piece)
	LapSpy_nature_meshes.lap("nature_meshes:946")
	if width <= 0.0 or whole.get_surface_count() == 0:
		LapSpy_nature_meshes.lap("nature_meshes:947")
		return NatureMeshes.crown_of(whole)
	LapSpy_nature_meshes.lap("nature_meshes:948")
	var arrays: Array = GpuReadback.arrays(whole, 0)
	LapSpy_nature_meshes.lap("nature_meshes:949")
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_nature_meshes.lap("nature_meshes:950")
	var box := AABB(points[0], Vector3.ZERO)
	LapSpy_nature_meshes.lap("nature_meshes:951")
	for point: Vector3 in points:
		LapSpy_nature_meshes.lap("nature_meshes:952")
		box = box.expand(point)
	LapSpy_nature_meshes.lap("nature_meshes:953")
	var fit: float = width / maxf(maxf(box.size.x, box.size.z), 0.001)
	LapSpy_nature_meshes.lap("nature_meshes:954")
	var foot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	LapSpy_nature_meshes.lap("nature_meshes:955")
	for i: int in range(points.size()):
		LapSpy_nature_meshes.lap("nature_meshes:956")
		points[i] = (points[i] - foot) * fit
	LapSpy_nature_meshes.lap("nature_meshes:957")
	arrays[Mesh.ARRAY_VERTEX] = points
	LapSpy_nature_meshes.lap("nature_meshes:958")
	var own := ArrayMesh.new()
	LapSpy_nature_meshes.lap("nature_meshes:959")
	GpuReadback.add_surface(own, whole.surface_get_primitive_type(0), arrays)
	LapSpy_nature_meshes.lap("nature_meshes:960")
	own.surface_set_material(0, whole.surface_get_material(0))
	LapSpy_nature_meshes.lap("nature_meshes:961")
	return own
