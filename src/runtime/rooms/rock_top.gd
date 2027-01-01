class_name RockTop
extends RefCounted

const LEAST_DROP: float = 1.0
const PIECE: String = "rock_tor"
const MATERIAL: String = "rock"
const NODE: String = "RockTor"

static func foot_of(catalogue: MapCatalogue, id: String) -> String:
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id):
		return ""
	var pattern: String = TypedRead.text(TypedRead.dict_of(JsonFile.fixed(WayGround.TABLE)), "rock_top")
	if WordLists.compiled(pattern).search(RoomWords.normalize(catalogue.room_table.name_of(id))) == null \
			or BakedRooms.look_sky(catalogue, id) != BakedRooms.OPEN:
		return ""
	var layout: MapLayout = catalogue.layout
	var top: Rect2 = layout.rect_of(id)
	for target: Variant in catalogue.known_outgoing(id, "down"):
		var under: String = str(target)
		if not layout.room_table.has(under):
			continue
		var base: Rect2 = layout.rect_of(under)
		if base.has_point(top.get_center()) and top.get_area() < base.get_area() \
				and layout.ground.stand_height(id) - layout.ground.stand_height(under) >= LEAST_DROP:
			return under
	return ""

static func top_over(catalogue: MapCatalogue, id: String) -> String:
	if catalogue == null or not catalogue.room_table.has(id):
		return ""
	for target: Variant in catalogue.known_outgoing(id, "up"):
		if foot_of(catalogue, str(target)) == id:
			return str(target)
	return ""

static func piece() -> String:
	for named: String in NatureKit.way_pieces(PIECE, MATERIAL):
		if NatureMeshes.mesh(named) != null:
			return named
	return ""

static func stands_on_one(catalogue: MapCatalogue, id: String) -> bool:
	return not foot_of(catalogue, id).is_empty() and not piece().is_empty()

static func draws_way(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	var other: String = top_over(catalogue, id) if direction == "up" else foot_of(catalogue, id)
	return not other.is_empty() and not piece().is_empty()

static func placed(layout: MapLayout, foot: String, top: String, named: String) -> Transform3D:
	var way: Dictionary = TypedRead.dict(NatureKit.entry_of(named), "way")
	var frame: StringName = layout.frame_of(foot)
	var seat: Vector3 = RectIndex.room_transform(layout, top, frame).origin - RectIndex.room_transform(layout, foot, frame).origin
	var drop: float = layout.ground.stand_height(top) - layout.ground.stand_height(foot)
	var size: Vector2 = layout.rect_of(top).size * Grid.SIZE
	return Transform3D(Basis.from_scale(Vector3(size.x / TypedRead.num(way, "across", 1.0), drop / TypedRead.num(way, "top", 1.0),
		size.y / TypedRead.num(way, "run", 1.0))), Vector3(seat.x, 0.0, seat.z))

static func build(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	var top: String = top_over(catalogue, view.id)
	var named: String = piece() if not top.is_empty() else ""
	if named.is_empty():
		return false
	var node := MeshInstance3D.new()
	node.name = NODE
	node.mesh = NatureMeshes.mesh(named)
	node.material_override = LandRock.skin_of(LandRock.under(view))
	node.transform = Transform3D(RectIndex.size_basis(catalogue.layout, view.id).inverse(), Vector3.ZERO) * placed(catalogue.layout, view.id, top, named)
	DrawReach.cast(node)
	view.add_child(node)
	return true

static func course(catalogue: MapCatalogue, id: String, direction: String) -> PackedVector3Array:
	var up: bool = direction == "up"
	var foot: String = id if up else foot_of(catalogue, id)
	var top: String = top_over(catalogue, id) if up else id
	var named: String = piece() if not foot.is_empty() and not top.is_empty() else ""
	var points := PackedVector3Array()
	if named.is_empty():
		return points
	var layout: MapLayout = catalogue.layout
	var into: Transform3D = placed(layout, foot, top, named)
	var dims: Vector2 = layout.dims_of(id)
	var seat: Vector3 = Vector3.ZERO if up else Vector3(into.origin.x, layout.ground.stand_height(top) - layout.ground.stand_height(foot), into.origin.z)
	for spot: Array in TypedRead.arr(TypedRead.dict(NatureKit.entry_of(named), "way"), "course"):
		points.append((into * Vector3(float(spot[0]), float(spot[1]), float(spot[2])) - seat) / Vector3(dims.x, 1.0, dims.y))
	if not up:
		points.reverse()
	return points

static func resolve(catalogue: MapCatalogue, overlay: MapOverlay, id: String, vertical_exits: Array[String]) -> Dictionary:
	var places: Dictionary = RoomAnchors.resolve(catalogue, overlay, id, vertical_exits)
	for direction: String in vertical_exits:
		var key: String = "exit:" + direction
		var route: PackedVector3Array = course(catalogue, id, direction) if places.has(key) else PackedVector3Array()
		if route.size() < 2:
			continue
		var end: Vector3 = route[route.size() - 1]
		places[key] = (places[key] as Dictionary).merged({"at": [end.x, -end.z, end.y], "ground_route": route, WayShape.MOUTH_AT: [0.0, 0.0],
			WayShape.ARRIVE_AT: [0.0, 0.0], WayShape.FLOOR_RISE: 0.0}, true)
	return places
