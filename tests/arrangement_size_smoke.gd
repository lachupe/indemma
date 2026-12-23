# tier: fast
extends "res://tests/test_support.gd"


var failed: bool = false

const NORMALS: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]

func positions(found: Array[Dictionary], scale: Vector2 = Vector2.ONE) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for spot: Dictionary in found:
		var at: Vector3 = spot["position"]
		result.append(Vector3(at.x * scale.x, 0.0, at.z * scale.y))
	return result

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
	for plan: Dictionary in plans:
		for open: Array[bool] in [shut, through]:
			var before: Array[Dictionary] = PropArrangement.spots(plan, NORMALS, walls, open, shut)
			check(PropArrangement.spots(plan, NORMALS, walls, open, shut, false, Vector2.ONE) == before
				and PropArrangement.spots(plan, NORMALS, walls, open, shut, false, Vector2(0.5, 0.75)) == before,
				"%s, ways %s: a room of a cell or less stands them as before (%d)" % [plan, open, before.size()])
	check(PropArrangement.spots(plans[0], NORMALS, walls, shut, shut).size() == 12, "Against four walls of a cell: twelve")
	check(PropArrangement.pier_words("in the water", "an abandoned pier") and not PropArrangement.pier_words("by the wall", "a pier")
		and not PropArrangement.pier_words("in the water", "a flooded cavern"), "Pillars in the water of a pier are its piles")
	for count: int in [3, 5]:
		var line: Array[Vector3] = positions(PropArrangement.pier(count, through, "planks in an S-shape landing"))
		var straight: Array[Vector3] = positions(PropArrangement.pier(count, through, "a pier"))
		check(line.size() == count and straight.size() == count and closest(line) >= 2.0, "A pier of %d stands %d piles apart" % [count, line.size()])
		check(straight.all(func(at: Vector3) -> bool: return is_equal_approx(at.x, straight[0].x)), "Straight where the words bend nothing: %s" % str(straight))
		check(line.any(func(at: Vector3) -> bool: return at.x > straight[0].x + 0.5) and line.any(func(at: Vector3) -> bool: return at.x < straight[0].x - 0.5),
			"An S swings to both sides: %s" % str(line))
		var one_side: Array[bool] = [false, true, true, false]
		var beside: Array[Vector3] = positions(PropArrangement.pier(count, one_side, "planks in an S-shape landing"))
		check(beside.all(func(at: Vector3) -> bool: return at.x <= -1.5), "A way in the east: the piles stand to the west: %s" % str(beside))
		var all_open: Array[bool] = [true, true, true, true]
		var crossed: Array[Vector3] = positions(PropArrangement.pier(count, all_open, "planks in an S-shape landing"))
		check(crossed.size() == count and crossed.all(func(at: Vector3) -> bool: return absf(at.x) >= 1.5 and absf(at.z) >= 1.5),
			"Ways on every side: no pile on a line from the middle to one: %s" % str(crossed))
	for around: int in [4, 6, 8, 10]:
		var ring: Array[Vector3] = positions(PropArrangement.spots({"kind": "centre", "plural": true, "count": around}, NORMALS, walls, shut, shut))
		check(ring.size() == around and closest(ring) >= PropArrangement.RING_APART - 0.01,
			"A ring of %d stands its neighbours %.2f apart (at least %.1f)" % [around, closest(ring), PropArrangement.RING_APART])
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
	var hall := Vector2(1.0, 1.5)
	var rows: Array[Vector3] = positions(PropArrangement.spots(plans[1], NORMALS, walls, through, shut, false, hall), hall)
	check(rows.size() == 8 and closest(rows) >= 5.3, "Two rows down a hall 1.5 long: %d, %.2f apart" % [rows.size(), closest(rows)])
	var corners: Array[Vector3] = positions(PropArrangement.spots(plans[4], NORMALS, walls, shut, shut, false, big), big)
	var in_corner: bool = corners.size() == 4
	for at: Vector3 in corners:
		in_corner = in_corner and is_equal_approx(absf(at.x), half - (Grid.SIZE * 0.5 - PropArrangement.CORNER)) \
			and is_equal_approx(absf(at.z), half - (Grid.SIZE * 0.5 - PropArrangement.CORNER))
	check(in_corner, "In a room 2 by 2 the corners' columns stand in its corners: %s" % str(corners))
	end_test(1 if failed else 0)
