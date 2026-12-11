# tier: fast
extends "res://tests/test_support.gd"

# A hand's size and place of a way in reach the bake's building front (MAPEDIT.623, 2026-11-14: the user's smaller tower against the
# north side of 117141 never showed, the bake drew it at its kind's size): SpaceEntries.hand_front() says, in the terms the bake reads off
# the edge's portal (bake/planes/building_fronts.py fronts_of(), `hand_front`), how far along the side the hand stood the model and its size
# across and deep where both are under a cell (a cell or more is a footprint the place stands in, decided by Fable, 2026-11-14). Never
# `inside`, wherever the hand's middle lies (ADR 0163: every front stands outside its doorway; the bake refuses a hand's `inside`).
#
#   ./run.sh --headless --script tests/hand_front_smoke.gd

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var room := Vector2.ONE
	# 117141's hand: 5 units square, its middle 5.44 units north of the room's: no `inside` (ADR 0163), only its place along and size
	var north: Dictionary = SpaceEntries.hand_front("north", room, Vector2(0.0, 5.44), Vector2(5.0, 5.0))
	check_eq(north, {"along": 0.0, "width": 5.0, "depth": 5.0}, "a north way's hand front: along and size, never inside")
	# across and deep turn with the side; along is east on a north or south side, north on an east or west one
	var east: Dictionary = SpaceEntries.hand_front("east", room, Vector2(16.0, 3.0), Vector2(6.0, 9.0))
	check_eq(east, {"along": 3.0, "width": 9.0, "depth": 6.0}, "an east way's hand front beyond the line, slid north")
	var south: Dictionary = SpaceEntries.hand_front("south", room, Vector2(-2.0, -7.0), null)
	check_eq(south, {"along": -2.0}, "a place without a size")
	# a whole cell is a footprint, no model's size: the kind's own stands
	check_eq(SpaceEntries.hand_front("west", room, null, Vector2(16.0, 16.0)), {}, "a whole cell's size is a footprint")
	check_eq(SpaceEntries.hand_front("up", room, Vector2.ZERO, Vector2.ONE), {}, "a way up has no side front")
	print("Hand front smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
