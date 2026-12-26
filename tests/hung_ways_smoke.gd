# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const HUNG_KINDS: Array[String] = ["lamp", "torch", "vine", "shackles"]

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty():
		print("no --map= given: the whole-map check was skipped")
		end_test(0)
		return
	check(RoomProps.load_rules(), "Rules load: " + RoomProps.error)
	var loaded: BakedMapLoad.Loaded = open_baked_map(map_path)
	if loaded.error.is_empty():
		check_ways(loaded.catalogue, loaded.overlay)
	end_test(1 if failed else 0)

func check_ways(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var ids: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if overlay.room_props(catalogue, id).any(func(name: String) -> bool: return PropNames.kind_of(name) in HUNG_KINDS):
			ids.append(id)
	for id: String in ["106136", "107038"]:
		flat_probe(catalogue, overlay, id)
	var found: Dictionary = {"pieces": 0, "rooms": {}, "reaching": 0, "unplaced": 0}
	for id: String in ids:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		MapProps.build(view, catalogue, overlay)
		check_room(view, id, found)
		print("freeing room %s" % id)
		view.free()
	print("hung pieces on the map: %d rooms asked, %d pieces, %d reach into a way in %d rooms, %d of their props found no place" % [
		ids.size(), found["pieces"], found["reaching"], (found["rooms"] as Dictionary).size(), found["unplaced"]])
	check(int(found["pieces"]) > ids.size() / 3, "The rooms hang their pieces: %d in %d rooms" % [found["pieces"], ids.size()])
	check(int(found["reaching"]) == 0, "No hung piece reaches into the way through a side: %d do, in rooms %s" % [
		found["reaching"], str((found["rooms"] as Dictionary).keys())])

func check_room(view: MapRoomView, id: String, found: Dictionary) -> void:
	if not view.has_node("Props"):
		return
	var props: Node = view.get_node("Props")
	for name: Variant in props.get_meta("unplaced", []):
		found["unplaced"] += int(PropNames.kind_of(str(name)) in HUNG_KINDS)
	for child: Node in props.get_children():
		if bool(child.get_meta("pinned", false)):
			continue
		var at: Vector3 = (child as Node3D).position
		var side: int = (0 if at.x < 0.0 else 2) if absf(at.x) >= absf(at.z) else (1 if at.z < 0.0 else 3)
		var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
		var gap: float = PropSlots.WIDE_OPENING_HALF if side < view.wide_sides.size() and view.wide_sides[side] else PropSlots.OPENING_HALF
		for node: Node in child.find_children("*", "MeshInstance3D", true, false):
			var drawn := node as MeshInstance3D
			if not drawn.has_meta("hung"):
				continue
			found["pieces"] += 1
			var box: AABB = NatureMeshes.relative_transform(drawn, view) * drawn.get_aabb()
			var along: float = box.get_center().dot(tangent)
			if view.open_sides[side] and absf(along) - absf(Vector3(box.size.x, 0.0, box.size.z).dot(tangent)) * 0.5 < gap - 0.3:
				found["reaching"] += 1
				found["rooms"][id] = true
				print("in a way: room %s %s side %d, %.2f along, at %s" % [id, child.get_meta("kind", ""), side, along, str(at)])

func flat_probe(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> void:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	MapProps.build(view, catalogue, overlay)
	print("flat %s open %s props %s unplaced %s" % [id, str(view.open_sides), str(overlay.room_props(catalogue, id)), str(view.get_node("Props").get_meta("unplaced", [])) if view.has_node("Props") else "none"])
	if view.has_node("Props"):
		for child: Node in view.get_node("Props").get_children():
			var at: Vector3 = (child as Node3D).position
			var side: int = (0 if at.x < 0.0 else 2) if absf(at.x) >= absf(at.z) else (1 if at.z < 0.0 else 3)
			var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
			for node: Node in child.find_children("*", "MeshInstance3D", true, false):
				var drawn := node as MeshInstance3D
				var box: AABB = NatureMeshes.relative_transform(drawn, view) * drawn.get_aabb()
				print("flat %s %s side %d open %s at %s along %.2f reach %.2f low %.2f high %.2f" % [id, child.get_meta("kind", ""), side, view.open_sides[side], str(at), box.get_center().dot(tangent), absf(Vector3(box.size.x, 0.0, box.size.z).dot(tangent)) * 0.5, box.position.y, box.end.y])
	view.free()
