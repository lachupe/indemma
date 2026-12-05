class_name WayOpening
extends RefCounted


const TABLE: String = "res://data/doorway_openings.json"
const LOOK_CLEAR_HALF: float = 1.35
const LOOK_CLEAR_TOP: float = 3.41
const LOOK_DEPTH: float = 1.12
const LOOK_MODELS: Dictionary = {"timber": "wallkits/timber/gate", "rough": "wallkits/rough/gate"}
const ARCH: String = "arch"
const SQUARE: String = "square"
const OPEN: String = "open"

static func of(file: String) -> Dictionary:
	file = file.simplify_path()
	if file.is_empty():
		return {}
	var drawn: String = drawn_file(file)
	if drawn.is_empty():
		return {"width": snappedf(2.0 * LOOK_CLEAR_HALF, 0.01), "height": LOOK_CLEAR_TOP, "shape": SQUARE, "depth": LOOK_DEPTH}
	var got: Variant = table().get(drawn)
	if not got is Dictionary:
		return {}
	return {"width": float(got["width"]), "height": float(got["height"]), "shape": str(got["shape"]), "depth": float(got.get("depth", 0.0))}

static func drawn_file(file: String) -> String:
	file = file.simplify_path()
	if not file.begins_with("look/"):
		return file
	return str(LOOK_MODELS.get(file.get_slice("/", 1), ""))

static func clear(file: String) -> Vector3:
	var got: Dictionary = of(file)
	if got.is_empty():
		push_error("WayOpening: no measured opening for %s (tools/doorway_openings.py)" % file)
		return Vector3.ZERO
	return Vector3(float(got["width"]) * 0.5, float(got["height"]), float(got["depth"]) * 0.5)

static func look_gate(look: String) -> String:
	return "res://assets/%s.glb" % LOOK_MODELS[look] if LOOK_MODELS.has(look) else ""

static func table() -> Dictionary:
	var doc: Variant = JsonFile.fixed(TABLE)
	return (doc as Dictionary).get("openings", {}) if doc is Dictionary else {}

const ARCHED_LEAF: String = "kit"
const PLAIN_LEAF: String = "dungeonkit/gate-door"
const ASPECT_TOLERANCE: float = 0.15
const BOARDS: Array[String] = ["plank", "slab", "field_gate", "palisade_gate"]
const PAIR_LEAF: String = "pair"
const BARS: Array[String] = ["iron_gate", "portcullis"]

static func leaf_models() -> Dictionary:
	var doc: Variant = JsonFile.fixed(TABLE)
	return (doc as Dictionary).get("leaves", {}) if doc is Dictionary else {}

static func model_name(leaf: WallKitRule.Leaf) -> String:
	return leaf.path.trim_prefix("res://assets/").trim_suffix(".glb")

static func model_fits(file: String, pair: bool, may_pair: bool, opening: Dictionary) -> bool:
	var got: Variant = leaf_models().get(file)
	if not got is Dictionary:
		return false
	var arch: bool = str(opening.get("shape", "")) == ARCH
	if (str((got as Dictionary)["shape"]) == ARCH) != arch:
		return false
	var width: float = float(opening.get("width", 0.0))
	var height: float = float(opening.get("height", 0.0))
	if width <= 0.0 or height <= 0.0:
		return false
	var single: float = width / float((got as Dictionary)["width"]) / (height / float((got as Dictionary)["height"]))
	var leaves_hung: int = 2 if pair or (may_pair and absf(log(single / 2.0)) < absf(log(single))) else 1
	return absf(single / leaves_hung - 1.0) <= ASPECT_TOLERANCE

static func fitted_leaf(kind: String, opening: Dictionary, owns: Array) -> Dictionary:
	var arch: bool = str(opening.get("shape", "")) == ARCH
	if kind == PAIR_LEAF:
		var got: Dictionary = fitted_leaf(ARCHED_LEAF, opening, owns)
		got["why"] = ("a kit's pair leaf: " + str(got["why"])) if not str(got["why"]).is_empty() else ("" if bool(got["own"]) else "a kit's pair leaf with no model of its own: the plain arched leaf")
		return got
	var own: bool = not owns.is_empty()
	for leaf: Variant in owns:
		own = own and leaf != null and model_fits(model_name(leaf), (leaf as WallKitRule.Leaf).pair, true, opening)
	if kind == ARCHED_LEAF:
		if own:
			return {"kind": kind, "own": true, "why": ""}
		if arch:
			return {"kind": kind, "own": false, "why": "the kit's own leaf is not of this arch's form or shape: the plain arched leaf" if not owns.has(null) else ""}
		return {"kind": "plank", "own": false, "why": "an arched leaf or a kit leaf out of shape in a %s opening: a plank" % opening.get("shape", "cut")}
	if kind in BARS:
		return {"kind": kind, "own": false, "why": ""} if arch else {"kind": "plank", "own": false, "why": "arched bars in a %s opening: a plank (no square bars model)" % opening.get("shape", "cut")}
	if kind == "timber_gate":
		var gate: WallKitRule.Leaf = WallKitRule.leaf_from(WallKitRule.TIMBER_GATE_LEAF)
		if arch:
			return {"kind": ARCHED_LEAF, "own": own, "why": "a square gate in an arch: an arched leaf"}
		if gate != null and not model_fits(model_name(gate), gate.pair, true, opening):
			return {"kind": "plank", "own": false, "why": "the timber gate's leaves out of their shape in this opening: a plank"}
		return {"kind": kind, "own": false, "why": ""}
	if kind in BOARDS and arch:
		return {"kind": ARCHED_LEAF, "own": own, "why": "a %s (square) in an arch: an arched leaf" % kind}
	return {"kind": kind, "own": false, "why": ""}

const PAIR_WIDTH: float = 2.0
const PAIRED: Array[String] = ["plank"]

static func leaves(kind: String, width: float) -> int:
	return 2 if kind in PAIRED and width > PAIR_WIDTH else 1
