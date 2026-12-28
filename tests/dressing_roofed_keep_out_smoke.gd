# tier: fast
extends "res://tests/test_support.gd"

# FIX.1653 (crowns of trees outside came through the walls of a small house, hut 104736): a tree of a room is not left standing where
# its crown meets the drawn rectangle of another room's roof. Made up, needs no map:
#
#   ./run.sh --headless --script tests/dressing_roofed_keep_out_smoke.gd
#
#   - a crown in a roofed room next door goes, one beside its wall stays, a thing that is not a tree stays;
#   - a roofed room whose height span does not meet the tree's, or up a tree, pushes nothing; one whose span meets it does;
#   - each kit is judged by its own crown, a room drawn smaller is read through its drawn scale, and a roof's places are told apart.

const BIRCH: String = "trees_1119_birch"
const HOUSE_X: float = 10.0

func _initialize() -> void:
	call_deferred("run")

func tree_at(x: float, z: float, spread: float = 1.0, y: float = 0.0) -> Transform3D:
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * spread), Vector3(x, y, z))

func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["CITY"], "description": [""]}, "exits": {}})

func town(here_floor: float = 0.0, house_floor: float = 0.0) -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "here", Vector3i(0, 0, 0))
	add_room(map, "house", Vector3i(1, 0, 0))
	add_room(map, "low", Vector3i(-1, 0, 0))
	add_room(map, "perch", Vector3i(0, 1, 0))
	add_room(map, "cellar", Vector3i(1, 0, -1))
	BakedFixture.room_rows(map, {"here": {"sky": BakedRooms.OPEN}, "house": {"sky": BakedRooms.ROOFED}, "low": {"sky": BakedRooms.ROOFED},
		"perch": {"sky": BakedRooms.ROOFED}, "cellar": {"sky": BakedRooms.ROOFED}})
	map.layout.ground = GroundHeight.new(map.layout)
	map.layout.take_grounds({"here": {"f": here_floor}, "house": {"f": house_floor}, "low": {"f": -Grid.LEVEL_HEIGHT}, "perch": {"f": 0.0}, "cellar": {"f": 0.0}})
	map.layout.land.elevation_records["perch"] = {"kind": "tree"}
	return map

func standing(groups: Dictionary[String, Array], kind: String = BIRCH) -> Array:
	return (groups[kind] as Array).map(func(pose: Variant) -> float: return (pose as Transform3D).origin.x)

func run() -> void:
	var map: MapCatalogue = town()
	var keep: DressingKeepOuts = DressingKeepOuts.of(map, "here", [], {})
	var wall: float = 8.0
	var groups: Dictionary[String, Array] = {BIRCH: [tree_at(HOUSE_X, 0.0), tree_at(wall - 0.5, 0.0), tree_at(-3.0, 0.0), tree_at(-5.0, 0.0)],
		"rock_boulder": [tree_at(HOUSE_X, 0.0)]}
	keep.apply(groups, false)
	var left: Array = standing(groups)
	check(not left.has(HOUSE_X) and not left.has(wall - 0.5) and left.has(-5.0), "A crown in the house next door goes, one grazing its wall goes, one away stays: %s" % [left])
	check((groups["rock_boulder"] as Array).size() == 1, "A rock in the house is not the roof's to move")

	var heights: Dictionary[String, Array] = {BIRCH: [tree_at(-HOUSE_X, 0.0), tree_at(HOUSE_X, 0.0), tree_at(0.0, -HOUSE_X)]}
	keep.apply(heights, false)
	left = standing(heights)
	check(left.has(-HOUSE_X), "A hut a level below the room's floor pushes nothing")
	check(not left.has(HOUSE_X), "A hut at the room's own height pushes the crown away")
	check((heights[BIRCH] as Array).any(func(pose: Variant) -> bool: return (pose as Transform3D).origin.z == -HOUSE_X), "A room up a tree pushes nothing")

	for light: bool in [false, true]:
		var crown: float = PiecePlacer.footprint(BIRCH, 1.0, light)
		for gap: float in [crown - 0.3, crown + 0.3]:
			var kit: Dictionary[String, Array] = {BIRCH: [tree_at(wall - gap, 0.0)]}
			keep.apply(kit, light)
			check((kit[BIRCH] as Array).is_empty() == (gap < crown), "The %s kit is judged by its own crown (%.2f m, gap %.2f m)" % ["light" if light else "full", crown, gap])

	var small: DressingKeepOuts = DressingKeepOuts.of(map, "here", [], {})
	small.set("drawn", Vector2(0.25, 0.25))
	var shrunk: Dictionary[String, Array] = {BIRCH: [tree_at(68.0, 0.0), tree_at(10.0, 0.0)]}
	small.apply(shrunk, false)
	left = standing(shrunk)
	check(left == [10.0], "A room drawn a quarter size reads its trees through that scale: %s" % [left])

	var tall: float = NatureKit.height_of(BIRCH, false)
	check(tall > 3.0 * 2.4, "A birch is tall enough for the spans below to mean something (%.2f m)" % [tall])
	var perched: DressingKeepOuts = DressingKeepOuts.of(town(5.0, 0.0), "here", [], {})
	for settled: float in [0.0, -2.4]:
		var slope: Dictionary[String, Array] = {BIRCH: [tree_at(HOUSE_X, 0.0, 1.0, settled)]}
		perched.apply(slope, false)
		check((slope[BIRCH] as Array).is_empty() == (settled < 0.0), "A tree on a slope below the room's floor is judged at its settled height (y %.1f)" % [settled])
	for case: Array in [["a tree 2.4 m below a house at the same place goes", -2.4, 0.0, true], ["a tree 20 m below a house stays", -20.0, 0.0, false],
			["a house 20 m below the tree stays", 0.0, -20.0, false]]:
		var other: DressingKeepOuts = DressingKeepOuts.of(town(float(case[1]), float(case[2])), "here", [], {})
		var span: Dictionary[String, Array] = {BIRCH: [tree_at(HOUSE_X, 0.0)]}
		other.apply(span, false)
		check((span[BIRCH] as Array).is_empty() == bool(case[3]), "In a made-up town, %s" % [case[0]])

	end_test(0)
