extends SceneTree

const _HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const _WorldTerrain = preload("res://src/runtime/world/world_terrain.gd")

enum Sample {
	BASELINE, BEFORE_COMMIT, COMMITTED, REPEAT,
	FEATURES, LAND_PICTURES, GROUND_INPUT, SIDE_PIECES,
	OVERLAY_MEMOS, OVERLAY_BASE, OVERLAY_FOUND_AND_PROVENANCE, OVERLAY_DATA, OVERLAY_REMAINDER,
	CATALOGUE_MEMOS, EDGE_ROWS_AND_DOORS, BAKED_ROOM_FACTS,
	GROUND_ROWS, ROOM_ROWS, GROUND_LAND_AND_SETTLED_LAND,
	HEIGHT_STORY_AND_SHARED_CACHE, LAND_PLATES_AND_SOCKETS, LAND_IMAGES,
	LAND_CELLS_AND_SIDE_BANKS, LAND_WATER, LAND_SURFACE_REMAINDER, LAND_INPUTS, LAYOUT_FRAMES, LAYOUT_REMAINDER,
	ROOM_TABLE, CATALOGUE_REMAINDER, WORLD_PACK_CACHE, LOADED_ROOT,
}

const UNNAMED: Array[int] = [Sample.OVERLAY_REMAINDER, Sample.LAND_SURFACE_REMAINDER, Sample.LAYOUT_REMAINDER,
	Sample.CATALOGUE_REMAINDER, Sample.WORLD_PACK_CACHE, Sample.LOADED_ROOT]
const LARGE_UNNAMED_BYTES: int = 20 * 1024 * 1024

var _bytes: PackedInt64Array = []
var _loaded: BakedMapLoad.Loaded

func _initialize() -> void:
	_run.call_deferred()

func _read_edges(catalogue: MapCatalogue, layout: MapLayout, _overlay: MapOverlay) -> bool:
	var ways: BakedEdges = BakedEdges.of(catalogue)
	if ways == null or not ways.loaded():
		return false
	SidePieces.of(ways, layout)
	return true

func _open(path: String) -> void:
	var opts := BakedMapLoad.Options.new()
	opts.seeding = RoomSeeding.seeded_items
	opts.ground_prep = GroundInput.of
	opts.edges_read = _read_edges
	opts.land_prep = _WorldTerrain.land_pictures
	_loaded = BakedMapLoad.open_map(path, opts)
	if _loaded.error.is_empty():
		FeatureLayer.of(_loaded.catalogue)

func _record(sample: Sample) -> void:
	_bytes[sample] = OS.get_static_memory_usage()

func _process_sample(tag: String) -> void:
	print("WORLD_MEMORY_PROCESS " + tag + " " + JSON.stringify(ProcessMemory.read()))
	print("WORLD_MEMORY_SMAPS " + tag + "\n" + KernelText.read("/proc/self/smaps_rollup"))

func _run() -> void:
	var path: String = _HeadlessWorld.require()
	if path.is_empty():
		quit(1)
		return
	_bytes.resize(Sample.size())
	_process_sample("baseline")
	_record(Sample.BASELINE)
	_open(path)
	if not _loaded.error.is_empty():
		push_error(_loaded.error)
		quit(1)
		return
	if not _loaded.surface.loaded or not MapBake.fits(_loaded.surface, _loaded.catalogue):
		push_error("world_memory_probe requires a matching baked land: " + _loaded.surface.error)
		quit(1)
		return
	var missing: PackedStringArray = _missing_inputs()
	if not missing.is_empty():
		push_error("world_memory_probe requires the complete matching bake: " + ", ".join(missing))
		quit(1)
		return
	print("WORLD_MEMORY_WORLD " + JSON.stringify({"rooms": _loaded.catalogue.room_table.size(),
		"scope": "BakedMapLoad with startup callbacks and FeatureLayer, before view installation",
		"map": path, "source_hash": _loaded.catalogue.source_hash, "bake_folder": _loaded.catalogue.bake_folder,
		"shared_room_table": is_same(_loaded.layout.room_table, _loaded.catalogue.room_table),
		"shared_layout": is_same(_loaded.layout, _loaded.catalogue.layout),
		"overlay": _loaded.overlay.compiled, "timings_ms": _loaded.timings}))
	_record(Sample.BEFORE_COMMIT)
	BakedMapLoad.commit(_loaded.overlay)
	_record(Sample.COMMITTED)
	_process_sample("committed")
	_record(Sample.REPEAT)
	_release()
	_loaded = null
	_record(Sample.LOADED_ROOT)
	_process_sample("released")
	quit(_report())

func _missing_inputs() -> PackedStringArray:
	var missing: PackedStringArray = []
	var catalogue: MapCatalogue = _loaded.catalogue
	var layout: MapLayout = _loaded.layout
	var ways: BakedEdges = catalogue.get_meta(BakedEdges.HELD, null) as BakedEdges
	var rooms: BakedRooms = catalogue.get_meta(BakedRooms.HELD, null) as BakedRooms
	var features: FeatureLayer = catalogue.get_meta(FeatureLayer.HELD, null) as FeatureLayer
	var ground: GroundInput = _loaded.ground as GroundInput
	if ways == null or not ways.loaded():
		missing.append("edge rows")
	else:
		var pieces: SidePieces = ways.bake_pieces as SidePieces
		if pieces == null or not pieces.loaded:
			missing.append("side pieces")
	if rooms == null or rooms.rows == null or rooms.rows.count(BakedRooms.TABLE) <= 0:
		missing.append("baked room facts")
	if layout.room_rows == null or layout.room_rows.rooms.size() != catalogue.room_table.size():
		missing.append("complete room rows")
	if layout.ground_rows == null or layout.ground_rows.count(MapLayout.GROUND_TABLE) <= 0:
		missing.append("ground rows")
	if features == null or not features.loaded:
		missing.append("features")
	if ground == null or ground.table == null:
		missing.append("ground input")
	if _loaded.land_inputs == null:
		missing.append("land inputs")
	if layout.story == null or not layout.story.loaded or _loaded.surface.room_heights.is_empty():
		missing.append("height story")
	if _loaded.surface.classes == null or _loaded.surface.fine == null or _loaded.surface.baked == null:
		missing.append("land images")
	if _loaded.surface.land_cells == null or _loaded.surface.side_banks == null:
		missing.append("land cells and side banks")
	if _loaded.surface.owned_source != "data" or _loaded.surface.plates.is_empty():
		missing.append("land ownership and plates")
	if _loaded.surface.surface_info.has("cuts") and _loaded.surface.cuts == null:
		missing.append("land cuts")
	if _loaded.surface.surface_info.has("faces") and not _loaded.surface.has_faces():
		missing.append("land faces")
	if _loaded.surface.surface_info.has("cover") and _loaded.surface.cover_cells.is_empty():
		missing.append("land cover")
	if _loaded.surface.water_levels.is_empty():
		missing.append("water levels")
	var water: Dictionary = TypedRead.dict(_loaded.surface.surface_info, "water")
	if TypedRead.int_of(water, "runs_count") > 0:
		if _loaded.surface.water_chunks.is_empty():
			missing.append("water runs")
		if not _loaded.surface.has_water_sheet():
			missing.append("water sheet")
	var paint: LandPaint = _loaded.land_pictures.get("paint") as LandPaint
	var noise: Image = _loaded.land_pictures.get("noise") as Image
	if paint == null or noise == null:
		missing.append("land pictures")
	elif TypedRead.flag(TypedRead.dict(_loaded.surface.surface_info, "paint"), "written") and (paint.paint == null or paint.ways == null):
		missing.append("land paint and ways")
	for note: String in _loaded.surface.notes:
		missing.append(note)
	return missing

func _release() -> void:
	_loaded.catalogue.remove_meta(FeatureLayer.HELD)
	_record(Sample.FEATURES)
	_loaded.land_pictures = {}
	_record(Sample.LAND_PICTURES)
	_loaded.ground = null
	_record(Sample.GROUND_INPUT)
	BakedEdges.of(_loaded.catalogue).bake_pieces = null
	_record(Sample.SIDE_PIECES)
	_loaded.overlay._map_facts = {}
	_loaded.overlay._resolved = {}
	_record(Sample.OVERLAY_MEMOS)
	_loaded.overlay.base = {}
	_record(Sample.OVERLAY_BASE)
	_loaded.overlay.found = {}
	_loaded.overlay.provenance_index = {}
	_loaded.overlay.provenance_paths = []
	_record(Sample.OVERLAY_FOUND_AND_PROVENANCE)
	_loaded.overlay.data = {}
	_record(Sample.OVERLAY_DATA)
	_loaded.overlay = null
	_record(Sample.OVERLAY_REMAINDER)
	_loaded.catalogue._derived = {}
	_record(Sample.CATALOGUE_MEMOS)
	_loaded.layout.edge_ways = null
	_loaded.catalogue.remove_meta(BakedEdges.HELD)
	_record(Sample.EDGE_ROWS_AND_DOORS)
	_loaded.catalogue.remove_meta(BakedRooms.HELD)
	_record(Sample.BAKED_ROOM_FACTS)
	_loaded.layout.ground_rows = null
	_loaded.layout.grounds = {}
	_record(Sample.GROUND_ROWS)
	_loaded.layout.room_rows = null
	_record(Sample.ROOM_ROWS)
	_loaded.layout.ground = null
	_loaded.layout.land.sampler = Callable()
	_loaded.layout.remove_meta(&"settled_land")
	_record(Sample.GROUND_LAND_AND_SETTLED_LAND)
	_release_heights()
	_record(Sample.HEIGHT_STORY_AND_SHARED_CACHE)
	_release_plates()
	_record(Sample.LAND_PLATES_AND_SOCKETS)
	_release_images()
	_record(Sample.LAND_IMAGES)
	_loaded.surface.land_cells = null
	_loaded.surface.side_banks = null
	_record(Sample.LAND_CELLS_AND_SIDE_BANKS)
	_release_water()
	_record(Sample.LAND_WATER)
	_loaded.surface = null
	_record(Sample.LAND_SURFACE_REMAINDER)
	_loaded.land_inputs = null
	_loaded.catalogue.land_inputs = null
	_record(Sample.LAND_INPUTS)
	_loaded.layout.frames = null
	_record(Sample.LAYOUT_FRAMES)
	_loaded.layout = null
	_loaded.catalogue.layout = null
	_record(Sample.LAYOUT_REMAINDER)
	_loaded.catalogue.room_table = null
	_record(Sample.ROOM_TABLE)
	_loaded.catalogue = null
	_record(Sample.CATALOGUE_REMAINDER)
	WorldPack.forget()
	_record(Sample.WORLD_PACK_CACHE)

func _release_heights() -> void:
	WorldPack._lock.lock()
	if _loaded.layout.story != null:
		WorldPack._kept.erase(WorldPack.twin_of(_loaded.layout.story.path))
	WorldPack._kept.erase(WorldPack.twin_of(_loaded.surface.heights_path))
	WorldPack._lock.unlock()
	_loaded.layout.story = null
	_loaded.surface.room_heights = {}
	_loaded.surface.room_fixed = {}
	_loaded.surface.space_heights = {}

func _release_plates() -> void:
	_loaded.surface.plates = {}
	_loaded.surface.sockets = []
	_loaded.surface._socket_rooms = {}
	_loaded.surface._failed_rooms = {}
	_loaded.surface._floor_rooms = {}

func _release_images() -> void:
	_loaded.surface.heights = null
	_loaded.surface.baked = null
	_loaded.surface.ground = null
	_loaded.surface.fine = null
	_loaded.surface.classes = null
	_loaded.surface.cuts = null
	_loaded.surface.sea_mask = null
	_loaded.surface._faces = null
	_loaded.surface.cover_cells = []

func _release_water() -> void:
	_loaded.surface.water_levels = []
	_loaded.surface.water_flows = []
	_loaded.surface.water_marsh = []
	_loaded.surface.water_sea = []
	_loaded.surface.water_rooms = {}
	_loaded.surface.water_waded = {}
	_loaded.surface.water_decks = {}
	_loaded.surface.water_steps = []
	_loaded.surface.water_chunks = {}
	_loaded.surface.water_falls = []
	_loaded.surface._sheet_group = []
	_loaded.surface._sheet_parted = {}
	_loaded.surface._reach_dense = {}
	_loaded.surface._sheet_dense = {}

func _report() -> int:
	var total: int = _bytes[Sample.COMMITTED] - _bytes[Sample.BASELINE]
	var recovered: int = 0
	var named: int = 0
	var large_unnamed: Array[String] = []
	var names: Array[String] = []
	names.assign(Sample.keys())
	for at: int in range(Sample.FEATURES, Sample.size()):
		var released: int = _bytes[at - 1] - _bytes[at]
		var is_named: bool = not at in UNNAMED
		recovered += released
		if is_named:
			named += released
		elif absi(released) > LARGE_UNNAMED_BYTES:
			large_unnamed.append(names[at])
		print("WORLD_MEMORY_GROUP " + JSON.stringify({"owner": names[at], "named": is_named,
			"last_reference_release_bytes": released, "remaining_static_bytes": _bytes[at]}))
	var unrecovered: int = total - recovered
	if absi(unrecovered) > LARGE_UNNAMED_BYTES:
		large_unnamed.append("UNRECOVERED")
	var unnamed: int = total - named
	var recovery_gap: float = float(absi(unrecovered)) / float(total) if total > 0 else INF
	var attribution_gap: float = float(absi(unnamed)) / float(total) if total > 0 else INF
	var repeat_drift: int = _bytes[Sample.REPEAT] - _bytes[Sample.COMMITTED]
	var stable: bool = total > 0 and float(absi(repeat_drift)) <= float(total) * 0.01
	var recovery_ok: bool = stable and recovery_gap <= 0.1
	var attribution_ok: bool = stable and attribution_gap <= 0.1
	print("WORLD_MEMORY_TOTAL " + JSON.stringify({"baseline_bytes": _bytes[Sample.BASELINE],
		"before_commit_bytes": _bytes[Sample.BEFORE_COMMIT], "committed_bytes": _bytes[Sample.COMMITTED],
		"repeated_bytes": _bytes[Sample.REPEAT], "released_root_bytes": _bytes[Sample.LOADED_ROOT],
		"live_world_bytes": total, "recovered_bytes": recovered, "unrecovered_bytes": unrecovered,
		"recovery_gap_fraction": recovery_gap if total > 0 else null, "recovery_within_10_percent": recovery_ok,
		"named_release_bytes": named, "unnamed_released_bytes": recovered - named, "unnamed_total_bytes": unnamed,
		"attribution_gap_fraction": attribution_gap if total > 0 else null, "attribution_within_10_percent": attribution_ok,
		"large_unnamed_groups": large_unnamed, "large_unnamed_threshold_bytes": LARGE_UNNAMED_BYTES,
		"repeat_drift_bytes": repeat_drift, "stable": stable}))
	return 0 if recovery_ok and attribution_ok and large_unnamed.is_empty() else 2
