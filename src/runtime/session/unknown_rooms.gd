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

func note(server_id: int, room_name: String) -> void:
	var key: String = str(server_id)
	var shown: String = room_name.strip_edges().left(NAME_LIMIT)
	if entries.has(key):
		if not str(entries[key].get("name", "")).is_empty() or shown.is_empty():
			return
		var row: Dictionary = entries[key].duplicate()
		row["name"] = shown
		entries[key] = row
		touch(key)
		return
	entries[key] = {"name": shown, "first_seen": JsonStore.today()}
	touch(key)
