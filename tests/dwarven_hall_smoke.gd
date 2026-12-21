# tier: fast
extends "res://tests/test_support.gd"

const Hall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")


func run() -> void:
	for name: String in ["gate", "door-leaf", "wall-niche", "wall-band", "corner"]:
		check(Hall.panel_kind(WallKits.kit_path("dwarven/" + name)).is_empty(), "Keep " + name)
	check(Hall.panel_kind(WallKits.kit_path("hewn/wall")).is_empty(), "Keep natural rock")
	for part: String in Hall.WALLS:
		check(Hall.panel_kind(WallKits.kit_path("dwarven/" + part)) == part, "Identify " + part)
		var width := 2.0 if part == "wall-half" else 4.0
		var depth := 1.55 if part == "wall-half-column" else 1.0
		var box := AABB(Vector3(-width * 0.5, 0, -depth), Vector3(width, 4.15, depth))
		check(Hall.panel(box, depth > 1.0).get_aabb().is_equal_approx(box), "Preserve panel seats and face clearance")
	for height: float in [1.65, 4.15, 11.8]:
		var extent := Hall.column(height).get_aabb()
		check(is_zero_approx(extent.position.y) and is_equal_approx(extent.end.y, height), "Fit column to measured vault")
		check(extent.size.x <= 1.8 and extent.size.z <= 1.8, "Respect original column foot")
	var plan := {"kind": Ceiling.VAULT, "family": "worked", "variant": 0, "edge": 4.15, "rise": 2.5,
		"large": true, "turn": 0, "hole": Rect2(), "sides": ["wall", "wall", "wall", "wall"]}
	var plain := Ceiling.mesh_for(plan)
	plan["dwarven"] = true
	var carved := Ceiling.mesh_for(plan)
	check(carved != plain and carved == Ceiling.mesh_for(plan), "Cache carved vault separately")
	for side: int in [1, 3]:
		plan["dwarven_openings"] = 1 << side
		var doorway := Ceiling.mesh_for(plan)
		var points: PackedVector3Array = GpuReadback.arrays(doorway, 0)[Mesh.ARRAY_VERTEX]
		var over_door := INF
		var over_wall := INF
		for point: Vector3 in points:
			if (point.z < 0.0) == (side == 1):
				over_door = minf(over_door, point.y)
			else:
				over_wall = minf(over_wall, point.y)
		check(over_door > over_wall, "Only the solid wall carries hanging brackets")
	plan["dwarven_openings"] = 0
	plan["sides"] = ["wall", "open", "wall", "open"]
	var passage := Ceiling.mesh_for(plan)
	check(passage != carved, "Do not reuse closed supports across a passage")
	end_test()
