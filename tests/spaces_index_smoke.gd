# tier: nightly
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const MapElevationScript = preload("res://tools/found_gd/ground/map_elevation.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

const DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]

var failed: bool = false
var app: Node
var reloads_waiting: int = 0

func _initialize() -> void: call_deferred("run")

func argument(name: String, fallback: String) -> String:
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("--%s=" % name):
			return word.trim_prefix("--%s=" % name)
	return fallback

func ms_since(started: int) -> float:
	return (Time.get_ticks_usec() - started) / 1000.0

func timing(key: String, values: Array[float]) -> void:
	if values.is_empty():
		print("TIMING %s n=0" % key)
		return
	var sorted: Array[float] = values.duplicate()
	sorted.sort()
	print("TIMING %s n=%d median=%.2f p90=%.2f max=%.2f ms" % [key, sorted.size(), sorted[sorted.size() / 2],
		sorted[mini(sorted.size() - 1, int(sorted.size() * 0.9))], sorted[-1]])

func run() -> void:
	OS.low_processor_usage_mode_sleep_usec = 0
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var result: Dictionary = lay_out(map_path)
	if result.has("error"):
		check(false, str(result["error"]))
		end_test(1)
		return
	var starts: PackedStringArray = argument("rooms", "117089,6244").split(",", false)
	app = load("res://scenes/world.tscn").instantiate()
	app.set("auto_load", false)
	app.set("persist_settings", false)
	root.add_child(app)
	current_scene = app
	await process_frame
	app.set("initial_reference", "local:" + starts[0])
	app.startup_watch.finish_load(result)
	var catalogue: MapCatalogue = result["catalogue"]
	var window: MapWindow = app.get("window")
	window.set_process(false)
	window.build_all_pending()
	var windows: Array[Dictionary] = []
	for index: int in range(starts.size()):
		if index > 0:
			check(bool(app.navigator.request_room(starts[index], true)), "The walk starts at %s" % starts[index])
			window.build_all_pending()
		await walk(catalogue, window, int(argument("steps", "30")), windows)
		await reloaded(window)
	if "--survey" in OS.get_cmdline_user_args():
		survey(catalogue, window)
	check(reloads_waiting > 0, "of the windows drawn again one at least leaves spaces to its frames")
	discovery_checks(catalogue, window, windows)
	for room: String in argument("eyes", starts[0] + ",117700").split(",", false):
		await first_person_checks(window, room)
	if not failed:
		print("PASS: the window's spaces by index are the walk's, over the walks and with Discovery mode on; ceilings near first")
	end_test(1 if failed else 0)

func lay_out(path: String) -> Dictionary:
	var map_data := MapCatalogue.new()
	if not map_data.load_map(path):
		return {"error": map_data.error}
	var visuals := MapOverlay.new()
	visuals.seeding = RoomSeeding.seeded_items
	if not OverlayMerge.load_files(visuals, MapSource.layers(), map_data, not MapSource.OVERLAY.is_empty()):
		return {"error": visuals.error}
	var surface := WorldSurfaceScript.new()
	surface.load_file()
	map_data.layout.set_bridges(LayoutLand.bridges_among(map_data, visuals))
	map_data.layout.set_decks(LayoutLand.find_decks(map_data.layout, map_data, visuals))
	if surface.loaded and MapBake.fits(surface, map_data):
		LayoutLand.set_land(map_data.layout, surface.height_at)
	var rules: SpaceRules = SpaceRulesLoad.derive(map_data, visuals)
	LayoutSpaces.apply_spaces(map_data.layout, visuals.spaces(), rules, OverlayPositions.room_positions(visuals))
	LayoutLand.apply_elevation(map_data.layout, SpaceElevation.solve(map_data, visuals))
	WaterFlow.field(map_data)
	return StartupWatch.load_result(map_data, visuals, path, MapSource.OVERLAY, surface)

func walked_spaces(catalogue: MapCatalogue, frame: StringName, holding: Dictionary[String, bool]) -> Array[StringName]:
	var layout: MapLayout = catalogue.layout
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var found: Array[StringName] = []
	var wanted: Dictionary[StringName, bool] = {}
	var queue: Array[StringName] = RectIndex.spaces_in(layout, frame)
	var head: int = 0
	while head < queue.size():
		var space: StringName = queue[head]
		head += 1
		if wanted.has(space):
			continue
		var miniature: bool = layout.miniature_space(space)
		if miniature:
			queue.append_array(RectIndex.spaces_in(layout, space))
		if not policy.space_streamed(catalogue, space):
			continue
		var record: Dictionary = layout.space(space)
		var held: bool = holding.has(SpaceSchema.front_room(record))
		for portal: Dictionary in layout.portals_of(space):
			held = held or holding.has(str(portal["room"]))
		if not held and miniature and SpaceSchema.front_stair(record).is_empty():
			for room: String in SpaceRead.members_of(layout, space):
				if holding.has(room):
					held = true
					break
		if not held and catalogue.discovering():
			held = TypedRead.arr(TypedRead.dict(HouseReach.places(catalogue), "rooms"), String(space)).any(func(room: String) -> bool: return holding.has(room))
		if not held:
			continue
		wanted[space] = true
		found.append(space)
	return found

func waiting_of(window: MapWindow) -> Array:
	var waiting: Variant = window.local_spaces.get("spaces_waiting")
	return waiting if waiting is Array else []

func holding_of(window: MapWindow) -> Dictionary[String, bool]:
	var holding: Dictionary[String, bool] = {}
	for id: String in window.desired:
		holding[id] = true
	return holding

func reloaded(window: MapWindow) -> void:
	var layout: MapLayout = window.catalogue.layout
	var stood: Array = window.local_spaces.space_roots.keys()
	stood.sort()
	var plans: Dictionary = BuildingIndex.in_use(window.catalogue)
	window.reload_visuals(true)
	check(is_same(BuildingIndex.in_use(window.catalogue), plans), "a window drawn again keeps the house plans of its map")
	reloads_waiting += waiting_of(window).size()
	for space: StringName in window.local_spaces.space_roots:
		check(str(space).contains("|") or SpaceSchema.front_room(layout.space(space)) == window.current
			or SpaceRead.within(layout, layout.space_of(window.current), space),
			"at %s a window drawn again leaves the space %s to its frames" % [window.current, space])
	window.build_all_pending()
	await process_frame
	var stands: Array = window.local_spaces.space_roots.keys()
	stands.sort()
	check(stands == stood, "at %s the window drawn again stands the spaces it stood: %s against %s" % [window.current, stands, stood])

func walk(catalogue: MapCatalogue, window: MapWindow, steps: int, windows: Array[Dictionary]) -> void:
	var here: String = str(app.get("body_view").current)
	var visits: Dictionary[String, int] = {here: 1}
	var heading: String = ""
	var step_ms: Array[float] = []
	var walk_ms: Array[float] = []
	var index_ms: Array[float] = []
	var sync_ms: Array[float] = []
	var configure_ms: Array[float] = []
	var entering_ms: Array[float] = []
	var stream_ms: Array[float] = []
	var indexed: bool = window.local_spaces.has_method("held_spaces")
	var compared: int = 0
	for step: int in range(steps):
		var next: Array = choose(catalogue, here, heading, visits)
		if next.is_empty():
			break
		var before: Dictionary = window.local_spaces.space_roots.duplicate()
		var at: int = Time.get_ticks_usec()
		var moved: bool = bool(app.navigator.request_room(next[1]))
		var spent: float = ms_since(at)
		if not moved:
			visits[next[1]] = 99
			continue
		step_ms.append(spent)
		heading = next[0]
		here = next[1]
		visits[here] = int(visits.get(here, 0)) + 1
		var frames: int = 0
		while frames < 600 and (not window.pending.is_empty() or not waiting_of(window).is_empty()):
			at = Time.get_ticks_usec()
			window._process(0.016)
			stream_ms.append(ms_since(at))
			frames += 1
			for space: StringName in waiting_of(window):
				var record: Dictionary = catalogue.layout.space(space)
				var rooms: Array[String] = [SpaceSchema.front_room(record)]
				if catalogue.layout.miniature_space(space):
					rooms.append_array(SpaceRead.members_of(catalogue.layout, space))
				for room: String in rooms:
					check(not window.views.has(room), "At %s the space %s waits after its room %s was built" % [here, space, room])
			await process_frame
		window.build_all_pending()
		var holding: Dictionary[String, bool] = holding_of(window)
		at = Time.get_ticks_usec()
		var walked: Array[StringName] = walked_spaces(catalogue, window.active_frame, holding)
		walk_ms.append(ms_since(at))
		if indexed:
			at = Time.get_ticks_usec()
			var held: Array[StringName] = window.local_spaces.call("held_spaces", holding)
			index_ms.append(ms_since(at))
			check(held == walked, "At %s the index gives the walk's spaces: %s against %s" % [here, held, walked])
			compared += 1
			var standing: Array[StringName] = []
			for space: StringName in window.local_spaces.space_roots:
				if not str(space).contains("|"):
					standing.append(space)
			standing.sort()
			var sorted_held: Array[StringName] = held.duplicate()
			for space: StringName in walked_spaces(catalogue, window.active_frame, window.far_rooms):
				if not catalogue.layout.miniature_space(space) and not sorted_held.has(space):
					sorted_held.append(space)
			sorted_held.sort()
			check(standing == sorted_held, "At %s the window stands the spaces held and those whose way in is in the far ring: %s against %s" % [here, standing, sorted_held])
		at = Time.get_ticks_usec()
		window.local_spaces.sync_spaces(holding)
		sync_ms.append(ms_since(at))
		windows.append({"frame": window.active_frame, "holding": holding, "room": here})
		var entered: Array[String] = []
		for space: StringName in window.local_spaces.space_roots:
			if before.has(space):
				continue
			entered.append(str(space))
		if not entered.is_empty():
			entering_ms.append(spent)
			print("TIMING step into %s: %.2f ms, entering %s" % [here, spent, entered])
		for space: StringName in window.local_spaces.space_roots:
			if before.has(space) or str(space).contains("|"):
				continue
			var model := LocalSpaceRoot.new()
			window.add_child(model)
			at = Time.get_ticks_usec()
			model.configure(catalogue, window.overlay, space, window.buildings, window.origin, window.active_frame)
			configure_ms.append(ms_since(at))
			window.remove_child(model)
			model.free()
		await process_frame
	print("TIMING walk from %s: %d steps, %d spaces in the frame %s, %d compared" % [str(windows[-1]["room"]) if not windows.is_empty() else "",
		step_ms.size(), RectIndex.spaces_in(catalogue.layout, window.active_frame).size(), window.active_frame, compared])
	timing("step", step_ms)
	timing("spaces_walk", walk_ms)
	timing("spaces_index", index_ms)
	timing("sync_spaces", sync_ms)
	timing("space_configure", configure_ms)
	timing("step_with_spaces_entering", entering_ms)
	timing("stream_frame", stream_ms)

func choose(catalogue: MapCatalogue, here: String, heading: String, visits: Dictionary[String, int]) -> Array:
	var best: Array = []
	var best_score: int = 1 << 30
	for direction: String in DIRECTIONS:
		for target: String in catalogue.room_table.leads(here, direction):
			if not catalogue.mapped(target) or MapPresentation.is_deathtrap(catalogue, target):
				continue
			var score: int = int(visits.get(target, 0)) * 10 + (0 if direction == heading else 1) + (2 if direction in ["up", "down"] else 0)
			if score < best_score:
				best_score = score
				best = [direction, target]
	return best

func survey(catalogue: MapCatalogue, window: MapWindow) -> void:
	var times: Array[float] = []
	var slowest: Array = []
	for space: StringName in RectIndex.spaces_in(catalogue.layout, MapLayout.WORLD):
		var model := LocalSpaceRoot.new()
		window.add_child(model)
		var at: int = Time.get_ticks_usec()
		model.configure(catalogue, window.overlay, space, window.buildings, window.origin, MapLayout.WORLD)
		var spent: float = ms_since(at)
		times.append(spent)
		var record: Dictionary = catalogue.layout.space(space)
		slowest.append([spent, "%s %s icon=%s way=%s cap=%s" % [space, record.get("display", ""), record.get("icon", ""),
			SpaceSchema.front_stair(record), model.cap != null]])
		window.remove_child(model)
		model.free()
	timing("survey_configure", times)
	slowest.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for entry: Array in slowest.slice(0, 15):
		print("TIMING survey %.2f ms %s" % entry)

func discovery_checks(catalogue: MapCatalogue, window: MapWindow, windows: Array[Dictionary]) -> void:
	if not window.local_spaces.has_method("held_spaces"):
		return
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	for index: int in range(0, windows.size(), 2):
		knowledge.record_visit(catalogue, str(windows[index]["room"]), "live")
	DiscoveryPolicy.of(catalogue).configure(catalogue, knowledge.data, true)
	var fewer: int = 0
	for seen: Dictionary in windows:
		var holding: Dictionary[String, bool] = seen["holding"]
		var walked: Array[StringName] = walked_spaces(catalogue, seen["frame"], holding)
		var held: Array[StringName] = window.local_spaces.call("held_spaces", holding, seen["frame"])
		check(held == walked, "With Discovery mode on at %s the index gives the walk's spaces: %s against %s" % [seen["room"], held, walked])
		DiscoveryPolicy.of(catalogue).enabled = false
		fewer += walked_spaces(catalogue, seen["frame"], holding).size() - walked.size()
		DiscoveryPolicy.of(catalogue).enabled = true
	print("TIMING discovery: %d windows compared, %d spaces fewer drawn with the mode on" % [windows.size(), fewer])
	DiscoveryPolicy.of(catalogue).configure(catalogue, knowledge.data, false)

func builds_ceiling(view: MapRoomView) -> bool:
	return view.sky != SkyRule.OPEN and not view.has_meta(CaveRoomField.SHELL)

func first_person_checks(window: MapWindow, start: String) -> void:
	check(bool(app.navigator.request_room(start, true)), "Back at %s" % start)
	window.build_all_pending()
	var at: int = Time.get_ticks_usec()
	window.set_view_regime(ViewRegime.EYES)
	var eyes_ms: float = ms_since(at)
	if "--eager" in OS.get_cmdline_user_args():
		at = Time.get_ticks_usec()
		window.roofing.set_ceilings(true)
		print("TIMING every ceiling at once at %s: %.2f ms" % [start, ms_since(at)])
	at = Time.get_ticks_usec()
	app.camera_controller.set_first_person(true)
	var toggle_ms: float = ms_since(at)
	var roofed: int = 0
	var built: int = 0
	for view: MapRoomView in window.views.values():
		if builds_ceiling(view):
			roofed += 1
			if view.ceiling != null and view.ceiling.visible:
				built += 1
	print("TIMING first person at %s: eyes %.2f ms, the toggle after them %.2f ms; %d of %d roofed rooms with a ceiling in its frame"
		% [start, eyes_ms, toggle_ms, built, roofed])
	var current: MapRoomView = window.views.get(str(app.get("body_view").current))
	check(current == null or not builds_ceiling(current) or (current.ceiling != null and current.ceiling.visible),
		"The room the body stands in has its ceiling in the toggle's frame")
	var frames: int = 0
	var frame_ms: Array[float] = []
	while frames < 600 and window.roofing.get("ceilings_pending") is Array and not (window.roofing.get("ceilings_pending") as Array).is_empty():
		at = Time.get_ticks_usec()
		var waiting: int = (window.roofing.get("ceilings_pending") as Array).size()
		window._process(0.016)
		frame_ms.append(ms_since(at))
		print("TIMING ceiling frame %d: %.2f ms, %d ceilings built, %d rooms waiting" % [frames, frame_ms[-1],
			waiting - (window.roofing.get("ceilings_pending") as Array).size(), window.pending.size()])
		frames += 1
		await process_frame
	timing("ceiling_frames", frame_ms)
	for view: MapRoomView in window.views.values():
		if builds_ceiling(view):
			check(view.ceiling != null and view.ceiling.visible, "Room %s has its ceiling %d frames on" % [view.id, frames])
	app.camera_controller.set_first_person(false)
	for view: MapRoomView in window.views.values():
		check(view.ceiling == null or not view.ceiling.visible, "Room %s's ceiling is hidden off the first-person view" % view.id)
