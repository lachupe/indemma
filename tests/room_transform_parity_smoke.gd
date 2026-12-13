# tier: fast
extends "res://tests/test_support.gd"

const FIXTURE: String = "res://tests/fixtures/parity/room_transform.json"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func transform_of(numbers: Array) -> Transform3D:
	var n: Array[float] = []
	for value: Variant in numbers:
		n.append(float(value))
	return Transform3D(Basis(Vector3(n[0], n[3], n[6]), Vector3(n[1], n[4], n[7]), Vector3(n[2], n[5], n[8])), Vector3(n[9], n[10], n[11]))

func layout_of(rows: Dictionary) -> MapLayout:
	var layout: MapLayout = MapCatalogue.new().layout
	var spaces: Dictionary = rows.get("spaces", {})
	for space: String in spaces:
		var record: Dictionary = spaces[space]
		layout.frames.spaces[StringName(space)] = {"id": StringName(space), "parent": StringName(str(record["parent"])), "open": bool(record["open"]),
			"display": "portal", "transform": transform_of(record["transform"])}
	var chain: Dictionary = rows.get("chain", {})
	for space: String in chain:
		layout.frames.chain[StringName(space)] = transform_of(chain[space])
	var rooms: Dictionary = rows.get("rooms", {})
	for id: String in rooms:
		var room: Dictionary = rooms[id]
		var cell: Array = room["cell"]
		layout.frames.frame_of[id] = StringName(str(room["frame"]))
		layout.places.local[id] = Vector3i(int(cell[0]), int(cell[1]), int(cell[2]))
		if room.has("size"):
			layout.rects.sizes[id] = Vector2(float(room["size"][0]), float(room["size"][1]))
		if room.has("centre"):
			layout.rects.centres[id] = Vector2(float(room["centre"][0]), float(room["centre"][1]))
		if room.has("lift"):
			layout.lifted.lifts[id] = float(room["lift"])
	return layout

func run() -> void:
	var rows: Dictionary = JsonFile.read(FIXTURE)
	var asks: Array = rows.get("asks", [])
	check(not asks.is_empty(), "The fixture has rows")
	var layout: MapLayout = layout_of(rows)
	for ask: Dictionary in asks:
		var origin: Array = ask["origin"]
		var placed: Transform3D = RectIndex.room_transform(layout, str(ask["room"]), StringName(str(ask["active"])),
			Vector3i(int(origin[0]), int(origin[1]), int(origin[2])))
		check_eq(placed, transform_of(ask["transform"]), "room %s in %s from %s" % [ask["room"], ask["active"], origin])
	print("Room transform parity smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
