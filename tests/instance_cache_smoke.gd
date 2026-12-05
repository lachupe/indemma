# tier: map serial timeout=900
extends "res://tests/test_support.gd"

# The frames the window keeps built and hidden (MapWindow.cache, FrameCache; docs/current/world-streaming.md, "The frame cache"), in the
# game itself on the real map: "If you were in them, they are cached. Sometimes you flee in/out/in/out. This must NOT
# take ages." (the user). The map and the shipped overlay layers alone (MapSource), never data/world_overlay.json.
#
#   ./run.sh --headless --script tests/instance_cache_smoke.gd -- --map=$(tools/store_paths.py map)
#
# By counts and by MapWindowDigest.frame_digest():
#   - in and out of Bree ten times: after the first round no room is built, the same views are shown, the pass over
#     every room does not run, no room is asked for its walls, and the node count comes back;
#   - cached == fresh: the window's digest is that of a second window made at the same room, once a case in the map
#     tier (8 windows) and at all 24 states with --digest-all (some 6 s each; the nightly variant's). Each of the 24
#     stands for a state of its own -- the first way back, the tenth, a town, a miniature, a storey, the mode on;
#   - a nested visit (the world, Fornost, Minas Brethil, and out): no room built on either way out;
#   - a miniature walked in place (the Prancing Pony in Bree; a miniature of the world, world_miniature()): no room built on
#     a step back;
#   - a way up or down within a frame: the storey left is kept, and nothing is built coming back;
#   - far from the window kept of a frame (out of another instance, by its own door): it is not shown, and the
#     window built in its place is kept in its turn;
#   - bounded: with the budget set small by hand frames are evicted, least lately left first, the way out never, at
#     most 3 nodes freed a frame, and the node count comes back once everything is dropped;
#   - an overlay edit drops the frame it changed and keeps the others; a change that cannot be told by the frame
#     drops them all (FrameDiff);
#   - Discovery mode on: a room found while a frame was hidden shows right when the frame is shown again, and a
#     miniature's root follows the rooms drawn of it (FIX.12's drawn_signature).
#
# THE REACH (FEAT.37, 2026-10-15). The game builds ahead every room the body can reach within seconds (MapWindow's reach
# preload): some 1,300 rooms here, filled again after every drop of everything, which was two thirds of the test's
# 1,070 s. In the map tier the reach is the game's for the first case alone (in_and_out: the cache and the reach
# together, its node counts with what the reach holds) and SMALL_REACH seconds after it, so that the reach still builds
# ahead and keeps frames for the cases, but a few rooms. `--full-reach` keeps the game's throughout; the nightly variant
# instance_cache_smoke@full (tests/tiers.txt) runs `--digest-all --full-reach`, the test as it was. The step by the
# clock is tests/instance_step_perf_smoke.gd's (nightly, on an idle machine), no longer this test's: nothing here times
# itself, so it is not serial.

const MapSource = preload("res://tests/map_source.gd")
## A room of each space the test names, which finds it (space_holding()); set when the map is loaded.
const BREE_ROOM: String = "mume:5449420"
const HOST_ROOM: String = "mume:2205711"
const NESTED_ROOM: String = "mume:8299340"
## The nested visit's town and the instance inside it, entered by a door in the town: Fornost and Minas Brethil (a hand
## instance, TODO FIX.52), for the nested, bounded and edited cases. It was Bree and Seer's Lodging until FIX.78 (towns)
## drew the lodging in Bree's frame, which left Bree no instance inside it.
## A street of Bree beside the Prancing Pony's door, and the room inside it (tests/local_spaces_smoke.gd).
const PONY_STREET: String = "117078"
const PONY_ROOM: String = "117079"
## The reach after the first case in the map tier, in seconds of spammed moves (ReachPreload.reach_seconds_most, 10 in the
## game; Reach.STEPS_PER_SECOND steps a second): 8 steps, the first rooms past a gate.
const SMALL_REACH: float = 2.0

## Every one of the 24 windows made afresh to compare with, not one a case (--digest-all).
var digest_all: bool = OS.get_cmdline_user_args().has("--digest-all")
## The game's reach in every case, not SMALL_REACH after the first (--full-reach).
var full_reach: bool = OS.get_cmdline_user_args().has("--full-reach")

var failed: bool = false
var app: MapExplorer
## The spaces the test names, found by a room of each when the map is loaded.
var bree: StringName
var host: StringName
var minas: StringName
var pony: StringName
var window: MapWindow
## The window the game's is compared with (fresh_digest()).
var fresh: MapWindow
## The room the explorer opened the map in: a room of another instance than Bree, far from it.
var elsewhere: String = ""
## The time the windows made afresh took (same_as_fresh()), and how many: printed with each case's seconds.
var fresh_usec: int = 0
var fresh_count: int = 0
var case_started: int = Time.get_ticks_msec()
var case_fresh_usec: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failed = true
		push_error(message)
	else:
		print("  ok: ", message)

## The nodes alive. With the batches of the sides' bands of growth (RoomBands, "Band<n>_<piece>") since 2026-10-02:
## which plants a band was made of, and so how many batches, differed between two builds of one room until
## BandGrowth.band_steep() stopped appending to the list NatureKit.present() remembers, and they were left out here and
## in MapWindowDigest.count_nodes() until then.
## With the reach on, less what the reach holds out of sight (reach_nodes()): how much of that stands at a place
## follows the memory the machine gives at the moment and where the body has been (the budget is read again every few
## seconds, and rooms linger at rest until the pool is full), so two counts at one place may differ by it. What the
## counts here are for -- that crossing into a frame and out again, or dropping the cache, leaves no node behind --
## is told by the rest. With the reach off nothing is taken off: the pool is then the 64 rooms it always was.
## Less the window made afresh to compare with (fresh_digest()), the test's own and no part of the game: since the place
## cover (a23e7a58c, Y.12) and the forest band (857810d60, TODO 2.13) every MapWindow has a PlaceCover and a MapFiller
## that go on laying their pieces in the frames after its settle_now(), hidden or not, so the fresh window's count grew
## between two rounds while the game's window came back to the node (FIX.169).
func node_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - reach_nodes() - (nodes_under(fresh) if fresh != null else 0)

## The nodes of what the reach keeps built out of sight: the rooms at rest beside the frame drawn and the spaces'
## roots at rest with them, the rooms at rest and the roots of every frame kept, and the frames built ahead whole.
func reach_nodes() -> int:
	if not window.reach_preload.reach_on():
		return 0
	var total: int = 0
	for view: MapRoomView in window.resting_pool.resting.values():
		total += nodes_under(view)
	for root_at_rest: Node in window.local_spaces.resting_spaces.values():
		total += nodes_under(root_at_rest)
	# the edges in the window's edge layer that only resting rooms claim (EdgeLayer, FEAT.91 package 11): theirs, out of the rooms
	var live: Array = window.edges.counters(window.views)["nodes"]
	for edge: Node in window.edges.get_children():
		if not edge in live:
			total += nodes_under(edge)
	for entry: FrameCache.Entry in window.cache.entries.values():
		var held: Array[Node] = []
		if entry.speculative:
			held = entry.state.nodes()
		else:
			held.assign(entry.state.resting.values())
			for root: LocalSpaceRoot in entry.state.space_roots.values():
				held.append(root)
		for kept: Node in held:
			total += nodes_under(kept)
	return total

func nodes_under(node: Node) -> int:
	var total: int = 1
	for child: Node in node.get_children():
		total += nodes_under(child)
	return total

## The game's frames until nothing waits, then everything else at once, so that counts compare. With the reach on
## (as the game runs, and as run.sh runs a test unless INDEMMA_REACH=off) the rooms, the spaces' roots and the
## surrounds built ahead of the body are part of what must have settled: left building in the background, two counts
## of nodes at one place were counts of two moments of the fill.
func settle_scene() -> void:
	await await_frames_until(func() -> bool:
		return window.settled() and window.reach_preload.reach_settled() and not window.surround.building and not window.horizon.building, 120.0)
	window.surround.finish()
	if window.reach_preload.reach_on():
		window.reach_preload.settle_reach_now()
	else: # only with INDEMMA_REACH=off (run.sh): the suite runs with the reach on
		window.settle_now()
	await process_frame
	await process_frame

## The rooms built so far, drawn or ahead of the body and out of sight: with the reach on a room the window comes to
## may have been built ahead of the step, and "built" for a count is either.
func rooms_built() -> int:
	return window.created_count + window.reach_preload.ahead_count

## Whether the cache keeps nothing the body has been in: no entry at all, or only the frames built ahead of it since
## (FrameCache.Entry.speculative, the reach preload's).
func nothing_kept() -> bool:
	for entry: FrameCache.Entry in window.cache.entries.values():
		if not entry.speculative:
			return false
	return true

func go(id: String, relocate: bool = false) -> void:
	if app.catalogue.discovery.enabled:
		app.knowledge.record_visit(app.catalogue, id, "live")
		if app.catalogue.discovery.visit(id):
			app.discovery.queue_discovery_refresh([id])
	app.navigator.request_room(id, relocate)
	check(app.body_view.current == id, "at %s" % id) if app.body_view.current != id else null

## The digest of a second window built afresh at the room the game's window is at, as the game's stands (the same
## origin, grid, ceilings and reach): every room, lid, space and mass of it built again, nothing kept (its
## reload_visuals() drops its cache), but the distant map's levels, which are not the cache's. `parts` its parts.
func fresh_digest(parts: Dictionary) -> String:
	if fresh == null:
		fresh = MapWindow.new()
		fresh.name = "FreshWindow"
		fresh.visible = false
		root.add_child(fresh)
		fresh.catalogue = app.catalogue
		fresh.origin = window.origin
		# It draws what the game's window draws and walks nowhere: nothing is built ahead in it (with the reach on it
		# went on building its own reach in the background, under every count of nodes here).
		fresh.reach_preload.reach_enabled = false
	fresh.radius = window.radius
	fresh.limit = window.limit
	fresh.regime = window.regime
	fresh.grid_enabled = window.grid_enabled
	fresh.roofing.ceilings = window.roofing.ceilings
	fresh.details_shown = window.details_shown
	fresh.overlay = app.overlay
	fresh.current = app.body_view.current
	fresh.reload_visuals(true)
	fresh.settle_now()
	fresh.surround.finish()
	fresh.settle_now()
	var digest: String = MapWindowDigest.frame_digest(fresh, parts)
	if OS.get_cmdline_user_args().has("--names"): # only with --names (by hand, to say what differs)
		for id: String in fresh.views:
			if window.views.has(id):
				var mine: Array = names_under(window.views[id])
				var theirs: Array = names_under(fresh.views[id])
				if mine != theirs:
					for name: String in theirs:
						mine.erase(name)
					for name: String in names_under(window.views[id]):
						theirs.erase(name)
					print("  nodes of %s: kept only %s, fresh only %s" % [id, mine, theirs])
	return digest

## The paths of the nodes under a node, with their classes, sorted: for saying what differs (--names).
func names_under(node: Node, prefix: String = "") -> Array:
	var found: Array = []
	for child: Node in node.get_children():
		var path: String = "%s/%s" % [prefix, child.get_class() if str(child.name).begins_with("@") else str(child.name)]
		found.append(path)
		found.append_array(names_under(child, path))
	found.sort()
	return found

## Whether the game's window draws what a window made afresh at its room draws; says what differs where not. One of a
## case (`every_run`) is compared in every run, the others only with --digest-all.
func same_as_fresh(what: String, every_run: bool = false) -> void:
	if not every_run and not digest_all:
		return
	var mine: Dictionary = {}
	var theirs: Dictionary = {}
	var began: int = Time.get_ticks_usec()
	var kept: String = MapWindowDigest.frame_digest(window, mine)
	var fresh: String = fresh_digest(theirs)
	fresh_usec += Time.get_ticks_usec() - began
	fresh_count += 1
	if kept != fresh:
		var shown: int = 0
		for key: Variant in mine:
			if mine[key] != theirs.get(key) and shown < 6:
				print("  differs: %s\n    kept:  %s\n    fresh: %s" % [key, mine[key], theirs.get(key, "(none)")])
				shown += 1
		for key: Variant in theirs:
			if not mine.has(key) and shown < 6:
				print("  differs: %s\n    kept:  (none)\n    fresh: %s" % [key, theirs[key]])
				shown += 1
	check(kept == fresh, "cached == fresh %s (%d rooms)" % [what, window.views.size()])

## Prints the seconds the case just run took, and how many of them went to the windows made afresh.
func lap(what: String) -> void:
	var now: int = Time.get_ticks_msec()
	print("  %s: %.1f s, %.1f s of them in the windows made afresh" % [what, (now - case_started) / 1000.0, (fresh_usec - case_fresh_usec) / 1000000.0])
	case_started = now
	case_fresh_usec = fresh_usec

func view_ids() -> Dictionary:
	var ids: Dictionary = {}
	for id: String in window.views:
		ids[id] = window.views[id].get_instance_id()
	return ids

## The reach made small for the cases after the first (SMALL_REACH), unless --full-reach.
func small_reach() -> void:
	if full_reach or not window.reach_preload.reach_enabled:
		return
	window.reach_preload.reach_seconds_least = SMALL_REACH
	window.reach_preload.reach_seconds_most = SMALL_REACH
	window.reach_preload.replan_reach()
	print("  the reach from here on: %.0f s of moves" % SMALL_REACH)

## The explorer on the real map, with the shipped layers: false (and the test ended) where it is not.
func open_map() -> bool:
	# GDScript's path, as the counts and digests here were set (test_support.fast_rooms_off()).
	fast_rooms_off()
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		failed = true
		end_test(1)
		return false
	# The surround's mesh made at once, so that a digest never meets one half made.
	InstanceSurround.threaded = false
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return false
	check(app.catalogue != null, "The explorer loaded the map")
	if app.catalogue == null:
		end_test(1)
		return false
	window = app.window
	elsewhere = app.body_view.current
	return true

## The fresh window freed, the totals printed, and the test ended.
func finish(test: String) -> void:
	if fresh != null:
		root.remove_child(fresh)
		fresh.free()
	print("  %d windows made afresh in %.1f s" % [fresh_count, fresh_usec / 1000000.0])
	print("%s: %s" % [test, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)

func run() -> void:
	if not await open_map():
		return
	var layout: MapLayout = app.catalogue.layout
	bree = space_holding(layout, BREE_ROOM)
	host = space_holding(layout, HOST_ROOM)
	minas = space_holding(layout, NESTED_ROOM)
	pony = space_holding(layout, PONY_ROOM)
	var gate: String = str(layout.front_way(bree).get("room", ""))
	var inside: String = str(layout.front_way(bree).get("to", ""))
	var host_gate: String = str(layout.front_way(host).get("room", ""))
	var host_inside: String = str(layout.front_way(host).get("to", ""))
	var nested_door: String = str(layout.front_way(minas).get("room", ""))
	var nested_room: String = str(layout.front_way(minas).get("to", ""))
	check(layout.frame_of(gate) == MapLayout.WORLD and layout.frame_of(inside) == bree and layout.frame_of(PONY_ROOM) == bree
		and layout.space_of(PONY_ROOM) == pony and layout.frame_of(host_gate) == MapLayout.WORLD and layout.frame_of(host_inside) == host
		and layout.frame_of(nested_door) == host and layout.frame_of(nested_room) == minas and layout.frame_of(elsewhere) != host,
		"Bree, the Prancing Pony, Fornost and Minas Brethil are where the test takes them to be (%s, %s, %s, %s, %s, %s)" % [
		gate, inside, host_gate, host_inside, nested_door, nested_room])
	print("  ", MemoryBudget.words(MemoryBudget.read()), "; the cache: ", window.cache.counters())
	# Only with --cases=a,b: those alone (for working on one, by hand); all of them otherwise, as the suite runs it.
	var only: PackedStringArray = []
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--cases="):
			only = argument.trim_prefix("--cases=").split(",", false)
	go(gate, true)
	await settle_scene()
	lap("the load and the first window")
	if only.is_empty() or "in_and_out" in only:
		await in_and_out(gate, inside)
		lap("in_and_out")
	small_reach()
	if only.is_empty() or "nested" in only:
		await nested(host_gate, host_inside, nested_door, nested_room)
		lap("nested")
	if only.is_empty() or "miniatures" in only:
		await miniatures(gate, inside)
		lap("miniatures")
	if only.is_empty() or "storeys" in only:
		await storeys(gate)
		lap("storeys")
	if only.is_empty() or "far" in only:
		await far(gate)
		lap("far")
	if only.is_empty() or "bounded" in only:
		await bounded(host_gate, host_inside, nested_door, nested_room)
		lap("bounded")
	if only.is_empty() or "edited" in only:
		await edited(host_gate, host_inside, nested_door, nested_room)
		lap("edited")
	if only.is_empty() or "discovering" in only:
		await discovering(gate, inside)
		lap("discovering")
	finish("instance_cache_smoke")

## In and out of Bree ten times.
func in_and_out(gate: String, inside: String) -> void:
	print("In and out of Bree")
	go(gate, true)
	await settle_scene()
	go(inside)
	await settle_scene()
	go(gate)
	await settle_scene()
	check(window.active_frame == MapLayout.WORLD and window.cache.has(bree, 0), "out of Bree the town is kept: %s" % [window.cache.order()])
	same_as_fresh("in the world after the first visit")
	var world_views: Dictionary = view_ids()
	var built: int = window.created_count
	var passes: int = window.owner_passes
	var nodes: int = node_count()
	var town_views: Dictionary = {}
	var same_views: bool = true
	var asked: int = 0
	var counts: Array[int] = []
	for round: int in range(10):
		var before: int = window.owner_updates
		go(inside)
		asked = maxi(asked, window.owner_updates - before)
		await settle_scene()
		if round == 0:
			town_views = view_ids()
		same_views = same_views and view_ids() == town_views
		before = window.owner_updates
		go(gate)
		asked = maxi(asked, window.owner_updates - before)
		await settle_scene()
		same_views = same_views and view_ids() == world_views
		counts.append(node_count())
	check(window.created_count == built, "ten rounds in and out build no room (%d built)" % (window.created_count - built))
	check(same_views, "the same views are shown every time, in the town (%d) and in the world (%d)" % [town_views.size(), world_views.size()])
	check(window.owner_passes == passes, "the pass over every room never runs (%d times)" % (window.owner_passes - passes))
	check(asked == 0, "no room is asked which walls it shows in the step's call (%d at most)" % asked)
	check(counts.max() == nodes and counts.min() == nodes, "the node count comes back every round: %d (%s)" % [nodes, counts])
	check(window.cache.hits >= 20, "every crossing was a hit: %s" % [window.cache.counters()])
	same_as_fresh("in the world after ten rounds", true)
	go(inside)
	await settle_scene()
	same_as_fresh("in Bree, shown from the cache")
	go(gate)
	await settle_scene()

## The world, Bree, Seer's Lodging, and out again: nothing is built on either way out.
func nested(gate: String, inside: String, nested_door: String, nested_room: String) -> void:
	print("Two deep: the world, Fornost, Minas Brethil")
	for round: int in range(2):
		go(inside)
		await settle_scene()
		go(nested_door, true)
		await settle_scene()
		go(nested_room)
		await settle_scene()
		check(window.active_frame == minas and window.cache.has(host, 0) and window.cache.has(MapLayout.WORLD, 0),
			"in Minas Brethil the town and the world are kept: %s" % [window.cache.order()])
		if round == 1:
			same_as_fresh("in Minas Brethil", true)
		var built: int = window.created_count
		go(nested_door)
		check(window.created_count == built and window.active_frame == host, "out into Fornost: no room built (%d)" % (window.created_count - built))
		await settle_scene()
		check(window.created_count == built, "nor in the frames after (%d)" % (window.created_count - built))
		if round == 1:
			same_as_fresh("in Fornost at Minas Brethil's door")
		built = window.created_count
		go(gate, true)
		check(window.created_count == built and window.active_frame == MapLayout.WORLD, "out to the world: no room built (%d)" % (window.created_count - built))
		await settle_scene()
		check(window.created_count == built, "nor in the frames after (%d)" % (window.created_count - built))
	same_as_fresh("in the world after the nested visit")

## A miniature walked in place: the window stays in its frame and slides; the rooms that leave it rest and come back.
func miniatures(gate: String, inside: String) -> void:
	print("Miniatures walked in place")
	var walks: Array = [[PONY_STREET, PONY_ROOM, "the Prancing Pony"]]
	var world: Array = world_miniature()
	check(not world.is_empty(), "the map has a miniature drawn in the world, entered across a side of a world room")
	if not world.is_empty():
		walks.append(world)
	for walk: Array in walks:
		var street: String = walk[0]
		var room: String = walk[1]
		if app.catalogue.layout.frame_of(street) != window.active_frame:
			go(inside)
			await settle_scene()
		go(street, true)
		await settle_scene()
		var frame: StringName = window.active_frame
		go(room)
		await settle_scene()
		check(window.active_frame == frame, "into %s the frame round it stays drawn" % walk[2])
		go(street)
		await settle_scene()
		var built: int = window.created_count
		var woken: int = window.resting_pool.woken_count
		for round: int in range(3):
			go(room)
			await settle_scene()
			if round == 2:
				same_as_fresh("in %s" % walk[2], street == PONY_STREET)
			go(street)
			await settle_scene()
		check(window.created_count == built, "%s: three more rounds in and out build no room (%d built, %d taken back from rest)" % [walk[2],
			window.created_count - built, window.resting_pool.woken_count - woken])
		same_as_fresh("outside %s" % walk[2])
		if frame != MapLayout.WORLD:
			go(inside, true)
			await settle_scene()
			go(gate)
			await settle_scene()

## A miniature of the world entered across a side of a room of the world, as [the room outside, the room inside, its name]:
## the first in the layout's order. It was Dim Cave (116702 to 117184) until FEAT.119 drew caves as instances (the user,
## 2026-10-27: "Caves become instances"), and a miniature stays one only where its rooms do not stand on their own cells.
func world_miniature() -> Array:
	var layout: MapLayout = app.catalogue.layout
	for space: StringName in SpaceNesting.space_ids(layout):
		if not layout.miniature_space(space):
			continue
		var record: Dictionary = layout.space(space)
		var outside: String = SpaceEntries.front_room(record)
		var inside: String = SpaceEntries.front_into(record)
		if outside.is_empty() or inside.is_empty() or layout.frame_of(outside) != MapLayout.WORLD or layout.space_of(inside) != space \
				or SpaceEntries.front_side(record) < 0:
			continue
		return [outside, inside, "%s (%s)" % [space, inside]]
	return []

## A way up or down within a frame: the storey left is kept as a frame is, and shown again coming back.
func storeys(gate: String) -> void:
	print("Storeys")
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	# The first way up or down of the map between two storeys of one frame, in Bree and then anywhere: two storeys kept
	# apart (MapWindow.key_storey()), not a storey of the world over the ground, kept under the ground's (FIX.211).
	var pair: Array[String] = []
	for space: StringName in [bree, MapLayout.WORLD]:
		for id: String in (SpaceNesting.members_of(layout, space) if space != MapLayout.WORLD else catalogue.rooms.keys()):
			if not pair.is_empty() or layout.frame_of(id) != space or not catalogue.drawn(id):
				continue
			for direction: String in ["up", "down"]:
				for other: String in ExitRule.of_room(catalogue.rooms, id, direction):
					if pair.is_empty() and catalogue.rooms.has(other) and layout.frame_of(other) == space and catalogue.drawn(other) \
							and window.key_storey(other) != window.key_storey(id) and id in ExitRule.of_room(catalogue.rooms, other, "down" if direction == "up" else "up"):
						pair = [id, other]
	check(pair.size() == 2, "the map has a way between two storeys of one frame: %s" % [pair])
	if pair.size() != 2:
		return
	var frame: StringName = layout.frame_of(pair[0])
	go(pair[0], true)
	await settle_scene()
	go(pair[1])
	await settle_scene()
	check(window.active_frame == frame and window.drawn_storey == layout.storey_of(pair[1]) and window.cache.has(frame, layout.storey_of(pair[0])),
		"from %s to %s (%s, storey %d to %d) the storey left is kept: %s" % [pair[0], pair[1], frame, layout.storey_of(pair[0]),
		layout.storey_of(pair[1]), window.cache.order()])
	same_as_fresh("on the other storey")
	go(pair[0])
	await settle_scene()
	var built: int = window.created_count
	var views: Dictionary = view_ids()
	go(pair[1])
	await settle_scene()
	go(pair[0])
	check(window.created_count == built and view_ids() == views, "there and back again builds no room (%d): the same %d views" % [window.created_count - built, views.size()])
	await settle_scene()
	same_as_fresh("back on the storey left", true)
	go(gate, true)
	await settle_scene()

## Out of another instance far from the window the cache keeps of the world: that window shares no room with the
## rooms wanted and is not shown; the one built in its place is kept in its turn.
func far(gate: String) -> void:
	print("Far from the frame kept")
	var layout: MapLayout = app.catalogue.layout
	var space: StringName = layout.frame_of(elsewhere)
	var door: String = SpaceEntries.front_room(layout.space(space))
	var entrance: String = SpaceEntries.front_into(layout.space(space))
	check(space != MapLayout.WORLD and layout.frame_of(door) == MapLayout.WORLD and layout.frame_of(entrance) == space,
		"the explorer opened the map in an instance of the world (%s, entered at %s from %s)" % [space, entrance, door])
	go(gate, true)
	await settle_scene()
	go(entrance, true)
	var rooms_at_entrance: int = rooms_built()
	await settle_scene()
	check(window.cache.has(MapLayout.WORLD, 0) and window.resting_pool.kept_view(gate) != null, "in it, the world round Bree's gate is kept")
	# Counted from before the reach in the instance could build the world past its door ahead: built in the step out
	# or ahead of it, the window there is built, not the one kept shown.
	var built: int = rooms_at_entrance
	go(door)
	await settle_scene()
	# The window drawn here is built, in the step or ahead of it, and the one kept round the gate is not what is drawn.
	# Without the reach that window is let go of whole, sharing no room with this one; with it the rooms here were
	# built ahead into the world's entry beside the gate's, which then is the frame shown, the gate's rooms at rest.
	var anew: bool = rooms_built() - built > 20 and not window.views.has(gate) and window.views.has(door)
	if not window.reach_preload.reach_on(): # only with INDEMMA_REACH=off
		anew = anew and window.resting_pool.kept_view(gate) == null and not window.cache.has(MapLayout.WORLD, 0)
	check(anew, "out at its own door, far from the gate: the window kept is not shown, and %d rooms are built" % (rooms_built() - built))
	same_as_fresh("in the world far from the frame that was kept", true)
	go(entrance)
	await settle_scene()
	built = window.created_count
	go(door)
	await settle_scene()
	check(window.created_count == built, "and the window built there is kept in its turn: in and out again builds no room (%d)" % (window.created_count - built))
	go(gate, true)
	await settle_scene()

## The tour the next cases take: into Fornost, into Minas Brethil, and out to the gate again.
func tour(gate: String, inside: String, nested_door: String, nested_room: String) -> void:
	go(inside)
	await settle_scene()
	go(nested_door, true)
	await settle_scene()
	go(nested_room)
	await settle_scene()
	go(nested_door)
	await settle_scene()
	go(inside, true)
	await settle_scene()
	go(gate)
	await settle_scene()

## Whether the cache is within its budget, or holds only what is never evicted.
func within_budget() -> bool:
	var cache: FrameCache = window.cache
	var only_pinned: bool = true
	for entry: FrameCache.Entry in cache.entries.values():
		only_pinned = only_pinned and cache.is_pinned(entry)
	return only_pinned or (cache.entries.size() <= cache.entries_most and cache.rooms_held + cache.reserved_rooms <= cache.rooms_most)

## The budget set small by hand: frames are evicted, the way out and the frame last left never, a few nodes a frame.
func bounded(gate: String, inside: String, nested_door: String, nested_room: String) -> void:
	print("Bounded")
	var cache: FrameCache = window.cache
	var entries: int = cache.entries_most
	var rooms: int = cache.rooms_most
	# The budget is the test's while it sets it by hand, not the machine's memory's.
	window.follow_memory = false
	# Everything dropped and freed after a tour, and again at the end of the case: the nodes come back. (Until
	# 2026-10-08 everything was dropped before this first tour too, which cost one more fill of the whole reach, some
	# 50 s, and told nothing the two counts do not: the first is taken after this drop, the second after the last.)
	await tour(gate, inside, nested_door, nested_room)
	cache.drop_all()
	# The rooms at rest beside the frame drawn are the window's, not the cache's, and how many there are follows the
	# budget (they go with a frame put away only where there is room: MapWindow.put_away()): let go of here and at
	# the count below, so that the two counts are of the same things.
	window.resting_pool.flush_resting()
	await settle_scene()
	var nodes: int = node_count()
	await tour(gate, inside, nested_door, nested_room)
	check(cache.entries.size() >= 2, "a tour leaves the town and Minas Brethil kept: %s" % [cache.order()])
	var held: int = cache.rooms_held
	# Into another instance by a jump: the town is no longer the frame last left, nor on the way out.
	go(elsewhere, true)
	await settle_scene()
	check(window.active_frame != MapLayout.WORLD and window.active_frame != host and cache.has(host, 0) and cache.has(MapLayout.WORLD, 0),
		"elsewhere (%s) the town, Minas Brethil and the world are kept: %s" % [window.active_frame, cache.order()])
	# Too small for anything but what is never evicted (pin()): every frame left is a pinned one. Whether the world is
	# among them follows the storey this instance's way out comes to, which is the map's, not the rule's (FIX.746).
	var evicted: int = cache.evicted
	cache.set_budget(1, 100)
	var unpinned: Array[String] = []
	for key: String in cache.entries:
		if not cache.is_pinned(cache.entries[key]):
			unpinned.append(key)
	check(cache.evicted >= evicted + 3 and unpinned.is_empty(), "a budget of 1 frame and 100 rooms evicts every frame not pinned: %d evicted, %d rooms held of %d before, kept %s, not pinned %s" % [
		cache.evicted - evicted, cache.rooms_held, held, cache.order(), unpinned])
	var waiting: int = cache.evicting_count()
	check(waiting > 0, "what was evicted waits to be freed, hidden: %d nodes" % waiting)
	# Freed by the clock (MapWindow.free_evicted(): FREE_PER_SECOND nodes a second, RETIRE_PER_FRAME a frame at 60 frames
	# a second), so a frame may free what its own length owes and no more: with the reach on the frames here are
	# longer, the window building ahead meanwhile, and one of 33 ms frees 6.
	# Held to the rate from the first frame on, not frame against its own length: what a frame frees follows the length
	# of the frame before it (the engine's delta) and what an earlier frame left owing (FREE_USEC), so a short frame
	# after a long one frees the long one's share (6 in one such frame failed this in a suite run, 2026-10-02). By any
	# frame no more is freed than the time since the first owes, and the FREE_MOST that could be owed before it.
	var most: int = 0
	var over: int = 0
	var frames: int = 0
	var began: int = Time.get_ticks_usec()
	var first: int = cache.freed
	while cache.evicting_count() > 0 and frames < 20000:
		var before: int = cache.freed
		await process_frame
		var owed: int = MapWindow.FREE_MOST + ceili((Time.get_ticks_usec() - began) / 1000000.0 * MapWindow.FREE_PER_SECOND) + 1
		most = maxi(most, cache.freed - before)
		over += int(cache.freed - first > owed)
		frames += 1
	var seconds: float = (Time.get_ticks_usec() - began) / 1000000.0
	check(over == 0 and most <= MapWindow.FREE_MOST and most > 0 and cache.evicting_count() == 0
		and waiting <= seconds * MapWindow.FREE_PER_SECOND + frames + MapWindow.FREE_MOST,
		"freed a few nodes a frame, what the frame's length owes at %d a second (%d at most in one), over %d frames and %.1f s" % [
		int(MapWindow.FREE_PER_SECOND), most, frames, seconds])
	go(gate, true)
	await settle_scene()
	var within: bool = true
	go(inside)
	await settle_scene()
	within = within and within_budget()
	go(nested_door, true)
	await settle_scene()
	go(nested_room)
	await settle_scene()
	within = within and within_budget()
	check(cache.has(host, 0) and cache.has(MapLayout.WORLD, 0), "in Minas Brethil the way out is kept whatever the budget: %s" % [cache.order()])
	var built: int = window.created_count
	go(nested_door)
	await settle_scene()
	go(inside, true)
	await settle_scene()
	go(gate)
	await settle_scene()
	within = within and within_budget()
	check(within, "the cache stays within its budget, or holds only the way out and the frame last left")
	check(window.created_count - built < 60, "and the way out built no frame again (%d rooms, the town's own slide)" % (window.created_count - built))
	# The budget as it was at the first count, and the reach by it (it is not the memory's until the count is taken).
	cache.set_budget(entries, rooms)
	window.reach_preload.replan_reach()
	cache.drop_all()
	window.resting_pool.flush_resting()
	await settle_scene()
	check(node_count() == nodes, "everything dropped and freed, the node count is what it was: %d (%d)" % [node_count(), nodes])
	window.follow_memory = true
	same_as_fresh("in the world with nothing kept", true)

## An overlay edit taken up: the frame it changed is dropped, the others kept and shown as they are.
func edited(gate: String, inside: String, nested_door: String, nested_room: String) -> void:
	print("An overlay edit")
	await tour(gate, inside, nested_door, nested_room)
	var cache: FrameCache = window.cache
	check(cache.has(host, 0) and cache.has(minas, 0), "before the edit the town and Minas Brethil are kept: %s" % [cache.order()])
	var nested_kept: Node = window.resting_pool.kept_view(nested_room)
	var nested_was: int = nested_kept.get_instance_id() if nested_kept != null else 0
	var catalogue: MapCatalogue = app.catalogue
	# What the frames kept were built from, and FrameDiff's word on three edits.
	var before: MapOverlay = app.overlay.snapshot()
	var entry: Dictionary = app.overlay.room_entry(nested_room)
	entry["note"] = "instance_cache_smoke"
	app.overlay.set_room_entry(nested_room, entry)
	var named: Array[StringName] = FrameDiff.changed_frames(catalogue.layout, catalogue.layout, before, app.overlay, catalogue)
	check(named == [minas], "a room's entry changed names its frame alone: %s" % [named])
	var regions: MapOverlay = app.overlay.snapshot()
	regions.data["regions"]["instance_cache_smoke"] = {"ground_color": "445544"}
	check(FrameDiff.changed_frames(catalogue.layout, catalogue.layout, before, regions, catalogue) == MapWindow.ALL_FRAMES,
		"a region changed names every frame")
	var spaces: MapOverlay = before.snapshot()
	var record: Dictionary = (spaces.data["spaces"].get(str(host), {}) as Dictionary).duplicate(true)
	record["note"] = "instance_cache_smoke"
	spaces.data["spaces"][str(host)] = record
	named = FrameDiff.changed_frames(catalogue.layout, catalogue.layout, before, spaces, catalogue)
	check(host in named and MapLayout.WORLD in named and minas in named, "a space's record changed names it, the world it stands in and the spaces in it: %s" % [named])
	check(FrameDiff.changed_frames(null, catalogue.layout, before, app.overlay, catalogue) == MapWindow.ALL_FRAMES
		and FrameDiff.changed_frames(catalogue.layout, catalogue.layout, before, before, catalogue).is_empty(),
		"no layout to compare with names every frame; nothing changed, none")
	# The edit taken up as the game takes one up: laid out again, committed, the ground, the window.
	var level0: int = window.horizon.level0_builds
	var started: int = Time.get_ticks_usec()
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.relayout(catalogue, app.overlay)
	var laid_ms: float = (Time.get_ticks_usec() - started) / 1000.0
	started = Time.get_ticks_usec()
	LayoutPipeline.commit(laid)
	app.document.take_up(app.overlay)
	print("  laid out again in %.0f ms, taken up in %.0f ms" % [laid_ms, (Time.get_ticks_usec() - started) / 1000.0])
	check(cache.has(host, 0) and not cache.has(minas, 0), "after the edit the town is kept and Minas Brethil dropped: %s" % [cache.order()])
	check(window.horizon.level0_builds == level0, "level 0 was not made again (%d builds)" % (window.horizon.level0_builds - level0))
	await settle_scene()
	same_as_fresh("in the world after the edit")
	var built: int = window.created_count
	var hits: int = cache.hits
	go(inside)
	check(cache.hits == hits + 1 and window.created_count == built, "the town is shown from the cache, no room built (%d)" % (window.created_count - built))
	await settle_scene()
	check(window.created_count == built, "nor in the frames after (%d)" % (window.created_count - built))
	same_as_fresh("in Fornost, kept through the edit", true)
	go(nested_door, true)
	await settle_scene()
	built = window.created_count
	go(nested_room)
	await settle_scene()
	# Its room is another view than the one kept before the edit: built in the step in, or, with the reach on, ahead of
	# it from the door (so the rooms built to be drawn are not what tells).
	check(nested_was != 0 and window.views.has(nested_room) and window.views[nested_room].get_instance_id() != nested_was,
		"Minas Brethil is built again (%d rooms built in the step, the room another view than before the edit)" % (window.created_count - built))
	same_as_fresh("in Minas Brethil, built again")
	go(nested_door)
	await settle_scene()
	go(inside, true)
	await settle_scene()
	go(gate)
	await settle_scene()
	# A change that cannot be told by the frame: everything kept goes.
	check(cache.entries.size() >= 2, "the town and Minas Brethil are kept again: %s" % [cache.order()])
	window.reload_visuals(true, false, FrameDiff.changed_frames(catalogue.layout, catalogue.layout, before, regions, catalogue))
	check(cache.entries.is_empty(), "a change of every frame drops them all: %s" % [cache.order()])
	# The edit undone at once, without settling the window in between: nothing was compared there, and each settle
	# after a drop of everything fills the body's whole reach again (some 50 s).
	app.overlay.set_room_entry(nested_room, before.room_entry(nested_room))
	window.reload_visuals(true)
	await settle_scene()
	same_as_fresh("in the world with the edit undone")

## A room found by the profile, as a live visit is taken: known to the policy, and the views told at the frame's end.
func find(id: String) -> void:
	app.knowledge.record_visit(app.catalogue, id, "live")
	if app.catalogue.discovery.visit(id):
		app.discovery.queue_discovery_refresh([id])

## Discovery mode on: what is found while a frame is hidden shows when the frame is shown again.
func discovering(gate: String, inside: String) -> void:
	print("Discovery mode on")
	var catalogue: MapCatalogue = app.catalogue
	go(inside)
	await settle_scene()
	# What the profile knows: the gate and the rooms round it, half the town round its entrance, the street at the
	# Prancing Pony's door. Not the Pony's rooms, and not the rest of the town.
	var town: Array[String] = window.desired.duplicate()
	go(gate)
	await settle_scene()
	var land: Array[String] = window.desired.duplicate()
	app.profile = {"name": "Cache", "character": "Cache", "slug": "instance-cache-smoke", "mode": "explorer"}
	var knowledge: ProfileKnowledge = app.knowledge
	knowledge.persist = false
	var known: Array[String] = [gate, inside, PONY_STREET]
	known.append_array(land.slice(0, 60))
	known.append_array(town.slice(0, 30))
	for id: String in known:
		knowledge.record_visit(catalogue, id, "live")
	app.discovery.refresh_discovery(true)
	await settle_scene()
	check(catalogue.discovery.enabled and nothing_kept() and window.views.size() < land.size(),
		"the mode on, nothing is kept from before and %d of %d rooms are drawn" % [window.views.size(), land.size()])
	same_as_fresh("in the world, Discovery on")
	go(inside)
	await settle_scene()
	same_as_fresh("in Bree, Discovery on")
	# Found while the world is hidden -- rooms of the town walked into, and rooms of the world itself no step went to
	# (as another source of the profile's knowledge would tell of them): the world, shown again, is as a window made
	# now. Among them a room of a house in a village's miniature, whose neighbour has the higher id.
	var new_town: Array[String] = []
	for id: String in town.slice(30, 34):
		new_town.append(id)
		go(id, true)
		await settle_scene()
	go(inside, true)
	await settle_scene()
	var new_land: Array[String] = land.slice(60, 64)
	for id: String in new_land:
		find(id)
	await process_frame
	await settle_scene()
	var hits: int = window.cache.hits
	go(gate)
	await settle_scene()
	check(window.cache.hits == hits + 1 and window.views.has(new_land[0]) and window.views.has(new_land[3]),
		"out to the world, kept while %d rooms were found in the town and %d in the world: those are drawn" % [new_town.size(), new_land.size()])
	same_as_fresh("in the world after rooms found while it was hidden", true)
	# Found while the town is hidden: a room of it no step went to.
	var unseen: String = town[36]
	find(unseen)
	await process_frame
	await settle_scene()
	hits = window.cache.hits
	go(inside)
	await settle_scene()
	check(window.cache.hits == hits + 1 and window.views.has(unseen), "into the town, kept: the room found while it was hidden is drawn")
	same_as_fresh("in Bree after a room of it was found while it was hidden")
	# A miniature's rooms found while its frame is hidden: its root is built again for the rooms drawn (FIX.12).
	go(PONY_STREET, true)
	await settle_scene()
	var root: LocalSpaceRoot = window.local_spaces.space_roots.get(pony)
	var signature: int = root.drawn_signature if root != null else 0
	go(gate, true)
	await settle_scene()
	find(PONY_ROOM)
	await process_frame
	await settle_scene()
	hits = window.cache.hits
	go(PONY_STREET, true)
	await settle_scene()
	root = window.local_spaces.space_roots.get(pony)
	check(window.cache.hits == hits + 1 and root != null and root.drawn_signature != signature and root.drawn_signature == window.local_spaces.drawn_signature(pony)
		and window.views.has(PONY_ROOM), "the Prancing Pony's root follows the room found while the town was hidden")
	same_as_fresh("in Bree at the Pony after a room of it was found")
	go(gate, true)
	await settle_scene()
	app.profile["mode"] = "cartographer"
	app.discovery.refresh_discovery(true)
	await settle_scene()
	check(not catalogue.discovery.enabled and nothing_kept(), "the mode off again, nothing is kept from it")
	same_as_fresh("in the world, Discovery off again")
