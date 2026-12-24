# tier: fast
extends "res://tests/test_support.gd"

const FIXTURE: String = "res://tests/fixtures/parity/legend_garden.json"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var rows: Array = TypedRead.arr(TypedRead.dict_of(JsonFile.read(FIXTURE)), "rows")
	check(not rows.is_empty(), "The fixture has rows")
	for row_value: Variant in rows:
		var row: Dictionary = TypedRead.dict_of(row_value)
		var layout := MapLayout.new(MapCatalogue.new())
		layout.frames.frame_of["2"] = StringName(str(row["frame"]))
		var record: Dictionary = TypedRead.dict(row, "record").duplicate(true)
		LayoutPlacement.legend_garden(layout, record)
		check_eq(bool(record.get("legend_garden", false)), bool(row["garden"]), str(row["name"]))
	print("Legend garden parity smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
