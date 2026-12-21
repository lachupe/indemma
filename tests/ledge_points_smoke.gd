# tier: fast
extends "res://tests/test_support.gd"

# A ledge's course and its two legs, point by point (FIX.1305): GroundLedges.planned() on the made-up lands of
# tests/fixtures/ledge_points.json gives the points the Python planner gave (tests/test_ledge_points.py holds bake/ways/ledge_course.py to
# the same file), nothing where it gave nothing, and refuses the same legs. No map is read.
#
#   ./run.sh --headless --script tests/ledge_points_smoke.gd

const FIXTURE: String = "res://tests/fixtures/ledge_points.json"
const NEAR: float = 0.002

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

static func land(heights: Array, low: float, step: float) -> Callable:
	return func(x: float, z: float) -> float:
		var u: float = (x - low) / step
		var w: float = (z - low) / step
		var i: int = clampi(int(floorf(u)), 0, (heights[0] as Array).size() - 2)
		var j: int = clampi(int(floorf(w)), 0, heights.size() - 2)
		var s: float = u - i
		var t: float = w - j
		var near: float = float(heights[j][i]) + (float(heights[j][i + 1]) - float(heights[j][i])) * s
		var far: float = float(heights[j + 1][i]) + (float(heights[j + 1][i + 1]) - float(heights[j + 1][i])) * s
		return near * (1.0 - t) + far * t

static func points(said: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p: Array in said:
		out.append(Vector3(float(p[0]), float(p[1]), float(p[2])))
	return out

static func off(got: PackedVector3Array, wanted: PackedVector3Array) -> float:
	if got.size() != wanted.size():
		return INF
	var worst: float = 0.0
	for i: int in range(got.size()):
		worst = maxf(worst, (got[i] - wanted[i]).abs()[(got[i] - wanted[i]).abs().max_axis_index()])
	return worst

func run() -> void:
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	var refused: int = 0
	for case: Dictionary in doc["cases"]:
		var height_at: Callable = land(case["heights"], float(doc["low"]), float(doc["step"]))
		var face: Array = [int(case["face"][0]), int(case["face"][1])]
		var got: Dictionary = GroundLedges.planned(height_at, {"profile": points(case["profile"]), "face": face, "faces": [face]})
		var course: PackedVector3Array = points(case["course"])
		var legs: Array = got.get("legs", [])
		check(off(got.get("course", PackedVector3Array()), course) < NEAR, "%s: the course's %d points" % [case["name"], course.size()])
		check(legs.size() == (case["legs"] as Array).size(), "%s: %d legs" % [case["name"], (case["legs"] as Array).size()])
		for k: int in range(mini(legs.size(), (case["legs"] as Array).size())):
			check(off(legs[k], points(case["legs"][k])) < NEAR, "%s: leg %d's points" % [case["name"], k])
		for word: String in case.get("refused", {}):
			var said: Dictionary = case["refused"][word]
			var end: Vector3 = course[1] if str(said["end"]) == "foot" else course[course.size() - 2]
			check(not GroundLedges.leg_walks(height_at, course, points(said["leg"]), end), "%s: refused" % word)
			refused += 1
	check(refused >= 9, "the refused legs were asked: %d" % refused)
	print("ledge_points_smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)
