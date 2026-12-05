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
## The looks whose doorway is a model rather than built (WallPieces.LOOK_PIECES' "gate"): the model's measured opening.
const LOOK_MODELS: Dictionary = {"timber": "wallkits/timber/gate"}
const ARCH: String = "arch"
const SQUARE: String = "square"
const OPEN: String = "open"

static var _openings: Dictionary = {}

## The opening the doorway piece of file `file` (under assets/, no extension; a look's "look/<look>/gate") cuts: {width, height, shape},
## {} for no piece or a piece the table does not know (the table is remade by tools/doorway_openings.py; a missing piece is its red).
static func of(file: String) -> Dictionary:
	file = file.simplify_path()       # a kit's file may reach out of wallkits/ (WallKitRule.DESOLATION: "wallkits/../props/...")
	if file.is_empty():
		return {}
	if file.begins_with("look/"):
		var look: String = file.get_slice("/", 1)
		if not LOOK_MODELS.has(look):
			return {"width": snappedf(2.0 * LOOK_CLEAR_HALF, 0.01), "height": LOOK_CLEAR_TOP, "shape": SQUARE, "depth": LOOK_DEPTH}
		file = str(LOOK_MODELS[look])
	var got: Variant = table().get(file)
	if not got is Dictionary:
		return {}
	return {"width": float(got["width"]), "height": float(got["height"]), "shape": str(got["shape"]), "depth": float(got.get("depth", 0.0))}

## The clear a leaf in the doorway piece of file `file` shuts, as the leaf hangers take it: half its width, its height, half its depth;
## Vector3.ZERO (and an error) where the table does not know the piece: tools/doorway_openings.py measures every doorway piece.
static func clear(file: String) -> Vector3:
	var got: Dictionary = of(file)
	if got.is_empty():
		push_error("WayOpening: no measured opening for %s (tools/doorway_openings.py)" % file)
		return Vector3.ZERO
	return Vector3(float(got["width"]) * 0.5, float(got["height"]), float(got["depth"]) * 0.5)

static func table() -> Dictionary:
	if _openings.is_empty():
		var text: String = FileAccess.get_file_as_string(TABLE)
		var doc: Variant = JSON.parse_string(text) if not text.is_empty() else null
		_openings = (doc as Dictionary).get("openings", {}) if doc is Dictionary else {}
	return _openings

## The leaf whose outline is arched where it names no model of its kit: the dungeon kit's plain leaf (CaveKit.door_leaf()), made for the
## packs' arch. A kit's own leaf model is made for its kit's own doorway and keeps its kind.
const ARCHED_LEAF: String = "kit"

## The leaf kind that fits opening `opening` for a door whose look says `kind` (`own`: the leaf is its kit's own model): the plain arched
## leaf in a square or open opening is a plank (its material kept: it would leave the opening's top corners open); any other the same.
static func fitted_kind(kind: String, opening: Dictionary, own: bool) -> String:
	if kind == ARCHED_LEAF and not own and str(opening.get("shape", ARCH)) != ARCH:
		return "plank"
	return kind
