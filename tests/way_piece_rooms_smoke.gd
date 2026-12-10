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
	stacked_rooms()
	print("Way piece rooms smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

const STACKS: Dictionary = {
	"10": {"cell": Vector3i(5, 5, 0), "terrain": "INDOORS", "exits": {"up": "11"}},
	"11": {"cell": Vector3i(5, 5, 1), "terrain": "INDOORS", "exits": {"down": "10"}},
	"12": {"cell": Vector3i(8, 8, 1), "terrain": "INDOORS", "exits": {"down": "13"}},
	"13": {"cell": Vector3i(8, 8, 0), "terrain": "INDOORS", "exits": {}},
}
const PARTS: Dictionary = {
	"the south half": [Vector2(5.0, 4.75), Vector2(1.0, 0.5)],
	"the north half": [Vector2(5.0, 5.25), Vector2(1.0, 0.5)],
	"the east half": [Vector2(5.25, 5.0), Vector2(0.5, 1.0)],
	"the west half": [Vector2(4.75, 5.0), Vector2(0.5, 1.0)],
	"the whole cell": [Vector2(5.0, 5.0), Vector2.ONE],
}

func stacked_rooms() -> void:
	var half: float = Grid.SIZE / 2.0
	for part: String in PARTS:
		var map: MapCatalogue = made_up_catalogue(STACKS)
		var overlay: MapOverlay = RoomLook.adopt(MapOverlay.new())
		var layout: MapLayout = map.layout
		layout.rects.centres["11"] = PARTS[part][0]
		layout.rects.sizes["11"] = PARTS[part][1]
		var cache: Dictionary = {}
		var up: Dictionary = WayRules.placed_own(map, overlay, "10", [], cache, layout).get("up", {})
		var down: Dictionary = WayRules.placed_own(map, overlay, "11", [], cache, layout).get("down", {})
		var at: Array = down.get("at", [INF, INF])
		check(absf(float(at[0])) <= half and absf(float(at[1])) <= half,
			"a way down to the room under %s of its cell stands on its own floor (%s)" % [part, at])
		var frame: StringName = layout.frame_of("10")
		var origin: Vector3i = layout.cell_of("10")
		var foot: Vector3 = RectIndex.room_transform(layout, "10", frame, origin) * WayShape.point(up)
		var head: Vector3 = RectIndex.room_transform(layout, "11", frame, origin) * WayShape.point(down)
		check(Vector2(foot.x - head.x, foot.z - head.z).length() < 0.05 and str(down.get("column", "")) == "10",
			"and in the column of the way up under it (%s, %s; column %s)" % [foot, head, down.get("column", "")])
		var drop: Dictionary = WayRules.placed_own(map, overlay, "12", [], cache, layout).get("down", {})
		check(not drop.is_empty() and not drop.has("column") and str(drop.get("placed_by", "")) != "linked",
			"a way down to a room with no way back up shares no column (%s)" % [drop])

static func way(direction: String, kind: String) -> Dictionary:
	var anchor: Dictionary = (WayShape.EXITS[direction] as Dictionary).duplicate(true)
	anchor["way"] = kind
	anchor["size"] = [WayShape.size_of({"way": kind}).x, WayShape.size_of({"way": kind}).y]
	anchor["placed_by"] = "default"
	return anchor
