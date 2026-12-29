# tier: fast
extends "res://tests/test_support.gd"

const ABOVE: String = "5046"
const HOST: String = "3855"

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func alone(room: String, level: int) -> MapCatalogue:
	var map := MapCatalogue.new()
	map.index_room({"room_id": room, "server_id": "", "name": room, "attributes": {}, "map_position_enu": [1, 0, level],
		"fields": {"terrain": ["INDOORS"]}, "exits": {}})
	BakedFixture.room_rows(map, {room: {"sky": BakedRooms.ROOFED}})
	return map

func roof_over(map: MapCatalogue, room: String, level: int) -> MapRoof:
	var holder := Node3D.new()
	root.add_child(holder)
	var roof := MapRoof.new()
	roof.map_catalogue = map
	roof.anchor_id = room
	roof.rooms = [room]
	roof.cells = [Vector3i(1, 0, level)]
	roof.covered_cells = [Vector3i(1, 0, level)]
	holder.add_child(roof)
	return roof

func a_tower_room_has_a_building_and_walls_to_the_ground() -> void:
	var map := alone(ABOVE, 2)
	var index := BuildingIndex.new()
	index.resolve(index.planned(map, {}))
	check_eq(index.key_held(ABOVE), ABOVE, "a tower room with no building of its own gets one")
	var roof := roof_over(map, ABOVE, 2)
	var targets := HouseKitCrown.crowns_on(roof, ABOVE)
	check_eq(targets.size(), 1, "one body stands under the room")
	var lowest := 0.0
	for row: Variant in TypedRead.arr(TypedRead.dict(targets[0], "crown"), "placements") if targets.size() == 1 else []:
		var piece := TypedRead.dict_of(row)
		lowest = minf(lowest, float(TypedRead.arr(piece, "origin")[1]) - float(TypedRead.arr(piece, "size")[1]) * 0.5)
	check(lowest < -2.0 * Grid.LEVEL_HEIGHT, "its walls go down two storeys into the ground: %s" % lowest)
	check(HouseKitCrown.build(roof, ABOVE), "the body is drawn")
	check(roof.has_node("HouseKitCrown"), "by the house kit's crown")
	check(roof.walls_stand(), "its walls stand when the player is inside")
	roof.take_off(true)
	check(roof.visible, "so the body does not vanish")
	var standing := roof.pieces.filter(func(piece: MeshInstance3D) -> bool: return piece.visible)
	check(not standing.is_empty() and standing.all(func(piece: MeshInstance3D) -> bool: return piece.has_meta(MapRoof.STANDS_WALL)),
		"the walls stay up")
	check(standing.size() < roof.pieces.size(), "and the roof comes off")
	roof.get_parent().free()

func a_tower_without_a_foot_stands_beside_its_neighbour() -> void:
	var roof := roof_over(alone(HOST, 0), HOST, 0)
	HouseKitCrown.build(roof, HOST)
	var ground := roof.get_parent().get_node_or_null("TowerGround") as MapRoof
	check(ground != null and ground.is_in_group(MapRoof.STANDING_HOUSE), "the storey under the gate tower is a standing piece")
	roof.take_off(true)
	check(ground != null and ground.visible and not ground.pieces.is_empty()
		and ground.pieces.all(func(piece: MeshInstance3D) -> bool: return piece.visible), "which stays when the neighbour's roof comes off")
	roof.get_parent().free()

func run() -> void:
	a_tower_room_has_a_building_and_walls_to_the_ground()
	a_tower_without_a_foot_stands_beside_its_neighbour()
	print("tower_bodies_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
