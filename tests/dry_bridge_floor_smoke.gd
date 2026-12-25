# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check_eq(RoomFloors.floor_on_ground("planks", true, RoomFloor.Bed.DRY), "", "A deck's floor is not laid on the dry bed under it")
	check_eq(RoomFloors.floor_on_ground("flagstones", false, RoomFloor.Bed.DRY), "flagstones", "A room that is no bridge keeps its stated floor")
	for bed: RoomFloor.Bed in [RoomFloor.Bed.EXISTING, RoomFloor.Bed.WATER, RoomFloor.Bed.LAVA_FLOW]:
		check_eq(RoomFloors.floor_on_ground("planks", true, bed), "planks", "Other beds are left as they were: %d" % bed)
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
	check_numbers(map, overlay)

func check_numbers(map: MapCatalogue, overlay: MapOverlay) -> void:
	var city: int = GroundKinds.TYPES["CITY"]
	var hills: int = GroundKinds.TYPES["HILLS"]
	var under: Dictionary = FloorNumbers.numbers_as_drawn(laid_floor(map, overlay, "1", hills), "planks")
	check_eq(int(under["terrain_type"]), hills, "The floor numbers leave the dry bed its own ground, as the material does")
	check(not under.has(FloorLook.FLOOR_KIND), "The floor numbers hold no deck's floor on the dry bed")
	check(not FloorNumbers.numbers_as_drawn(laid_floor(map, overlay, "1", city), "").has(FloorLook.CULTURE_FLOOR),
		"The floor numbers hold no builders' floor on the dry bed")
	var room: Dictionary = FloorNumbers.numbers_as_drawn(laid_floor(map, overlay, "2", hills), "planks")
	check_eq(int(room["terrain_type"]), city, "A room that is no bridge has its stated floor in its numbers")
	check_eq(int(room[FloorLook.FLOOR_KIND]), FloorLook.kind_of_floor("planks"), "and its kind")

func laid_floor(map: MapCatalogue, overlay: MapOverlay, id: String, terrain_type: int) -> RoomFloor:
	var made := RoomFloor.new()
	made.catalogue = map
	made.overlay = overlay
	made.id = id
	made.key = GroundProducer.LAND
	made.laid = true
	made.input = {"hidden": false, "lift": 0.0, "params": {"terrain_type": terrain_type}}
	return made
