# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")

const CAVE: StringName = &"cave:test"
const ROOMS: Dictionary[String, Array] = {
	"1": [Vector3i(5, 5, 0), {"north": "20"}],
	"2": [Vector3i(6, 7, 0), {"west": "21"}],
	"3": [Vector3i(1, 7, 0), {"east": "21"}],
	"20": [Vector3i(5, 6, 0), {"south": "1", "north": "21"}],
	"21": [Vector3i(5, 7, 0), {"south": "20", "east": "2", "west": "3"}],
}
const HIDDEN: Dictionary[String, String] = {"21": "east", "2": "west", "3": "east"}

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	for id: String in ROOMS:
		var cell: Vector3i = ROOMS[id][0]
		var ways: Dictionary = ROOMS[id][1]
		var exits: Dictionary[String, Dictionary] = {}
		for direction: String in ways:
			var hidden: bool = HIDDEN.get(id, "") == direction
			exits[direction] = {"flags": ["EXIT", "DOOR"] if hidden else ["EXIT"], "outgoing": [str(ways[direction])],
				"door_name": "crack" if hidden else "", "door_flags": ["HIDDEN"] if hidden else [], "fields": {}}
		map.index_room({"room_id": id, "server_id": "", "name": "A Dark Cave", "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
			"fields": {"terrain": ["CAVERN"], "description": ["Rock closes in overhead in this deep cavern."]}, "exits": exits})
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({str(CAVE): {"rooms": ["20", "21"], "front": "1 north", "origin": "hand",
		"kind": "cave", "display": "miniature", "name": "A Dark Cave"}}))
	return map

func side(direction: String) -> int:
	return BakedRooms.SIDES.find(direction)

func opens(cave: LocalSpaceRoot, id: String, direction: String) -> bool:
	return cave.cap_way_out(id, side(direction), KnownExits.closure_on(cave.catalogue, id, side(direction)))

func stand(map: MapCatalogue, overlay: MapOverlay) -> LocalSpaceRoot:
	var buildings := BuildingIndex.new()
	buildings.configure(map)
	var cave := LocalSpaceRoot.new()
	root.add_child(cave)
	cave.configure(map, overlay, CAVE, buildings, Vector3i.ZERO)
	return cave

func run() -> void:
	var map: MapCatalogue = made_up_map()
	var overlay := MapOverlay.new()
	for id: String in ROOMS:
		overlay.set_room_entry(id, {"sky": "underground", "look_sky": "underground", "origin": "words", "evidence": "in this deep cavern"})
	bake_made_up(map, overlay)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.enabled = true
	policy.visited.assign({"1": true, "20": true, "21": true})
	policy.secrets = {}
	policy.map_revision += 1

	var cave: LocalSpaceRoot = stand(map, overlay)
	check(cave.cap != null, "A cave drawn in place stands under a hill of rock")
	check(not bool(KnownExits.closure_on(map, "20", side("south")).get("mouth", false)), "Its way in comes from under rock, so it is no mouth to the open sky")
	check(opens(cave, "20", "south"), "The plain way out of the cave is open in its hill")
	check(cave.cap != null and cave.cap.has_node(^"Mouth"), "and drawn as an opening")
	check(not opens(cave, "20", "north"), "A way between two of its rooms is no way out")
	check(not opens(cave, "20", "west"), "A side without a way stays rock")
	check(not opens(cave, "21", "east"), "A hidden way not yet found stays rock")
	check(not opens(cave, "21", "west"), "A plain way whose far end is a hidden way not yet found stays rock")
	policy.secrets = {"21": {"east": true}, "2": {"west": true}, "3": {"east": true}}
	policy.map_revision += 1
	check(opens(cave, "21", "east"), "and opens once it is found")
	check(opens(cave, "21", "west"), "The plain way opens once its far end is found")
	cave.free()
	policy.enabled = false
	policy.secrets = {}
	policy.map_revision += 1
	end_test(0)
