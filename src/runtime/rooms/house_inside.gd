class_name HouseInside
extends RefCounted

const FLOOR: String = "HouseFloor"
const EARTH_INSIDE: Array[String] = ["FOREST", "CAVERN", "TUNNEL"]
const WALL_HALF: float = 0.12
const FOOTING: String = "HouseFooting"
const CUT: StringName = &"land_cut"
const NEAR: float = 1.25
const FOOTING_LIP: float = 0.06
const EDGE_STEPS: int = 32
const AROUND: String = "AroundHouse"
const LAND_AROUND: String = "FIELD"

static func floor_name(stated: String, terrain: String) -> String:
	if not stated.is_empty():
		return stated
	return "earth" if terrain in EARTH_INSIDE else ""

static func wanted(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	return view.surfaced and catalogue.layout.house_floor(view.id) \
		and BakedRooms.look_sky(catalogue, view.id) != BakedRooms.OPEN

static func lay_around(view: MapRoomView, catalogue: MapCatalogue) -> void:
	if catalogue == null:
		return
	var house := WholeHouse.stands_on(catalogue, view.id)
	if not house.has_area():
		return
	var dims: Vector2 = catalogue.layout.dims_of(view.id)
	var laid := MeshInstance3D.new()
	laid.name = AROUND
	laid.mesh = floor_mesh(Rect2(house.position / dims, house.size / dims))
	laid.material_override = RoomAttach.ground_material(catalogue, around_params(catalogue, view.id))
	laid.layers = RenderLayers.OUTSIDE_LAYER
	seat_over_ground(laid)
	DrawReach.none(laid)
	RoomGroundFrame.ground_node(view).add_child(laid)

static func around_params(catalogue: MapCatalogue, id: String) -> Dictionary:
	var beside := land_beside(catalogue, id)
	var ground: GroundHeight = catalogue.layout.ground
	var terrain: int = ground.ground_type(beside) if not beside.is_empty() else 0
	var colour: Color = ground.ground_colour(beside) if not beside.is_empty() else Color(Vocab.ground_colour(LAND_AROUND))
	return params(catalogue, id).merged({"terrain_type": terrain, "ground_color": colour, "floor_kind": 0, "weathered": true}, true)

static func land_beside(catalogue: MapCatalogue, id: String) -> String:
	var layout: MapLayout = catalogue.layout
	var rim: Dictionary = FootRead.record(layout, layout.space_of(id)).get("rim", {})
	var met: Dictionary = {}
	var found: String = ""
	var most: int = 0
	for cell: Vector3i in rim:
		for owner: Array in (rim[cell] as Dictionary).get("o", []):
			var room := str(owner[1])
			if int(owner[0]) != GroundKinds.ROOM or not FloorLook.weathered(catalogue, room):
				continue
			var terrain: int = layout.ground.ground_type(room)
			met[terrain] = int(met.get(terrain, 0)) + 1
			if int(met[terrain]) > most:
				most = met[terrain]
				found = room
	return found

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
	seat_over_ground(laid)
	DrawReach.none(laid)
	ground.add_child(laid)
	settle_land(view, laid)
	LandHoles.version += 1

static func seat_over_ground(laid: MeshInstance3D) -> void:
	var seat: Placement.Spot = Placement.spot(Callable(), Vector2.INF, SurfaceRank.STEP)
	seat.level = 0.0
	Placement.place(laid, seat, Placement.Footing.HANG)

static func settle_land(view: MapRoomView, laid: MeshInstance3D) -> void:
	var edge: PackedVector3Array = land_edge(view, laid)
	var rise: float = rise_of(edge)
	if rise > NEAR:
		return
	laid.set_meta(CUT, true)
	if rise <= 0.0:
		return
	var footing := MeshInstance3D.new()
	footing.name = FOOTING
	footing.mesh = footing_mesh(edge)
	footing.material_override = BarrierRocks.material()
	DrawReach.none(footing)
	laid.add_child(footing)

static func land_edge(view: MapRoomView, laid: MeshInstance3D) -> PackedVector3Array:
	var size: Vector3 = laid.global_transform.basis.get_scale()
	var half := Vector2(Grid.SIZE / 2.0 - WALL_HALF / size.x, Grid.SIZE / 2.0 - WALL_HALF / size.z)
	var to_view: Transform3D = RoomGroundFrame.ground_node(view).transform * laid.transform
	var to_floor: Transform3D = to_view.affine_inverse()
	var land: Callable = Placement.view_ground(view)
	var corners: Array[Vector2] = [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]
	var edge := PackedVector3Array()
	for side: int in range(4):
		for step: int in range(EDGE_STEPS):
			var at: Vector2 = corners[side].lerp(corners[(side + 1) % 4], float(step) / EDGE_STEPS)
			var stood: Vector3 = to_view * Vector3(at.x, 0.0, at.y)
			var height: float = land.call(stood)
			stood.y = height
			edge.append(Vector3(at.x, (to_floor * stood).y, at.y))
	return edge

static func rise_of(edge: PackedVector3Array) -> float:
	var rise: float = -INF
	for point: Vector3 in edge:
		rise = maxf(rise, point.y)
	return rise

static func footing_mesh(edge: PackedVector3Array) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for k: int in range(edge.size()):
		var here: Vector3 = edge[k]
		var next: Vector3 = edge[(k + 1) % edge.size()]
		if here.y <= 0.0 and next.y <= 0.0:
			continue
		var at: int = vertices.size()
		var along: Vector3 = Vector3(next.x - here.x, 0.0, next.z - here.z).normalized()
		vertices.append_array(PackedVector3Array([Vector3(here.x, 0.0, here.z), Vector3(here.x, maxf(here.y, 0.0) + FOOTING_LIP, here.z),
			Vector3(next.x, maxf(next.y, 0.0) + FOOTING_LIP, next.z), Vector3(next.x, 0.0, next.z)]))
		for corner: int in range(4):
			normals.append(Vector3(-along.z, 0.0, along.x))
		indices.append_array(PackedInt32Array([at, at + 1, at + 2, at, at + 2, at + 3]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func warm_drawn() -> Array[Dictionary]:
	var edge := PackedVector3Array([Vector3.UP, Vector3.UP + Vector3.RIGHT, Vector3.UP + Vector3.BACK])
	var footing := MeshInstance3D.new()
	footing.mesh = footing_mesh(edge)
	footing.material_override = BarrierRocks.material()
	return [{"piece": footing}]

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
		"floor_kind": FloorLook.kind_of_floor(floor_name(RoomFloors.of(catalogue, id), terrain)), "room_scale": layout.dims_of(id),
		"map_origin": Vector2(cell.x, -cell.y) * Grid.SIZE + Vector2(middle.x, middle.z)}

static func openings(views: Dictionary) -> Array[Rect2]:
	var found: Array[Rect2] = []
	for key: Variant in views:
		var view: MapRoomView = views[key] as MapRoomView
		if view == null or not view.is_inside_tree() or view.ground == null:
			continue
		var laid := view.ground.get_node_or_null(FLOOR) as MeshInstance3D
		if laid == null or not laid.has_meta(CUT) or not laid.is_visible_in_tree():
			continue
		var box: AABB = laid.global_transform * AABB(Vector3(-0.5, 0.0, -0.5) * Grid.SIZE, Vector3(Grid.SIZE, 0.0, Grid.SIZE))
		found.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(-WALL_HALF))
	return found
