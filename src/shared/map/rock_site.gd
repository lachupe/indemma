class_name RockSite
extends RefCounted

## Where a rock one stands on stands: which room is on top of which, how the piece is sized and turned over the foot room, the floor it
## takes there and the course of the ways over it. The game and the bake's room dressing both ask here, through RoomAnchors.resolve().
## src/runtime/rooms/rock_top.gd draws it.

## The word rules: `rock_top` is the pattern of an upper room's name.
const TABLE: String = "res://data/props/way_grounds.json"
## The least a top room stands over its foot room, in units.
const LEAST_DROP: float = 1.0
## The `way` kind and material of a rock piece's row in imported_pieces.json.
const PIECE: String = "rock_tor"
const MATERIAL: String = "rock"

## The room under `id` when `id` is the top of a rock: named so, under the open sky, smaller than that room, over it and at least
## LEAST_DROP higher; "" for any other room.
static func foot_of(catalogue: MapCatalogue, id: String) -> String:
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id):
		return ""
	var pattern: String = TypedRead.text(TypedRead.dict_of(JsonFile.fixed(TABLE)), "rock_top")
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

## The room on the rock that stands in room `id`, "" where none does.
static func top_over(catalogue: MapCatalogue, id: String) -> String:
	if catalogue == null or not catalogue.room_table.has(id):
		return ""
	for target: Variant in catalogue.known_outgoing(id, "up"):
		if foot_of(catalogue, str(target)) == id:
			return str(target)
	return ""

## The `way` block of a piece's row.
static func way_of(named: String) -> Dictionary:
	return TypedRead.dict(ImportedPieces.row(named), "way")

## The registered rock piece whose model is installed, "" for none: then nothing of a rock is drawn or kept clear.
static func piece() -> String:
	var ways: Dictionary = ImportedPieces.column("way")
	var names: Array = ways.keys()
	names.sort()
	for named: String in names:
		var way: Dictionary = way_of(named)
		if TypedRead.text(way, "kind") == PIECE and MATERIAL in TypedRead.arr(way, "materials") \
				and ResourceLoader.exists(TypedRead.text(ImportedPieces.row(named), "path")):
			return named
	return ""

## Whether room `id` is the top of a rock that is drawn.
static func stands_on_one(catalogue: MapCatalogue, id: String) -> bool:
	return not foot_of(catalogue, id).is_empty() and not piece().is_empty()

## Whether the rock takes the place of the way `direction` of room `id`.
static func draws_way(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	var other: String = top_over(catalogue, id) if direction == "up" else foot_of(catalogue, id)
	return not other.is_empty() and not piece().is_empty()

## The quarter turns (west to north) that bring the piece's descent (its row's `descent`) to a side the top room's heights.json
## `fact_words` leave open; 0, the model's own side, where the room has no such fact or that side is already open.
static func turns(layout: MapLayout, top: String, named: String) -> int:
	var own: int = HeightStory.VIEW_LETTERS.find(TypedRead.text(way_of(named), "descent"))
	if own < 0 or layout.story == null:
		return 0
	var sheer: Dictionary = TypedRead.dict(layout.story.baked(top), "fact_words")
	if not sheer.has(HeightStory.VIEW_LETTERS[own]):
		return 0
	for side: int in HeightStory.VIEW_LETTERS.size():
		if not sheer.has(HeightStory.VIEW_LETTERS[side]):
			return posmod(side - own, HeightStory.VIEW_LETTERS.size())
	return 0

## The piece's place from the foot room's middle, in units: over the top room's middle, as large as that room, its top at that room's
## floor, turned by turns().
static func placed(layout: MapLayout, foot: String, top: String, named: String) -> Transform3D:
	var way: Dictionary = way_of(named)
	var frame: StringName = layout.frame_of(foot)
	var seat: Vector3 = RectIndex.room_transform(layout, top, frame).origin - RectIndex.room_transform(layout, foot, frame).origin
	var drop: float = layout.ground.stand_height(top) - layout.ground.stand_height(foot)
	var size: Vector2 = layout.rect_of(top).size * Grid.SIZE
	var turned := Basis(Vector3.UP, -PI * 0.5 * turns(layout, top, named))
	return Transform3D(Basis.from_scale(Vector3(size.x / TypedRead.num(way, "across", 1.0), drop / TypedRead.num(way, "top", 1.0),
		size.y / TypedRead.num(way, "run", 1.0))) * turned, Vector3(seat.x, 0.0, seat.z))

## The floor of room `id` the rock in it takes (the row's `ground`), in the room's own units (x, z); empty where no rock stands.
static func ground_kept(catalogue: MapCatalogue, id: String) -> Array[Rect2]:
	var top: String = top_over(catalogue, id)
	var named: String = piece() if not top.is_empty() else ""
	var kept: Array[Rect2] = []
	if named.is_empty():
		return kept
	var into: Transform3D = placed(catalogue.layout, id, top, named)
	var own: Rect2 = WayShape.rect(TypedRead.arr(way_of(named), "ground"))
	var dims: Vector2 = catalogue.layout.dims_of(id)
	var box := Rect2()
	for k: int in range(4):
		var corner: Vector2 = own.position + own.size * Vector2(k % 2, floorf(k * 0.5))
		var at: Vector3 = into * Vector3(corner.x, 0.0, corner.y)
		var spot := Vector2(at.x, at.z) / dims
		box = Rect2(spot, Vector2.ZERO) if k == 0 else box.expand(spot)
	kept.append(box)
	return kept

## The walk over the rock for the way `direction` of room `id`, from this room's side, in the room's own units; empty where no rock
## takes that way.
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
	for spot: Array in TypedRead.arr(way_of(named), "course"):
		points.append((into * Vector3(float(spot[0]), float(spot[1]), float(spot[2])) - seat) / Vector3(dims.x, 1.0, dims.y))
	if not up:
		points.reverse()
	return points

## `places` with each up or down way a rock takes laid along the rock's descent.
static func climbed(catalogue: MapCatalogue, id: String, vertical_exits: Array[String], places: Dictionary) -> Dictionary:
	for direction: String in vertical_exits:
		var key: String = "exit:" + direction
		var route: PackedVector3Array = course(catalogue, id, direction) if places.has(key) else PackedVector3Array()
		if route.size() < 2:
			continue
		var end: Vector3 = route[route.size() - 1]
		places[key] = (places[key] as Dictionary).merged({"at": [end.x, -end.z, end.y], "ground_route": route, WayShape.MOUTH_AT: [0.0, 0.0],
			WayShape.ARRIVE_AT: [0.0, 0.0], WayShape.FLOOR_RISE: 0.0}, true)
	return places
