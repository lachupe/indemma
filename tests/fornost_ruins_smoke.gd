# tier: map
extends "res://tests/test_support.gd"

# The Fornost ruins' borders and gate (FIX.273; the user, 2026-10-25), on the real map and the shipped layers:
#
#   ./run.sh --headless --script tests/fornost_ruins_smoke.gd -- --map=/path/to/adra.xml
#
#   - a thing in a room drawn stretched or small keeps its shape at the room's scale (RectIndex.shape_back(): uniform);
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
	check(Settlements.palisade_gate(cat, ov, "3933", east) == 2 and Settlements.palisade_gate(cat, ov, "3902", west) == 2,
		"3933 east / 3902 west: the town's palisade gate")
	check(Settlements.palisade_gate(cat, ov, "3933", north) == 0, "No gate on a side with no palisade")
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
	print("Gate leaves by room (a hidden door: shown once found): %s" % leaves)
	end_test(1 if failed else 0)
