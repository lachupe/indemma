# tier: map
extends "res://tests/test_support.gd"

# One owner per shared edge (ARCH.15, FEAT.132; the user, 2026-10-30: "ownership must NOT depend on build order"). The rule that
# says whose copy of a shared side shows -- the wall shell, what the side puts on the ground, its door leaf and its way -- is one
# pure function of the edge and the rooms on it (EdgeLayer.owns_side()), and the barrier of a closed natural edge is held by exactly
# one node, built by the room EdgeLayer.prefers() names. Around the three places that taught the rule's clauses (Rocky Crag 1619 on
# its deck, MAPEDIT.37; the West-gate's inlaid face 14967, MAPEDIT.77; the Lumberjack's Hut 104736 in the field, review 2026-10-18 E21)
# the window is built, and then, over every pair of rooms it holds:
#   one      of two rooms with one room across each other, exactly one owns the side they share, but where a hobbit-house model
#            stands over one of them (neither draws a wall there);
#   pure     the answer is the same asked again;
#   shown    the wall shell each room shows is the one the rule gives (update_owners() only applies it);
#   order    the places built in the reverse order (the window holds other rooms, built first or last), then every pair both
#            sweeps hold has the same owner;
#   barrier  every edge node of the layer is built by exactly one room.
#
#   ./run.sh --headless --script tests/edge_owner_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")
const PLACES: Array[String] = ["1619", "14967", "104736"]

var app: Node
var failed: bool = false
var wrong: Array[String] = []
var impure: Array[String] = []
var unshown: Array[String] = []
var built_by: Dictionary = {}
var one: int = 0

func _initialize() -> void: call_deferred("run")

func show(id: String) -> void:
	app.navigator.confirm_room(id, true)
	app.window.reload_visuals(true)
	for i: int in range(20):
		await process_frame
	app.window.settle_now()

## The window built round each place in turn: every pair of rooms with one room across each other, as {label: [mine, theirs]}.
func sweep(places: Array[String]) -> Dictionary:
	var map: MapCatalogue = app.catalogue
	var found: Dictionary = {}
	for place: String in places:
		await show(place)
		var window: MapWindow = app.window
		var context: EdgeContext = window.edge_context()
		var ids: Array = window.views.keys()
		for view_id: String in ids:
			var view: MapRoomView = window.views[view_id]
			for side: int in range(4):
				var across: Array = map.layout.beside(view.id, side).filter(func(c: String) -> bool: return window.views.has(c))
				if across.size() != 1 or not (view.long_sides[side] as Array).is_empty():
					continue
				var other: MapRoomView = window.views[across[0]]
				var back: int = (side + 2) % 4
				if map.layout.beside(other.id, back).filter(func(c: String) -> bool: return window.views.has(c)) != [view.id]:
					continue
				var mine: bool = EdgeLayer.owns_side(context, view, side)
				var theirs: bool = EdgeLayer.owns_side(context, other, back)
				var label: String = "%s %s | %s" % [view.id, Grid.SIDES[side], other.id]
				if mine != EdgeLayer.owns_side(context, view, side) or theirs != EdgeLayer.owns_side(context, other, back):
					impure.append(label)
				if view.wall_shells[side].visible != mine:
					unshown.append(label)
				found[label] = [mine, theirs]
				if window.turf_walled(view.id) or window.turf_walled(other.id):
					if mine or theirs:
						wrong.append(label + " (turf)")
				elif mine == theirs:
					wrong.append(label + (" both" if mine else " neither"))
				else:
					one += 1
		for view_id: String in ids:
			var held: MapRoomView = window.views[view_id]
			if held.edge_layer == null:
				continue
			for claim: Array in held.edge_layer.claimed_by(held):
				if bool(claim[2]):
					built_by[claim[0]] = int(built_by.get(claim[0], 0)) + 1
	return found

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
	var map: MapCatalogue = app.catalogue
	DiscoveryPolicy.of(map).configure(map, {}, false)
	for id: String in PLACES:
		if not map.room_table.has(id):
			skip("the map has no room %s" % id)
			return
	var forward: Dictionary = await sweep(PLACES)
	var reversed_places: Array[String] = PLACES.duplicate()
	reversed_places.reverse()
	var backward: Dictionary = await sweep(reversed_places)
	var differ: Array[String] = []
	var both: int = 0
	for label: String in forward:
		if backward.has(label):
			both += 1
			if forward[label] != backward[label]:
				differ.append(label)
	print("Edge owners: %d pairs with one room across, %d with one owner; wrong %d %s; %d held by both sweeps, %d differ" % [
		forward.size() + backward.size(), one, wrong.size(), wrong.slice(0, 8), both, differ.size()])
	check(forward.size() >= 40, "The three places hold rooms across each other's sides (%d pairs)" % forward.size())
	check(both >= 10, "The two sweeps share pairs of rooms (%d)" % both)
	check(wrong.is_empty(), "Exactly one of two rooms owns the side they share (%d do not): %s" % [wrong.size(), wrong.slice(0, 8)])
	check(impure.is_empty(), "The rule answers the same asked again (%d differ): %s" % [impure.size(), impure.slice(0, 8)])
	check(unshown.is_empty(), "Each room shows the wall the rule gives (%d differ): %s" % [unshown.size(), unshown.slice(0, 8)])
	check(differ.is_empty(), "The owner does not hang on the order the places were built (%d differ): %s" % [differ.size(), differ.slice(0, 8)])
	var doubled: Array = built_by.keys().filter(func(node: Variant) -> bool: return int(built_by[node]) != 1)
	check(doubled.is_empty(), "Every edge node is built by one room (%d are not)" % doubled.size())
	end_test(1 if failed else 0)
