# tier: fast
extends "res://tests/test_support.gd"

const BASE: String = "778"
const OTHER: String = "779"

func _initialize() -> void: call_deferred("run")

func run() -> void:
	_two_rooms_wear_one_lid()
	_a_lid_that_does_not_fit_is_left_out()
	_no_lid_brings_a_wall()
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
