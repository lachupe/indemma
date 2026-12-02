# tier: fast
extends "res://tests/test_support.gd"

# course.height (FIX.794 sweep S5), drawn: the game's fence beside a gate (RoomBorders.fence_mesh(), as build_fence_doorway() and
# RoomBorders.fence_run() call it) stands as tall as data/course_heights.json says, the height the bake's fence course stands at
# (tests/test_course_heights.py). The user's MAPEDIT.901: "make the fence higher. like 1m at least. and thicker".

var failed: bool = false

func run() -> void:
	var view := MapRoomView.new()
	var holder := Node3D.new()
	view.add_child(holder)
	for kind: String in ["fence", "palisade"]:
		var height: float = CourseHeights.of(kind)
		check(height >= 1.0, "%s: the file says how tall, at least 1 m: %.2f" % [kind, height])
		var posts: Array[float] = [-4.0, -2.0, 0.0, 2.0, 4.0]
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var mesh: Mesh = RoomBorders.fence_mesh(view, holder, Transform3D.IDENTITY, posts, height, kind == "palisade", rng)
		var box: AABB = mesh.get_aabb() if mesh != null else AABB()
		# a post stands 0.25 in the ground and its top within -0.08..+0.1 (and a stake's point) of the height
		check(box.end.y >= height - 0.1 and box.end.y <= height + 0.6, "%s: the drawn posts stand at the file's %.2f: top %.2f" % [kind, height, box.end.y])
	view.free()
	end_test(1 if failed else 0)
