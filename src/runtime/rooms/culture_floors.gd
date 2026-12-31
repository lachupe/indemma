class_name CultureFloors
extends RefCounted
const LapSpy_culture_floors = preload("res://tools/lap_spy.gd")

static func look_of(culture: String, variant: String = "") -> int:
	LapSpy_culture_floors.lap("culture_floors:5")
	return FloorLook.culture_look_of(culture, variant)

static func picture_of(culture: String, variant: String = "") -> Texture2D:
	LapSpy_culture_floors.lap("culture_floors:8")
	var path: String = str(FloorLook.culture_row(culture, variant).get("picture", ""))
	LapSpy_culture_floors.lap("culture_floors:9")
	return load(path) as Texture2D if not path.is_empty() else null

static func pictures() -> PackedStringArray:
	LapSpy_culture_floors.lap("culture_floors:12")
	var out := PackedStringArray()
	LapSpy_culture_floors.lap("culture_floors:13")
	var table: Dictionary = FloorLook.culture_table()
	LapSpy_culture_floors.lap("culture_floors:14")
	var rows: Array = []
	LapSpy_culture_floors.lap("culture_floors:15")
	for variants: Variant in TypedRead.dict(table, "looks").values():
		LapSpy_culture_floors.lap("culture_floors:16")
		rows.append_array((variants as Dictionary).values())
	LapSpy_culture_floors.lap("culture_floors:17")
	rows.append_array(TypedRead.dict(table, "named").values())
	LapSpy_culture_floors.lap("culture_floors:18")
	for row: Variant in rows:
		LapSpy_culture_floors.lap("culture_floors:19")
		var path: String = str((row as Dictionary).get("picture", ""))
		LapSpy_culture_floors.lap("culture_floors:20")
		if not path.is_empty() and not path in out:
			LapSpy_culture_floors.lap("culture_floors:21")
			out.append(path)
	LapSpy_culture_floors.lap("culture_floors:22")
	return out

static func picture_scale(culture: String, variant: String = "") -> Vector2:
	LapSpy_culture_floors.lap("culture_floors:25")
	var row: Dictionary = FloorLook.culture_row(culture, variant)
	LapSpy_culture_floors.lap("culture_floors:26")
	return Vector2(float(row.get("tile", 3.5)), float(row.get("level", 0.6)))
