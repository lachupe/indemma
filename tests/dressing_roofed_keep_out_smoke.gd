# tier: fast
extends "res://tests/test_support.gd"

# FIX.1653 (crowns of trees outside came through the walls of a small house, hut 104736): a tree of a room is not left standing where
# its crown meets the drawn rectangle of another room's roof. Made up, needs no map:
#
#   ./run.sh --headless --script tests/dressing_roofed_keep_out_smoke.gd
#
#   - a crown in a roofed room next door goes, one beside its wall stays, a thing that is not a tree stays;
#   - a roofed room at another height (a floor half a level or more away) or up a tree pushes nothing; one at the same height does;
#   - each kit is judged by its own crown, and a room drawn smaller is read through its drawn scale;
#   - a room's last tree is moved to a free place (its mark written back, a named one first), and one that finds none is counted lost.

const BIRCH: String = "trees_1119_birch"
const HOUSE_X: float = 10.0

func _initialize() -> void:
	call_deferred("run")

func tree_at(x: float, z: float, spread: float = 1.0) -> Transform3D:
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * spread), Vector3(x, 0.0, z))

func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["CITY"], "description": [""]}, "exits": {}})

func town() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "here", Vector3i(0, 0, 0))
	add_room(map, "house", Vector3i(1, 0, 0))
	add_room(map, "low", Vector3i(-1, 0, 0))
	add_room(map, "perch", Vector3i(0, 1, 0))
	add_room(map, "cellar", Vector3i(1, 0, -1))
	BakedFixture.room_rows(map, {"here": {"sky": BakedRooms.OPEN}, "house": {"sky": BakedRooms.ROOFED}, "low": {"sky": BakedRooms.ROOFED},
		"perch": {"sky": BakedRooms.ROOFED}, "cellar": {"sky": BakedRooms.ROOFED}})
	map.layout.ground = GroundHeight.new(map.layout)
	map.layout.take_grounds({"here": {"f": 0.0}, "house": {"f": 0.0}, "low": {"f": -Grid.LEVEL_HEIGHT}, "perch": {"f": 0.0}, "cellar": {"f": 0.0}})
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

	var lone: Dictionary[String, Array] = {BIRCH: [tree_at(HOUSE_X, 0.0)]}
	var site: DressingSite = DressingSite.warm()
	site.keep_outs = keep
	site.counted = [lone[BIRCH][0]]
	keep.call("apply_keeping", lone, site)
	var moved: Array = lone[BIRCH]
	check(moved.size() == 1, "The room's last tree is moved, not dropped (%d left)" % moved.size())
	if moved.size() == 1:
		var at: Vector3 = (moved[0] as Transform3D).origin
		var again: Dictionary[String, Array] = {BIRCH: [moved[0]]}
		keep.apply(again, false)
		check((again[BIRCH] as Array).size() == 1, "The moved tree stands clear of the roof: %s" % [at])
		check(absf(at.x) <= DressingKeepOuts.ROOM_HALF and absf(at.z) <= DressingKeepOuts.ROOM_HALF, "It stays in its own room: %s" % [at])
		check(site.counted.size() == 1 and site.counted[0] == moved[0], "Its stored mark follows it")

	var named: Transform3D = tree_at(HOUSE_X, 2.0)
	var pair: Dictionary[String, Array] = {BIRCH: [tree_at(HOUSE_X, -2.0), named]}
	site.fixed = [named]
	keep.call("apply_keeping", pair, site)
	check((pair[BIRCH] as Array).size() == 1 and site.fixed.size() == 1 and site.fixed[0] == (pair[BIRCH] as Array)[0],
		"Of two trees going, the named one is the one that stays")

	var walled: DressingSite = DressingSite.warm()
	walled.keep_outs = keep
	walled.wells = [Rect2(-8.0, -8.0, 16.0, 16.0)]
	var none: Dictionary[String, Array] = {BIRCH: [tree_at(HOUSE_X, 0.0)]}
	var lost_before: int = int(keep.get("lost"))
	keep.call("apply_keeping", none, walled)
	check(int(keep.get("lost")) == lost_before + 1 and (none[BIRCH] as Array).is_empty(), "A last tree that finds no place is counted lost, not hidden")

	var trial: Dictionary[String, Array] = {BIRCH: [tree_at(HOUSE_X, 0.0)]}
	check(bool(keep.call("roofed_out", trial, false)), "A place the roof takes is told apart")
	keep.kept_clear.append(Rect2(HOUSE_X - 1.0, -1.0, 2.0, 2.0))
	check(not bool(keep.call("roofed_out", trial, false)), "A place taken by something else is not the roof's")
	keep.kept_clear.clear()

	var layout: MapLayout = map.layout
	check(DressingKeepOuts.at_height(layout, "here", "house"), "A room of the same storey and floor meets the crown in height")
	check(not DressingKeepOuts.at_height(layout, "here", "cellar"), "A room of another storey is ignored")
	end_test(0)
