"""FIX.922 (MAPEDIT.1358, the player: "the door does not quite fit the opening"): the rule a way's leaf and the opening its side cuts keep, read
off the shipped records (no game rule worked out again): a leaf in a doorway piece is as wide and as tall as the opening the piece cuts (the
row's `opening`: the edge's `doorway.opening`, KitFace.doorway() / WayOpening, or for a way with no piece the side stage's cut,
side_pieces.cut_of()), within TOLERANCE, and an arched leaf (WayOpening.ARCHED_LEAF with no model of its
kit) hangs only in an arched opening. A leaf in a way whose record names no opening (no piece and no cut the side stage made: the folk's door) is counted as
"unowned". tests/door_fit_ratchet.json holds the count; it
only falls.

The leaf's FORM fits too (the user, 2026-12-05: "About doors - but the door form has to pass"), both ways: an arched leaf hangs only in an
arched opening, a square leaf never in an arch (form()); and a leaf drawn from a model is not stretched past ASPECT_TOLERANCE of the model's
own aspect (distortion()), the model's bounds and outline as tools/doorway_openings.py measures them (the table's `leaves`). A board built to
any size (a plank, a pair of boards, a slab, a field gate) has no aspect of its own. The opening's shape is the table's: "arch" | "square" |
"open"; the measure cannot tell a round arch from a pointed one (both are "arch"), so neither can this check.
"""
import json
import os

TOLERANCE = 0.02        # units: the leaf's size against the opening's, both rounded to the centimetre by their writers
ARCHED_LEAF = "kit"     # WayOpening.ARCHED_LEAF: the dungeon kit's plain leaf, arched
ARCH = "arch"
SQUARE = "square"
ASPECT_TOLERANCE = 0.15  # a model leaf drawn more than 15% wider or narrower for its height than it was modelled is distorted
TABLE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "doorway_openings.json")
# What WayLooks / WayObject draw for a leaf kind (the checker's own reading of the drawer, not the decider's): a model (file under assets/,
# one leaf of a pair where `pair`), a board built to the opening (square, any size), or a leaf with no outline to fit (growth, rock, cloth,
# furniture, an inlay: they stand in or before the opening whatever its shape: no form). "kit" draws its seat's model where the row names one.
PLAIN_LEAF = "house_parts/mannish/door-leaf"
KIND_MODELS = {"kit": (PLAIN_LEAF, False), "timber_gate": ("house_parts/timber/gate-leaf", True),
               "iron_gate": ("house_parts/mannish/gate-leaf-iron", True), "portcullis": ("house_parts/mannish/gate-leaf-iron", True)}
BOARDS = ("plank", "pair", "slab", "field_gate", "palisade_gate")
GATE_MODELS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "house_kit", "bree_crowns.json")
_leaves = {}
_gates = {}


def leaf_models():
    """The measured leaf models (data/doorway_openings.json `leaves`): file -> {width, height, depth, shape}."""
    if not _leaves:
        with open(TABLE) as handle:
            _leaves.update(json.load(handle).get("leaves", {}))
    return _leaves


def gate_models():
    if not _gates:
        with open(GATE_MODELS) as handle:
            _gates.update(json.load(handle).get("gate_models", {}))
    return _gates


def lifted(row):
    frame = gate_models().get(row.get("key", ""), {}).get("lift_frame")
    return bool(frame) and any(face.get("frame") == frame for face in (row.get("faces") or {}).values())


def drawn(row):
    """What the leaf of side row `row` is drawn as: (form, model file, pair) -- form "arch" | "square" | "" (no outline), model "" for a
    board. Read for the face whose doorway the row's opening is: the hinge's, else the other where a low course's field gate
    (way_records.yard_face_gates()) takes the hinge's. That face's seat (leaf.per_face) answers over the row's leaf, as
    WayObject.seated_leaf() reads it: its kind, and a kit leaf's model where it names one, else the kind's."""
    if lifted(row):
        return SQUARE, "", False
    leaf = row.get("leaf") or {}
    per_face = leaf.get("per_face") or {}
    hinge = leaf.get("hinge", "a")
    doorway = [f for f in (hinge, *per_face) if (per_face.get(f) or {}).get("kind") != "field_gate"]
    seated = dict(leaf, **(per_face.get(doorway[0] if doorway else hinge) or {}))
    kind = seated.get("kind", "none")
    model = seated.get("model") if kind == "kit" else None
    own = str((leaf.get("hung") or {}).get("path", ""))
    if own.startswith("res://assets/") and own.endswith(".glb"):
        name, pair = own[len("res://assets/"):-len(".glb")], len(leaf["hung"].get("leaves") or []) == 2
    elif model and model.get("file"):
        name = str(model["file"]).replace("res://assets/", "")
        name = name[:-4] if name.endswith(".glb") else name
        pair = bool(model.get("pair"))
    elif kind in KIND_MODELS:
        name, pair = KIND_MODELS[kind]
    elif kind in BOARDS:
        return SQUARE, "", False
    else:
        return "", "", False
    got = leaf_models().get(name)
    return (got["shape"] if got else ""), name, pair


def form(row, opening):
    """Why the leaf's outline does not fit the opening's: "" where it does."""
    shape, _, _ = drawn(row)
    if shape == ARCH and opening.get("shape", ARCH) != ARCH:
        return "arched leaf in a %s opening" % opening.get("shape")
    if shape == SQUARE and opening.get("shape", ARCH) == ARCH:
        return "square leaf in an arch"
    return ""


def aspect(model, width, height, pair, may_pair=True):
    """How much wider for its height than modelled a model leaf `model` ({width, height}) is drawn filling `width` x `height`, as
    WayLid.hang_own_leaf() hangs it (one leaf, or a pair where `pair` or, `may_pair`, where two halves are nearer the model's shape; the
    plain leaf, WayLid.hang_kit_leaf(), always one), as a ratio."""
    import math
    tall = height / model["height"]
    single = width / model["width"] / tall
    leaves = 2 if pair or (may_pair and abs(math.log(single / 2.0)) < abs(math.log(single))) else 1
    return single / leaves


# An arched model leaf stretched out of its shape in an arch, where no arched leaf model of that shape exists yet: the form is right (an arch
# gets an arched leaf, never a board) and the shape waits on the model request named here (a row of docs/model-requests.md; FIX.922 waits on it).
# report() shows them as WAITS_MODEL, never silently; misfits() does not count them. An entry goes when its model lands and the chooser
# (WayOpening.fitted_leaf()) takes it.
WAITS_MODEL = {PLAIN_LEAF: "module:door-leaf-arched-narrow", "house_parts/mannish/gate-leaf-iron": "module:iron-gate-leaf-arched-wide"}
WAITS = "waits-model"


def waits_model(row, opening):
    """The model request the leaf of `row` waits on (an arched leaf in an arch, out of its shape, WAITS_MODEL), else ""."""
    shape, name, _ = drawn(row)
    if shape != ARCH or opening.get("shape", ARCH) != ARCH or name not in WAITS_MODEL or not distortion(row):
        return ""
    return WAITS_MODEL[name]


def distortion(row):
    """Why the model leaf of `row` is stretched out of its own shape: "" where it is within ASPECT_TOLERANCE (or no model)."""
    _, name, pair = drawn(row)
    size = (row.get("leaf") or {}).get("size") or []
    got = leaf_models().get(name)
    if not name or not got or len(size) != 2:
        return ""
    hung = (row.get("leaf") or {}).get("hung")
    if hung:
        return own_size(name, got, float(size[0]), float(size[1]), hung["leaves"])
    ratio = aspect(got, float(size[0]), float(size[1]), pair, name != PLAIN_LEAF)
    if abs(ratio - 1.0) > ASPECT_TOLERANCE:
        return "model %s drawn %.2f of its aspect" % (name, ratio)
    return ""


def own_size(name, model, width, height, leaves):
    """Why the leaves of a gate's own model do not fit its cut of `width` x `height`: WayObject.hang_own_gate() draws each at the size it was
    modelled times its stretch, never fitted to the cut, so each keeps its shape, together they span the cut and none ends short of its head.
    What rises over the head is the model's crest."""
    for leaf in leaves:
        ratio = abs(float(leaf["stretch"][0]) / float(leaf["stretch"][1]))
        if abs(ratio - 1.0) > ASPECT_TOLERANCE:
            return "model %s drawn %.2f of its aspect" % (name, ratio)
    spans = sum(model["width"] * abs(float(leaf["stretch"][0])) for leaf in leaves) / width
    if abs(spans - 1.0) > ASPECT_TOLERANCE:
        return "model %s spans %.2f of its cut's width" % (name, spans)
    reaches = min(model["height"] * abs(float(leaf["stretch"][1])) for leaf in leaves) / height
    if reaches < 1.0 - ASPECT_TOLERANCE:
        return "model %s reaches %.2f of its cut's height" % (name, reaches)
    return ""


def leaf_row(row):
    """Whether side row `row` hangs a leaf that WayObject draws."""
    return (row.get("leaf") or {}).get("kind", "none") not in ("none", "") and row.get("drawer", "way_object") == "way_object"


def misfit(row, edge):
    """Why the leaf of side row `row` does not fit the opening of its edge record `edge`: "" where it fits, "unowned" where no opening is on
    the record, else the words ("width 1.3 in 2.7", "height ...", "arched leaf in a square opening")."""
    opening = opening_of(row, edge)
    if not opening.get("width") or not opening.get("height"):
        return "unowned"
    leaf = row.get("leaf") or {}
    size = leaf.get("size") or []
    why = []
    if len(size) != 2:
        return "no leaf size"
    if abs(float(size[0]) - float(opening["width"])) > TOLERANCE:
        why.append("width %s in %s" % (size[0], opening["width"]))
    if abs(float(size[1]) - float(opening["height"])) > TOLERANCE:
        why.append("height %s in %s" % (size[1], opening["height"]))
    why.extend(w for w in (form(row, opening), "" if waits_model(row, opening) else distortion(row)) if w)
    return ", ".join(why)


def opening_of(row, edge):
    """The opening the leaf of `row` hangs in: the row's (either owner's), else its edge's doorway's; {} for none."""
    return row.get("opening") or (edge.get("doorway") or {}).get("opening") or {}


MODEL_DRAWN = "model-drawn"


def model_drawn(row):
    """Whether side row `row` has a leaf a model draws (drawer "model:<...>" as the edge step or ring_gates() gave it: an entrance model's or
    a house model's own door, a gem's gate): WayObject draws no leaf there and nothing here measures it (tools/model_door_check.gd does)."""
    return (row.get("leaf") or {}).get("kind", "none") not in ("none", "") and str(row.get("drawer", "")).startswith("model:")


def report(rows, edges):
    """misfits() and, beside them, every leaf way a model draws as MODEL_DRAWN and every leaf waiting on a model as "waits-model <request>"
    (WAITS_MODEL): they stay in view, never silently dropped."""
    out = misfits(rows, edges)
    out.update({key: MODEL_DRAWN for key, row in rows.items() if model_drawn(row)})
    for key, row in rows.items():
        if key not in out and leaf_row(row):
            wait = waits_model(row, opening_of(row, edges.get(key) or {}))
            if wait:
                out[key] = "%s %s" % (WAITS, wait)
    return out


def misfits(rows, edges):
    """{key: why} of every leaf row of `rows` (ways.json.gz sides rows by key) whose leaf does not fit, edges by key (edges.json.gz)."""
    out = {}
    for key, row in rows.items():
        if not leaf_row(row):
            continue
        why = misfit(row, edges.get(key) or {})
        if why:
            out[key] = why
    return out


OFFSET_LIMIT = 0.1
_openings = {}


def opening_models():
    if not _openings:
        with open(TABLE) as handle:
            _openings.update(json.load(handle).get("openings", {}))
    return _openings


def leaf_in_opening(row, edge):
    opening = opening_of(row, edge)
    if not opening.get("width") or not opening.get("height"):
        return {}
    leaf = row.get("leaf") or {}
    size = leaf.get("size") or []
    offsets = {}
    if len(size) == 2:
        offsets["width"] = round(abs(float(size[0]) - float(opening["width"])), 4)
        offsets["height"] = round(abs(float(size[1]) - float(opening["height"])), 4)
    op_depth = float(opening.get("depth", 0.0) or 0.0)
    drawn_file = "" if leaf.get("hung") or (row.get("by") or {}).get("ring_gate") else (edge.get("doorway") or {}).get("drawn") or ""
    table_depth = float((opening_models().get(drawn_file) or {}).get("depth", 0.0) or 0.0) if drawn_file else 0.0
    throat = table_depth if table_depth > 0.0 else op_depth
    leaf_op_depth = float((leaf.get("opening") or {}).get("depth", 0.0) or 0.0)
    hinge = str(leaf.get("hinge", ""))
    win = ((row.get("faces") or {}).get(hinge) or {}).get("window") or {}
    if throat > 0.0:
        if leaf_op_depth > 0.0:
            offsets["depth"] = round(abs(leaf_op_depth - throat) * 0.5, 4)
        else:
            win_depth = float(win.get("depth", 0.0) or 0.0)
            offsets["depth"] = round(max(0.0, (win_depth - throat) * 0.5), 4)
    if win.get("width") and win.get("height"):
        offsets["window_width"] = round(abs(float(win["width"]) - float(opening["width"])), 4)
        own = ((leaf.get("per_face") or {}).get(hinge) or {}).get("size") or []
        want = float(own[1]) if len(own) == 2 else float(opening["height"])
        offsets["window_height"] = round(abs(float(win["height"]) - want), 4)
    return offsets


def leaf_offsets(rows, edges, limit=OFFSET_LIMIT):
    out = {}
    for key, row in rows.items():
        if not leaf_row(row):
            continue
        bad = {axis: val for axis, val in leaf_in_opening(row, edges.get(key) or {}).items() if val > limit}
        if bad:
            out[key] = bad
    return out


def crossed(rows, ways, head, rec):
    import numpy as np

    from bake.side_pieces import side_pieces_file
    at = side_pieces_file.placed(head, rec)
    keys = head["edges"]
    closes = (rec["role"] & 0x80) != 0
    decks = getattr(ways, "decks", {})
    deck_of = np.array([decks.get(k, 0) for k in keys])[rec["edge"]]
    out = {}
    for key, row in rows.items():
        if not leaf_row(row) or str(row.get("drawer", "way_object")) != "way_object":
            continue
        depth = max([float((f.get("window") or {}).get("depth", 0.0)) for f in (row.get("faces") or {}).values()] or [0.0]) / 2.0
        for frame, (storey, deck), w, lets in ways.get(key, ()):
            pick = closes & (at["frame"] == frame) & (at["storey"] == storey) & (deck_of == deck)
            if lets:
                pick &= ~np.isin(rec["edge"], [i for i, k in enumerate(keys) if k in lets])
            idx = np.nonzero(pick)[0]
            if not len(idx):
                continue
            dx, dy = at["x"][idx] - w["cx"], at["y"][idx] - w["cy"]
            through = dx * w["ax"] + dy * w["ay"]
            along = -dx * w["ay"] + dy * w["ax"]
            inside = (np.abs(through) < depth) & (np.abs(along) < w["hw"])
            if inside.any():
                out[key] = out.get(key, 0) + int(inside.sum())
    return out
