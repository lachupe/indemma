class_name SeaLevel
extends RefCounted


const SIDES: Array[String] = ["north", "east", "south", "west"]

static func open_water(catalogue: MapCatalogue, id: String, sky: String = "", overlay: MapOverlay = null) -> bool:
	if not catalogue.rooms.has(id) or not str(catalogue.field(id, "terrain", "")) in Vocab.terrain("water_still"):
		return false
	if (sky if not sky.is_empty() else RoomSky.sky_of(catalogue, overlay, id)) != RoomSky.OPEN:
		return false
	var verdict: int = sea_words(str((catalogue.rooms[id] as Dictionary).get("name", "")), str(catalogue.field(id, "description", "")))
	if verdict != 0:
		return verdict > 0
	if overlay == null:
		return false
	for side: String in SIDES:
		for other: String in ExitRule.of_room(catalogue.rooms, id, side):
			if catalogue.rooms.has(other) and not GroundKinds.sea_sides(overlay.resolve(catalogue, other)).is_empty():
				return true
	return false

static func sea_words(name: String, words: String) -> int:
	if WordLists.rx("sea_level.INLAND_NAMES").search(name) != null:
		return -1
	var text: String = name + " " + words
	if WordLists.rx("sea_level.SEA_WORDS").search(text) != null:
		return 1
	if WordLists.rx("sea_level.INLAND_WORDS").search(text) != null:
		return -1
	return 1 if WordLists.rx("sea_level.WAVE_WORDS").search(text) != null else 0

static func sea_level(catalogue: MapCatalogue, space: StringName, storey: int, overlay: MapOverlay = null) -> float:
	var layout: MapLayout = catalogue.layout
	var water: Array[float] = []
	var fronts: Array[float] = []
	for id: String in SpaceRead.members_at(layout, space, storey):
		var floor_y: float = floor_in_frame(layout, id, space)
		if open_water(catalogue, id, "", overlay):
			water.append(floor_y)
		elif overlay != null and not GroundKinds.sea_sides(overlay.resolve(catalogue, id)).is_empty() \
				and RoomSky.sky_of(catalogue, overlay, id) == RoomSky.OPEN:
			fronts.append(floor_y)
	for ship: StringName in ship_children(layout, space):
		var anchor: String = str(layout.front_way(ship).get("room", ""))
		if layout.frame_of(anchor) == space and RectIndex.authored_cell(layout, anchor).z == storey:
			fronts.append(floor_in_frame(layout, anchor, space))
	var level: float = NAN
	if not water.is_empty():
		water.sort()
		level = water[water.size() / 2]
	if not fronts.is_empty():
		fronts.sort()
		var under: float = fronts[fronts.size() / 2] - GroundKinds.SEA_DROP
		level = under if is_nan(level) else minf(level, under)
	if is_nan(level) and is_wreck(layout, space):
		var floors: Array[float] = []
		for id: String in SpaceRead.members_at(layout, space, storey):
			floors.append(floor_in_frame(layout, id, space))
		if not floors.is_empty():
			floors.sort()
			return floors[floors.size() / 2] + UNDER_SURFACE
	if is_nan(level) and is_ship(layout, space):
		for up: int in range(storey + 1, storey + SHIP_STOREYS + 1):
			if not SpaceRead.members_at(layout, space, up).is_empty():
				return sea_level(catalogue, space, up, overlay)
	return level

const SHIP_STOREYS: int = 3

static func is_ship(layout: MapLayout, id: StringName) -> bool:
	return str(layout.space(id).get("icon", "")) == "ship"

static func is_wreck(layout: MapLayout, id: StringName) -> bool:
	return is_ship(layout, id) and str(layout.space(id).get("kind", "")) == "wreck"

const UNDER_SURFACE: float = Grid.LEVEL_HEIGHT * 0.86

static func ship_children(layout: MapLayout, space: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in SpaceRead.space_ids(layout):
		if is_ship(layout, id) and not is_wreck(layout, id) and StringName(str(layout.space(id).get("parent", ""))) == space:
			found.append(id)
	return found

static func of_room(catalogue: MapCatalogue, id: String, overlay: MapOverlay = null) -> float:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	if frame == MapLayout.WORLD:
		return NAN
	return sea_level(catalogue, frame, RectIndex.authored_cell(layout, id).z, overlay)

static func floor_in_frame(layout: MapLayout, id: String, space: StringName) -> float:
	return RectIndex.room_transform(layout, id, space, Vector3i.ZERO).origin.y

static func water_drop_across(catalogue: MapCatalogue, id: String, side: int) -> float:
	var layout: MapLayout = catalogue.layout
	var lowest: float = INF
	for other: String in layout.beside(id, side):
		if catalogue.field(other, "terrain", "") in Vocab.terrain("water"):
			lowest = minf(lowest, layout.ground.room_floor(other))
	return NAN if lowest == INF else lowest - layout.ground.room_floor(id)

static func world_floor(layout: MapLayout, id: String) -> float:
	return layout.ground.room_floor(id)
