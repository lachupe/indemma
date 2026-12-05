class_name WayOpening
extends RefCounted

# FIX.922 (MAPEDIT.1358, the player: "the door does not quite fit the opening"): the ONE owner of the opening a way's doorway piece cuts in a
# side: {width, height, shape} ("arch" | "square" | "open"), measured on the piece's model by tools/doorway_openings.py into
# data/doorway_openings.json, or a look's built doorway (WallPieces.build_gate(): posts and a lintel round LOOK_CLEAR). KitFace.doorway()
# writes it on the edge's `doorway` as `opening` (the edge bake), and the way's window, its leaf's size and its leaf's shape follow it
# (WaySides.row()); nothing else sizes a leaf in a doorway piece. A way with no piece (a bare gap) has none: {} (FIX.922 slice 2).

const TABLE: String = "res://data/doorway_openings.json"
## A look's built doorway (WallPieces.build_gate(), which reads these): the clear between its posts and under its lintel, square.
const LOOK_CLEAR_HALF: float = 1.35
const LOOK_CLEAR_TOP: float = 3.41
## The built doorway's depth through the wall (WallPieces.GATE_DEPTH, its posts 1.6 of it: their depth).
const LOOK_DEPTH: float = 1.12
## The ONE list of the looks whose doorway is a model rather than built (FIX.922 review F1: the drawer's copy, WallPieces.MODELS' "gate", went
## out of step and the Cloak Room's rough gate was sized as the built one): look -> the model's file under assets/, no extension. WallPieces
## draws this file (look_gate()) and of() sizes the leaf from its measured opening; a second list of modelled look gates is forbidden
## (facts.json way.side_opening). A listed model that is not installed is an error, never the built gate in its place.
const LOOK_MODELS: Dictionary = {"timber": "wallkits/timber/gate", "rough": "wallkits/rough/gate"}
const ARCH: String = "arch"
const SQUARE: String = "square"
const OPEN: String = "open"

## The opening the doorway piece of file `file` (under assets/, no extension; a look's "look/<look>/gate") cuts: {width, height, shape},
## {} for no piece or a piece the table does not know (the table is remade by tools/doorway_openings.py; a missing piece is its red).
static func of(file: String) -> Dictionary:
	file = file.simplify_path()       # a kit's file may reach out of wallkits/ (WallKitRule.DESOLATION: "wallkits/../props/...")
	if file.is_empty():
		return {}
	var drawn: String = drawn_file(file)
	if drawn.is_empty():
		return {"width": snappedf(2.0 * LOOK_CLEAR_HALF, 0.01), "height": LOOK_CLEAR_TOP, "shape": SQUARE, "depth": LOOK_DEPTH}
	var got: Variant = table().get(drawn)
	if not got is Dictionary:
		return {}
	return {"width": float(got["width"]), "height": float(got["height"]), "shape": str(got["shape"]), "depth": float(got.get("depth", 0.0))}

## The model doorway file `file` (a doorway's `file`, under assets/, no extension) is drawn as: the file itself, a modelled look's model
## (LOOK_MODELS: "look/rough/gate" is "wallkits/rough/gate"), "" for a look whose doorway is built (WallPieces.build_gate()). KitFace.doorway()
## writes it on the edge's doorway as `drawn`, and the side stage sizes the piece's slot from that model (bake/side_kits.py way_piece(), FIX.922
## F1b: its own table of the looks' gate sizes deleted).
static func drawn_file(file: String) -> String:
	file = file.simplify_path()
	if not file.begins_with("look/"):
		return file
	return str(LOOK_MODELS.get(file.get_slice("/", 1), ""))

## The clear a leaf in the doorway piece of file `file` shuts, as the leaf hangers take it: half its width, its height, half its depth;
## Vector3.ZERO (and an error) where the table does not know the piece: tools/doorway_openings.py measures every doorway piece.
static func clear(file: String) -> Vector3:
	var got: Dictionary = of(file)
	if got.is_empty():
		push_error("WayOpening: no measured opening for %s (tools/doorway_openings.py)" % file)
		return Vector3.ZERO
	return Vector3(float(got["width"]) * 0.5, float(got["height"]), float(got["depth"]) * 0.5)

## The model a look's doorway is drawn as (LOOK_MODELS), its res:// path; "" where the look's doorway is built (WallPieces.build_gate()).
static func look_gate(look: String) -> String:
	return "res://assets/%s.glb" % LOOK_MODELS[look] if LOOK_MODELS.has(look) else ""

## The measured table's openings by file (JsonFile.fixed(): read once for the process, behind its lock).
static func table() -> Dictionary:
	var doc: Variant = JsonFile.fixed(TABLE)
	return (doc as Dictionary).get("openings", {}) if doc is Dictionary else {}

## The leaf whose outline is arched where it names no model of its kit: the dungeon kit's plain leaf (CaveKit.door_leaf()), made for the
## packs' arch. A kit's own leaf model is made for its kit's own doorway and keeps its kind.
const ARCHED_LEAF: String = "kit"
## The plain leaf's model, as the table's `leaves` names it (CaveKit.LEAF_FILE's node "door"); hung single (WayLid.hang_kit_leaf()).
const PLAIN_LEAF: String = "dungeonkit/gate-door"
## How far a model leaf may be drawn wider or narrower for its height than it was modelled (the user, 2026-12-05: "the door form has to
## pass"): past this its shape is not the model's any more. tools/door_fit.py ASPECT_TOLERANCE checks the same number.
const ASPECT_TOLERANCE: float = 0.15
## The leaves built to the opening's size (a board, a pair of boards, a slab of the wall, a field's or palisade's gate): square, no aspect of
## their own. A leaf of no kind here, not BOARDS and not a model (growth, rock, cloth, furniture, an inlay), has no outline to fit.
const BOARDS: Array[String] = ["plank", "slab", "field_gate", "palisade_gate"]
## DoorLook's word for a kit's own leaf modelled as one of a pair: fitted_leaf() makes it the kit's leaf (its pair model) or, out of shape, the
## plain arched leaf in an arch and a plank (a board pair past PAIR_WIDTH, leaves()) elsewhere. No row leaves the chooser as "pair".
const PAIR_LEAF: String = "pair"
const BARS: Array[String] = ["iron_gate", "portcullis"]

## The measured leaf models (tools/doorway_openings.py, the table's `leaves`): file -> {width, height, depth, shape}.
static func leaf_models() -> Dictionary:
	var doc: Variant = JsonFile.fixed(TABLE)
	return (doc as Dictionary).get("leaves", {}) if doc is Dictionary else {}

## The table's name of a leaf model `leaf` (its res:// path, no extension, under assets/).
static func model_name(leaf: WallKitRule.Leaf) -> String:
	return leaf.path.trim_prefix("res://assets/").trim_suffix(".glb")

## Whether the model leaf `file` (the table's name; `pair` modelled as one of a pair, `may_pair` hung as a pair where that is nearer its
## shape, WayLid.hang_own_leaf(); the plain leaf never) fits opening `opening`: its outline the opening's (arched only in an arch, square
## never in one) and drawn within ASPECT_TOLERANCE of its own aspect. An opening of no size (no piece: the side stage's cut, made later,
## never an arch, side_pieces.cut_of()) cannot show that a model keeps its shape: no model fits it (a board does).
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

## THE ONE CHOOSER of a leaf's form (FIX.922; the user, 2026-12-05: "the door form has to pass"): the leaf that hangs in opening `opening`
## ({} where no piece stands: the side stage's cut, never an arch) for a door whose look says `kind`, `owns` the kit's own leaf model of
## every face it may hang on (null where a face's kit has none). {kind, own (the kit's own model is drawn), why}. An arch gets an arched
## leaf: the kit's own arched model where it fits on every face, else the plain arched leaf (a board, a square model or a gate in an arch is
## that leaf, its material kept). A square or open opening gets a square leaf: a square model within ASPECT_TOLERANCE of its shape, else a board (plank);
## an arched leaf or the bars there is a plank (no square bars model exists: model request module:iron-gate-leaf-square). A leaf with no
## outline (growth, rock, cloth, furniture, an inlay) keeps its kind. A kit's pair leaf (PAIR_LEAF) is chosen as a kit leaf. WaySides.fitted()
## asks it; nothing else chooses a leaf's form.
static func fitted_leaf(kind: String, opening: Dictionary, owns: Array) -> Dictionary:
	var arch: bool = str(opening.get("shape", "")) == ARCH
	if kind == PAIR_LEAF:
		# A kit's own pair leaf (DoorLook: WallKitRule.leaf_of() with `pair`) is the kit's leaf model, hung as a pair (seat_details() carries
		# its `pair`, WayLid.hang_own_leaf() hangs two): chosen as a kit leaf, never drawn as two blocks (FIX.922 slice 6b's "pair" line).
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

## Fable's design call on FIX.922 (the 2026-12-05 review, the user asleep): the leaf is scaled to the opening, no frame infill; an opening
## wider than this is shut by a pair of leaves, where the leaf kind has a pair (PAIRED), rather than one stretched board -- until the side
## stage has a narrower house-door doorway piece per kit to choose (a model request on FIX.922). A kit's own leaf model pairs by its shape
## (WayLid.hang_own_leaf()); the plain arched leaf does not (two arched tops do not fill one arch).
const PAIR_WIDTH: float = 2.0
const PAIRED: Array[String] = ["plank"]

## How many leaves of kind `kind` shut an opening `width` wide: 2 past PAIR_WIDTH where the kind has a pair, else 1.
static func leaves(kind: String, width: float) -> int:
	return 2 if kind in PAIRED and width > PAIR_WIDTH else 1
