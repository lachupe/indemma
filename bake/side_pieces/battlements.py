"""Battlements (FEAT.322, first slice): the one rule of what a wall walk's or a tower top's closed sides are, read from data, never a room list.

The user, 2026-11-19 (FEAT.322's questions): the inner side of a wall walk gets a knee-high stone kerb; reuse the installed parapets where they
fit. The user, 2026-12-01 ("ok", to "May FEAT.322's bake step (outer side a waist-high crenellated run, inner side a knee-high kerb) be built now
with the Last Bridge fort 5633/5634 as the trial?").

  which rooms   a battlement room: its NAME names battlements, a rampart, a parapet, crenellations or a wall walk (NAME), or its words say
                that you lean on one (LEAN; no other sentence of its words, which as often look up at the wall: "the battlements above you"),
                it stands a storey or more over its
                frame's ground (its frame row's storey > 0 or floor >= LEVEL_HEIGHT - 0.5: a street called Rampart Road is no walk) and it is open to the sky (its frame row's
                sky, KitFace.outdoors() on the edge, or a face the edge bake left unroofed).
  which side    a closed side of such a room (no way through it) faces IN where the strip of one cell beyond it holds a room of the same frame,
                lower down, open to the sky and named as the place's inside (YARD: its courtyard, bailey, ward, the road inside the walls):
                there a knee-high kerb (KERB), but in a room whose words say you lean on one (LEAN), whose every closed side is
                the run. Every other closed side faces OUT (the land or the road before the gates, the roofs of the fort's
                halls, a drop): there a waist-high crenellated run (RUN).
  the pieces    the run is an installed merlon module laid corner to corner (PIECES, by the face's wall kit and whether it is ruined); the kerb a
                plain course of the kit's stone (side_kits.parapet()). Never room high: every piece stands at most MOST over the walk's floor.

with_facts() is the one entry: side_kits.decide() and record() read the edge through it, so a battlement face carries `low` (its height, the
FIX.441 low-side path: no field wall, no post, a way may run beside it) and `battlement` (RUN or KERB), and a battlement face the edge bake gave
no kit facts (116945 Crumbling Battlement: its sides were open over the drop) gets plain worked-stone facts, in the kit
of its place where one stands under the open sky (placed_kits()). tests/test_battlements.py holds it.
"""
from __future__ import annotations

import re

from bake.room_rules import wall_kits
from bake.shared import grid, vocab
from bake.side_pieces.ruined_kits import RUINED_KITS

RUN, KERB = "run", "kerb"
NAME = re.compile(r"\bbattlements?\b|\bramparts?\b|\bparapets?\b|\bcrenel+ations?\b|\bwall[- ]walks?\b", re.I)
LEAN = re.compile(r"\byou\s+lean\s+(?:on|against|over)\s+(?:the|a|this)\s+(?:battlements?|ramparts?|parapets?)\b", re.I)
KERB_LOW = 0.5
MOST = 1.8
STOREY, FLOOR, SKY = 4, 5, 8
ELEVATED_WALK = grid.LEVEL_HEIGHT - 0.5
OPEN = "open"
YARD = re.compile(r"\b(?:court ?yards?|yards?|bailey|ward|square|(?:inside|within) the walls?)\b", re.I)
SPIKE_WORDS = re.compile(r"\b(?:spikes?|stakes?|palisades?)\b", re.I)
WATCH_RAIL_WORDS = re.compile(r"\b(?:rails?|railings?|leather\s+strips?)\b", re.I)
WATCH_RAIL = "woodsman_rail"
WATCH_LOW = 0.98
CLOSED_KINDS = ("closed", "void")
SIDES = vocab.directions(4)
OPPOSITE = vocab.opposite(4)
PROPS = "../props/"

PIECES = {
    "old_stone": ("../house_parts/old_stone/battlement", 1.38, 1.0),
    "old_stone_blind": ("../house_parts/old_stone/battlement", 1.38, 1.0),
    "old_stone_ruined": ("../house_parts/old_stone/battlement-ruined", 1.38, 1.0),
    "mannish_ruined": (PROPS + "meshy-models-1123/Battlement_Mannish_Ruined", 1.38, 0.6),
    "numenorean_ruined": (PROPS + "meshy-mapedit-models/Numenorean_Battlement_Ruined", 1.3, 1.0),
    "elven": ("low_walls/parapet-elven", 1.7, 1.0),
    "kept": ("low_walls/parapet-mannish", 1.7, 1.0),
    "earth": ("low_walls/earth-wall-crest", 1.2, 1.0),
    "earth_stakes": (PROPS + "meshy-models-1123/Breastwork_Timber_Stakes", 1.8, 1.0),
}

PLAIN_FACTS = {"built": False, "cause": "stone", "face_kit": "numenorean", "family": "worked", "hewn": False, "kit": "numenorean", "look": "",
               "palette": "", "plain": False, "roofed": False, "saturation": -1.0, "tint": [1.0, 1.0, 1.0]}
RUINED_NAME = re.compile(r"\b(?:crumbling|ruin(?:ed|s)?|decay(?:ing|ed)|broken|fallen|eroded|collapsed)\b", re.I)


def room_is(world, rid, outdoors=False, facts=None):
    """Whether room `rid` of `world` is a battlement room (the module's "which rooms"); `outdoors` the edge's KitFace.outdoors() of its face,
    `facts` its face's kit facts (an unroofed face is open)."""
    room = (world.get("rooms") or {}).get(rid)
    row = (world.get("frame_rows") or {}).get(rid)
    if not room or row is None or len(row) <= SKY or (int(row[STOREY]) <= 0 and float(row[FLOOR]) < ELEVATED_WALK) or not (NAME.search(room.get("name") or "") or LEAN.search(room.get("text") or "")):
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
    strip = grid.sized(beyond(here, side))
    for other, row in rows.items():
        if other == rid or len(row) <= SKY or int(row[STOREY]) >= int(here[STOREY]) or row[SKY] != OPEN:
            continue
        if not YARD.search(((world.get("frame_facts") or world.get("rooms") or {}).get(other) or {}).get("name") or ""):
            continue
        if grid.rects_overlap(strip, tuple(float(v) for v in row[:4])):
            return True
    return False


def placed_kits(frames):
    """{room: {people's kit: place's kit}} of the rooms of `frames` whose place's kits stand under the open sky too (wall_kits.placed_open())."""
    return {rid: wall_kits.placed_kits([fid]) for fid, frame in frames.items() if wall_kits.placed_open([fid]) for rid in frame["rooms"]}


def side_of(world, e, k):
    """RUN or KERB for face `k` ("a" or "b") of closed edge `e` where its room is a battlement room, else None."""
    if e.get("kind") not in CLOSED_KINDS or not e.get(k):
        return None
    side = e.get("dir_a") if k == "a" else (e.get("dir_b") or OPPOSITE.get(e.get("dir_a") or ""))
    if side not in SIDES or not room_is(world, e[k], e.get("outdoors_" + k), e.get("kit_" + k)):
        return None
    leaned = LEAN.search(world["rooms"][e[k]].get("text") or "")
    return KERB if not leaned and faces_in(world, e[k], side) else RUN


def piece_of(kit, ruined):
    """(file, height, depth share) of the run on a face of wall kit `kit` (the face's, its ruined variant chosen: side_kits.ruined_of())."""
    kit = str(kit or "")
    if kit in PIECES:
        return PIECES.get(RUINED_KITS.get(kit) if ruined else kit, PIECES[kit])
    kit = wall_kits.people_kit(kit)
    if kit in PIECES:
        return PIECES[kit]
    if ruined or kit.endswith("_ruined"):
        return PIECES["numenorean_ruined" if kit.startswith(("numenorean", "elven", "dwarven")) else "mannish_ruined"]
    return PIECES["elven" if kit.startswith("elven") else "kept"]


def with_facts(world, e):
    """Edge `e` as side_kits reads it: each battlement face's kit facts carry `battlement` (RUN or KERB) and `low` (the piece's height over the
    floor), a battlement face with none gets PLAIN_FACTS, and a watch platform's closed face gets a low timber rail. `e` itself where no face changes."""
    out, placed = None, world.get("placed") or {}
    for k in ("a", "b"):
        how = side_of(world, e, k)
        room_rec = (world.get("rooms") or {}).get(e.get(k)) or {}
        if how is None:
            if (e.get("kind") in CLOSED_KINDS and e.get(k) and room_rec.get("watch_platform")
                    and WATCH_RAIL_WORDS.search(room_rec.get("text") or "")):
                facts = dict(e.get("kit_" + k) or PLAIN_FACTS)
                facts["crest"] = WATCH_RAIL
                facts["low"] = WATCH_LOW
                facts["roofed"] = False
                out = dict(out or e)
                out["kit_" + k] = facts
            continue
        facts = dict(e.get("kit_" + k) or PLAIN_FACTS)
        earth_walk = str(room_rec.get("wall_look") or "") == "earth"
        if earth_walk:
            earth_kit = "earth_stakes" if SPIKE_WORDS.search(room_rec.get("text") or "") else "earth"
            facts["kit"] = facts["face_kit"] = earth_kit
            facts["look"] = "earth"
        elif not e.get("kit_" + k) and RUINED_NAME.search(room_rec.get("name") or ""):
            facts["kit"] = facts["face_kit"] = PLAIN_FACTS["kit"] + "_ruined"
        if not earth_walk and not e.get("kit_" + k):
            facts["kit"] = facts["face_kit"] = placed.get(e[k], {}).get(facts["kit"], facts["kit"])
        facts["battlement"] = how
        facts["low"] = KERB_LOW if how == KERB else piece_of(facts.get("face_kit") or facts.get("kit"), False)[1]
        out = dict(out or e)
        out["kit_" + k] = facts
    return out or e

