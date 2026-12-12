# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func room_with(toward: Vector3, open: Array) -> DressingSite:
	var site: DressingSite = DressingSite.warm()
	var facts: Array[Dictionary] = []
	for side: int in range(4):
		facts.append({"toward": toward if side == 1 else Vector3.ZERO})
	site.sides_known = facts
	site.border_open = open
	SideDressing.wood_sides(site)
	return site

func run() -> void:
	var open: Array = [false, true, false, false]
	var room: DressingSite = room_with(Vector3.ZERO, open)
	check_eq(room.side.closed, [0, 2, 3] as Array[int], "the closed sides are the ones with no way out")
	check(room.side.in_gap("tree_oak", Vector3(0.0, 0.0, -3.0)), "a trunk on the way is in the gap")
	check(not room.side.in_gap("tree_oak", Vector3(0.0, 0.0, 3.0)), "a trunk on the closed south side's way is not in a gap")
	check(not room.side.in_gap("tree_oak", Vector3(SideDressing.GAP_TREE + 0.3, 0.0, -3.0)), "a trunk clear of the way's width stands")
	check(room.side.in_gap("bush", Vector3(SideDressing.GAP_LOW - 0.2, 0.0, -3.0)), "undergrowth within its width is in the gap")
	check(not room.side.in_gap("bush", Vector3(SideDressing.GAP_LOW + 0.2, 0.0, -3.0)), "undergrowth clear of its width stands")
	check(SideDressing.GAP_LOW < SideDressing.GAP_TREE, "undergrowth keeps a narrower gap than a trunk")
	check(not room.side.keeps("bush", Vector3(0.0, 0.0, -3.0)), "keeps() refuses a piece in the gap (far copies ask it)")
	var inner: int = 0
	var outer: int = 0
	for i: int in range(200):
		var along: float = SideDressing.GAP_TREE_OUTER + 0.02 + float(i % 10) * 0.05
		if room.side.in_gap("tree_oak", Vector3(along, 0.0, -1.0 - float(i) * 0.001)):
			inner += 1
		if not room.side.in_gap("tree_oak", Vector3(along, 0.0, -7.0 - float(i) * 0.01)):
			outer += 1
	check_eq(inner, 200, "no trunk stands in the gap's inner part")
	check(outer > 0 and outer < 200, "some trunks, not all, stand back in the gap's outer part (got %d of 200)" % outer)
	var shifted: DressingSite = room_with(Vector3(4.0, 0.0, 0.0), open)
	check(shifted.side.in_gap("tree_oak", Vector3(4.0, 0.0, -7.0)), "the gap runs to the way's crossing")
	check(not shifted.side.in_gap("tree_oak", Vector3(-4.0, 0.0, -7.0)), "and not to where it is not")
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
	print("Side dressing wood smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
