class_name DoorwayOpenings
extends RefCounted
const LapSpy_doorway_openings = preload("res://tools/lap_spy.gd")

const TABLE: String = "res://data/doorway_openings.json"

static func look_gates() -> Dictionary:
	LapSpy_doorway_openings.lap("doorway_openings:7")
	return WallKits.table()["look_gates"]

static func look_clear_half() -> float:
	LapSpy_doorway_openings.lap("doorway_openings:10")
	return float(look_gates()["clear_half"])

static func look_clear_top() -> float:
	LapSpy_doorway_openings.lap("doorway_openings:13")
	return float(look_gates()["clear_top"])

static func look_depth() -> float:
	LapSpy_doorway_openings.lap("doorway_openings:16")
	return float(look_gates()["depth"])

static func look_models() -> Dictionary:
	LapSpy_doorway_openings.lap("doorway_openings:19")
	return look_gates()["models"]

const ARCH: String = "arch"

const SQUARE: String = "square"

const OPEN: String = "open"


static func of(file: String) -> Dictionary:
	LapSpy_doorway_openings.lap("doorway_openings:29")
	file = file.simplify_path()
	LapSpy_doorway_openings.lap("doorway_openings:30")
	if file.is_empty():
		LapSpy_doorway_openings.lap("doorway_openings:31")
		return {}
	LapSpy_doorway_openings.lap("doorway_openings:32")
	var drawn: String = drawn_file(file)
	LapSpy_doorway_openings.lap("doorway_openings:33")
	if drawn.is_empty():
		LapSpy_doorway_openings.lap("doorway_openings:34")
		return {"width": snappedf(2.0 * look_clear_half(), 0.01), "height": look_clear_top(), "shape": SQUARE, "depth": look_depth()}
	LapSpy_doorway_openings.lap("doorway_openings:35")
	var got: Variant = table().get(drawn)
	LapSpy_doorway_openings.lap("doorway_openings:36")
	if not got is Dictionary:
		LapSpy_doorway_openings.lap("doorway_openings:37")
		return {}
	LapSpy_doorway_openings.lap("doorway_openings:38")
	return {"width": float(got["width"]), "height": float(got["height"]), "shape": str(got["shape"]), "depth": float(got.get("depth", 0.0))}

static func drawn_file(file: String) -> String:
	LapSpy_doorway_openings.lap("doorway_openings:41")
	file = file.simplify_path()
	LapSpy_doorway_openings.lap("doorway_openings:42")
	if not file.begins_with("look/"):
		LapSpy_doorway_openings.lap("doorway_openings:43")
		return file
	LapSpy_doorway_openings.lap("doorway_openings:44")
	return str(look_models().get(file.get_slice("/", 1), ""))

static func clear(file: String) -> Vector3:
	LapSpy_doorway_openings.lap("doorway_openings:47")
	var got: Dictionary = of(file)
	LapSpy_doorway_openings.lap("doorway_openings:48")
	if got.is_empty():
		LapSpy_doorway_openings.lap("doorway_openings:49")
		push_error("DoorwayOpenings: no measured opening for %s (tools/doorway_openings.py)" % file)
		LapSpy_doorway_openings.lap("doorway_openings:50")
		return Vector3.ZERO
	LapSpy_doorway_openings.lap("doorway_openings:51")
	return Vector3(float(got["width"]) * 0.5, float(got["height"]), float(got["depth"]) * 0.5)

static func look_gate(look: String) -> String:
	LapSpy_doorway_openings.lap("doorway_openings:54")
	var model: String = str(look_models().get(look, ""))
	LapSpy_doorway_openings.lap("doorway_openings:55")
	return "" if model.is_empty() else "res://assets/%s.glb" % model

static func leaf_shapes() -> Dictionary:
	LapSpy_doorway_openings.lap("doorway_openings:58")
	var doc: Variant = JsonFile.fixed(TABLE)
	LapSpy_doorway_openings.lap("doorway_openings:59")
	return (doc as Dictionary).get("leaves", {}) if doc is Dictionary else {}

static func table() -> Dictionary:
	LapSpy_doorway_openings.lap("doorway_openings:62")
	var doc: Variant = JsonFile.fixed(TABLE)
	LapSpy_doorway_openings.lap("doorway_openings:63")
	return (doc as Dictionary).get("openings", {}) if doc is Dictionary else {}

const PAIR_WIDTH: float = 2.0

const PAIRED: Array[String] = ["plank"]

static func leaves(kind: String, width: float) -> int:
	LapSpy_doorway_openings.lap("doorway_openings:70")
	return 2 if kind in PAIRED and width > PAIR_WIDTH else 1

const ROLLED: Array[String] = ["boulder", "heap"]
const PARTED: Array[String] = ["thicket", "branches", "burrow", "inlay", "rockdoor"]
const FAR_HUNG: Array[String] = ["field_gate", "palisade_gate", "slab", "furniture"]
const BOULDER_ROLL: float = PI / 6.0
const BOULDER_PIVOT: float = 1.0
const BOULDER_LAP: float = 1.15
const BOULDER_DEPTH: float = 2.2

static func reach_in(leaf: Dictionary) -> float:
	LapSpy_doorway_openings.lap("doorway_openings:81")
	var kind := TypedRead.text(leaf, "kind")
	LapSpy_doorway_openings.lap("doorway_openings:82")
	var size := TypedRead.arr(leaf, "size")
	LapSpy_doorway_openings.lap("doorway_openings:83")
	if size.size() != 2:
		LapSpy_doorway_openings.lap("doorway_openings:84")
		return 0.0
	LapSpy_doorway_openings.lap("doorway_openings:85")
	var opening := Vector2(TypedRead.num_of(size[0]), TypedRead.num_of(size[1]))
	LapSpy_doorway_openings.lap("doorway_openings:86")
	if opening.x <= 0.0 or opening.y <= 0.0:
		LapSpy_doorway_openings.lap("doorway_openings:87")
		return 0.0
	LapSpy_doorway_openings.lap("doorway_openings:88")
	var face: float = TypedRead.num(TypedRead.dict(leaf, "opening"), "depth", 0.0) * 0.5
	LapSpy_doorway_openings.lap("doorway_openings:89")
	if kind in ROLLED:
		LapSpy_doorway_openings.lap("doorway_openings:90")
		var far: float = opening.x * (0.5 + BOULDER_LAP * (BOULDER_PIVOT + 0.5))
		LapSpy_doorway_openings.lap("doorway_openings:91")
		return far * sin(BOULDER_ROLL) + BOULDER_DEPTH * 0.5 * cos(BOULDER_ROLL)
	LapSpy_doorway_openings.lap("doorway_openings:92")
	if kind in PARTED:
		LapSpy_doorway_openings.lap("doorway_openings:93")
		return opening.x * 0.5
	LapSpy_doorway_openings.lap("doorway_openings:94")
	if kind in FAR_HUNG:
		LapSpy_doorway_openings.lap("doorway_openings:95")
		return opening.x - face
	LapSpy_doorway_openings.lap("doorway_openings:96")
	if kind in PAIRED:
		LapSpy_doorway_openings.lap("doorway_openings:97")
		return face + opening.x / leaves(kind, opening.x)
	LapSpy_doorway_openings.lap("doorway_openings:98")
	var model := TypedRead.dict(leaf, "model")
	LapSpy_doorway_openings.lap("doorway_openings:99")
	var own: WallKits.Leaf = null
	LapSpy_doorway_openings.lap("doorway_openings:100")
	match kind:
		"kit":
			LapSpy_doorway_openings.lap("doorway_openings:102")
			own = WallKits.leaf_from(model)
		"timber_gate":
			LapSpy_doorway_openings.lap("doorway_openings:104")
			own = WallKits.timber_gate_leaf()
		"iron_gate":
			LapSpy_doorway_openings.lap("doorway_openings:106")
			own = WallKits.iron_gate_leaf()
		"portcullis":
			LapSpy_doorway_openings.lap("doorway_openings:108")
			if model.has("lift_frame"):
				LapSpy_doorway_openings.lap("doorway_openings:109")
				return 0.0
			LapSpy_doorway_openings.lap("doorway_openings:110")
			own = WallKits.iron_gate_leaf()
		_:
			LapSpy_doorway_openings.lap("doorway_openings:112")
			return 0.0
	LapSpy_doorway_openings.lap("doorway_openings:113")
	return face + opening.x / (own.count_in(opening) if own != null else 1)
