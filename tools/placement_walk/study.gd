extends RefCounted

const FORMAT: int = 2
const WALKED: Array[String] = ["level", "step", "proposed", "paper"]

class Room:
	var name: String
	var stand: Vector3
	var floors: Array[Rect2] = []
	var level: float
	var edges: Array[PackedVector3Array] = []

class Route:
	var ends: PackedStringArray = []
	var kind: String
	var title: String
	var source: String
	var broken: String
	var holds: PackedStringArray = []
	var strips: Array[PackedVector3Array] = []
	var halves: Array[PackedFloat32Array] = []

class Link:
	var from: String
	var way: String
	var to: String
	var kind: String
	var route: int
	var note: String
	var legs: Array[PackedVector3Array] = []

	func walkable() -> bool:
		return kind in WALKED and not legs.is_empty()

class Closure:
	var room: String
	var other: String
	var edges: Array[PackedVector3Array] = []
	var lid: Array[Rect2] = []

var error: String = ""
var placement: String
var sha: String
var paths: Array[Dictionary] = []
var counts: Dictionary
var rooms: Dictionary[String, Room] = {}
var routes: Array[Route] = []
var closures: Array[Closure] = []
var extent := AABB()
var _links: Dictionary[String, Array] = {}
var _origin := Vector2.ZERO

func read(path: String) -> void:
	var raw: Variant = JsonFile.read_quiet(path)
	if raw is Dictionary:
		take(TypedRead.dict_of(raw))
	else:
		error = "no stage in %s" % path.get_file()

func take(data: Dictionary) -> void:
	if TypedRead.int_of(data, "format") != FORMAT:
		error = "the stage has format %d, this tool reads %d: prepare it again" % [TypedRead.int_of(data, "format"), FORMAT]
		return
	var given: Dictionary = TypedRead.dict(data, "placement")
	placement = TypedRead.text(given, "name")
	sha = TypedRead.text(given, "sha256")
	counts = TypedRead.dict(data, "counts")
	for entry: Variant in TypedRead.arr(data, "paths"):
		paths.append(TypedRead.dict_of(entry))
	var origin: Array = TypedRead.arr(data, "origin")
	_origin = Vector2(TypedRead.num_of(origin[0]), TypedRead.num_of(origin[1]))
	var given_rooms: Dictionary = TypedRead.dict(data, "rooms")
	for id: String in given_rooms:
		rooms[id] = _room_of(TypedRead.dict(given_rooms, id))
	for entry: Variant in TypedRead.arr(data, "routes"):
		routes.append(_route_of(TypedRead.dict_of(entry)))
	for entry: Variant in TypedRead.arr(data, "links"):
		_take_link(TypedRead.arr_of(entry))
	for entry: Variant in TypedRead.arr(data, "shut"):
		closures.append(_closure_of(TypedRead.dict_of(entry)))
	if rooms.is_empty() or rooms.size() != TypedRead.int_of(given, "rooms"):
		error = "the stage holds %d rooms and names %d" % [rooms.size(), TypedRead.int_of(given, "rooms")]

func spot(values: Array) -> Vector3:
	return Vector3(TypedRead.num_of(values[0]) - _origin.x, TypedRead.num_of(values[2]), _origin.y - TypedRead.num_of(values[1]))

func _line(values: Array) -> PackedVector3Array:
	var out: PackedVector3Array = []
	for point: Variant in values:
		out.append(spot(TypedRead.arr_of(point)))
	return out

func _rect(values: Array) -> Rect2:
	var low := Vector2(TypedRead.num_of(values[0]) - _origin.x, _origin.y - TypedRead.num_of(values[3]))
	return Rect2(low, Vector2(TypedRead.num_of(values[1]) - TypedRead.num_of(values[0]), TypedRead.num_of(values[3]) - TypedRead.num_of(values[2])))

func _edge(values: Array, level: float) -> PackedVector3Array:
	var at: float = TypedRead.num_of(values[1])
	var low: float = TypedRead.num_of(values[2])
	var high: float = TypedRead.num_of(values[3])
	if TypedRead.int_val(values[0]) == 0:
		return [spot([at, low, level]), spot([at, high, level])]
	return [spot([low, at, level]), spot([high, at, level])]

func _room_of(data: Dictionary) -> Room:
	var room := Room.new()
	room.name = TypedRead.text(data, "name")
	room.level = TypedRead.num(data, "z")
	room.stand = spot(TypedRead.arr(data, "stand"))
	for part: Variant in TypedRead.arr(data, "floor"):
		var rect: Rect2 = _rect(TypedRead.arr_of(part))
		room.floors.append(rect)
		var box := AABB(Vector3(rect.position.x, room.level, rect.position.y), Vector3(rect.size.x, 0.0, rect.size.y))
		extent = extent.merge(box) if extent.has_surface() else box
	for edge: Variant in TypedRead.arr(data, "edges"):
		room.edges.append(_edge(TypedRead.arr_of(edge), room.level))
	return room

func _route_of(data: Dictionary) -> Route:
	var route := Route.new()
	route.ends = TypedRead.strings(data, "ends")
	route.kind = TypedRead.text(data, "kind")
	route.title = TypedRead.text(data, "title")
	route.source = TypedRead.text(data, "source")
	route.broken = TypedRead.text(data, "broken")
	route.holds = TypedRead.strings(data, "holds")
	for strip: Variant in TypedRead.arr(data, "strips"):
		var points: Array = TypedRead.arr_of(strip)
		var halves: PackedFloat32Array = []
		for point: Variant in points:
			halves.append(TypedRead.num_of(TypedRead.arr_of(point)[3]))
		route.strips.append(_line(points))
		route.halves.append(halves)
	return route

func _take_link(values: Array) -> void:
	var link := Link.new()
	link.from = TypedRead.text_of(values[0])
	link.way = TypedRead.text_of(values[1])
	link.to = TypedRead.text_of(values[2])
	link.kind = TypedRead.text_of(values[3])
	link.route = TypedRead.int_val(values[4])
	link.note = TypedRead.text_of(values[5])
	for leg: Variant in TypedRead.arr_of(values[6]):
		link.legs.append(_line(TypedRead.arr_of(leg)))
	if not _links.has(link.from):
		_links[link.from] = []
	_links[link.from].append(link)

func _closure_of(data: Dictionary) -> Closure:
	var closure := Closure.new()
	closure.room = TypedRead.text(data, "room")
	closure.other = TypedRead.text(data, "other")
	for edge: Variant in TypedRead.arr(data, "edges"):
		closure.edges.append(_edge(TypedRead.arr_of(edge), rooms[closure.room].level))
	for part: Variant in TypedRead.arr(data, "lid"):
		closure.lid.append(_rect(TypedRead.arr_of(part)))
	return closure

func has(id: String) -> bool:
	return rooms.has(id)

func links_of(id: String) -> Array[Link]:
	var out: Array[Link] = []
	out.assign(_links.get(id, []))
	return out

func drawn_between(from: String, to: String) -> Array[Link]:
	return links_of(from).filter(func(link: Link) -> bool: return link.to == to and (link.walkable() or link.route >= 0))

func link_of(from: String, to: String, walked: String) -> Link:
	var first: Link = null
	for link: Link in links_of(from):
		if link.to != to:
			continue
		if link.way == walked:
			return link
		if first == null or link.walkable() and not first.walkable():
			first = link
	return first if walked.is_empty() else null

func mismatch(map: MapCatalogue) -> String:
	for id: String in rooms:
		if not map.room_table.has(id):
			return "room %s is not on the client's map" % id
		var drawn: Dictionary[String, bool] = {}
		for link: Link in links_of(id):
			drawn["%s %s" % [link.way, link.to]] = true
		var known: Dictionary[String, bool] = {}
		for direction: String in map.room_table.exits(id):
			for to: String in map.room_table.leads(id, direction):
				known["%s %s" % [direction, to]] = true
		for way: String in known:
			if not drawn.has(way):
				return "the client's map has a way %s from room %s that the stage lacks" % [way, id]
		for way: String in drawn:
			if not known.has(way):
				return "the stage has a way %s from room %s that the client's map lacks" % [way, id]
	return ""

func floor_gap(link: Link, at: Vector3) -> float:
	var least: float = INF
	for id: String in [link.from, link.to]:
		if not rooms.has(id) or absf(rooms[id].level - at.y) >= least:
			continue
		for rect: Rect2 in rooms[id].floors:
			if rect.grow(0.3).has_point(Vector2(at.x, at.z)):
				least = absf(rooms[id].level - at.y)
				break
	if link.route >= 0:
		for strip: PackedVector3Array in routes[link.route].strips:
			for k: int in range(strip.size() - 1):
				least = minf(least, _strip_gap(strip[k], strip[k + 1], at))
	return least

static func _strip_gap(from: Vector3, to: Vector3, at: Vector3) -> float:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	var here := Vector2(at.x, at.z)
	var near: Vector2 = Geometry2D.get_closest_point_to_segment(here, a, b)
	if near.distance_to(here) > 0.3:
		return INF
	var run: float = a.distance_to(b)
	return absf(lerpf(from.y, to.y, a.distance_to(near) / run if run > 0.001 else 0.0) - at.y)
