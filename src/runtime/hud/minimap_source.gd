class_name MinimapSource
extends RefCounted

# The one owner of the minimap's grid (fact `minimap.cell`, docs/contracts/facts.json; FEAT.494 slice 2): where each room
# stands on the minimap, which rooms share a cell, a room's exits as the minimap draws them, its terrain, roads, flags
# and words, which rooms the player has entered (Discovery mode), the places' names and the ways in, and where a
# member of the group stands. The minimap, its place names, its group marks, its Find and its room menu read the
# grid here and nowhere else: a test forbids `catalogue.coordinate(` and `catalogue.cells` in any other minimap*.gd.
#
# Its rooms are the minimap's own ids ("view ids"). Today the only source is the seed catalogue, the map the world is
# built from, and a view id is the seed room's key (the identity pairing). Slice 1 of FEAT.494 brings the player's own
# MMapper map (ImportedMap) and its pairing to the seed (map_pairing.gd): the grid, the cells and the exits drawn then
# come from the imported map, and seed_room() / view_room() turn a view id into the seed room the world, the room
# menu and the routes know, and back. Everything that answers "where on the minimap" stays behind this one class, so
# that change is made here alone. Nothing here decides geometry: the 3D world never reads a MinimapSource.

## The map the world is built from (the seed). Private to the source: read the grid through the functions below.
var _seed: MapCatalogue
## The map's overlay, for the ground colours and roads the minimap draws; null draws the terrain's own colours.
var overlay: MapOverlay
## marks() by level, worked out when first asked for.
var _marks_of: Dictionary[int, Array] = {}

func _init(seed_map: MapCatalogue, visual_data: MapOverlay = null) -> void:
	_seed = seed_map
	overlay = visual_data

## Whether there is a map to draw at all.
func ready() -> bool:
	return _seed != null

## Whether the minimap has room `id`.
func has(id: String) -> bool:
	return _seed != null and not id.is_empty() and _seed.rooms.has(id)

## Where room `id` stands on the minimap: MMapper's cell, x east, y north, z the level.
func cell(id: String) -> Vector3i:
	return _seed.coordinate(id)

## The rooms standing in `at`, in the map's order; none for an empty cell.
func rooms_at(at: Vector3i) -> Array:
	return _seed.cells.get(at, [])

## Per level, the rectangle of cells its rooms stand in: only the rooms `room_shown` lets through, every room when it
## is not valid.
func extents(room_shown: Callable = Callable()) -> Dictionary[int, Rect2i]:
	var result: Dictionary[int, Rect2i] = {}
	if _seed == null:
		return result
	for at: Vector3i in _seed.cells:
		if room_shown.is_valid() and not (_seed.cells[at] as Array).any(func(id: String) -> bool: return bool(room_shown.call(id))):
			continue
		var here := Rect2i(at.x, at.y, 1, 1)
		result[at.z] = result[at.z].merge(here) if result.has(at.z) else here
	return result

## Whether Discovery mode lets room `id` be drawn: entered, or any room with `everything`.
func shown(id: String, everything: bool = false) -> bool:
	if not has(id):
		return false
	return true if everything else _seed.mapped(id)

## Whether the exit of room `id` across `side` is a secret the player has not found (drawn as a wall).
func secret_unknown(id: String, side: String) -> bool:
	if not has(id):
		return false
	return _seed.discovery.secret_unknown(_seed, id, side)

## Whether a local space's name may be written: its way in drawn (every space with `everything`).
func space_shown(space: StringName, everything: bool = false) -> bool:
	return everything or _seed.discovery.space_drawn(_seed, space)

func exit_shown(id: String, side: String) -> bool:
	return has(id) and BakedRooms.shown(_seed, id, side)

## The exits of room `id` as the minimap draws them, by direction.
func exits_of(id: String) -> Dictionary:
	if not has(id):
		return {}
	return _seed.exits_of(id)

## The room a step from `id` through `side` takes, "" for none (MapPresentation.step_target()).
func step_target(id: String, side: String) -> String:
	if not has(id):
		return ""
	return MapPresentation.step_target(_seed, id, side)

## Whether the exit of `id` across `side` to `target` is drawn one way (MapPresentation.says_one_way()).
func one_way(id: String, side: String, target: String) -> bool:
	return MapPresentation.says_one_way(_seed, id, side, target)

## A field of room `id` ("terrain", "area", ...), or `fallback`.
func field(id: String, key: String, fallback: String = "") -> String:
	if not has(id):
		return fallback
	return _seed.field(id, key, fallback)

## The room's flags of one kind ("mobflag", "loadflag"), as written in the map.
func flags(id: String, kind: String) -> Array:
	return (_seed.rooms[id]["fields"] as Dictionary).get(kind, []) if has(id) else []

## The room's name.
func name_of(id: String) -> String:
	return str((_seed.rooms[id] as Dictionary).get("name", "")) if has(id) else ""

## The colour of the room's ground: the overlay's where it gives one, else `fallback`.
func ground_colour(id: String, fallback: String) -> Color:
	var patch: Dictionary = overlay.resolve(_seed, id) if overlay != null else {}
	return Color(str(patch.get("ground_color", fallback)))

## Whether a road leaves room `id` across `side`.
func road(id: String, side: String) -> bool:
	return overlay != null and not MapPresentation.road(_seed, overlay, id, side).is_empty()

## The minimap's room for MUME's room id `mapid` (the group's members, the body), "" for one the map does not have.
func room_of_server(mapid: int) -> String:
	if _seed == null:
		return ""
	var room: String = str(_seed.server_ids.get(str(mapid), ""))
	return room if has(room) else ""

## The places' names to choose from (PlaceLabels.candidates()), regions first; none before the map is laid out.
func places(registry: LandmarkRegistry) -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if _seed == null or _seed.layout == null:
		return none
	return PlaceLabels.regions_first(PlaceLabels.candidates(registry if registry != null else LandmarkRegistry.new(), _seed))

## The ways into instances, caves and towns (PlaceLabels.entrances()); none before the map is laid out.
func entrances() -> Array[Dictionary]:
	var none: Array[Dictionary] = []
	if _seed == null or _seed.layout == null:
		return none
	return PlaceLabels.entrances(_seed)

## Where a step through each way lands when it is a plain step: the cell beside, or the one above or below.
const STEPS: Dictionary[String, Vector3i] = {"west": Vector3i(-1, 0, 0), "north": Vector3i(0, 1, 0), "east": Vector3i(1, 0, 0),
	"south": Vector3i(0, -1, 0), "up": Vector3i(0, 0, 1), "down": Vector3i(0, 0, -1)}

## The exits of room `id` the minimap draws as a line rather than as an open side (FEAT.495 slice 3, as MMapper's
## Connections.cpp): every visible exit whose room is not the plain step's cell -- a long jump, a loop, a way to a side
## that is not the opposite one, a way to another level that is not straight up or down. Each {"side": the way out,
## "to": the room, "back": the way in on the far room's side (the opposite of "side"), "two_way": the far room has
## that way back here, "one_way": no way back at all (one_way()), "level": true when the far room is on another level}.
## An adjacent one-way is no line: the minimap marks it inside the room, as before. A secret not found is no exit.
func links(id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not has(id):
		return result
	var here: Vector3i = cell(id)
	var exits: Dictionary = exits_of(id)
	for side: String in STEPS:
		if not exit_shown(id, side):
			continue
		var target: String = step_target(id, side)
		if target.is_empty() or not has(target):
			continue
		var there: Vector3i = cell(target)
		if there == here + STEPS[side]:
			continue
		var back: String = MapPresentation.opposite(side)
		var returning: Dictionary = exits_of(target).get(back, {})
		result.append({"side": side, "to": target, "back": back,
			"two_way": exit_shown(target, back) and id in returning.get("outgoing", []),
			"one_way": one_way(id, side, target), "level": there.z != here.z})
	return result

## The mapper's marks on level `level` (MMapper's infomarks: texts, lines and arrows), in the minimap's cells -- a
## room's square centred on its whole numbers, x east, y north -- each {"type": "TEXT", "LINE" or "ARROW", "class",
## "text", "angle" (degrees, anticlockwise), "at": Vector2, "to": Vector2 (the line's or arrow's end; "at" for a text)}.
## Worked out once a level.
func marks(level: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _marks_of.has(level):
		result.assign(_marks_of[level])
		return result
	if _seed != null:
		# MMapper measures a mark from a room's south-west corner; the minimap's square is centred on the cell.
		var corner := Vector2(0.5, 0.5)
		for mark: Dictionary in _seed.markers:
			var at: Vector3 = mark.get("at", Vector3.ZERO)
			if roundi(at.z) != level:
				continue
			var to: Vector3 = mark.get("to", at)
			result.append({"type": str(mark.get("type", "")), "class": str(mark.get("class", "")), "text": str(mark.get("text", "")),
				"angle": float(mark.get("angle", 0.0)), "at": Vector2(at.x, at.y) - corner, "to": Vector2(to.x, to.y) - corner})
	_marks_of[level] = result
	return result

## The seed room (the world's, the room menu's, the routes') a minimap room stands for; "" for one only the player's
## map has. The identity until slice 1 brings the imported map.
func seed_room(view_id: String) -> String:
	return view_id if has(view_id) else ""

## The minimap's room for a seed room; "" where the minimap has none. The identity until slice 1.
func view_room(seed_id: String) -> String:
	return seed_id if has(seed_id) else ""
