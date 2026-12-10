# tier: fast
extends "res://tests/test_support.gd"

const FIXTURE: String = "res://tests/fixtures/parity/door_local.json"
const LayoutRooms = preload("res://bake/steps/layout_rooms.gd")

func _initialize() -> void:
	call_deferred("run")

func cell_of(given: Array) -> Vector3i:
	return Vector3i(int(given[0]), int(given[1]), int(given[2]))

func run() -> void:
	var fixture: Dictionary = JsonFile.read(FIXTURE)
	var rows: Array = fixture.get("rows", [])
	check(not rows.is_empty(), "The fixture has rows")
	var given: Dictionary = fixture["rooms"]
	var rooms: Dictionary = {}
	for id: String in given:
		rooms[id] = {"cell": cell_of(given[id]["cell"]), "exits": (given[id] as Dictionary).get("exits", {})}
	var map: MapCatalogue = made_up_catalogue(rooms)
	for id: String in given:
		var room: Dictionary = given[id]
		if room.has("size") or room.has("centre"):
			var centre: Array = room.get("centre", room["cell"])
			map.layout.rects.centres[id] = Vector2(float(centre[0]), float(centre[1]))
		if room.has("size"):
			map.layout.rects.sizes[id] = Vector2(float(room["size"][0]), float(room["size"][1]))
	for row: Dictionary in rows:
		var at: Vector3 = RectIndex.door_local(map.layout, str(row["room"]), int(row["side"]))
		var found: Array = [float(at.x), float(at.z)]
		check(found == row["is"], "door_local(%s, %d) is %s, the shared row says %s" % [row["room"], row["side"], found, row["is"]])
	var emitted: Dictionary = LayoutRooms.emit_of(map, RoomLook.adopt(MapOverlay.new()))["rooms"]
	for id: String in given:
		var view: Dictionary = emitted[id]
		check(view.has("own_size") == (given[id] as Dictionary).has("size") and bool(view.get("own_size", true)),
			"The layout step says room %s has a size of its own exactly when the layout holds one: %s" % [id, view.get("own_size")])
	end_test()
