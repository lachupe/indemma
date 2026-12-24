# tier: map
extends "res://tests/test_support.gd"

# FIX.79 (the user, 2026-10-04): walking out of Small Hut (7730) south into Base of a Cliff (7623), a hill room whose
# drawn ground rises towards the hut, the body stopped on 7623's floor plane, 1.63 under the ground drawn there, and the
# eye saw through the land. Walker.player_spot() now stands on the drawn ground (on_drawn_ground(), GroundField). After
# the walk the body's feet are on the drawn ground of the room it stands in, within a hair; the same in a few other
# steps onto hill rooms.
#
#   ./run.sh --headless --script tests/walk_ground_smoke.gd -- --map=$(tools/store_paths.py map) [--survey=N]
#
# --survey=N: over N rooms of the world spread across the map (and the rooms built round each), every room's arrival
# spot from each side and from nowhere: how far the floor plane's spot (Walker.spot_in_room(), what a walk ended on
# before FIX.79) stands from the drawn ground, by terrain, and that player_spot() stands on it.

const MapSource = preload("res://tests/map_source.gd")
## The steps: from, to.
const STEPS: Array = [["7730", "7623"], ["7623", "7730"]]
const NEAR: float = 0.1

var app: Node
var failed: bool = false

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	if not app.catalogue.room_table.has("7730") or not app.catalogue.room_table.has("7623"):
		skip("the map has no Small Hut (7730) or Base of a Cliff (7623)")
		return
	for step: Array in STEPS:
		app.navigator.confirm_room(str(step[0]), true)
		for i: int in range(90):
			await process_frame
		app.navigator.confirm_room(str(step[1]))
		for i: int in range(150):
			await process_frame
		var body: Node3D = app.contexts.body.actor
		var p: Vector3 = body.global_position
		var view: MapRoomView = app.window.views.get(str(step[1]))
		if view == null:
			check(false, "%s is built" % step[1])
			continue
		var ground: float = view.global_transform.origin.y + DrawnGround.in_room(view, view.to_local(p))
		print("  %s -> %s: feet %.3f, drawn ground %.3f" % [step[0], step[1], p.y, ground])
		check(absf(p.y - ground) <= NEAR, "Walked from %s to %s, the feet are on the drawn ground (%.3f against %.3f)" % [
			step[0], step[1], p.y, ground])
	var survey: int = int(arg_value("survey", "0"))
	if survey > 0:
		await run_survey(survey)
	end_test(1 if failed else 0)

func arg_value(name: String, fallback: String) -> String:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--%s=" % name):
			return arg.get_slice("=", 1)
	return fallback

func run_survey(count: int) -> void:
	var layout: MapLayout = app.catalogue.layout
	var world: Array[String] = []
	for id: String in app.catalogue.room_table.ids():
		if layout.frame_of(id) == MapLayout.WORLD and app.catalogue.drawn(id):
			world.append(id)
	world.sort()
	var every: int = maxi(1, world.size() / count)
	var seen: Dictionary = {}
	var by_terrain: Dictionary = {}
	var rooms_under: Dictionary = {}
	var worst: Array = []
	var off_after: int = 0
	var spots: int = 0
	for index: int in range(0, world.size(), every):
		app.navigator.confirm_room(world[index], true)
		for i: int in range(40):
			await process_frame
		for id: String in app.window.views.keys():
			if seen.has(id):
				continue
			seen[id] = true
			var view: MapRoomView = app.window.views[id]
			var terrain: String = str(app.catalogue.field(id, "terrain", ""))
			for came: String in ["", "north", "east", "south", "west"]:
				var raw: Vector3 = app.walker.spot_in_room(id, came)
				var ground: float = view.global_transform.origin.y + DrawnGround.in_room(view, view.to_local(raw))
				var placed: Vector3 = app.walker.player_spot(id, came)
				spots += 1
				var gap: float = ground - raw.y
				var row: Array = by_terrain.get(terrain, [0, 0, 0.0])
				row[0] += 1
				if absf(gap) > NEAR:
					row[1] += 1
					rooms_under[id] = true
					worst.append([absf(gap), gap, id, came, str(app.catalogue.field(id, "name", "")), terrain])
				row[2] = maxf(float(row[2]), absf(gap))
				by_terrain[terrain] = row
				var placed_ground: float = view.global_transform.origin.y + DrawnGround.in_room(view, view.to_local(placed))
				if absf(placed.y - placed_ground) > NEAR:
					off_after += 1
	worst.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	print("SURVEY %d rooms, %d arrival spots: %d spots in %d rooms stood more than %.1f off the drawn ground before FIX.79" % [
		seen.size(), spots, worst.size(), rooms_under.size(), NEAR])
	for terrain: String in by_terrain:
		var row: Array = by_terrain[terrain]
		print("SURVEY   %s: %d of %d spots off, worst %.2f" % [terrain, row[1], row[0], row[2]])
	for row: Array in worst.slice(0, 12):
		print("SURVEY   worst %.2f (%s) %s %s from '%s' (%s)" % [row[0], "under" if float(row[1]) > 0.0 else "over", row[2], row[4], row[3], row[5]])
	check(off_after == 0, "After FIX.79 every surveyed arrival spot stands on the drawn ground (%d off)" % off_after)
