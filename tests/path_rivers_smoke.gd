# tier: fast
extends "res://tests/test_support.gd"

# A river's channel over free cells (path rules package P6, docs/current/ground-and-ways.md, "Trodden paths", W-river): water A and water B
# two cells apart with no room between, an exit east from A to B, are a W path with `river`. With MapLayout.paths_drawn
# on, the free cell reads as the river's (LayoutLand.river_cell(), GroundEdges.cell_room()), so A's and B's channels
# open towards it (MapTerrain.course_sides() 1.0) and A's shore does not turn round it as land (MapTerrain.land_cells());
# off, the cell is the land between the rooms as before. A made-up map, no map file, the fast tier.
#
#   ./run.sh --headless --script tests/path_rivers_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map := MapCatalogue.new()
	# The river runs west to east: water at x -1, 0, 2 and 3, the free cell at 1; fields north and south of the water.
	LayoutOrder.add_room(map, "9", Vector3i(-1, 0, 0), "WATER", {"east": "10"})
	LayoutOrder.add_room(map, "10", Vector3i(0, 0, 0), "WATER", {"west": "9", "east": "12"})
	LayoutOrder.add_room(map, "12", Vector3i(2, 0, 0), "WATER", {"west": "10", "east": "19"})
	LayoutOrder.add_room(map, "19", Vector3i(3, 0, 0), "WATER", {"west": "12"})
	var k: int = 20
	for x: int in [-1, 0, 2, 3]:
		for y: int in [1, -1]:
			LayoutOrder.add_room(map, str(k), Vector3i(x, y, 0), "FIELD")
			k += 1
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var layout: MapLayout = map.layout
	LayoutLand.set_land(layout, func(_x: int, _y: int) -> float: return 0.0)
	LayoutSpaces.apply_spaces(layout, {}, null, {})
	PathRules.find_all(layout, map, overlay, null)
	var record: PathRecord = layout.path_of("10", "east")
	check(record != null and record.kind == PathRecord.W and record.river and record.cells == [Vector2i(1, 0)],
		"A east to B is a W-river over the free cell: %s" % record)
	check(layout.path_of("12", "west") == record, "The way back points at the same record")
	var free := Vector3i(1, 0, 0)
	var east_bit: int = 1 << 5
	# Off: the land between the rooms.
	layout.paths_drawn = false
	check(LayoutLand.river_cell(layout, free).is_empty(), "Off, the free cell is no river's")
	check(GroundEdges.cell_room(layout, "10", 1, 0).is_empty(), "Off, A has no room's ground east")
	var a_off: Vector4 = MapTerrain.course_sides(map, overlay, "10")
	check(a_off[2] != 1.0, "Off, A's channel does not run on east: %s" % a_off)
	check(MapTerrain.land_cells(map, "10") & east_bit != 0, "Off, the cell east of A is land its shore turns round")
	# On: the channel.
	layout.paths_drawn = true
	check(LayoutLand.river_cell(layout, free) == "10", "On, the free cell is A's river: '%s'" % LayoutLand.river_cell(layout, free))
	check(GroundEdges.cell_room(layout, "10", 1, 0) == "10" and GroundEdges.cell_room(layout, "12", -1, 0) == "10",
		"On, A's ground east and B's west are the river's")
	var a_on: Vector4 = MapTerrain.course_sides(map, overlay, "10")
	var b_on: Vector4 = MapTerrain.course_sides(map, overlay, "12")
	check(a_on[2] == 1.0 and b_on[0] == 1.0, "On, A's and B's channels open towards the free cell: %s %s" % [a_on, b_on])
	check(MapTerrain.land_cells(map, "10") & east_bit == 0, "On, the cell east of A is no land")
	# A path not of a river registers nothing.
	var land_cells: int = 0
	for cell: Vector3i in layout.land.river_cells:
		land_cells += 0 if layout.land.river_cells[cell] in ["10", "12"] else 1
	check(land_cells == 0 and layout.land.river_cells.size() == 1, "Only the river's free cell is registered: %s" % [layout.land.river_cells])
	print("path_rivers: off %s, on %s / %s" % [a_off, a_on, b_on])
	print("PASS: path rivers" if not failed else "FAIL: path rivers")
	end_test(1 if failed else 0)
