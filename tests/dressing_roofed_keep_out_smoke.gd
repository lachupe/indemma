# tier: fast
extends "res://tests/test_support.gd"

# FIX.1653 (crowns of trees outside came through the walls of a small house, hut 104736): a tree of a room is not left standing
# where its crown meets the drawn rectangle of another room's roof (DressingKeepOuts.roofed). Made up, needs no map:
#
#   ./run.sh --headless --script tests/dressing_roofed_keep_out_smoke.gd
#
#   - a crown in the house goes, a tree beside the house stays, a tree far off stays;
#   - a thing that is not a tree is not pushed off by the roof;
#   - a room's last tree is moved to the nearest place clear of the roof, not dropped, and stays in its room;
#   - a roofed room on another storey (a cellar, a loft) is not one to keep out of; one on the same storey is.

const BIRCH: String = "trees_1119_birch"
const HOUSE: Rect2 = Rect2(0.40625, -0.21875, 0.4375, 0.4375)

func _initialize() -> void:
	call_deferred("run")

func tree_at(x: float, z: float, spread: float = 1.0) -> Transform3D:
	return Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * spread), Vector3(x, 0.0, z))

func outs() -> DressingKeepOuts:
	var keep := DressingKeepOuts.new()
	keep.roofed.append(HOUSE)
	return keep

func add_room(map: MapCatalogue, id: String, cell: Vector3i) -> void:
	map.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["CITY"], "description": [""]}, "exits": {}})

func run() -> void:
	var keep: DressingKeepOuts = outs()
	var house_x: float = HOUSE.get_center().x * Grid.SIZE
	var half: float = HOUSE.size.x * Grid.SIZE * 0.5
	var groups: Dictionary[String, Array] = {BIRCH: [tree_at(house_x, 0.0), tree_at(house_x + half + 0.5, 0.0), tree_at(house_x + half + 6.0, 0.0),
		tree_at(-5.0, 0.0)], "rock_boulder": [tree_at(house_x, 0.0)]}
	keep.apply(groups, false)
	var left: Array = (groups[BIRCH] as Array).map(func(pose: Variant) -> float: return (pose as Transform3D).origin.x)
	check(left.size() == 2 and left.has(house_x + half + 6.0) and left.has(-5.0),
		"The crown in the house goes, the one grazing its wall goes, the ones beside it and far off stay: %s" % [left])
	check((groups["rock_boulder"] as Array).size() == 1, "A rock in the house is not the roof's to move")

	var lone: Dictionary[String, Array] = {BIRCH: [tree_at(house_x - half - 1.0, 0.0)]}
	keep.apply_keeping(lone, false)
	var moved: Array = lone[BIRCH]
	check(moved.size() == 1, "The room's last tree is moved, not dropped (%d left)" % moved.size())
	if moved.size() == 1:
		var at: Vector3 = (moved[0] as Transform3D).origin
		var again: Dictionary[String, Array] = {BIRCH: [moved[0]]}
		keep.apply(again, false)
		check((again[BIRCH] as Array).size() == 1, "The moved tree stands clear of the roof: %s" % [at])
		check(absf(at.x) <= DressingKeepOuts.ROOM_HALF and absf(at.z) <= DressingKeepOuts.ROOM_HALF, "It stays in its own room: %s" % [at])
		check(at.distance_to(Vector3(house_x - half - 1.0, 0.0, 0.0)) <= 3.5, "It is the nearest clear place: %s" % [at])

	var two: Dictionary[String, Array] = {BIRCH: [tree_at(house_x, 0.0), tree_at(-5.0, 0.0)]}
	keep.apply_keeping(two, false)
	check((two[BIRCH] as Array).size() == 1, "A room that keeps a tree gives up the one in the house (%d left)" % (two[BIRCH] as Array).size())

	var map := MapCatalogue.new()
	add_room(map, "here", Vector3i(0, 0, 0))
	add_room(map, "beside", Vector3i(1, 0, 0))
	add_room(map, "cellar", Vector3i(1, 0, -1))
	var layout: MapLayout = map.layout
	check(DressingKeepOuts.at_height(layout, "here", "beside"), "A room of the same storey meets the crown in height")
	check(not DressingKeepOuts.at_height(layout, "here", "cellar"), "A room of another storey is ignored")
	end_test(0)
