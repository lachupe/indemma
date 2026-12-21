# tier: fast
extends "res://tests/test_support.gd"

func run() -> void:
	var box := AABB(Vector3(-18.0, 0.0, -4.0), Vector3(36.0, 6.0, 8.0))
	var record := {"at": [8.0, 0.0, 0.0], "yaw": PI, "size": [32.0, 6.0, 8.0]}
	var placed: Transform3D = TrunkOutside.placed(box, record, 1.0)
	var root_end: Vector3 = placed * Vector3(-18.0, 0.0, 0.0)
	var crown_end: Vector3 = placed * Vector3(18.0, 0.0, 0.0)
	check(root_end.distance_to(Vector3(24.0, 1.0 - TrunkOutside.SINK, 0.0)) < 0.01, "a log's root end lies where the bake turned it, its foot on the ground: %s" % root_end)
	check(crown_end.distance_to(Vector3(-8.0, 1.0 - TrunkOutside.SINK, 0.0)) < 0.01, "and it spans the length the bake gave: %s" % crown_end)
	var view := MapRoomView.new()
	TrunkOutside.show_up(view, true)
	var model := Node3D.new()
	model.name = TrunkOutside.NODE
	view.add_child(model)
	TrunkOutside.show_up(view, true)
	check(not model.visible, "with the figure in one of its rooms the trunk's outside hides")
	TrunkOutside.show_up(view, false)
	check(model.visible, "and the figure gone it is back")
	view.free()
	end_test(0)
