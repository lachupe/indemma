class_name RoomLayout
extends RefCounted

const MapElevation = preload("res://bake/ground/map_elevation.gd")


const SET_BY_HAND: Array[String] = ["loot"]
const QUADRANT: float = 4.7
const CORNER: float = 6.3
const SLOTS: Dictionary = {
	"quadrant:nw": [-QUADRANT, QUADRANT], "quadrant:ne": [QUADRANT, QUADRANT],
	"quadrant:sw": [-QUADRANT, -QUADRANT], "quadrant:se": [QUADRANT, -QUADRANT],
	"corner:nw": [-CORNER, CORNER], "corner:ne": [CORNER, CORNER],
	"corner:sw": [-CORNER, -CORNER], "corner:se": [CORNER, -CORNER],
	"center": [0.0, 0.0],
}

static func resolve(catalogue: MapCatalogue, overlay: MapOverlay, id: String, vertical_exits: Array[String],
		cache: Dictionary = {}, layout: MapLayout = null) -> Dictionary:
	var result: Dictionary = {}
	var ways: Dictionary = placed_ways(catalogue, overlay, id, vertical_exits, cache, layout)
	for direction: String in vertical_exits:
		if not WayShape.EXITS.has(direction) or not ways.has(direction):
			continue
		result["exit:" + direction] = (ways[direction] as Dictionary).duplicate(true)
	var plate: Dictionary = {}
	var on: MapLayout = layout if layout != null else catalogue.layout
	if on != null and on.ground != null and on.ground.owns_any() and on.ground.land_holds(id):
		plate = RoomGround.plate_of(on, id)
	var kept: Array[Rect2] = RoomSpots.ways_kept(result, vertical_exits)
	for spot: String in RoomSpots.SPOTS:
		if spot in SET_BY_HAND:
			continue
		var stand: Vector2 = Vector2.ZERO if plate.is_empty() else RoomGround.clip_slot(plate, Vector2.ZERO)
		stand = RoomSpots.clear_of_ways(stand, plate, kept)
		result["spot:" + spot] = {"at": [stand.x, stand.y], "facing": 0.0}
	for slot: String in SLOTS:
		var spot: Array = (SLOTS[slot] as Array).duplicate()
		if not plate.is_empty():
			var clipped: Vector2 = RoomGround.clip_slot(plate, Vector2(float(spot[0]), float(spot[1])))
			spot = [clipped.x, clipped.y]
		result["slot:" + slot] = {"at": spot, "facing": 0.0}
	var placed: Dictionary = overlay.room_places(catalogue, id)
	for key: String in placed:
		if not RoomSpots.is_place(key):
			continue
		if key.begins_with("exit:"):
			continue
		result[key] = by_hand(key, result.get(key, {"at": [0.0, 0.0], "facing": 0.0}), placed[key])
	SpiralStair.lay_spots(catalogue, id, result)
	return result

static func by_hand(key: String, anchor: Dictionary, hand: Dictionary) -> Dictionary:
	var result: Dictionary = anchor.duplicate(true)
	result.merge(hand, true)
	result["by_hand"] = true
	if key == "exit:down":
		result["facing"] = fposmod(snappedf(float(result.get("facing", 180.0)), 90.0), 360.0)
	return result

static func placed_ways(catalogue: MapCatalogue, overlay: MapOverlay, id: String, asked: Array[String] = [],
		cache: Dictionary = {}, on: MapLayout = null) -> Dictionary:
	if FrontStairs.holds(catalogue, id):
		return FrontStairs.ends(catalogue, id, asked)
	if not WayRecords.applies(catalogue):
		return WayRules.placed_ways(catalogue, overlay, id, asked, cache, on)
	return WayRecords.ends(catalogue, id, asked)
