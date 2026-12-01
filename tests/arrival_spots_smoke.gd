# tier: fast
extends "res://tests/test_support.gd"

# Where the body stands on arriving in a room (Walker.spot_in_room(), the user's MAPEDIT.738 "lands almost in the air, at the very
# edge", 881 "mgoto drops you almost off the east cliff", 934 "when coming down from above, the char lands exactly IN the tree"), on
# made-up plates and ways:
#   - a plate's centre is measured from the room's middle, the centre of its rectangle (the bake's `middle`), never from the integer
#     cell: a room put between cells reads its plate where the bake laid it (RoomGround.plate_from());
#   - a stand spot keeps off the floor a way takes even where its plate is too small to hold it clear: then off the plate
#     (RoomLayout.clear_of_ways());
#   - a hand's stair model, laid up to GroundWays.MODEL_WIDEST wide, keeps that much floor clear, not a plain piece's width
#     (RoomLayout.route_kept());
#   - a body walking in stands on the plate and off the ways' floor where the land it walked to drops off the floor (RoomArea.walked_in()).

var failed: bool = false

func run() -> void:
	var rim: Array = []
	for k: int in range(PlateRim.BEARINGS):
		rim.append(2.0)
	# A room a hand put half a cell east of its cell: its plate laid at its middle less a sixteenth of a cell.
	var entry: Dictionary = {"rim": rim, "c": [189.4375, -68.9375], "middle": [189.5, -69.0]}
	var plate: Dictionary = RoomGround.plate_from(entry, Vector2(189.0, -69.0))
	check((plate["c"] as Vector2).is_equal_approx(Vector2(-1.0, 1.0)), "The plate's centre is read from the room's middle: %s" % plate["c"])
	var spot: Vector2 = RoomGround.clip_slot(plate, Vector2.ZERO)
	check(RoomGround.holds(plate, spot, RoomGround.PROP_RADIUS), "The stand spot lies on the plate: %s" % spot)
	var plain: Dictionary = RoomGround.plate_from({"rim": rim, "c": [12.25, 3.0]}, Vector2(12.0, 3.0))
	check((plain["c"] as Vector2).is_equal_approx(Vector2(4.0, 0.0)), "Without the bake's middle, from the layout's centre: %s" % plain["c"])
	check((RoomGround.plate_from({}, Vector2.ZERO)["c"] as Vector2) == Vector2.ZERO, "No entry: the stub plate at the middle")

	# A plate of radius 1 with a way standing at its middle: no clear spot on it, so the nearest clear one of the room.
	var small: Dictionary = RoomGround.plate_from({"rim": rim.map(func(_r: Variant) -> float: return 1.0), "c": [0.0, 0.0]}, Vector2.ZERO)
	var kept: Array[Rect2] = [Rect2(-1.0, -1.0, 2.0, 2.0)]
	var clear: Vector2 = RoomLayout.clear_of_ways(Vector2.ZERO, small, kept)
	check(RoomLayout.spot_clear(clear, kept), "A plate too small for a clear spot: the spot keeps off the way's floor, at %s" % clear)
	check(clear.length() < Grid.SIZE * 0.5, "and stays in the room: %s" % clear)

	# A way over the ground across the room's middle, east to west: a plain piece's floor, and a hand's model's.
	var route := PackedVector3Array([Vector3(-6.0, 0.0, 0.0), Vector3(6.0, 0.0, 0.0)])
	var narrow: Array[Rect2] = RoomLayout.route_kept({"ground_route": route, "ground_way": {}})
	var wide: Array[Rect2] = RoomLayout.route_kept({"ground_route": route, "ground_way": {"model": "stair_marble"}})
	check(narrow.size() == 1 and narrow[0].size.y < GroundWays.MODEL_WIDEST, "A plain piece keeps its own width clear: %s" % [narrow])
	check(wide.size() == 1 and wide[0].size.y >= GroundWays.MODEL_WIDEST, "A hand's stair model keeps its widest clear: %s" % [wide])

	# With no land holding the room (no layout here) and no way, a body walking in stands where it walked (a road's walk-in keeps its
	# line: roads_smoke); a way's floor it walked onto it always leaves (RoomArea.walked_in(); the plate only where the land drops).
	var away: Vector3 = RoomArea.walked_in(null, {}, "1", Vector3(0.0, 0.0, -3.0))
	check(away.is_equal_approx(Vector3(0.0, 0.0, -3.0)), "With no land holding it and no way, it stands where it walked: %s" % away)
	var places: Dictionary = {"exit:up": {"at": [0.0, 0.0], "facing": 0.0}}
	var walked: Vector3 = RoomArea.walked_in(null, places, "1", Vector3(0.0, 0.0, -0.5))
	check(RoomLayout.spot_clear(Vector2(walked.x, -walked.z), RoomLayout.ways_kept(places, ["up", "down"])),
		"A body walking in onto a way's floor stops off it: %s" % walked)

	# A way down to a room beside, whose way up leads elsewhere and whose north side leads back (MAPEDIT.924: 4732 down to
	# 17756, whose up is 4733): the body comes in by that side, not out of the other way.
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
	# A spot inside a drawn solid (a stair model, a bush) is not free; over it or under its foot band it is (StandClear.is_free()).
	var stair: Array[AABB] = [AABB(Vector3(-1.0, 0.0, -1.0), Vector3(2.0, 2.0, 2.0))]
	check(not StandClear.is_free(stair, Vector3(0.5, 0.0, 0.0)), "A body in a stair model's box is not free")
	check(StandClear.is_free(stair, Vector3(2.0, 0.0, 0.0)), "A body a width off it is")
	check(StandClear.is_free([AABB(Vector3(-1.0, 0.0, -1.0), Vector3(2.0, 0.1, 2.0))] as Array[AABB], Vector3(0.0, 0.0, 0.0)), "A flat lid under the feet band is no solid")
	check(StandClear.is_free([AABB(Vector3(-3.0, -6.0, -8.0), Vector3(6.0, 7.2, 16.0))] as Array[AABB], Vector3(0.0, 0.0, 0.0)),
		"A bridge model's box, reaching down under the deck the body stands on, is no solid (MAPEDIT.1147)")
	end_test(1 if failed else 0)
