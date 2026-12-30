# tier: fast
extends "res://tests/test_support.gd"

const HUT: StringName = &"space:hut"
const MODEL_WALL: String = "model:space:hut"

class PlotSides extends SidePieces:
	func _init(edge: String, outside: String, inside: String) -> void:
		loaded = true
		edges = [edge]
		edge_index = {edge: 0}
		closed = PackedByteArray([1])
		_walls = PackedInt32Array([-1])
		room_a = PackedStringArray([outside])
		room_b = PackedStringArray([inside])
		inside_only = {edge: ["back", "front"]}
		_lit.resize(1)

	func key_of(_ways: BakedEdges, id: String, side: int) -> String:
		return edges[0] if "%s:%s" % [id, Grid.SIDES[side]] in edges[0].split("|") else ""

func _initialize() -> void: call_deferred("run")

func face(room: String, dir: String, wall: String, cover: String) -> Dictionary:
	return {"room": room, "frame": "", "dir": dir, "exit": true, "wall": wall, "secret": true, "covered": true,
		"cover": {"of": cover, "family": "worked", "kit": "", "reach": [0.5, 0.5]},
		"window": {"at": [0.0, 8.0 if dir == "north" else -8.0], "width": 1.4, "height": 2.4, "depth": 0.6}}

func way_row(outside: String, inside: String) -> Dictionary:
	return {"key": "%s:north|%s:south" % [inside, outside], "kind": "door", "states": ["open", "closed"], "drawer": WayObject.DRAWER,
		"frame": {"kind": WayObject.FREE_FRAME, "size": [1.4, 2.4]},
		"leaf": {"kind": "plank", "material": "timber", "file": "", "hinge": "b", "pivot": "left", "size": [1.4, 2.4]},
		"faces": {"a": face(outside, "south", MODEL_WALL, "leaf"), "b": face(inside, "north", "kit", "kit")}}

func house(row: Dictionary) -> MapCatalogue:
	var map := MapCatalogue.new()
	var cells := {"out": [0, 1], "yard": [1, 1], "back": [0, 0], "front": [1, 0]}
	var looks: Dictionary = {}
	for id: String in cells:
		var cell: Array = cells[id]
		map.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [cell[0], cell[1], 0],
			"fields": {}, "exits": {}})
		looks[id] = {"house_stands": true} if id == "front" else {}
	BakedFixture.room_rows(map, looks)
	map.layout.frames.spaces[HUT] = {"members": ["back", "front"]}
	for id: String in ["back", "front"]:
		map.layout.frames.frame_of[id] = HUT
	var faces := TypedRead.dict(row, "faces")
	var edges := BakedEdges.new()
	edges.bake_pieces = PlotSides.new(str(row["key"]), str(faces["a"]["room"]), str(faces["b"]["room"]))
	map.set_meta(BakedEdges.HELD, edges)
	var file := WayRecords.new()
	file.found = true
	file.side_rows = {row["key"]: row}
	map.set_meta(&"way_records", file)
	return map

func seen_from(outside: String, inside: String, rooms: Array[String]) -> Array[bool]:
	var row := way_row(outside, inside)
	var map := house(row)
	var view := MapRoomView.new()
	view.id = outside
	view._catalogue = map
	view.room_build = RoomBuild.new(map, null)
	root.add_child(view)
	var holder := Node3D.new()
	holder.name = WayObject.HOLDER
	view.add_child(holder)
	var way := WayObject.make(row, "a")
	var out: Array[bool] = []
	check(way != null, "%s: the face on the house's wall hangs a leaf" % [row["key"]])
	if way != null:
		holder.add_child(way)
		InsideOnly.tag_leaves(view, Grid.SIDES.find("south"))
		for room: String in rooms:
			InsideOnly.follow(self, room)
			out.append(way.visible)
	view.free()
	return out

func run() -> void:
	var off_model := seen_from("out", "back", ["out", "back"])
	check_eq(off_model, [false, true] as Array[bool], "beside a room the house's model does not stand on, a leaf goes with its wall: unseen outside, seen inside")
	var on_model := seen_from("yard", "front", ["yard", "front"])
	check_eq(on_model, [true, true] as Array[bool], "on the room the model stands on, the leaf is seen from outside and inside")
	end_test()
