class_name TreeHeights
extends RefCounted

const PATH: String = "res://data/tree_heights.json"

static func number(growth: String, field: String) -> float:
	var row: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PATH)), "classes"), growth)
	if not row.has(field):
		push_error("TreeHeights: %s has no %s of %s" % [PATH, field, growth])
	return TypedRead.num(row, field)

static func least(growth: String) -> float:
	return number(growth, "least")

static func most(growth: String) -> float:
	return number(growth, "most")

static func usual(growth: String) -> float:
	return number(growth, "usual")

static func cap(growth: String) -> float:
	return number(growth, "cap")

static func span(growth: String) -> Vector2:
	return Vector2(least(growth), most(growth))

static func pair(growth: String) -> Array:
	return [least(growth), most(growth)]

static func draw(growth: String, rng: RandomNumberGenerator) -> float:
	return rng.randf_range(least(growth), most(growth))
