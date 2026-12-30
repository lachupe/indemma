# tier: fast
extends "res://tests/test_support.gd"

const Galleries = preload("res://src/runtime/rooms/dwarven_galleries.gd")
const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const Hall = preload("res://src/runtime/rooms/dwarven_hall.gd")


func run() -> void:
	check(Galleries.inhabited("hundreds of dwarven apartments in living rock. balconies extend"), "Read the apartments and their balconies together")
	check(not Galleries.inhabited("ornate balconies in a great hall"), "Other halls keep their own ornament")
	var plan := {"room_sides": ["wall", "wall", "open", "wall"], "sides": ["wall", "wall", "open", "wall"],
		"turn": 0, "edge": 6.43, "rise": 9.6, "dwarven": true, "large": true, "hole": Rect2()}
	check(Galleries.gallery(plan, 2, 2.0, 2.5) == null, "Keep the east passage and ramp free")
	check(Galleries.gallery(plan, 0, 2.0, 1.0) == null, "Do not fill the column aisle in a narrow room")
	for side: int in [1, 3]:
		var runs := Galleries.stretches(plan, side)
		check(runs.size() == 3, "Divide the straight gallery at both wall piers")
		for pier: Dictionary in Hall.piers(plan, side):
			for run_span: Vector2 in runs:
				check(run_span.y < TypedRead.num(pier, "from") or run_span.x > TypedRead.num(pier, "to"), "Clear each pier and collar")
		var straight := Galleries.gallery(plan, side, 2.5, 2.0)
		check(straight != null and straight.get_aabb().end.y < 6.0, "Fit the first tier beneath the spring of the vault")
	for turn: int in [0, 1, 2, 3]:
		plan["turn"] = turn
		var side := posmod(-turn, 4)
		plan["room_sides"] = ["wall", "wall", "wall", "wall"]
		var mesh := Galleries.gallery(plan, side, 2.0, 2.5)
		check(mesh != null and mesh.get_surface_count() == 2, "Light some windows under the arch")
		if mesh == null:
			continue
		var bounds := mesh.get_aabb()
		check(bounds.position.y > 3.5 and bounds.end.y > 13.0, "Rise above the ground-floor doors into the high vault")
		var below := true
		for surface: int in mesh.get_surface_count():
			var points: PackedVector3Array = GpuReadback.arrays(mesh, surface)[Mesh.ARRAY_VERTEX]
			for point: Vector3 in points:
				if point.y > Ceiling.course_height(plan, point.x / 2.0) - Ceiling.rib_depth(plan) - Ceiling.RIB_RECESS:
					below = false
					break
		check(below, "All storeys clear the curved soffit")
	plan["edge"] = 4.0
	plan["rise"] = 1.0
	check(Galleries.gallery(plan, 0, 2.0, 2.5) == null, "Lose galleries before crossing a low ceiling")
	end_test()
