# tier: fast
extends "res://tests/test_support.gd"

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

const FOOT: String = "1"
const TOP: String = "2"
const NEIGHBOUR: String = "3"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var plain: MapCatalogue = made_map([])
	var stair: Dictionary = {"id": "gem.stair", "drawn": true, "rooms": {FOOT: "on"}, "over": [NEIGHBOUR]}
	for id: String in [FOOT, TOP, NEIGHBOUR] as Array[String]:
		check(floor_of(plain, id).laid and floor_of(plain, id).dressed, "without a model room %s has its own floor and dressing" % id)
		check(floor_of(made_map([stair]), id).laid, "a model that says nothing of floors leaves room %s its own" % id)
		check(floor_of(made_map([stair.merged({"floor_of": [TOP], "drawn": false}, true)]), id).laid, "a model that is not drawn is no floor of room %s" % id)
	var made: MapCatalogue = made_map([stair.merged({"floor_of": [TOP]})])
	var top: RoomFloor = floor_of(made, TOP)
	check(not top.laid and not top.dressed and top.input.is_empty(), "the room whose floor the model is has no second one, and nothing strewn on it")
	for id: String in [FOOT, NEIGHBOUR] as Array[String]:
		check(floor_of(made, id).laid and floor_of(made, id).dressed, "room %s keeps its floor and dressing" % id)
		check_eq(floor_of(made, id).input, floor_of(plain, id).input, "and room %s's floor is the same as before" % id)
	made.layout.ground.land.surface.read_sockets({"list": [], "floor": []})
	check(floor_of(made, TOP).laid, "with the model gone the room has its own floor again")
	print("Model floor smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func floor_of(map: MapCatalogue, id: String) -> RoomFloor:
	return RoomFloor.of(map, null, id, WayKnowledge.new())

func made_map(models: Array) -> MapCatalogue:
	var map := made_up_catalogue({FOOT: {}, TOP: {"cell": Vector3i(0, 0, 1)}, NEIGHBOUR: {"cell": Vector3i(1, 0, 0)}})
	BakedFixture.room_rows(map, {FOOT: {}, TOP: {}, NEIGHBOUR: {}})
	map.layout.take_grounds({FOOT: {"f": 0.0}, TOP: {"f": 4.6}, NEIGHBOUR: {"f": 0.0}})
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [], "floor": models})
	map.layout.ground.land.surface = surface
	return map
