# tier: map
extends "res://tests/test_support.gd"

# The room data cache (RoomDataCache, MapLayout.data_cache; on with "fast rooms", the default since 2026-10-10), on the
# real map. It sets the memo by hand, so the test switches the cache itself off (INDEMMA_ROOM_DATA_CACHE=0):
#
#   ./run.sh --headless --script tests/room_data_cache_smoke.gd -- --map=$(tools/store_paths.py map)
#
#   - same: rooms of Bree (117089) and of the Old Forest (3162, its bands) built with the memo off, on and empty (cold),
#     and on and filled (warm) are the same room (tools/room_fingerprint.gd's fingerprint);
#   - layout: an edit in place (the layout's counts of changes) forgets everything, and a layout made again carries
#     its own, empty memo;
#   - overlay: forget_resolved() (every edit through the overlay) and another overlay forget everything;
#   - secret: with Discovery on, a secret door found forgets everything, and the side's boundary read through the memo
#     after it is the boundary worked out afresh; with the mode off a room entered keeps the memo;
#   - cap: no more than RoomDataCache.MOST answers are ever held.

const MapSource = preload("res://tests/map_source.gd")
const RoomFingerprint = preload("res://tools/room_fingerprint.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
const VIEWS: Array[String] = ["local:117089", "local:3162"]
const ROOMS: int = 15

var failed: bool = false
var app: Node3D

func run() -> void:
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		skip("no map")
		return
	var own: String = OS.get_environment("INDEMMA_ROOM_DATA_CACHE")
	OS.unset_environment("INDEMMA_ROOM_DATA_CACHE")
	check(RoomDataCache.wanted() == FastRooms.wanted(), "with no switch of its own the cache follows fast rooms")
	OS.set_environment("INDEMMA_ROOM_DATA_CACHE", "0")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.initial_reference = VIEWS[0]
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	check(catalogue.layout.data_cache == null, "switched off: the layout carries no memo")
	for reference: String in VIEWS:
		await same(reference)
	var memo := RoomDataCache.new()
	catalogue.layout.data_cache = memo
	layout_and_overlay(catalogue, memo)
	secret(catalogue, memo)
	cap(catalogue, memo)
	catalogue.layout.data_cache = null
	if own.is_empty():
		OS.unset_environment("INDEMMA_ROOM_DATA_CACHE")
	else:
		OS.set_environment("INDEMMA_ROOM_DATA_CACHE", own)
	end_test(1 if failed else 0)

func settle_scene(window: MapWindow) -> void:
	var quiet: int = 0
	var begun: int = Time.get_ticks_msec()
	while quiet < 30 and Time.get_ticks_msec() - begun < 60000:
		await process_frame
		quiet = quiet + 1 if window.pending.is_empty() and window.retiring.is_empty() else 0

func print_of(window: MapWindow, room: String) -> String:
	window.rebuild_rooms([room])
	var built: MapRoomView = window.views.get(room)
	return "\n".join(RoomFingerprint.fingerprint(built)) if built != null else "none"

func same(reference: String) -> void:
	var id: String = app.navigator.resolve_reference(reference)
	if str(app.body_view.current) != id:
		app.navigator.confirm_room(id, true)
	var window: MapWindow = app.window
	await settle_scene(window)
	window.set_process(false)
	var ids: Array = window.views.keys()
	ids.sort()
	ids = ids.slice(0, ROOMS)
	var layout: MapLayout = app.catalogue.layout
	var memo := RoomDataCache.new()
	var differ: PackedStringArray = []
	for room: String in ids:
		layout.data_cache = null
		var off: String = print_of(window, room)
		memo.clear()
		layout.data_cache = memo
		var cold: String = print_of(window, room)
		var warm: String = print_of(window, room)
		if cold != off or warm != off:
			differ.append(room)
		await process_frame
	layout.data_cache = null
	window.set_process(true)
	check(ids.size() == ROOMS and differ.is_empty(), "%s: %d rooms built alike off, cold and warm (%s differ; %d hits)"
		% [reference, ids.size(), ", ".join(differ), memo.hits])

func fill(catalogue: MapCatalogue, memo: RoomDataCache, ids: Array) -> void:
	for room: String in ids:
		# What a room's build reads most; resolve() is the overlay's own memo's (FIX.126), so the
		# three reads leave this one boundary and relief an answer, two a room.
		app.overlay.resolve(catalogue, room)
		MapPresentation.boundary(catalogue, app.overlay, room, 0)
		TerrainFacts.relief_of(catalogue, room)
	check(memo.entries() >= ids.size() * 2, "filled: %d answers" % memo.entries())

func layout_and_overlay(catalogue: MapCatalogue, memo: RoomDataCache) -> void:
	var ids: Array = app.window.views.keys().slice(0, 10)
	fill(catalogue, memo, ids)
	var clears: int = memo.clears
	MapPresentation.is_indoor(catalogue, app.overlay, str(ids[0]))
	check(memo.clears == clears and memo.entries() > ids.size(), "nothing moved: the memo keeps")
	catalogue.layout.version += 1
	MapPresentation.is_indoor(catalogue, app.overlay, str(ids[0]))
	check(memo.clears == clears + 1 and memo.entries() < ids.size(), "an edit in place (the layout's version) forgets everything")
	catalogue.layout.version -= 1
	OS.set_environment("INDEMMA_ROOM_DATA_CACHE", "1")
	var again := MapLayout.new(catalogue)
	OS.set_environment("INDEMMA_ROOM_DATA_CACHE", "0")
	check(again.data_cache != null and again.data_cache != memo and again.data_cache.entries() == 0,
		"a layout made again carries its own, empty memo")
	fill(catalogue, memo, ids)
	clears = memo.clears
	app.overlay.forget_resolved()
	MapPresentation.is_indoor(catalogue, app.overlay, str(ids[0]))
	check(memo.clears == clears + 1 and memo.entries() < ids.size(), "the overlay's forget_resolved() forgets everything")
	fill(catalogue, memo, ids)
	clears = memo.clears
	var other: MapOverlay = app.overlay.snapshot()
	MapPresentation.is_indoor(catalogue, other, str(ids[0]))
	check(memo.clears == clears + 1, "another overlay forgets everything")

func secret(catalogue: MapCatalogue, memo: RoomDataCache) -> void:
	var room: String = ""
	var side: int = -1
	for id: String in catalogue.rooms:
		var exits: Dictionary = catalogue.rooms[id]["exits"]
		for k: int in range(4):
			if MapPresentation.secret_door(exits.get(Grid.SIDES[k], {})):
				room = id
				side = k
				break
		if side >= 0:
			break
	check(side >= 0, "a room with a secret door on a side: %s" % room)
	if side < 0:
		return
	var discovery: DiscoveryPolicy = catalogue.discovery
	# The mode off: a room entered moves nothing the memo reads.
	MapPresentation.boundary(catalogue, app.overlay, room, side)
	var clears: int = memo.clears
	discovery.visit(room)
	MapPresentation.boundary(catalogue, app.overlay, room, side)
	check(memo.clears == clears, "Discovery off: a room entered keeps the memo")
	discovery.visited.erase(room)
	discovery.enabled = true
	discovery.map_revision += 1
	var hidden: Dictionary = MapPresentation.boundary(catalogue, app.overlay, room, side)
	clears = memo.clears
	discovery.learn(room, Grid.SIDES[side])
	var found: Dictionary = MapPresentation.boundary(catalogue, app.overlay, room, side)
	var fresh: Dictionary = MapPresentation._boundary_body(catalogue, app.overlay, room, side)
	check(memo.clears == clears + 1, "Discovery on: a secret door found forgets everything")
	check(str(found) == str(fresh), "the side's boundary after the find is the one worked out afresh (%s -> %s)"
		% [str(hidden.get("kind", "")), str(found.get("kind", ""))])
	(discovery.secrets as Dictionary).erase(room)
	discovery.enabled = false
	discovery.map_revision += 1
	discovery._exits.clear()

func cap(catalogue: MapCatalogue, memo: RoomDataCache) -> void:
	memo.clear()
	var clears: int = memo.clears
	var most: int = 0
	var asked: int = 0
	for id: String in catalogue.rooms:
		MapElevation.by_cell(catalogue.layout, id)
		most = maxi(most, memo.entries())
		asked += 1
		if asked > RoomDataCache.MOST + 100:
			break
	check(most <= RoomDataCache.MOST + 1 and memo.clears == clears + 1,
		"the cap: %d asked, at most %d held, forgotten %d time(s)" % [asked, most, memo.clears - clears])
