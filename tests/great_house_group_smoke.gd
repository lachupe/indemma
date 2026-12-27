# tier: fast
extends "res://tests/test_support.gd"

const GREAT_HOUSE: String = "res://data/house_kit/hobbit/great-house.json"

var failed: bool = false

func _initialize() -> void:
	run.call_deferred()

func build_catalogue(storey_c: int = 0) -> MapCatalogue:
	var catalogue := MapCatalogue.new()
	var specs: Dictionary = {
		"10": {
			"cell": Vector3i(134, -88, 0),
			"size": Vector2(0.5, 1.0),
			"centre": Vector2(133.75, -88.0),
			"exits": {
				"north": {"flags": ["EXIT", "DOOR"], "outgoing": ["99"], "door_name": "", "door_flags": ["HIDDEN"]},
				"east": {"flags": ["EXIT"], "outgoing": ["11"], "door_name": "", "door_flags": []},
				"south": {"flags": ["EXIT", "DOOR"], "outgoing": ["12"], "door_name": "", "door_flags": ["HIDDEN"]},
			},
		},
		"11": {
			"cell": Vector3i(134, -88, 0),
			"size": Vector2(0.5, 1.0),
			"centre": Vector2(134.25, -88.0),
			"exits": {
				"west": {"flags": ["EXIT"], "outgoing": ["10"], "door_name": "", "door_flags": []},
			},
		},
		"12": {
			"cell": Vector3i(134, -89, storey_c),
			"size": Vector2(1.0, 1.0),
			"centre": Vector2(134.0, -89.0),
			"exits": {
				"north": {"flags": ["EXIT", "DOOR"], "outgoing": ["10"], "door_name": "", "door_flags": ["HIDDEN"]},
			},
		},
	}
	for id: String in specs:
		var spec: Dictionary = specs[id]
		var cell: Vector3i = spec["cell"]
		catalogue.room_table.add(room_record(id, {
			"name": id,
			"fields": {"terrain": ["INDOORS"]},
			"map_position_enu": [cell.x, cell.y, cell.z],
			"exits": spec["exits"],
		}))
	var layout := MapLayout.new(catalogue)
	catalogue.layout = layout
	catalogue.set_meta(PlacePeople.HELD, {"rooms": {"10": ["hobbit", "room reading"], "11": ["hobbit", "room reading"], "12": ["hobbit", "room reading"]}})
	for id: String in specs:
		var spec: Dictionary = specs[id]
		layout.places.local[id] = spec["cell"]
		layout.rects.sizes[id] = spec["size"]
		layout.rects.centres[id] = spec["centre"]
	return catalogue

func run() -> void:
	var map_grouped := build_catalogue(0)
	var ov_grouped: MapOverlay = RoomLook.adopt(MapOverlay.new())
	for rid: String in ["10", "11", "12"]:
		ov_grouped.data["rooms"][rid] = {"house_model": GREAT_HOUSE, "house_group": "g1"}
	var mb_grouped := MapBuildings.new()
	mb_grouped.catalogue = map_grouped
	mb_grouped.overlay = ov_grouped
	var parts_grouped: Array[Array] = mb_grouped.by_height(["10", "11", "12"])
	check_eq(parts_grouped.size(), 1, "shared house_group keeps mixed-scale rooms in one building")

	var map_plain := build_catalogue(0)
	var ov_plain: MapOverlay = RoomLook.adopt(MapOverlay.new())
	for rid: String in ["10", "11", "12"]:
		ov_plain.data["rooms"][rid] = {"house_model": GREAT_HOUSE}
	var mb_plain := MapBuildings.new()
	mb_plain.catalogue = map_plain
	mb_plain.overlay = ov_plain
	var parts_plain: Array[Array] = mb_plain.by_height(["10", "11", "12"])
	check_eq(parts_plain.size(), 2, "sharing house_model filename without house_group does not merge")

	var map_storey := build_catalogue(1)
	var mb_storey := MapBuildings.new()
	mb_storey.catalogue = map_storey
	mb_storey.overlay = ov_grouped
	var parts_storey: Array[Array] = mb_storey.by_height(["10", "11", "12"])
	check_eq(parts_storey.size(), 2, "different storeys never merge even with same house_group")

	print("great_house_group_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
