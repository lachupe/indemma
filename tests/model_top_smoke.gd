# tier: fast
extends "res://tests/test_support.gd"

const STEEPEST: float = 50.0
const LONGEST: float = 2.0 * ModelTop.ON_CLIMB
const RISE: float = 0.6

func _initialize() -> void:
	run.call_deferred()

func check_steps(key: String, top: ModelTop) -> void:
	for i: int in range(1, top.climb.size()):
		var on := top.climb[i] - top.climb[i - 1]
		check(on.length() < LONGEST and rad_to_deg(atan2(absf(on.y), Vector2(on.x, on.z).length())) <= STEEPEST, "%s climbs in steps a figure can take, at %d" % [key, i])

func check_record(key: String, top: ModelTop) -> void:
	check(not top.foot.is_empty() and not top.gem.is_empty() and top.climb.size() >= 2, key + " names its model, the room below and a climb")
	check_steps(key, top)
	if top.heights.is_empty():
		check(top.climb[-1].y > top.climb[0].y, key + " climbs up from the room below")
		return
	var columns: int = TypedRead.arr_of(top.heights[0]).size()
	check(top.heights.size() >= 2 and columns >= 2, key + " has a grid of heights")
	check(top.heights.all(func(line: Variant) -> bool: return TypedRead.arr_of(line).size() == columns), key + " has a full grid")
	var last := top.climb[-1]
	check(absf(top.height(last) - last.y) <= RISE, key + " climbs onto its top")
	check(top.holds(top.spot()), key + " is stood on inside its edge")

func check_place() -> void:
	var top := ModelTop.read({"foot": "below", "gem": "rock", "corner": [-2.0, 1.0], "step": 2.0,
		"heights": [[10.0, 12.0, 12.0], [10.0, 12.0, 14.0]], "climb": [[3.0, 0.0, 0.0], [0.0, 11.0, 2.0]]})
	top.room = "above"
	top.place = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(100.0, 5.0, 50.0))
	var at := func(x: float, z: float) -> Vector3: return top.place * Vector3(x, 0.0, z)
	check(is_equal_approx(top.height(at.call(-1.0, 1.0) as Vector3), 16.0), "a height lies between its corners")
	check(is_equal_approx(top.height(at.call(1.0, 3.0) as Vector3), 18.0), "the far corner of the grid is read")
	check(is_equal_approx(top.height(at.call(9.0, 9.0) as Vector3), 19.0), "past the edge the edge's height holds")
	check(top.holds(top.spot()) and top.rect().has_point(Vector2(top.spot().x, top.spot().z)), "the middle is on the top")
	check(top.rect().size.is_equal_approx(Vector2(2.0, 4.0)), "a turned model turns its top")
	check(not top.holds(at.call(-2.0, 2.0) as Vector3), "a body stays off the edge")
	check(top.carries(top.spot()) and not top.carries(top.spot() + Vector3.DOWN * 10.0), "the ground under the model is not its top")
	var up := top.route("below", "above")
	var down := top.route("above", "below")
	down.reverse()
	check(up.size() == 2 and up == down, "the same way up and down")
	check(up[-1].is_equal_approx(top.place * top.climb[-1]), "the climb ends on the top")
	check(top.route("elsewhere", "above").is_empty(), "only the room below climbs it")
	check(ModelTop.on_climb(up, up[1] + Vector3.RIGHT * 0.4) == 1, "a figure on the climb goes on from there")
	check(ModelTop.on_climb(up, up[0] + Vector3.RIGHT * 5.0) == -1, "a figure beside the rock starts at the foot")
	var field := GroundField.new()
	field.top = top
	var stood := top.spot()
	check(is_equal_approx(field.stand_y(stood.x, stood.z, stood.y + 0.5, NAN), stood.y), "everyone up there stands on the model")
	check(is_equal_approx(field.stand_y(stood.x, stood.z, 0.0, 1.0), 1.0), "those below do not")

func check_two_climbs() -> void:
	var lower := ModelTop.read({"foot": "a", "gem": "one", "climb": [[0.0, 0.0, 0.0], [0.0, 1.0, 2.0]]})
	lower.room = "b"
	var upper := ModelTop.read({"foot": "b", "seat": "a", "gem": "two", "climb": [[0.0, 1.0, 2.0], [0.0, 2.0, 4.0]]})
	upper.room = "c"
	var both: Array[ModelTop] = [lower, upper]
	check(lower.seat == "a" and upper.seat == "a", "a model stands in the room below where nothing else is said")
	check(upper.heights.is_empty() and upper.size() == Vector2.ZERO, "a climb alone has no top")
	check(upper.other("b") == "c" and upper.other("c") == "b", "a climb leads from either room to the other")
	check(ModelTop.joining(both, "b", "c") == upper and ModelTop.joining(both, "c", "b") == upper, "the landing's way up is the upper climb, both ways")
	check(ModelTop.joining(both, "b", "a") == lower and ModelTop.joining(both, "a", "b") == lower, "the landing's way down is the lower climb, both ways")
	check(ModelTop.joining(both, "a", "c") == null, "no climb skips the landing")

func run() -> void:
	var rows := ModelTop.rows()
	check(not rows.is_empty(), "the record is read")
	for key: String in rows:
		check_record(key, ModelTop.read(TypedRead.dict(rows, key)))
	check_place()
	check_two_climbs()
	end_test()
