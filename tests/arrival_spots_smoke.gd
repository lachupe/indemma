# tier: fast
extends "res://tests/test_support.gd"

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

var failed: bool = false

func run() -> void:
	for side: int in range(Grid.SIDES.size()):
		var step: Vector3i = Grid.OFFSETS[side]
		var along := Vector2(1.0, 3.0) if step.y != 0 else Vector2(3.0, 1.0)
		check(Walker.along_long_room(along, side), "Either end of a long room shares its stand")
		check(not Walker.along_long_room(Vector2(along.y, along.x), side), "Side entries keep their crossing")
		check(not Walker.along_long_room(Vector2.ONE, side), "One cell keeps its own approach")
		check(not Walker.along_long_room(Vector2(3.0, 3.0), side), "A square hall has no long axis")
	var rim: Array = []
	for k: int in range(PlateRim.BEARINGS):
		rim.append(2.0)
	var entry: Dictionary = {"rim": rim, "c": [189.4375, -68.9375], "middle": [189.5, -69.0]}
	var plate: Dictionary = PlateRim.plate_from(entry, Vector2(189.0, -69.0))
	check((plate["c"] as Vector2).is_equal_approx(Vector2(-1.0, 1.0)), "The plate's centre is read from the room's middle: %s" % plate["c"])
	var spot: Vector2 = PlateRim.clip_slot(plate, Vector2.ZERO)
	check(RoomGround.holds(plate, spot, PlateRim.PROP_RADIUS), "The stand spot lies on the plate: %s" % spot)
	var plain: Dictionary = PlateRim.plate_from({"rim": rim, "c": [12.25, 3.0]}, Vector2(12.0, 3.0))
	check((plain["c"] as Vector2).is_equal_approx(Vector2(4.0, 0.0)), "Without the bake's middle, from the layout's centre: %s" % plain["c"])
	check((PlateRim.plate_from({}, Vector2.ZERO)["c"] as Vector2) == Vector2.ZERO, "No entry: the stub plate at the middle")

	var small: Dictionary = PlateRim.plate_from({"rim": rim.map(func(_r: Variant) -> float: return 1.0), "c": [0.0, 0.0]}, Vector2.ZERO)
	var kept: Array[Rect2] = [Rect2(-1.0, -1.0, 2.0, 2.0)]
	var clear: Vector2 = RoomSpots.clear_of_ways(Vector2.ZERO, small, kept)
	check(RoomSpots.spot_clear(clear, kept), "A plate too small for a clear spot: the spot keeps off the way's floor, at %s" % clear)
	check(clear.length() < Grid.SIZE * 0.5, "and stays in the room: %s" % clear)

	var route := PackedVector3Array([Vector3(-6.0, 0.0, 0.0), Vector3(6.0, 0.0, 0.0)])
	var narrow: Array[Rect2] = RoomSpots.route_kept({"ground_route": route, "ground_way": {}})
	var wide: Array[Rect2] = RoomSpots.route_kept({"ground_route": route, "ground_way": {"model": "stair_marble"}})
	check(narrow.size() == 1 and narrow[0].size.y < WayShape.model_widest(), "A plain piece keeps its own width clear: %s" % [narrow])
	check(wide.size() == 1 and wide[0].size.y >= WayShape.model_widest(), "A hand's stair model keeps its widest clear: %s" % [wide])

	var away: Vector3 = RoomArea.walked_in(null, {}, "1", Vector3(0.0, 0.0, -3.0))
	check(away.is_equal_approx(Vector3(0.0, 0.0, -3.0)), "With no land holding it and no way, it stands where it walked: %s" % away)
	var places: Dictionary = {"exit:up": {"at": [0.0, 0.0], "facing": 0.0}}
	var walked: Vector3 = RoomArea.walked_in(null, places, "1", Vector3(0.0, 0.0, -0.5))
	check(RoomSpots.spot_clear(Vector2(walked.x, -walked.z), RoomSpots.ways_kept(places, ["up", "down"])),
		"A body walking in onto a way's floor stops off it: %s" % walked)

	var map := MapCatalogue.new()
	for room: Array in [["1", Vector3i(0, 0, 0), {"down": "2"}], ["2", Vector3i(0, -1, 0), {"north": "1", "up": "3"}],
			["3", Vector3i(1, 0, 0), {"down": "2"}], ["4", Vector3i(0, -2, 0), {"up": "2"}]]:
		var built: Dictionary = {}
		for direction: String in room[2]:
			built[direction] = {"flags": ["EXIT"], "outgoing": [str(room[2][direction])], "door_name": "", "door_flags": [], "fields": {}}
		var cell: Vector3i = room[1]
		map.index_room({"room_id": room[0], "server_id": "", "name": room[0], "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
			"fields": {"terrain": ["FIELD"]}, "exits": built})
	check(FarWays.way_back(map, "1", "down", "2") == "north", "Down to a room whose way up leads elsewhere: in by the side that leads back")
	check(FarWays.way_back(map, "3", "down", "2") == "up", "Down to a room whose way up leads back: out of that way")
	check(FarWays.way_back(map, "2", "north", "1") == "south", "A step along a side keeps the opposite side")
	var stair: Array[AABB] = [AABB(Vector3(-1.0, 0.0, -1.0), Vector3(2.0, 2.0, 2.0))]
	check(not StandClear.is_free(stair, Vector3(0.5, 0.0, 0.0)), "A body in a stair model's box is not free")
	check(StandClear.is_free(stair, Vector3(2.0, 0.0, 0.0)), "A body a width off it is")
	check(StandClear.is_free([AABB(Vector3(-1.0, 0.0, -1.0), Vector3(2.0, 0.1, 2.0))] as Array[AABB], Vector3(0.0, 0.0, 0.0)), "A flat lid under the feet band is no solid")
	check(StandClear.is_free([AABB(Vector3(-3.0, -6.0, -8.0), Vector3(6.0, 7.2, 16.0))] as Array[AABB], Vector3(0.0, 0.0, 0.0)),
		"A bridge model's box, reaching down under the deck the body stands on, is no solid (MAPEDIT.1147)")
	var alley := MapRoomView.new()
	root.add_child(alley)
	var curb := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(16, 0.4, 12.98)
	curb.mesh = shape
	curb.position.y = 0.15
	curb.set_meta(StandClear.WALKABLE, true)
	alley.add_child(curb)
	check(StandClear.clear(alley, Vector3.ZERO) == Vector3.ZERO, "Paired curbs leave the street centre clear")
	curb.remove_meta(StandClear.WALKABLE)
	alley.remove_meta(StandClear.META)
	check(not StandClear.solids(alley).is_empty(), "An actual solid of the same size still blocks standing")
	alley.free()
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [], "floor": [{"id": "gem.over", "drawn": true, "rooms": {"31": "on"}, "over": ["32"]},
		{"id": "gem.plain", "drawn": true, "rooms": {"33": "on"}}]})
	check(surface.floor_solids_of("31").size() == 1 and surface.floor_solids_of("32").size() == 1, "a model over other rooms is solid in its own and in them")
	check(surface.floor_solids_of("33").is_empty() and surface.floor_gems_of("32").is_empty(), "a row without `over` adds no solid, and a room stood over draws no model")
	check(StandClear.footprint({"piece": "", "size": [4.0, 2.0]}) == [[-2.0, -1.0, 2.0, 1.0]], "with no solid boxes of its own the model's size is its footprint")
	var rock: Array = StandClear.footprint({"piece": "gem_carrock", "size": [4.0, 2.0]})
	check(rock.size() == 8 and rock.all(func(part: Array) -> bool: return part.size() == 4), "a piece's own solid boxes are its footprint: %s" % [rock])
	var river := MapRoomView.new()
	root.add_child(river)
	river.position = Vector3(-16.0, -1.5, 0.0)
	river.set_meta(StandClear.MODELS, [AABB(Vector3(-2.0, 3.0, -10.0), Vector3(19.0, 1.0, 19.0))] as Array[AABB])
	var moved: Vector3 = StandClear.clear(river, river.position)
	check(not moved.is_equal_approx(river.position) and StandClear.is_free(StandClear.solids(river), moved),
		"A body in the footprint of a model from the next room is moved out, however wide the model and high its box: %s" % moved)
	for height: float in [-8.0, 0.0, 30.0]:
		check(not StandClear.is_free(StandClear.models(river), Vector3(-16.0, height, 0.0)), "The footprint is solid at height %s" % height)
	river.free()
	check_model_over_rooms()
	end_test(1 if failed else 0)

func check_model_over_rooms() -> void:
	var made := MapCatalogue.new()
	for room: Array in [["51", Vector3i(0, -1, 0)], ["52", Vector3i(0, 0, 0)], ["53", Vector3i(1, 0, 0)]]:
		var cell: Vector3i = room[1]
		made.index_room({"room_id": room[0], "server_id": "", "name": room[0], "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
			"fields": {"terrain": ["FIELD"]}, "exits": {}})
	made.layout = MapLayout.new(made)
	made.layout.take_grounds({"51": {"s": 1.0}, "52": {"s": 1.0}, "53": {"s": 1.0}})
	made.layout.rects.centres["52"] = Vector2(0.25, 0.0)
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [], "floor": [{"id": "gem.made", "drawn": true, "rooms": {"52": "on"}, "over": ["51"],
		"piece": "", "size": [4.0, 8.0], "at": [3.0, -10.0], "turn": 270.0, "scale": 1.0, "sink": 0.0}]})
	made.layout.ground.land.surface = surface
	var window := MapWindow.new()
	window.catalogue = made
	var views: Dictionary[String, MapRoomView] = {}
	for id: String in ["51", "52", "53"]:
		var view: MapRoomView = window.make_view(id, made.layout.frame_of(id))
		window.remove_child(view)
		root.add_child(view)
		views[id] = view
	var footprint := AABB(Vector3(-1.0, 0.0, 8.0), Vector3(8.0, 0.0, 4.0))
	for id: String in ["51", "52"]:
		var boxes: Array[AABB] = StandClear.models(views[id])
		check(boxes.size() == 1 and Vector2(boxes[0].position.x, boxes[0].position.z).is_equal_approx(Vector2(footprint.position.x, footprint.position.z))
			and Vector2(boxes[0].size.x, boxes[0].size.z).is_equal_approx(Vector2(footprint.size.x, footprint.size.z)),
			"room %s holds the model's footprint where the model stands: %s" % [id, boxes])
	var inside := Vector3(5.0, 0.0, 10.0)
	var outside := Vector3(5.0, 0.0, 6.0)
	var moved: Vector3 = StandClear.clear(views["51"], inside)
	check(not moved.is_equal_approx(inside) and StandClear.is_free(StandClear.models(views["51"]), moved),
		"in a room the model stands over, a body inside it is moved out: %s" % moved)
	check(StandClear.clear(views["51"], outside) == outside, "a body beside the model keeps its spot")
	check(StandClear.models(views["53"]).is_empty() and StandClear.clear(views["53"], inside) == inside, "a room not named keeps its spot")
	var occupants := RoomOccupants.new()
	occupants.ground_view = views["51"]
	var no_points: Array[Vector3] = []
	var floor_pass := RoomOccupantsFloor.FloorPass.new(occupants, no_points)
	floor_pass.view = null
	check(not RoomOccupantsFloor.clear_floor(occupants, inside, floor_pass), "the crowd's floor inside the model is not clear")
	check(RoomOccupantsFloor.clear_floor(occupants, outside, floor_pass), "the crowd's floor beside it is")
	occupants.free()
	for id: String in views:
		views[id].free()
	window.free()
