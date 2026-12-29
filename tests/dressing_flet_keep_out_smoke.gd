# tier: fast
extends "res://tests/test_support.gd"

const TREE: String = "trees_1119_birch"
const MALLORN: String = "trees_1119_mallorn"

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

func left_of(map: MapCatalogue, id: String, at: Vector3, spread: float = 1.0, tree: String = TREE) -> int:
	var groups: Dictionary[String, Array] = {tree: [Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * spread), at)]}
	DressingKeepOuts.of(map, id, [], {}).apply(groups, false)
	return groups[tree].size()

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
	mallorns(deck)
	openings()
	end_test(0)

func mallorns(deck: float) -> void:
	var spread: float = 10.0 / NatureKit.height_of(MALLORN, false)
	var map := wood("Lorien", deck)
	check_eq(BakedFixture.ways(map, MapOverlay.new()), "", "the made-up map's ways are baked")
	var aside := Vector3(5.5, 0.0, 5.5)
	check(left_of(map, "below", aside, spread, MALLORN) == 1, "A mallorn clear of the walking space stands through the deck")
	var birch: float = 10.0 / NatureKit.height_of(TREE, false)
	check(left_of(map, "below", aside, birch) == 0, "Another tree as tall on the same spot goes")
	check(left_of(map, "below", Vector3.ZERO, spread, MALLORN) == 0, "A mallorn through the middle of the flet goes")
	check(left_of(map, "below", Vector3(0.0, 0.0, 6.0), spread, MALLORN) == 0, "So does one in a lane to the flet's side")
	var radius: float = DressingKeepOuts.trunk_radius(10.0)
	var spot := Vector2(5.5, 5.5)
	check(not DressingKeepOuts.in_the_way(spot, radius, Rect2()), "A corner of the deck is free")
	check(DressingKeepOuts.in_the_way(spot, radius, Rect2(5.0, 5.0, 1.0, 1.0)), "Unless the ladder's opening is there")

func openings() -> void:
	var at := Vector2(5.5, -5.5)
	var hole := FletOpenings.opening(at, 1.0)
	var inside := func(point: Vector2) -> bool:
		return Array(hole).all(func(bound: Vector3) -> bool: return point.x * bound.x + point.y * bound.y > bound.z)
	check(inside.call(at) and inside.call(at + Vector2(0.95, 0.0)), "The deck is open round a trunk")
	check(not inside.call(at + Vector2(1.2, 0.0)), "And whole a little way off")
