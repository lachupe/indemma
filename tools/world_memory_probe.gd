extends SceneTree

const _HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const _WorldTerrain = preload("res://src/runtime/world/world_terrain.gd")

const UNNAMED: PackedStringArray = ["overlay remainder", "land surface remainder", "layout remainder",
	"catalogue remainder", "world pack cache remainder", "loaded root"]
const LARGE_UNNAMED_BYTES: int = 20 * 1024 * 1024
const SAMPLES_MOST: int = 256

var _names: PackedStringArray = []
var _bytes: PackedInt64Array = []
var _count: int = 0
var _baseline: int = 0
var _before_commit: int = 0
var _committed: int = 0
var _repeated: int = 0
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

func _record(owner: String) -> void:
	_names[_count] = owner
	_bytes[_count] = OS.get_static_memory_usage()
	_count += 1

func _process_sample(tag: String) -> void:
	print("WORLD_MEMORY_PROCESS " + tag + " " + JSON.stringify(ProcessMemory.read()))
	print("WORLD_MEMORY_SMAPS " + tag + "\n" + KernelText.read("/proc/self/smaps_rollup"))

func _run() -> void:
	var path: String = _HeadlessWorld.require()
	if path.is_empty():
		quit(1)
		return
	_names.resize(SAMPLES_MOST)
	_bytes.resize(SAMPLES_MOST)
	_process_sample("baseline")
	_baseline = OS.get_static_memory_usage()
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
	_before_commit = OS.get_static_memory_usage()
	BakedMapLoad.commit(_loaded.overlay)
	_committed = OS.get_static_memory_usage()
	_process_sample("committed")
	_repeated = OS.get_static_memory_usage()
	_record("committed")
	_release()
	_loaded = null
	_record("loaded root")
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
	_record("features")
	_loaded.land_pictures = {}
	_record("land pictures")
	_loaded.ground = null
	_record("ground input")
	BakedEdges.of(_loaded.catalogue).bake_pieces = null
	_record("side pieces")
	_loaded.overlay._map_facts = {}
	_loaded.overlay._resolved = {}
	_record("overlay memos")
	_loaded.overlay.base = {}
	_record("overlay base")
	_loaded.overlay.found = {}
	_loaded.overlay.provenance_index = {}
	_loaded.overlay.provenance_paths = []
	_record("overlay found and provenance")
	_loaded.overlay.data = {}
	_record("overlay data")
	_loaded.overlay = null
	_record("overlay remainder")
	_loaded.catalogue._derived = {}
	_record("catalogue memos")
	_loaded.layout.edge_ways = null
	_loaded.catalogue.remove_meta(BakedEdges.HELD)
	_record("edge rows and doors")
	_loaded.catalogue.remove_meta(BakedRooms.HELD)
	_record("baked room facts")
	_loaded.layout.ground_rows = null
	_loaded.layout.grounds = {}
	_record("ground rows")
	_loaded.layout.room_rows = null
	_record("room rows")
	_loaded.layout.ground = null
	_loaded.layout.land.sampler = Callable()
	_loaded.layout.remove_meta(&"settled_land")
	_record("ground land and settled land")
	_release_heights()
	_record("height story and its cached file")
	_release_plates()
	_record("land plates and sockets")
	_release_images()
	_record("land images")
	_loaded.surface.land_cells = null
	_loaded.surface.side_banks = null
	_record("land cells and side banks")
	_release_water()
	_record("land water")
	_loaded.surface = null
	_record("land surface remainder")
	_loaded.land_inputs = null
	_loaded.catalogue.land_inputs = null
	_record("land inputs")
	_loaded.layout.frames = null
	_record("layout frames")
	_release_layout()
	_loaded.layout = null
	_loaded.catalogue.layout = null
	_record("layout remainder")
	_loaded.catalogue.room_table = null
	_record("room table")
	_loaded.catalogue = null
	_record("catalogue remainder")
	_release_cache()

func _release_layout() -> void:
	var layout: MapLayout = _loaded.layout
	layout._laid_cells = {}
	layout._table_cells = {}
	_record("layout cells")
	layout.claimed = null
	_record("layout space claims")
	layout.places = null
	_record("layout room places")
	layout.lifted = null
	_record("layout room lifts")
	layout.rects = null
	_record("layout room rects")
	layout.derived = {}
	_record("layout derived")
	layout.rules_census = {}
	layout.rules_dropped = []
	layout.found_moves = {}
	_record("layout rules and found moves")
	layout.fit_answers = {}
	layout.superseded = {}
	layout.rejected = []
	_record("layout fit answers")
	layout.falls = {}
	layout.framed_sides = {}
	layout.in_world = []
	_record("layout falls, framed sides and world spaces")
	layout.space_grounds = {}
	_record("layout space grounds")
	layout.storeys = {}
	layout.storey_rule = {}
	_record("layout storeys")
	layout.buildings = {}
	_record("layout buildings")
	layout.space_facts = {}
	_record("layout space facts")
	layout.forest = {}
	_record("layout forest")
	layout.sea_levels = {}
	_record("layout sea levels")
	layout.elevation_groups = []
	layout.elevation_counts = {}
	_record("layout elevation")
	layout.paths.clear()
	layout._path_rooms.clear()
	_record("layout paths")
	layout.land = null
	_record("layout land state")
	for meta: StringName in layout.get_meta_list():
		layout.remove_meta(meta)
		_record("layout meta " + meta)

func _release_cache() -> void:
	var twins: PackedStringArray = PackedStringArray(WorldPack._kept.keys())
	twins.sort()
	for twin: String in twins:
		WorldPack._lock.lock()
		WorldPack._kept.erase(twin)
		WorldPack._lock.unlock()
		_record("cached file " + twin.get_file())
	WorldPack.forget()
	_record("world pack cache remainder")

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
	var total: int = _committed - _baseline
	var recovered: int = 0
	var named: int = 0
	var large_unnamed: PackedStringArray = []
	for at: int in range(1, _count):
		var released: int = _bytes[at - 1] - _bytes[at]
		var is_named: bool = not _names[at] in UNNAMED
		recovered += released
		if is_named:
			named += released
		elif absi(released) > LARGE_UNNAMED_BYTES:
			large_unnamed.append(_names[at])
		print("WORLD_MEMORY_GROUP " + JSON.stringify({"owner": _names[at], "named": is_named,
			"last_reference_release_bytes": released, "remaining_static_bytes": _bytes[at]}))
	var unrecovered: int = total - recovered
	if absi(unrecovered) > LARGE_UNNAMED_BYTES:
		large_unnamed.append("unrecovered")
	var unnamed: int = total - named
	var recovery_gap: float = float(absi(unrecovered)) / float(total) if total > 0 else INF
	var attribution_gap: float = float(absi(unnamed)) / float(total) if total > 0 else INF
	var repeat_drift: int = _repeated - _committed
	var stable: bool = total > 0 and float(absi(repeat_drift)) <= float(total) * 0.01
	var recovery_ok: bool = stable and recovery_gap <= 0.1
	var attribution_ok: bool = stable and attribution_gap <= 0.1
	print("WORLD_MEMORY_TOTAL " + JSON.stringify({"baseline_bytes": _baseline,
		"before_commit_bytes": _before_commit, "committed_bytes": _committed,
		"repeated_bytes": _repeated, "released_root_bytes": _bytes[_count - 1],
		"live_world_bytes": total, "recovered_bytes": recovered, "unrecovered_bytes": unrecovered,
		"recovery_gap_fraction": recovery_gap if total > 0 else null, "recovery_within_10_percent": recovery_ok,
		"named_release_bytes": named, "unnamed_released_bytes": recovered - named, "unnamed_total_bytes": unnamed,
		"attribution_gap_fraction": attribution_gap if total > 0 else null, "attribution_within_10_percent": attribution_ok,
		"large_unnamed_groups": large_unnamed, "large_unnamed_threshold_bytes": LARGE_UNNAMED_BYTES,
		"repeat_drift_bytes": repeat_drift, "stable": stable}))
	return 0 if recovery_ok and attribution_ok and large_unnamed.is_empty() else 2
