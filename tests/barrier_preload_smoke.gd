# tier: fast
extends "res://tests/test_support.gd"

const ThornMeshes = preload("res://src/runtime/rooms/thorn_meshes.gd")

var failed: bool = false

class HeldPreload extends BarrierPreload:
	func pending(path: String) -> Callable:
		_reading[path] = true
		return _took.bind(path, _generation)

	func waiting_for(path: String) -> bool:
		return _reading.has(path) and not _read.has(path)

	func received(path: String, resource: Resource) -> bool:
		return not _reading.has(path) and _read.get(path) == resource

	func queue(paths: Array[String]) -> Array[String]:
		var queued: Dictionary[String, bool] = {}
		for path: String in paths:
			_queue_path(path, queued)
		return _to_read

	func launch() -> void:
		var empty: Array[String] = []
		_task = Workers.start(_run.bind([], {}, {}, {}, empty, empty, null, [], [], {}))

	func finished() -> bool:
		return WorkerThreadPool.is_task_completed(_task)

	func unpublished() -> bool:
		return not _result.is_empty()

func kept_pieces() -> void:
	var previous: KitLoad.Mode = KitLoad.mode
	var was_closed: bool = KitLoad.reader.closed()
	KitLoad.close()
	KitLoad.open()
	KitLoad.mode = KitLoad.Mode.PLAY
	var wall: String = CaveKit.path_of("wall", WallKits.DEFAULT_FAMILY)
	var leaf: String = WallKits.plain_leaf().path
	var scene := load(ModelTextures.resolve(wall)) as PackedScene
	check(scene != null and KitLoad.keep(wall), "the wall scene is held by the model preload")
	var held := HeldPreload.new()
	check_eq(held.queue([wall, leaf, wall, leaf]), [leaf], "only an unlisted scene needs a callback, once")
	check(held.received(wall, scene), "the barrier uses the held scene by its original path")
	held.drain()
	check(not held.received(wall, scene), "draining drops the preload's references")
	KitLoad.close()
	if not was_closed:
		KitLoad.open()
	KitLoad.mode = previous

func cancellation() -> void:
	var held := HeldPreload.new()
	var old: Callable = held.pending("one")
	held.drain()
	var current: Callable = held.pending("one")
	old.call(Resource.new())
	check(held.waiting_for("one"), "an obsolete callback cannot complete a new request for the same path")
	var latest := Resource.new()
	current.call(latest)
	check(held.received("one", latest), "the current callback still arrives")
	held.launch()
	while not held.finished():
		await process_frame
	check(held.unpublished(), "the worker finished before adoption")
	held.drain()
	check(not held.unpublished(), "drain releases the worker result without adoption")

func shape_of(mesh: Mesh) -> String:
	if mesh == null:
		return "null"
	var words: PackedStringArray = [str(mesh.get_surface_count()), str(mesh.get_aabb())]
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = mesh.surface_get_arrays(surface)
		var material := mesh.surface_get_material(surface) as BaseMaterial3D
		var said: String = "%s %s %s %s" % [material.resource_name, material.albedo_color, material.albedo_texture, material.get_meta("detail", "")] \
				if material != null else str(mesh.surface_get_material(surface))
		words.append("%d/%s" % [(arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size(), said])
	return " ".join(words)

func cached_count() -> int:
	var count: int = 0
	for piece: String in NatureMeshes.all_pieces():
		var path: String = NatureKit.path_of(piece)
		if not path.is_empty() and ResourceLoader.exists(path) and NatureMeshes.cached(piece):
			count += 1
	for piece: String in NatureKit.HEDGE_CROWNS:
		count += int(NatureMeshes.crown_cached(piece))
	for name: String in NatureKit.HEDGE_MASSES:
		count += int(NatureMeshes.clump_cached(name))
	for kind: String in GrowthStems.KINDS:
		for variant: int in range(GrowthStems.VARIANTS):
			count += int(MaterialLibrary.shapes().has_built(GrowthStems.key_of(kind, variant)))
	for piece: String in TownKit.PIECES:
		var path: String = TownKit.path_of(piece)
		if not path.is_empty() and ResourceLoader.exists(path) and TownKit.cached(piece):
			count += 1
	for entry: Array in CaveKit.preload_entries():
		if ModelMeshes.has(str(entry[0])):
			count += 1
	return count

func check_woodland(name: String, leaves: Dictionary) -> void:
	var original := NatureMeshes.prepared_clump(name, leaves, NatureMeshes.woodland_entry(true))
	var full := NatureMeshes.prepared_clump(name, leaves, NatureMeshes.woodland_entry(false, false))
	var reduced := NatureMeshes.prepared_clump(name, leaves, NatureMeshes.woodland_entry(false, true))
	check_woodland_levels(name, original, full, reduced, true)

func check_woodland_levels(name: String, original: Mesh, full: Mesh, reduced: Mesh, stacked: bool) -> void:
	if original == null or full == null or reduced == null:
		check(false, "%s has all woodland variants" % name)
		return
	var reference := original.get_aabb()
	var counts: Array[int] = []
	for mesh: Mesh in [full, reduced]:
		check(mesh.get_surface_count() == 1, "%s uses one woodland material" % name)
		var arrays := GpuReadback.arrays(mesh, 0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var tables: Array = mesh.get_meta(GpuReadback.WHOLE, [])
		if tables.is_empty() or not tables[0] is Dictionary:
			check(false, "%s has authored woodland levels" % name)
			return
		var levels: Dictionary = tables[0]
		var keys: Array = levels.keys()
		keys.sort()
		var base: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var draws: Array[PackedInt32Array] = [base]
		for key: float in keys:
			var indices: PackedInt32Array = levels[key]
			draws.append(indices)
		check_eq(draws.size(), 3 if mesh == full else 2, "%s has a full and reduced ladder" % name)
		var previous := 0
		for i: int in draws.size():
			var order := draws[i]
			var bounds := AABB(points[order[0]], Vector3.ZERO)
			var solid := 0
			for index: int in order:
				bounds = bounds.expand(points[index])
				if uv[index].x < -1.5:
					solid += 1
			check(solid > 0 and solid < order.size(), "%s level %d keeps the solid core and leaf sprays" % [name, i])
			check(bounds.position.distance_to(reference.position) < 0.001 and bounds.size.distance_to(reference.size) < 0.001,
				"%s level %d keeps the original composite footprint and height" % [name, i])
			check(i == 0 or order.size() < previous, "%s level %d has a smaller draw" % [name, i])
			previous = order.size()
			if mesh == full:
				counts.append(previous / 3)
			elif counts.size() > i + 1:
				check_eq(previous / 3, counts[i + 1], "%s reduced starts one level down" % name)
	var old: PackedInt32Array = GpuReadback.arrays(original, 0)[Mesh.ARRAY_INDEX]
	if stacked and not GraphicsWords.light():
		check(counts[0] * 3 < old.size(), "%s full costs less than its original stacked crowns" % name)
	print("%s triangles: %d -> %s" % [name, old.size() / 3, counts])

func check_edges() -> void:
	var dense := "m1121_thicket_dense"
	var path := NatureKit.path_of(dense, false)
	var scene := load(ModelTextures.resolve(path)) as PackedScene
	var original := NatureMeshes.from_scene(scene, NatureKit.entry_of(dense, false))
	var shapes: Array[PackedVector3Array] = []
	for piece: String in ["wood_edge_fir", "wood_edge_mixed", "wood_edge_dark", "wood_edge_thorn"]:
		check(NatureKit.path_of(piece, false) == path, "%s uses the dense envelope" % piece)
		check(NatureKit.path_of(piece, true) == NatureKit.path_of("m1121l_thicket", false), "%s keeps the light thicket" % piece)
		var entry := NatureKit.entry_of(piece, false).duplicate()
		var full := NatureMeshes.from_scene(scene, entry)
		entry["reduced"] = true
		var reduced := NatureMeshes.from_scene(scene, entry)
		check_woodland_levels(piece, original, full, reduced, false)
		if full == null or reduced == null:
			continue
		check(full.has_meta(NatureMeshes.FAR) and reduced.has_meta(NatureMeshes.FAR), "%s keeps the far copy" % piece)
		var points: PackedVector3Array = GpuReadback.arrays(full, 0)[Mesh.ARRAY_VERTEX]
		check(not shapes.has(points), "%s has its own outline" % piece)
		shapes.append(points)
		if not GraphicsWords.light():
			check(NatureMeshes.cached(piece), "%s prepared with the shared dense source" % piece)
			var cached := NatureMeshes.mesh(piece)
			var expected := reduced if GraphicsSettings.live_barrier_detail() == "light" else full
			check(GpuReadback.arrays(cached, 0)[Mesh.ARRAY_VERTEX] == GpuReadback.arrays(expected, 0)[Mesh.ARRAY_VERTEX], "%s keeps the profile in the cache" % piece)

func leaf_files_in(said: Variant, found: Dictionary[String, bool]) -> void:
	for key: Variant in (said as Dictionary if said is Dictionary else {}):
		var held: Variant = said[key]
		if held is Dictionary:
			leaf_files_in(held, found)
		elif key == "file" and str(held).ends_with(".glb"):
			found[str(held)] = true

func way_leaves_ahead() -> void:
	var files: Dictionary[String, bool] = {}
	var rows: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.read("res://data/world/edges.json.gz")), "sides"), "rows")
	for row: Variant in rows.values():
		leaf_files_in(TypedRead.dict(TypedRead.dict_of(row), "leaf"), files)
	for edge: String in rows:
		var gate: Dictionary = HouseKitCrown.gate_model(edge)
		for part: String in TypedRead.dict(gate, "leaves").values().filter(func(said: Variant) -> bool: return said is String) + [TypedRead.text(gate, "gatehouse")]:
			if not part.is_empty():
				files[WayObject.part_file(part)] = true
	check(files.size() > 20, "the ways of the map name their leaves' models: %d" % files.size())
	for path: String in files:
		if not ResourceLoader.exists(path):
			continue
		var made: Mesh = ModelMeshes.found(CaveKit.FILE_KEY + path)
		check(made != null, "the way leaf %s is made ahead" % path)
		if made != null:
			var row: Dictionary = ImportedPieces.leveled_row(path)
			var scene := load(ModelTextures.resolve(path)) as PackedScene
			check_eq(shape_of(made), shape_of(CaveKit.from_scene(scene) if row.is_empty() else NatureMeshes.from_scene(scene, row)), "%s: the same leaf" % path)

func run() -> void:
	kept_pieces()
	await cancellation()
	var first: Mesh = NatureMeshes.mesh("bush")
	var before: int = cached_count()
	var ahead := BarrierPreload.new()
	ahead.enabled = true
	ahead.threaded = false
	ahead.poll()
	check(ahead.done, "the preload ran inline")
	var counts: Dictionary = ahead.counters()
	var after: int = cached_count()
	print("preload: %s; cached before %d, after %d" % [counts, before, after])
	check(after > 40, "the barriers' meshes are all made: %d" % after)
	check_eq(int(counts["made"]), after - before, "the preload made exactly those not made before: %s" % counts)
	check_eq(int(counts["adopted"]), int(counts["made"]), "each mesh made was taken (no room made it meanwhile): %s" % counts)
	check(is_same(NatureMeshes.mesh("bush"), first), "a mesh made before the preload is kept")
	check_edges()
	if ThornMeshes.available():
		for piece: String in NatureMeshes.all_pieces():
			if ThornMeshes.supports(piece):
				var species: String = ThornMeshes.species_of(piece)
				var mesh: Mesh = NatureMeshes.mesh(piece)
				check(is_same(mesh, NatureMeshes.mesh(species)), "%s: preload keeps the generated thorn mesh" % piece)
				check(mesh != null and mesh.get_surface_count() == 2, "%s: generated thorn mesh has canes and sprays" % piece)
				if mesh != null and mesh.get_surface_count() == 2:
					check(mesh.surface_get_name(0) == "canes" and mesh.surface_get_name(1) == "sprays",
						"%s: generated thorn mesh names its cane and spray surfaces" % piece)
	for piece: String in NatureMeshes.barrier_pieces():
		var path: String = NatureKit.path_of(piece)
		if path.is_empty() or not ResourceLoader.exists(path):
			continue
		check(NatureMeshes.cached(piece), "%s: made ahead" % piece)
		var fresh: Mesh = NatureMeshes.from_scene(load(ModelTextures.resolve(path)) as PackedScene, NatureKit.entry_of(piece))
		check_eq(shape_of(NatureMeshes.mesh(piece)), shape_of(fresh), "%s: the same mesh" % piece)
	for piece: String in NatureKit.HEDGE_CROWNS:
		if NatureMeshes.mesh(piece) != null:
			check(NatureMeshes.crown_cached(piece), "crown %s: made ahead" % piece)
			check_eq(shape_of(NatureMeshes.crown(piece)), shape_of(NatureMeshes.crown_of_model(NatureMeshes.mesh(ModelSet.crown_source(piece)), piece)), "crown %s: the same" % piece)
	for name: String in NatureKit.HEDGE_MASSES:
		check(NatureMeshes.clump_cached(name), "mass %s: made ahead" % name)
		var leaves: Dictionary = {}
		for part: Array in NatureKit.HEDGE_MASSES[name]:
			var piece: String = part[0]
			leaves[piece] = NatureMeshes.crown(piece) if piece in NatureKit.HEDGE_CROWNS else NatureMeshes.mesh(piece)
		check_eq(shape_of(NatureMeshes.clump(name)), shape_of(NatureMeshes.clump_of(name, leaves)), "mass %s: the same" % name)
		if name in NatureMeshes.WOODLAND:
			check_woodland(name, leaves)
	for kind: String in GrowthStems.KINDS:
		for variant: int in range(GrowthStems.VARIANTS):
			var key: String = GrowthStems.key_of(kind, variant)
			check(MaterialLibrary.shapes().has_built(key), "%s: made ahead" % key)
			check_eq(shape_of(GrowthStems.mesh(kind, variant)), shape_of(GrowthStems.make(kind, key, MaterialLibrary.standard(GrowthStems.BARK))),
				"%s: the same" % key)
	var shipped: Dictionary = {}
	for kind: Dictionary in ShaderWarmup.read_file(ShaderWarmup.SHIPPED):
		shipped[ShaderWarmup.kind_id(kind)] = true
	var drawn: Array[Mesh] = []
	for piece: String in NatureMeshes.barrier_pieces():
		if NatureMeshes.cached(piece):
			drawn.append(NatureMeshes.mesh(piece))
	for name: String in NatureKit.HEDGE_MASSES:
		drawn.append(NatureMeshes.clump(name))
	for kind: String in GrowthStems.KINDS:
		drawn.append(GrowthStems.mesh(kind, 0))
	for mesh: Mesh in drawn:
		var array := mesh as ArrayMesh
		for surface: int in range(array.get_surface_count() if array != null else 0):
			var kind: Dictionary = {"m": ShaderWarmup.PALETTE, "f": array.surface_get_format(surface) & ShaderWarmup.FORMAT_BITS,
				"p": array.surface_get_primitive_type(surface), "i": false}
			check(shipped.has(ShaderWarmup.kind_id(kind)), "%s surface %d: kind %s shipped for the warm-up" % [mesh.resource_name, surface, kind])
	for piece: String in TownKit.PIECES:
		var path: String = TownKit.path_of(piece)
		if not path.is_empty() and ResourceLoader.exists(path):
			check(TownKit.cached(piece), "town %s: made ahead" % piece)
	for entry: Array in CaveKit.preload_entries():
		var key: String = str(entry[0])
		check(ModelMeshes.has(key), "cave %s: made ahead" % key)
		var file := str(entry[1]).trim_prefix("res://assets/")
		check(not file.begins_with("cavekit/") and not file.begins_with("dungeonkit/"), "no retired pack preload: %s" % file)
		check(not file.begins_with("wallkits/") or file.begins_with("wallkits/eaves/"), "no retired wall preload: %s" % file)
	for kit: String in WallKits.kits():
		for piece: String in TypedRead.dict(WallKits.row(kit), "files"):
			var path := WallKits.path_of(kit, piece)
			if path.begins_with("res://assets/props/") and ResourceLoader.exists(path):
				check(ModelMeshes.has(CaveKit.FILE_KEY + path), "%s keeps its %s prop preload" % [kit, piece])
	way_leaves_ahead()
	var copies_before: int = GpuReadback.count()["copies"]
	var wall_path: String = CaveKit.path_of("wall", WallKits.DEFAULT_FAMILY)
	var wall: Mesh = CaveKit.mesh("wall")
	check(wall != null, "cave wall mesh returned from preload")
	check(is_same(wall, ModelMeshes.found(CaveKit.FILE_KEY + wall_path)), "claiming preloaded cave wall reuses preloaded mesh")
	var open_path: String = WallKits.path_of("rivendell_house", "gate_open")
	var open_gate: Mesh = CaveKit.mesh("gate_open", WallKits.base("rivendell_house"), "rivendell_house")
	check(open_gate != null, "cave gate_open mesh returned from preload")
	check(is_same(open_gate, ModelMeshes.found(CaveKit.FILE_KEY + open_path)), "claiming preloaded cave gate_open reuses preloaded mesh")
	check_eq(GpuReadback.count()["copies"], copies_before, "claiming preloaded cave wall and gate_open triggers no copies")
	ahead.poll()
	check_eq(int(ahead.counters()["made"]), int(counts["made"]), "the preload runs once")
	var interrupted := BarrierPreload.new()
	interrupted.enabled = true
	interrupted.threaded = true
	interrupted.poll()
	interrupted.drain()
	interrupted.drain()
	check(not interrupted.done and interrupted.adopted == 0, "drain discards unpublished work")
	interrupted.threaded = false
	interrupted.poll()
	check(interrupted.done, "a drained preload can start again")
	if not failed:
		print("PASS: barrier preload: every barrier mesh made ahead, the same as made on demand")
	end_test(1 if failed else 0)
