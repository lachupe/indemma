"""Battlements (FEAT.322, first slice): the one rule of what a wall walk's or a tower top's closed sides are, read from data, never a room list.

The user, 2026-11-19 (FEAT.322's questions): the inner side of a wall walk gets a knee-high stone kerb; reuse the installed parapets where they
fit. The user, 2026-12-01 ("ok", to "May FEAT.322's bake step (outer side a waist-high crenellated run, inner side a knee-high kerb) be built now
with the Last Bridge fort 5633/5634 as the trial?").

  which rooms   a battlement room: its NAME names battlements, a rampart, a parapet, crenellations or a wall walk (NAME; the name, not a
                sentence of its words, which as often look up at the wall: "the battlements above you"), it stands a storey or more over its
                frame's ground (its frame row's storey > 0: a street called Rampart Road is no walk) and it is open to the sky (its frame row's
                sky, KitFace.outdoors() on the edge, or a face the edge bake left unroofed).
  which side    a closed side of such a room (no way through it) faces IN where the strip of one cell beyond it holds a room of the same frame,
                lower down, open to the sky and named as the place's inside (YARD: its courtyard, bailey, ward, the road inside the walls):
                there a knee-high kerb (KERB). Every other closed side faces OUT (the land or the road before the gates, the roofs of the fort's
                halls, a drop): there a waist-high crenellated run (RUN).
  the pieces    the run is an installed merlon module laid corner to corner (PIECES, by the face's wall kit and whether it is ruined); the kerb a
                plain course of the kit's stone (side_kits.parapet()). Never room high: every piece stands at most MOST over the walk's floor.

with_facts() is the one entry: side_kits.decide() and record() read the edge through it, so a battlement face carries `low` (its height, the
FIX.441 low-side path: no field wall, no post, a way may run beside it) and `battlement` (RUN or KERB), and a battlement face the edge bake gave
no kit facts (116945 Crumbling Battlement: its sides were open over the drop) gets plain worked-stone facts. tests/test_battlements.py holds it.
"""
from __future__ import annotations

import re

from bake.shared import vocab

RUN, KERB = "run", "kerb"
NAME = re.compile(r"\bbattlements?\b|\bramparts?\b|\bparapets?\b|\bcrenel+ations?\b|\bwall[- ]walks?\b", re.I)
KERB_LOW = 0.5                  # the inner kerb's height over the walk's floor: knee high (the user, 2026-11-19)
MOST = 1.8                      # FEAT.322 "Heights": no battlement piece over 1.8 m over the walk (a figure of 1.8 sees out)
STOREY, SKY = 4, 8              # a frame row's storey and sky (side_frames.ROW)
OPEN = "open"
YARD = re.compile(r"\b(?:court ?yards?|yards?|bailey|ward|square|(?:inside|within) the walls?)\b", re.I)
CLOSED_KINDS = ("closed", "void")
SIDES = vocab.directions(4)     # the compass (data/vocab/directions.json)
OPPOSITE = vocab.opposite(4)
PROPS = "../props/"             # a run's file under assets/wallkits/ (side_kits.WALLKITS) when it is a prop's model

# The run, by look: (file under assets/wallkits/, its height over the floor, its depth across as a share of its own). The heights are waist high:
# the merlons at most MOST, the embrasures lower. Reused, installed models (skill indemma-manage-assets, FEAT.322 "Reused"):
#   ruined Mannish    models-1123's Battlement_Mannish_Ruined (module:battlement-mannish-ruined): 4 x 1.38 x 1.03 m, laid at its own height and
#                     0.6 of its depth (its row: "1.3 x height and 0.58 x depth ... for FEAT.322 to decide": the depth only, waist high as it is)
#   ruined Dunedain   mapedit-models-1115's Numenorean_Battlement_Ruined: a crest made to sit on a wall (0.92 m), raised to waist height
#   kept elven        low_walls/parapet-elven (FIX.71, 1.7 m), kept Men's low_walls/parapet-mannish (grey ashlar, 1.7 m)
PIECES = {
    "mannish_ruined": (PROPS + "meshy-models-1123/Battlement_Mannish_Ruined", 1.38, 0.6),
    "numenorean_ruined": (PROPS + "meshy-mapedit-models/Numenorean_Battlement_Ruined", 1.3, 1.0),
    "elven": ("low_walls/parapet-elven", 1.7, 1.0),
    "kept": ("low_walls/parapet-mannish", 1.7, 1.0),
}

# The kit facts of a battlement face the edge bake gave none (KitFace.of() returned {}: a "none" closure over the drop): worked stone of the
# Dunedain (FEAT.322 "the look": Arnor's, Rhudaur's and Cardolan's ruins default to Dunedain), unroofed, as a stone side of an open room (cause
# "stone", not built); its ruined variant where the room's name says it is in ruins (RUINED_NAME: 116945 Crumbling Battlement).
PLAIN_FACTS = {"built": False, "cause": "stone", "face_kit": "numenorean", "family": "worked", "hewn": False, "kit": "numenorean", "look": "",
               "palette": "", "plain": False, "roofed": False, "saturation": -1.0, "tint": [1.0, 1.0, 1.0]}
RUINED_NAME = re.compile(r"\b(?:crumbling|ruin(?:ed|s)?|decay(?:ing|ed)|broken|fallen|eroded|collapsed)\b", re.I)


def room_is(world, rid, outdoors=False, facts=None):
    """Whether room `rid` of `world` is a battlement room (the module's "which rooms"); `outdoors` the edge's KitFace.outdoors() of its face,
    `facts` its face's kit facts (an unroofed face is open)."""
    room = (world.get("rooms") or {}).get(rid)
    row = (world.get("frame_rows") or {}).get(rid)
    if not room or row is None or len(row) <= SKY or int(row[STOREY]) <= 0 or not NAME.search(room.get("name") or ""):
        return False
    return row[SKY] == OPEN or bool(outdoors) or (facts is not None and not facts.get("roofed", True))


def rect(row):
    """A frame row's rectangle [west, south, east, north] in cells (north is +y)."""
    w, s = float(row[0]), float(row[1])
    return (w, s, w + float(row[2]), s + float(row[3]))


def beyond(row, side):
    """The strip of one cell beyond side `side` of frame row `row`."""
    w, s, e, n = rect(row)
    return {"north": (w, n, e, n + 1.0), "south": (w, s - 1.0, e, s), "east": (e, s, e + 1.0, n), "west": (w - 1.0, s, w, n)}[side]


def faces_in(world, rid, side):
    """Whether side `side` of battlement room `rid` faces in: a room of its frame lies in the strip beyond it, lower down, open to the sky and
    named as the place's inside (YARD)."""
    rows = world.get("frame_rows") or {}
    here = rows[rid]
    x0, y0, x1, y1 = beyond(here, side)
    for other, row in rows.items():
        if other == rid or len(row) <= SKY or int(row[STOREY]) >= int(here[STOREY]) or row[SKY] != OPEN:
            continue
        if not YARD.search(((world.get("frame_facts") or world.get("rooms") or {}).get(other) or {}).get("name") or ""):
            continue
        w, s, e, n = rect(row)
        if min(x1, e) - max(x0, w) > 1e-6 and min(y1, n) - max(y0, s) > 1e-6:
            return True
    return False


def side_of(world, e, k):
    """RUN or KERB for face `k` ("a" or "b") of closed edge `e` where its room is a battlement room, else None."""
    if e.get("kind") not in CLOSED_KINDS or not e.get(k):
        return None
    side = e.get("dir_a") if k == "a" else (e.get("dir_b") or OPPOSITE.get(e.get("dir_a") or ""))
    if side not in SIDES or not room_is(world, e[k], e.get("outdoors_" + k), e.get("kit_" + k)):
        return None
    return KERB if faces_in(world, e[k], side) else RUN


def piece_of(kit, ruined):
    """(file, height, depth share) of the run on a face of wall kit `kit` (the face's, its ruined variant chosen: side_kits.ruined_of())."""
    kit = str(kit or "")
    if kit in PIECES:
        return PIECES[kit]
    if ruined or kit.endswith("_ruined"):
        return PIECES["numenorean_ruined" if kit.startswith(("numenorean", "elven", "dwarven")) else "mannish_ruined"]
    return PIECES["elven" if kit.startswith("elven") else "kept"]


def with_facts(world, e):
    """Edge `e` as side_kits reads it: each battlement face's kit facts carry `battlement` (RUN or KERB) and `low` (the piece's height over the
    floor), a battlement face with none gets PLAIN_FACTS. `e` itself where no face is a battlement room's."""
    out = None
    for k in ("a", "b"):
        how = side_of(world, e, k)
        if how is None:
            continue
        facts = dict(e.get("kit_" + k) or PLAIN_FACTS)
        if not e.get("kit_" + k) and RUINED_NAME.search(((world.get("rooms") or {}).get(e[k]) or {}).get("name") or ""):
            facts["kit"] = facts["face_kit"] = PLAIN_FACTS["kit"] + "_ruined"
        facts["battlement"] = how
        facts["low"] = KERB_LOW if how == KERB else piece_of(facts.get("face_kit") or facts.get("kit"), False)[1]
        out = dict(out or e)
        out["kit_" + k] = facts
    return out or e

