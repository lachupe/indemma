# tier: fast
extends "res://tests/test_support.gd"

const BASE: String = "778"
const OTHER: String = "779"
const HOUSES_WITH_TOWERS: Array[Array] = [
	["9177", "9178", "9179", "9180"],
	["11453", "11454", "11455", "11456", "11457", "11460", "11461", "11462", "11463", "11464"],
	["3764", "3765", "3766", "3767", "3780", "3781", "3782", "3783"],
	["115523", "115524", "115525"],
]

func _initialize() -> void: call_deferred("run")

func run() -> void:
	_two_rooms_wear_one_lid()
	_a_lid_that_does_not_fit_is_left_out()
	_no_lid_brings_a_wall()
	_a_joined_house_keeps_every_tower_body()
	_a_lid_beside_an_elven_room_leaves_it_its_elven_roof()
	_two_half_rooms_of_one_square_both_wear_their_roof()
	_a_one_roof_group_is_bound_to_the_rooms_of_the_map()
	end_test(0)

func _roof() -> MapRoof:
	var catalogue := MapCatalogue.new()
	var plan := HouseKitRoofs.lid_plan(BASE)
	for id: String in [BASE, OTHER]:
		catalogue.room_table.add(room_record(id, {"name": id, "fields": {"terrain": ["INDOORS"]}, "exits": {}}))
	var layout := MapLayout.new(catalogue)
	var frame := StringName(TypedRead.text(plan, "frame"))
	var at := TypedRead.dict(plan, "at")
	var cells: Array[Vector3i] = []
	for id: String in [BASE, OTHER]:
		var own := TypedRead.arr(at, id)
		var centre := Vector2(TypedRead.num_of(own[0]), TypedRead.num_of(own[1]))
		var cell := Vector3i(roundi(centre.x), roundi(centre.y), 0)
		layout.places.local[id] = cell
		layout.frames.frame_of[id] = frame
		layout.rects.realised[id] = frame
		layout.rects.centres[id] = centre
		layout.rects.sizes[id] = Vector2(TypedRead.num_of(own[2]), TypedRead.num_of(own[3]))
		cells.append(cell)
	catalogue.layout = layout
	var roof := MapRoof.new()
	roof.map_catalogue = catalogue
	roof.anchor_id = BASE
	roof.rooms.assign([BASE, OTHER])
	roof.cells.assign(cells)
	roof.covered_cells.assign(cells)
	return roof

func _two_rooms_wear_one_lid() -> void:
	var roof := _roof()
	var targets := HouseKitRoofs.over(roof)
	check_eq(targets.size(), 1, "two rooms of one house take one lid")
	if targets.size() == 1:
		check(not TypedRead.arr(TypedRead.dict(targets[0], "crown"), "placements").is_empty(), "the lid has pieces")
		HouseKitRoofs.keep_true(roof, targets)
		check(roof.own_measure.is_equal_approx(Vector3.ONE), "a lid over rooms drawn on their squares is not stretched: %s" % roof.own_measure)
	roof.free()

func _a_lid_that_does_not_fit_is_left_out() -> void:
	var roof := _roof()
	roof.map_catalogue.layout.rects.sizes[OTHER] = Vector2(0.5, 0.5)
	check(HouseKitRoofs.plain_lid(roof).is_empty(), "a room drawn at another size than the lid was written for keeps the older roof")
	roof.free()

func _no_lid_brings_a_wall() -> void:
	var table := TypedRead.dict_of(JsonFile.fixed(HouseKitRoofs.LIDS_PATH))
	var roofs := TypedRead.dict(table, "roofs")
	check(not roofs.is_empty(), "the lids are read")
	for key: String in roofs:
		check(not HouseKitCrown.walls_a_room(TypedRead.dict(roofs, key)), "lid %s stands no wall of a room, so no own wall is hidden by it" % key)

func _a_joined_house_keeps_every_tower_body() -> void:
	var towers := BuildingIndex.tower_bodies()
	for house: Array in HOUSES_WITH_TOWERS:
		var roof := MapRoof.new()
		roof.map_catalogue = MapCatalogue.new()
		roof.map_catalogue.set_meta(WayRecords.HELD, WayRecords.new())
		roof.anchor_id = house[0]
		var bodied: Dictionary[String, bool] = {}
		for i: int in house.size():
			var room: String = house[i]
			roof.rooms.append(room)
			roof.cells.append(Vector3i(i, 0, 0))
			if not TypedRead.arr(TypedRead.dict(towers, room), "placements").is_empty():
				bodied[room] = true
		check(not bodied.is_empty(), "house of %s has a tower to keep" % house[0])
		var found: Dictionary[String, bool] = {}
		for target: Dictionary in HouseKitCrown.bodies_beside(roof, roof.anchor_id, [], []):
			found[TypedRead.text(target, "body_of")] = true
		check_eq(found.size(), bodied.size(), "every tower of the house of %s stands" % house[0])
		for room: String in bodied:
			check(found.has(room), "the tower of room %s stands in a joined house" % room)
		roof.free()

## A made-up roof over `spots` (room -> [centre, size]) of one frame, each room on the square of its centre.
func _roof_over(frame: StringName, spots: Dictionary, cells: Array[Vector3i]) -> MapRoof:
	var catalogue := MapCatalogue.new()
	for id: String in spots:
		catalogue.room_table.add(room_record(id, {"name": id, "fields": {"terrain": ["INDOORS"]}, "exits": {}}))
	var layout := MapLayout.new(catalogue)
	var rooms: Array[String] = []
	for id: String in spots:
		layout.places.local[id] = cells[rooms.size()]
		layout.frames.frame_of[id] = frame
		layout.rects.realised[id] = frame
		layout.rects.centres[id] = spots[id][0]
		layout.rects.sizes[id] = spots[id][1]
		rooms.append(id)
	catalogue.layout = layout
	var roof := MapRoof.new()
	roof.map_catalogue = catalogue
	roof.anchor_id = rooms[0]
	roof.rooms.assign(rooms)
	roof.cells.assign(cells)
	roof.covered_cells.assign(cells)
	roof.covering = MapRoof.ELVEN_CULTURE
	return roof

func _a_lid_beside_an_elven_room_leaves_it_its_elven_roof() -> void:
	var one := Vector2.ONE
	var cells: Array[Vector3i] = [Vector3i(0, 0, 0), Vector3i(0, 2, 0), Vector3i(-1, 2, 0), Vector3i(0, -1, 0), Vector3i(0, 1, 0)]
	var roof := _roof_over(&"space:entranceway-inside-a-farmhouse", {"1385": [Vector2.ZERO, one], "1361": [Vector2(0, 2), one],
			"1387": [Vector2(-1, 2), one], "1388": [Vector2(0, -1), one], "108320": [Vector2(0, 1), one]}, cells)
	var targets := HouseKitRoofs.over(roof)
	check_eq(targets.size(), 2, "the farmhouse lid and the elven room's own roof are both drawn")
	if targets.size() == 2:
		check_eq(HouseKitRoofs.block_of(targets, roof.anchor_id), "1385", "the lid leads")
		check_eq(TypedRead.text(TypedRead.dict(targets[1], "crown"), "block"), "1361", "the elven room keeps its plan")
	roof.free()

func _two_half_rooms_of_one_square_both_wear_their_roof() -> void:
	var half := Vector2(0.5, 1.0)
	var cells: Array[Vector3i] = [Vector3i.ZERO, Vector3i.ZERO]
	var roof := _roof_over(&"space:the-grey-havens", {"1692": [Vector2(0.25, 0), half], "1693": [Vector2(-0.25, 0), half]}, cells)
	var targets := HouseKitRoofs.over(roof)
	check_eq(targets.size(), 2, "both half rooms of one square are roofed")
	if targets.size() == 2:
		check_eq(TypedRead.text(TypedRead.dict(targets[1], "crown"), "block"), "1693", "the second half wears its own plan")
	roof.free()

func _a_one_roof_group_is_bound_to_the_rooms_of_the_map() -> void:
	var catalogue := made_up_catalogue({"1": {}, "2": {}})
	var candidate := {"spaces": {"farm": {"one_roof": [[OverlayKeys.SERVER_PREFIX + "1001", OverlayKeys.SERVER_PREFIX + "1002"]]}}}
	OverlayKeys.bind_spaces(candidate, catalogue)
	var bound := TypedRead.dict(candidate, "spaces")
	check(bound.size() == 1 and TypedRead.arr(TypedRead.dict_of(bound.values()[0]), "one_roof") == [["1", "2"]],
			"a one_roof group names rooms of the map: %s" % [bound])
