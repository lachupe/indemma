# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void:
	var way := EdgeWay.from_dict({"kind": "open", "passage": "level", "exit_a": true, "exit_b": true,
		"doorway": {"piece": "gate_open"}})
	check(eligible(way), "street into house")
	check(SideKitDraw.open_house_entry(way, BakedRooms.ROOFED, BakedRooms.OPEN), "house onto street")
	check(not SideKitDraw.open_house_entry(way, BakedRooms.OPEN, BakedRooms.OPEN), "no leaves on a lane")
	check(not SideKitDraw.open_house_entry(way, BakedRooms.ROOFED, BakedRooms.ROOFED), "no leaves on an inner passage")
	for flag: String in ["secret", "secret_a", "secret_b", "hidden"]:
		way.discovery = {}
		way.discovery[flag] = true
		check(not eligible(way), "do not reveal " + flag)
	way.discovery = {}
	way.door = {"name": "door"}
	check(not eligible(way), "leave working doors alone")
	way.door = {}
	way.arch = {"bars": true}
	check(not eligible(way), "no extra leaf on a barred arch")
	way.arch = {}
	way.exit_b = false
	check(not eligible(way), "no one-way exit")
	var leaf := WallKits.leaf_of("havens_house")
	check(leaf != null and leaf.pair, "the Havens kit has two leaves")
	if leaf != null:
		var box := AABB(Vector3(-leaf.size.x * 0.5, 0, -leaf.size.z * 0.5), leaf.size)
		for normal: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
			var centre := Vector3(3.0, 0.5, -12.0)
			var pair := SideKitDraw.folded_pair(centre, normal, Vector2(1.7, 3.6), 0.7, box)
			check(pair.size() == 2, "two leaves")
			for i: int in pair.size():
				var bounds := pair[i] * box
				var along := Vector3.UP.cross(normal) * (-1.0 if i == 0 else 1.0)
				check(is_equal_approx(bounds.position.y, centre.y), "foot at threshold")
				for k: int in 8:
					var point := bounds.get_endpoint(k) - centre
					check(point.dot(along) >= 0.85, "full 1.7 m clear")
					check(point.dot(normal) >= 0.70 and point.dot(normal) < 1.1, "against the street face, clear of stone")
	end_test(1 if failed else 0)

func eligible(way: EdgeWay) -> bool:
	return SideKitDraw.open_house_entry(way, BakedRooms.OPEN, BakedRooms.ROOFED)
