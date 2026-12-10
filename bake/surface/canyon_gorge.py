"""A gorge under a bridge: a canyon body with no members (FEAT.227 R2b; storage-notes canyons/canyon-design-2026-11-12.md section 1, the
user at 15265 Bridge in the Pass: "if there is a bridge, it has to be over something").

A bridge whose words name a cut (BRIDGE_CUT_WORDS: a gorge, a ravine, a crevice, a dip) or a river under its deck (river_words()) and that
spans no canyon member is a canyon body of its own (tools/land_trench.py gorges(): `gorge` {deck, along, reach, depth, depth_by, river}).
Its axis runs across the span through the deck's middle, each way as far as its words say (gorge_ends()), never into another room
(gorge_clear()); its bed lies its depth under the deck (the words, else GORGE_DEPTH; a river's RIVER_GORGE_DEPTH), or at the floor of a
room under the deck. The surface lays the bed (bed_area(): the water stage's river runs on it, water_bake.gorge_rivers()), the planes
draw its walls and hold them (bake/planes/canyon_planes.py), the deck spans it (its plate no dam over the bed).

    gorge_words(name, desc, exits) -> None | {"river", "depth", "depth_by", "reach", "along"}    # the compiler's (land_trench)
    place(C, b, record) -> None | gorge     # the surface's: the body's place on the land (None where water lies beside the deck)
    bed_area(gorge)                         # the soft area that lays its bed on the surface's land
"""
from __future__ import annotations

import math
import re

from bake.shared.surface_recipe import BRIDGE_CUT_WORDS, GORGE_DEPTH, GORGE_HALF, GORGE_REACH_CELLS, MARSH_WORDS, WATERY_WORDS  # noqa: F401

## A river's gorge under a deck: how far under the deck its bed lies, the water's half width in it (units).
RIVER_GORGE_DEPTH = 6.5
RIVER_GORGE_WATER_HALF = 3.6
SHALLOW_DEPTH = 5.0
GREAT_DEPTH = 16.0
SHALLOW_WORDS = re.compile(r"\bshallow\b", re.I)
GREAT_WORDS = re.compile(r"\b(enormous|immense|vast|great|bottomless)\b", re.I)

## A room of water this far (cells) off a bridge's side lies beside it (water_bake.BRIDGE_GAP: the river runs on under the deck).
BRIDGE_WATER_GAP = 0.5

## The words of a bridge over water no room of the grid holds (river_words()).
SPANS_WATER = re.compile(r"\b(?:spans?|spanning|crosses|crossing|over|across|beneath|under)\b(?:\W+\w+){0,3}?\W+(?:river|stream|brook|creek|torrent)\b",
                         re.I)
## ... or the water named first, running under the bridge (FIX.293, the user at 13847 Small Stone Bridge over the Brook, 2026-10-25: "this
## bridge in theory also has water underneath. It is not reachable and exits lead to the bridge, but it must be there").
WATER_UNDER = re.compile(r"\b(?:rivers?|streams?|brooks?|creeks?|torrents?|rills?|rivulets?)\b(?:\W+\w+){0,10}?\W+(?:under|underneath|beneath|below)"
                         r"\W+(?:(?:the|this|its|a)\W+)?(?:\w+\W+){0,2}?(?:bridge|deck|span|arch(?:es)?)\b", re.I)

## A gorge's end by its words (FIX.271, 15265 Bridge in the Pass: "It runs a short distance farther north, then is lost to the mountain.
## South it opens up"): a sentence naming the way and one of these words: the gorge runs on GORGE_SHORT or GORGE_LONG of its reach that way.
GORGE_SHORT_WORDS = re.compile(r"\b(short distance|is lost|lost to|ends?|closes?|narrows?)\b", re.I)
GORGE_LONG_WORDS = re.compile(r"\b(opens?(?: up| out)?|widens?|winds? along|stretch(?:es)? (?:away|on))\b", re.I)
GORGE_SHORT = 0.5
GORGE_LONG = 1.6

## A gorge keeps GORGE_ROOM_KEEP units off every other room's rect, GORGE_HALF_LEAST wide a side at the least, and runs at least the
## deck's half cell each way (FIX.271, the user at 115363 Stone Bridge: "The inner core of the room is also involved into canyon").
GORGE_ROOM_KEEP = 4.0
GORGE_HALF_LEAST = 2.5
## A room under the deck lower than this is the gorge's floor (a hand stood the bridge over it: 115326 Under a Stone Bridge, MAPEDIT.73).
UNDER_LOWER = 1.0


def river_words(name, desc, downs):
    """Whether a bridge's words put a river under its deck (8537 A Creaking Bridge: "spans the swift river ... You can actually enter
    the river itself down here", with a way down; 21792 "spanning a lively brook", SPANS_WATER; 13847 "flows ... under the bridge",
    WATER_UNDER). `downs`: whether it has a way down. Whether a room of water lies beside it is the surface's (water_beside())."""
    text = (name or "") + " " + (desc or "")
    if not WATERY_WORDS.search(text) or MARSH_WORDS.search(text):
        return False
    return bool(downs or SPANS_WATER.search(text) or WATER_UNDER.search(text))


def along_of(letters):
    """The way a bridge runs ("x" east-west, "y" north-south) by its compass exits' letters (surface_plates.read_rooms()'s rule)."""
    ew, ns = bool({"e", "w"} & set(letters)), {"n", "s"} <= set(letters)
    return "x" if ew and not (ns and not {"e", "w"} <= set(letters)) else "y"


def gorge_ends(text, toward0, toward1):
    """How far a bridge's gorge runs each way across its span (`toward0`, `toward1`: the compass words of its two ends), as shares of its
    reach, by the sentences of its words that name a way (GORGE_SHORT_WORDS, GORGE_LONG_WORDS); (1, 1) where they say nothing."""
    out = []
    for way in (toward0, toward1):
        k = 1.0
        for sentence in re.split(r"[.;!?]", text or ""):
            if re.search(r"\b%s(?:wards?|ern)?\b" % way, sentence, re.I):
                if GORGE_LONG_WORDS.search(sentence):
                    k = GORGE_LONG
                elif GORGE_SHORT_WORDS.search(sentence):
                    k = GORGE_SHORT
        out.append(k)
    return out[0], out[1]


def gorge_words(name, desc, letters, feet=None):
    """The compiler's gorge under a bridge (name, words, its exits' `letters`; `feet`: the depth its words quote, in units), or None
    where its words name neither a cut nor a river under it: {"river", "depth", "depth_by", "reach" [k0, k1], "along", "half"}. The
    gorge runs across the span: k0 toward the north (along "x") or the west (along "y")."""
    text = (name or "") + " " + (desc or "")
    river = river_words(name, desc, "d" in letters)
    if not river and not BRIDGE_CUT_WORDS.search(text):
        return None
    if river:
        depth, why = RIVER_GORGE_DEPTH, "a river under the deck"
    elif feet:
        depth, why = feet, "its words' feet"
    elif SHALLOW_WORDS.search(text):
        depth, why = SHALLOW_DEPTH, "shallow"
    elif GREAT_WORDS.search(text):
        depth, why = GREAT_DEPTH, "great"
    else:
        depth, why = GORGE_DEPTH, "a gorge"
    along = along_of(letters)
    reach = gorge_ends(text, "west", "east") if along == "y" else gorge_ends(text, "north", "south")
    return {"river": river, "depth": round(float(depth), 2), "depth_by": why, "reach": [reach[0], reach[1]], "along": along,
            "half": GORGE_HALF}


def water_beside(C, b):
    """Whether a room of water of the grid lies beside the bridge `b` (within BRIDGE_WATER_GAP of its rect, facing a side): the water stage
    runs that water under the deck (water_bake.water_links()), so the bridge spans water, not a gorge."""
    from bake.shared.common import WATERY
    rb = b["rect"]
    for j in C.index.near(b["cx"], b["cy"], 1):
        r = C.rooms.get(j)
        if r is None or r.get("rect") is None or r["terrain"] not in WATERY:
            continue
        ra = r["rect"]
        ov_x = min(ra[0] + ra[2], rb[0] + rb[2]) - max(ra[0], rb[0])
        ov_y = min(ra[1] + ra[3], rb[1] + rb[3]) - max(ra[1], rb[1])
        if (ov_x > 0.1 and ov_y > -BRIDGE_WATER_GAP - 1e-6) or (ov_y > 0.1 and ov_x > -BRIDGE_WATER_GAP - 1e-6):
            return True
    return False


def _overlaps(ra, rb):
    """Whether two rects (cells) overlap by more than a tenth of a cell both ways (a room under a deck)."""
    return ra is not None and min(ra[0] + ra[2], rb[0] + rb[2]) - max(ra[0], rb[0]) > 0.1 and min(ra[1] + ra[3], rb[1] + rb[3]) - max(ra[1], rb[1]) > 0.1


def gorge_clear(C, b, half, k0, k1, reach_units, rooms=None):
    """The gorge under bridge `b` (its rect, cx, cy, along) clear of the other rooms ({id: {rect}}; C's rooms by default): (half width,
    k0, k1). Its line runs across the span through the deck's middle, k0 toward the north (along "x") or west (along "y"), k1 the other
    way, as shares of `reach_units`. A room across the line's way stops it GORGE_ROOM_KEEP short of its rect; a room beside the way
    narrows it to keep GORGE_ROOM_KEEP off. A room under the deck (overlapping its rect: the gorge's floor) is neither."""
    if rooms is None:
        rooms = {j: C.rooms[j] for j in C.index.near(b["cx"], b["cy"], int(math.ceil(reach_units / 16.0)) + 1) if j in C.rooms}
    bw, bs, bww, bhh = b["rect"]
    along_x = b["along"] != "y"
    line, mid = (b["cx"], b["cy"]) if along_x else (b["cy"], b["cx"])
    least_k = 8.0 / max(reach_units, 1e-6)
    for j, r in rooms.items():
        rect = r.get("rect")
        if j == b.get("id") or rect is None:
            continue
        w, s, ww, hh = rect
        if min(w + ww, bw + bww) - max(w, bw) > 0.05 and min(s + hh, bs + bhh) - max(s, bs) > 0.05:
            continue                      # the bridge itself, or a room under its deck
        a0, a1, t0, t1 = (w, w + ww, s, s + hh) if along_x else (s, s + hh, w, w + ww)
        # t grows north (along "x": cy) or east (along "y": cx); k0 is north, or west
        reach_n, reach_s = reach_units * (k0 if along_x else k1), reach_units * (k1 if along_x else k0)
        if a0 < line + half / 16.0 and a1 > line - half / 16.0:
            if t0 >= mid:
                reach_n = min(reach_n, (t0 - mid) * 16.0 - GORGE_ROOM_KEEP)
            elif t1 <= mid:
                reach_s = min(reach_s, (mid - t1) * 16.0 - GORGE_ROOM_KEEP)
            if along_x:
                k0, k1 = max(reach_n / reach_units, least_k), max(reach_s / reach_units, least_k)
            else:
                k1, k0 = max(reach_n / reach_units, least_k), max(reach_s / reach_units, least_k)
        elif t0 < mid + reach_n / 16.0 and t1 > mid - reach_s / 16.0:
            gap = (a0 - line) if a0 >= line else (line - a1)
            half = max(min(half, gap * 16.0 - GORGE_ROOM_KEEP), GORGE_HALF_LEAST)
    return half, k0, k1


def place(C, b, record):
    """The gorge body `record` (its `gorge`) on the land under bridge `b` (the surface's bridge: rect, cx, cy, along, f), or None where a
    room of water lies beside the deck (the water stage runs it under). {"deck", "c0", "c1" (its axis's ends, cells), "p0", "p1" (points),
    "half" (the bed's half width, units), "level" (the bed), "depth", "river", "water_half"}."""
    from bake.shared.ctx import pt_of
    g = record["gorge"]
    if water_beside(C, b):
        return None
    reach_c = GORGE_REACH_CELLS
    k0, k1 = g["reach"]
    half, k0, k1 = gorge_clear(C, b, float(g.get("half") or GORGE_HALF), k0, k1, reach_c * 16.0)
    if b["along"] == "y":
        c0, c1 = (b["cx"] - reach_c * k0, b["cy"]), (b["cx"] + reach_c * k1, b["cy"])
    else:
        c0, c1 = (b["cx"], b["cy"] + reach_c * k0), (b["cx"], b["cy"] - reach_c * k1)
    level, depth = b["f"] - float(g["depth"]), float(g["depth"])
    under = [r["f"] for j in C.index.near(b["cx"], b["cy"], 1) for r in [C.rooms.get(j)]
             if r is not None and _overlaps(r.get("rect"), b["rect"]) and r["f"] < b["f"] - UNDER_LOWER]
    if under and not g.get("river"):
        level = min(under)
        depth = b["f"] - level
    out = {"deck": str(b["id"]), "c0": c0, "c1": c1, "p0": pt_of(*c0), "p1": pt_of(*c1), "half": half - 1.5, "level": level,
           "depth": depth, "river": bool(g.get("river")), "reach": [round(k0, 2), round(k1, 2)]}
    if out["river"]:
        out["water_half"] = RIVER_GORGE_WATER_HALF
    return out


def bed_area(gorge):
    """The surface's soft area under the gorge's bed (the water stage's river lies on it; the planes hold the walls)."""
    from bake.surface.surface_cuts import make_area
    p0, p1 = gorge["p0"], gorge["p1"]
    return make_area("strip", (p0[0], p0[1], p1[0], p1[1], gorge["half"] + 1.5), gorge["level"], weight=8.0, fade=2.0, taper=0.5,
                     why="gorge:" + gorge["deck"])


def place_all(C, bridges, records):
    """{deck: gorge} of the gorge bodies `records` (the compiler's bodies with a `gorge`, landform_field.canyon_inputs()) whose deck the
    surface draws (`bridges`), and the report rows."""
    out, report = {}, []
    for rec in records or ():
        deck = str(rec["gorge"]["deck"])
        if deck not in bridges:
            continue
        g = place(C, bridges[deck], rec)
        if g is None:
            continue
        out[deck] = g
        report.append({"bridge": deck, "name": bridges[deck]["name"], "depth": round(g["depth"], 2), "level": round(g["level"], 2),
                       "half_width": round(g["half"] + 1.5, 2), "river": g["river"], "reach": g["reach"]})
    return out, report
