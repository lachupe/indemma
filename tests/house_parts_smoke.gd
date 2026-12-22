# tier: fast
extends "res://tests/test_support.gd"

class Held:
	extends KitLoad.Reader

	var done: bool = false

	func ask(_resolved: String) -> bool:
		return true

	func status(_resolved: String) -> ResourceLoader.ThreadLoadStatus:
		return ResourceLoader.THREAD_LOAD_LOADED if done else ResourceLoader.THREAD_LOAD_IN_PROGRESS

	func take(resolved: String) -> Resource:
		return ResourceLoader.load(resolved)


func run() -> void:
	late_parts()
	levels()
	floor_line()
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
	for tall: float in [1.6, 5.0, 9.0]:
		var rows := [row("roof/chimney", "chimney", Vector3(0, 6, 0), Vector3(1.2, tall, 1.2), {"material": "stone"}),
			row("roof/chimney/cap", "chimney_cap", Vector3(0, 6.1 + tall * 0.5, 0), Vector3(1.5, 0.2, 1.5), {"material": "stone"}),
			row("roof/chimney/pot", "chimney_pot", Vector3(0, 6.5 + tall * 0.5, 0), Vector3(0.45, 0.64, 0.45), {"shape": "cylinder", "material": "red_brick"})]
		var filled := HouseKitParts.fill({"placements": rows})
		check(filled.taken.size() == 3, "The authored stack replaces shaft, cap and pot")
		check(is_equal_approx(box_of(filled.laid).position.y, 6.0 - tall * 0.5), "Whole courses reach the shaft's foot")
		rows.append(row("roof/chimney/anchor", "chimney_foot", Vector3(0, 5.5 + tall * 0.5, 0), Vector3.ZERO, {"shape": "anchor"}))
		check(HouseKitParts.fill({"placements": rows}).laid.size() < filled.laid.size() + 2, "With the roof known no course is laid deep inside the house")


func framed_house() -> Dictionary:
	var rows := window(1.8)
	rows.append(row("w/frame-0/stud-1", "stud", Vector3(3, 2, 0.02), Vector3(0.2, 3.6, 0.04), {"role": "detail"}))
	return {"placements": rows}


func poured(plan: Dictionary) -> Array[MeshInstance3D]:
	var pour := HouseKitCrown.Pour.new()
	HouseKitCrown._append_plan(plan, Vector3.ZERO, pour, pour, HouseKitCrown.Panes.new("", false))
	return pour.nodes()


func late_parts() -> void:
	var was: KitLoad.Reader = KitLoad.reader
	var reader := Held.new()
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	var roof := Node3D.new()
	for node: MeshInstance3D in poured(framed_house()):
		roof.add_child(node)
	var waits := ModelMeshes.under(roof)
	check(waits.size() >= 2, "A house poured before its parts are in says which files it waits for")
	var renewed: Array[Node3D] = []
	KitLoad.when_in(waits, func() -> void:
		var again := Node3D.new()
		for node: MeshInstance3D in poured(framed_house()):
			again.add_child(node)
		renewed.append(again))
	reader.done = true
	for i: int in 10000:
		if KitLoad.in_flight() == 0 and not renewed.is_empty():
			break
		KitLoad.poll()
	check_eq(renewed.size(), 1, "The parts' arrival renews the house once")
	if not renewed.is_empty():
		check(ModelMeshes.under(renewed[0]).is_empty(), "The renewed house waits for nothing")
		check(MapProps.extent_of(renewed[0]).end.z > MapProps.extent_of(roof).end.z - 0.3 and HouseKitParts.fill(framed_house()).taken.size() == 5,
			"A part that arrives late ends as the real mesh")
		renewed[0].free()
	roof.free()
	KitLoad.settle(false)
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was


func levels() -> void:
	var counts := PackedInt32Array([0, 0, 0])
	for node: MeshInstance3D in poured(framed_house()):
		if not node.mesh.has_meta(GpuReadback.WHOLE):
			continue
		counts[0] += (GpuReadback.arrays(node.mesh, 0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var held: Array = node.mesh.get_meta(GpuReadback.WHOLE)
		var own: Dictionary = held[0]
		var keys := own.keys()
		keys.sort()
		check_eq(keys.size(), 2, "A house with authored parts carries a middle and a far level")
		check((own[keys[0]] as PackedInt32Array).size() > 3, "Every material of a house still shows at the middle level")
		for i: int in keys.size():
			counts[i + 1] += (own[keys[i]] as PackedInt32Array).size() / 3
		node.free()
	for each: Dictionary in HouseKitParts.shapes("window") + HouseKitParts.shapes("door-frame"):
		check(not (each["bold"] as PackedInt32Array).is_empty(), "The %s of a window or door keeps a form at the middle level" % each["surface"])
	check(counts[1] < counts[0] * 0.75 and counts[2] < counts[0] * 0.25, "Each level is cheaper than the one before: %s" % counts)


func floor_line() -> void:
	var kit := HouseKitParts.table()
	for hinge_left: bool in [true, false]:
		for size: Vector3 in [Vector3(1.475, 3.5, 0.1), Vector3(1.0, 2.4, 0.1), Vector3(2.0, 3.0, 0.1)]:
			var leaf := HouseKitParts.leaf(row("d", "door_leaf", Vector3.ZERO, size), size, hinge_left, kit)
			var alone: Array[HouseKitParts.Laid] = [leaf]
			check(leaf != null and is_equal_approx(box_of(alone).position.y, -size.y * 0.5), "A leaf stands exactly on the floor line")
	var frame := HouseKitParts.fill({"placements": [row("d/anchor", "door", Vector3.ZERO, Vector3(4, 0, 0), {"shape": "anchor", "role": "anchor"}),
		row("d/lintel", "door", Vector3(0, 3.65, 0.1), Vector3(2.95, 0.3, 0.5)), row("d/jamb-left", "door", Vector3(-1.6, 1.9, 0.1), Vector3(0.3, 3.8, 0.5)),
		row("d/jamb-right", "door", Vector3(1.6, 1.9, 0.1), Vector3(0.3, 3.8, 0.5))]})
	check(not frame.laid.is_empty() and is_zero_approx(box_of(frame.laid).position.y), "A door set reaches down to the floor line and no further")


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
