class_name HouseInside
extends RefCounted

const FLOOR: String = "HouseFloor"
const EARTH_INSIDE: Array[String] = ["FOREST", "CAVERN", "TUNNEL"]
const WALL_HALF: float = 0.12

static func floor_name(stated: String, terrain: String) -> String:
	if not stated.is_empty():
		return stated
	return "earth" if terrain in EARTH_INSIDE else ""

static func wanted(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	return view.surfaced and not view.floor_laid and catalogue.layout.house_floor(view.id) \
		and BakedRooms.look_sky(catalogue, view.id) != BakedRooms.OPEN

static func follow(view: MapRoomView, catalogue: MapCatalogue, inside: bool) -> void:
	var ground: Node3D = RoomGroundFrame.ground_node(view)
	var laid := ground.get_node_or_null(FLOOR) as MeshInstance3D
	if laid == null and (not inside or catalogue == null):
		return
	if not inside or not wanted(view, catalogue):
		if laid != null:
			ground.remove_child(laid)
			laid.queue_free()
			LandHoles.version += 1
		return
	if laid != null:
		return
	laid = MeshInstance3D.new()
	laid.name = FLOOR
	laid.mesh = floor_mesh(RoomExits.stair_hole(view))
	laid.material_override = RoomAttach.ground_material(catalogue, params(catalogue, view.id))
	laid.position.y = SurfaceRank.STEP
	DrawReach.none(laid)
	ground.add_child(laid)
	LandHoles.version += 1

static func floor_mesh(hole: Rect2) -> ArrayMesh:
	var whole := Rect2(-Grid.SIZE / 2.0, -Grid.SIZE / 2.0, Grid.SIZE, Grid.SIZE)
	var parts: Array[Rect2] = [whole]
	var cut: Rect2 = hole.intersection(whole)
	if cut.has_area():
		parts = [Rect2(whole.position, Vector2(whole.size.x, cut.position.y - whole.position.y)),
			Rect2(whole.position.x, cut.end.y, whole.size.x, whole.end.y - cut.end.y),
			Rect2(whole.position.x, cut.position.y, cut.position.x - whole.position.x, cut.size.y),
			Rect2(cut.end.x, cut.position.y, whole.end.x - cut.end.x, cut.size.y)]
	var mesh := ArrayMesh.new()
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, GroundProducer.flat_arrays(parts.filter(func(part: Rect2) -> bool: return part.has_area()), 0.0))
	return mesh

static func params(catalogue: MapCatalogue, id: String) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var cell: Vector3i = layout.cell_of(id)
	var middle: Vector3 = RectIndex.size_offset(layout, id)
	var terrain: String = BakedRooms.word(catalogue, id, "floor_terrain")
	return {"terrain_type": GroundKinds.TYPES["CITY"], "ground_color": Color(Vocab.ground_colour("CITY")),
		"floor_kind": RoomMaterials.kind_of_floor(floor_name(RoomFloors.of(catalogue, id), terrain)), "room_scale": layout.dims_of(id),
		"map_origin": Vector2(cell.x, -cell.y) * Grid.SIZE + Vector2(middle.x, middle.z)}

static func openings(views: Dictionary) -> Array[Rect2]:
	var found: Array[Rect2] = []
	for key: Variant in views:
		var view: MapRoomView = views[key] as MapRoomView
		if view == null or not view.is_inside_tree() or view.ground == null:
			continue
		var laid := view.ground.get_node_or_null(FLOOR) as MeshInstance3D
		if laid == null or not laid.is_visible_in_tree():
			continue
		var box: AABB = laid.global_transform * AABB(Vector3(-0.5, 0.0, -0.5) * Grid.SIZE, Vector3(Grid.SIZE, 0.0, Grid.SIZE))
		found.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(-WALL_HALF))
	return found
