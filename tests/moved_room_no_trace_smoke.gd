# tier: fast
extends "res://tests/test_support.gd"

# A moved room leaves no trace at its old cell (ADR 0187, FIX.732; the user, 2026-11-30: "The room was moved, why should there
# be anything at all? The room should have no trace of the previous content. No box, no effects on terrain or anything."):
# a cell a room left that the world itself draws elsewhere -- put there by a hand or a rule, or a miniature's room realised
# into the world -- is no hole (SpaceNesting.holes()), so no closed box (MapWindow.build_mass()) stands on it.
#
# The rule (no_trace()) holds on any map: every hole of the world is the cell of a room the world does not draw (a room
# taken into an instance); none is left only by rooms the world draws off their cell. On a made-up town of streets: one
# room a hand moved far off, one a miniature drawn far off, and one taken into an instance, whose house keeps its box in
# the town (the rule is not empty).
#
#   ./run.sh --headless --script tests/moved_room_no_trace_smoke.gd

const SpaceFixture = preload("res://tests/space_fixture.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

## Room id of the town's cell (x, y): five streets wide, three deep.
static func id_at(x: int, y: int) -> String:
	return str(1 + x + 5 * y)

## The town: every cell a street (CITY) joined to its east and north neighbours.
static func town() -> Dictionary:
	var rooms: Dictionary = {}
	for y: int in range(3):
		for x: int in range(5):
			var exits: Dictionary = {}
			if x > 0:
				exits["west"] = id_at(x - 1, y)
			if x < 4:
				exits["east"] = id_at(x + 1, y)
			if y > 0:
				exits["south"] = id_at(x, y - 1)
			if y < 2:
				exits["north"] = id_at(x, y + 1)
			rooms[id_at(x, y)] = {"cell": Vector3i(x, y, 0), "terrain": "CITY", "exits": exits}
	return rooms

## The cells of the world's holes no room the world does not draw left: each a trace of a room drawn elsewhere in the world.
## Empty on any correct map.
static func no_trace(layout: MapLayout) -> Array[Vector3i]:
	var left_by_other_frame: Dictionary[Vector3i, bool] = {}
	for room: String in layout.rooms:
		if layout.frame_of(room) != MapLayout.WORLD:
			left_by_other_frame[layout.mmapper_cell(room)] = true
	var traces: Array[Vector3i] = []
	for cell: Vector3i in SpaceNesting.holes(layout, MapLayout.WORLD):
		if not left_by_other_frame.has(cell):
			traces.append(cell)
	return traces

func run() -> void:
	var map: MapCatalogue = made_up_catalogue(town())
	var moved: String = id_at(1, 1)
	var mini: String = id_at(3, 1)
	var kept: String = id_at(2, 2)
	map.layout.apply_spaces(SpaceFixture.section({
		"space:yard": {"rooms": [mini], "front": "%s east" % id_at(2, 1), "origin": "hand", "display": "miniature",
			"portals": {"%s east" % id_at(2, 1): {"at": [30, 35], "size": [1, 1]}}},
		"space:house": {"rooms": [kept], "front": "%s north" % id_at(2, 1), "origin": "hand", "display": "instance"},
	}), null, {moved: {"at": [30, 30, 0]}})
	var layout: MapLayout = map.layout
	var holes: Array[Vector3i] = SpaceNesting.holes(layout, MapLayout.WORLD)
	# The made-up moves took: the hand's room off its cell in the world, the miniature's realised far off, the house's in its instance.
	check(layout.frame_of(moved) == MapLayout.WORLD and layout.cell_of(moved) != layout.mmapper_cell(moved),
		"A hand moved %s off its cell in the world: %s from %s" % [moved, layout.cell_of(moved), layout.mmapper_cell(moved)])
	check(layout.realised(mini) and layout.frame_of(mini) == MapLayout.WORLD,
		"The miniature's room %s is realised into the world: frame %s" % [mini, layout.frame_of(mini)])
	check(layout.frame_of(kept) != MapLayout.WORLD, "The house's room %s is drawn in its instance: frame %s" % [kept, layout.frame_of(kept)])
	check(not holes.has(layout.mmapper_cell(moved)), "No hole box where the hand's room %s stood, %s: %s" % [moved, layout.mmapper_cell(moved), holes])
	check(not holes.has(layout.mmapper_cell(mini)), "No hole box where the miniature's room %s stood, %s: %s" % [mini, layout.mmapper_cell(mini), holes])
	check(holes.has(layout.mmapper_cell(kept)) or layout.covered(MapLayout.WORLD, layout.mmapper_cell(kept)),
		"The instance's house %s keeps its building in the town at %s (a box or its footprint): %s" % [kept, layout.mmapper_cell(kept), holes])
	var traces: Array[Vector3i] = no_trace(layout)
	check(traces.is_empty(), "Every hole of the world is a cell a room of another frame left; these only a room drawn elsewhere: %s" % [traces])
	print("Moved room no trace smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
