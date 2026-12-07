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

static func table() -> Dictionary:
	var doc: Variant = JsonFile.fixed(TABLE)
	return (doc as Dictionary).get("openings", {}) if doc is Dictionary else {}

const PAIR_WIDTH: float = 2.0

const PAIRED: Array[String] = ["plank"]

static func leaves(kind: String, width: float) -> int:
	return 2 if kind in PAIRED and width > PAIR_WIDTH else 1
