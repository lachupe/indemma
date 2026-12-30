from __future__ import annotations

import math

from bake.room_rules import wall_kits
from bake.edges import doorway_openings, kit_face

ARCHED_LEAF = "kit"
ASPECT_TOLERANCE = 0.15
BOARDS = ("plank", "slab", "field_gate", "palisade_gate")
PAIR_LEAF = "pair"
BARS = ("iron_gate", "portcullis")
TIMBER_GATE = "timber_gate"
PLANK = "plank"
UNCUT = "cut"


def model_name(leaf):
    return kit_face.model_file(wall_kits.leaf_path(leaf))


def model_fits(file, pair, may_pair, opening):
    got = doorway_openings.leaves().get(file)
    if not isinstance(got, dict):
        return False
    arch = str(opening.get("shape", "")) == doorway_openings.ARCH
    if (str(got["shape"]) == doorway_openings.ARCH) != arch:
        return False
    width = float(opening.get("width", 0.0))
    height = float(opening.get("height", 0.0))
    if width <= 0.0 or height <= 0.0:
        return False
    single = width / float(got["width"]) / (height / float(got["height"]))
    hung = 2 if pair or (may_pair and abs(math.log(single / 2.0)) < abs(math.log(single))) else 1
    return abs(single / hung - 1.0) <= ASPECT_TOLERANCE


def fitted_leaf(kind, opening, owns):
    arch = str(opening.get("shape", "")) == doorway_openings.ARCH
    if kind == PAIR_LEAF:
        got = fitted_leaf(ARCHED_LEAF, opening, owns)
        if got["why"]:
            got["why"] = "a kit's pair leaf: " + got["why"]
        elif not got["own"]:
            got["why"] = "a kit's pair leaf with no model of its own: the plain arched leaf"
        return got
    own = bool(owns)
    for leaf in owns:
        own = own and leaf is not None and model_fits(model_name(leaf), bool(leaf.get("pair", False)), True, opening)
    shape = opening.get("shape", UNCUT)
    if kind == ARCHED_LEAF:
        if own:
            return {"kind": kind, "own": True, "why": ""}
        if arch:
            return {"kind": kind, "own": False,
                    "why": "the kit's own leaf is not of this arch's form or shape: the plain arched leaf" if None not in owns else ""}
        if shape == doorway_openings.STEPPED:
            return {"kind": kind, "own": False, "why": "no leaf of each walled face's kit fits this stepped head and its material: a plain square leaf"}
        return {"kind": PLANK, "own": False, "why": "an arched leaf or a kit leaf out of shape in a %s opening: a plank" % shape}
    if kind in BARS:
        if arch:
            return {"kind": kind, "own": False, "why": ""}
        return {"kind": PLANK, "own": False, "why": "arched bars in a %s opening: a plank (no square bars model)" % shape}
    if kind == TIMBER_GATE:
        gate = wall_kits.leaf_from({"leaf": TIMBER_GATE})
        if arch:
            return {"kind": ARCHED_LEAF, "own": own, "why": "a square gate in an arch: an arched leaf"}
        if gate is not None and not model_fits(model_name(gate), bool(gate.get("pair", False)), True, opening):
            return {"kind": PLANK, "own": False, "why": "the timber gate's leaves out of their shape in this opening: a plank"}
        return {"kind": kind, "own": False, "why": ""}
    if kind in BOARDS and arch:
        return {"kind": ARCHED_LEAF, "own": own, "why": "a %s (square) in an arch: an arched leaf" % kind}
    return {"kind": kind, "own": False, "why": ""}
