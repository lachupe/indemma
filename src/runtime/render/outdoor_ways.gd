class_name OutdoorWays
extends RefCounted

static func leads_outdoors(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	if direction == "down" or WayRecords.side_concealed(catalogue, id, direction):
		return false
	var here: StringName = catalogue.layout.frame_of(id)
	for far: String in catalogue.known_targets(id, direction):
		if open_land(catalogue, far) and (catalogue.layout.frame_of(far) != here or stands_beside(catalogue, id, direction, far)):
			return true
	return false

static func open_land(catalogue: MapCatalogue, far: String) -> bool:
	return catalogue.room_table.has(far) and not BakedRooms.deathtrap(catalogue, far) \
			and BakedRooms.look_sky(catalogue, far) == BakedRooms.OPEN and catalogue.field(far, "terrain", "") != "UNDERWATER"

static func shows_land_beside(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return Array(catalogue.known_targets(id, direction)).any(func(far: String) -> bool:
		return open_land(catalogue, far) and stands_beside(catalogue, id, direction, far))

static func shows_outside(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return leads_outdoors(catalogue, id, direction) and not sky_would_show_behind(catalogue, id)

static func sky_would_show_behind(catalogue: MapCatalogue, id: String) -> bool:
	for direction: String in ["west", "north", "east", "south", "up", "down"]:
		if WayRecords.side_concealed(catalogue, id, direction) or leads_outdoors(catalogue, id, direction):
			continue
		for far: String in catalogue.known_targets(id, direction):
			if far != id and catalogue.room_table.has(far) and not stands_beside(catalogue, id, direction, far):
				return true
	return false

static func stands_beside(catalogue: MapCatalogue, id: String, direction: String, far: String) -> bool:
	var layout: MapLayout = catalogue.layout
	if layout.frame_of(far) != layout.frame_of(id) or not catalogue.drawn(far) or BakedRooms.deathtrap(catalogue, far):
		return false
	var side: int = Grid.SIDES.find(direction)
	return side < 0 or (layout.beside(id, side).has(far) and absf(layout.ground.floor_gap(far, id)) < Grid.LEVEL_HEIGHT)
