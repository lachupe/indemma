# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check_eq(RoomMaterials.floor_on_ground("planks", true, RoomFloor.Bed.DRY), "", "A deck's floor is not laid on the dry bed under it")
	check_eq(RoomMaterials.floor_on_ground("flagstones", false, RoomFloor.Bed.DRY), "flagstones", "A room that is no bridge keeps its stated floor")
	for bed: RoomFloor.Bed in [RoomFloor.Bed.EXISTING, RoomFloor.Bed.WATER, RoomFloor.Bed.LAVA_FLOW]:
		check_eq(RoomMaterials.floor_on_ground("planks", true, bed), "planks", "Other beds are left as they were: %d" % bed)
	print("Dry bridge floor smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
