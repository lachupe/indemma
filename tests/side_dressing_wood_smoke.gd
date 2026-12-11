# tier: fast
extends "res://tests/test_support.gd"

# FEAT.320, a wood reads its sides (SideDressing.wood_sides(), in_gap(), band()), on made-up rooms: a closed side gets the band, an
# open side the gap, the gap follows the exit's crossing, and no tree or low piece stands in a gap (far copies too: they ask
# keeps()/in_gap() the same way).
#
#   ./run.sh --headless --script tests/side_dressing_wood_smoke.gd

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func room_with(toward: Vector3) -> MapRoomView:
	var view := MapRoomView.new()
	var facts: Array[Dictionary] = []
	for side: int in range(4):
		facts.append({"toward": toward if side == 1 else Vector3.ZERO})
	view.sides_known = facts
	return view

func run() -> void:
	# west closed, north open, east closed, south closed
	var open: Array = [false, true, false, false]
	var room := room_with(Vector3.ZERO)
	SideDressing.wood_sides(room, open)
	check_eq(SideDressing.closed_sides(), [0, 2, 3] as Array[int], "the closed sides are the ones with no way out")
	# the gap: on the north way (-z), clear of trunks near its line, open to the sides far from it
	check(SideDressing.state().in_gap("tree_oak", Vector3(0.0, 0.0, -3.0)), "a trunk on the way is in the gap")
	check(not SideDressing.state().in_gap("tree_oak", Vector3(0.0, 0.0, 3.0)), "a trunk on the closed south side's way is not in a gap")
	check(not SideDressing.state().in_gap("tree_oak", Vector3(SideDressing.GAP_TREE + 0.3, 0.0, -3.0)), "a trunk clear of the way's width stands")
	check(SideDressing.state().in_gap("bush", Vector3(SideDressing.GAP_LOW - 0.2, 0.0, -3.0)), "undergrowth within its width is in the gap")
	check(not SideDressing.state().in_gap("bush", Vector3(SideDressing.GAP_LOW + 0.2, 0.0, -3.0)), "undergrowth clear of its width stands")
	check(SideDressing.GAP_LOW < SideDressing.GAP_TREE, "undergrowth keeps a narrower gap than a trunk")
	check(not SideDressing.state().keeps("bush", Vector3(0.0, 0.0, -3.0)), "keeps() refuses a piece in the gap (far copies ask it)")
	# a few trunks stand back in the gap's outer part (by hash), none in its inner part nearer the middle
	var inner: int = 0
	var outer: int = 0
	for i: int in range(200):
		var along: float = SideDressing.GAP_TREE_OUTER + 0.02 + float(i % 10) * 0.05
		if SideDressing.state().in_gap("tree_oak", Vector3(along, 0.0, -1.0 - float(i) * 0.001)):
			inner += 1
		if not SideDressing.state().in_gap("tree_oak", Vector3(along, 0.0, -7.0 - float(i) * 0.01)):
			outer += 1
	check_eq(inner, 200, "no trunk stands in the gap's inner part")
	check(outer > 0 and outer < 200, "some trunks, not all, stand back in the gap's outer part (got %d of 200)" % outer)
	# the gap follows the exit's crossing
	var shifted := room_with(Vector3(4.0, 0.0, 0.0))
	SideDressing.wood_sides(shifted, open)
	check(SideDressing.state().in_gap("tree_oak", Vector3(4.0, 0.0, -7.0)), "the gap runs to the way's crossing")
	check(not SideDressing.state().in_gap("tree_oak", Vector3(-4.0, 0.0, -7.0)), "and not to where it is not")
	# the band: closed sides only, close to their line
	SideDressing.wood_sides(room, open)
	var groups: Dictionary[String, Array] = {}
	var points: Array[Vector3] = []
	var stand: Callable = func(point: Vector3) -> void: points.append(point)
	var rng := RandomNumberGenerator.new()
	rng.seed = 320
	SideDressing.band(groups, room, rng, Vector2i(3, 3), stand, ["bush", "fern"])
	check_eq(points.size(), 9, "each closed side stands its trunks")
	var north: int = 0
	for point: Vector3 in points:
		if point.z < -(Grid.SIZE * 0.5 - SideDressing.BAND) and absf(point.x) < 4.0:
			north += 1
		check(maxf(absf(point.x), absf(point.z)) > Grid.SIZE * 0.5 - SideDressing.BAND, "a band trunk stands in the band, not the room's middle")
	check_eq(north, 0, "the open north side has no band")
	SideDressing.end()
	check(not SideDressing.state().in_gap("tree_oak", Vector3(0.0, 0.0, -3.0)), "end() clears the gaps")
	print("Side dressing wood smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
