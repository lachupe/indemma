# tier: fast
extends "res://tests/test_support.gd"

const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	snap_checks()
	for kind: String in [Ceiling.VAULT, Ceiling.HEWN]:
		for dwarven: bool in [false, true]:
			for side: int in [0, 2]:
				for state: String in [Ceiling.WALL, Ceiling.OPEN, Ceiling.MOUTH]:
					end_checks(kind, dwarven, side, state)
				through_checks(kind, dwarven, side)
	end_test(1 if failed else 0)

func snap_checks() -> void:
	var half := Grid.SIZE * 0.5
	for stretch: Vector2 in [Vector2.ONE, Vector2(2.0, 2.0), Vector2(1.0, 5.0), Vector2(4.0, 0.5), Vector2(0.5, 0.5)]:
		var up := {WayShape.BACK: [1.0 / stretch.x, 1.0 / stretch.y]}
		for left: float in [Ceiling.SIDE_SNAP - 0.2, Ceiling.SIDE_SNAP + 0.2]:
			var gap := Vector2(left, left) / stretch
			var inner := Rect2(gap - Vector2(half, half), Vector2(1.0, 1.0))
			var opened := Ceiling.opening_for(inner.grow(-WayShape.opening_margin()), up)
			for side: int in [0, 1]:
				check(Ceiling.hole_touches(opened, side) == (left < Ceiling.SIDE_SNAP),
					"A room of %s cells: %.1f real metres of ceiling at side %d %s" % [stretch, left, side, "go" if left < Ceiling.SIDE_SNAP else "stay"])

func vault(kind: String, dwarven: bool, side: int, state: String, hole: Rect2) -> Dictionary:
	var sides: Array[String] = [Ceiling.WALL, Ceiling.WALL, Ceiling.WALL, Ceiling.WALL]
	sides[side] = state
	return {"kind": kind, "family": "worked", "variant": 0, "edge": 4.1, "rise": 3.0, "dwarven": dwarven, "large": true, "turn": 0,
		"hole": hole, "sides": sides, "through": [false, false, false, false]}

func opening(side: int) -> Rect2:
	var half := Grid.SIZE * 0.5
	return Rect2(-half if side == 0 else half - 5.0, -3.0, 5.0, 6.0)

func end_crossed(plan: Dictionary, side: int, height: float) -> bool:
	var faces := GpuReadback.faces(Ceiling.mesh_for(plan))
	var toward := -1.0 if side == 0 else 1.0
	var end := toward * Grid.SIZE * 0.5
	var from := Vector3(end - toward * 0.05, height, 0.1)
	var to := Vector3(end + toward * 0.05, height, 0.1)
	for i: int in range(0, faces.size(), 3):
		if Geometry3D.segment_intersects_triangle(from, to, faces[i], faces[i + 1], faces[i + 2]) != null:
			return true
	return false

func end_checks(kind: String, dwarven: bool, side: int, state: String) -> void:
	for hole: Rect2 in [Rect2(), opening(side)]:
		var plan := vault(kind, dwarven, side, state, hole)
		var edge := TypedRead.num(plan, "edge")
		var what := "%s%s, end %d %s%s" % [kind, " dwarven" if dwarven else "", side, state, " under an opening" if hole.has_area() else ""]
		for share: float in [0.15, 0.5, 0.85]:
			check(end_crossed(plan, side, lerpf(edge, Ceiling.vault_height(plan, 0.1), share)), "%s: stone closes the end up to the vault (%.2f)" % [what, share])
		if state != Ceiling.WALL:
			check(not end_crossed(plan, side, edge - 0.2), "%s: the way under the springing stays clear" % what)

func through_checks(kind: String, dwarven: bool, side: int) -> void:
	var plan := vault(kind, dwarven, side, Ceiling.OPEN, opening(side))
	var through: Array[bool] = [side == 0, false, side == 2, false]
	plan["through"] = through
	var middle := lerpf(TypedRead.num(plan, "edge"), Ceiling.vault_height(plan, 0.1), 0.5)
	check(not end_crossed(plan, side, middle), "%s%s: no wall where the vault runs on past end %d" % [kind, " dwarven" if dwarven else "", side])
