# tier: fast
extends "res://tests/test_support.gd"

# Nothing of the ground's growth comes through an elven flet: a tree of the ground below, or of a room beside it, is not left standing
# where it reaches the deck's height and its crown meets the deck. Made up, needs no map:
#
#   ./run.sh --headless --script tests/dressing_flet_keep_out_smoke.gd

const TREE: String = "trees_1119_birch"

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, area: String) -> void:
	map.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["FOREST"], "description": [""], "area": [area]}, "exits": {}})

func wood(area: String, deck: float, aloft: bool = true) -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "below", Vector3i(0, 0, 0), area)
	add_room(map, "flet", Vector3i(0, 0, 1), area)
	BakedFixture.room_rows(map, {"below": {"sky": BakedRooms.OPEN}, "flet": {"sky": BakedRooms.OPEN, "aloft": aloft}})
	map.layout.ground = GroundHeight.new(map.layout)
	map.layout.take_grounds({"below": {"f": 0.0}, "flet": {"f": deck}})
	return map

func left_of(map: MapCatalogue, id: String, at: Vector3, spread: float = 1.0) -> int:
	var groups: Dictionary[String, Array] = {TREE: [Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * spread), at)]}
	DressingKeepOuts.of(map, id, [], {}).apply(groups, false)
	return groups[TREE].size()

func run() -> void:
	var tall: float = NatureKit.height_of(TREE, false)
	var deck: float = Grid.LEVEL_HEIGHT
	check(tall > deck, "The tree is taller than a storey (%.2f m)" % tall)
	check(left_of(wood("Lorien", deck), "below", Vector3.ZERO) == 0, "A tree under the flet that would reach its deck goes")
	check(left_of(wood("the Lorien Surroundings", deck), "below", Vector3.ZERO) == 0, "So it does in the woods round Lorien")
	check(left_of(wood("Lorien", deck), "below", Vector3.ZERO, deck * 0.5 / tall) == 1, "Growth that stays under the deck stays")
	check(left_of(wood("Lorien", deck), "below", Vector3(Grid.SIZE * 2.0, 0.0, 0.0)) == 1, "A tree well off the deck stays")
	check(left_of(wood("Mirkwood", deck), "below", Vector3.ZERO) == 1, "Another people's tree rooms keep their woods")
	check(left_of(wood("Lorien", deck, false), "below", Vector3.ZERO) == 1, "A room on the ground above is no flet")
	end_test(0)
