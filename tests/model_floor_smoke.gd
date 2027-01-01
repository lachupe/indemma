# tier: fast
extends "res://tests/test_support.gd"

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const HouseFurniture = preload("res://src/runtime/houses/house_furniture.gd")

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
	dressing()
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

func dressing() -> void:
	check(RoomProps.load_rules(), "the prop rules load: " + RoomProps.error)
	for named: bool in [false, true]:
		var map := MapCatalogue.new()
		var overlay := MapOverlay.new()
		map.index_room({"room_id": TOP, "server_id": "1002", "name": "A Dining Hall", "map_position_enu": [3, 0, 0], "fields": {"terrain": ["INDOORS"]}, "exits": {}})
		overlay.set_room_entry(TOP, {"add": [{"prop": "barrel", "origin": "reading", "evidence": "Room furnishings"},
			{"prop": "chest", "origin": "hand", "evidence": "Placed by hand"}]})
		bake_made_up(map, overlay)
		if map.layout.ground == null or map.layout.ground.land == null:
			map.layout.take_grounds({TOP: {"f": 0.0}})
		var surface: WorldSurfaceScript = WorldSurfaceScript.new()
		surface.read_sockets({"list": [], "floor": [{"id": "gem.stair", "drawn": true, "rooms": {FOOT: "on"}, "floor_of": [TOP] if named else []}]})
		map.layout.ground.land.surface = surface
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, TOP)
		check_eq(HouseFurniture.purpose(view, map).is_empty(), named, "furniture is made up only where the floor is no model's (%s)" % named)
		var laying := PropLaying.new(view, map, overlay)
		while laying.run(FrameBudget.AT_ONCE):
			pass
		check_eq(kinds_kept(laying), ["chest"] if named else ["barrel", "chest"], "on a model only the hand's props stay (%s)" % named)
		view.free()

func kinds_kept(laying: PropLaying) -> Array[String]:
	var kept: Array[String] = []
	for item: Dictionary in laying.items:
		if str(item["prop"]) in ["barrel", "chest"]:
			kept.append(str(item["prop"]))
	kept.sort()
	return kept
