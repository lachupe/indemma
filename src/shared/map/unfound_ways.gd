class_name UnfoundWays
extends WayKnowledge

var rooms: Dictionary[String, bool] = {}
var ways: Dictionary[Array, bool] = {}
var cells: Dictionary[Vector3i, bool] = {}
var beyond: String = ""
var frame: StringName = &""

func ask_for(map: MapCatalogue, id: String) -> void:
	rooms.clear()
	ways.clear()
	cells.clear()
	beyond = ""
	frame = map.layout.frame_of(id)

func discovering() -> bool:
	return true

func way_unknown(map: MapCatalogue, id: String, direction: String) -> bool:
	if not map.room_table.has(id):
		beyond = "a way of %s, which the map does not hold" % id
		return true
	if not KnownWays.secret_of(map, id, direction):
		return false
	ways[[id, direction]] = true
	return true

func drawn(id: String) -> bool:
	rooms[id] = true
	return true

func building_drawn(_map: MapCatalogue, in_frame: StringName, cell: Vector3i) -> bool:
	if in_frame != frame:
		beyond = "a building in the frame %s" % in_frame
	cells[cell] = true
	return true

func mapped(id: String) -> bool:
	beyond = "whether %s was visited" % id
	return true

func vertical_way_hidden(map: MapCatalogue, id: String, direction: String) -> bool:
	beyond = "the way %s of %s, up or down" % [direction, id]
	return super(map, id, direction)

func way_shown(map: MapCatalogue, from: String, to: String, direction: String) -> bool:
	beyond = "the course from %s to %s" % [from, to]
	return super(map, from, to, direction)

func sees_room(map: MapCatalogue, id: String) -> bool:
	beyond = "whether %s is in sight" % id
	return super(map, id)

func side_concealed(row: Dictionary) -> bool:
	beyond = "a concealed side"
	return super(row)

func houses_standing(map: MapCatalogue) -> Dictionary[String, String]:
	beyond = "the houses that stand"
	return super(map)

func house_parted(map: MapCatalogue, house: Array) -> bool:
	beyond = "a parted house"
	return super(map, house)

func house_shut(map: MapCatalogue, house: Array, kept: Callable) -> bool:
	beyond = "a shut house"
	return super(map, house, kept)
