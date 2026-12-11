class_name CultureFloors
extends RefCounted

## The paved floor of each people (FEAT.313): ONE table, culture -> variant -> floor look, read through look_of(). The Elves' paving
## picture (the user's of 2026-10-05, storage/openai-elven/floor, leaf paving) and the dwarves' two floors, drawn in the ground
## shader: `grand` (the great halls: regular stack-bond slabs, a border course, inlay lines) and `common` (ordinary towns, mines,
## outposts: straight courses of mixed rectangles). The bake says which variant a room is (materials.floor_look, written by
## tools/readings_materials.py from data/vocab/dwarven_floor_words.json); a room with none takes DEFAULT_VARIANT. A look is the ground
## shader's `culture_floor` number; a row with a `picture` also sets `culture_floor_picture`. A new people is a row here (and its
## look in terrain_body.gdshaderinc), never a branch on a culture elsewhere (tests/test_culture_floors.py forbids one). The land's
## streets say the same through bake/surface/road_surfaces.py's STREET_PEOPLE.

const DEFAULT_VARIANT: String = "common"
const LOOKS: Dictionary = {
	"elven": {"common": {"look": 1, "picture": "res://assets/elven_floors/paving.jpg"}},
	# FEAT.420 (ADR 0186, the user's pictures of 2026-11-30): the Blue Mountains' hall kinds, each a picture with its slab size (`tile`,
	# metres a picture spans) and brightness (`level`, toward the flags' mean of about 0.42).
	"dwarven": {"common": {"look": 2}, "grand": {"look": 3},
		"ruby": {"look": 1, "picture": "res://assets/dwarven_floors/ruby.jpg", "tile": 4.0, "level": 1.1},
		"homes": {"look": 1, "picture": "res://assets/dwarven_floors/homes.jpg", "tile": 4.0, "level": 0.95},
		"shrine": {"look": 1, "picture": "res://assets/dwarven_floors/shrine.jpg", "tile": 2.5, "level": 1.1},
		"market": {"look": 1, "picture": "res://assets/dwarven_floors/market.jpg", "tile": 1.6, "level": 0.75}},
	"mannish": {"temple": {"look": 1, "picture": "res://assets/murals/east-temple-floor-flags.jpg", "tile": 4.0, "level": 1.0},
		"temple_panels": {"look": 1, "picture": "res://assets/murals/east-temple-floor-panels.jpg", "tile": 4.0, "level": 1.0}},
}

static func _row(culture: String, variant: String) -> Dictionary:
	var rows: Dictionary = LOOKS.get(culture, {}) as Dictionary
	return rows.get(variant, rows.get(DEFAULT_VARIANT, {})) as Dictionary

## The shader's look number for a room of `culture` (and the bake's `variant`, "" for none), 0 where its people has no floor of its own.
static func look_of(culture: String, variant: String = "") -> int:
	return int(_row(culture, variant).get("look", 0))

## The picture a culture's look is drawn from, or null where it is drawn in the shader.
static func picture_of(culture: String, variant: String = "") -> Texture2D:
	var path: String = str(_row(culture, variant).get("picture", ""))
	return load(path) as Texture2D if not path.is_empty() else null

## How many metres one tile of a picture look spans and how its colours are pitched: (tile, level), the shader's defaults where the
## row says none.
static func picture_scale(culture: String, variant: String = "") -> Vector2:
	var row: Dictionary = _row(culture, variant)
	return Vector2(float(row.get("tile", 3.5)), float(row.get("level", 0.6)))
