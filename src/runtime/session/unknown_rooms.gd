class_name UnknownRooms
extends JsonStore

const DEFAULT_PATH: String = "user://unknown_rooms.json"
const SECTION: String = "rooms"
const ABOUT: String = "Rooms MUME named by id that the loaded map does not hold, from this install's play: per server id the name and the day first met. Never sent."
const NAME_LIMIT: int = 200

func _init() -> void:
	name = "UnknownRooms"
	path = ""
	local_path = DEFAULT_PATH
	section = SECTION
	about = ABOUT

func note(server_id: int, room_name: String) -> bool:
	if server_id < 0:
		return false
	var key: String = str(server_id)
	if entries.has(key):
		return false
	entries[key] = {"name": room_name.strip_edges().left(NAME_LIMIT), "first_seen": JsonStore.today()}
	touch(key)
	return true

func listed() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(entries.keys())
	return ids
