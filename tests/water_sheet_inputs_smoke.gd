# tier: fast
extends "res://tests/test_support.gd"

# The sheet's inputs from a room's floor inputs (WaterShaders.sheet_inputs): the tint is the room's ground colour as it is
# (the sheet works in sRGB until its end), only water rooms get the room look, rapids and peat follow the terrain.

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var colour := Color(0.3, 0.4, 0.5)
	var river: Dictionary = WaterShaders.sheet_inputs({&"ground_color": colour, &"marsh": 0.0}, 4, 0)
	check_eq(river[&"tint"], Vector3(0.3, 0.4, 0.5), "the tint is the ground colour, not converted")
	check(river[&"room_look"] == true, "water gets the room look")
	check_eq(river[&"rapids"], 0.0, "a river is not rapids")
	var rapids: Dictionary = WaterShaders.sheet_inputs({&"ground_color": colour}, 6, 0)
	check_eq(rapids[&"rapids"], 1.0, "rapids are rapids")
	check(not WaterShaders.sheet_inputs({&"ground_color": colour}, 7, 0).has(&"room_look"), "a sea bottom keeps the plain sheet")
	var marsh: Dictionary = WaterShaders.sheet_inputs({&"marsh": 2.0}, 5, 0)
	check_eq(marsh[&"peat"], 1.0, "peat is a share")
	print("water_sheet_inputs_smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
