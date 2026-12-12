# tier: fast
extends "res://tests/test_support.gd"

const FIXTURE: String = "res://tests/fixtures/parity/relief_height.json"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var doc: Dictionary = JsonFile.read(FIXTURE) as Dictionary
	var rows: Array = doc.get("rows", [])
	var within: float = doc.get("within", 0.0)
	check(not rows.is_empty(), "The fixture has rows")
	for index: int in rows.size():
		var row: Dictionary = rows[index]
		var relief: Array = row["relief"]
		var edge: Array = row["edge"]
		var at: PackedFloat64Array = PackedFloat64Array(row["at"] as Array)
		var height: float = ReliefHeight.drawn_height(PackedFloat32Array(relief), PackedFloat32Array(edge), Vector2(at[0], at[1]))
		var want: float = row["height"]
		check(absf(height - want) <= within, "Row %d at %s is drawn at %f, the fixture's %f" % [index, at, height, want])
	print("Relief height smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
