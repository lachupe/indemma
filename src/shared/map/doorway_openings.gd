class_name DoorwayOpenings
extends RefCounted

const TABLE: String = "res://data/doorway_openings.json"

static func look_gates() -> Dictionary:
	return WallKits.table()["look_gates"]

static func look_clear_half() -> float:
	return float(look_gates()["clear_half"])

static func look_clear_top() -> float:
	return float(look_gates()["clear_top"])

static func look_depth() -> float:
	return float(look_gates()["depth"])

static func look_models() -> Dictionary:
	return look_gates()["models"]

const ARCH: String = "arch"

const SQUARE: String = "square"

const OPEN: String = "open"


static func of(file: String) -> Dictionary:
	file = file.simplify_path()
	if file.is_empty():
		return {}
	var drawn: String = drawn_file(file)
	if drawn.is_empty():
		return {"width": snappedf(2.0 * look_clear_half(), 0.01), "height": look_clear_top(), "shape": SQUARE, "depth": look_depth()}
	var got: Variant = table().get(drawn)
	if not got is Dictionary:
		return {}
	return {"width": float(got["width"]), "height": float(got["height"]), "shape": str(got["shape"]), "depth": float(got.get("depth", 0.0))}

static func drawn_file(file: String) -> String:
	file = file.simplify_path()
	if not file.begins_with("look/"):
		return file
	return str(look_models().get(file.get_slice("/", 1), ""))

static func clear(file: String) -> Vector3:
	var got: Dictionary = of(file)
	if got.is_empty():
		push_error("DoorwayOpenings: no measured opening for %s (tools/doorway_openings.py)" % file)
		return Vector3.ZERO
	return Vector3(float(got["width"]) * 0.5, float(got["height"]), float(got["depth"]) * 0.5)

static func look_gate(look: String) -> String:
	var model: String = str(look_models().get(look, ""))
	return "" if model.is_empty() else "res://assets/%s.glb" % model

static func leaf_shapes() -> Dictionary:
	var doc: Variant = JsonFile.fixed(TABLE)
	return (doc as Dictionary).get("leaves", {}) if doc is Dictionary else {}

static func table() -> Dictionary:
	var doc: Variant = JsonFile.fixed(TABLE)
	return (doc as Dictionary).get("openings", {}) if doc is Dictionary else {}

const PAIR_WIDTH: float = 2.0

const PAIRED: Array[String] = ["plank"]

static func leaves(kind: String, width: float) -> int:
	return 2 if kind in PAIRED and width > PAIR_WIDTH else 1

const ROLLED: Array[String] = ["boulder", "heap"]
const PARTED: Array[String] = ["thicket", "branches", "burrow", "inlay", "rockdoor"]
const FAR_HUNG: Array[String] = ["slab", "furniture"]
const SWUNG_GATES: Array[String] = ["field_gate", "palisade_gate"]
const LEAF_SWING: float = PI * 80.0 / 180.0
const LEAF_DEPTH: float = 0.12
const BOULDER_ROLL: float = PI / 6.0
const BOULDER_PIVOT: float = 1.0
const BOULDER_LAP: float = 1.35
const BOULDER_LAP_LEAST: float = 1.2
const BOULDER_DEPTH: float = 2.2

static func boulder_across(width: float) -> float:
	return maxf(width * BOULDER_LAP, width + BOULDER_LAP_LEAST)

static func reach_in(leaf: Dictionary, window_depth: float) -> float:
	var kind := TypedRead.text(leaf, "kind")
	var size := TypedRead.arr(leaf, "size")
	if size.size() != 2:
		return 0.0
	var opening := Vector2(TypedRead.num_of(size[0]), TypedRead.num_of(size[1]))
	if opening.x <= 0.0 or opening.y <= 0.0:
		return 0.0
	var face: float = TypedRead.num(TypedRead.dict(leaf, "opening"), "depth", 0.0) * 0.5
	if kind in ROLLED:
		var far: float = opening.x * 0.5 + boulder_across(opening.x) * (BOULDER_PIVOT + 0.5)
		return far * sin(BOULDER_ROLL) + BOULDER_DEPTH * 0.5 * cos(BOULDER_ROLL)
	if kind in PARTED:
		return opening.x * 0.5
	if kind in FAR_HUNG:
		return opening.x - face
	if kind in SWUNG_GATES:
		return opening.x * sin(LEAF_SWING) + thickness(leaf) * 0.5 - window_depth * 0.5
	if kind in PAIRED:
		return face + opening.x / leaves(kind, opening.x)
	var model := TypedRead.dict(leaf, "model")
	var own: WallKits.Leaf = null
	match kind:
		"kit":
			own = WallKits.leaf_from(model)
		"timber_gate":
			own = WallKits.timber_gate_leaf()
		"iron_gate":
			own = WallKits.iron_gate_leaf()
		"portcullis":
			if model.has("lift_frame"):
				return 0.0
			own = WallKits.iron_gate_leaf()
		_:
			return 0.0
	return face + opening.x / (own.count_in(opening) if own != null else 1)

static func thickness(leaf: Dictionary) -> float:
	var size := TypedRead.arr(TypedRead.dict(leaf, "model"), "size")
	var said: float = TypedRead.num_of(size[2]) if size.size() == 3 else 0.0
	return said if said > 0.0 else LEAF_DEPTH
