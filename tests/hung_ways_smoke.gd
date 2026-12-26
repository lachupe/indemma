# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const HUNG_KINDS: Array[String] = ["lamp", "torch", "vine", "shackles"]
const WEB_KINDS: Array[String] = ["cobweb", "cocoon"]
const SAMPLES: int = 6
const SEEN_UNDER: float = 2.4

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
		check_webs(loaded.catalogue, loaded.overlay)
	end_test(1 if failed else 0)

func check_ways(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var ids: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if overlay.room_props(catalogue, id).any(func(name: String) -> bool: return PropNames.kind_of(name) in HUNG_KINDS):
			ids.append(id)
	var found: Dictionary = {"pieces": 0, "rooms": {}, "reaching": 0, "unplaced": 0}
	for id: String in ids:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		MapProps.build(view, catalogue, overlay)
		check_room(view, id, found)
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

func check_webs(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var found: Dictionary = {"rooms": 0, "shell": 0, "pieces": 0, "unplaced": 0, "reaching": 0, "in_rooms": {}, "wide_only": 0}
	for id: String in catalogue.room_table.ids():
		if not overlay.room_props(catalogue, id).any(func(name: String) -> bool: return PropNames.kind_of(name) in WEB_KINDS):
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		MapProps.build(view, catalogue, overlay)
		found["rooms"] += 1
		found["shell"] += int(view.has_meta(CaveRoomField.SHELL))
		check_web_room(catalogue, view, id, found)
		view.free()
	print("webs on the map: %d rooms (%d cave shells), %d pieces, %d unplaced, %d in a walked line in %d rooms, %d more higher or further out" % [found["rooms"],
		found["shell"], found["pieces"], found["unplaced"], found["reaching"], (found["in_rooms"] as Dictionary).size(), found["wide_only"]])
	check(int(found["pieces"]) > 0, "Webs stand on the map: %d" % found["pieces"])
	check(int(found["reaching"]) == 0, "No web hangs into the walked line of a way its words do not put it across: %d do, in rooms %s" % [
		found["reaching"], str((found["in_rooms"] as Dictionary).keys())])

func check_web_room(catalogue: MapCatalogue, view: MapRoomView, id: String, found: Dictionary) -> void:
	if not view.has_node("Props"):
		return
	var props: Node = view.get_node("Props")
	for name: Variant in props.get_meta("unplaced", []):
		found["unplaced"] += int(PropNames.kind_of(str(name)) in WEB_KINDS)
	var field: CaveRoomField = CaveRoomField.of(view)
	for child: Node in props.get_children():
		var kind: String = str(child.get_meta("kind", ""))
		if not kind in WEB_KINDS or bool(child.get_meta("pinned", false)):
			continue
		found["pieces"] += 1
		var name: String = str(child.get_meta("name", ""))
		var points := PackedVector3Array()
		for node: Node in child.find_children("*", "MeshInstance3D", true, false):
			var drawn := node as MeshInstance3D
			if drawn.mesh == null:
				continue
			var into: Transform3D = NatureMeshes.relative_transform(drawn, view)
			var faces: PackedVector3Array = drawn.mesh.get_faces()
			for first: int in range(0, faces.size(), 3):
				var a: Vector3 = into * faces[first]
				var b: Vector3 = into * faces[first + 1]
				var c: Vector3 = into * faces[first + 2]
				var steps: int = clampi(ceili(maxf(a.distance_to(b), a.distance_to(c)) / 0.2), 1, SAMPLES)
				for i: int in range(steps + 1):
					for j: int in range(steps + 1 - i):
						points.append(a + (b - a) * (float(i) / steps) + (c - a) * (float(j) / steps))
		for side: int in range(4):
			if side >= view.open_sides.size() or not view.open_sides[side] or PropNames.side_of(name) == Grid.SIDES[side]:
				continue
			var normal: Vector3 = view.normals[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			var nearest: float = INF
			var low: float = INF
			var top: float = -INF
			for point: Vector3 in points:
				var height: float = point.y - (field.floor_at(point.x, point.z) if field != null else 0.0)
				if point.dot(normal) <= 0.0 or height >= SEEN_UNDER:
					continue
				nearest = minf(nearest, absf(point.dot(tangent)))
				low = minf(low, height)
				top = maxf(top, height)
			var wide: bool = side < view.wide_sides.size() and view.wide_sides[side]
			if nearest < (PropSlots.WIDE_OPENING_HALF if wide else PropSlots.OPENING_HALF) - PropSlots.WAY_SLACK:
				var walked: bool = low < PropSlots.HEAD_HEIGHT and nearest < PropSlots.OPENING_HALF - PropSlots.WAY_SLACK
				found["reaching" if walked else "wide_only"] += 1
				if walked:
					found["in_rooms"][id] = true
				print("web %s: room %s %s side %s %.2f from the middle, %.2f..%.2f high, at %s, shell %s, closure %s, wide %s, %s" % ["in a way" if walked else "near a way", id, name,
					Grid.SIDES[side], nearest, low, top, str((child as Node3D).position), str(view.has_meta(CaveRoomField.SHELL)),
					str(BakedEdges.closure_on(catalogue, id, side)["kind"]), str(wide), str(child.get_meta("appearance", ""))])
	if id in ["107038", "106136"]:
		print("web room %s open %s wide %s normals %s unplaced %s" % [id, str(view.open_sides), str(view.wide_sides), str(view.normals), str(props.get_meta("unplaced", []))])
		for child: Node in props.get_children():
			if str(child.get_meta("kind", "")) in WEB_KINDS:
				for node: Node in child.find_children("*", "MeshInstance3D", true, false):
					print("web room %s piece %s at %s box %s" % [id, child.get_meta("name", ""), str((child as Node3D).position),
						str(NatureMeshes.relative_transform(node as MeshInstance3D, view) * (node as MeshInstance3D).get_aabb())])
