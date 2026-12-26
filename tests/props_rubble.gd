## FIX.1785: rubble of timber is drawn as broken wood, and no heap of rubble stands on the figure. Run by
## tests/props_smoke.gd: `t` is the running test (test_support.gd), whose check() each finding goes to.
extends RefCounted

const WOOD: Array[String] = ["decor_planks_pile", "rustic_frame_broken"]

static func covers(box: AABB, point: Vector3) -> bool:
	return point.x > box.position.x and point.x < box.end.x and point.z > box.position.z and point.z < box.end.z

static func timber_rooms(catalogue: MapCatalogue, overlay: MapOverlay) -> Array[String]:
	var rooms: Array[String] = []
	for id: String in catalogue.room_table.ids():
		for item: Dictionary in overlay.room_items(catalogue, id, false):
			if PropNames.kind_of(str(item["prop"])) == "rubble" and str(item.get("material", "")) == "timber":
				rooms.append(id)
				break
	return rooms

static func on_map(t, catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var count: Dictionary = {"rooms": 0, "heaps": 0, "of stone": 0, "on the figure": 0}
	var faults: Array[String] = []
	for id: String in timber_rooms(catalogue, overlay):
		var view := MapRoomView.new()
		t.root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		MapProps.build(view, catalogue, overlay)
		var stand: Vector3 = RoomArea.dressing_of(view).stand
		count["rooms"] += 1
		var group: Node = view.get_node_or_null("Props")
		for holder: Node in (group.get_children() if group != null else []):
			if str(holder.get_meta("kind", "")) != "rubble":
				continue
			var heap := holder as Node3D
			count["heaps"] += 1
			var stone: Array = (holder.get_meta("pieces", []) as Array).filter(func(name: String) -> bool: return not name in WOOD)
			if not stone.is_empty():
				count["of stone"] += 1
				faults.append("room %s draws %s" % [id, ", ".join(stone)])
			if covers(heap.transform * MapProps.extent_of(heap), stand):
				count["on the figure"] += 1
				faults.push_front("room %s has a heap on the figure at %s" % [id, heap.position])
		view.free()
	print("timber rubble: %s" % JSON.stringify(count))
	t.check(count["heaps"] > 0, "Rooms with timber rubble draw it: %d heaps in %d rooms" % [count["heaps"], count["rooms"]])
	t.check(faults.is_empty(), "Timber rubble is broken wood, off the figure: %d faults, %s" % [faults.size(), "; ".join(faults.slice(0, 8))])
