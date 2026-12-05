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

## The leaf kind that fits opening `opening` for a door whose look says `kind` (`own`: the leaf is its kit's own model): the plain arched
## leaf in a square or open opening is a plank (its material kept: it would leave the opening's top corners open); any other the same.
static func fitted_kind(kind: String, opening: Dictionary, own: bool) -> String:
	if kind == ARCHED_LEAF and not own and str(opening.get("shape", ARCH)) != ARCH:
		return "plank"
	return kind

## Fable's design call on FIX.922 (the 2026-12-05 review, the user asleep): the leaf is scaled to the opening, no frame infill; an opening
## wider than this is shut by a pair of leaves, where the leaf kind has a pair (PAIRED), rather than one stretched board -- until the side
## stage has a narrower house-door doorway piece per kit to choose (a model request on FIX.922). A kit's own leaf model pairs by its shape
## (WayLid.hang_own_leaf()); the plain arched leaf does not (two arched tops do not fill one arch).
const PAIR_WIDTH: float = 2.0
const PAIRED: Array[String] = ["plank"]

## How many leaves of kind `kind` shut an opening `width` wide: 2 past PAIR_WIDTH where the kind has a pair, else 1.
static func leaves(kind: String, width: float) -> int:
	return 2 if kind in PAIRED and width > PAIR_WIDTH else 1
