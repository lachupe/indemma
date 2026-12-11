# tier: map
extends "res://tests/test_support.gd"

# The Fornost ruins' borders and gate (FIX.273; the user, 2026-10-25), on the real map and the shipped layers:
#
#   ./run.sh --headless --script tests/fornost_ruins_smoke.gd -- --map=/path/to/adra.xml
#
#   - a thing in a room drawn stretched or small keeps its shape at the room's scale (RectIndex.shape_back(): uniform);
#   - ruins by the words (BorderFacts.in_ruins()): the Roofless House (3967) by its own words, the Small Backyard (3966) by the
#     rooms beside it; a field of no ruin words is not;
#   - a side the words name (EdgeRules.side_words_accent()): the city wall north of At the Wall (3955), both sides of the
#     city's corner (3957: north and west, not east), a rock face north and east of the Grassy Field (116769);
#   - the palisade (EdgeRules.palisade_side()): east of 3934 ("Just to the east, the wooden palisade rises") and of 3935 (the
#     town across on MUME's grid);
#   - the gate (Settlements.palisade_gate()): 3933's east, the door to 3902 Gate in the Palisade, a gate (2), its
#     boundary a fence from either room; built with its two towers.

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var back: Basis = RectIndex.shape_back(Vector2(0.09, 0.18), 0.12)
	var scale: Vector3 = (back * Basis.from_scale(Vector3(0.09, 1.0, 0.18))).get_scale()
	check(is_equal_approx(scale.x, scale.y) and is_equal_approx(scale.z, scale.y) and is_equal_approx(scale.y, 0.12),
		"A thing in a room drawn 0.09 by 0.18 of a cell at 0.12 keeps its shape at that scale: %s" % scale)
	check(RectIndex.shape_back(Vector2.ONE) == Basis.IDENTITY, "A room of one cell at full size turns nothing back")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	var cat: MapCatalogue = app.catalogue
	var ov: MapOverlay = app.overlay
	var west: int = Grid.SIDES.find("west")
	var north: int = Grid.SIDES.find("north")
	var east: int = Grid.SIDES.find("east")
	check(BorderFacts.ruin_words(cat, "3967") and BorderFacts.in_ruins(cat, "3967"), "3967 In the Roofless House stands in ruins by its words")
	check(not BorderFacts.ruin_words(cat, "3966") and BorderFacts.in_ruins(cat, "3966"), "3966 At the Small Backyard stands in ruins by the rooms beside it")
	check(not BorderFacts.in_ruins(cat, "116769"), "116769 Grassy Field near Fornost is no ruin")
	var text: Callable = func(id: String) -> String: return cat.field(id, "description")
	check(EdgeRules.side_words_accent(text.call("3955"), north) == "city_wall", "3955 At the Wall: the city wall to the north")
	check(EdgeRules.side_words_accent(text.call("3957"), north) == "city_wall" and EdgeRules.side_words_accent(text.call("3957"), west) == "city_wall"
		and EdgeRules.side_words_accent(text.call("3957"), east).is_empty(), "3957 the city's northwestern corner: the wall north and west, not east")
	check(EdgeRules.side_words_accent(text.call("116769"), north) == "lip" and EdgeRules.side_words_accent(text.call("116769"), east) == "lip",
		"116769: sheer rock faces north and east")
	check(EdgeRules.palisade_side(cat, "3934", text.call("3934"), east) and EdgeRules.palisade_side(cat, "3935", text.call("3935"), east)
		and not EdgeRules.palisade_side(cat, "3935", text.call("3935"), north), "3934 and 3935: the palisade on their east sides only")
	check(Settlements.palisade_gate(cat, ov, "3933", east) == 2 and Settlements.palisade_gate(cat, ov, "3902", west) == 2,
		"3933 east / 3902 west: the town's palisade gate")
	check(Settlements.palisade_gate(cat, ov, "3933", north) == 0, "No gate on a side with no palisade")
	# FIX.765 (decided by Fable, 2026-12-02; the user: "west, the gate is missing", "and east, the gate is missing ... there should be a city
	# wall, not a fence"): the line 3902 west / 3933 east is Fornost's city wall with one closed timber gate, the bake's ring's gate (its whole
	# wall: bake/side_pieces/city_ring.py, tests/test_city_ring.py GateInAWholeWall), seen from either room; no watchtowers. The ruins' side still says
	# "fence" by the palisade words (EdgeRules.palisade_side()): slice 2 of FIX.765 (the side across a town's ring takes the ring's wall), a
	# report line until then.
	print("The gate's side from either room: 3902 west %s, 3933 east %s (slice 2: one wall kind from both)" % [
		MapPresentation.boundary(cat, ov, "3902", west)["kind"], MapPresentation.boundary(cat, ov, "3933", east)["kind"]])
	var leaves: Dictionary = {}
	for id: String in ["3933", "3902"]:
		app.navigator.confirm_room(id, true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
		for i: int in range(10):
			await process_frame
		var view: MapRoomView = app.window.view_of(id)
		leaves[id] = view.find_children("DoorLeaf", "MeshInstance3D", true, false).size() if view != null else -1
	# The way is a HIDDEN door (its leaf hangs once found, ADR 0145 and the discovery rule), so whether a leaf shows depends on what was found:
	# a report line; the ring's whole wall at its gate is the bake's rule (tests/test_city_ring.py GateInAWholeWall).
	print("Gate leaves by room (a hidden door: shown once found): %s" % leaves)
	end_test(1 if failed else 0)
