# tier: fast
extends "res://tests/test_support.gd"

const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const GateHead = preload("res://src/runtime/rooms/gate_head.gd")
const EAST := 2
const EDGE := 6.43

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	placing_checks()
	panel_checks()
	mesh_checks()
	end_test()

func placing_checks() -> void:
	var half := Grid.SIZE * 0.5
	for turn: int in range(4):
		var plan := {"turn": turn}
		var ends := Ceiling.side_ends(plan, EAST)
		var made := GateHead.hole(EAST, turn, Vector2(half, 0.0), 5.0, 6.2)
		var centre: Vector3 = made[0]
		var middle: Vector3 = (ends[0] + ends[1]) * 0.5 + ends[2] * Ceiling.SIDE_INSET
		check(centre.is_equal_approx(middle), "turn %d: the hole stands in the middle of the east side" % turn)
		check(is_equal_approx(made[1], 2.5) and is_equal_approx(made[2], 6.2), "turn %d: the hole is the opening" % turn)
	var tall := GateHead.hole(EAST, 0, Vector2(half, 0.0), 5.0, 6.2, 2.0)
	check(is_equal_approx(tall[1], 2.5) and is_equal_approx(tall[2], 3.1), "a room's height scale lowers the head and leaves the width")

func panel_checks() -> void:
	var gates := [[Vector3(8.0, 0.0, 0.0), 2.5, 6.2]]
	var from := Vector3(8.0, 0.0, -8.0)
	var to := Vector3(8.0, 0.0, 8.0)
	check(GateHead.panels(gates, from, to, Vector3.RIGHT, 4.1, 6.48).size() == 3, "a wall over a gate is cut into both sides and its head")
	check(GateHead.panels(gates, from, to, Vector3.RIGHT, 6.3, 7.0).size() == 1, "a wall above the gate is whole")
	check(GateHead.panels(gates, -from, -to, Vector3.LEFT, 4.1, 6.48).size() == 1, "the wall across the room is whole")
	check(GateHead.panels([], from, to, Vector3.RIGHT, 4.1, 6.48).size() == 1, "a side without a gate is whole")

func crossed(plan: Dictionary, height: float, along: float) -> bool:
	var faces := GpuReadback.faces(Ceiling.mesh_for(plan))
	var end := Grid.SIZE * 0.5
	var local := Basis(Vector3.UP, -int(plan["turn"]) * PI / 2.0)
	var from := local * Vector3(end - 0.05, height, along)
	var to := local * Vector3(end + 0.05, height, along)
	for i: int in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(from, to, faces[i], faces[i + 1], faces[i + 2]) != null:
			return true
	return false

func mesh_checks() -> void:
	var sides: Array[String] = [Ceiling.WALL, Ceiling.WALL, Ceiling.WALL, Ceiling.WALL]
	for turn: int in range(4):
		var plan := {"kind": Ceiling.VAULT, "family": "worked", "variant": 0, "edge": EDGE, "rise": 5.6, "dwarven": true, "large": true, "turn": turn,
			"hole": Rect2(), "sides": sides, "through": [false, false, false, false], "skirts": [-1.0, -1.0, 4.1, -1.0]}
		check(crossed(plan, 5.0, 0.1), "turn %d: without a gate the ceiling's wall stands from the wall's top up" % turn)
		var gated := plan.duplicate()
		gated["gates"] = [GateHead.hole(EAST, turn, Vector2(Grid.SIZE * 0.5, 0.0), 5.0, 6.2)]
		check(not crossed(gated, 5.0, 0.1) and not crossed(gated, 6.1, 2.4) and not crossed(gated, 6.1, -2.4),
			"turn %d: nothing of the ceiling's wall stands in the gate's opening" % turn)
		check(crossed(gated, 5.0, 3.0) and crossed(gated, 6.35, 0.1), "turn %d: it still stands beside and above the gate" % turn)
