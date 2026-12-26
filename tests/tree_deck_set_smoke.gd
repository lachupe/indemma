# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const ALOFT: JSON = preload("res://data/props/aloft_tree.json")
const SHEET: float = 0.3
const STEP: float = 0.0002
const SHEETS_LEFT: float = 0.02
const WOOD_KEPT: float = 0.98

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
	check_blades()
	check_words()
	end_test(0)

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
	check(Vector2(tree.position.x, tree.position.z).length() >= trunk + StandClear.BODY * 2.0, "its trunk leaves the middle of the deck to the figure (%s)" % area)
	check(foot.position.y + float(row["crown"]) * size >= RoomTrees.HEAD_ROOM - 0.01, "its lowest leaves hang over the figure's head (%s)" % area)
	var wide := whole.mesh.get_aabb().size * size
	check(minf(wide.x, wide.z) >= Grid.SIZE - 0.01, "its crown is as wide as the room both ways (%s)" % area)
	var core := tree.get_node(^"Core") as MeshInstance3D
	var bark := tree.get_node(^"Trunk") as MeshInstance3D
	check(bark.mesh.get_surface_count() > 0, "the trunk is cut out of the tree's own model (%s)" % area)
	var solid_bark := bark.transform * bark.mesh.get_aabb()
	var wood := core.mesh.get_aabb()
	check(wood.position.y <= -Grid.LEVEL_HEIGHT and wood.end.y >= solid_bark.position.y, "its wood stands on the ground under the deck and meets the trunk's foot (%s)" % area)
	check(wood.end.y <= solid_bark.position.y + trunk, "and ends inside the foot, so none shows through the bark higher up (%s)" % area)
	check(solid_bark.end.y >= RoomTrees.HEAD_ROOM * 0.75, "its bark goes up past the figure's head (%s)" % area)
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
	check(Vector2(crown.x, crown.z).length() < Vector2(tree.position.x, tree.position.z).length(), "its crown leans over the room (%s)" % area)
	check(minf(absf(tree.position.x), absf(tree.position.z)) >= trunk + StandClear.BODY, "a body walks past the trunk along the room's middle lines (%s)" % area)
	var solid := TreeStand.solid_of(whole, whole.global_transform * box)
	check(not StandClear.is_free([solid], tree.global_position), "nobody stands inside the trunk (%s)" % area)
	check_eq(RoomTrees.trunk_taken(view).size(), 1, "props keep clear of the trunk (%s)" % area)

func check_wood(whole: Mesh, piece: Mesh, row: Dictionary, area: String) -> void:
	check(not range(piece.get_surface_count()).any(func(surface: int) -> bool: return cut_out(piece, surface)), "no leaf surface is in the trunk piece (%s)" % area)
	var said: Array = row["trunk"]
	var box: AABB = whole.get_aabb()
	var base := Vector3(box.get_center().x + float(said[0]), box.position.y, box.get_center().z + float(said[1]))
	var reach: float = float(said[2]) * RoomTrees.TRUNK_WIDE
	var joined := PackedVector3Array()
	for surface: int in range(whole.get_surface_count()):
		if not cut_out(whole, surface):
			joined.append_array(joined_faces(whole, surface, base, reach, float(row["crown"])))
	var held: PackedVector3Array = GpuReadback.faces(piece)
	var kept: Dictionary[Vector3i, bool] = {}
	for face: int in range(0, held.size(), 3):
		for near: int in range(27):
			kept[spot(held, face) + Vector3i(near % 3 - 1, near / 3 % 3 - 1, near / 9 - 1)] = true
	var before: PackedFloat32Array = thickness(joined)
	var wood: float = 0.0
	var wood_kept: float = 0.0
	var bark_lost: int = 0
	for face: int in range(0, joined.size(), 3):
		var stays: bool = kept.has(spot(joined, face))
		if not stays and minf(joined[face].y, minf(joined[face + 1].y, joined[face + 2].y)) <= base.y + float(row["crown"]):
			bark_lost += 1
		if before[face / 3] > 1.0:
			wood += area_of(joined, face)
			wood_kept += area_of(joined, face) if stays else 0.0
	check_eq(bark_lost, 0, "the trunk under the crown keeps every face (%s)" % area)
	check(wood_kept >= wood * WOOD_KEPT, "the boughs stay whole: %.2f of %.2f (%s)" % [wood_kept, wood, area])
	var after: PackedFloat32Array = thickness(held)
	var sheets: float = 0.0
	var all: float = 0.0
	for face: int in range(0, held.size(), 3):
		all += area_of(held, face)
		sheets += area_of(held, face) if after[face / 3] < SHEET else 0.0
	print("TRUNK PIECE %s: %d faces joined to the trunk, %d kept, %.3f of %.2f in thin sheets" % [row["model"], joined.size() / 3, held.size() / 3, sheets, all])
	check(sheets <= all * SHEETS_LEFT, "no leaf hangs on the bare boughs: %.3f of %.2f is thin sheets (%s)" % [sheets, all, area])
	var alone: int = 0
	for surface: int in range(piece.get_surface_count()):
		alone += joined_faces(piece, surface, base, reach, float(row["crown"])).size()
	check_eq(alone, held.size(), "the trunk piece is one piece, nothing floats beside it (%s)" % area)

func joined_faces(mesh: Mesh, surface: int, base: Vector3, reach: float, crown: float) -> PackedVector3Array:
	var arrays: Array = GpuReadback.arrays(mesh, surface)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var corners := PackedInt32Array(range(points.size()))
	if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		corners = arrays[Mesh.ARRAY_INDEX]
	var faces := PackedVector3Array()
	for corner: int in RoomTrees.joined_to_trunk(points, corners, base, reach, crown):
		faces.append(points[corner])
	return faces

func cut_out(mesh: Mesh, surface: int) -> bool:
	return (mesh.surface_get_material(surface) as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR

func spot(faces: PackedVector3Array, face: int) -> Vector3i:
	return Vector3i(((faces[face] + faces[face + 1] + faces[face + 2]) * 1000.0).round())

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

func check_blades() -> void:
	var stem := PackedInt32Array([0, 1, 3, 0, 3, 2, 4, 6, 7, 4, 7, 5, 0, 4, 5, 0, 5, 1, 2, 3, 7, 2, 7, 6, 0, 2, 6, 0, 6, 4, 1, 5, 7, 1, 7, 3])
	var held: PackedInt32Array = stem.duplicate()
	held.append_array(PackedInt32Array([8, 9, 10, 8, 10, 11, 8, 11, 9, 9, 11, 10]))
	var points := PackedVector3Array()
	for corner: int in range(8):
		points.append(Vector3(corner / 4, corner / 2 % 2, corner % 2))
	points.append_array(PackedVector3Array([Vector3(3.0, 0.0, 0.0), Vector3(4.0, 0.01, 0.0), Vector3(4.0, 0.0, 1.0), Vector3(3.0, 0.01, 1.0)]))
	var picture := Image.create(2, 1, false, Image.FORMAT_RGB8)
	picture.set_pixel(0, 0, Color(0.45, 0.4, 0.3))
	picture.set_pixel(1, 0, Color(0.45, 0.5, 0.2))
	for leaf: bool in [true, false]:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		var spots := PackedVector2Array()
		for corner: int in range(points.size()):
			spots.append(Vector2(0.75 if leaf and corner >= 8 else 0.25, 0.5))
		arrays[Mesh.ARRAY_TEX_UV] = spots
		var wood: PackedInt32Array = TreeWood.unpainted(arrays, held, stem, RoomTrees.welded(points), picture)
		check_eq(wood, stem if leaf else held, "a flat blade in the leaf's colour goes" if leaf else "a flat twig in the bark's colour stays")

func check_words() -> void:
	var read := func(item: Dictionary) -> Dictionary: return {"state": item["state"], "place": item.get("place", "")}
	check(RoomTrees.is_the_tree({"prop": "tree", "origin": "text", "state": ""}, read), "a tree the room's words name is the one it is up in")
	check(RoomTrees.is_the_tree({"prop": "tree", "origin": "seeded"}, read), "a tree sown on the boards is dropped too")
	check(not RoomTrees.is_the_tree({"prop": "tree", "origin": "text", "state": TreeWords.LYING}, read), "a fallen one is not it")
	check(not RoomTrees.is_the_tree({"prop": "tree", "origin": "hand", "state": ""}, read), "a tree a hand stood stays")
	check(not RoomTrees.is_the_tree({"prop": "bench", "origin": "text", "state": ""}, read), "and so does all else")
	check(RoomTrees.is_climbed({"prop": "tree", "origin": "text", "state": "", "place": TreeWords.MIDDLE}, read), "the tree in the middle of the room below is the one climbed, drawn once with the deck")
	check(not RoomTrees.is_climbed({"prop": "tree", "origin": "text", "state": "", "place": TreeWords.ROWS}, read), "the trees along its sides stay")
