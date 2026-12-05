"""FIX.922 (MAPEDIT.1358, the player: "the door does not quite fit the opening"): the rule a way's leaf and the opening its side cuts keep, read
off the shipped records (no game rule worked out again): a leaf in a doorway piece is as wide and as tall as the opening the piece cuts (the
row's `opening`: the edge's `doorway.opening`, KitFace.doorway() / WayOpening, or for a way with no piece the side stage's cut,
side_pieces.cut_of()), within TOLERANCE, and an arched leaf (WayOpening.ARCHED_LEAF with no model of its
kit) hangs only in an arched opening. A leaf in a way whose record names no opening (no piece and no cut the side stage made: the folk's door) is counted as
"unowned". tests/door_fit_ratchet.json holds the count; it
only falls.
"""

TOLERANCE = 0.02        # units: the leaf's size against the opening's, both rounded to the centimetre by their writers
ARCHED_LEAF = "kit"     # WayOpening.ARCHED_LEAF: the dungeon kit's plain leaf, arched
ARCH = "arch"


def leaf_row(row):
    """Whether side row `row` hangs a leaf that WayObject draws."""
    return (row.get("leaf") or {}).get("kind", "none") not in ("none", "") and row.get("drawer", "way_object") == "way_object"


def misfit(row, edge):
    """Why the leaf of side row `row` does not fit the opening of its edge record `edge`: "" where it fits, "unowned" where no opening is on
    the record, else the words ("width 1.3 in 2.7", "height ...", "arched leaf in a square opening")."""
    opening = row.get("opening") or (edge.get("doorway") or {}).get("opening") or {}      # the row's (either owner's), else the edge's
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
    seat = (leaf.get("per_face") or {}).get(leaf.get("hinge", "a")) or {}
    if leaf.get("kind") == ARCHED_LEAF and not seat.get("model") and opening.get("shape", ARCH) != ARCH:
        why.append("arched leaf in a %s opening" % opening.get("shape"))
    return ", ".join(why)


MODEL_DRAWN = "model-drawn"


def model_drawn(row):
    """Whether side row `row` has a leaf a model draws (drawer "model:<...>": a way-in model, a house, a miniature, an icon or a gem whose
    door it is; FIX.922 slice 5, A1: the stage's seat a model holds, way_records.set_walls()): WayObject draws no leaf there and nothing here
    measures it."""
    return (row.get("leaf") or {}).get("kind", "none") not in ("none", "") and str(row.get("drawer", "")).startswith("model:")


def report(rows, edges):
    """misfits() and, beside them, every leaf way a model draws as MODEL_DRAWN: they stay in view, never silently dropped (A1's condition)."""
    out = misfits(rows, edges)
    out.update({key: MODEL_DRAWN for key, row in rows.items() if model_drawn(row)})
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
