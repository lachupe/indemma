class_name BorderFacts
extends RefCounted

const CLASSES: Array[String] = ["rock", "hedge", "stone"]
const FORCED: Array[String] = ["cairns", "hedge"]
const RUIN_NEIGHBOURS: int = 2
const DEBUG_KEYS: Array[String] = ["evidence"]

static func of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, rooms: Array, edge: String,
		door_class: String) -> Dictionary:
	var place: String = place_of(catalogue, id)
	var brush: bool = PlaceFloor.terrain_of(catalogue, id) == "BRUSH"
	var style: Dictionary = {}
	var accent: Dictionary = {}
	var lip: Dictionary = {}
	var growth: Array = []
	var walled: Array = []
	var words: String = EdgeRules.accent_of_room_words(catalogue, id, side, place)
	var unplaced: String = EdgeRules.accent_of_place(catalogue, id, EdgeRules.accent_of_room_words(catalogue, id, side, ""), "", false, edge)
	var level_here: String = EdgeRules.accent_of_place(catalogue, id, words, place, false, edge)
	var dropped_here: String = EdgeRules.accent_of_place(catalogue, id, words, place, true, edge)
	for kind: String in CLASSES:
		var found: Dictionary = style_of(catalogue, overlay, id, side, rooms, kind)
		if not found.is_empty():
			style[kind] = found
		if brush or str(found.get("kind", "")) in EdgeRules.GROWTH_STYLES:
			growth.append(kind)
		var styled: String = EdgeRules.accent_of_style(kind, str(found.get("kind", "")))
		if (styled if not styled.is_empty() else unplaced) == "wall":
			walled.append(kind)
		var level: String = styled if not styled.is_empty() else level_here
		accent[kind] = level
		var dropped: String = styled if not styled.is_empty() else dropped_here
		if dropped != level:
			lip[kind] = dropped
	var out: Dictionary = {"place": place, "accent": accent}
	if not style.is_empty():
		out["style"] = style
	if not lip.is_empty():
		out["lip"] = lip
	if not growth.is_empty():
		out["growth"] = growth
	if not walled.is_empty():
		out["named_wall"] = walled
	if place.is_empty() or not _has_way(catalogue, id, side):
		return out
	var barriers: Array = FORCED.duplicate()
	for said: Dictionary in [accent, lip]:
		for value: Variant in said.values():
			if not str(value) in barriers:
				barriers.append(str(value))
	var openings: Dictionary = {}
	for barrier: String in barriers:
		openings[barrier] = opening(catalogue, overlay, id, side, barrier, door_class)
	out["openings"] = openings
	return out

static func style_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, rooms: Array, kind: String) -> Dictionary:
	var found: Dictionary = MapPresentation.side_style(catalogue, overlay, id, side, rooms, kind).duplicate()
	if found.is_empty():
		return found
	if str(found.get("evidence", "")) == MapPresentation.TOWN_FENCE_EVIDENCE:
		found["town_fence"] = true
	for key: String in DEBUG_KEYS:
		found.erase(key)
	return found

static func place_of(catalogue: MapCatalogue, id: String) -> String:
	var terrain: String = str(catalogue.field(id, "terrain", ""))
	if terrain == "CITY" and MapPresentation.natural_city(catalogue, id):
		return "mountains"
	var place: String = EdgeRules.border_place_of(terrain)
	if place == "field" and in_ruins(catalogue, id):
		return "ruins"
	return place

static func ruin_words(catalogue: MapCatalogue, id: String) -> bool:
	if not catalogue.rooms.has(id):
		return false
	return WordLists.rx("room_borders.RUIN_WORDS").search(RoomWords.joined(catalogue, id)) != null

static func in_ruins(catalogue: MapCatalogue, id: String) -> bool:
	if ruin_words(catalogue, id):
		return true
	var near: int = 0
	for side: int in range(4):
		for other: Variant in catalogue.layout.beside(id, side):
			if ruin_words(catalogue, str(other)):
				near += 1
				break
	return near >= RUIN_NEIGHBOURS

static func opening(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, barrier: String, door_class: String) -> String:
	var direction: String = MapPresentation.SIDES[side]
	var far: String = RoomWays.far_end(catalogue, id, direction)
	var water: bool = not far.is_empty() and catalogue.rooms.has(far) \
		and EdgeRules.crosses_water(PlaceFloor.terrain_of(catalogue, id), PlaceFloor.terrain_of(catalogue, far))
	return EdgeRules.kind_of(barrier, water, door_class, EdgeRules.portal_way(catalogue, id, side),
		doorway_on(catalogue, overlay, id, side))

static func doorway_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	var direction: String = MapPresentation.SIDES[side]
	if _doorway_named(catalogue, overlay, id, direction):
		return true
	var far: String = RoomWays.far_end(catalogue, id, direction)
	return not far.is_empty() and far != id and catalogue.rooms.has(far) \
		and _doorway_named(catalogue, overlay, far, str(PathRules.OPPOSITE.get(direction, "")))

static func _doorway_named(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String) -> bool:
	var found: Dictionary = overlay.opening_on(catalogue, id, direction)
	return not found.is_empty() and not bool(found["dropped"])

static func _has_way(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var exits: Dictionary = catalogue.exits_of(id)
	for direction: String in [MapPresentation.SIDES[side], "up", "down"]:
		var entry: Variant = exits.get(direction, {})
		if entry is Dictionary and not (entry as Dictionary).is_empty() and MapPresentation.visible_exit(entry as Dictionary):
			return true
	return false
