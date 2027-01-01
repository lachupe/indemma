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
	BakedFixture.bake_input(map)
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
	raised_floor()
	deck_over_river()
	side_passage_lean()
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
		BakedFixture.bake_input(map)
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

const RAISED: Dictionary = {
	"20": {"cell": Vector3i(20, 20, 0), "terrain": "INDOORS", "exits": {"up": "21"}},
	"21": {"cell": Vector3i(21, 20, 0), "terrain": "INDOORS", "exits": {"down": "20", "east": "22"}},
	"22": {"cell": Vector3i(22, 20, 0), "terrain": "INDOORS", "exits": {"west": "21"}},
}

func raised_floor() -> void:
	var half: float = Grid.SIZE / 2.0
	var map: MapCatalogue = made_up_catalogue(RAISED)
	BakedFixture.bake_input(map)
	var overlay: MapOverlay = RoomLook.adopt(MapOverlay.new())
	var layout: MapLayout = map.layout
	layout.rects.centres["21"] = Vector2(19.75, 20.0)
	layout.rects.sizes["21"] = Vector2(0.5, 1.0)
	layout.rects.centres["22"] = Vector2(20.25, 20.0)
	layout.rects.sizes["22"] = Vector2(0.5, 1.0)
	layout.take_grounds({"20": {"f": 0.0}, "21": {"f": Grid.LEVEL_HEIGHT}, "22": {"f": Grid.LEVEL_HEIGHT}})
	check(WayRules.stacked(layout, "20", "21", "up") and WayRules.stacked(layout, "21", "20", "down")
		and not WayRules.stacked(layout, "21", "20", "up"),
		"a room drawn over this one a level up on the same storey is the room above")
	var cache: Dictionary = {}
	var up: Dictionary = WayRules.placed_own(map, overlay, "20", [], cache, layout).get("up", {})
	var piece: Rect2 = WayRules.piece_rect(layout, "20", "up", up)
	check(layout.rect_of("21").grow(WayRules.ENCLOSE_SLACK).encloses(piece) and layout.rect_of("20").grow(WayRules.ENCLOSE_SLACK).encloses(piece),
		"the way up stands under the room it leads to, inside its own room (%s in %s)" % [piece, layout.rect_of("21")])
	check(WayRules.crossed_rooms(layout, "20", "up", up, "21").is_empty() and not up.has("into_rooms"),
		"the room the way rises into is no neighbour (%s)" % [WayRules.crossed_rooms(layout, "20", "up", up, "21")])
	var beside: Dictionary = up.duplicate(true)
	beside["at"] = [-float(up["at"][0]), float(up["at"][1])]
	check(WayRules.crossed_rooms(layout, "20", "up", beside, "21") == ["22"],
		"a room of the floor above that the way does not lead to still counts (%s)" % [WayRules.crossed_rooms(layout, "20", "up", beside, "21")])
	var down: Dictionary = WayRules.placed_own(map, overlay, "21", [], cache, layout).get("down", {})
	var at: Array = down.get("at", [INF, INF])
	check(absf(float(at[0])) <= half and absf(float(at[1])) <= half and str(down.get("column", "")) == "20",
		"the way down of the raised room stands on its own floor in the column of the way up (%s, column %s)" % [at, down.get("column", "")])
	var frame: StringName = layout.frame_of("20")
	var origin: Vector3i = layout.cell_of("20")
	var foot: Vector3 = RectIndex.room_transform(layout, "20", frame, origin) * WayShape.point(up)
	var head: Vector3 = RectIndex.room_transform(layout, "21", frame, origin) * WayShape.point(down)
	check(Vector2(foot.x - head.x, foot.z - head.z).length() < 0.05, "and both ends stand at one point of the plan (%s, %s)" % [foot, head])

const DECKED: Dictionary = {
	"30": {"cell": Vector3i(30, 20, 0), "terrain": "WATER", "exits": {"up": "31"}},
	"31": {"cell": Vector3i(30, 20, 0), "terrain": "ROAD", "exits": {"down": "30"}},
}

func deck_over_river() -> void:
	var map: MapCatalogue = made_up_catalogue(DECKED)
	BakedFixture.bake_input(map)
	var overlay: MapOverlay = RoomLook.adopt(MapOverlay.new())
	var layout: MapLayout = map.layout
	layout.take_grounds({"30": {"f": 0.0}, "31": {"f": Grid.LEVEL_HEIGHT}})
	layout.land.under["30"] = ["31", "30", "31"]
	check(not WayRules.stacked(layout, "31", "30", "down") and not WayRules.stacked(layout, "30", "31", "up"),
		"a bridge's deck and the river under it, a level apart on one storey, are a deck pair, never the room above")
	var cache: Dictionary = {}
	var down: Dictionary = WayRules.placed_own(map, overlay, "31", [], cache, layout).get("down", {})
	var up: Dictionary = WayRules.placed_own(map, overlay, "30", [], cache, layout).get("up", {})
	check(not down.has("column") and str(down.get("placed_by", "")) != "linked" and str(up.get("placed_by", "")) != "linked",
		"so the deck's way down links to no column under it (%s, %s)" % [down, up])

const CLIMBED: Dictionary = {
	"40": {"cell": Vector3i(40, 20, 0), "terrain": "INDOORS", "exits": {"up": "41", "down": "42"}},
	"41": {"cell": Vector3i(40, 21, 0), "terrain": "INDOORS", "exits": {"down": "40"}},
	"42": {"cell": Vector3i(40, 20, -1), "terrain": "INDOORS", "exits": {"up": "40"}},
}

func side_passage_lean() -> void:
	var map: MapCatalogue = made_up_catalogue(CLIMBED)
	BakedFixture.bake_input(map)
	var overlay: MapOverlay = RoomLook.adopt(MapOverlay.new())
	var layout: MapLayout = map.layout
	layout.take_grounds({"40": {"f": 0.0}, "41": {"f": Grid.LEVEL_HEIGHT * 0.5}, "42": {"f": -Grid.LEVEL_HEIGHT}})
	var was_given: bool = WayRules.shell_given
	var was_rooms: Dictionary = WayRules.shell_rooms
	WayRules.shell_given = true
	var doorways: Array[bool] = [false, false, false, false]
	var leant: Dictionary = {}
	for passage: bool in [false, true]:
		WayRules.shell_rooms = {"40": true, "42": true}
		if passage:
			WayRules.shell_rooms["41"] = true
		var result: Dictionary = {"down": way("down", "ladder")}
		WayRules.lean(map, overlay, layout, "40", result, {"down": DEPTHS}, doorways, {})
		leant[passage] = result["down"]
	var open: Dictionary = leant[false]
	var shut: Dictionary = leant[true]
	check(bool(open.get("leaned", false)) and WayRules.in_passage(map, overlay, layout, "40", "down", open) == "40",
		"with no side passage the climb leans on a wall, and a passage there would climb through it (%s)" % [open])
	check(WayRules.in_passage(map, overlay, layout, "40", "down", shut).is_empty() and shut.get("at") != open.get("at"),
		"with the side passage that spot is refused (%s, not %s)" % [shut, open])
	WayRules.shell_given = was_given
	WayRules.shell_rooms = was_rooms

static func way(direction: String, kind: String) -> Dictionary:
	var anchor: Dictionary = WayShape.exit_place(direction)
	anchor["way"] = kind
	anchor["size"] = [WayShape.size_of({"way": kind}).x, WayShape.size_of({"way": kind}).y]
	anchor["placed_by"] = "default"
	return anchor
