# tier: fast
extends "res://tests/test_support.gd"

const FIXTURE: String = "res://tests/fixtures/parity/auto_display.json"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var rows: Array = (JsonFile.read(FIXTURE) as Dictionary).get("rows", [])
	check(not rows.is_empty(), "The fixture has rows")
	for row: Dictionary in rows:
		check_eq(LayoutPlacement.auto_display(float(row["scale"]), float(row["floor"]), bool(row["vertical"]), int(row["storeys"]), bool(row["in_instance"]),
				bool(row["hand_size"])),
				str(row["display"]), str(row["case"]))
	for row: Dictionary in (JsonFile.read(FIXTURE) as Dictionary).get("ancestors", []):
		check_eq(LayoutPlacement.under_instance(row["displays"] as Array), bool(row["inside"]), str(row["case"]))
	var record: Dictionary = {"box": {"low": Vector3i(3, -4, -2), "high": Vector3i(5, -4, 0)}}
	check_eq(LayoutPlacement.laid_storeys(record), 3, "The storeys of a laid box")
	print("Auto display smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
