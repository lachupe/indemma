# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check_eq(RoomMaterials.floor_on_ground("planks", true, RoomFloor.Bed.DRY), "", "A deck's floor is not laid on the dry bed under it")
	check_eq(RoomMaterials.floor_on_ground("flagstones", false, RoomFloor.Bed.DRY), "flagstones", "A room that is no bridge keeps its stated floor")
	for bed: RoomFloor.Bed in [RoomFloor.Bed.EXISTING, RoomFloor.Bed.WATER, RoomFloor.Bed.LAVA_FLOW]:
		check_eq(RoomMaterials.floor_on_ground("planks", true, bed), "planks", "Other beds are left as they were: %d" % bed)
	check_builders_floor()
	print("Dry bridge floor smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_builders_floor() -> void:
	var map: MapCatalogue = made_up_catalogue({"1": {}, "2": {"cell": Vector3i(1, 0, 0)}})
	BakedFixture.room_rows(map, {"1": {"bridge": true, "culture": "elven"}, "2": {"culture": "elven"}})
	var overlay := MapOverlay.new()
	overlay.looks = BakedRooms.looks(map)
	check_eq(RoomFloor.bridge_bed(map, "1"), RoomFloor.Bed.DRY, "The made-up bridge stands over a dry bed")
	check_eq(str(RoomMaterials.floor_look(map, overlay, "1")[RoomMaterials.CULTURE]), "", "A deck's builders pave no dry bed under it")
	check_eq(str(RoomMaterials.floor_look(map, overlay, "2")[RoomMaterials.CULTURE]), "elven", "A room that is no bridge keeps its builders' floor")
