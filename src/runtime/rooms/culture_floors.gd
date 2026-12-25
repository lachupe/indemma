class_name CultureFloors
extends RefCounted

static func look_of(culture: String, variant: String = "") -> int:
	return FloorLook.culture_look_of(culture, variant)

static func picture_of(culture: String, variant: String = "") -> Texture2D:
	var path: String = str(FloorLook.culture_row(culture, variant).get("picture", ""))
	return load(path) as Texture2D if not path.is_empty() else null

static func pictures() -> PackedStringArray:
	var out := PackedStringArray()
	var table: Dictionary = FloorLook.culture_table()
	var rows: Array = []
	for variants: Variant in TypedRead.dict(table, "looks").values():
		rows.append_array((variants as Dictionary).values())
	rows.append_array(TypedRead.dict(table, "named").values())
	for row: Variant in rows:
		var path: String = str((row as Dictionary).get("picture", ""))
		if not path.is_empty() and not path in out:
			out.append(path)
	return out

static func picture_scale(culture: String, variant: String = "") -> Vector2:
	var row: Dictionary = FloorLook.culture_row(culture, variant)
	return Vector2(float(row.get("tile", 3.5)), float(row.get("level", 0.6)))
