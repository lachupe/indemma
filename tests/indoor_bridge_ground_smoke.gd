# tier: fast
extends "res://tests/test_support.gd"

# FIX.1631, the user, 2026-12-24: the ground below a bridge "is unnecessary in indoor instances, unless specified other
# way around (by descs for example)". A dry deck underground has no ground of its own; one the bridge catalogue gives a
# `below`, and one out of doors or under a mere roof, keep theirs.

const NAMED: String = "14514527"

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	var rooms: Array[Array] = [["1", "1001", "TUNNEL"], ["2", NAMED, "TUNNEL"], ["3", "1003", "FIELD"], ["4", "1004", "INDOORS"]]
	for row: Array in rooms:
		map.index_room({"room_id": row[0], "server_id": row[1], "name": "Bridge " + str(row[0]), "map_position_enu": [3 * int(str(row[0])), 0, 0],
			"fields": {"terrain": [row[2]]}, "exits": {}})
		overlay.set_room_entry(str(row[0]), {"add": ["bridge:stone@north"]})
	bake_made_up(map, overlay)
	check(not str(RoomFloor.bridge_row("mume:" + NAMED).get("below", "")).is_empty(), "The catalogue names what lies below %s" % NAMED)
	check_eq(laid(map, overlay, "1"), false, "A dry deck underground has no ground below it")
	check_eq(laid(map, overlay, "2"), true, "A deck underground whose words name what lies below keeps its ground")
	check_eq(laid(map, overlay, "3"), true, "A dry deck out of doors keeps its ground")
	check_eq(laid(map, overlay, "4"), true, "A dry deck under a roof, not underground, keeps its ground")
	end_test(1 if failed else 0)

func laid(map: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	var floor_of: RoomFloor = RoomFloor.of(map, overlay, id, DiscoveryPolicy.of(map))
	check(floor_of.bridge, "Room %s is a bridge room" % id)
	check_eq(RoomFloor.bridge_bed(map, id), RoomFloor.Bed.DRY, "Room %s has no known water below" % id)
	return floor_of.laid
