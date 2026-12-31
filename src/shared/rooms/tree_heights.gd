class_name TreeHeights
extends RefCounted
const LapSpy_tree_heights = preload("res://tools/lap_spy.gd")

const PATH: String = "res://data/tree_heights.json"
const TABLE: JSON = preload(PATH)
const ASKED: Dictionary[String, Array] = {
	"room": ["least", "most", "cap"],
	"room_spill": ["least", "most"],
	"wood": ["least", "most"],
	"shaded_wood": ["least", "most"],
	"dark_wood": ["least", "most"],
	"far_wood": ["least", "most"],
	"lone": ["least", "most"],
	"lone_in_words": ["least", "usual", "most"],
	"side_band": ["least", "most"],
	"side_band_young": ["least", "most"],
	"side_band_outlier": ["least", "most"],
	"side_band_hedge_tree": ["least", "most"],
	"side_band_thicket": ["most"],
	"hedge_tree": ["least", "most"],
	"barrier_leaning_wood": ["least", "most"],
	"barrier_windfall": ["least", "most"],
	"barrier_dark_wall": ["least", "most"],
	"barrier_deadwood": ["least", "most"],
	"barrier_saplings": ["least", "most"],
	"face_pine": ["least", "most"],
}

static func refused(data: Variant = TABLE.data) -> String:
	LapSpy_tree_heights.lap("tree_heights:30")
	var rows: Dictionary = TypedRead.dict(TypedRead.dict_of(data), "classes")
	LapSpy_tree_heights.lap("tree_heights:31")
	for growth: String in ASKED:
		LapSpy_tree_heights.lap("tree_heights:32")
		var row: Dictionary = TypedRead.dict(rows, growth)
		LapSpy_tree_heights.lap("tree_heights:33")
		for field: String in ASKED[growth]:
			LapSpy_tree_heights.lap("tree_heights:34")
			if TypedRead.num(row, field) <= 0.0:
				LapSpy_tree_heights.lap("tree_heights:35")
				return "TreeHeights: %s gives no %s height of %s, and no tree of it can be drawn" % [PATH, field, growth]
	LapSpy_tree_heights.lap("tree_heights:36")
	return ""

static func number(growth: String, field: String) -> float:
	LapSpy_tree_heights.lap("tree_heights:39")
	assert(ASKED.has(growth) and field in ASKED[growth], "TreeHeights.ASKED does not name the %s of %s" % [field, growth])
	LapSpy_tree_heights.lap("tree_heights:40")
	return TypedRead.num(TypedRead.dict(TypedRead.dict(TypedRead.dict_of(TABLE.data), "classes"), growth), field)

static func least(growth: String) -> float:
	LapSpy_tree_heights.lap("tree_heights:43")
	return number(growth, "least")

static func most(growth: String) -> float:
	LapSpy_tree_heights.lap("tree_heights:46")
	return number(growth, "most")

static func usual(growth: String) -> float:
	LapSpy_tree_heights.lap("tree_heights:49")
	return number(growth, "usual")

static func cap(growth: String) -> float:
	LapSpy_tree_heights.lap("tree_heights:52")
	return number(growth, "cap")

static func span(growth: String) -> Vector2:
	LapSpy_tree_heights.lap("tree_heights:55")
	return Vector2(least(growth), most(growth))

static func pair(growth: String) -> Array:
	LapSpy_tree_heights.lap("tree_heights:58")
	return [least(growth), most(growth)]

static func draw(growth: String, rng: RandomNumberGenerator) -> float:
	LapSpy_tree_heights.lap("tree_heights:61")
	return rng.randf_range(least(growth), most(growth))
