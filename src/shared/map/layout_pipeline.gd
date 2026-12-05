class_name LayoutPipeline
extends RefCounted

# One map laid out in the game's order, from any thread (docs/current/architecture.md, "Core services"). The order is
# MapExplorer.begin_load()'s loader thread, step for step: the map read; the overlay's stack; the land (a
# WorldSurface, read once and kept for the next map); the bridges set at their banks (MapLayout.find_decks()) and the
# rooms stood on the land where it fits the map; the local spaces (SpaceRulesLoad.for_load(): found.json's or
# SpaceRulesLoad.derive()'s, then MapLayout.apply_spaces());
# the rooms of the spaces' frames raised off their level (SpaceElevation.solve(): the world's own frame stands on the grid, GroundHeight); the exits drawn as paths (PathRules.find_all()); the water's way (WaterFlow.field()); the hand's changes checked; then the
# ground's input where the caller asks for it (Options.ground_prep: GroundModel.prepare(), the roads' offsets of level
# 0 and the level's table, LayoutResult.ground), which a relayout's caller asks for only where the ground kept would be
# made whole again. The game
# kept five copies of that order in src/, seven in tools/ and more in the tests, and they had drifted apart (the
# editor's relayouts set no decks, map_report stands no room on the land and raises none): they move onto this one in
# packages 1.4b to 1.4d, and until then this file is additive and has no callers but its test.
#
# load() and relayout() touch no Node and no static but the caches their callees already guard, so they run on the
# loader thread. With Options.parallel (package 1.11) they hand the independent parts to WorkerThreadPool and wait for
# them before the stage after: so the thread running them blocks, which is the loader's in the game and the main thread
# only in tests and tools. The workers take what they read as it stands and touch no Node, no resolve(), no
# side_facts() and no static (MapCatalogue.read_chunks(), MapElevation's Solver.read_all(), _prepare_ground()).
# The ground layer sits above this one, so this file names none of it: the ground's input is made by the caller's
# Options.ground_prep and kept here as a plain RefCounted (LayoutResult.ground), as the overlay's seeding is given.
# commit() is the one step that must run on the main thread, since MapLayout.seat_vertical() moves the spaces of the
# layout the window draws. Where the ways up and down stand, which it asks RoomWays, load() works out ahead when asked
# (Options.prepare_vertical, package 1.12b), on its own thread after the pool's work: the caches that fills are kept by
# map behind locks, and the rule files and RegExes are made beforehand by warm(), on the thread that starts the
# loader. relayout() does the same for its new layout (package 1.12c), which is not the catalogue's while it runs: the
# ways are asked of that layout by name (MapLayout.prepare_vertical()'s `on`), never of catalogue.layout. fingerprint() says in one string where every room and space stands, so
# that a tool, a test or a bisect can tell two layouts apart without a scene.
#
# Where this departs from the plan's interface, and why:
# - `Options.surface` and `LayoutResult.surface` are typed by WorldSurface's script (WorldSurfaceScript): it has no
#   class_name. The result carries the surface load() used, read or kept, since the caller keeps it for the next map
#   as begin_load()'s result does ("surface").
# - `LayoutResult.rules` holds the SpaceRules the spaces were laid out from: map_report prints their source.
# - `Options.progress` is a StartupMonitor, the API as it is (begin, count, end, skip, fail), with the loader's stage
#   ids, until core/progress.gd exists. load() does not call its start_run(), which belongs to the main thread.
# - `overlay_paths` empty means MapOverlay.stack(opts.edited_path), the loader's own stack; the last layer is the
#   edited one only when `edited_path` is set, as begin_load() passes `not visual_path.is_empty()`.
# - relayout() lays out on a new MapLayout of the catalogue, as take_overlay_laid_out() and the editor's worker do,
#   sharing the caches, the counts of changes and the land of `share_from` (the catalogue's layout when null); it
#   reads no WorldSurface. commit() makes that layout the catalogue's before seating the vertical spaces, which
#   seat_vertical() refuses on any other layout; after load() the two are one already.

const MapElevationScript = preload("res://src/shared/map/height/map_elevation.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

## What a load or a relayout is asked for.
class Options:
	extends RefCounted
	## The overlay file being edited, the last of MapOverlay.stack(); "" for the shipped layers alone.
	var edited_path: String = ""
	## The table a layer of schema 3 or older is read through (MapOverlay.space_ids): null, the shipped one.
	var space_ids: Variant = null
	## The land kept from the map loaded before in this run (it belongs to no map): load() reads it when null.
	var surface: WorldSurfaceScript = null
	## The layout a relayout starts from: its caches, its counts of changes and its land. The catalogue's when null.
	var share_from: MapLayout = null
	## Whether the hand's changes and positions are checked against the map (the "edits" stage).
	var check_edits: bool = true
	## Where the stages are reported as they run, from the thread running them; none when null.
	var progress: StartupMonitor = null
	## Whether SpaceRulesLoad.derive() may take the rules' result from its cache (find_spaces --fresh says no).
	var use_rules_cache: bool = true
	## Whether the spaces are read from found.json (MapOverlay.found, R.4) where it holds for the map and the overlay
	## (SpaceRulesLoad.for_load()); off, the rules work them out as before (SpaceRulesLoad.derive()), which the equivalence
	## test lays beside the stored path.
	var use_found: bool = true
	## Whether the placement searches run although found.json holds their answers (the found tool's land pass: it
	## searches them on the land and stores them; the moves and the spaces are still read from the file).
	var search_placements: bool = false
	## A test's answers file (FoundLayer.land_file(), portable ids) in place of the bake folder's found_land.json (empty: the overlay's own).
	var found_land: Dictionary = {}
	## Whether the bake's storeys (heights.json) are put right after the positions. `found bake-input` turns it off: the bake's own input
	## must hold the layers' storeys, not the ones the last bake chose (else the next bake sees nothing to drop; step4.md).
	var apply_story: bool = true
	## Whether the layout plans the ledges' courses on its land instead of reading the bake's shipped ones (MapLayout.plan_ledges):
	## the bake's planner alone (BakeLoad.load()).
	var plan_ledges: bool = false
	## The rules' spaces the caller gives in place of both (the found tool's reference layout: the rules' own result of
	## its run under the ids its matcher gave them, which a hand's statement under a stored id binds to as on a load;
	## TODO FIX.88). Given with `use_found` off: the rule's moves and the placements are then worked out for them, as for
	## derive()'s (with it on, the given spaces carry no `found_state` and the stored moves are not read for them
	## either). None when null.
	var rules: SpaceRules = null
	## Whether an edited layer's statements over found.json are worked out live (TODO 2.22): the spaces they reach
	## (SpaceRulesLoad.for_load()'s live area), the rule's moves and the placement searches. Only the editor's in-place
	## relayout asks for it; off, a load reads found.json's answers whatever a layer says since the found run, and says
	## so ("layers changed"): `tools/found.gd run` folds the statements in.
	var live_edits: bool = false
	## Whether the hand's spaces and positions are laid over the rules' spaces; without them the rules alone are laid
	## out (find_spaces --rules).
	var hand_spaces: bool = true
	## Whether the independent parts run on WorkerThreadPool's threads, joined before the stage after them (package
	## 1.11): the map read in chunks (MapCatalogue.read_chunks()), the land read beside it, the words of the raised
	## pairs (MapElevation's Solver.read_all()), and load()'s ground's input beside the water and the hand's checks. The
	## result is the same either way (tests/layout_pipeline_smoke.gd); off, everything runs on the calling thread, for
	## that check and for debugging. Serial anyway where the caller is itself a pool task (FanOut.may_fan_out()).
	var parallel: bool = true
	## What makes the ground's input (LayoutResult.ground) from a laid-out result: func(LayoutResult) -> RefCounted,
	## the caller's to give -- GroundModel.prepare, which this layer may not name --; empty, no ground's input is made
	## and load()'s "ground" stage is skipped (fine for a tool that does not draw the ground). load() calls it after
	## the spaces, the raised rooms and the water's way, on a pool thread beside the water and the hand's checks with
	## `parallel` (given a result holding only the catalogue, the layout and the overlay), on its own thread otherwise;
	## relayout() calls it last but the seat stage, on its thread. It runs off the main thread: it reads the laid-out
	## layout, the catalogue and the overlay's data only (no resolve(), no Node, no static), and returns the input.
	## For relayout() the caller wraps in it the look at whether the ground of level 0 kept would have to be made
	## whole again (GroundDiff.changed_level0() against what the ground kept stands for, read on the main thread
	## before the worker starts; docs/current/world-streaming.md, "Level 0 residency") and returns null where it would not. Not
	## given where no ground is kept: the ground is then made when next wanted, on the main thread over frames.
	var ground_prep: Callable
	## What load() calls on its own thread just before it hands the ground's stage to the pool (with `parallel`):
	## func(MapCatalogue, MapLayout, MapOverlay) -> void, the caller's to give with ground_prep -- GroundModel.warm_stage,
	## which runs the stage's way through the map's shared accessors once on this thread first, since GDScript's
	## first run of an untyped operator is not safe for two threads at once (godot#124010) --; empty, nothing is run.
	## Not called by relayout(), whose ground's input is made on its own thread with nothing else of it running.
	var ground_warm: Callable
	## For load() and relayout(): whether it works out, at its end, where the ways into the spaces entered by a way up
	## or down stand (MapLayout.prepare_vertical(), the "seat" stage), so that commit() need not on the main thread. Off
	## where Discovery mode will be on, whose hidden exits change the ways and are configured only after the load
	## (MapExplorer.finish_load()), or is on (a relayout: its catalogue is the one the window draws). Whoever starts
	## either on a thread calls warm() before, on its own thread.
	var prepare_vertical: bool = false
	## For load(): what reads the bake's edge table on its thread and keeps it on the layout (the "edges" stage), so that the
	## first room built need not on the main thread (PERF.54): func(MapCatalogue, MapLayout, MapOverlay) -> bool (whether a
	## table was read). The caller's to give -- StartupWatch gives EdgeWays.of(), which this layer may not name --; empty,
	## no stage (a tool that never builds a room).
	var edges_read: Callable
	## For load(): what makes the land's pictures of the map on its thread (the "edges" stage, after the edge table): func(MapCatalogue,
	## MapLayout, MapOverlay, WorldSurfaceScript) -> Dictionary, kept as LayoutResult.land_pictures for the caller to hand the land
	## (StartupWatch gives WorldTerrain.land_pictures(), which this layer may not name; PERF.54). Empty, none are made.
	var land_prep: Callable
	## For load(): what scatters the region's accents in a room, given to the overlay it makes (MapOverlay.seeding) before
	## the check of the hand's changes reads them on this thread. The caller's to give -- RoomSeeding.seeded_items, which
	## this layer may not name --; empty, the overlay seeds none (fine for a tool that only resolves rooms).
	var seeding: Callable

## What a load or a relayout made. On an error, `error` says what failed and the rest is as far as it got.
class LayoutResult:
	extends RefCounted
	var catalogue: MapCatalogue = null
	var overlay: MapOverlay = null
	var layout: MapLayout = null
	var surface: WorldSurfaceScript = null
	## Options.land_prep's pictures of the land ({} where none were made).
	var land_pictures: Dictionary = {}
	var rules: SpaceRules = null
	## Where the rule's moves came from (RoomPositions.stored_moves()): {"state": "stored" | "live" | "computed", "why"}.
	var moves: Dictionary = {}
	## Where the placement answers came from (FoundLayer.stored_placements()): {"state": "stored" | "live" | "computed",
	## "why"}.
	var placed: Dictionary = {}
	## MapOverlay.check_edits(): the hand's changes that no longer match what they were made to.
	var stale: Dictionary = {}
	## MapOverlay.dead_positions(): the hand's positions that no longer stand where they were made.
	var dead: Array[Dictionary] = []
	## MapLayout.base_moved: the hand's positions applied although the rules or the map now put the room elsewhere than
	## their `was` says (TODO 2.22), each a RoomPositions.stale_entry(); copied from the layout after the spaces.
	var base_moved: Array[Dictionary] = []
	## How long each stage took, in ms by the clock: parse_ms, overlay_ms, land_ms, place_ms, spaces_ms (rules_ms of
	## it), elevation_ms, paths_ms, water_ms, edits_ms, ground_ms (load() only), seat_ms (with Options.prepare_vertical)
	## and total_ms; a stage that did not run has no entry (ground_ms with no Options.ground_prep).
	var timings: Dictionary[String, int] = {}
	## What the land's ground of level 0 is made from, worked out here off the main thread by Options.ground_prep
	## (GroundModel.prepare(), the "ground" stage of load(); docs/current/world-streaming.md, "Level 0 residency"): the
	## roads' offsets of level 0 and the level's table, a GroundModel.GroundInput, typed RefCounted because the ground
	## layer is above this one. MapHorizon.take_ground() and WorldTerrain.take_ground() take it up after commit(). Null
	## where the load failed or no ground_prep was given, and after relayout() where its ground_prep returned none.
	var ground: RefCounted = null
	## MapLayout.prepare_vertical()'s ways, worked out at the end of load() or relayout() where
	## Options.prepare_vertical asked for them; {} otherwise. commit() hands them to seat_vertical(), which takes them only while their key still holds
	## for the layout as it is then (MapLayout.prepared_holds()) and works the ways out itself otherwise.
	var vertical: Dictionary = {}
	var error: String = ""

## Reads the map at `map_path` and its overlay, and lays it out on the catalogue's own layout in the loader's order.
## Any thread. commit() the result on the main thread before the layout is drawn.
static func load(map_path: String, overlay_paths: Array[String], opts: Options = null) -> LayoutResult:
	if opts == null:
		opts = Options.new()
	var started: int = Time.get_ticks_usec()
	var progress: StartupMonitor = opts.progress
	var result := LayoutResult.new()
	# A test run parses each map once for the process (shared_parse(): the shared runner's many tests, a test's many
	# loads); the game parses as ever.
	var parsed: MapCatalogue = _parsed_once(map_path) if shared_parse() else null
	result.catalogue = parsed.sibling() if parsed != null else MapCatalogue.new()
	result.overlay = MapOverlay.new()
	result.overlay.claim()
	result.overlay.seeding = opts.seeding
	result.overlay.space_ids = opts.space_ids
	var catalogue: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	var parallel: bool = opts.parallel and FanOut.may_fan_out()
	# The world surface belongs to no map: read the first time only, on the pool beside the map's chunks where it may.
	var reading_land: int = -1
	var land: Dictionary = {}
	if opts.surface == null and parallel:
		land["surface"] = WorldSurfaceScript.new()
		reading_land = Workers.start(LayoutPipeline._read_land.bind(land), null, true, "LayoutPipeline land")
	var at: int = _begin(progress, "map")
	var counter: Callable = Callable()
	if progress != null:
		counter = func(read: int) -> void: progress.count("map", read)
	var read: bool = true if parsed != null else catalogue.load_xml(map_path, counter, parallel)
	# The map laid out as the game lays it: its ways up and down are the bake's records (WayRecords.applies()).
	WayRecords.mark_laid(catalogue)
	if read and parsed == null and shared_parse():
		_keep_parsed(map_path, catalogue)
	if reading_land >= 0:
		WorkerThreadPool.wait_for_task_completion(reading_land)
	if not read:
		return _failed(result, progress, "map", catalogue.error)
	result.layout = catalogue.layout
	result.layout.plan_ledges = opts.plan_ledges
	_end(result, progress, "map", "parse_ms", at, {"done": catalogue.rooms.size()})
	# Regional identity ships with the project and sits under whatever the user is editing, so a personal overlay
	# only has to state what it changes.
	var layers: Array[String] = overlay_paths if not overlay_paths.is_empty() else OverlayIO.stack(opts.edited_path)
	at = _begin(progress, "overlay")
	if not OverlayIO.load_files(overlay, layers, catalogue, not opts.edited_path.is_empty()):
		return _failed(result, progress, "overlay", overlay.error)
	_end(result, progress, "overlay", "overlay_ms", at, {"done": overlay.sources.size(), "warnings": overlay.warnings.size()})
	# the skies the overlay states, which PlaceFloor reads from here on (a built name under the open sky stands on the land, FIX.266)
	catalogue.open_skies = overlay.open_skies()
	catalogue.house_floors = overlay.house_models(catalogue)   # a house model's room stands on the land, levelled under it (FIX.668)
	catalogue.rock_floors = overlay.rock_floors()   # walls stated natural rock: a cavern's floor (PlaceFloor, FIX.537)
	drop_no_exits(catalogue, no_exits_of(overlay))   # the ways a hand says the map lists wrongly (MAPEDIT.888)
	# The world surface belongs to no map: read the first time only. Every room of the world stands on its land, and
	# so does every space laid out below: before the spaces.
	var surface: WorldSurfaceScript = opts.surface
	if surface == null:
		at = _begin(progress, "land")
		if reading_land >= 0:
			# Read beside the map: the stage reports it here, in its order, with the time the read took there.
			surface = land["surface"]
			if not bool(land["loaded"]):
				push_warning(surface.error)
			_end(result, progress, "land", "land_ms", at, {"source": "read", "note": "" if surface.loaded else "no land: " + surface.error})
			result.timings["land_ms"] = int(land["ms"])
		else:
			surface = WorldSurfaceScript.new()
			if not surface.load_file():
				push_warning(surface.error)
			_end(result, progress, "land", "land_ms", at, {"source": "read", "note": "" if surface.loaded else "no land: " + surface.error})
	elif progress != null:
		progress.skip("land", "kept from the map loaded before in this run")
	result.surface = surface
	# The bridges drawn in their river's own cell stand at their banks: known before the land is read under the rooms.
	at = _begin(progress, "place")
	_set_decks(result, opts)
	var on_land: bool = surface.loaded and surface.fits(catalogue)
	if on_land:
		LayoutLand.set_land(result.layout, surface.height_at)
	_end(result, progress, "place", "place_ms", at,
		{"on_land": on_land, "note": "" if on_land else "the land was not made for this map; the rooms stay flat"})
	_lay_out(result, opts, true)
	# Where the ways into the spaces entered by a way up or down stand, worked out here rather than in commit()'s
	# frame on the main thread (about 860 ms of it on adra.xml): last, once the ground's input is made on the pool and
	# waited for, since nothing moves in the layout after this until commit() seats the spaces. It asks resolve() and
	# fills the overlay's own caches, which nothing on the pool reads. warm() again costs nothing once warmed, and
	# warms a caller on the main thread (tests, tools).
	if opts.prepare_vertical:
		warm()
		at = _begin(progress, "seat")
		result.vertical = Storeys.prepare_vertical(catalogue, overlay)
		_end(result, progress, "seat", "seat_ms", at, {"done": (result.vertical.get("seating", []) as Array).size()})
	# The bake's edge table (EdgeWays.use_baked(): edges.json.gz, every side of every room), read here on the pool and held on
	# the layout commit() makes the catalogue's. Before, the first room the window built read it in its frame on the main
	# thread: 5 s on the test machine, the 7.5 s frame of the user's start on Windows (PERF.54). EdgeWays.of() keeps it on
	# result.layout for this catalogue and overlay, which are the ones the window asks it with (Options.edges_read).
	if opts.edges_read.is_valid():
		at = _begin(progress, "edges")
		var edges_held: bool = bool(opts.edges_read.call(catalogue, result.layout, overlay))
		if opts.land_prep.is_valid():
			var made: Variant = opts.land_prep.call(catalogue, result.layout, overlay, result.surface)
			result.land_pictures = made if made is Dictionary else {}
		_end(result, progress, "edges", "edges_ms", at, {"note": "" if edges_held else "no baked edge table"})
	result.timings["total_ms"] = _ms_since(started)
	return result

## Whether load() parses each map once for the process: in tests only (tests/test_support.gd sets
## INDEMMA_SHARE_PARSE=1). The parse is ~7 s of a load's ~22 s on adra.xml; the shared runner runs many map tests in
## one Godot, and found_equivalence_smoke alone loads the map seven times.
static func shared_parse() -> bool:
	return OS.get_environment("INDEMMA_SHARE_PARSE") == "1"

## The maps parsed in this process (shared_parse()): path -> {"stamp", "catalogue"}. The catalogue's rooms are made
## read only, so a test that would change them fails at once instead of handing the change to the next load.
static var _parsed: Dictionary = {}
static var _parsed_lock := Mutex.new()

## The file's identity for _parsed: its modification time and size.
static func _stamp(path: String) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	return "" if file == null else "%d|%d" % [FileAccess.get_modified_time(path), file.get_length()]

static func _parsed_once(path: String) -> MapCatalogue:
	_parsed_lock.lock()
	var kept: Dictionary = _parsed.get(path, {})
	_parsed_lock.unlock()
	if kept.is_empty() or str(kept["stamp"]) != _stamp(path):
		return null
	return kept["catalogue"]

static func _keep_parsed(path: String, catalogue: MapCatalogue) -> void:
	var stamp: String = _stamp(path)
	if stamp.is_empty():
		return
	for room: Dictionary in catalogue.rooms.values():
		_read_only(room)
	catalogue.rooms.make_read_only()
	catalogue.cells.make_read_only()
	catalogue.server_ids.make_read_only()
	_parsed_lock.lock()
	_parsed[path] = {"stamp": stamp, "catalogue": catalogue}
	_parsed_lock.unlock()

static func _read_only(value: Variant) -> void:
	if value is Dictionary:
		for inner: Variant in (value as Dictionary).values():
			_read_only(inner)
		(value as Dictionary).make_read_only()
	elif value is Array:
		for inner: Variant in value as Array:
			_read_only(inner)
		(value as Array).make_read_only()

## Lays `catalogue` out again for `overlay` on a new layout, the catalogue's own left as it is while this runs: what a
## change of the overlay on disk or an edit asks for. Any thread. commit() makes it the catalogue's.
static func relayout(catalogue: MapCatalogue, overlay: MapOverlay, opts: Options = null) -> LayoutResult:
	if opts == null:
		opts = Options.new()
	var started: int = Time.get_ticks_usec()
	var progress: StartupMonitor = opts.progress
	var old: MapLayout = opts.share_from if opts.share_from != null else catalogue.layout
	var result := LayoutResult.new()
	result.catalogue = catalogue
	result.overlay = overlay
	# This job's thread owns the overlay's memos while it runs; commit() gives them back to the main thread (ARCH.27 S2).
	overlay.claim()
	# the skies this overlay states, before any stage asks PlaceFloor (FIX.266; load() sets them after reading the overlay)
	catalogue.open_skies = overlay.open_skies()
	catalogue.house_floors = overlay.house_models(catalogue)   # a house model's room stands on the land, levelled under it (FIX.668)
	catalogue.rock_floors = overlay.rock_floors()   # walls stated natural rock: a cavern's floor (PlaceFloor, FIX.537)
	drop_no_exits(catalogue, no_exits_of(overlay))   # the ways a hand says the map lists wrongly (MAPEDIT.888)
	result.layout = MapLayout.new(catalogue)
	result.layout.plan_ledges = opts.plan_ledges
	result.surface = opts.surface
	# What the old layout worked out once and never changes, and its counts of changes carried on, so that whatever
	# keeps something of a layout sees this one as newer.
	result.layout.share_caches(old)
	result.layout.story = old.story if old != null else null
	var at: int = _begin(progress, "place")
	var land: Callable = LayoutLand.land_sampler(old) if old != null else Callable()
	# Install the land without reading it under every room until the spaces have settled which rooms stand in it.
	# Identify decks before installing the sampler: set_decks() otherwise settles the entire map here, only for
	# apply_spaces() to settle it again after moving the rooms. No placement reads floors before that second pass.
	_set_decks(result, opts)
	if land.is_valid():
		LayoutLand.use_land(result.layout, land)
	_end(result, progress, "place", "place_ms", at, {"on_land": land.is_valid()})
	_lay_out(result, opts)
	# The ground's input, where the ground kept cannot be taken up to this layout a room at a time: told before
	# commit(), which the main thread's own look comes after (WorldTerrain.take_relayout()); where the two differ the
	# input is not used, or the ground is made on the main thread as before.
	if opts.ground_prep.is_valid():
		at = Time.get_ticks_usec()
		result.ground = opts.ground_prep.call(result)
		result.timings["ground_ms"] = _ms_since(at)
	# The ways into the spaces entered by a way up or down, worked out here as load() does rather than in commit()'s
	# frame (~525 ms of the reload's worst frame on adra.xml): for the new layout by name, since the catalogue's is still
	# the old one the main thread draws (package 1.12c). The caches this fills that the main thread shares are kept by
	# map or by layout behind their locks (MapLayout.prepare_vertical()).
	if opts.prepare_vertical:
		warm()
		at = _begin(progress, "seat")
		result.vertical = Storeys.prepare_vertical(catalogue, overlay, result.layout)
		_end(result, progress, "seat", "seat_ms", at, {"done": (result.vertical.get("seating", []) as Array).size()})
	result.timings["total_ms"] = _ms_since(started)
	return result

## Seats the spaces entered by a way up or down where their two ways meet (MapLayout.seat_vertical()), on the main
## thread, once the layout is the catalogue's: with the ways load() or relayout() worked out ahead (`result.vertical`) where they
## still hold, else asking RoomWays here. The map's maze rule is told the overlay it is laid out for (MazeRule.adopt()),
## which the presentation, holding the catalogue alone, could not tell it. Nothing on an error.
static func commit(result: LayoutResult) -> void:
	assert(Threads.main(), "LayoutPipeline.commit() runs on the main thread")
	if result == null or not result.error.is_empty() or result.layout == null:
		return
	if result.catalogue.layout != result.layout:
		result.catalogue.layout = result.layout
	# The memos are the main thread's again, emptied: the job's answers were merged on a layout that was not yet the catalogue's.
	result.overlay.claim()
	result.overlay.forget_resolved()
	if result.layout.data_cache != null:
		result.layout.data_cache.claim()
	result.layout.seat_vertical(result.catalogue, result.overlay, result.vertical)
	result.catalogue.maze.adopt(result.overlay)

## Makes, on the calling thread, the rule files that working out the ways (Options.prepare_vertical) would otherwise read on
## first use and then share with the main thread: RoomWays' and RoomProps'. Every word list is a RegEx made at class load
## (WordLists, RuleSettings, a static initializer), which needs no warming. MapExplorer.begin_load() and
## take_overlay_laid_out(), and the editor's relayout, call it on the main thread before they start their thread;
## after it they are only read, from any thread. Cheap once warm. What those rules fill as they
## are asked -- RoomWays' derived ways, RoomFacts' rooms climbed into, RoomSky's skies -- is kept by map behind a lock
## of its own.
static func warm() -> void:
	RoomWays.warm()
	RoomProps.warm()

## Where everything stands in a layout, as one SHA-256 of fingerprint_lines() (each line and a newline): every space (its
## parent, how it is drawn, its transform) and every room (its frame, its cell there, its floor and raising, whether it is a
## deck and over what water, and its transform in the world's frame), floats to a thousandth. The counts of changes
## (`version`) are left out, since a layout laid out again carries its predecessor's on. After commit() it is what the game draws.
static func fingerprint(result: LayoutResult) -> String:
	if result == null or result.layout == null:
		return ""
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	for line: String in fingerprint_lines(result):
		hashing.update((line + "\n").to_utf8_buffer())
	return hashing.finish().hex_encode()

## The lines fingerprint() hashes, the one definition of them (ARCH.30): a line `s|id|parent|display|transform` for each space
## in SpaceNesting's order, then a line `r|id|frame|cell|floor|raise|deck|deck water|transform` for each room by sorted id.
## `rename` (a Callable taking a space id and returning one; none is the identity) is passed every space id, a room's frame
## and a space's parent, for a caller that compares two layouts whose spaces are named differently (the found tool's
## step-5 check); a room's own id is left as it is. [] for a failed load.
static func fingerprint_lines(result: LayoutResult, rename: Callable = Callable()) -> PackedStringArray:
	var lines: PackedStringArray = []
	if result == null or result.layout == null:
		return lines
	var layout: MapLayout = result.layout
	var named: bool = rename.is_valid()
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		var parent: Variant = record.get("parent", "")
		lines.append("s|%s|%s|%s|%s" % [rename.call(str(id)) if named else id, rename.call(str(parent)) if named else parent,
			record.get("display", ""), transform_text(layout.frame_transform(id))])
	var rooms: Array = result.catalogue.rooms.keys()
	rooms.sort()
	for room: Variant in rooms:
		var id: String = str(room)
		var frame: Variant = layout.frame_of(id)
		lines.append("r|%s|%s|%s|%.3f|%.3f|%s|%.3f|%s" % [id, rename.call(str(frame)) if named else frame, layout.cell_of(id),
			layout.ground.room_floor(id), layout.ground.raise_of(id), layout.is_deck(id), layout.deck_water(id) if layout.is_deck(id) else 0.0,
			transform_text(RectIndex.room_transform(layout, id))])
	return lines

# --- The stages both share ------------------------------------------------------------------------------------------

## The bridges MMapper drew in their river's own cell, set at their banks (MapLayout.find_decks()): before the spaces,
## after the land where the layout already has it (relayout()), which set_decks() then reads again under the rooms.
## The rooms of water a deck may stand in are found.json's where it holds them for this map (Options.use_found,
## LayoutLand.stored_banks(), R.4 landing 5), else looked for over the whole map; which of them are decks is the
## overlay's props now, either way. And every room drawn as a bridge (MapLayout.set_bridges()), whose banks come to
## its deck.
static func _set_decks(result: LayoutResult, opts: Options) -> void:
	# Every bridge first (TODO FIX.84), whatever lies under it: set_decks() then reads the land under them all.
	result.layout.set_bridges(LayoutLand.bridges_among(result.catalogue, result.overlay))
	var banks: Variant = LayoutLand.stored_banks(result.catalogue, result.overlay) if opts.use_found else null
	if banks is Dictionary:
		result.layout.set_decks(LayoutLand.decks_among(result.catalogue, result.overlay, banks))
	else:
		result.layout.set_decks(LayoutLand.find_decks(result.layout, result.catalogue, result.overlay))

## The spaces, the raised rooms, the water and the check of the hand's changes, on `result.layout`, in that order;
## with `ground` (load()), the ground's input after them where Options.ground_prep asks for it, or beside the water and
## the checks with `opts.parallel`; skipped, and said so, where it does not.
static func _lay_out(result: LayoutResult, opts: Options, ground: bool = false) -> void:
	var progress: StartupMonitor = opts.progress
	var parallel: bool = opts.parallel and FanOut.may_fan_out()
	var catalogue: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	var layout: MapLayout = result.layout
	# The local spaces the rules find on the whole map, with the overlay's hand over them: read from found.json where
	# it was made from this map and the overlay states what it was made with, else worked out by the rules (once per
	# map and kept), for the whole map or for the area a hand's statement reaches (SpaceRulesLoad.for_load(),
	# docs/current/map-knowledge.md, "The found layer"). Where found.json does not hold for this map, or was made by other rules, the
	# load says so.
	if layout.story == null and opts.apply_story:
		layout.story = HeightStory.read()      # heights.json (the bake's storeys), for HeightStory.settle_storeys() and the room panel
	var at: int = _begin(progress, "spaces")
	var rules: SpaceRules = opts.rules
	if rules == null:
		rules = SpaceRulesLoad.for_load(catalogue, overlay, opts.use_rules_cache, opts.live_edits) if opts.use_found \
			else SpaceRulesLoad.derive(catalogue, overlay, opts.use_rules_cache)
	result.rules = rules
	if bool(rules.found_state.get("warn", false)):
		push_warning("found.json: %s" % SpaceRulesLoad.joined([str(rules.found_state["state"]), str(rules.found_state["why"])]))
	# The rule's moves (L-4's detached groups, L-2's rivers under their bridges) from found.json where it holds them
	# for this map, these spaces and the hand's positions as it was made with (RoomPositions.stored_moves(), R.4
	# landing 5); else the rule works them out in apply_spaces(), as before.
	var moves: Dictionary = RoomPositions.stored_moves(catalogue, overlay, rules, opts.live_edits) if opts.use_found and opts.hand_spaces \
		else {"state": "computed", "why": "found.json not read", "warn": false}
	if bool(moves.get("warn", false)) and not bool(rules.found_state.get("warn", false)):
		push_warning("found.json, the rule's moves: %s; %s" % [moves["state"], moves["why"]])
	layout.found_moves = {"detached": moves["detached"], "under": moves["under"]} if moves["state"] == "stored" else {}
	result.moves = {"state": moves["state"], "why": moves["why"]}
	# The answers of the placement searches (each space's fit beside its anchor; a way's spots are the way records', never
	# stored here) from found.json where it holds them for this map, these moves and every statement of the layers as it
	# was made with (FoundLayer.stored_placements(), R.4 landing 6); else the searches run, as before.
	var placed: Dictionary = FoundLayer.stored_placements(overlay, moves, opts.live_edits, FoundLayer.bound_land(opts.found_land, catalogue) if not opts.found_land.is_empty() else {}) if opts.use_found and opts.hand_spaces and not opts.search_placements \
		else {"state": "computed", "why": "found.json not read", "warn": false}
	if bool(placed.get("warn", false)) and not bool(moves.get("warn", false)) and not bool(rules.found_state.get("warn", false)):
		push_warning("found.json, the placements: %s; %s" % [placed["state"], placed["why"]])
	layout.found_placed = {"fits": placed["fits"]} if placed["state"] == "stored" else {}
	result.placed = {"state": placed["state"], "why": placed["why"]}
	if opts.hand_spaces:
		layout.apply_spaces(overlay.spaces(), rules, overlay.room_positions())
	else:
		layout.apply_spaces({}, rules, {})
	# The rooms of steep country the overlay draws as mild miniatures (TODO R.2 L4-B): their contents' scale, after the
	# spaces, which empty the scales and say which rooms are a space's, and before the raised rooms read the scales.
	ReliefScale.apply(layout, overlay)
	# The hand's positions applied over a base that moved since the hand was made (TODO 2.22): noted, not dropped.
	result.base_moved = layout.places.base_moved.duplicate()
	result.timings["rules_ms"] = roundi(rules.elapsed_ms)
	_end(result, progress, "spaces", "spaces_ms", at,
		{"source": rules.source, "done": rules.entries.size(), "rules_ms": snappedf(rules.elapsed_ms, 0.1), "moves": moves["state"],
			"placed": placed["state"],
			"note": "" if rules.found_state.is_empty() else "%s%s" % [rules.found_state["state"],
				"" if str(rules.found_state["why"]).is_empty() else ": " + str(rules.found_state["why"])]})
	# The rooms a way up or down joins to the room beside them, raised off their level in the spaces' frames: after
	# the spaces, whose frames the solve reads. None of the world's frame is raised (height-field step 2b, SPEC section 2):
	# its heights are the grid's and heights.json's; solve() leaves its pairs to the bake.
	at = _begin(progress, "elevation")
	GroundHeight.write_elevation(layout, SpaceElevation.solve(catalogue, overlay, layout, parallel))
	_end(result, progress, "elevation", "elevation_ms", at, {})
	# The exits drawn as trodden paths instead of lines (PathRules, docs/current/ground-and-ways.md, "Trodden paths"): after the spaces, the rivers
	# under their bridges and the raised rooms, whose cells and floors it reads, and before the ground's input, which
	# will draw them. Timed (paths_ms) but not a stage of the monitor's.
	at = Time.get_ticks_usec()
	PathRules.find_all(layout, catalogue, overlay, result.surface)
	result.timings["paths_ms"] = _ms_since(at)
	# The ground's input (the roads' offsets of level 0), from the layout as laid out: nothing here moves a room of the
	# world's level 0 after this, commit()'s seat_vertical() included (tests/road_facts_smoke.gd). It reads the layout,
	# the catalogue and the overlay's data only (no lazily made table, no meta, no resolve()), as the water does; the
	# water writes nothing of them but its own meta, under WaterFlow's lock, and the checks' resolve() writes only its
	# own caches, never the data. So it runs beside them, on the pool.
	var preparing: int = -1
	var prepared: Dictionary = {}
	if ground and parallel and opts.ground_prep.is_valid():
		# A result of its own holding only what the ground reads, so that the pool never reads the one this thread
		# writes meanwhile (the checks' stale and dead, the timings).
		var shell := LayoutResult.new()
		shell.catalogue = catalogue
		shell.layout = layout
		shell.overlay = overlay
		# The ground's way through the shared code run once here first (Options.ground_warm, godot#124010).
		if opts.ground_warm.is_valid():
			opts.ground_warm.call(catalogue, layout, overlay)
		preparing = Workers.start(LayoutPipeline._prepare_ground.bind(opts.ground_prep, shell, prepared), null, true,
			"LayoutPipeline ground")
	# Which way the water runs in every room of it, here where it costs no frame, kept on the layout.
	at = _begin(progress, "water")
	WaterFlow.give_paces(layout, WaterFlow.paces(catalogue, overlay))
	WaterFlow.field(catalogue, layout)
	_end(result, progress, "water", "water_ms", at, {})
	_check(result, opts)
	if not ground:
		return
	if not opts.ground_prep.is_valid():
		if progress != null:
			progress.skip("ground", "not asked for")
		return
	at = _begin(progress, "ground")
	if preparing >= 0:
		WorkerThreadPool.wait_for_task_completion(preparing)
		result.ground = prepared.get("ground", null)
	else:
		result.ground = opts.ground_prep.call(result)
	var stats: Variant = result.ground.get("stats") if result.ground != null else null
	var told: Dictionary = (stats as Dictionary).duplicate() if stats is Dictionary else {}
	told["done"] = int(told.get("rooms", 0))
	_end(result, progress, "ground", "ground_ms", at, told)
	if preparing >= 0:
		# Its own time on the pool; what it held the load up by is the stage's own in the monitor.
		result.timings["ground_ms"] = int(prepared.get("ms", 0))

## The check of the hand's changes and positions (the "edits" stage), where asked for.
static func _check(result: LayoutResult, opts: Options) -> void:
	var progress: StartupMonitor = opts.progress
	var catalogue: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	var layout: MapLayout = result.layout
	if not opts.check_edits:
		if progress != null:
			progress.skip("edits", "not asked for")
		return
	# Whether the hand's changes still name what they were made to: it reads the words of every room with a
	# fingerprinted change, which is why it is done here and not on the main thread.
	var at: int = _begin(progress, "edits")
	result.stale = overlay.check_edits(catalogue)
	# And whether the hand's positions still stand where they were made: one line when some do not.
	result.dead = overlay.dead_positions(layout)
	if not result.dead.is_empty():
		print(RoomPositions.dead_notice(result.dead))
	_end(result, progress, "edits", "edits_ms", at, {"stale": result.stale.size(), "dead_positions": result.dead.size(),
		"base_moved": result.base_moved.size()})

# --- The work on the pool -------------------------------------------------------------------------------------------

## The land read on a pool thread beside the map's chunks (load()): into `into`, the surface made for it, whether it
## read and how long it took.
static func _read_land(into: Dictionary) -> void:
	var started: int = Time.get_ticks_usec()
	var surface: WorldSurfaceScript = into["surface"]
	into["loaded"] = surface.load_file()
	into["ms"] = _ms_since(started)

## The ground's input on a pool thread beside the water (_lay_out()): Options.ground_prep (GroundModel.prepare()) of
## `shell`, a result holding the laid-out catalogue, layout and overlay only, which it reads as data (the overlay's as
## it stands, not resolve()), with how long it took, into `into`.
static func _prepare_ground(prep: Callable, shell: LayoutResult, into: Dictionary) -> void:
	var started: int = Time.get_ticks_usec()
	into["ground"] = prep.call(shell)
	into["ms"] = _ms_since(started)

# --- Progress and timings -------------------------------------------------------------------------------------------

## A stage starts: told to the progress sink where there is one. Returns the clock, for _end().
static func _begin(progress: StartupMonitor, id: String) -> int:
	Prof.begin("load." + id)   # Tracy, when profiling (src/shared/core/prof.gd)
	if progress != null:
		progress.begin(id)
	return Time.get_ticks_usec()

## A stage ends: its time in `timings` under `key`, and the sink told with `extra`, as the loader tells it.
static func _end(result: LayoutResult, progress: StartupMonitor, id: String, key: String, started: int, extra: Dictionary) -> void:
	result.timings[key] = _ms_since(started)
	Prof.end("load." + id)
	if progress != null:
		progress.end(id, extra)

## The load failed in stage `id`: the result says why, and so does the sink, which stops every stage after it.
static func _failed(result: LayoutResult, progress: StartupMonitor, id: String, why: String) -> LayoutResult:
	result.error = why
	Prof.end("load." + id)
	if progress != null:
		progress.fail(id, why)
	return result

static func _ms_since(started: int) -> int:
	return roundi((Time.get_ticks_usec() - started) / 1000.0)

static func transform_text(transform: Transform3D) -> String:
	var o: Vector3 = transform.origin
	var b: Basis = transform.basis
	return "%.3f,%.3f,%.3f;%.3f,%.3f,%.3f;%.3f,%.3f,%.3f;%.3f,%.3f,%.3f" % [o.x, o.y, o.z, b.x.x, b.x.y, b.x.z,
		b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z]

# A way the map lists that the game does not have: a broken mapping's UNMAPPED exit MMapper kept (MAPEDIT.888, the user,
# 2026-11-16: "actually override - there is NO exit down here. This is a result of broken mapping."). A room's overlay
# `no_exits` says it by hand, {direction: evidence}, a direction and why (OverlaySchema field "no_exits", valid_no_exits()); LayoutPipeline
# takes those ways out of their rooms (drop_no_exits()) right after the overlay is read, before anything reads a room's exits, so the
# stair, the NOT MAPPED arrow, the minimap and the layout all go without them.

const NO_EXIT_DIRECTIONS: Array[String] = ["north", "south", "east", "west", "up", "down"]

## Whether `value` is a valid `no_exits`: a non-empty dictionary of directions to the evidence (a string) for each.
static func valid_no_exits(value: Variant) -> bool:
	if not value is Dictionary or (value as Dictionary).is_empty():
		return false
	for direction: Variant in value:
		if not direction in NO_EXIT_DIRECTIONS or not value[direction] is String:
			return false
	return true

## The ways `overlay`'s merged room entries take out, by room id as the overlay keys its rooms: {id: [direction]}.
static func no_exits_of(overlay: MapOverlay) -> Dictionary:
	var result: Dictionary = {}
	var rooms: Dictionary = overlay.rooms()
	for id: Variant in rooms:
		var entry: Variant = rooms[id]
		if entry is Dictionary and (entry as Dictionary).get("no_exits") is Dictionary:
			result[str(id)] = ((entry as Dictionary)["no_exits"] as Dictionary).keys()
	return result

## Takes the ways `dropped` names ({room id: [direction]}, no_exits_of()) out of `catalogue`'s rooms; a room the map lacks is passed over.
## The parsed rooms are never changed in place: they may be shared (sibling() catalogues; the read-only parse a test run keeps,
## shared_parse(), FIX.590), so a room that loses a way is a copy, in a rooms table of the catalogue's own (and its layout's, when
## the layout reads the same table); a catalogue with nothing to drop keeps its table.
static func drop_no_exits(catalogue: MapCatalogue, dropped: Dictionary) -> void:
	var changed: Dictionary[String, Dictionary] = {}
	for id: Variant in dropped:
		var key: String = str(id)
		if not catalogue.rooms.has(key):
			continue
		var room: Dictionary = catalogue.rooms[key]
		var exits: Dictionary = room.get("exits", {})
		var kept: Dictionary = exits.duplicate()
		for direction: Variant in dropped[id]:
			kept.erase(str(direction))
		if kept.size() == exits.size():
			continue
		var copy: Dictionary = room.duplicate()
		copy["exits"] = kept
		changed[key] = copy
	if changed.is_empty():
		return
	var old: Dictionary[String, Dictionary] = catalogue.rooms
	var rooms: Dictionary[String, Dictionary] = old.duplicate()
	rooms.merge(changed, true)
	catalogue.rooms = rooms
	if catalogue.layout != null and is_same(catalogue.layout.rooms, old):
		catalogue.layout.rooms = rooms
