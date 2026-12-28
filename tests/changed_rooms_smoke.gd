# tier: fast
extends "res://tests/test_support.gd"

const TEXT: String = "The lowest level of Khazad-dûm begins here,\nwhere the houses give way to business.\n"
var store: ChangedRooms = null
var table: RoomTable = null
var told: Array[Array] = []

func _initialize() -> void:
	call_deferred("run")

func info(changes: Dictionary = {}) -> Dictionary:
	var payload: Dictionary = {"id": 77.0, "name": "Kizdin Crafts", "desc": TEXT, "area": "the Blue Mountains",
		"environment": "building", "exits": {"n": {"id": 78.0}}}
	payload.merge(changes, true)
	return payload

func entry_after(changes: Dictionary) -> Dictionary:
	store.entries.clear()
	store.compare(table, info(changes))
	var kept: Dictionary = store.entries.get("mume:%d" % int(info(changes)["id"]), {})
	check(kept.is_empty() or kept.size() == 5, "every field is kept, said or empty, so that a later save mixes nothing: %s" % [kept])
	var said: Dictionary = {}
	for field: String in kept:
		if not kept[field].is_empty():
			said[field] = kept[field]
	return said

func run() -> void:
	var map := MapCatalogue.new()
	table = map.room_table
	table.add({"room_id": "1", "server_id": "77", "name": "Kizdin Crafts", "attributes": {"id": "1"},
		"fields": {"area": ["the Blue Mountains"], "terrain": ["INDOORS"], "description": [TEXT]}, "exits": {}, "map_position_enu": [0, 0, 0]})
	store = ChangedRooms.new()
	store.persist = false
	store.local_path = "user://changed-rooms-smoke-%d.json" % OS.get_process_id()
	root.add_child(store)
	store.learned.connect(func(key: String, entry: Dictionary) -> void: told.append([key, entry]))
	check(table.by_server("77") == "1" and table.field("1", "description") == TEXT, "the small map holds the room")
	check(entry_after({}).is_empty(), "the map's own room is no change")
	for changes: Dictionary in [{"desc": TEXT.replace("û", "u")}, {"desc": TEXT.replace("\n", " ") + " "},
			{"desc": TEXT.replace("\n", "\r\n")}, {"desc": TEXT.replace("û", "u\u0302").replace(" of ", "\u00a0of ")}, {"exits": {}}, {"name": "", "desc": "It is dark."}, {"name": null, "desc": null},
			{"desc": ""}, {"environment": "somewhere new"}, {"id": 0.0}]:
		check(entry_after(changes).is_empty(), "no change: %s" % [changes])
	check(entry_after({"name": "Kizdin's Crafts"}) == {"name": "Kizdin's Crafts"}, "a new name, alone")
	check(entry_after({"environment": "city"}) == {"terrain": "CITY"}, "a new terrain, in the map's word")
	check(entry_after({"area": "Moria", "exits": {}}) == {"area": "Moria"}, "a new area, never an exit")
	check(entry_after({"desc": "Rubble."}) == {"description": "Rubble."}, "a new description")
	var missing: Dictionary = entry_after({"id": 90.0})
	check(missing.size() == 5 and missing["exits"] == {"n": 78}, "a room the map lacks is kept whole: %s" % [missing])
	store.entries.clear()
	store.catalogue = func() -> MapCatalogue: return map
	store.receive(Protocol.ROOM_INFO, info({"name": "Ruin"}))
	check(store.entries.is_empty(), "without consent nothing is kept")
	store.set_allowed(true)
	store.receive(Protocol.ROOM_INFO, info({"name": "Ruin", "desc": "Ash."}))
	check(store.save_file() == OK, "saved")
	told.clear()
	store.compare(table, info({"name": "Ruin"}))
	store.compare(table, info({"name": "Ruin"}))
	check(store.save_file() == OK, "saved")
	store.compare(table, info())
	store.compare(table, info({"name": "Ruin"}))
	store.save_file()
	var of_room: Array = told.filter(func(one: Array) -> bool: return one[0] == "mume:77")
	check(of_room == [["mume:77", {"name": "Ruin", "description": "", "area": "", "terrain": "", "exits": {}}]], "told once, the new content alone: %s" % [told])
	store.entries.clear()
	store.catalogue = func() -> MapCatalogue: return null
	store.receive(Protocol.ROOM_INFO, info({"name": "Other"}))
	check(store.entries.is_empty(), "without a map nothing is compared")
	DirAccess.remove_absolute(store.own_file())
	store.queue_free()
	await settle(2)
	print("changed rooms smoke done")
	end_test(0)
