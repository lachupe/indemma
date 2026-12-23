# tier: fast
extends "res://tests/test_support.gd"


var failed: bool = false

func run() -> void:
	var view := MapRoomView.new()
	root.add_child(view)
	view.kept_clear = [Rect2(-1.0, -1.0, 2.0, 2.0)]
	var inside := Vector3(0.5, 0.0, 0.0)
	check(RoomExits.in_stairwell(view, inside, Walker.FEET_RADIUS), "The probe spot lies in the well")
	var moved: Vector3 = Walker.off_wells(view, inside)
	check(not RoomExits.in_stairwell(view, view.to_local(moved), Walker.FEET_RADIUS), "A spot in a well is moved clear of it by the feet's width: %s" % moved)
	var clear := Vector3(4.0, 0.0, 4.0)
	check(Walker.off_wells(view, clear) == clear, "A spot clear of every well does not move")
	check(Walker.off_wells(null, inside) == inside, "With no room built the spot stays")
	view.free()
	end_test(1 if failed else 0)
