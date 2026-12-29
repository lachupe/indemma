# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const ALOFT: JSON = preload("res://data/props/aloft_tree.json")
const SHEET: float = 0.3
const STEP: float = 0.0002
const SHEETS_LEFT: float = 0.01
const FOOT: float = 0.1

func run() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var areas: Array[String] = ["", "Mirkwood"]
	for area: String in ALOFT.data["kept_areas"]:
		areas.append(area)
	for i: int in areas.size():
		LayoutOrder.add_room(map, str(i + 1), Vector3i(i * 4, 0, 0), "FIELD", {}, {"area": areas[i]})
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	for i: int in areas.size():
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, str(i + 1))
		RoomTrees.build_deck(view, map)
		if view.has_node(NodePath(RoomTrees.TREE_NODE)):
			view.get_node(NodePath(RoomTrees.TREE_NODE)).free()
		RoomTrees.build_tree(view, map)
		check_tree(view, areas[i])
		check(view.has_node(^"Deck"), "a room up a tree of \"%s\" has a deck to stand on" % areas[i])
		check_eq(view.has_node(^"Deck/Rails"), i < 2, "\"%s\" wears the set of its own people" % areas[i])
		if i >= 2:
			check_eq(view.find_children("FletRail*", "", true, false).size(), 0, "a flet with no word of a rail has none in %s" % areas[i])
		view.free()
	check_way_across(overlay)
	check_words()
	check_outer_landmarks()
	end_test(0)

func check_outer_landmarks() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var keys: Array[String] = ["mume:2401953", "mume:11888925", "mume:230283", "mume:925688"]
	for i: int in keys.size():
		LayoutOrder.add_room(map, str(i + 1), Vector3i(i * 4, 0, 0), "FIELD", {}, {"area": "the Lorien Surroundings"})
		map.room_table.set_server(str(i + 1), RoomKey.server_id_of(keys[i]))
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	with_shrine_props(overlay, "4")
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up woodland's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up woodland's edges are baked")

	var flet: MapRoomView = aloft_view(map, overlay, "1")
	check(not flet.find_children("FletRail*", "", true, false).is_empty(), "the flet with a rail of its own wears it")
	check(flet.has_node(^"Chime0"), "and hangs its chimes")
	flet.free()

	var ringed: MapRoomView = aloft_view(map, overlay, "2")
	RoomTrees.build_tree(ringed, map)
	check(ringed.has_node(NodePath(str(RoomTrees.TREE_NODE) + "/Ring")), "the crown flet's trunk has its ring of boards")
	ringed.free()

	var curtained: MapRoomView = aloft_view(map, overlay, "3")
	check(curtained.has_node(^"Hall"), "the reed curtain hangs on its flet")
	check(StandClear.is_free(StandClear.solids(curtained), Vector3(-2.1, TreeDeck.TOP, -6.8)), "a body passes through the reed curtain")
	curtained.free()

	var whole := MapRoomView.new()
	root.add_child(whole)
	whole.build_map_room(map, overlay, "4")
	check(whole.has_node(^"Shrine"), "the built room stands the shrine")
	check_eq(whole.find_children("Shrine*", "", true, false).size(), 26, "with its floor, panes, columns and rail spans apart")
	var listed: Array[String] = []
	for item: Dictionary in overlay.room_items(map, "4"):
		listed.append(PropNames.kind_of(str(item["prop"])))
	for prop: String in ["column", "fence_run", "altar"]:
		check(listed.has(prop), "the shrine's room lists its %s" % prop)
	MapProps.build(whole, map, overlay)
	var fates: Dictionary = whole.get_meta(PropFates.META)
	check_eq(fates.values().count("the standing parts of the room draw this"), 2, "the room's column and fence run give way to the shrine's: %s" % fates)
	var altars: int = 0
	for node: Node in whole.find_children("*", "Node3D", true, false):
		var kind: String = str(node.get_meta("kind", ""))
		check(kind != "column" and kind != "fence_run", "the shrine's own parts stand for the room's %s" % kind)
		if kind == "altar":
			altars += 1
			var at: Vector3 = (node as Node3D).global_position
			check(Vector2(at.x, at.z).length() < 1.0, "the altar stands in the middle: %s" % at)
	check_eq(altars, 1, "the altar is stood")
	whole.free()

	var bare := MapRoomView.new()
	bare.id = "4"
	root.add_child(bare)
	MallornFlet.build_ground(bare, map)
	var boxes: Array[AABB] = StandClear.solids(bare)
	for step: int in range(3, 19):
		check(StandClear.is_free(boxes, Vector3(step * 0.5, 0.0, 0.0)), "the east way into the shrine is open at %.1f" % (step * 0.5))
	for eighth: int in range(8):
		for radius: float in [0.0, 2.0, 4.0]:
			var at := Vector3.RIGHT.rotated(Vector3.UP, TAU * eighth / 8.0) * radius
			check(StandClear.is_free(boxes, at), "a body stands inside the shrine at %s" % at)
	var column := Vector3(6.3, 0.0, 0.0).rotated(Vector3.UP, -deg_to_rad(15.0))
	check(not StandClear.is_free(boxes, column), "and not inside a column")
	bare.free()

func aloft_view(map: MapCatalogue, overlay: MapOverlay, id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	RoomTrees.build_deck(view, map)
	if view.has_node(NodePath(RoomTrees.TREE_NODE)):
		view.get_node(NodePath(RoomTrees.TREE_NODE)).free()
	return view

func with_shrine_props(overlay: MapOverlay, id: String) -> void:
	var props: Array = []
	for prop: String in ["column", "fence_run", "altar"]:
		props.append({"prop": prop, "origin": "words", "evidence": "test"})
	overlay.set_room_entry(id, {"props": props})

func check_way_across(overlay: MapOverlay) -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "FIELD", {"east": "2"})
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 0), "FIELD", {"west": "1"})
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map, overlay), "", "the map with a way across is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "and its edges")
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "1")
	RoomTrees.build_tree(view, map)
	check_tree(view, "")
	view.free()

func check_tree(view: MapRoomView, area: String) -> void:
	var tree := view.get_node_or_null(NodePath(RoomTrees.TREE_NODE)) as Node3D
	check(tree != null, "a room up a tree of \"%s\" has its tree" % area)
	if tree == null:
		return
	var row: Dictionary = RoomTrees.DECK_TREE.data["kept" if (ALOFT.data["kept_areas"] as Array).has(area) else "tree"]
	var whole := tree.get_node(^"Whole") as MeshInstance3D
	var size: float = whole.transform.basis.get_scale().x
	var trunk: float = float(tree.get_meta(TreeStand.TRUNK))
	var foot := whole.transform * whole.mesh.get_aabb()
	var centred: bool = bool(row.get("middle", false)) and not TreeDeck.open_sides(view).has(true) and not RoomExits.in_stairwell(view, Vector3.ZERO, trunk + RoomTrees.STAIR_GAP)
	var out: float = Vector2(tree.position.x, tree.position.z).length()
	if centred:
		check(out < 0.01, "its trunk goes through the middle of a deck no way crosses (%s)" % area)
	else:
		check(out >= trunk + StandClear.BODY * 2.0, "its trunk leaves the middle of the deck to the figure (%s)" % area)
	check(foot.position.y + float(row["crown"]) * size >= float(row["head"]) - 0.01, "its lowest leaves hang over the figure's head (%s)" % area)
	var wide := whole.mesh.get_aabb().size * size
	check(minf(wide.x, wide.z) >= Grid.SIZE - 0.01, "its crown is as wide as the room both ways (%s)" % area)
	var core := tree.get_node(^"Core") as MeshInstance3D
	var bark := tree.get_node(^"Trunk") as MeshInstance3D
	check(bark.mesh.get_surface_count() > 0, "the trunk is cut out of the tree's own model (%s)" % area)
	var solid_bark := bark.transform * bark.mesh.get_aabb()
	var wood := core.mesh.get_aabb()
	check(wood.position.y <= -Grid.LEVEL_HEIGHT and wood.end.y >= solid_bark.position.y, "its wood stands on the ground under the deck and meets the trunk's foot (%s)" % area)
	check(wood.end.y <= solid_bark.position.y + trunk, "and ends inside the foot, so none shows through the bark higher up (%s)" % area)
	check(solid_bark.end.y >= float(row["head"]) * 0.75, "its bark goes up past the figure's head (%s)" % area)
	check(corners_of(bark.mesh) < corners_of(whole.mesh), "and is less than the whole tree (%s)" % area)
	check_wood(whole.mesh, bark.mesh, row, area)
	var bough: float = whole.transform.origin.y + (whole.transform.basis * Vector3(0.0, whole.mesh.get_aabb().position.y + float(row["crown"]), 0.0)).y
	check(solid_bark.end.y >= bough + size, "the wood runs on into the crown with no gap over the trunk (%s)" % area)
	check((core.material_override as ShaderMaterial).shader == Palette.SHADER and (bark.get_surface_override_material(0) as ShaderMaterial).shader == Palette.SHADER, "the trunk never opens to show the figure (%s)" % area)
	check_eq(tree.get_child_count(), 3, "one tree and no boughs of their own round the deck (%s)" % area)
	var said: Array = row["trunk"]
	var box := whole.mesh.get_aabb()
	var middle := whole.transform * Vector3(box.get_center().x + float(said[0]), box.position.y, box.get_center().z + float(said[1]))
	check(Vector2(middle.x, middle.z).length() < 0.01, "the trunk, not the crown's middle, stands on its spot (%s)" % area)
	var crown := tree.transform * (whole.transform * box.get_center())
	if not centred:
		check(Vector2(crown.x, crown.z).length() < out, "its crown leans over the room (%s)" % area)
		check(minf(absf(tree.position.x), absf(tree.position.z)) >= trunk + StandClear.BODY, "a body walks past the trunk along the room's middle lines (%s)" % area)
	var solid := TreeStand.solid_of(whole, whole.global_transform * box)
	check(not StandClear.is_free([solid], tree.global_position), "nobody stands inside the trunk (%s)" % area)
	check_eq(RoomTrees.trunk_taken(view).size(), 1, "props keep clear of the trunk (%s)" % area)

func check_wood(whole: Mesh, piece: Mesh, row: Dictionary, area: String) -> void:
	check(range(whole.get_surface_count()).any(func(surface: int) -> bool: return RoomTrees.is_leaf(whole.surface_get_material(surface))), "the tree has an alpha-cut crown (%s)" % area)
	check(not range(piece.get_surface_count()).any(func(surface: int) -> bool: return RoomTrees.is_leaf(piece.surface_get_material(surface))), "no leaf surface is in the trunk piece (%s)" % area)
	var held: PackedVector3Array = GpuReadback.faces(piece)
	var thick: PackedFloat32Array = thickness(held)
	var sheets: float = 0.0
	var all: float = 0.0
	for face: int in range(0, held.size(), 3):
		all += area_of(held, face)
		sheets += area_of(held, face) if thick[face / 3] < SHEET else 0.0
	var foot: float = whole.get_aabb().position.y
	var torn: int = torn_edges(held, foot + FOOT, foot + float(row["crown"]))
	print("TRUNK PIECE %s: %d faces, %.3f of %.2f in thin sheets, %d torn edges under the crown" % [row["model"], held.size() / 3, sheets, all, torn])
	check(sheets <= all * SHEETS_LEFT, "no leaf hangs on the bare boughs: %.3f of %.2f is thin sheets (%s)" % [sheets, all, area])
	check_eq(torn, 0, "the wood under the crown is whole, with no hole in its bark (%s)" % area)

func torn_edges(faces: PackedVector3Array, low: float, high: float) -> int:
	var uses: Dictionary[Array, int] = {}
	for corner: int in range(faces.size()):
		var one := Vector3i((faces[corner] / RoomTrees.WELD).round())
		var two := Vector3i((faces[corner - 2 if corner % 3 == 2 else corner + 1] / RoomTrees.WELD).round())
		var top: float = maxf(one.y, two.y) * RoomTrees.WELD
		if one != two and top > low and top <= high:
			var edge: Array[Vector3i] = [one if one < two else two, two if one < two else one]
			uses[edge] = uses.get(edge, 0) + 1
	return uses.values().count(1)

func area_of(faces: PackedVector3Array, face: int) -> float:
	return (faces[face + 1] - faces[face]).cross(faces[face + 2] - faces[face]).length() * 0.5

func thickness(faces: PackedVector3Array) -> PackedFloat32Array:
	var walls := TriangleMesh.new()
	walls.create_from_faces(faces)
	var found := PackedFloat32Array()
	for face: int in range(0, faces.size(), 3):
		var out: Vector3 = (faces[face + 1] - faces[face]).cross(faces[face + 2] - faces[face]).normalized()
		var rim: float = faces[face].distance_to(faces[face + 1]) + faces[face + 1].distance_to(faces[face + 2]) + faces[face + 2].distance_to(faces[face])
		var middle: Vector3 = (faces[face] + faces[face + 1] + faces[face + 2]) / 3.0
		var thin: float = INF
		for way: Vector3 in [out, -out]:
			var hit: Dictionary = walls.intersect_ray(middle + way * STEP, way)
			if hit.is_empty():
				continue
			var wall: int = hit["face_index"]
			var met: Vector3 = hit["position"]
			var other: Vector3 = (faces[wall * 3 + 1] - faces[wall * 3]).cross(faces[wall * 3 + 2] - faces[wall * 3]).normalized()
			if wall != face / 3 and out.dot(other) < -0.5:
				thin = minf(thin, middle.distance_to(met))
		found.append(thin * rim / maxf(2.0 * area_of(faces, face), 0.000001))
	return found

func corners_of(mesh: Mesh) -> int:
	return GpuReadback.faces(mesh).size()

func check_words() -> void:
	var read := func(item: Dictionary) -> Dictionary: return {"state": item["state"], "place": item.get("place", "")}
	check(RoomTrees.is_the_tree({"prop": "tree", "origin": "text", "state": ""}, read), "a tree the room's words name is the one it is up in")
	check(RoomTrees.is_the_tree({"prop": "tree", "origin": "seeded"}, read), "a tree sown on the boards is dropped too")
	check(not RoomTrees.is_the_tree({"prop": "tree", "origin": "text", "state": TreeWords.LYING}, read), "a fallen one is not it")
	check(not RoomTrees.is_the_tree({"prop": "tree", "origin": "hand", "state": ""}, read), "a tree a hand stood stays")
	check(not RoomTrees.is_the_tree({"prop": "bench", "origin": "text", "state": ""}, read), "and so does all else")
	check(RoomTrees.is_climbed({"prop": "tree", "origin": "text", "state": "", "place": TreeWords.MIDDLE}, read), "the tree in the middle of the room below is the one climbed, drawn once with the deck")
	check(not RoomTrees.is_climbed({"prop": "tree", "origin": "text", "state": "", "place": TreeWords.ROWS}, read), "the trees along its sides stay")
