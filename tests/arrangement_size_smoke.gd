# tier: map
extends "res://tests/test_support.gd"

# What the words set out (columns, PropArrangement.spots()) in a room drawn over more than a cell (FIX.119: "the count
# does not grow with a room larger than a cell"). A room larger than a cell is drawn stretched over its cells
# (MapLayout.dims_of()), its contents at their own shape, so places worked out for a room of a cell stood twice as far
# apart and twice as far off the walls in a room two cells across: Cargo Road (34358, Moria, 2 by 2) had six columns
# 10.4 apart, 2.6 off two of its walls. Mapless: the places for a room of a cell are as they were, and a larger room's
# stand as far apart and as far off its walls as a cell's, more of them, over every walled side. With a map, Cargo Road
# itself, built at its size.
#
#   ./run.sh --headless --script tests/arrangement_size_smoke.gd [-- --map=/path/to/adra.xml]

var failed: bool = false

const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]

func positions(found: Array[Dictionary], scale: Vector2 = Vector2.ONE) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for spot: Dictionary in found:
		var at: Vector3 = spot["position"]
		result.append(Vector3(at.x * scale.x, 0.0, at.z * scale.y))
	return result

## The least distance between two of `points`.
func closest(points: Array[Vector3]) -> float:
	var least: float = INF
	for a: int in range(points.size()):
		for b: int in range(a + 1, points.size()):
			least = minf(least, points[a].distance_to(points[b]))
	return least

func run() -> void:
	var walls: Array[bool] = [true, true, true, true]
	var shut: Array[bool] = [false, false, false, false]
	var through: Array[bool] = [false, true, false, true]
	var plans: Array[Dictionary] = [
		{"kind": "walls", "plural": true, "count": 0}, {"kind": "rows", "plural": true, "count": 0},
		{"kind": "rows", "plural": true, "count": 4}, {"kind": "flank", "plural": true, "count": 2, "toward": "north"},
		{"kind": "corners", "plural": true, "count": 0}, {"kind": "ring", "plural": true, "count": 0},
		{"kind": "", "plural": true, "count": 0}, {"kind": "", "plural": true, "count": 8}, {"kind": "", "plural": true, "count": 2},
	]
	# A room of a cell, and one smaller (not stretched here): as before, whatever `stretch` it is handed.
	for plan: Dictionary in plans:
		for open: Array[bool] in [shut, through]:
			var before: Array[Dictionary] = PropArrangement.spots(plan, NORMALS, walls, open, shut)
			check(PropArrangement.spots(plan, NORMALS, walls, open, shut, false, Vector2.ONE) == before
				and PropArrangement.spots(plan, NORMALS, walls, open, shut, false, Vector2(0.5, 0.75)) == before,
				"%s, ways %s: a room of a cell or less stands them as before (%d)" % [plan, open, before.size()])
	check(PropArrangement.spots(plans[0], NORMALS, walls, shut, shut).size() == 12, "Against four walls of a cell: twelve")
	# A ring leaves room to walk between its neighbours and in its middle (FIX.429: eight in the centre stood 2.0 apart).
	for around: int in [4, 6, 8, 10]:
		var ring: Array[Vector3] = positions(PropArrangement.spots({"kind": "centre", "plural": true, "count": around}, NORMALS, walls, shut, shut))
		check(ring.size() == around and closest(ring) >= PropArrangement.RING_APART - 0.01,
			"A ring of %d stands its neighbours %.2f apart (at least %.1f)" % [around, closest(ring), PropArrangement.RING_APART])
	# Two cells by two: against the walls, as far apart and as far off them as in a cell, on all four walls, at most MOST.
	var big := Vector2(2.0, 2.0)
	var real: Array[Vector3] = positions(PropArrangement.spots(plans[0], NORMALS, walls, shut, shut, false, big), big)
	var half: float = Grid.SIZE * big.x * 0.5
	var sides: Dictionary = {}
	var off_wall: bool = true
	for at: Vector3 in real:
		var out: float = maxf(absf(at.x), absf(at.z))
		off_wall = off_wall and absf(half - out - PropArrangement.OFF_WALL) < 0.01
		sides[Vector2i(int(signf(at.x)), 0) if absf(at.x) >= absf(at.z) else Vector2i(0, int(signf(at.z)))] = true
	check(real.size() == PropArrangement.MOST, "Against the walls of a room 2 by 2: %d, MOST" % real.size())
	check(off_wall, "%s off its walls, as in a cell: %s" % [PropArrangement.OFF_WALL, str(real)])
	check(sides.size() == 4, "On all four walls: %s" % str(sides.keys()))
	check(closest(real) >= 5.0, "As far apart as along a cell's wall at the least: %.2f" % closest(real))
	# Rows down a hall a cell and a half long (A Great Hall, 34277): more of them, as far apart as in a cell.
	var hall := Vector2(1.0, 1.5)
	var rows: Array[Vector3] = positions(PropArrangement.spots(plans[1], NORMALS, walls, through, shut, false, hall), hall)
	check(rows.size() == 8 and closest(rows) >= 5.3, "Two rows down a hall 1.5 long: %d, %.2f apart" % [rows.size(), closest(rows)])
	var corners: Array[Vector3] = positions(PropArrangement.spots(plans[4], NORMALS, walls, shut, shut, false, big), big)
	var in_corner: bool = corners.size() == 4
	for at: Vector3 in corners:
		in_corner = in_corner and is_equal_approx(absf(at.x), half - (Grid.SIZE * 0.5 - PropArrangement.CORNER)) \
			and is_equal_approx(absf(at.z), half - (Grid.SIZE * 0.5 - PropArrangement.CORNER))
	check(in_corner, "In a room 2 by 2 the corners' columns stand in its corners: %s" % str(corners))
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			check_cargo_road(argument.trim_prefix("--map="))
	end_test(1 if failed else 0)

## Cargo Road (34358), drawn 2 by 2 by the shipped layers, "columns" along its walls.
func check_cargo_road(map_path: String) -> void:
	var catalogue := MapCatalogue.new()
	check(catalogue.load_map(map_path), "The map loads: " + catalogue.error)
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	var overlay := MapOverlay.new()
	overlay.seeding = RoomSeeding.seeded_items
	check(OverlayMerge.load_files(overlay, MapOverlay.DEFAULTS, catalogue), "The shipped layers load: " + overlay.error)
	catalogue.layout = LayoutPipeline.relayout(catalogue, overlay).layout
	var id: String = "34358"
	if not catalogue.rooms.has(id):
		check(false, "The map has Cargo Road (%s)" % id)
		return
	var dims: Vector2 = catalogue.layout.dims_of(id)
	check(dims.x >= 2.0 and dims.y >= 2.0, "Cargo Road is drawn over 2 by 2 cells: %s" % dims)
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	if not view.has_node("Props"):
		MapProps.build(view, catalogue, overlay)
	var real: Array[Vector3] = []
	if view.has_node("Props"):
		for child: Node in view.get_node("Props").get_children():
			if str(child.get_meta("kind", "")) == "column":
				var at: Vector3 = (child as Node3D).position
				real.append(Vector3(at.x * dims.x, 0.0, at.z * dims.y))
	var near_wall: bool = true
	for at: Vector3 in real:
		var off_x: float = Grid.SIZE * dims.x * 0.5 - absf(at.x)
		var off_z: float = Grid.SIZE * dims.y * 0.5 - absf(at.z)
		near_wall = near_wall and minf(off_x, off_z) < 2.0
	print("cargo road: %d columns at %s" % [real.size(), str(real)])
	check(real.size() > 6, "Cargo Road stands more columns than a room of a cell's walls would: %d" % real.size())
	check(near_wall, "Each stands against a wall, within 2.0 of it")
	check(closest(real) >= 5.0 and closest(real) < 8.0, "As far apart as along a cell's wall: %.2f" % closest(real))
	view.free()
