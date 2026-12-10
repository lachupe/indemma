"""The cave mouths out of rooms of water (beside bake/planes/mouth_land.py, which uses these): drawn even where the water comes close.

The user, 2026-11-16: "Cave mouths from water. Make sure we draw them still, even if the water is 'dangerously close'. Shall we just lift
the rule and convert it into 'lets try to get the instance entrance as high above water as possible?'" A water room's mouth is no longer
refused for the water before or near its side while land stands at or behind it: after the seats mouth_land.seats_to_try() gives (nearest
first, as before: a mouth laid there keeps its seat) it tries every seat along the whole side and up to BANK_REACH past it, the one whose
walls stand highest over the water first (bank_seats(): the bank, the shore, the cliff's foot), the pocket cut into the land behind; its
floor is the door's, the water's level (the threshold is the water: the sill never under it). Where the walks take the stamp's body
(mouth_land UNLAID["walk"]) a water room's mouth raises nothing and is cut into the land as it stands (the bank of 15674 E). Only where
no seat's walls stand on land that is nobody else's does the way stay unlaid (the game's rock at the waterline, CaveMouth.look_of()
BANK).

Never seated at all (excluded(), `unlaid` with its reason): a room under the water (its edge's class "underwater": 14674 E, 3166 E, 3157
N; the way is under the surface) and a way behind a waterfall (the room's overlay `waterfall` comes down on that side: 16444 W, the falling
water and its dark opening are the way in: the bake's word `fall_opening`, mouth_choice.mouth_word()). A room under a bridge's deck (the game stands the small rock at the waterline under the deck)
keeps the seats it had before this rule, nothing more (17694 N; 7349 S unlaid "under a bridge").
Also a bank mouth's shore (shore_of()) and the bank sides of the ways up out of a river into a cave (up_banks(), FIX.636). Pure but falls_sides() (reads the overlays and the map)."""
from __future__ import annotations

import json
import os

import numpy as np

from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home)
BANK_STEP = 1.0                                     # units between the seats tried along the side and out from it
UNDER = "under"                                     # mouth_land.UNLAID's keys of the exclusions
FALLS = "falls"
BRIDGE = "bridge"
SHORE_BAND = 1.0                                    # units either side of the side's middle a bank's shore is read over
OVERLAYS = ("data/overlays/readings_water.json", "data/overlays/readings.json", "data/world_overlay.json")   # later wins (a hand over a reading)


def own_class(edge, face):
    """The class of the room on `face` ("a" or "b") of an edge (its class pair "a_class>b_class/passage")."""
    pair = str(edge.get("class_pair", ""))
    return pair.split(">")[0] if face == "a" else pair.split(">")[-1].split("/")[0]


def waterfalls(doc):
    """{room key: its `waterfall`} of an overlay document: all falls_sides() reads of OVERLAYS (and so the bake's key of them,
    manifest PART_SUMS)."""
    entries = doc.get("rooms") or {} if isinstance(doc, dict) else {}
    return {str(k): e["waterfall"] for k, e in entries.items() if isinstance(e, dict) and isinstance(e.get("waterfall"), dict)}


def falls_sides(root=None, rooms=None):
    """{room id: side letter} of every room whose overlay `waterfall` comes down on a side (`side`): the overlays OVERLAYS, keyed
    "mume:<server>", the room ids from the map (`rooms`: {id: server}; default the map ./run.sh loads)."""
    root = root or os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    sides = {}
    for name in OVERLAYS:
        path = os.path.join(root, name)
        if not os.path.exists(path):
            continue
        with open(path) as handle:
            falls = waterfalls(json.load(handle))
        for key, fall in falls.items():
            if fall.get("side") in ("north", "east", "south", "west"):
                sides[key] = fall["side"][0]
    if not sides:
        return {}
    if rooms is None:
        from bake.shared import mapxml
        rooms = {str(r.id): str(r.server) for r in mapxml.rooms_of(mapxml.default_map())}
    return {rid: sides["mume:%s" % server] for rid, server in rooms.items() if "mume:%s" % server in sides}


def under_bridge(plate, plates, middle):
    """Whether the room of `plate` lies under a bridge's deck: a bridge plate (its `kind`) on the same cell (middle())."""
    mx, my = middle(plate)
    for other in plates.values():
        if other is not plate and other.get("kind") == "bridge" and "c" in other:
            ox, oy = middle(other)
            if abs(ox - mx) < 0.5 and abs(oy - my) < 0.5:
                return True
    return False


def excluded(m, plate, plates, middle):
    """Why the water room's mouth `m` is never seated by this rule (UNDER, FALLS, BRIDGE), None where it may be (or `plate` is no water
    room's). `m["ground"]`: its room's class (mouth_land.mouths_of()); `m["falls"]`: its side is a waterfall's (falls_sides())."""
    if plate.get("water") is None:
        return None
    if m.get("ground") == "underwater":
        return UNDER
    if m.get("falls"):
        return FALLS
    if plate.get("kind") != "bridge" and under_bridge(plate, plates, middle):
        return BRIDGE
    return None


def bank_seats(out, along, over, run, tried, regions, half, reach, deck=None):
    """The seats [out, along] a water room's pocket tries after `tried` (mouth_land.seats_to_try()): every BANK_STEP along the whole side
    (|along| <= run/2 - `half`, the pocket's half width) and from the side to `reach` past it, the one whose walls (`regions`' back and
    flank) stand highest over the floor on the land before the mouth (`over`) first; a seat with no wall on land over the floor is none,
    nor one under a bridge's deck (`deck`, bool: its frame stood through the deck at 116953 W; the free rock stands there as before).
    Pure."""
    most = max(run / 2.0 - half, 0.0)
    alongs = np.arange(-most, most + 1e-6, BANK_STEP)
    seen = {tuple(s) for s in tried}
    ranked = []
    for o in np.arange(0.0, reach + 1e-6, BANK_STEP):
        for a in alongs:
            seat = [round(float(o), 3), round(float(a), 3)]
            if tuple(seat) in seen:
                continue
            thr, inside, back, flank = regions(out, along, seat)
            walls = back | flank
            if not walls.any() or (deck is not None and (deck & (thr | inside | walls)).any()):
                continue
            height = float(np.median(over[walls]))
            if height > 0.0:
                ranked.append((-height, abs(seat[1]), seat[0], seat))
    return [r[-1] for r in sorted(ranked)]


def _band_lines(out, along):
    """The window's lines of points that run out from the side across its middle (|along| <= SHORE_BAND), each in order of `out`."""
    rows = np.abs(along) <= SHORE_BAND
    lines = []
    # the lines run along the axis on which `out` changes
    axis = 1 if np.ptp(out[0, :]) > np.ptp(out[:, 0]) else 0
    for k in range(out.shape[1 - axis]):
        idx = [(k, i) if axis == 1 else (i, k) for i in range(out.shape[axis])]
        idx = [t for t in idx if rows[t]]
        if len(idx) >= 2:
            lines.append(sorted(idx, key=lambda t: float(out[t])))
    return lines


def shore_of(out, along, wet):
    """Units past the side where the water before a bank mouth ends across the side's middle: on each line of points running out from the
    room within SHORE_BAND of the middle, the first dry point after water; the nearest of the lines. None where no line has water then land."""
    best = None
    for line in _band_lines(out, along):
        seen = False
        for t in line:
            if wet[t]:
                seen = True
            elif seen:
                best = float(out[t]) if best is None else min(best, float(out[t]))
                break
    return best


def up_banks(sites):
    """The ways up out of a river into a cave in a sites.json document (bake/planes/instance_rules.py bank_of(), FIX.636, decided by Fable
    2026-11-25): {"room:up": {"side": the bank side's name, "sill": units over the waterline}}; the game stands the mouth there
    (BankMouth), never at the way's anchor in the stream. Empty without the document."""
    names = {"n": "north", "e": "east", "s": "south", "w": "west"}
    out = {}
    for site_rows in ((sites or {}).get("sites") or {}).values():
        for site in site_rows or ():
            for entrance in site.get("entrances") or ():
                if entrance.get("side") == "u" and entrance.get("bank") in names:
                    out["%s:up" % entrance["room"]] = {"side": names[entrance["bank"]], "sill": float(entrance.get("sill", 0.0))}
    return dict(sorted(out.items()))
