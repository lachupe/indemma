# tier: fast
extends "res://tests/test_support.gd"

const HUT: StringName = &"space:hut"
const MODEL_WALL: String = "model:space:hut"

class HouseWalls extends RoomBuild:
	func inside_only(_id: String, _side: int) -> PackedStringArray:
		return PackedStringArray(["back", "front"])

	func wall_rooms(_id: String, _side: int) -> PackedStringArray:
		return PackedStringArray()

class HouseView extends MapRoomView:
	var map: MapCatalogue

	func catalogue_of() -> MapCatalogue:
		return map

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

func house() -> MapCatalogue:
	var map := MapCatalogue.new()
	var cells := {"out": [0, 1], "yard": [1, 1], "back": [0, 0], "front": [1, 0]}
	for id: String in cells:
		var cell: Array = cells[id]
		map.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [cell[0], cell[1], 0],
			"fields": {}, "exits": {}})
	BakedFixture.room_rows(map, {"out": {}, "yard": {}, "back": {}, "front": {}})
	map.layout.buildings = {"keys": {"back": "hut", "front": "hut"},
		"clusters": {"hut": {"roof": {"house": {"rooms": ["back", "front"], "house_stands": ["front"]}}}}}
	map.layout.frames.spaces[HUT] = {"members": ["back", "front"]}
	for id: String in ["back", "front"]:
		map.layout.frames.frame_of[id] = HUT
	map.set_meta(BakedEdges.HELD, BakedEdges.new())
	return map

func seen_from(outside: String, inside: String, rooms: Array[String]) -> Array[bool]:
	var row := way_row(outside, inside)
	var map := house()
	var view := HouseView.new()
	view.map = map
	view.id = inside
	view.room_build = HouseWalls.new(map, null)
	root.add_child(view)
	var holder := Node3D.new()
	holder.name = WayObject.HOLDER
	view.add_child(holder)
	var way := WayObject.make(row, "b")
	var out: Array[bool] = []
	check(way != null, "%s: the face inside the house's wall hangs a leaf" % [row["key"]])
	if way != null:
		holder.add_child(way)
		InsideOnly.tag_leaves(view, Grid.SIDES.find("north"))
		for room: String in rooms:
			InsideOnly.follow(self, room)
			out.append(way.visible)
	view.free()
	return out

func two_models_beside_one_of_them() -> void:
	var map := house()
	map.layout.buildings["keys"]["yard"] = "shed"
	map.layout.buildings["clusters"]["shed"] = {"roof": {"house": {"rooms": ["yard"], "house_stands": ["yard"]}}}
	map.layout.frames.spaces[&"space:shed"] = {"members": ["yard"]}
	var row := way_row("yard", "back")
	row["faces"]["b"]["wall"] = "model:space:shed"
	check(not InsideOnly.stands_elsewhere(map, row), "a leaf between two model houses is not hidden while one of them stands beside it")

func run() -> void:
	var off_model := seen_from("out", "back", ["out", "back"])
	check_eq(off_model, [false, true] as Array[bool], "beside a room the house's model does not stand on, a leaf goes with its wall: unseen outside, seen inside")
	var on_model := seen_from("yard", "front", ["yard", "front"])
	check_eq(on_model, [true, true] as Array[bool], "on the room the model stands on, the leaf is seen from outside and inside")
	two_models_beside_one_of_them()
	end_test()
