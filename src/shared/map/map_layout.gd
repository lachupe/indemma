class_name MapLayout
extends RefCounted


const MapElevationScript = preload("res://bake/ground/map_elevation.gd")

const WORLD: StringName = &""

const DISPLAYS: Array[String] = ["portal", "miniature", "hidden", "group", "legendhome"]
const ICONS: Array[String] = ["tower", "gate", "cave", "house", "stair", "shaft", "door", "hut", "dark_tower", "path",
	"town", "village", "ship", "thicket", "chapel"]
const RULES: Array[String] = ["displaced"]
const VERTICAL: Array[String] = ["up", "down"]
const BEARINGS: Array[float] = [270.0, 0.0, 90.0, 180.0]
const HORIZONTAL: Array[String] = ["west", "north", "east", "south"]
const NOBODY: Array = []
const TOWN_TERRAIN: Array[String] = ["CITY", "INDOORS", "ROAD"]

var rooms: Dictionary[String, Dictionary]
var cells: Dictionary[Vector3i, Array]
var server_ids: Dictionary[String, String]
var _world_cells: Dictionary[Vector3i, Array]
var frames: LayoutFrames = LayoutFrames.new()
var claimed: SpaceClaims = SpaceClaims.new()
var places: RoomPlaces = RoomPlaces.new()
var lifted: RoomLifts = RoomLifts.new()
var land: LandState = LandState.new()
var rects: RoomRects = RoomRects.new()
const ROOM_SIZE_MAX: int = 6
const ROOM_SIZE_MIN: float = 0.25
var derived: Dictionary[StringName, Dictionary] = {}
var rules_census: Dictionary = {}
var rules_dropped: Array[Dictionary] = []
var rules_source: String = ""
var found_moves: Dictionary = {}
var story: HeightStory = null
var plan_ledges: bool = false
var found_placed: Dictionary = {}
var fit_answers: Dictionary[StringName, Dictionary] = {}
var superseded: Dictionary[StringName, StringName] = {}
var rejected: Array[StringName] = []
var falls: Dictionary[String, bool] = {}
var in_world: Array[StringName] = []
var apply_ms: Dictionary = {}
var seat_ms: float = 0.0
var seat_took_prepared: bool = false
var warnings: Array[String] = []
var version: int = 0
const BUILT_OR_DUG: Array[String] = ["CITY", "INDOORS", "TUNNEL", "CAVERN", "UNDERWATER"]
var ground: GroundHeight
var grounds: Dictionary = {}
var edge_ways: RefCounted = null
var surface_version: int = 0
var elevation_groups: Array[Dictionary] = []
var elevation_counts: Dictionary = {}
var elevation_version: int = 0

var settings: RuleSettings

var paths: Dictionary[String, PathRecord] = {}:
	set(value):
		paths = value
		_path_rooms.clear()
		LayoutLand.register_paths(self)
var paths_drawn: bool = true
var _path_rooms: Dictionary[String, Array] = {}

func path_of(room: String, direction: String) -> PathRecord:
	return paths.get(room + "|" + direction)

func paths_touching(room: String) -> Array:
	if _path_rooms.is_empty() and not paths.is_empty():
		for record: PathRecord in paths.values():
			for id: String in [record.from, record.to, record.pivot]:
				if id.is_empty():
					continue
				if not _path_rooms.has(id):
					_path_rooms[id] = []
				if not record in _path_rooms[id]:
					_path_rooms[id].append(record)
	return _path_rooms.get(room, [])


func _init(map: MapCatalogue) -> void:
	settings = map.rule_settings if map != null and map.rule_settings != null else RuleSettings.new()
	_catalogue_ref = weakref(map) if map != null else null
	rooms = map.rooms
	cells = map.cells
	server_ids = map.server_ids
	_world_cells = cells
	ground = GroundHeight.new(self)

func frame_of(id: String) -> StringName:
	if not BuildClock.on:
		return _frame_of_body(id)
	var clock_at: int = BuildClock.enter()
	var result: StringName = _frame_of_body(id)
	BuildClock.leave(&"layout.frame_of", clock_at)
	return result

func _frame_of_body(id: String) -> StringName:
	if frames.frame_of.is_empty():
		return WORLD
	if not rects.realised.is_empty() and rects.realised.has(id):
		return rects.realised[id]
	return frames.frame_of.get(id, WORLD)

func space_of(id: String) -> StringName:
	if frames.frame_of.is_empty():
		return WORLD
	return frames.frame_of.get(id, WORLD)

func group_of(id: String) -> StringName:
	return frames.group_of.get(id, WORLD) if not frames.group_of.is_empty() else WORLD

func is_group(id: StringName) -> bool:
	return frames.groups.has(id)

func group_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	ids.assign(frames.groups.keys())
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return str(a) < str(b))
	return ids

func editing_space_of(id: String) -> StringName:
	var group: StringName = group_of(id)
	return group if group != WORLD else space_of(id)

func realised(id: String) -> bool:
	return not rects.realised.is_empty() and rects.realised.has(id)

func local_position(id: String) -> Vector3:
	return Vector3(cell_of(id)) + Vector3(0.0, 0.0, ground.room_floor(id) / Grid.LEVEL_HEIGHT)

func cell_of(id: String) -> Vector3i:
	if not BuildClock.on:
		return _cell_of_body(id)
	var clock_at: int = BuildClock.enter()
	var result: Vector3i = _cell_of_body(id)
	BuildClock.leave(&"layout.cell_of", clock_at)
	return result

func _cell_of_body(id: String) -> Vector3i:
	if not places.local.is_empty() and places.local.has(id):
		return places.local[id]
	var p: Array = rooms[id]["map_position_enu"]
	return Vector3i(p[0], p[1], p[2])

func rooms_at(frame: StringName, cell: Vector3i) -> Array:
	if frame == WORLD:
		return _world_cells[cell] if _world_cells.has(cell) else NOBODY
	if not frames.cells.has(frame):
		return NOBODY
	var here: Dictionary = frames.cells[frame]
	return here[cell] if here.has(cell) else NOBODY


const BESIDE_GAP: float = 0.02
const BESIDE_OVERLAP: float = 0.25

func index_of(frame: StringName) -> Dictionary:
	if frame == WORLD:
		return _world_cells
	return frames.cells.get(frame, {})

const RECT_EPSILON: float = 0.001

func rect_of(id: String) -> Rect2:
	var size: Vector2 = dims_of(id)
	return Rect2(centre_of(id) - size * 0.5, size)

func rect_in(id: String, frame: StringName) -> Rect2:
	if not rects.realised.is_empty() and rects.realised.has(id) and frame != rects.realised[id]:
		return RectIndex.authored_rect(self, id)
	return rect_of(id)

func centre_of(id: String) -> Vector2:
	if rects.centres.has(id):
		return rects.centres[id]
	var cell: Vector3i = cell_of(id)
	return Vector2(cell.x, cell.y)

func dims_of(id: String) -> Vector2:
	return rects.sizes.get(id, Vector2.ONE)

func hand_built_floor(id: String) -> bool:
	var entry: Variant = places.hand.get(id)
	return entry is Dictionary and bool((entry as Dictionary).get("built_floor", false))

func scale_of(id: String) -> float:
	if rects.scales.has(id):
		return rects.scales[id]
	var size: Vector2 = dims_of(id)
	return minf(1.0, sqrt(size.x * size.y))

func storey_of(id: String) -> int:
	return cell_of(id).z

func cells_under(id: String) -> Array[Vector3i]:
	return RectIndex.rect_cells(rect_of(id), storey_of(id))

func taken_by(rect: Rect2, frame: StringName, storey: int, except: Array = [], lift: float = NAN) -> Array[String]:
	var found: Array[String] = []
	var index: Dictionary = index_of(frame)
	if index.is_empty():
		return found
	for cell: Vector3i in RectIndex.rect_cells(rect, storey):
		if not index.has(cell):
			continue
		for room: String in index[cell]:
			if not found.has(room) and not except.has(room) and RectIndex.rects_overlap(rect_in(room, frame), rect) \
					and (is_nan(lift) or RectIndex.same_band(ground.raise_of(room), lift)):
				found.append(room)
	return found

func is_free(rect: Rect2, frame: StringName, storey: int, except: Array = [], lift: float = NAN) -> bool:
	var index: Dictionary = index_of(frame)
	if index.is_empty():
		return true
	for cell: Vector3i in RectIndex.rect_cells(rect, storey):
		if not index.has(cell):
			continue
		for room: String in index[cell]:
			if not except.has(room) and RectIndex.rects_overlap(rect_in(room, frame), rect) and (is_nan(lift) or RectIndex.same_band(ground.raise_of(room), lift)):
				return false
	return true

func own_world_cells() -> Dictionary:
	if is_same(_world_cells, cells):
		_world_cells = cells.duplicate()
	return _world_cells

func frame_transform(frame: StringName) -> Transform3D:
	var record: Dictionary = frames.spaces.get(frame, {})
	return record.get("transform", Transform3D.IDENTITY)

func chain_of(frame: StringName) -> Transform3D:
	return frames.chain.get(frame, Transform3D.IDENTITY)

func beside(id: String, side: int) -> Array:
	if not BuildClock.on:
		return _beside_body(id, side)
	var clock_at: int = BuildClock.enter()
	var result: Array = _beside_body(id, side)
	BuildClock.leave(&"layout.beside", clock_at)
	return result

func _beside_body(id: String, side: int) -> Array:
	if frames.frame_of.is_empty() and places.local.is_empty() and rects.sizes.is_empty() and rects.centres.is_empty():
		var p: Array = rooms[id]["map_position_enu"]
		return cells.get(Vector3i(p[0], p[1], p[2]) + Grid.OFFSETS[side], [])
	var index: Dictionary = index_of(frame_of(id))
	var rect: Rect2 = rect_of(id)
	var found: Array = []
	var banded: bool = not lifted.lifts.is_empty()
	for cell: Vector3i in RectIndex.rect_cells(RectIndex.side_strip(rect, side), storey_of(id)):
		if not index.has(cell):
			continue
		for room: String in index[cell]:
			var other: Rect2 = rect_of(room)
			if room != id and not found.has(room) and RectIndex.stands_across(rect, other, side) and (not banded or ground.same_band(id, room)) \
					and (not banded or not RectIndex.rects_overlap(rect, other)):
				found.append(room)
	return found

func edge_cells(id: String, side: int) -> Array[Vector3i]:
	if not rects.sizes.has(id) and not rects.centres.has(id):
		return [cell_of(id) + Grid.OFFSETS[side]]
	return RectIndex.rect_cells(RectIndex.side_strip(rect_of(id), side), storey_of(id))

func around_cell(id: String, dx: int, dy: int) -> Vector3i:
	var own: Vector3i = cell_of(id)
	if not rects.sizes.has(id) and not rects.centres.has(id):
		return own + Vector3i(dx, dy, 0)
	var rect: Rect2 = rect_of(id)
	var middle: Vector3i = RectIndex.centre_cell(rect.get_center(), own.z)
	var x: int = floori(rect.position.x - 0.01 + 0.5) if dx < 0 else floori(rect.end.x + 0.01 + 0.5) if dx > 0 else middle.x
	var y: int = floori(rect.position.y - 0.01 + 0.5) if dy < 0 else floori(rect.end.y + 0.01 + 0.5) if dy > 0 else middle.y
	return Vector3i(x, y, own.z)

func corner_cell(id: String, dx: int, dy: int, across: Vector2i) -> Vector3i:
	var own: Vector3i = cell_of(id)
	if not rects.sizes.has(id) and not rects.centres.has(id):
		return own + Vector3i(across.x, across.y, 0)
	var rect: Rect2 = rect_of(id)
	var column: int = floori(rect.position.x + 0.01 + 0.5) if dx < 0 else floori(rect.end.x - 0.01 + 0.5)
	var row: int = floori(rect.position.y + 0.01 + 0.5) if dy < 0 else floori(rect.end.y - 0.01 + 0.5)
	return Vector3i(column + across.x, row + across.y, own.z)

func size_of(id: String) -> Vector2i:
	if not rects.sizes.has(id):
		return Vector2i.ONE
	var size: Vector2 = rects.sizes[id]
	return Vector2i(maxi(1, ceili(size.x - RECT_EPSILON)), maxi(1, ceili(size.y - RECT_EPSILON)))

func side_length(id: String, side: int) -> int:
	var size: Vector2i = size_of(id)
	return size.y if side % 2 == 0 else size.x

const NO_CROSSING := Vector2(NAN, NAN)

const CROSSING_SHIFT: float = 2.0
const CROSSING_ROOM: float = 5.8


func hand_position(id: String) -> Dictionary:
	var entry: Variant = places.hand.get(id)
	if not entry is Dictionary:
		return {}
	var result: Dictionary = {"at": Vector3i.ZERO, "exact": Vector3.ZERO, "frame": "", "was": null, "keep": bool(entry.get("keep", false))}
	var base: Vector3i = mmapper_cell(id) if rooms.has(id) else Vector3i.ZERO
	if entry.get("at") is Array and (entry["at"] as Array).size() >= 2:
		var at: Array = entry["at"]
		var exact := Vector3(float(at[0]), float(at[1]), float(at[2]) if at.size() > 2 else float(base.z))
		result["exact"] = exact
		result["at"] = RectIndex.centre_cell(Vector2(exact.x, exact.y), roundi(exact.z))
	elif not bool(result["keep"]):
		return {}
	if entry.get("was") is Array and (entry["was"] as Array).size() >= 2:
		var was: Array = entry["was"]
		result["was"] = Vector3i(roundi(float(was[0])), roundi(float(was[1])), roundi(float(was[2])) if was.size() > 2 else base.z)
	return result

func hand_local(id: String) -> Dictionary:
	var entry: Variant = places.hand.get(id)
	var local: Variant = (entry as Dictionary).get("local") if entry is Dictionary else null
	if not local is Dictionary or not (local as Dictionary).get("at") is Array or ((local as Dictionary)["at"] as Array).size() < 2:
		return {}
	var base: Vector3i = mmapper_cell(id) if rooms.has(id) else Vector3i.ZERO
	var at: Array = local["at"]
	var exact := Vector3(float(at[0]), float(at[1]), float(at[2]) if at.size() > 2 else float(base.z))
	var result: Dictionary = {"at": RectIndex.centre_cell(Vector2(exact.x, exact.y), roundi(exact.z)), "exact": exact,
		"frame": str(local.get("space", "")), "was": null, "keep": false, "field": "local"}
	if local.get("was") is Array and (local["was"] as Array).size() >= 2:
		var was: Array = local["was"]
		result["was"] = Vector3i(roundi(float(was[0])), roundi(float(was[1])), roundi(float(was[2])) if was.size() > 2 else base.z)
	return result

func kept(id: String) -> bool:
	var entry: Variant = places.hand.get(id)
	return entry is Dictionary and bool((entry as Dictionary).get("keep", false))

func moved(id: String) -> Dictionary:
	return places.moved.get(id, {})

func moved_rooms() -> Dictionary[String, Dictionary]:
	return places.moved

func share_caches(other: MapLayout) -> void:
	if other == null:
		return
	if other.places.misplaced_rooms == rooms.size():
		places.misplaced = other.places.misplaced
		places.misplaced_rooms = other.places.misplaced_rooms
	if not other.frames.incoming.is_empty() and other.frames.incoming_rooms == rooms.size():
		frames.incoming = other.frames.incoming
		frames.incoming_rooms = other.frames.incoming_rooms
	version = other.version
	places.version = other.places.version
	surface_version = other.surface_version
	elevation_version = other.elevation_version

func diff_tables() -> Dictionary:
	return {"rooms": {"local": places.local, "centres": rects.centres, "sizes": rects.sizes, "scales": rects.scales, "frame_of": frames.frame_of,
		"realised": rects.realised, "subs": lifted.subs, "lifts": lifted.lifts},
		"spaces": frames.spaces, "claims": claimed.cells.get(WORLD, {}), "children": frames.children.get(WORLD, []), "fronts_from": frames.fronts_from, "side_doors": doors.side_doors}


func stacks(target: String) -> bool:
	if built_or_dug(target) or terrain_of(target) in Vocab.terrain("water_and_under"):
		return true
	return settings.regex("stacked_words").search(str(rooms[target].get("name", "")).to_lower()) != null


func water(id: String) -> bool:
	return terrain_of(id) in Vocab.terrain("water")

func deathtrap(id: String) -> bool:
	return "DEATHTRAP" in ((rooms[id] as Dictionary)["fields"] as Dictionary).get("loadflag", [])

func fall_cell(id: String) -> bool:
	return falls.has(id)

func death_words(id: String) -> String:
	var said: Array = ((rooms[id] as Dictionary).get("fields", {}) as Dictionary).get("description", [])
	return RoomWords.normalize(str(rooms[id].get("name", "")) + RoomWords.SEAM + (str(said[0]) if not said.is_empty() else ""))

const WALK_REACH: float = Grid.SIZE
const WALK_FACING: float = 0.7
const WALK_SAMPLE: float = 1.0
const WALK_ASIDE: float = 0.25
const WALK_RISE: float = MapElevationScript.HAND_REACH


func has_land() -> bool:
	return land.sampler.is_valid()

func set_bridges(bridges: Array) -> void:
	land.bridges.clear()
	for id: Variant in bridges:
		land.bridges[str(id)] = true

func is_bridge(id: String) -> bool:
	return land.bridges.has(id)

func bridge_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(land.bridges.keys())
	return ids

func deck_pairs() -> Dictionary[String, Array]:
	return land.decks

func under_bridges() -> Dictionary[String, Array]:
	return land.under

func set_decks(decks: Dictionary) -> void:
	land.decks.clear()
	for id: Variant in decks:
		land.decks[str(id)] = (decks[id] as Array).duplicate()
	surface_version += 1

func is_deck(id: String) -> bool:
	return land.decks.has(id) and LayoutLand.river_under(self, id).is_empty()

func deck_water(id: String) -> float:
	if not is_deck(id) and not (ground.surface != null and ground.surface.water_decks.has(id)):
		return NAN
	var level: float = ground.deck_water_of(id)
	return level if not is_nan(level) else ground.land_under(id)

func built_or_dug(id: String) -> bool:
	return terrain_of(id) in BUILT_OR_DUG

var _catalogue_ref: WeakRef = null

func house_floor(id: String) -> bool:
	var map: MapCatalogue = _catalogue_ref.get_ref() as MapCatalogue if _catalogue_ref != null else null
	return map != null and map.house_floors.has(id) and rooms.has(id) and on_its_ground(id)

func on_its_ground(id: String) -> bool:
	if frame_of(id) != WORLD or storey_of(id) != 0:
		return false
	if not realised(id):
		return true
	return LayoutLand.miniature_on_land(self, space_of(id)) and not GroundHeight.lifted_off_land(self, id)

func natural_terrain(id: String) -> String:
	var map: MapCatalogue = _catalogue_ref.get_ref() as MapCatalogue if _catalogue_ref != null else null
	return PlaceFloor.natural_terrain(map, id) if map != null else ""

func terrain_of(id: String) -> String:
	var fields: Dictionary = (rooms[id] as Dictionary).get("fields", {})
	return str(fields["terrain"][0]) if fields.has("terrain") else "FIELD"

const WATER_DOWN_GROUNDS: Array[String] = ["WATER", "RAPIDS", "UNDERWATER"]

func water_down(id: String, way: String) -> bool:
	return way == "down" and rooms.has(id) and terrain_of(id) in WATER_DOWN_GROUNDS

func has_elevation() -> bool:
	return not land.elevation.is_empty()

func elevation_record(id: String) -> Dictionary:
	return land.elevation_records.get(id, {})


func space(id: StringName) -> Dictionary:
	if frames.spaces.has(id):
		return frames.spaces[id]
	return frames.groups.get(id, {})

func family_of(id: StringName) -> String:
	return str(space(id).get("family", ""))

func parent_of(frame: StringName) -> StringName:
	return StringName(str(space(frame).get("parent", WORLD)))

func footprint_level(cell: Vector3i) -> float:
	var space: Variant = (claimed.cells.get(WORLD, {}) as Dictionary).get(cell)
	if space == null or not frames.spaces.has(space):
		return NAN
	return float(frames.spaces[space].get("land", NAN))

func covered(frame: StringName, cell: Vector3i) -> bool:
	return (claimed.cells.get(frame, {}) as Dictionary).has(cell)

func mmapper_cell(id: String) -> Vector3i:
	var p: Array = rooms[id]["map_position_enu"]
	return Vector3i(p[0], p[1], p[2])


var doors := SpaceDoors.new()

func portals_of(id: StringName) -> Array:
	return doors.portals.get(id, [])

func portal(id: StringName, key: String) -> Dictionary:
	for found: Dictionary in portals_of(id):
		if str(found["key"]) == key:
			return found
	return {}

func front_portal(id: StringName) -> Dictionary:
	var found: Array = portals_of(id)
	return found[0] if not found.is_empty() and bool((found[0] as Dictionary)["front"]) else {}

func front_way(id: StringName) -> Dictionary:
	return doors.front_ways.get(id, {})

func portals_from(room: String) -> Array:
	return doors.portals_from.get(room, [])

func window_of(id: StringName) -> Dictionary:
	var front: Dictionary = front_portal(id)
	return front if str(front.get("look", "")) == "window" else {}

func side_door(id: String, side: int) -> Dictionary:
	var door: Dictionary = (doors.side_doors.get(id, {}) as Dictionary).get(side, {})
	return {} if bool(door.get("marker", false)) else door

func door_only(id: String, side: int) -> StringName:
	return StringName(str((doors.door_only.get(id, {}) as Dictionary).get(side, "")))

func way_door(id: String, direction: String) -> Dictionary:
	return (doors.way_doors.get(id, {}) as Dictionary).get(direction, {})

func side_doors_of(id: String) -> Dictionary:
	var found: Dictionary = {}
	var at: Dictionary = doors.side_doors.get(id, {})
	for side: int in at:
		if not bool((at[side] as Dictionary).get("marker", false)):
			found[side] = at[side]
	return found

func side_models_of(id: String) -> Dictionary:
	return doors.side_doors.get(id, {})

func side_portal(id: String, side: int) -> Dictionary:
	for found: Dictionary in portals_from(id):
		if str(found["dir"]) == HORIZONTAL[side] and not bool(found["front"]) and str(found["look"]) == "model":
			return found
	return {}

func sized_portals() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for room: String in doors.portals_from:
		for way: Dictionary in doors.portals_from[room]:
			if way.has("sized"):
				found.append(way)
	return found

var repointed_positions: Array[Dictionary] = []

func build_incoming() -> void:
	if frames.incoming_rooms == rooms.size():
		return
	frames.incoming = {}
	frames.incoming_rooms = rooms.size()
	for room: String in rooms:
		for direction: String in rooms[room]["exits"]:
			for target: String in ExitRule.of_room(rooms, room, direction):
				if not frames.incoming.has(target):
					frames.incoming[target] = []
				(frames.incoming[target] as Array).append(room)


func miniature_space(space: StringName) -> bool:
	if space == WORLD or not frames.spaces.has(space):
		return false
	var record: Dictionary = frames.spaces[space]
	var front: Dictionary = front_way(space)
	return str(record.get("display", "")) == "miniature" and not str(front.get("room", "")).is_empty() \
		and not str(front.get("dir", "")) in VERTICAL

func drawn_frame(space: StringName) -> StringName:
	var frame: StringName = space
	var steps: int = 0
	if frames.groups.has(frame):
		frame = frames.groups[frame]["parent"]
	while frame != WORLD and miniature_space(frame) and steps < 64:
		frame = frames.spaces[frame]["parent"]
		steps += 1
	return frame

func realised_any() -> bool:
	return not rects.realised.is_empty()

func unrealise() -> void:
	if rects.realised.is_empty():
		lifted.lifts.clear()
		return
	for room: String in rects.realised:
		var frame: StringName = rects.realised[room]
		var index: Dictionary = own_world_cells() if frame == WORLD else frames.cells.get(frame, {})
		RectIndex.leave(index, room, cells_under(room))
		var authored: Dictionary = rects.authored[room]
		places.local[room] = authored["cell"]
		if authored["centre"] is Vector2:
			rects.centres[room] = authored["centre"]
		else:
			rects.centres.erase(room)
		if authored["size"] is Vector2:
			rects.sizes[room] = authored["size"]
		else:
			rects.sizes.erase(room)
		if not is_nan(float(authored["scale"])):
			rects.scales[room] = float(authored["scale"])
		else:
			rects.scales.erase(room)
	rects.realised.clear()
	rects.authored.clear()
	lifted.reset()

func realise() -> void:
	unrealise()
	for id: StringName in frames.order:
		var record: Dictionary = frames.spaces[id]
		if not miniature_space(id):
			record.erase("drawn")
			continue
		var parent: StringName = record["parent"]
		var front_room: String = str(front_way(id)["room"])
		var frame: StringName = drawn_frame(parent)
		var into: Transform3D = RectIndex.frame_in(self, id, frame)
		var height: float = into.basis.get_scale().y
		var front_level: int = int(record.get("front_level", 0))
		var drawn: Dictionary
		if miniature_space(parent) and (frames.spaces[parent] as Dictionary).has("drawn"):
			drawn = (frames.spaces[parent]["drawn"] as Dictionary).duplicate()
		else:
			drawn = {"frame": frame, "storey": storey_of(front_room), "ground": float(record.get("land", 0.0)) + float(record.get("relief", 0.0))}
		record["drawn"] = drawn
		if frame != WORLD and not frames.cells.has(frame):
			frames.cells[frame] = {}
		var index: Dictionary = own_world_cells() if frame == WORLD else frames.cells[frame]
		for room: String in record["members"]:
			if not places.local.has(room):
				continue
			var own_scale: float = scale_of(room)
			var authored: Dictionary = {"cell": places.local[room], "centre": rects.centres.get(room), "size": rects.sizes.get(room),
				"scale": float(rects.scales.get(room, NAN))}
			rects.authored[room] = authored
			var rect: Rect2 = RectIndex.authored_rect(self, room)
			var cell: Vector3i = authored["cell"]
			var middle: Vector2 = rect.get_center()
			var at: Vector3 = into * Vector3(middle.x * Grid.SIZE, cell.z * Grid.LEVEL_HEIGHT + self.ground.entrance_lift(room),
				-middle.y * Grid.SIZE)
			var east: Vector3 = into.basis * Vector3(rect.size.x, 0.0, 0.0)
			var north: Vector3 = into.basis * Vector3(0.0, 0.0, -rect.size.y)
			var size := Vector2(absf(east.x) + absf(north.x), absf(east.z) + absf(north.z))
			var centre := Vector2(at.x / Grid.SIZE, -at.z / Grid.SIZE)
			var storey: int = drawn["storey"]
			var floor_height: float = at.y - storey * Grid.LEVEL_HEIGHT
			var scale: float = clampf(own_scale * height, 0.01, 1.0)
			var at_cell: Vector3i = RectIndex.centre_cell(centre, storey)
			places.local[room] = at_cell
			if centre.is_equal_approx(Vector2(at_cell.x, at_cell.y)):
				rects.centres.erase(room)
			else:
				rects.centres[room] = centre
			if size.is_equal_approx(Vector2.ONE):
				rects.sizes.erase(room)
			else:
				rects.sizes[room] = size
			rects.scales[room] = scale
			rects.realised[room] = frame
			lifted.lifts[room] = floor_height - float(drawn["ground"])
			lifted.subs[room] = cell.z - front_level
			RectIndex.enter(index, room, cells_under(room))
	Storeys.group_lifts(self)
	Storeys.frame_hand_floors(self)

func storey_in_space(id: String) -> int:
	return int(lifted.subs.get(id, 0)) if not lifted.subs.is_empty() else 0

func in_open_space(id: String) -> bool:
	var space: StringName = space_of(id)
	return space != WORLD and frames.spaces.has(space) and bool(frames.spaces[space].get("open", false))

func room_name(id: String) -> String:
	return "%s (%s)" % [str(rooms[id].get("name", "")), id]

func seat_vertical(catalogue: MapCatalogue, overlay: MapOverlay, prepared: Dictionary = {}) -> int:
	if catalogue.layout != self:
		push_warning("MapLayout.seat_vertical(): not the catalogue's layout, whose rooms RoomLayout would read; left as laid out")
		return 0
	var seating: Array[StringName] = Storeys.vertical_seating(self)
	if seating.is_empty():
		return 0
	var started: int = Time.get_ticks_usec()
	var ways: Dictionary[StringName, Dictionary] = {}
	var taken: bool = not prepared.is_empty() and Storeys.prepared_holds(self, catalogue, overlay, prepared, seating)
	if not prepared.is_empty():
		prepared["used"] = taken
	seat_took_prepared = taken
	if taken:
		ways = prepared["ways"]
	else:
		ways = Storeys.resolve_vertical(self, catalogue, overlay, seating)
	var drawn: bool = realised_any()
	if drawn:
		unrealise()
	claimed.vertical.clear()
	var met: int = 0
	for id: StringName in seating:
		var record: Dictionary = frames.spaces[id]
		Storeys.place_vertical(self, record, ways[id])
		LayoutPlacement.stand(self, record, Callable())
		if bool(record["ways_meet"]):
			met += 1
	frames.chain.clear()
	frames.chain[WORLD] = Transform3D.IDENTITY
	for id: StringName in frames.order:
		frames.chain[id] = chain_of(frames.spaces[id]["parent"]) * (frames.spaces[id]["transform"] as Transform3D)
	SpaceEntries.list_portals(self, seating)
	if drawn:
		realise()
	version += 1
	seat_ms = (Time.get_ticks_usec() - started) / 1000.0
	return met

func in_miniature(frame: StringName, cell: Vector3i) -> bool:
	if frame == WORLD or not frames.spaces.has(frame) or frames.spaces[frame].get("display", "") != "miniature":
		return true
	var low: Vector3i = frames.spaces[frame]["box"]["low"]
	var high: Vector3i = frames.spaces[frame]["box"]["high"]
	return cell.x >= low.x and cell.x <= high.x and cell.y >= low.y and cell.y <= high.y

func cell_free(frame: StringName, cell: Vector3i) -> bool:
	if not is_free(RectIndex.cell_rect(cell), frame, cell.z):
		return false
	if doors.side_cell_taken(frame, cell):
		return false
	return not claimed.cells.has(frame) or not (claimed.cells[frame] as Dictionary).has(cell)

static func room_scale(layout: MapLayout, room_id: String) -> float:
	return clampf(layout.scale_of(room_id), 0.01, 1.0)

static func unit_room(layout: MapLayout, room_id: String) -> bool:
	var rect: Rect2 = layout.rect_of(room_id)
	return rect.size.is_equal_approx(Vector2.ONE) and is_equal_approx(room_scale(layout, room_id), 1.0)

static func resolve_key(layout: MapLayout, key: String) -> String:
	if key.begins_with(OverlayKeys.SERVER_PREFIX):
		return str(layout.server_ids.get(key.trim_prefix(OverlayKeys.SERVER_PREFIX), ""))
	return key if layout.rooms.has(key) else ""

static func spaces_over(layout: MapLayout, frame: StringName, cell: Vector3i) -> Array[StringName]:
	var found: Array[StringName] = []
	var claimed: Variant = (layout.claimed.cells.get(frame, {}) as Dictionary).get(cell)
	if claimed != null and layout.frames.spaces.has(claimed) and layout.frames.spaces[claimed]["display"] != "hidden":
		found.append(claimed)
	for other: Variant in (layout.claimed.touching.get(frame, {}) as Dictionary).get(cell, []):
		if not found.has(other) and layout.frames.spaces.has(other) and layout.frames.spaces[other]["display"] != "hidden":
			found.append(other)
	for room: String in layout.rooms_at(frame, cell):
		for space: StringName in layout.frames.fronts_from.get(room, []):
			if not found.has(space) and layout.frames.spaces[space]["parent"] == frame and layout.frames.spaces[space]["display"] != "hidden":
				found.append(space)
	return found
