# tier: map
# world: readonly
extends "res://tests/test_support.gd"
const ReadonlyWorld = preload("res://tests/readonly_world.gd")

# A building drawn inside a town's frame (an instance such as Bree) stands on the floors the town gives it, whatever the room's id
# (a server id or an fp: key): a room with a hand `elevation` stands on that floor, and a room of the building's ground storey with
# no line stands on the floor of the street its door opens onto (the user's FEAT.137 lesson: a house is not below the street it
# opens onto). The census is over any map supplied, never a stored room list or height.
#
#   ./run.sh --headless --script tests/instance_hand_floors_smoke.gd -- --map=$(tools/store_paths.py map)

const MapSource = preload("res://tests/map_source.gd")

## How far a floor may stand from the one the rule gives, in room units.
const TOLERANCE: float = 0.01

var failed: bool = false

func run() -> void:
	var result: LayoutPipeline.LayoutResult = ReadonlyWorld.laid(MapSource.require())
	check(result.error.is_empty(), "the map loads: " + result.error)
	if not result.error.is_empty():
		end_test(1)
		return
	var layout: MapLayout = result.layout
	var hand_rooms: int = 0
	var street_rooms: int = 0
	var wrong: Array[String] = []
	for id: String in result.catalogue.rooms:
		if not layout.realised(id) or layout.rects.realised[id] == MapLayout.WORLD:
			continue
		var space: StringName = layout.space_of(id)
		var record: Dictionary = layout.elevation_record(id)
		var floor: float = layout.ground.room_floor(id)
		if str(record.get("origin", "")) == "hand":
			hand_rooms += 1
			var line: float = float(record.get("height", 0.0))
			if absf(floor - line) > TOLERANCE:
				wrong.append("%s stands %.2f, its line says %.2f" % [id, floor, line])
			continue
		var authored: Dictionary = layout.rects.authored.get(id, {})
		var front_level: int = int(layout.space(space).get("front_level", 0))
		if authored.is_empty() or (authored["cell"] as Vector3i).z != front_level or absf(layout.ground.entrance_lift(id)) > TOLERANCE:
			continue
		street_rooms += 1
		var front: String = str(layout.front_way(space).get("room", ""))
		var street: float = layout.ground.room_floor(front) + float(layout.space(space).get("relief", 0.0))
		if absf(floor - street) > TOLERANCE:
			wrong.append("%s stands %.2f, the street %s it opens onto %.2f" % [id, floor, front, street])
	print("instance_hand_floors_smoke: %d rooms on their line, %d on their street, %d wrong %s" % [hand_rooms, street_rooms, wrong.size(), wrong.slice(0, 12)])
	check(wrong.is_empty(), "Rooms of a town's buildings stand on their line, else on their street's floor: %s" % [wrong.slice(0, 12)])
	end_test(1 if failed else 0)
