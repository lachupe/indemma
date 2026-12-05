# tier: nightly
extends "res://tests/test_support.gd"

# The window's spaces by index, and what a step and the first-person view cost (TODO P.8, docs/current/world-streaming.md, "The window").
#
#   ./run.sh --headless --script tests/spaces_index_smoke.gd -- --map=/path/to/arda.xml [--rooms=117089,6244] [--steps=30]
#
# On the map given, laid out as the game lays it out, in the game's own scene: from each start room (Bree's Old East
# Road, and the Great East Road in open country) a walk of real exits, and at every step the spaces the window stands
# for the rooms it holds (LocalSpaces.held_spaces(), read from MapLayout.spaces_held_by()) are the ones a walk of every
# space of its frame finds, in the same order -- the walk sync_spaces() made before the index, kept here as the
# reference -- and again for the same windows with Discovery mode on, where only some of the rooms walked are known.
# Then the first-person view in Bree: the ceilings over the rooms round the body are there in the toggle's frame, the
# rest a few frames later, all of them hidden again off it. It prints `TIMING` lines: the step, the walk against the
# index, the sync as a whole, a model built for a space entering the window (LocalSpaceRoot.configure()) and the
# toggle; times are the machine's and not checked.

const MapSource = preload("res://tests/map_source.gd")
const MapElevationScript = preload("res://src/shared/map/height/map_elevation.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

const DIRECTIONS: Array[String] = ["north", "east", "south", "west", "up", "down"]

var failed: bool = false
var app: Node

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
	if "--survey" in OS.get_cmdline_user_args():
		survey(catalogue, window)
	discovery_checks(catalogue, window, windows)
	# On the road in Bree, and indoors there (the Chief of Bree's Office, 117700), where the rooms round the body
	# are roofed.
	for room: String in argument("eyes", starts[0] + ",117700").split(",", false):
		await first_person_checks(window, room)
	if not failed:
		print("PASS: the window's spaces by index are the walk's, over the walks and with Discovery mode on; ceilings near first")
	end_test(1 if failed else 0)

## The loader thread's work, as MapExplorer.begin_load() does it (and tools/perf_probe.gd after it).
func lay_out(path: String) -> Dictionary:
	var map_data := MapCatalogue.new()
	if not map_data.load_map(path):
		return {"error": map_data.error}
	var visuals := MapOverlay.new()
	visuals.seeding = RoomSeeding.seeded_items
	if not OverlayIO.load_files(visuals, MapSource.layers(), map_data, not MapSource.OVERLAY.is_empty()):
		return {"error": visuals.error}
	var surface := WorldSurfaceScript.new()
	surface.load_file()
	map_data.layout.set_bridges(LayoutLand.bridges_among(map_data, visuals))
	map_data.layout.set_decks(LayoutLand.find_decks(map_data.layout, map_data, visuals))
	if surface.loaded and surface.fits(map_data):
		LayoutLand.set_land(map_data.layout, surface.height_at)
	var rules: SpaceRules = SpaceRulesLoad.derive(map_data, visuals)
	LayoutSpaces.apply_spaces(map_data.layout, visuals.spaces(), rules, visuals.room_positions())
	LayoutLand.apply_elevation(map_data.layout, SpaceElevation.solve(map_data, visuals))
	WaterFlow.field(map_data)
	return {"catalogue": map_data, "overlay": visuals, "map_path": path, "overlay_path": MapSource.OVERLAY,
		"stale": visuals.check_edits(map_data), "dead_positions": visuals.dead_positions(map_data.layout), "surface": surface}

## The spaces a window drawing `frame` stands for the rooms it holds, found as sync_spaces() found them before the
## index (2026-09-30): every space of the frame, and down through each miniature the spaces nested in it, asked
## whether it is drawn and whether its anchor or, for a miniature, one of its rooms is held.
func walked_spaces(catalogue: MapCatalogue, frame: StringName, holding: Dictionary[String, bool]) -> Array[StringName]:
	var layout: MapLayout = catalogue.layout
	var policy: DiscoveryPolicy = catalogue.discovery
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
		var held: bool = holding.has(SpaceEntries.front_room(record))
		# Or a room outside any of its Portals (FEAT.105, A11).
		for portal: Dictionary in layout.portals_of(space):
			held = held or holding.has(str(portal["room"]))
		if not held and miniature and SpaceEntries.front_stair(record).is_empty():
			for room: String in SpaceNesting.members_of(layout, space):
				if holding.has(room):
					held = true
					break
		if not held:
			continue
		wanted[space] = true
		found.append(space)
	return found

## The spaces a step left to the window's frames (LocalSpaces.spaces_waiting); none on a commit before them.
func waiting_of(window: MapWindow) -> Array:
	var waiting: Variant = window.local_spaces.get("spaces_waiting")
	return waiting if waiting is Array else []

func holding_of(window: MapWindow) -> Dictionary[String, bool]:
	var holding: Dictionary[String, bool] = {}
	for id: String in window.desired:
		holding[id] = true
	return holding

## Walks `steps` real exits from where the body stands, preferring rooms not walked yet and straight on, and at each
## step checks the index against the walk and times the step, the two, the sync and each model built.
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
		# The window's own frames, as the game runs them: a space left waiting by the step stands by the end of the
		# frame that builds the first room of the window holding it, never later.
		var frames: int = 0
		while frames < 600 and (not window.pending.is_empty() or not waiting_of(window).is_empty()):
			at = Time.get_ticks_usec()
			window._process(0.016)
			stream_ms.append(ms_since(at))
			frames += 1
			for space: StringName in waiting_of(window):
				var record: Dictionary = catalogue.layout.space(space)
				var rooms: Array[String] = [SpaceEntries.front_room(record)]
				if catalogue.layout.miniature_space(space):
					rooms.append_array(SpaceNesting.members_of(catalogue.layout, space))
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
			# And the window stands exactly those, besides the models at portals' other ways in.
			var standing: Array[StringName] = []
			for space: StringName in window.local_spaces.space_roots:
				if not str(space).contains("|"):
					standing.append(space)
			standing.sort()
			var sorted_held: Array[StringName] = held.duplicate()
			sorted_held.sort()
			check(standing == sorted_held, "At %s the window stands the spaces held: %s against %s" % [here, standing, sorted_held])
		at = Time.get_ticks_usec()
		window.local_spaces.sync_spaces(holding)
		sync_ms.append(ms_since(at))
		windows.append({"frame": window.active_frame, "holding": holding, "room": here})
		# What a model entering the window cost in the step: built again here, apart.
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
		for target: String in ExitRule.of_room(catalogue.rooms, here, direction):
			if not catalogue.mapped(target) or MapPresentation.is_deathtrap(catalogue, target):
				continue
			var score: int = int(visits.get(target, 0)) * 10 + (0 if direction == heading else 1) + (2 if direction in ["up", "down"] else 0)
			if score < best_score:
				best_score = score
				best = [direction, target]
	return best

## With --survey: a model built for every space of the world's frame, each the first time in this process, and the
## slowest named, with what they are drawn as.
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
			SpaceEntries.front_stair(record), model.cap != null]])
		window.remove_child(model)
		model.free()
	timing("survey_configure", times)
	slowest.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for entry: Array in slowest.slice(0, 15):
		print("TIMING survey %.2f ms %s" % entry)

## The same windows with Discovery mode on, half the rooms walked known: the index still gives the walk's spaces,
## now fewer of them. Then the mode off again.
func discovery_checks(catalogue: MapCatalogue, window: MapWindow, windows: Array[Dictionary]) -> void:
	if not window.local_spaces.has_method("held_spaces"):
		return
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	for index: int in range(0, windows.size(), 2):
		knowledge.record_visit(catalogue, str(windows[index]["room"]), "live")
	catalogue.discovery.configure(catalogue, knowledge.data, true)
	var fewer: int = 0
	for seen: Dictionary in windows:
		var holding: Dictionary[String, bool] = seen["holding"]
		var walked: Array[StringName] = walked_spaces(catalogue, seen["frame"], holding)
		var held: Array[StringName] = window.local_spaces.call("held_spaces", holding, seen["frame"])
		check(held == walked, "With Discovery mode on at %s the index gives the walk's spaces: %s against %s" % [seen["room"], held, walked])
		catalogue.discovery.enabled = false
		fewer += walked_spaces(catalogue, seen["frame"], holding).size() - walked.size()
		catalogue.discovery.enabled = true
	print("TIMING discovery: %d windows compared, %d spaces fewer drawn with the mode on" % [windows.size(), fewer])
	catalogue.discovery.configure(catalogue, knowledge.data, false)

## First person in Bree: the toggle's time and the ceilings'. The rooms round the body have theirs in the toggle's
## frame; the window's frames build the rest, nearest first; off again, every one is hidden.
func first_person_checks(window: MapWindow, start: String) -> void:
	check(bool(app.navigator.request_room(start, true)), "Back at %s" % start)
	window.build_all_pending()
	var at: int = Time.get_ticks_usec()
	window.set_view_regime(ViewRegime.EYES)
	var eyes_ms: float = ms_since(at)
	if "--eager" in OS.get_cmdline_user_args():
		# The toggle as it was: every ceiling of the window in its frame.
		at = Time.get_ticks_usec()
		window.roofing.set_ceilings(true)
		print("TIMING every ceiling at once at %s: %.2f ms" % [start, ms_since(at)])
	at = Time.get_ticks_usec()
	app.camera_controller.set_first_person(true)
	var toggle_ms: float = ms_since(at)
	var roofed: int = 0
	var built: int = 0
	for view: MapRoomView in window.views.values():
		if view.sky != RoomSky.OPEN:
			roofed += 1
			if view.ceiling != null and view.ceiling.visible:
				built += 1
	print("TIMING first person at %s: eyes %.2f ms, the toggle after them %.2f ms; %d of %d roofed rooms with a ceiling in its frame"
		% [start, eyes_ms, toggle_ms, built, roofed])
	var current: MapRoomView = window.views.get(str(app.get("body_view").current))
	check(current == null or current.sky == RoomSky.OPEN or (current.ceiling != null and current.ceiling.visible),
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
		if view.sky != RoomSky.OPEN:
			check(view.ceiling != null and view.ceiling.visible, "Room %s has its ceiling %d frames on" % [view.id, frames])
	app.camera_controller.set_first_person(false)
	for view: MapRoomView in window.views.values():
		check(view.ceiling == null or not view.ceiling.visible, "Room %s's ceiling is hidden off the first-person view" % view.id)
