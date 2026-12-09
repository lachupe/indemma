# tier: fast
extends "res://tests/test_support.gd"


var failed: bool = false

const ROOMS: Dictionary = {
	"1": {"cell": Vector3i(0, 0, 0), "terrain": "INDOORS", "exits": {"north": "2", "up": "3", "down": "4"}},
	"2": {"cell": Vector3i(0, 1, 0), "terrain": "INDOORS", "exits": {"south": "1"}},
	"3": {"cell": Vector3i(0, 0, 1), "terrain": "INDOORS", "exits": {"down": "1"}},
	"4": {"cell": Vector3i(0, 0, -1), "terrain": "INDOORS", "exits": {"up": "1"}},
}
const DEPTHS: Array[float] = [0.0, 0.0, 0.0, 0.0]

func run() -> void:
	var map: MapCatalogue = made_up_catalogue(ROOMS)
	var layout: MapLayout = map.layout
	layout.rects.centres["2"] = Vector2(0.0, 0.875)
	layout.rects.sizes["2"] = Vector2(1.0, 1.25)
	var doorways: Array[bool] = [false, true, false, false]
	var ways: Dictionary = {"up": way("up", "stairs"), "down": way("down", "ladder")}
	(ways["down"] as Dictionary)["at"] = [0.0, -5.0]
	var depths_of: Dictionary = {"up": DEPTHS, "down": DEPTHS}
	check(WayRules.crossed_rooms(layout, "1", "up", ways["up"]) == ["2"],
		"the way up's default place crosses 2, drawn over 1's north edge: %s (piece %s)" % [WayRules.crossed_rooms(layout, "1", "up", ways["up"]),
			WayRules.piece_rect(layout, "1", "up", ways["up"])])
	WayRules.clear_of_rooms(layout, "1", ways, depths_of, doorways)
	var up: Dictionary = ways["up"]
	var rect: Rect2 = WayShape.stairwell_rect("up", up)
	check(WayRules.crossed_rooms(layout, "1", "up", up).is_empty() and up.has("stepped") and RoomWays.fits(rect, DEPTHS),
		"stepped to %s: it crosses no room and fits 1 (%s, %s)" % [up.get("stepped"), WayRules.crossed_rooms(layout, "1", "up", up), rect])
	check(not rect.intersects(WayShape.stairwell_rect("down", ways["down"]).grow(RoomWays.WAY_CLEARANCE)),
		"and keeps clear of 1's way down")
	check(not (ways["down"] as Dictionary).has("stepped"), "the way down, crossing nothing, keeps its place")

	layout.rects.centres["2"] = Vector2(0.0, 0.525)
	layout.rects.sizes["2"] = Vector2(1.0, 1.95)
	var covered: Dictionary = {"up": way("up", "stairs")}
	var before: Array = (covered["up"] as Dictionary)["at"]
	WayRules.clear_of_rooms(layout, "1", covered, {"up": DEPTHS}, doorways)
	check((covered["up"] as Dictionary)["at"] == before and (covered["up"] as Dictionary).get("into_rooms") == ["2"],
		"over all of the room but a strip no slot is clear: the way keeps its place and names 2 (%s)" % [covered["up"]])

	layout.rects.centres["2"] = Vector2(0.0, 3.0)
	layout.rects.sizes["2"] = Vector2.ONE
	map.index_room({"room_id": "5", "server_id": "1005", "name": "Room 5", "map_position_enu": [1, 0, 0], "fields": {"terrain": ["FIELD"]},
		"exits": {}})
	layout.rects.centres["5"] = Vector2(0.5, 0.0)
	layout.rects.sizes["5"] = Vector2(3.0, 3.0)
	var inside: Dictionary = {"up": way("up", "stairs")}
	check(WayRules.crossed_rooms(layout, "1", "up", inside["up"]).is_empty(),
		"a room drawn inside another: the one round it is no neighbour (%s)" % [WayRules.crossed_rooms(layout, "1", "up", inside["up"])])

	layout.rects.centres["2"] = Vector2(0.0, 0.875)
	layout.rects.sizes["2"] = Vector2(1.0, 1.25)
	var hand: Dictionary = {"up": way("up", "stairs")}
	(hand["up"] as Dictionary)["placed_by"] = "hand"
	WayRules.clear_of_rooms(layout, "1", hand, {"up": DEPTHS}, doorways)
	check(not (hand["up"] as Dictionary).has("stepped") and not (hand["up"] as Dictionary).has("into_rooms"), "a hand's place never moves")
	print("Way piece rooms smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

static func way(direction: String, kind: String) -> Dictionary:
	var anchor: Dictionary = (WayShape.EXITS[direction] as Dictionary).duplicate(true)
	anchor["way"] = kind
	anchor["size"] = [WayShape.size_of({"way": kind}).x, WayShape.size_of({"way": kind}).y]
	anchor["placed_by"] = "default"
	return anchor
