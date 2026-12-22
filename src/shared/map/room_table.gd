class_name RoomTable
extends RefCounted

const NO_RECORD: Dictionary = {}
const NO_VALUES: Array = []

var _rooms: Dictionary[String, Dictionary]
var _cells: Dictionary[Vector3i, Array]
var _servers: Dictionary[String, String]


func _init(rooms: Dictionary[String, Dictionary], cells: Dictionary[Vector3i, Array], servers: Dictionary[String, String]) -> void:
	_rooms = rooms
	_cells = cells
	_servers = servers


func has(id: String) -> bool:
	return _rooms.has(id)


func size() -> int:
	return _rooms.size()


func is_empty() -> bool:
	return _rooms.is_empty()


func ids() -> Array[String]:
	return _listed(_rooms.keys())


func name_of(id: String) -> String:
	return str(_record(id).get("name", ""))


func server_of(id: String) -> String:
	return str(_record(id).get("server_id", ""))


func by_server(server: String) -> String:
	return _servers.get(server, "")


func servers() -> Array[String]:
	return _listed(_servers.keys())


func coordinate(id: String) -> Vector3i:
	var at: Array = _record(id).get("map_position_enu", NO_VALUES)
	return Vector3i(at[0], at[1], at[2]) if at.size() == 3 else Vector3i.ZERO


func has_cell(cell: Vector3i) -> bool:
	return _cells.has(cell)


func rooms_at(cell: Vector3i) -> Array:
	return _cells.get(cell, NO_VALUES)


func fields(id: String) -> Dictionary:
	return _record(id).get("fields", NO_RECORD)


func values(id: String, key: String) -> Array:
	return fields(id).get(key, NO_VALUES)


func field(id: String, key: String, fallback: String = "") -> String:
	var held: Array = values(id, key)
	return str(held[0]) if not held.is_empty() else fallback


func exits(id: String) -> Dictionary:
	return _record(id).get("exits", NO_RECORD)


func exit_of(id: String, direction: String) -> Dictionary:
	return exits(id).get(direction, NO_RECORD)


func outgoing(id: String, direction: String) -> Array:
	return exit_of(id, direction).get("outgoing", NO_VALUES)


func targets(id: String, direction: String) -> Array[String]:
	return ExitRule.targets(exit_of(id, direction), _rooms)


func set_exit(id: String, direction: String, entry: Dictionary) -> void:
	_rooms[id]["exits"][direction] = entry


func drop_exit(id: String, direction: String) -> void:
	(_rooms[id]["exits"] as Dictionary).erase(direction)


func set_field(id: String, key: String, held: Array) -> void:
	_rooms[id]["fields"][key] = held


func drop_field(id: String, key: String) -> void:
	(_rooms[id]["fields"] as Dictionary).erase(key)


func set_name_of(id: String, name: String) -> void:
	_rooms[id]["name"] = name


func set_server(id: String, server: String) -> void:
	_servers.erase(server_of(id))
	_rooms[id]["server_id"] = server
	if not server.is_empty():
		_servers[server] = id


static func _listed(keys: Array) -> Array[String]:
	var out: Array[String] = []
	out.assign(keys)
	return out


func _record(id: String) -> Dictionary:
	return _rooms.get(id, NO_RECORD)
