# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var line: float = Grid.SIZE * 0.5
	for side: int in range(4):
		var normal: Vector3 = RectIndex.side_normal(side)
		var out := Vector2(normal.x, normal.z)
		var front: Dictionary = {"on_water": true, "width": 8.0, "depth": 10.0}
		var rect: Rect2 = KeptClear.water_front_rect(front, Transform3D.IDENTITY, side)
		check(rect.has_point(out * (line + 0.2)) and rect.has_point(out * (line + 9.8)), "side %d: the house's box beyond the line is kept clear" % side)
		check(not rect.has_point(out * (line - 0.2)), "side %d: nothing before its line" % side)
		check(not rect.has_point(out * (line + 10.2)), "side %d: nothing behind its back" % side)
		var others: Array[Dictionary] = [{"width": 8.0, "depth": 10.0}, front.merged({"inside": true}), front.merged({"with": "1:east"}),
			front.merged({"no_ground": "none"})]
		for other: Dictionary in others:
			check(not KeptClear.water_front_rect(other, Transform3D.IDENTITY, side).has_area(), "side %d: no box for %s" % [side, other])
	var past: Dictionary = {"on_water": true, "width": 6.0, "depth": 7.0, "gap": -4.0}
	var over: Rect2 = KeptClear.water_front_rect(past, Transform3D.IDENTITY, 2)
	check(is_equal_approx(over.position.x, line - 4.0) and is_equal_approx(over.end.x, line + 3.0), "a house over its line is kept clear both sides")
	var about: Array[Array] = KeptClear.sides_about(Vector3i.ZERO)
	for side: int in range(4):
		check([Vector3i.ZERO, side] in about, "side %d: the room's own front reaches back into its cell" % side)
		check([Grid.OFFSETS[side], (side + 2) % 4] in about, "side %d: the neighbour's front reaches over into the cell" % side)
	print("Water front cover smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
