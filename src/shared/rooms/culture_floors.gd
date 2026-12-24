class_name CultureFloors
extends RefCounted

const DEFAULT_VARIANT: String = "common"
const LOOKS: Dictionary = {
	"elven": {"common": {"look": 1, "picture": "res://assets/elven_floors/paving.jpg"}},
	"dwarven": {"common": {"look": 2}, "grand": {"look": 3}},
}
const NAMED: Dictionary = {
	"ruby": {"look": 1, "picture": "res://assets/dwarven_floors/ruby.jpg", "tile": 4.0, "level": 1.1},
	"homes": {"look": 1, "picture": "res://assets/dwarven_floors/homes.jpg", "tile": 4.0, "level": 0.95},
	"shrine": {"look": 1, "picture": "res://assets/dwarven_floors/shrine.jpg", "tile": 2.5, "level": 1.1},
	"market": {"look": 1, "picture": "res://assets/dwarven_floors/market.jpg", "tile": 1.6, "level": 0.75},
	"temple": {"look": 1, "picture": "res://assets/murals/east-temple-floor-flags.jpg", "tile": 4.0, "level": 1.0},
	"temple_panels": {"look": 1, "picture": "res://assets/murals/east-temple-floor-panels.jpg", "tile": 4.0, "level": 1.0},
}

static func _row(culture: String, variant: String) -> Dictionary:
	if NAMED.has(variant):
		return NAMED[variant] as Dictionary
	var rows: Dictionary = LOOKS.get(culture, {}) as Dictionary
	return rows.get(variant, rows.get(DEFAULT_VARIANT, {})) as Dictionary

static func look_of(culture: String, variant: String = "") -> int:
	return int(_row(culture, variant).get("look", 0))

static func picture_of(culture: String, variant: String = "") -> Texture2D:
	var path: String = str(_row(culture, variant).get("picture", ""))
	return load(path) as Texture2D if not path.is_empty() else null

static func pictures() -> PackedStringArray:
	var out := PackedStringArray()
	for rows: Variant in LOOKS.values():
		if rows is Dictionary:
			for row: Variant in (rows as Dictionary).values():
				var path: String = str((row as Dictionary).get("picture", "")) if row is Dictionary else ""
				if not path.is_empty() and not path in out:
					out.append(path)
	for row: Variant in NAMED.values():
		var path: String = str((row as Dictionary).get("picture", "")) if row is Dictionary else ""
		if not path.is_empty() and not path in out:
			out.append(path)
	return out

static func picture_scale(culture: String, variant: String = "") -> Vector2:
	var row: Dictionary = _row(culture, variant)
	return Vector2(float(row.get("tile", 3.5)), float(row.get("level", 0.6)))
