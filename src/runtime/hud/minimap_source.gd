class_name MinimapSource
extends RefCounted


## The map the world is built from (the seed). Private to the source: read the grid through the functions below.
var _seed: MapCatalogue
## The map's overlay, for the ground colours and roads the minimap draws; null draws the terrain's own colours.
var overlay: MapOverlay
var _marks_ready: bool = false
var _marks_of: Dictionary[int, Array] = {}
var _places: Array[Dictionary] = []
## What lies near a point, so that a step asks only for its own window of the map and not for every name and mark of the world:
## level -> square of NEAR cells -> places in the list, in the list's order (the first written keeps its spot). Made at the first ask.
const NEAR: int = 32
var _marks_near: Dictionary[int, Dictionary] = {}
var _places_near: Dictionary[int, Dictionary] = {}
var _places_filed: bool = false

func _init(seed_map: MapCatalogue, visual_data: MapOverlay = null, candidates: Array[Dictionary] = []) -> void:
	_seed = seed_map
	overlay = visual_data
	if _seed != null and _seed.layout != null:
		_places = PlaceLabels.regions_first(candidates)

## Whether there is a map to draw at all.
func ready() -> bool:
	return _seed != null

func room_ids() -> Array:
	return _seed.room_table.ids() if _seed != null else []

func preparation_source() -> MinimapSource:
	var copy: MapCatalogue = _seed.sibling()
	copy.bake_folder = _seed.bake_folder
	BakedRooms.hold(copy, BakedRooms.of(_seed))
	DiscoveryPolicy.of(_seed).copy_map_knowledge(_seed, copy)
	var visual: MapOverlay = null
	if overlay != null:
		if overlay.look_rule.is_valid():
			visual = overlay.snapshot()
		else:
			visual = MapOverlay.new()
			visual.looks = overlay.looks
	return copy_for_grid(copy, visual)

func copy_for_grid(map: MapCatalogue, visual: MapOverlay) -> MinimapSource:
	return MinimapSource.new(map, visual)

func has(id: String) -> bool:
	return _seed != null and not id.is_empty() and _seed.room_table.has(id)

func cell(id: String) -> Vector3i:
	return _seed.room_table.coordinate(id)

func rooms_at(at: Vector3i) -> Array:
	return _seed.room_table.rooms_at(at) if _seed != null else []

func extents(room_shown: Callable = Callable()) -> Dictionary[int, Rect2i]:
	var result: Dictionary[int, Rect2i] = {}
	if _seed == null:
		return result
	for number: int in _seed.room_table.size():
		var at: Vector3i = _seed.room_table.coordinate_at(number)
		if result.has(at.z) and result[at.z].has_point(Vector2i(at.x, at.y)):
			continue
		if not room_shown.is_valid() or bool(room_shown.call(_seed.room_table.id_at(number))):
			include_cell(result, at)
	return result

static func include_cell(bounds: Dictionary[int, Rect2i], at: Vector3i) -> void:
	var here := Rect2i(at.x, at.y, 1, 1)
	bounds[at.z] = bounds[at.z].merge(here) if bounds.has(at.z) else here

## Whether Discovery mode lets room `id` be drawn: entered, or any room with `everything`.
func shown(id: String, everything: bool = false) -> bool:
	if not has(id):
		return false
	return true if everything else _seed.mapped(id)

## Whether the exit of room `id` across `side` is a secret the player has not found (drawn as a wall).
func way_unknown(id: String, side: String) -> bool:
	return _seed == null or DiscoveryPolicy.of(_seed).way_unknown(_seed, id, side)

## Whether a local space's name may be written: its way in drawn (every space with `everything`).
func space_shown(space: StringName, everything: bool = false) -> bool:
	return everything or DiscoveryPolicy.of(_seed).space_drawn(_seed, space)

func exit_shown(id: String, side: String) -> bool:
	return has(id) and KnownWays.shown(_seed, id, side, DiscoveryPolicy.of(_seed))

func shown_outgoing(id: String, side: String) -> Array[String]:
	return _seed.room_table.outgoing(id, side)

func shown_exit(id: String, side: String) -> Dictionary:
	return _seed.room_table.exit_of(id, side)

func step_target(id: String, side: String) -> String:
	if not has(id):
		return ""
	return KnownExits.target(_seed, id, side)

## Whether the exit of `id` across `side` to `target` is drawn one way (ExitSigns.says_one_way()).
func one_way(id: String, side: String, target: String) -> bool:
	return ExitSigns.says_one_way(_seed, id, side, target)

## A field of room `id` ("terrain", "area", ...), or `fallback`.
func field(id: String, key: String, fallback: String = "") -> String:
	if not has(id):
		return fallback
	return _seed.field(id, key, fallback)

func flags(id: String, kind: String) -> Array:
	return _seed.room_table.values(id, kind) if has(id) else []

func name_of(id: String) -> String:
	return _seed.room_table.name_of(id) if has(id) else ""

## The colour of the room's ground: the overlay's where it gives one, else `fallback`.
func ground_colour(id: String, fallback: String) -> Color:
	var patch: Dictionary = overlay.resolve(_seed, id) if overlay != null else {}
	return Color(str(patch.get("ground_color", fallback)))

## Whether a road leaves room `id` across `side`.
func road(id: String, side: String) -> bool:
	return overlay != null and not KnownExits.road(_seed, id, side).is_empty()

func room_of_server(mapid: int) -> String:
	if _seed == null:
		return ""
	var room: String = _seed.room_table.by_server(str(mapid))
	return room if has(room) else ""

func places() -> Array[Dictionary]:
	return _places

## The ways into instances, caves and towns (PlaceLabels.entrances()); none before the map is laid out.
func entrances() -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if _seed == null or _seed.layout == null:
		return none
	return PlaceLabels.entrances(_seed)

class ShownWays:
	var shown_sides: int = 0
	var unknown_sides: int = 0
	var one_way: Array[bool] = [false, false, false, false]
	var links: Array[Dictionary] = []
	var up: bool = false
	var down: bool = false

func room_ways(id: String) -> ShownWays:
	var ways := ShownWays.new()
	if not has(id):
		return ways
	var here: Vector3i = cell(id)
	for index: int in BakedRooms.SIDES.size():
		var side: String = BakedRooms.SIDES[index]
		var visible: bool = exit_shown(id, side)
		if not visible and way_unknown(id, side):
			ways.unknown_sides |= 1 << index
			continue
		var target: String = step_target(id, side)
		ways.one_way[index] = not target.is_empty() and one_way(id, side, target)
		if visible:
			ways.shown_sides |= 1 << index
			_append_link(ways, id, here, side, BakedRooms.OFFSETS[index], target, index)
	ways.up = exit_shown(id, "up")
	ways.down = exit_shown(id, "down")
	if ways.up:
		_append_link(ways, id, here, "up", Vector3i(0, 0, 1), step_target(id, "up"))
	if ways.down:
		_append_link(ways, id, here, "down", Vector3i(0, 0, -1), step_target(id, "down"))
	return ways

func _append_link(ways: ShownWays, id: String, here: Vector3i, side: String, offset: Vector3i, target: String, horizontal: int = -1) -> void:
	if not has(target):
		return
	var there: Vector3i = cell(target)
	if there == here + offset:
		return
	var back: String = BakedRooms.opposite(side)
	ways.links.append({"side": side, "to": target, "back": back,
		"two_way": exit_shown(target, back) and id in shown_outgoing(target, back),
		"one_way": ways.one_way[horizontal] if horizontal >= 0 else one_way(id, side, target), "level": there.z != here.z})

func links(id: String) -> Array[Dictionary]:
	return room_ways(id).links

func prepare_marks() -> void:
	if _marks_ready or _seed == null:
		return
	var corner := Vector2(0.5, 0.5)
	for mark: Dictionary in _seed.markers:
		var at: Vector3 = mark.get("at", Vector3.ZERO)
		var level: int = roundi(at.z)
		var to: Vector3 = mark.get("to", at)
		if not _marks_of.has(level):
			_marks_of[level] = [] as Array[Dictionary]
		_marks_of[level].append({"type": str(mark.get("type", "")), "class": str(mark.get("class", "")), "text": str(mark.get("text", "")),
			"angle": float(mark.get("angle", 0.0)), "at": Vector2(at.x, at.y) - corner, "to": Vector2(to.x, to.y) - corner})
	_marks_ready = true

func marks(level: int) -> Array[Dictionary]:
	prepare_marks()
	var result: Array[Dictionary] = []
	if _marks_of.has(level):
		result.assign(_marks_of[level])
	return result

## The seed room (the world's, the room menu's, the routes') a minimap room stands for; "" for one only the player's
## map has. The identity until slice 1 brings the imported map.
func seed_room(view_id: String) -> String:
	return view_id if has(view_id) else ""

## The minimap's room for a seed room; "" where the minimap has none. The identity until slice 1.
func view_room(seed_id: String) -> String:
	return seed_id if has(seed_id) else ""

## The marks of `level` that touch `area` (cells), in marks()' order; some just outside it may come along.
func marks_near(level: int, area: Rect2) -> Array[Dictionary]:
	var all: Array[Dictionary] = marks(level)
	if not _marks_near.has(level):
		var squares: Dictionary = {}
		for index: int in all.size():
			file_near(squares, index, Rect2(all[index]["at"], Vector2.ZERO).expand(all[index]["to"]))
		_marks_near[level] = squares
	return listed_near(all, _marks_near[level], area)

## The places of `level` whose middle lies in `area` (cells), in places()' order; some just outside it may come along.
func places_near(level: int, area: Rect2) -> Array[Dictionary]:
	var all: Array[Dictionary] = places()
	if not _places_filed:
		_places_filed = true
		for index: int in all.size():
			var on: int = TypedRead.int_of(all[index], "level")
			if not _places_near.has(on):
				_places_near[on] = {}
			file_near(_places_near[on], index, Rect2(all[index]["cell"], Vector2.ZERO))
	return listed_near(all, _places_near.get(level, {}), area)

static func squares_of(area: Rect2) -> Rect2i:
	var low := Vector2i((area.position / NEAR).floor())
	return Rect2i(low, Vector2i((area.end / NEAR).floor()) - low + Vector2i.ONE)

static func file_near(squares: Dictionary, index: int, area: Rect2) -> void:
	var over: Rect2i = squares_of(area)
	for y: int in range(over.position.y, over.end.y):
		for x: int in range(over.position.x, over.end.x):
			var square := Vector2i(x, y)
			if not squares.has(square):
				squares[square] = PackedInt32Array()
			var held: PackedInt32Array = squares[square]
			held.append(index)
			squares[square] = held

static func listed_near(all: Array[Dictionary], squares: Dictionary, area: Rect2) -> Array[Dictionary]:
	var found: Dictionary[int, bool] = {}
	var over: Rect2i = squares_of(area)
	for y: int in range(over.position.y, over.end.y):
		for x: int in range(over.position.x, over.end.x):
			for index: int in squares.get(Vector2i(x, y), PackedInt32Array()):
				found[index] = true
	var order: Array[int] = found.keys()
	order.sort()
	var near: Array[Dictionary] = []
	for index: int in order:
		near.append(all[index])
	return near
