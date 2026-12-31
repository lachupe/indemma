# tier: fast
extends "res://tests/test_support.gd"

const ROW: String = "crab_alley"
const LANE: String = "rest:east/1685#0"
const STREET: String = "rest:west/1680#0"
const ALLEY: String = "1688:north|"
const TILE := Vector4i(0, 0, 10, -22)

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	each_side_names_its_row()
	a_side_is_filled_only_by_its_own_lot()
	one_building_stands_whichever_side_is_first()
	well_passage_spans_two_tiles()
	the_building_shows_while_any_side_does()
	a_row_that_does_not_fit_leaves_the_walls()
	print("street_row_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func streets() -> MapCatalogue:
	var map := MapCatalogue.new()
	for id: String in ["1685", "1680", "1688", "1642", "1669", "1670"]:
		map.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [41, -86, 0],
			"fields": {"terrain": ["CITY"]}, "exits": {}})
	return map

func each_side_names_its_row() -> void:
	for edge: String in [LANE, STREET, ALLEY]:
		check(StreetRow.on(edge) == ROW, edge + " belongs to the row")
	check(StreetRow.on("rest:west/1685#0").is_empty(), "another side belongs to no row")

func a_side_is_filled_only_by_its_own_lot() -> void:
	var lot := StreetRow.lot_of(StreetRow.row_of(ROW))
	check(lot.is_equal_approx(Rect2(41.0, -86.125, 1.5, 0.625)), "the lot is the stated footprint")
	var lane := Rect2(40.5, -86.5, 0.5, 1.0)
	check(StreetRow.fills(lot, lane, 2, Vector2(-86.125, -85.5)), "the lot fills what the way leaves")
	check(not StreetRow.fills(lot, lane, 2, Vector2(-86.5, -85.5)), "the lot fills no side with its way")
	check(not StreetRow.fills(lot, lane, 0, Vector2(-86.125, -85.5)), "the lot is not on the other side")
	check(StreetRow.fills(lot, Rect2(41.0, -86.5, 1.5, 0.375), 1, Vector2(41.0, 42.5)), "the lot fills the long side")

func one_building_stands_whichever_side_is_first() -> void:
	var map := streets()
	for order: Array in [[LANE, STREET, ALLEY], [STREET, ALLEY, LANE], [ALLEY, LANE, STREET]]:
		var node := Node3D.new()
		root.add_child(node)
		for at: int in order.size():
			StreetRow.join(node, str(order[at]), at, TILE, map)
		check(node.get_child_count() == 1, "one building stands for %s" % [order])
		var held := StreetRow.standing_in(node, ROW)
		check(held != null and held.get_child_count() == 3, "it has three houses")
		if held != null:
			check((held.get_meta(StreetRow.SIDES_META) as PackedInt32Array).size() == 3, "it answers for three sides")
			check((held.get_child(0) as Node3D).position.is_equal_approx(Vector3(28.0, 0.0, -35.0)), "it stands on its lot in the tile")
		node.free()

func well_passage_spans_two_tiles() -> void:
	var map := streets()
	for north: int in [-23, -22]:
		var tile := Vector4i(0, 0, 10, north)
		var node := Node3D.new()
		root.add_child(node)
		var made := StreetRow.join(node, "1670:east|", 0, tile, map)
		made += StreetRow.join(node, "rest:north/1642#0" if north == -23 else "rest:south/1669#0", 1, tile, map)
		var held := StreetRow.standing_in(node, "well_passage")
		var expected := "RowHouse_lodging" if north == -23 else "RowHouse_atelier"
		check(held != null and held.get_child_count() == 1 and str(held.get_child(0).name) == expected, "only %s stands in this tile" % expected)
		var sides := SideDraw.new()
		sides.instances = made.x
		sides.layers = made.y
		sides.uncount(node)
		check(made.x > 0 and sides.instances == 0 and sides.layers == 0, "unloading removes the row from both counts")
		sides.free()
		node.free()

func the_building_shows_while_any_side_does() -> void:
	var sides := SideDraw.new()
	var holder := Node3D.new()
	var house := Node3D.new()
	holder.add_child(house)
	StreetRow.share(holder, 0)
	StreetRow.share(holder, 2)
	StreetRow.share(holder, 2)
	sides.mask_holder(holder, PackedByteArray([0, SideDraw.ROWS_SHOWN, 0]))
	check(not house.visible, "it is hidden while all its sides are")
	sides.mask_holder(holder, PackedByteArray([0, 0, SideDraw.ROWS_SHOWN]))
	check(house.visible, "it shows with one side")
	holder.free()
	sides.free()

func a_row_that_does_not_fit_leaves_the_walls() -> void:
	check(not StreetRow.stands(ALLEY, SidePieces.new(), null), "no map, no row")
	check(not StreetRow.stands("1:west|2:east", SidePieces.new(), streets()), "a side of no row keeps its walls")
