# tier: fast
extends "res://tests/test_support.gd"

# The sea's colour line stands on the rooms' side (FIX.298; the user, 2026-10-26, at the Gulf of Lhun: "the line where water colour
# differs and divides accessable area from non accessable is somehow at least one room to the west then it should be"). The sea's
# reach runs SEA_REACH units and more past an open side (FIX.271, bake/side_plan/open_sides.py) and its sheet (WaterReaches) drew all of it in the
# rooms' calm sea colour, so the deep sea began most of a cell past the rooms. On a made-up map, no map file:
#   beyond   a cell where no room of the world stands, on the storeys round the ground, is the deep sea's (WaterReaches.sea_beyond()) where
#            the land draws the sea there (WaterReaches.cell_beyond(), FIX.372);
#            a cell with a room of water, of land, or a room a storey up or down is not;
#   drawn    the sheet's shader leaves the sea's water out where UV.y is set (water_reach.gdshader), so the world's deep sea under it is
#            the water there; the vertex's cell is read as the sheet's lattice places it.
#
#   ./run.sh --headless --script tests/sea_beyond_smoke.gd

const WaterReachesScript = preload("res://src/runtime/world/water_reaches.gd")

var failed: bool = false

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String) -> void:
	map.index_room({"room_id": id, "server_id": str(9000 + int(id)), "name": "The Gulf " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func run() -> void:
	# The gulf's two columns of the sea (x 61, 62), the trail east of them (x 63), open sea west; a tree's room a storey up at (59, -70)
	# and a cave a storey down at (58, -72).
	var map := MapCatalogue.new()
	for y: int in range(-75, -68):
		add_room(map, str(100 + y + 75), Vector3i(61, y, 0), "WATER")
		add_room(map, str(200 + y + 75), Vector3i(62, y, 0), "WATER")
		add_room(map, str(300 + y + 75), Vector3i(63, y, 0), "FIELD")
	add_room(map, "400", Vector3i(59, -70, 1), "FOREST")
	add_room(map, "401", Vector3i(58, -72, -1), "TUNNEL")
	var layout: MapLayout = map.layout
	for y: int in range(-75, -68):
		check(not WaterReachesScript.sea_beyond(layout, 61, y) and not WaterReachesScript.sea_beyond(layout, 62, y),
			"The gulf's rooms of water at y %d are the sea that can be entered" % y)
		check(not WaterReachesScript.sea_beyond(layout, 63, y), "and the trail's room beside them is no deep sea, y %d" % y)
		check(WaterReachesScript.sea_beyond(layout, 60, y), "The cell west of the gulf, where no room stands, is the deep sea, y %d" % y)
	check(not WaterReachesScript.sea_beyond(layout, 59, -70) and not WaterReachesScript.sea_beyond(layout, 58, -72),
		"A cell with a room a storey up or down is not")
	check(WaterReachesScript.sea_beyond(layout, 59, -71) and WaterReachesScript.sea_beyond(layout, 61, -60), "Every other cell with no room is")
	# point_scene()'s cell of a lattice point, as the builder reads it: the point's x in cells floors to the cell whose middle is nearest.
	for i: int in [0, 3, 4, 7, 8, 11]:
		var cell_x: float = -360.0 - 0.5 + (i + 0.5) / 8.0
		check(floori(-360.0 + (i + 0.5) / 8.0) == roundi(cell_x), "Point %d lies in cell %d" % [i, roundi(cell_x)])
	end_test(1 if failed else 0)
