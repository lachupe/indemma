# tier: fast
extends "res://tests/test_support.gd"

# A stone nobody can see is not planned (FIX.1352; the user at 116749, 2026-12-25: round shadows along a wall with no stone
# over them). Settling sets a stone on the lowest ground round its footprint; on a canyon wall that is under the rock, and
# since land casts no shadow the buried stone threw its own through the wall onto the floor. No map:
#   buried   DressingPlan.of() keeps no rock that lies wholly under the drawn ground;
#   kept     the rocks on flat ground and on a gentle slope stay, tinted as before.
#
#   ./run.sh --headless --script tests/stones_buried_smoke.gd

var failed: bool = false

## A canyon: a flat floor at 0, a gentle slope up west of x = -4, a wall rising 6 a unit east of x = 2.
static func canyon(points: PackedVector3Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for at: Vector3 in points:
		out.append(clampf((at.x - 2.0) * 6.0, 0.0, 30.0) + maxf(-4.0 - at.x, 0.0) * 0.3)
	return out

static func plan_of(at: Array[float]) -> DressingPlan:
	var site := DressingSite.new()
	site.key = "stones-buried"
	site.terrain = "MOUNTAINS"
	site.keep_outs = DressingKeepOuts.new()
	site.land = true
	site.heights = canyon
	var poses: Array = []
	for x: float in at:
		poses.append(Transform3D(Basis(), Vector3(x, 0.0, 0.0)))
	var groups: Dictionary[String, Array] = {"boulder": poses}
	return DressingPlan.of(site, groups, ":stones", false)

func run() -> void:
	var walled: DressingPlan = plan_of([4.0, 0.0, -6.0])
	var open_ground: DressingPlan = plan_of([0.0, 0.0, -6.0])
	var rows: DressingRows = walled.rows[0]
	check(open_ground.rows[0].size() == 3, "flat ground and a gentle slope keep their stones, got %d of 3" % open_ground.rows[0].size())
	check(rows.size() == 2, "the stone buried in the canyon wall is not planned, got %d rows of 3 stones" % rows.size())
	check(rows.own == 2 and (walled.settled["boulder"] as Array).size() == 2, "own and settled count the standing stones only")
	if rows.size() == 2:
		check(rows.colour[0] == open_ground.rows[0].colour[1], "the stones left keep their own tint")
	end_test()
