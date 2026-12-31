class_name HouseInside
extends RefCounted
const LapSpy_house_inside = preload("res://tools/lap_spy.gd")

const FLOOR: String = "HouseFloor"
const EARTH_INSIDE: Array[String] = ["FOREST", "CAVERN", "TUNNEL"]
const WALL_HALF: float = 0.12
const FOOTING: String = "HouseFooting"
const CUT: StringName = &"land_cut"
const NEAR: float = 1.25
const FOOTING_LIP: float = 0.06
const EDGE_STEPS: int = 32

static func floor_name(stated: String, terrain: String) -> String:
	LapSpy_house_inside.lap("house_inside:14")
	if not stated.is_empty():
		LapSpy_house_inside.lap("house_inside:15")
		return stated
	LapSpy_house_inside.lap("house_inside:16")
	return "earth" if terrain in EARTH_INSIDE else ""

static func wanted(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	LapSpy_house_inside.lap("house_inside:19")
	return view.surfaced and catalogue.layout.house_floor(view.id) \
		and BakedRooms.look_sky(catalogue, view.id) != BakedRooms.OPEN

static func follow(view: MapRoomView, catalogue: MapCatalogue, inside: bool) -> void:
	LapSpy_house_inside.lap("house_inside:23")
	var ground: Node3D = RoomGroundFrame.ground_node(view)
	LapSpy_house_inside.lap("house_inside:24")
	var laid := ground.get_node_or_null(FLOOR) as MeshInstance3D
	LapSpy_house_inside.lap("house_inside:25")
	if laid == null and (not inside or catalogue == null):
		LapSpy_house_inside.lap("house_inside:26")
		return
	LapSpy_house_inside.lap("house_inside:27")
	if not inside or not wanted(view, catalogue):
		LapSpy_house_inside.lap("house_inside:28")
		if laid != null:
			LapSpy_house_inside.lap("house_inside:29")
			ground.remove_child(laid)
			LapSpy_house_inside.lap("house_inside:30")
			laid.queue_free()
			LapSpy_house_inside.lap("house_inside:31")
			LandHoles.version += 1
		LapSpy_house_inside.lap("house_inside:32")
		return
	LapSpy_house_inside.lap("house_inside:33")
	if laid != null:
		LapSpy_house_inside.lap("house_inside:34")
		return
	LapSpy_house_inside.lap("house_inside:35")
	laid = MeshInstance3D.new()
	LapSpy_house_inside.lap("house_inside:36")
	laid.name = FLOOR
	LapSpy_house_inside.lap("house_inside:37")
	laid.mesh = floor_mesh(RoomExits.stair_hole(view))
	LapSpy_house_inside.lap("house_inside:38")
	laid.material_override = RoomAttach.ground_material(catalogue, params(catalogue, view.id))
	LapSpy_house_inside.lap("house_inside:39")
	var seat: Placement.Spot = Placement.spot(Callable(), Vector2.INF, SurfaceRank.STEP)
	LapSpy_house_inside.lap("house_inside:40")
	seat.level = 0.0
	LapSpy_house_inside.lap("house_inside:41")
	Placement.place(laid, seat, Placement.Footing.HANG)
	LapSpy_house_inside.lap("house_inside:42")
	DrawReach.none(laid)
	LapSpy_house_inside.lap("house_inside:43")
	ground.add_child(laid)
	LapSpy_house_inside.lap("house_inside:44")
	settle_land(view, laid)
	LapSpy_house_inside.lap("house_inside:45")
	LandHoles.version += 1

static func settle_land(view: MapRoomView, laid: MeshInstance3D) -> void:
	LapSpy_house_inside.lap("house_inside:48")
	var edge: PackedVector3Array = land_edge(view, laid)
	LapSpy_house_inside.lap("house_inside:49")
	var rise: float = rise_of(edge)
	LapSpy_house_inside.lap("house_inside:50")
	if rise > NEAR:
		LapSpy_house_inside.lap("house_inside:51")
		return
	LapSpy_house_inside.lap("house_inside:52")
	laid.set_meta(CUT, true)
	LapSpy_house_inside.lap("house_inside:53")
	if rise <= 0.0:
		LapSpy_house_inside.lap("house_inside:54")
		return
	LapSpy_house_inside.lap("house_inside:55")
	var footing := MeshInstance3D.new()
	LapSpy_house_inside.lap("house_inside:56")
	footing.name = FOOTING
	LapSpy_house_inside.lap("house_inside:57")
	footing.mesh = footing_mesh(edge)
	LapSpy_house_inside.lap("house_inside:58")
	footing.material_override = BarrierRocks.material()
	LapSpy_house_inside.lap("house_inside:59")
	DrawReach.none(footing)
	LapSpy_house_inside.lap("house_inside:60")
	laid.add_child(footing)

static func land_edge(view: MapRoomView, laid: MeshInstance3D) -> PackedVector3Array:
	LapSpy_house_inside.lap("house_inside:63")
	var size: Vector3 = laid.global_transform.basis.get_scale()
	LapSpy_house_inside.lap("house_inside:64")
	var half := Vector2(Grid.SIZE / 2.0 - WALL_HALF / size.x, Grid.SIZE / 2.0 - WALL_HALF / size.z)
	LapSpy_house_inside.lap("house_inside:65")
	var to_view: Transform3D = RoomGroundFrame.ground_node(view).transform * laid.transform
	LapSpy_house_inside.lap("house_inside:66")
	var to_floor: Transform3D = to_view.affine_inverse()
	LapSpy_house_inside.lap("house_inside:67")
	var land: Callable = Placement.view_ground(view)
	LapSpy_house_inside.lap("house_inside:68")
	var corners: Array[Vector2] = [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]
	LapSpy_house_inside.lap("house_inside:69")
	var edge := PackedVector3Array()
	LapSpy_house_inside.lap("house_inside:70")
	for side: int in range(4):
		LapSpy_house_inside.lap("house_inside:71")
		for step: int in range(EDGE_STEPS):
			LapSpy_house_inside.lap("house_inside:72")
			var at: Vector2 = corners[side].lerp(corners[(side + 1) % 4], float(step) / EDGE_STEPS)
			LapSpy_house_inside.lap("house_inside:73")
			var stood: Vector3 = to_view * Vector3(at.x, 0.0, at.y)
			LapSpy_house_inside.lap("house_inside:74")
			var height: float = land.call(stood)
			LapSpy_house_inside.lap("house_inside:75")
			stood.y = height
			LapSpy_house_inside.lap("house_inside:76")
			edge.append(Vector3(at.x, (to_floor * stood).y, at.y))
	LapSpy_house_inside.lap("house_inside:77")
	return edge

static func rise_of(edge: PackedVector3Array) -> float:
	LapSpy_house_inside.lap("house_inside:80")
	var rise: float = -INF
	LapSpy_house_inside.lap("house_inside:81")
	for point: Vector3 in edge:
		LapSpy_house_inside.lap("house_inside:82")
		rise = maxf(rise, point.y)
	LapSpy_house_inside.lap("house_inside:83")
	return rise

static func footing_mesh(edge: PackedVector3Array) -> ArrayMesh:
	LapSpy_house_inside.lap("house_inside:86")
	var vertices := PackedVector3Array()
	LapSpy_house_inside.lap("house_inside:87")
	var normals := PackedVector3Array()
	LapSpy_house_inside.lap("house_inside:88")
	var indices := PackedInt32Array()
	LapSpy_house_inside.lap("house_inside:89")
	for k: int in range(edge.size()):
		LapSpy_house_inside.lap("house_inside:90")
		var here: Vector3 = edge[k]
		LapSpy_house_inside.lap("house_inside:91")
		var next: Vector3 = edge[(k + 1) % edge.size()]
		LapSpy_house_inside.lap("house_inside:92")
		if here.y <= 0.0 and next.y <= 0.0:
			LapSpy_house_inside.lap("house_inside:93")
			continue
		LapSpy_house_inside.lap("house_inside:94")
		var at: int = vertices.size()
		LapSpy_house_inside.lap("house_inside:95")
		var along: Vector3 = Vector3(next.x - here.x, 0.0, next.z - here.z).normalized()
		LapSpy_house_inside.lap("house_inside:96")
		vertices.append_array(PackedVector3Array([Vector3(here.x, 0.0, here.z), Vector3(here.x, maxf(here.y, 0.0) + FOOTING_LIP, here.z),
			Vector3(next.x, maxf(next.y, 0.0) + FOOTING_LIP, next.z), Vector3(next.x, 0.0, next.z)]))
		LapSpy_house_inside.lap("house_inside:98")
		for corner: int in range(4):
			LapSpy_house_inside.lap("house_inside:99")
			normals.append(Vector3(-along.z, 0.0, along.x))
		LapSpy_house_inside.lap("house_inside:100")
		indices.append_array(PackedInt32Array([at, at + 1, at + 2, at, at + 2, at + 3]))
	LapSpy_house_inside.lap("house_inside:101")
	var arrays: Array = []
	LapSpy_house_inside.lap("house_inside:102")
	arrays.resize(Mesh.ARRAY_MAX)
	LapSpy_house_inside.lap("house_inside:103")
	arrays[Mesh.ARRAY_VERTEX] = vertices
	LapSpy_house_inside.lap("house_inside:104")
	arrays[Mesh.ARRAY_NORMAL] = normals
	LapSpy_house_inside.lap("house_inside:105")
	arrays[Mesh.ARRAY_INDEX] = indices
	LapSpy_house_inside.lap("house_inside:106")
	var mesh := ArrayMesh.new()
	LapSpy_house_inside.lap("house_inside:107")
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	LapSpy_house_inside.lap("house_inside:108")
	return mesh

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_house_inside.lap("house_inside:111")
	var edge := PackedVector3Array([Vector3.UP, Vector3.UP + Vector3.RIGHT, Vector3.UP + Vector3.BACK])
	LapSpy_house_inside.lap("house_inside:112")
	var footing := MeshInstance3D.new()
	LapSpy_house_inside.lap("house_inside:113")
	footing.mesh = footing_mesh(edge)
	LapSpy_house_inside.lap("house_inside:114")
	footing.material_override = BarrierRocks.material()
	LapSpy_house_inside.lap("house_inside:115")
	return [{"piece": footing}]

static func floor_mesh(hole: Rect2) -> ArrayMesh:
	LapSpy_house_inside.lap("house_inside:118")
	var whole := Rect2(-Grid.SIZE / 2.0, -Grid.SIZE / 2.0, Grid.SIZE, Grid.SIZE)
	LapSpy_house_inside.lap("house_inside:119")
	var parts: Array[Rect2] = [whole]
	LapSpy_house_inside.lap("house_inside:120")
	var cut: Rect2 = hole.intersection(whole)
	LapSpy_house_inside.lap("house_inside:121")
	if cut.has_area():
		LapSpy_house_inside.lap("house_inside:122")
		parts = [Rect2(whole.position, Vector2(whole.size.x, cut.position.y - whole.position.y)),
			Rect2(whole.position.x, cut.end.y, whole.size.x, whole.end.y - cut.end.y),
			Rect2(whole.position.x, cut.position.y, cut.position.x - whole.position.x, cut.size.y),
			Rect2(cut.end.x, cut.position.y, whole.end.x - cut.end.x, cut.size.y)]
	LapSpy_house_inside.lap("house_inside:126")
	var mesh := ArrayMesh.new()
	LapSpy_house_inside.lap("house_inside:127")
	GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, GroundProducer.flat_arrays(parts.filter(func(part: Rect2) -> bool: return part.has_area()), 0.0))
	LapSpy_house_inside.lap("house_inside:128")
	return mesh

static func params(catalogue: MapCatalogue, id: String) -> Dictionary:
	LapSpy_house_inside.lap("house_inside:131")
	var layout: MapLayout = catalogue.layout
	LapSpy_house_inside.lap("house_inside:132")
	var cell: Vector3i = layout.cell_of(id)
	LapSpy_house_inside.lap("house_inside:133")
	var middle: Vector3 = RectIndex.size_offset(layout, id)
	LapSpy_house_inside.lap("house_inside:134")
	var terrain: String = BakedRooms.word(catalogue, id, "floor_terrain")
	LapSpy_house_inside.lap("house_inside:135")
	return {"terrain_type": GroundKinds.TYPES["CITY"], "ground_color": Color(Vocab.ground_colour("CITY")),
		"floor_kind": FloorLook.kind_of_floor(floor_name(RoomFloors.of(catalogue, id), terrain)), "room_scale": layout.dims_of(id),
		"map_origin": Vector2(cell.x, -cell.y) * Grid.SIZE + Vector2(middle.x, middle.z)}

static func openings(views: Dictionary) -> Array[Rect2]:
	LapSpy_house_inside.lap("house_inside:140")
	var found: Array[Rect2] = []
	LapSpy_house_inside.lap("house_inside:141")
	for key: Variant in views:
		LapSpy_house_inside.lap("house_inside:142")
		var view: MapRoomView = views[key] as MapRoomView
		LapSpy_house_inside.lap("house_inside:143")
		if view == null or not view.is_inside_tree() or view.ground == null:
			LapSpy_house_inside.lap("house_inside:144")
			continue
		LapSpy_house_inside.lap("house_inside:145")
		var laid := view.ground.get_node_or_null(FLOOR) as MeshInstance3D
		LapSpy_house_inside.lap("house_inside:146")
		if laid == null or not laid.has_meta(CUT) or not laid.is_visible_in_tree():
			LapSpy_house_inside.lap("house_inside:147")
			continue
		LapSpy_house_inside.lap("house_inside:148")
		var box: AABB = laid.global_transform * AABB(Vector3(-0.5, 0.0, -0.5) * Grid.SIZE, Vector3(Grid.SIZE, 0.0, Grid.SIZE))
		LapSpy_house_inside.lap("house_inside:149")
		found.append(Rect2(box.position.x, box.position.z, box.size.x, box.size.z).grow(-WALL_HALF))
	LapSpy_house_inside.lap("house_inside:150")
	return found
