# tier: fast
extends "res://tests/test_support.gd"

# Nothing grows in a shrine's paved circle: no tree inside its rail or before its west window, no bush, log or tuft on the marble;
# the soft earth round the altar and the wood outside keep their growth. Made up, needs no map:
#
#   ./run.sh --headless --script tests/dressing_shrine_clearing_smoke.gd

const TREE: String = "trees_1119_birch"
const TUFT: String = "made-up-tuft"

func _initialize() -> void:
	call_deferred("run")

func left_of(id: String, group: String, at: Vector3) -> int:
	var map := MapCatalogue.new()
	map.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["FOREST"], "description": [""], "area": ["Lorien"]}, "exits": {}})
	map.layout.ground = GroundHeight.new(map.layout)
	map.layout.take_grounds({id: {"f": 0.0}})
	var groups: Dictionary[String, Array] = {group: [Transform3D(Basis.IDENTITY, at)]}
	DressingKeepOuts.of(map, id, [], {}).apply(groups, false)
	return groups[group].size()

func run() -> void:
	check(left_of("21915", TREE, Vector3(3.0, 0.0, -3.0)) == 0, "No tree stands inside the circle")
	check(left_of("21915", TREE, Vector3(-7.8, 0.0, 0.5)) == 0, "None stands before the west window")
	check(left_of("21915", TREE, Vector3(5.6, 0.0, -5.6)) == 1, "The wood outside the rail stays")
	check(left_of("21915", TUFT, Vector3(4.0, 0.0, 0.0)) == 0, "Nothing grows through the marble")
	check(left_of("21915", TUFT, Vector3(1.0, 0.0, 0.0)) == 1, "The soft earth round the altar keeps its growth")
	check(left_of("21915", TUFT, Vector3(7.5, 0.0, 0.0)) == 1, "So does the ground outside")
	check(left_of("21914", TUFT, Vector3(4.0, 0.0, 0.0)) == 1, "Another room's ground is its own")
	end_test(0)
