# tier: fast
extends "res://tests/test_support.gd"

const FIXTURE: String = "res://tests/fixtures/parity/ground_colours.json"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var rows: Dictionary = JsonFile.read(FIXTURE)
	var colours: Dictionary = rows.get("colours", {})
	check(not colours.is_empty(), "The fixture has rows")
	check_eq(GroundKinds.COLOURS, colours, "GroundKinds.COLOURS")
	check_eq(RoomFloor.COLORS, colours, "RoomFloor.COLORS")
	check_eq(GroundKinds.COLOUR_NONE, str(rows.get("none", "")), "GroundKinds.COLOUR_NONE")
	check_eq(RoomFloor.COLOUR_NONE, str(rows.get("none", "")), "RoomFloor.COLOUR_NONE")
	print("Ground colours parity smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
