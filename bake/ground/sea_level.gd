class_name SeaLevel
extends RefCounted


const SIDES: Array[String] = ["north", "east", "south", "west"]

static func open_water(catalogue: MapCatalogue, id: String, sky: String = "", overlay: MapOverlay = null) -> bool:
	if not catalogue.rooms.has(id) or not str(catalogue.field(id, "terrain", "")) in Vocab.terrain("water_still"):
		return false
	if (sky if not sky.is_empty() else SkyRule.on(catalogue, overlay).sky(id)) != SkyRule.OPEN:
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

static func records(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var found: Dictionary = {}
	for space: StringName in SpaceRead.space_ids(layout):
		var storeys: Dictionary = {}
		for id: String in SpaceRead.members_of(layout, space):
			var storey: int = RectIndex.authored_cell(layout, id).z
			if storeys.has(str(storey)):
				continue
			var level: float = sea_level(catalogue, space, storey, overlay)
			storeys[str(storey)] = level
		for storey: Variant in storeys.keys():
			if is_nan(float(storeys[storey])):
				storeys.erase(storey)
		if not storeys.is_empty():
			found[str(space)] = storeys
	return found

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
		var floor_y: float = SpaceRead.floor_in_frame(layout, id, space)
		if open_water(catalogue, id, "", overlay):
			water.append(floor_y)
		elif overlay != null and not GroundKinds.sea_sides(overlay.resolve(catalogue, id)).is_empty() \
				and SkyRule.on(catalogue, overlay).sky(id) == SkyRule.OPEN:
			fronts.append(floor_y)
	for ship: StringName in ship_children(layout, space):
		var anchor: String = str(layout.front_way(ship).get("room", ""))
		if layout.frame_of(anchor) == space and RectIndex.authored_cell(layout, anchor).z == storey:
			fronts.append(SpaceRead.floor_in_frame(layout, anchor, space))
	var level: float = NAN
	if not water.is_empty():
		water.sort()
		level = water[water.size() / 2]
	if not fronts.is_empty():
		fronts.sort()
		var under: float = fronts[fronts.size() / 2] - GroundKinds.SEA_DROP
		level = under if is_nan(level) else minf(level, under)
	if is_nan(level) and SpaceRead.is_wreck(layout, space):
		var floors: Array[float] = []
		for id: String in SpaceRead.members_at(layout, space, storey):
			floors.append(SpaceRead.floor_in_frame(layout, id, space))
		if not floors.is_empty():
			floors.sort()
			return floors[floors.size() / 2] + UNDER_SURFACE
	if is_nan(level) and SpaceRead.is_ship(layout, space):
		for up: int in range(storey + 1, storey + SHIP_STOREYS + 1):
			if not SpaceRead.members_at(layout, space, up).is_empty():
				return sea_level(catalogue, space, up, overlay)
	return level

const SHIP_STOREYS: int = 3

const UNDER_SURFACE: float = Grid.LEVEL_HEIGHT * 0.86

static func ship_children(layout: MapLayout, space: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in SpaceRead.space_ids(layout):
		if SpaceRead.is_ship(layout, id) and not SpaceRead.is_wreck(layout, id) and StringName(str(layout.space(id).get("parent", ""))) == space:
			found.append(id)
	return found

static func of_room(catalogue: MapCatalogue, id: String, overlay: MapOverlay = null) -> float:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	if frame == MapLayout.WORLD:
		return NAN
	return sea_level(catalogue, frame, RectIndex.authored_cell(layout, id).z, overlay)
