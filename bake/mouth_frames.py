"""Which model frames a laid cave mouth (FEAT.224, the user 2026-11-12: "The actual models, please use them"): the bake picks, the game
draws what it was given (the rule: the bake decides the door's look, the game only its state).

The models and their measured openings are data/props/mouth_frames.json (tools/mouth_frames_measure.py measured each once: its turn to
face the room, its opening's box, sill and depth; each row also names the mouth kinds it suits and the least and most face it needs).
pick() takes a mouth's kind (its `value`: rock_face, outcrop, fissure, hump, bank), its pocket (the face's height over the door's floor
and whether it is a crawl opening) and its style (style(): what the place's reading says it is, the user 2026-11-12 "improve the usage of
these entrances, esp the dwarven one": a dwarven or worked way a dwarven portal, the carved door of a hall, temple or tomb of men or elves
a hewn doorway) and gives the model, how it is scaled and the leaf it is shut by (leaf_piece()), or None where no model of its kind fits
(the game then draws the plain frame: "frame: none fits"). Every frame stands under the land laid round its pocket (UNDER_LAND); where every
model would stand proud of it, the frame is `bare` (the face's own earth or rock is the frame: only the opening's dark and leaf, under the
face; Fable M1). Among a
kind's models the room's id picks, so neighbouring mouths differ and a mouth stays the same bake after bake. Pure."""
from __future__ import annotations

import json
import os
import re
import zlib

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TABLE = os.path.join(PROJECT, "data", "props", "mouth_frames.json")

POCKET_WIDTH = 2.6 + 1.0            # units: the pocket the frame stands in (bake/mouth_land.py POCKET_WIDTH): the opening's widest span
CRAWL_WIDTH = 1.8                   # units: a crawl opening's (CaveMouth.CRAWL_SIZE)
SPAN_LEAST = 0.65                   # the least share of the pocket's width a model's opening may span (a narrow hewn doorway)
OPEN_HEIGHT = (2.8, 5.6)            # units: the least and most height of the opening as drawn (a player walks in upright)
CRAWL_HEIGHT = (1.6, 2.4)           # ... a crawl opening's
STRETCH = 1.6                       # the most the height may be stretched or squeezed against the width
WIDEST = 10.5                       # units: the widest a frame may stand (the mouth's terrace and its body round it)
WORKED_WIDEST = 7.0                 # ... a worked doorway or a dwarven gate (a door, not a crag: 5706 W's stood as a 10-unit block on its knoll)
WORKED_SPAN_LEAST = 0.45            # ... and the least share of the pocket its opening may span (a door 1.6 wide)
OVER_FACE = 2.0                     # units a frame may stand over a face no land was measured for (a nominal face: its crag behind)
EARTH = ("hump", "bank")            # the earth bodies (a knoll, a bank): no crag behind
UNDER_LAND = 0.2                    # units every frame's top stands under the land laid round its pocket (face_top()), rock or earth:
                                    # proud of it, it reads as a block or a portal stood before the hill (FEAT.224 review: 11152 S,
                                    # 117114 W, 4957 E, 5706 W; the user, 2026-11-16, FIX.511: "higher then the mountains ... like a portal
                                    # almost standing in front of the mountain"; 73 of 214 laid frames stood 0.3 to 4.1 over it, most a
                                    # rock lip 4.6 high with a frame 6.6 tall, tools/entrance_report.py --census)
EARTH_OVER = -UNDER_LAND            # (the name the earth bodies' rule had)
CRAWL_OVER = 0.3                    # units a crawl opening's small frame may stand over its low face (CRAWL_TOP, the earlier earth rule)
LOW_OPEN = 2.4                      # units: the least opening height where an earth body's face is too low for OPEN_HEIGHT's least
FACE_FLANK = 3.0                    # units beside and behind a pocket face_top() reads the land over
DEEPEST = 4.5                       # units: a deep model is squeezed to this depth (its back goes into the rock behind the pocket)
FILL_DEPTH = 0.6 - 0.2 + 0.25 + 0.3 # units: a shallow model is drawn out to this depth (bake/mouth_land.py POCKET_DEPTH and 0.3 into its
                                    # back wall; STRETCH times its width's scale at most): a frame 1.5 deep at the pocket's front left the
                                    # pocket open to the sky behind it, "a door, then just and only dark circle and then some more space and
                                    # then the hill" (the user, 2026-11-16, MAPEDIT.892)
FRAME_AHEAD = 0.2 + 0.1             # units a drawn frame's front stands before its seat (CaveMouth.SEAT_FRONT, MouthFrame.FRAME_FRONT)
INTO_BACK = 0.3                     # units a frame reaches past the first row of points behind its pocket (fill_of())
WORKED_KIND = "worked"              # the rows' kind for a carved door of men or elves (any value): the hewn doorway
DWARVEN_KIND = "dwarven"            # the rows' kind for a dwarven or worked way in (any value): the dwarven tunnel portal, the carved
                                    # dwarven doorway
# The reading's words (bake/sites.py LOOK_FIELDS: the way's own words and what was seen at it, never the place's or the area's: a natural den
# in the dwarves' hills is no dwarven gate) that make a way dwarven, and those that make a door of men or elves carved. Carved, hewn or a
# stair alone say worked, not whose: no dwarven gate for them (the user's rule: a dwarven portal only where the words or the place say
# dwarven; 2718 W, "a hidden carved opening in the hills" of the Shire, stood a dwarven tunnel portal proud of its knoll).
DWARF_WORDS = re.compile(r"\b(dwar(f|fs|ves|ven|vish)|khazad\w*|mines?|mining|mineshaft)\b")
CARVED_WORDS = re.compile(r"\b(carv(ed|ing|ings)|hewn|chisell?ed)\b")
DWARF_TYPES = ("mine", "underground_hall")          # a place type that is worked whoever worked it
DEN = {"type": ("lair", "nest"), "kind": ("lair_mouth", "burrow", "nest_hole")}     # a natural den: never a dwarven gate
HALL_CULTURES = ("mannish", "elven", "dunedain")    # the carved doors of men's and elves' halls, temples and tombs
HALL_TYPES = ("temple", "barrow")                   # a temple's or a tomb's door in stone (its frame stone or rock, a leaf)
LEAF_IRON = "next_cave_door_iron"                   # an iron door in its rough rock frame: the reading's leaf iron or grate
LEAF_SLAB = "next_cave_door_rockslab"               # a rough slab of rock: every other shut leaf of stone (stone, rock, boulder, hidden)
LEAF_DWARVEN = "opening_door_leaf_stone_slab"       # a banded dwarven granite leaf with a band of knots: a dwarven gate's shut stone
BARE_UNDER = 0.3                    # units a bare opening's top stands under the face (the land over it)
BARE_WIDTH = 2.6                    # units: a bare opening's width (PortalIcon.INSET_WIDTH; a crawl's CRAWL_WIDTH)
BARE_HEIGHT = (1.6, 3.3)            # units: the least and most a bare opening stands (a crawl's CRAWL_HEIGHT's least, INSET_HEIGHT)
CRAWL_KIND = "crawl"                # the rows' kind for a crawl opening
LEVELLED_SLACK = 1e-3               # units: a frame's half width may pass the levelled half width by this much (the row rounds it)


def table(path=TABLE):
    """The frames' rows of data/props/mouth_frames.json, [] without it."""
    if not os.path.exists(path):
        return []
    with open(path) as handle:
        return [r for r in json.load(handle).get("frames", []) if r.get("opening")]


def style(look):
    """The pool a way's reading puts its mouth in (`look`: mouth_looks()'s row): WORKED_KIND for the carved door of men's or elves'
    halls, temples and tombs (HALL_CULTURES with carved words, or a temple's or tomb's leaf in a stone or rock frame), DWARVEN_KIND for a
    dwarven way: the way's own words dwarven or mine, or a mine or an underground hall (its type) whose culture is dwarven; a place's
    dwarven culture alone is none (the coordinator, 2026-11-16, MAPEDIT.887: "this massive dwarven entrance into the cave does not really
    fit in shire": only the way's own dwarven words make a dwarven gate there), nor are carved, hewn or stair words; never a natural den's
    (DEN); "" for the rest (the mouth's kind decides)."""
    look = look or {}
    words = str(look.get("words", "")).lower().replace("_", " ")
    culture, typ = look.get("culture", ""), look.get("type", "")
    if culture in HALL_CULTURES and (CARVED_WORDS.search(words) or (typ in HALL_TYPES and look.get("frame") in ("stone", "rock")
                                                                     and look.get("door") not in ("", "none"))):
        return WORKED_KIND
    if typ in DEN["type"] or look.get("kind") in DEN["kind"]:
        return ""
    if DWARF_WORDS.search(words) or (culture == "dwarven" and typ in DWARF_TYPES):
        return DWARVEN_KIND
    return ""


IRON_DOOR = {"material": ("iron", "bars"), "leaf": ("iron_gate", "grate", "portcullis")}   # an edge's door look (DoorLook) of iron


def iron_door(door):
    """Whether a way's own door look (the edge's `door`: its material and leaf, DoorLook) is iron: bars, a gate or grate of iron."""
    door = door or {}
    return any(str(door.get(k) or "") in v for k, v in IRON_DOOR.items())


def leaf_piece(look, styled=""):
    """The leaf model a framed mouth is shut by where the game shuts it (its stone or timber leaf, CaveMouth.inset_leaf_of()): the
    iron door in its rough rock frame where the reading's leaf is iron or a grate, or, the reading naming no leaf, where the way's own
    door look (`door_look`, the edge's `door`) is iron (118575 S: an orc tunnel's iron gate shut by a slab of rock, FIX.548); the dwarven
    stone leaf in a dwarven gate (`styled` DWARVEN_KIND), else the rough rock slab."""
    look = look or {}
    if look.get("leaf") in ("iron", "grate") or (not look.get("leaf") and iron_door(look.get("door_look"))):
        return LEAF_IRON
    return LEAF_DWARVEN if styled == DWARVEN_KIND else LEAF_SLAB


def bare(face, crawl=False):
    """The opening of a bare frame (no model: every model stood proud of the land round an earth body's pocket): [width, height], its top
    BARE_UNDER under the face."""
    lo, hi = BARE_HEIGHT
    high = min(max(face - BARE_UNDER, lo), CRAWL_WIDTH if crawl else hi)     # a crawl opening is as high as wide
    return [CRAWL_WIDTH if crawl else BARE_WIDTH, round(high, 2)]


def fit(row, face, crawl=False, over=OVER_FACE, least=None, fill=None):
    """The scale [x, y, z] that sets `row`'s opening into a pocket under a face `face` units high (a `crawl` opening's narrower), or None
    where it cannot: its opening spans the pocket's width (less where the model would stand wider than WIDEST, never under SPAN_LEAST of
    it; a worked doorway WORKED_WIDEST and WORKED_SPAN_LEAST), its height within OPEN_HEIGHT (its least `least` where given; stretched
    against the width at most STRETCH), the whole model no more than `over` over the face, a deep model squeezed to DEEPEST, a shallow
    one drawn out to FILL_DEPTH (the pocket's depth); `fill` (fill_of(): the laid pocket's back row) where measured, whatever STRETCH:
    every model reaches into the rock behind its pocket, its back never before the land's ramp up to it."""
    o, b = row["opening"], row["bounds"]
    span = float(o["x"][1]) - float(o["x"][0])
    high = float(o["top"]) - float(o["sill"])
    width = float(b["x"][1]) - float(b["x"][0])
    tall = float(b["y"][1]) - float(o["sill"])          # the model stands from its sill, the rest under the floor
    deep = float(b["z"][1]) - float(b["z"][0])
    if span <= 0.0 or high <= 0.0:
        return None
    target = CRAWL_WIDTH if crawl else POCKET_WIDTH
    door = bool({WORKED_KIND, DWARVEN_KIND} & set(row.get("kinds", ())))
    widest, span_least = (WORKED_WIDEST, WORKED_SPAN_LEAST) if door else (WIDEST, SPAN_LEAST)
    lo, hi = CRAWL_HEIGHT if crawl else OPEN_HEIGHT
    lo = lo if least is None else min(lo, least)
    sx = min(target / span, widest / width)
    if sx * span < target * span_least - 1e-6:
        return None
    sy = min(max(high * sx, lo), hi) / high
    sy = min(sy, (face + over) / tall)
    if high * sy < lo - 1e-6 or not (1.0 / STRETCH - 1e-6 <= sy / sx <= STRETCH + 1e-6):
        return None
    sz = min(sx, max(DEEPEST / deep, sx / STRETCH))
    sz = max(sz, min(FILL_DEPTH / deep, sx * STRETCH)) if fill is None else max(sz, float(fill) / deep)
    return [round(sx, 3), round(sy, 3), round(sz, 3)]


def pick(rows, value, room, face, crawl=False, styled="", nominal=False, levelled=None, first=None, fill=None, side=None):
    """The frame of a laid mouth: {"model": id, "scale": [x, y, z]}, {"bare": [width, height]} or None (none fits). The pool is the rows
    of its kind (CRAWL_KIND for a crawl opening, else its style (style(): DWARVEN_KIND, WORKED_KIND) where a row of it fits, else its
    `value`) whose face range holds `face` and that fit() UNDER_LAND under its face, else with a lower opening (LOW_OPEN); where every
    one would stand proud of it, bare() (Fable M1, for rock as for earth since 2026-11-16: never a model proud of the land it is set into:
    the opening cut into the face itself). `nominal`: the face is no measured land (frame_face()): a rock's frame may stand OVER_FACE
    over it. `levelled`: the half width the land before the mouth was levelled for (bake/mouth_land.py lay()'s planned_half(), the row's
    `framed`): no model wider is taken (the face is measured only once laid, and a lower face's pool held wider models: the flanks rose
    before their edges), the next tier or bare() then. `first`: the model the land's raise was capped for (mouth_relief.first_frame()):
    taken where it fits. Else the room's id picks (its crc32: the same mouth, the same model, bake after bake). `fill`: fit()'s. `side`:
    the length of the room's side the mouth stands on (bake/mouth_land.py lay_once()'s row `run`): a model wider than it stands past the
    side's end whatever its seat, so the widest model no wider than the side is taken, at a lower opening (LOW_OPEN) too (narrower();
    the user, 2026-11-18, 107793 E: "Yes, narrower rock"); none: the wide one as before."""
    earth = crawl or value in EARTH
    under = CRAWL_OVER if crawl else -UNDER_LAND
    tiers = ((OVER_FACE, None),) if nominal and not earth else ((under, None), (under, LOW_OPEN))
    kinds = [CRAWL_KIND] if crawl else ([styled, value] if styled else [value])
    for kind in kinds:
        mine = [r for r in rows if kind in r.get("kinds", ()) and float(r.get("face_least", 0.0)) <= face <= float(r.get("face_most", 1e9))]
        for over, least in tiers:
            pool = [(r["id"], s) for r in mine for s in (fit(r, face, crawl, over, None if crawl else least, fill),) if s is not None
                    and (levelled is None or half_of({"model": r["id"], "scale": s}, rows) <= float(levelled) + LEVELLED_SLACK)]
            if pool:
                model, scale = next((p for p in pool if p[0] == first), pool[zlib.crc32(str(room).encode()) % len(pool)])
                got = {"model": model, "scale": scale}
                return narrower(rows, kinds, face, crawl, tiers, fill, levelled, side, got) or got
    if not nominal and any(kind in r.get("kinds", ()) for r in rows for kind in kinds):
        return {"bare": bare(face, crawl)}
    return None


SIDE_SLACK = 0.05                   # units: a frame may pass its side's length by this much (the rows round their scales)


def narrower(rows, kinds, face, crawl, tiers, fill, levelled, side, got):
    """pick()'s frame `got` where it is no wider than the room's `side` (or no side given): None; else the widest model of the pool's
    kinds, in any of the face's `tiers` or at the lower opening (LOW_OPEN), whose whole width (twice half_of()) is no more than the side;
    None where none is (the wide one stays). The first of equals in the pool's order."""
    if not side or 2.0 * (half_of(got, rows) or 0.0) <= float(side) + SIDE_SLACK:
        return None
    best = None
    for kind in kinds:
        mine = [r for r in rows if kind in r.get("kinds", ()) and float(r.get("face_least", 0.0)) <= face <= float(r.get("face_most", 1e9))]
        for over, least in list(tiers) + [(tiers[0][0], LOW_OPEN)]:
            for r in mine:
                s = fit(r, face, crawl, over, None if crawl else least, fill)
                half = s and half_of({"model": r["id"], "scale": s}, rows)
                if half and 2.0 * half <= float(side) + SIDE_SLACK and (levelled is None or half <= float(levelled) + LEVELLED_SLACK) \
                        and (best is None or half > best[0] + 1e-6):
                    best = (half, {"model": r["id"], "scale": s})
    return best[1] if best else None


def frame_face(row):
    """Units over the door's floor the face round a laid mouth's pocket stands (bake/mouth_land.py's row; the room a frame is fitted in): a crawl
    opening's CRAWL_TOP, a lip on the side line's or a bank's BAND_HEIGHT (or the neighbour's step that is its back wall), else the
    stamp's own height (HEIGHTS); never higher than the land laid round its pocket stands (bake/mouth_land.py face_top(), rock or earth:
    a rock lip stands BAND_HEIGHT, a rock face often lower than its stamp's height where it eased into the land round it)."""
    from bake import mouth_land as ml
    if row.get("crawl"):
        nominal = ml.CRAWL_TOP
    else:
        seat = row.get("seat") or []
        step = float(seat[2]) if len(seat) > 2 else 0.0
        nominal = max(ml.BAND_HEIGHT, step) if row.get("band") or row.get("value") not in ml.HEIGHTS else ml.HEIGHTS[row["value"]]
    measured = row.get("face_top")
    if measured is None:
        return nominal
    return min(nominal, max(float(measured), 0.0))


def open_height(row):
    """Units high the bare opening of a laid mouth (mouth_sunk.py; its row's `bare`) stands at the room's floor: at most mouth_sunk.CLEAR, never
    taller than the face it is cut into (the land round its pocket, frame_face(), less the land's COVER over it), never under mouth_sunk.LEAST."""
    from bake import mouth_sunk
    return round(min(mouth_sunk.CLEAR, max(frame_face(row) - mouth_sunk.COVER, mouth_sunk.LEAST)), 2)


def frames_of(rows, looks, rows_table=None):
    """Each seated mouth's frame (pick(): the model and its scale by the mouth's kind, its pocket and its style; with the leaf it is shut by,
    leaf_piece()), by "room:side"; and the seated mouths no model fits ("frame: none fits", the game draws the plain frame). `looks`: way key
    -> its reading (mouth_looks())."""
    from bake import vocab
    rows_t = table() if rows_table is None else rows_table
    names = vocab.names(4)
    found, none = {}, []
    for r in rows:
        if "seat" not in r:
            continue
        key = "%s:%s" % (r["room"], names[r["side"]])
        look = looks.get(r.get("key", ""), {})
        styled = style(look)
        from bake import mouth_sunk
        got = {"bare": [mouth_sunk.WIDTH, open_height(r)], "open": True} if r.get("bare") else \
            pick(rows_t, r.get("value", ""), r["room"], frame_face(r), bool(r.get("crawl")), styled, r.get("face_top") is None,
                 r.get("framed"), r.get("frame_first"), r.get("fill"), r.get("run"))
        if got is None:
            none.append(key)
        else:
            got["leaf"] = leaf_piece(look, styled if DWARVEN_KIND in rows_kinds(rows_t, got.get("model")) else "")
            found[key] = got
    return dict(sorted(found.items())), sorted(none)


def half_of(frame, rows=None):
    """Units a frame (frames_of()'s entry) stands either side of its opening's middle along the side: a model's scaled bounds from its
    opening's middle, a bare opening's half width; None for none."""
    if not frame:
        return None
    if "bare" in frame:
        return float(frame["bare"][0]) / 2.0
    row = next((r for r in (table() if rows is None else rows) if r["id"] == frame.get("model")), None)
    if row is None:
        return None
    o, b = row["opening"]["x"], row["bounds"]["x"]
    middle = (float(o[0]) + float(o[1])) / 2.0
    return float(frame["scale"][0]) * max(middle - float(b[0]), float(b[1]) - middle)


def planned_half(m, band=False, rows=None):
    """The half width of the frame a mouth `m` ({room, value, crawl, look}: mouths_of() and its reading) will stand, before it is laid
    (bake/mouth_land.py lay(): its terrace level before the whole frame): pick() at its face (frame_face(); a lip's, an earth body's or a
    crawl's face known only once laid: the widest over every face to the highest stamp), else the widest model of its pool."""
    from bake import mouth_land as ml
    rows = table() if rows is None else rows
    look, crawl, value = m.get("look") or {}, bool(m.get("crawl")), m.get("value", "")
    styled = style(look)
    nominal = frame_face({"value": value, "band": band, "crawl": crawl})
    faces = [nominal] if not (band or crawl or value in EARTH) else [k * 0.5 for k in range(1, int(max(ml.HEIGHTS.values()) * 2) + 1)]
    halves = [half_of(pick(rows, value, m.get("room", ""), f, crawl, styled), rows) for f in faces]
    kinds = {CRAWL_KIND} if crawl else {styled, value} - {""}
    widest = [half_of({"model": r["id"], "scale": s}, rows) for r in rows if kinds & set(r.get("kinds", ()))
              for s in (fit(r, nominal, crawl),) if s is not None]
    return max([h for h in halves if h] or widest or [POCKET_WIDTH / 2.0])


def laid_for_frame(lay_once, m, *args, **kw):
    """bake/mouth_land.py lay(): `m` laid by `lay_once` levelled for planned_half() (its frame at its nominal face); where the frame
    pick() gives at the face measured once laid (face_top(); frame_face()) is wider, laid again levelled for that one (a rock's face
    measured under its nominal took a wider model from a lower face's pool: its flanks rose before the frame's edges), unless the wider
    terrace would cut deeper under another room's cone (CONE under its floor, the sides' band too: the frame does not fit beside it). The
    row's `framed` is the half width levelled for, and frames_of() takes no wider frame (pick()'s `levelled`): the land and the frame agree."""
    from bake import mouth_relief
    fitted = mouth_relief.first_frame(m, kw.get("band", args[7] if len(args) > 7 else False))
    got = lay_once(m, *args, **dict(kw, fitted=fitted)) if fitted else None
    if got is None or "seat" not in got[2]:         # capped to the frame chosen first where that seats (E12, E21), else as before
        got, fitted = lay_once(m, *args, **kw), None
    kw = dict(kw, fitted=fitted) if fitted else kw
    row = got[2]
    if "seat" not in row or "framed" not in row:
        return got
    rows = table()
    wider = half_of(pick(rows, row.get("value", ""), row["room"], frame_face(row), bool(row.get("crawl")), style(m.get("look")),
                         row.get("face_top") is None, None, row.get("frame_first")), rows)
    if wider is None or wider <= float(row["framed"]) + LEVELLED_SLACK:
        return got
    again = lay_once(m, *args, **dict(kw, framed=wider))
    if "seat" not in again[2]:
        return got
    from bake import mouth_land as ml
    stands = kw["stands"] if "stands" in kw else args[5]
    least = ml.cones(again[0].shape, [s for s in stands if not (len(s) > 2 and s[2])])[1]
    deeper = (again[0] < got[0] - 0.05) & (again[0] < least - ml.TOLERANCE)
    return got if deeper.any() else again


def rows_kinds(rows, model):
    """The kinds of the table's row `model` (a frame's pool), () for none (a bare opening)."""
    return next((tuple(r.get("kinds", ())) for r in rows if r["id"] == model), ())


def mouth_looks(sites):
    """Way key -> what the reading says of its way in, in a sites.json document (bake/sites.py: hand > reading > rule): the place's culture
    and type, the way's kind, door, leaf, frame and what it is set into, and `words` the way's own words and what was seen at it (LOOK_FIELDS; a reading's only).
    Never the area's culture nor the place's name: a natural den in the dwarves' hills is no dwarven gate."""
    out = {}
    for site_rows in ((sites or {}).get("sites") or {}).values():
        for site in site_rows or ():
            for entrance in site.get("entrances") or ():
                if entrance.get("way"):
                    words = " ".join([str(entrance.get("words") or "")] + [str(w) for w in entrance.get("seen") or ()])
                    out[str(entrance["way"])] = {"culture": site.get("culture", ""), "type": site.get("type", ""), "words": words,
                                                 **{k: entrance.get(k, "") for k in ("kind", "door", "leaf", "frame", "set_into")}}
    return out


def fill_of(out, along, seat):
    """Units from a drawn frame's front (FRAME_AHEAD before `seat`: units past the side, or [out, along]) to INTO_BACK past the first row of
    points behind its pocket (bake/mouth_land.py regions()' back: the rock left standing at the face's height, pocket_fault()); None where
    no point is there. The land between the pocket's last floor point and that row is a ramp one grid step (2 units) long: a frame ending
    at POCKET_DEPTH stood before it, open to the sky behind its back (the user, 2026-11-17, 2718 W, MAPEDIT.887: "the back side of the
    entrance does not touch the actual wall"; FIX.511: "like a portal almost standing in front of the mountain"). Pure."""
    from bake.mouth_land import regions
    back = regions(out, along, seat)[2]
    if not back.any():
        return None
    s = float(seat[0]) if isinstance(seat, (list, tuple)) else float(seat)
    return round(float(out[back].min()) - s + FRAME_AHEAD + INTO_BACK, 2)


def face_top(out, along, seat, over):
    """Units over the door's floor the land round a pocket bake/mouth_land.py laid at `seat` stands (`over`: the land minus the floor,
    on points `out`, `along`): the lowest of the medians of its two flanks (FACE_FLANK units beside its walls) and its back, rounded to a
    tenth; None where no point is there. An earth body's frame stands no higher (frame_face(): a model proud of the face it is set into
    reads as a block stood before the hill)."""
    import numpy as np
    from bake.mouth_land import POCKET_DEPTH, POCKET_HALF
    seat, at = (float(seat[0]), float(seat[1])) if isinstance(seat, (list, tuple)) else (float(seat), 0.0)
    a = along - at
    depth = (out >= seat) & (out < seat + max(POCKET_DEPTH, 2.0))     # a row of points beside it (regions()' flank), however shallow
    beside = (np.abs(a) >= POCKET_HALF) & (np.abs(a) < POCKET_HALF + FACE_FLANK) & depth
    back = (np.abs(a) < POCKET_HALF) & (out >= seat + POCKET_DEPTH) & (out < seat + POCKET_DEPTH + FACE_FLANK)
    tops = [float(np.median(over[m])) for m in (beside & (a < 0), beside & (a > 0), back) if m.any()]
    return round(min(tops), 1) if tops else None

