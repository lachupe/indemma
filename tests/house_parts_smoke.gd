# tier: fast
extends "res://tests/test_support.gd"


func run() -> void:
	slices()
	bays()
	stack()
	bars()
	unknown()
	broken_bay()
	end_test()


func row(key: String, part: String, origin: Vector3, size: Vector3, extra: Dictionary = {}) -> Dictionary:
	var made := {"key": key, "part": part, "shape": "box", "role": "frame", "origin": [origin.x, origin.y, origin.z],
		"size": [size.x, size.y, size.z], "yaw": 0.0, "pitch": 0.0, "material": "timber"}
	made.merge(extra, true)
	return made


func window(high: float) -> Array:
	return [row("w/0-4/anchor", "window", Vector3.ZERO, Vector3(4, 0, 0), {"shape": "anchor", "role": "anchor"}),
		row("w/0-4/lintel", "window", Vector3(0, 1.2 + high + 0.15, 0.1), Vector3(1.6, 0.3, 0.5)),
		row("w/0-4/sill", "window", Vector3(0, 1.05, 0.1), Vector3(1.6, 0.3, 0.5)),
		row("w/0-4/jamb-left", "window", Vector3(-0.95, 2.1, 0.1), Vector3(0.3, 2.4, 0.5)),
		row("w/0-4/jamb-right", "window", Vector3(0.95, 2.1, 0.1), Vector3(0.3, 2.4, 0.5)),
		row("w/0-4/glass", "blind_glass", Vector3(0, 2.1, 0.03), Vector3(1.6, high, 0.1), {"material": "glass"}),
		row("w/0-4/field-left", "plain_end", Vector3(-1.55, 2, -0.15), Vector3(0.9, 3.85, 0.3), {"material": "plaster"})]


func box_of(laid: Array[HouseKitParts.Laid]) -> AABB:
	var box := AABB()
	for each: HouseKitParts.Laid in laid:
		for vertex: Vector3 in each.vertices:
			box = AABB(vertex, Vector3.ZERO) if box.size == Vector3.ZERO and box.position == Vector3.ZERO else box.expand(vertex)
	return box


func slices() -> void:
	for want: float in [1.0, 2.0, 3.5]:
		check(is_equal_approx(HouseKitParts.sliced(1.0, 2.0, 0.2, want), want * 0.5), "The end lands on the wanted size")
		check(is_equal_approx(HouseKitParts.sliced(1.0, 2.0, 0.2, want) - HouseKitParts.sliced(0.9, 2.0, 0.2, want), 0.1), "A held end keeps its shape")
	check(HouseKitParts.sliced(0.0, 2.0, 0.2, 3.5) == 0.0, "The middle stays in the middle")


func bays() -> void:
	for high: float in [1.5, 1.8, 2.4]:
		var rows := window(high)
		var filled := HouseKitParts.fill({"placements": rows})
		check(not filled.laid.is_empty(), "A plain window bay takes the authored window")
		check(filled.taken.keys().all(func(at: int) -> bool: return at in [1, 2, 3, 4]), "Only the frame boxes give way")
		check(filled.taken.size() == 4 and filled.panes.has(5), "The pane moves behind the wall face")
		check(filled.panes[5].origin.z < 0.0 and is_equal_approx(filled.panes[5].basis.y.y, high), "The pane fills the clear opening")
		var box := box_of(filled.laid)
		check(box.position.y < 1.2 and box.end.y > 1.2 + high and box.end.z < 0.2, "The set surrounds the opening and stays near the wall")


func stack() -> void:
	var rows := [row("roof/chimney", "chimney", Vector3(0, 6, 0), Vector3(1.2, 9, 1.2), {"material": "stone"}),
		row("roof/chimney/cap", "chimney_cap", Vector3(0, 10.6, 0), Vector3(1.5, 0.2, 1.5), {"material": "stone"}),
		row("roof/chimney/pot", "chimney_pot", Vector3(0, 11, 0), Vector3(0.45, 0.64, 0.45), {"shape": "cylinder", "material": "red_brick"})]
	var filled := HouseKitParts.fill({"placements": rows})
	check(filled.taken.size() == 3 and filled.rests.size() == 1, "Courses replace the shaft and a box keeps the odd rest")
	var rest := HouseKitParts.point(filled.rests[0], "size").y
	check(rest > 0.0 and rest < 2.0, "The rest is shorter than one course")
	rows.append(row("roof/chimney/anchor", "chimney_foot", Vector3(0, 9, 0), Vector3.ZERO, {"shape": "anchor"}))
	var rooted := HouseKitParts.fill({"placements": rows})
	check(rooted.laid.size() < filled.laid.size() + 2, "With the roof known no course is laid deep inside the house")


func bars() -> void:
	var upright := HouseKitParts.fill({"placements": [row("s", "stud", Vector3(0, 2, 0.02), Vector3(0.16, 3, 0.04), {"role": "detail"})]})
	var box := box_of(upright.laid)
	check(absf(box.size.y - 3.0) < 0.02 and box.size.x < 0.2 and is_equal_approx(box.position.z, 0.0), "A stud stands upright on the wall face")
	var tiny := HouseKitParts.fill({"placements": [row("s", "stud", Vector3.ZERO, Vector3(0.01, 0.05, 0.005), {"role": "detail"})]})
	check(tiny.taken.is_empty(), "A miniature keeps its boxes")


func unknown() -> void:
	var rows := window(1.8)
	rows.append(row("w/0-4/bay-roof", "window_hood", Vector3(0, 3, 0.2), Vector3(1.8, 0.1, 0.3)))
	var filled := HouseKitParts.fill({"placements": rows})
	check(filled.taken.is_empty() and filled.laid.is_empty(), "A bay with a row the table does not know keeps its boxes")


func broken_bay() -> void:
	var rows := window(1.8)
	for each: Dictionary in rows:
		each["ground"] = true
	var gaps: Array[AABB] = [AABB(Vector3(-1.1, Grid.LEVEL_HEIGHT, -1), Vector3(0.3, 3, 2))]
	var left := TypedRead.arr(TypedRead.dict(HouseKitCrown.storey_plan({"placements": rows}, Vector3.ZERO, gaps), "crown"), "placements")
	check(left.size() < rows.size() and not left.any(func(each: Dictionary) -> bool: return each["shape"] == "anchor"), "A cut bay loses its socket with its boxes")
