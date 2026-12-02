"""The ways in the bake gave no setting (the user, 2026-11-15: "the bake went through without errors or warnings of any kind, when
instance entrances got no setting and were not added to the world").

The land stage refuses a cave mouth's seat or a building's footprint where the land there is another's (bake/mouth_land.py UNLAID,
bake/building_fronts.py `unlaid`) and records why in mouth_seats.json; it never failed for that and never said so aloud. This is the
loud line: every such way by name, with its reason and what the game then draws, printed at the end of the release bake
(bake/release.sh) and of a preview (tools/preview_bake.sh). A warning, not a fault: the list is the work left.

Not listed, because nothing is refused there: a city's own gate (the city draws it) and a building entered from a room that is not
on the world's land (a room of a town or a castle: the game stands it at that room's side).

    python3 tools/entrance_report.py WORLD_FOLDER
    python3 tools/entrance_report.py --census WORLD_FOLDER [ROOM:SIDE ...]    every cave mouth by what backs it (census())
"""
from __future__ import annotations

import gzip
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

UNDER = "the room has no plate on the land"         # bake/mouth_land.py UNLAID["land"]: the way is under the land or the water
WATER = "water before the side"                     # UNLAID["water"]
CITY = "a city's gate stands on the city's own land"
HAND = "a hand stood it inside the room"
HANGS = 0.3                                         # units of air under a squeezed-in front that are a flaw to list
# What the game draws at a cave mouth out of water with no seat (src/runtime/rooms/cave_mouth.gd; bake/mouth_water.py's exclusions):
WATER_DRAWN = {"under the water": "nothing outside: the way is under the surface",
               "behind a waterfall": "left to the waterfall: its falling water and dark opening",
               "under a bridge": "nothing under the deck"}


def water_rooms(edges, kind="water"):
    """The "room:side" of every way of an edge table (edges.json.gz `edges`) that leaves a room of water (its class pair "water>...";
    `kind` "underwater": a room under the water)."""
    out = set()
    for e in edges or ():
        if isinstance(e, dict) and e.get("portal"):
            for face in ("a", "b"):
                pair = str(e.get("class_pair", ""))
                own = pair.split(">")[0] if face == "a" else pair.split(">")[-1].split("/")[0]
                if own == kind and e.get(face) and e.get("dir_" + face):
                    out.add("%s:%s" % (e[face], e["dir_" + face]))
    return out


def land_rooms(edges):
    """The "room:side" of every way of an edge table that leaves a room of the land (its class pair "land>..."): water_rooms()'s twin."""
    out = set()
    for e in edges or ():
        if isinstance(e, dict) and e.get("portal"):
            for face in ("a", "b"):
                pair = str(e.get("class_pair", ""))
                own = pair.split(">")[0] if face == "a" else pair.split(">")[-1].split("/")[0]
                if own == "land" and e.get(face) and e.get("dir_" + face):
                    out.add("%s:%s" % (e[face], e["dir_" + face]))
    return out


def laid_keys(folder):
    """The keys the side stage drew or holds in `folder`'s side_pieces.bin (a face's "room:dir|" or a pair's key): a side with pieces, or a hold row
    (a way-in model, a mouth, a twin...). set() with no file: the table alone speaks."""
    path = os.path.join(folder, "side_pieces.bin")
    if not os.path.exists(path):
        return set()
    sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__))))
    import side_closers_census
    head, cols = side_closers_census.read_pieces(path)
    names = head.get("edges", [])
    return {names[i] for i in set(cols["edge"].tolist())} | set(head.get("held") or ()) | set(head.get("entrances") or ())


def table_lines(edges, laid=frozenset()):
    """What the edge table shows of ways in with no setting ([[title, rows]]): a cave's mouth from the open land with no setting
    value (portal piece "cut", `mouth` "": the game heaps free rocks there), and a way drawn as a door into a roofed place whose side has
    no wall and no doorway piece (nothing for the door to stand in) -- unless the side stage laid something on it (`laid`, laid_keys(): the
    course's gap the door stands in, a way-in model that is the door; B5 step 5: 17396 east and 9083 north were such, the table alone said bare)."""
    heaps, bare = [], []
    for e in edges or ():
        p = e.get("portal") if isinstance(e, dict) else None
        if not p:
            continue
        pair = str(e.get("class_pair", ""))
        face = p.get("face") or "a"
        if p.get("piece") == "cut" and p.get("look") == "model" and not p.get("mouth") and pair.startswith("land>"):
            heaps.append("  mouth %s:%s (%s): no setting value -> a free heap of rocks" % (e.get(face), e.get("dir_" + face), pair))
        elif p.get("piece") == "door" and pair.split("/")[0].endswith(">indoors") and not pair.endswith("/vertical") and not (e.get("doorway") or {}).get("file") \
                and (e.get("closure_" + face) or {}).get("kind") in (None, "", "none") \
                and not ({e.get("key"), "%s:%s|" % (e.get(face), e.get("dir_" + face))} & laid):
            bare.append("  door %s:%s (%s): no wall and no doorway piece on its side" % (e.get(face), e.get("dir_" + face), pair))
    return [["%d cave mouths from the open land with no setting value, drawn as a free heap of rocks:", sorted(heaps)],
            ["%d doors into a roofed place with nothing to stand in:", sorted(bare)]]


def lines_of(seats, wet=frozenset(), table=(), dry=frozenset(), deep=frozenset()):
    """The warning's lines for a mouth_seats.json document: [] where every way in has its setting. `wet`: water_rooms(); `deep`: those
    out of a room under the water (water_rooms(kind="underwater"))."""
    rock, water, under = [], [], []
    for key, why in sorted((seats.get("unlaid") or {}).items()):
        if why == UNDER and key in dry:
            rock.append("  mouth %s: a room of a drawn place, not on the world's land -> a small rock with its hole at the side line" % key)
        elif why == UNDER:
            under.append(key)
        elif key in deep:
            water.append("  mouth %s: %s -> %s" % (key, why, WATER_DRAWN["under the water"]))
        elif why in WATER_DRAWN or key in wet:      # a room of water: the free rock at its waterline (CaveMouth.stands_in_water())
            water.append("  mouth %s: %s -> %s" % (key, why, WATER_DRAWN.get(why, "the free rock rising out of the water at the waterline "
                                                                                      "(none under a bridge or before a town)")))
        elif why == WATER:      # a dry room with water across its side: nothing (CaveMouth.UNLAID_UNDRAWN)
            water.append("  mouth %s: %s (a dry room) -> NOTHING is drawn" % (key, why))
        else:
            rock.append("  mouth %s: %s -> a small rock with its hole at the side line" % (key, why))
    inside = []
    for key, row in sorted((seats.get("buildings") or {}).items()):
        why = str(row.get("why") or "")
        # a front the land beyond would not hold stands inside its room (`inside`), its strip of the floor levelled or not (`laid`); a
        # hand that stood it inside chose so
        # squeezed in (FIX.539): a front with no land beyond its side stands in a third of its room, on levelled floor: that IS its
        # setting. Listed only where its floor could not be levelled, or it still hangs more than HANGS over it.
        if why in (CITY, UNDER, HAND) or (row.get("laid", True) and float(row.get("air") or 0.0) <= HANGS):
            continue
        inside.append("  %s %s: %s -> %s" % (row.get("piece", "building"), key, why or "no footprint",
                                             ("stands inside its room, %.2f in the air" % float(row.get("air") or 0.0)) if row.get("laid") else
                                             "stands inside its room on unlevelled floor" if row.get("inside") else "its land is not cut"))
    groups = [["%d cave mouths with no seat on the land, drawn as the fallback rock:", rock],
              ["%d cave mouths at the water with no seat on the land:", water],
              ["%d buildings and rock doors with no level footprint:", inside]] + [list(g) for g in table]
    count = sum(len(rows) for _title, rows in groups)
    out = ["WARNING: %d ways in got no setting from the bake" % count] if count else []
    for title, rows in groups:
        if rows:
            out.append(" " + title % len(rows))
            out.extend(rows)
    if under:      # no flaw: a way under the land or the water has no outside to draw; said, not counted
        out.append("entrance report: %d ways under the land or the water have nothing to draw (not counted)" % len(under))
    return out


# --- The backing census (the user, 2026-11-16: "a way-in piece is never drawn without solid land or rock behind it") ---

from bake.mouth_setin import PROUD, frame_box  # noqa: E402  (the bake's set-in rule, one home: bake/mouth_setin.py)

FLANK_SHARE = 0.5                                   # the least share of the frame's height the land beside it must stand (its sides in land)
FRAME_FRONT = -0.1                                  # MouthFrame.FRAME_FRONT: the model's front before the pocket's front
KNOB_ON_LAND = "small closed rock on land"          # CaveMouth.build_knob() on the world's land: the closed rock (FREE_FRAMES) where installed
KNOB_THROUGH = "through frame standing free"        # ... else a KNOB_FRAMES through-model standing free, its hole seen from behind
KNOB_CLOSED = "closed rock"                         # ... in a drawn place (KNOB_FREE: the closed free-standing rock)
FREE_FRAMES = ("rock_entrance_free",)               # CaveMouth.FREE_FRAMES: the closed rocks made to stand free (data/props/free_mouths.json)


def closed_rock_installed(root=None):
    """Whether one of FREE_FRAMES is installed (its row in data/props/free_mouths.json and its model file there): the game's knob on the
    land is then the small closed rock (CaveMouth.knob_frame()), else a through frame standing free."""
    root = root or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    path = os.path.join(root, "data", "props", "free_mouths.json")
    if not os.path.exists(path):
        return False
    with open(path) as handle:
        rows = json.load(handle).get("frames") or []
    return any(r.get("id") in FREE_FRAMES and os.path.exists(os.path.join(root, str(r.get("path", "")).replace("res://", "", 1)))
               for r in rows if isinstance(r, dict))


def land_knob(installed):
    """The census class of a mouth on the world's land with no seat: (the class it is drawn as, the class it is not): the small closed
    rock where installed, a through frame standing free where not; both are printed, the other 0."""
    return (KNOB_ON_LAND, KNOB_THROUGH) if installed else (KNOB_THROUGH, KNOB_ON_LAND)


def backing(over, out, along, seat, box):
    """{top, behind, flanks}: the frame's top over the door's floor, the land at its back (the 75th percentile over the middle 60% of
    its width, at least a row, from its back to 2.5 units past it) and beside it (the median over 3 units past either side, along its depth), all over the
    door's floor (`over`, on points `out`, `along` in units). None where no point is there."""
    import numpy as np
    left, right, top, depth = box
    s_out, s_at = float(seat[0]), float(seat[1])
    a = along - s_at
    front = s_out + FRAME_FRONT
    back = front + depth
    middle = (a > min(left * 0.6, -1.1)) & (a < max(right * 0.6, 1.1))     # (a point every 2 units: a narrow middle holds a row)
    behind = middle & (out >= back - 0.5) & (out <= back + 2.5)
    deep = (out >= front) & (out <= max(back, front + 2.0))
    sides = [deep & (a < left) & (a >= left - 3.0), deep & (a > right) & (a <= right + 3.0)]
    if not behind.any() or not all(m.any() for m in sides):
        return None
    return {"top": round(top, 1), "behind": round(float(np.percentile(over[behind], 75)), 1),
            "flanks": [round(float(np.median(over[m])), 1) for m in sides]}


THIN_SHARE = 1.0 / 3.0                              # a frame this share of its pocket's depth (to the rock behind it) deep or less is thin
SET_IN = ("back not in rock", "thin", "sides open")  # setting()'s classes (MAPEDIT.887: "very thin. the back side of the entrance does
                                                    # not touch the actual wall"; FIX.511: "like a portal almost standing in front")


def drawn_land(fine, cuts, box, plate, letter):
    """land(outs, at) as bake/mouth_setin.py grid_land(), the land as the game draws it (bake/shape_checks.py sample_drawn_many(): its triangles and cuts)
    over the door's floor, at the side `letter` of the room of `plate` (mouth_land.frame()'s units turned back into cells)."""
    import numpy as np
    from bake import mouth_land as ml
    from bake.shape_checks import sample_drawn_many
    cx, cy = ml.middle(plate)
    pw, ph = (plate.get("part") or [ml.CELL, ml.CELL])[:2]
    floor = ml.door_floor(plate)

    def land(outs, at):
        outs = np.asarray(outs, np.float64)
        ats = np.full_like(outs, float(at))
        if letter in "ns":
            sign = 1.0 if letter == "n" else -1.0
            east, north = cx + ats / ml.CELL, cy + sign * (outs + ph / 2.0) / ml.CELL
        else:
            sign = 1.0 if letter == "e" else -1.0
            east, north = cx + sign * (outs + pw / 2.0) / ml.CELL, cy + ats / ml.CELL
        return sample_drawn_many(fine, cuts, box, east, north) - floor
    return land


def setting(over, out, along, seat, box, depth=None, land=None):
    """{back, sides, pocket, depth, classes}: a laid frame of `box` (frame_box(); `depth` in place of its own) as MouthFrame.build() draws it
    (bake/mouth_setin.py measure(), the bake's own rule: the land at its back's plane and just outside its sides' planes along its drawn
    depth, `land`: drawn_land(), or grid_land() of `over`), the pocket's depth from its front to the rock behind it (mouth_frames.fill_of()),
    and SET_IN's classes it is in: its back over open land (PROUD under its top), thin (THIN_SHARE of the pocket's depth with open land
    behind it), a side's land under SIDE_SHARE of its top. None where no point is there. (The sides were the median of the grid's rows a
    unit before the front to a unit past the back: on a frame 1.6 deep behind the shallow pocket two rows, one of them the room's floor
    before the face, read half the face's height: 35 narrow mouths "sides open" whose sides stand in the face, 2026-11-18.)"""
    from bake import mouth_frames, mouth_setin
    top, own = box[2], box[3]
    depth = own if depth is None else depth
    got = mouth_setin.measure(out, along, over, seat, box, depth, land)
    fill = mouth_frames.fill_of(out, along, (float(seat[0]), float(seat[1])))
    if got is None or fill is None:
        return None
    pocket = fill - mouth_frames.INTO_BACK
    found = mouth_setin.open_of(got, top)
    classes = [c for c in SET_IN if c in found or (c == "thin" and mouth_setin.BACK_IN in found and depth <= pocket * THIN_SHARE)]
    return {"back": round(got["back"], 1), "sides": [round(x, 1) for x in got["sides"]], "pocket": round(pocket, 1), "depth": round(depth, 1),
            "fill": fill, "classes": classes}


from bake.mouth_relief import ALONE_RAISE  # noqa: E402  (units a laid mouth's raise rises on flat land: the bake's measure, one home)


def alone_of(over, out, along, mine, raised=None):
    """Whether a laid mouth's raised land stands as a lone mound: it rises ALONE_RAISE over the door's floor while the land past the side
    round it is flat (bake/mouth_relief.py flat_round(), the bake's; the coordinator, 2026-11-17: 13045 S, 118877 E). `raised`: all the land
    the lay raised (mouth_seats.json `raised`, FIX.548): with it, the bake's own rule on the land outside the footprint and the raise (the
    round and the relief behind the side: the mouth's body past its footprint no longer reads as relief); without it (a world before that
    key), the footprint `mine` alone and the round alone (behind=False: the stamp past the footprint stood behind the side, read as relief)."""
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from bake import mouth_relief
    if raised is None:
        return bool(mine.any() and float(over[mine].max()) >= ALONE_RAISE and mouth_relief.flat_round(over, out, along, mine, behind=False))
    whole = mine | raised
    return bool(whole.any() and float(over[whole].max()) >= ALONE_RAISE and mouth_relief.flat_round(over, out, along, whole))


LOW_BARE = "bare opening on land too low for it"


def low_of(over, out, along, mine, raised=None):
    """Whether a laid bare opening stands on land too low for it (bake/mouth_relief.py low_for_bare(), the bake's rule before the lay;
    Fable 2026-12-02, FIX.548's 118877 E): read outside its own footprint `mine` and raise `raised` (mouth_seats.json), the land as it stood."""
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from bake import mouth_relief
    return mouth_relief.low_for_bare(over, out, along, mine if raised is None else mine | raised)


LEAF_UNLIKE = "shut by a rock slab, its door iron"


def leaf_unlike(frame, door):
    """Whether a laid frame (mouth_seats.json `frames` row) is shut by the rock slab (mouth_frames.LEAF_SLAB) where its way's own door look
    (the edge's `door`) is iron (mouth_frames.iron_door()): the game draws a slab of rock in an iron gate's opening (118575 S, FIX.548)."""
    from bake import mouth_frames
    return str((frame or {}).get("leaf", "")) == mouth_frames.LEAF_SLAB and mouth_frames.iron_door(door)


def footprint(runs, win, shape):
    """The mask of a laid footprint (mouth_seats.json `laid`: "j:i_from-i_to ..." on the fine grid) on the window `win`."""
    import numpy as np
    j0, _j1, i0, _i1 = win
    mask = np.zeros(shape, bool)
    for run in str(runs or "").split():
        j, span = run.split(":")
        a, b = (int(v) for v in span.split("-"))
        if 0 <= int(j) - j0 < shape[0]:
            mask[int(j) - j0, max(a - i0, 0):max(b - i0, 0)] = True
    return mask


FAMILIES = {"R": "rock", "C": "clay", "S": "sandstone", "I": "ice", "B": "bank", "K": "chalk"}   # HeightStory.FAMILY_OF_LETTER


GROUND = ("clay", "rock")                           # bake/face_kinds.py mouth_family(): a mouth's face with no face beside it, its room's ground


def odd_family(faces, letter):
    """The family of a mouth's face (heights.json `faces` of the room outside, its side `letter`) where it differs from every other face
    family of that room, or, the mouth's face the only one (on open land), where it is no room's ground (GROUND), else ""."""
    word = str(faces or "")
    by = {word[k]: FAMILIES.get(word[k + 1], "") for k in range(0, len(word) - 2, 3)}
    own = by.pop(letter, "")
    if not by:
        return own if own not in GROUND else ""
    return own if own and own not in by.values() else ""


PLATE = 0.6 - 0.2                                   # units behind the seat a bare opening's plate stands (PortalIcon.INSET_DARK, CaveMouth.SEAT_FRONT)
FRAME_DARK = (0.25, 0.45, 0.6)                      # MouthFrame.FRAME_DARK_LEAST, FRAME_DARK_SHARE, FRAME_DARK_MOST: a model's plate from its front
CUT_SLACK = 2.0 / 8.0                               # units: a crossing step of the land's cuts (bake/land_codecs.py Q_STEPS on a 2-unit edge)
OLD_REACH = 0.6 + 1.6 + 0.5 + 2.0                   # units behind the seat the pocket was cut to its back row before MAPEDIT.887's rule
OPEN_BEHIND = "open cut behind the plate"


def plate_of(frame, rows):
    """(units behind the seat the plate (the opening's dark) stands, the most the frame covers behind the seat (a model's roof to its
    back), the opening's half width, its top over the door's floor) as the game draws it (MouthFrame.build(), bare()); None for none."""
    if frame.get("bare"):
        wide, high = (float(v) for v in frame["bare"][:2])
        return PLATE, PLATE, wide / 2.0, high
    row = rows.get(frame.get("model"))
    if row is None:
        return None
    left, right, _top, depth = frame_box(row, frame["scale"])
    o = row["opening"]
    deep = float(o.get("depth", 1.0)) * float(frame["scale"][2])
    least, share, most = FRAME_DARK
    at = min(max(FRAME_FRONT + deep * share, least), most) - 0.2
    high = (float(o["top"]) - float(o["sill"])) * float(frame["scale"][1])
    return at, max(at, FRAME_FRONT - 0.2 + depth), 0.5 * (float(o["x"][1]) - float(o["x"][0])) * float(frame["scale"][0]), high


def open_behind(over, out, along, seat, plate):
    """How far (units) the land behind a laid mouth's plate (plate_of()) lies under the plate's top within the opening's width, past what
    its frame covers and a crossing step of the cuts (CUT_SLACK), to OLD_REACH behind the seat: 0.0 where it is whole (the user,
    2026-11-17, 2718 W: "behind the entrance plate, there is still like a huge dip in the cliff"; FIX.531: "by making the wall flat")."""
    import numpy as np
    _at, covered, half, top = plate
    s_out, s_at = float(seat[0]), float(seat[1])
    m = (np.abs(along - s_at) < half) & (out > s_out + covered + CUT_SLACK) & (out <= s_out + OLD_REACH)
    return round(max(0.0, top - float(over[m].min())), 2) if m.any() else 0.0


# A seated mouth whose model a hand stands elsewhere in its room (the game's LocalSpaceRoot.side_door_stand(): a room place `exit:<side>`
# with `at`, data/overlays/layout_hand.json `place`) while the bake had no hand site for it (the edge's portal `hand_front`): its plate
# is not at the pocket, so the open-behind read does not judge it; listed apart (tests/entrances_smoke.gd hand_away(), the same rule and
# tolerances). The game also needs the way drawn inside the room (`inside`); this port takes a lip on the side line (mouth_seats.json
# `band`: the cell beyond is another room's) for that, and does not read a Portal's hand_at / hand_facing.
HAND_AWAY = 2.0                                     # units from the seat's front
HAND_TURN = 1.0                                     # degrees off the side's bearing
NORMALS = {"north": (0.0, 1.0), "south": (0.0, -1.0), "east": (1.0, 0.0), "west": (-1.0, 0.0)}


def hand_places(root=None):
    """{(room id, side name): (x, y)}: the hand's room places of the ways out (`exit:<side>` with a two-number `at`, units round the
    room's middle, y north), by the map's room ids."""
    root = root or os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    path = os.path.join(root, "data", "overlays", "layout_hand.json")
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        rooms = json.load(handle).get("rooms") or {}
    sys.path.insert(0, root)
    from bake import mapxml
    ids = {str(r.server): str(r.id) for r in mapxml.rooms_of(mapxml.default_map())}
    out = {}
    for key, row in rooms.items():
        for name, place in ((row or {}).get("place") or {}).items() if isinstance(row, dict) else ():
            at = (place or {}).get("at") if isinstance(place, dict) else None
            side = name.split(":", 1)[1] if name.startswith("exit:") else ""
            if side in NORMALS and isinstance(at, list) and len(at) == 2 and key.split(":", 1)[-1] in ids:
                out[(ids[key.split(":", 1)[-1]], side)] = (float(at[0]), float(at[1]))
    return out


def hand_away(at, side, seat, half=8.0, spot=None):
    """Why a model a hand stands at `at` (units round the room's middle, y north) stands away from the mouth's bake seat `seat` (out,
    along) on `side`, "" where it stands there (within HAND_AWAY, turned no more than HAND_TURN). As the game clamps it into the room."""
    import math
    nx, ny = NORMALS[side]
    out, along = float(seat[0]), float(seat[1]) if len(seat) > 1 else 0.0
    fx, fy = nx * (half + out), ny * (half + out)
    off = min(math.hypot(at[0] - fx + k * ny * along, at[1] - fy - k * nx * along) for k in (1, -1))
    base = math.degrees(math.atan2(-nx, -ny)) % 360.0
    face = math.degrees(math.atan2(-at[0], -at[1])) % 360.0 if math.hypot(*at) > 0.5 else base
    turn = abs((face - base + 180.0) % 360.0 - 180.0)
    return "" if off <= HAND_AWAY and turn <= HAND_TURN else "%.1f units from its seat, turned %.0f degrees" % (off, turn)


def proud_of(b):
    """Whether a frame with backing `b` stands proud: over the land behind it by more than PROUD, or a flank under FLANK_SHARE of it."""
    return b["top"] - b["behind"] > PROUD or min(b["flanks"]) < b["top"] * FLANK_SHARE


HAND_PLACED = "seated mouths standing at a hand place away from their bake seat (not judged behind the plate)"


def census(folder, ways=()):
    """Every cave mouth's way in by what backs it (lines to print): laid and backed, laid and standing proud (with the amounts), the
    small closed rock on the land (or a through frame standing free where that rock is not installed: land_knob()), the closed rock of a
    drawn place, the water rock, left to a waterfall, nothing; and the `cut` pieces with no mouth."""
    import numpy as np
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from bake import mouth_frames, mouth_land as ml
    from bake.grid import east_cells, north_cells
    from bake.world_io import as_folder
    world = as_folder(folder)
    seats = world.load("mouth_seats.json")
    edges = []
    if os.path.exists(os.path.join(folder, "edges.json.gz")):
        with gzip.open(os.path.join(folder, "edges.json.gz")) as handle:
            edges = json.load(handle).get("edges") or []
    wet, dry, deep = water_rooms(edges), land_rooms(edges), water_rooms(edges, "underwater")
    rows = {r["id"]: r for r in mouth_frames.table()}
    meta = world.load("world.json")
    box_w = meta["box"]
    plates = world.load(meta["surface"]["document"])["plates"]
    fine = np.asarray(world.fine, np.float32)
    from bake.shape_checks import load_cuts
    cuts = load_cuts(folder)
    names = {v: k for k, v in ml.SIDES.items() if len(k) > 1}
    knob, not_knob = land_knob(closed_rock_installed())
    from bake import mouth_relief
    looks = mouth_frames.mouth_looks(world.load("sites.json") if world.exists("sites.json") else None)
    keys = {"%s:%s" % (m["room"], names[m["side"]]): m["key"] for m in ml.mouths_of(edges, ml.SEATED)}
    low_hill, low_other = [], []
    kinds, proud, knobs, asked, alone, odd, behind, slabs = {knob: 0, not_knob: 0}, [], [], [], [], [], [], []
    doors = {}       # "room:side" -> the way's own door look (the edge's `door` material and leaf), for leaf_unlike()
    for e in edges:
        p, d = (e.get("portal") or {}) if isinstance(e, dict) else {}, e.get("door") if isinstance(e, dict) else None
        face = p.get("face")
        if isinstance(d, dict) and face in ("a", "b") and str(e.get("dir_" + face, "")).lower() in ml.SIDES:
            doors["%s:%s" % (e.get(face), names.get(ml.SIDES[str(e.get("dir_" + face)).lower()], ""))] = {
                k: str(d.get(k) or "") for k in ("material", "leaf")}
    set_in, filled = {c: [] for c in SET_IN}, {c: [] for c in SET_IN}
    heights = world.load("heights.json").get("rooms", {}) if world.exists("heights.json") else {}
    sited = {(m["room"], names[m["side"]]) for m in ml.mouths_of(edges, ml.SEATED) if m.get("hand")}    # the bake's hand sites
    places, placed = hand_places(), []
    for key, frame in sorted((seats.get("frames") or {}).items()):
        room, side = key.split(":")
        model = frame.get("model")
        plate = plates.get(room)
        bare = frame.get("bare")
        if (model not in rows and not bare) or plate is None or key not in seats.get("seats", {}):
            kinds["laid, unmeasured"] = kinds.get("laid, unmeasured", 0) + 1
            continue
        letter = ml.SIDES[side]
        j0, j1, i0, i1 = ml.window_of(plate, letter, box_w, ml.WINDOW_IN)
        j0, i0 = max(j0, 0), max(i0, 0)
        jj, ii = np.mgrid[j0:j1, i0:i1]
        out, along, _run = ml.frame(plate, letter, east_cells(box_w, ii), north_cells(box_w, jj))
        seat = seats["seats"][key]
        family = odd_family((heights.get(room) or {}).get("faces"), letter)
        if family:
            odd.append("  %s: %s" % (key, family))
        over = fine[j0:j1, i0:i1] - ml.door_floor(plate)
        mine = footprint((seats.get("laid") or {}).get(key), (j0, j1, i0, i1), over.shape)
        raised = footprint(seats["raised"].get(key), (j0, j1, i0, i1), over.shape) if "raised" in seats else None
        if bare and low_of(over, out, along, mine, raised):
            (low_hill if mouth_relief.hillside({"look": looks.get(keys.get(key, ""), {})}) else low_other).append(
                "  %s: %s" % (key, keys.get(key, "")))
        if alone_of(over, out, along, mine, raised):
            alone.append("  %s %s: raised %.1f, seat %s" % (key, model or "bare", float(over[mine | raised if raised is not None else mine].max()), seat))
        if leaf_unlike(frame, doors.get(key)):
            slabs.append("  %s %s: door %s" % (key, model or "bare", doors.get(key)))
        b = backing(over, out, along, (seat[0], seat[1] if len(seat) > 1 else 0.0),       # a sunk opening's top: over its sunk sill
                    (-bare[0] / 2.0, bare[0] / 2.0, bare[1], ml.POCKET_DEPTH) if bare else frame_box(rows[model], frame["scale"]))
        where = places.get((room, side)) if key in (seats.get("band") or ()) and (room, side) not in sited else None
        away = hand_away(where, side, seat) if where else ""
        if away:
            placed.append("  %s: %s" % (key, away))
        dip = 0.0 if away else open_behind(over, out, along, (seat[0], seat[1] if len(seat) > 1 else 0.0), plate_of(frame, rows))
        if dip > 0.1:
            behind.append("  %s %s: %.1f under the plate's top behind it" % (key, model or "bare", dip))
        drawn = drawn_land(fine, cuts, box_w, plate, letter)
        got = None if bare else setting(over, out, along, (seat[0], seat[1] if len(seat) > 1 else 0.0), frame_box(rows[model], frame["scale"]),
                                        land=drawn)
        if got:      # and as the fill rule draws it (mouth_frames.fit()'s `fill`: drawn out to the rock behind its pocket)
            again = setting(over, out, along, (seat[0], seat[1] if len(seat) > 1 else 0.0), frame_box(rows[model], frame["scale"]),
                            max(got["depth"], got["fill"]), land=drawn)
            for c in got["classes"]:
                set_in[c].append("  %s %s: %s" % (key, model, got))
            for c in (again or {}).get("classes", ()):
                filled[c].append(key)
        model = model or "bare %.1f x %.1f" % tuple(bare)
        if key in ways:
            asked.append("  %s %s: %s; set in: %s" % (key, model, b, got))
        if b is None:
            kinds["laid, unmeasured"] = kinds.get("laid, unmeasured", 0) + 1
        elif proud_of(b):
            kinds["stands proud"] = kinds.get("stands proud", 0) + 1
            proud.append("  %s %s: top %.1f, land behind %.1f (proud %.1f), flanks %.1f / %.1f" % (
                key, model, b["top"], b["behind"], b["top"] - b["behind"], b["flanks"][0], b["flanks"][1]))
        else:
            kinds["backed (bare opening)" if bare else "backed"] = kinds.get("backed (bare opening)" if bare else "backed", 0) + 1
    for key, why in sorted((seats.get("unlaid") or {}).items()):
        if why == UNDER:
            kind = KNOB_CLOSED if key in dry else "nothing (under the land or the water)"
        elif key in deep or why in ("under the water", "under a bridge"):
            kind = "nothing (under the water or a bridge)"
        elif why == "behind a waterfall":
            kind = "left to a waterfall"
        elif key in wet:
            kind = "water rock"
        elif why == WATER:
            kind = "nothing (water before a dry room's side)"
        else:
            kind = knob
            knobs.append("  %s: %s" % (key, why))
        kinds[kind] = kinds.get(kind, 0) + 1
    laid = set(seats.get("seats") or {}) | set(seats.get("unlaid") or {})
    for m in ml.mouths_of(edges, ml.SEATED):
        key = "%s:%s" % (m["room"], names[m["side"]])
        if key not in laid:      # no seat, no reason: no pocket (CaveMouth.no_pocket()): the knob too, but from water
            kind = "water rock" if key in wet else knob
            kinds[kind] = kinds.get(kind, 0) + 1
            if kind == knob:
                knobs.append("  %s: no seat (unseated)" % key)
    heaps = [l for title, group in table_lines(edges) if title.startswith("%d cave") for l in group]
    order = ["backed", "backed (bare opening)", "stands proud", "laid, unmeasured", KNOB_ON_LAND, KNOB_THROUGH, KNOB_CLOSED, "water rock",
             "left to a waterfall"]
    line = "backing census: " + ", ".join("%s %d" % (k, kinds[k]) for k in order + sorted(set(kinds) - set(order)) if k in kinds)
    sets = ["set-in census (framed models): " + ", ".join("%s %d (drawn to the rock behind: %d)" % (c, len(set_in[c]), len(filled[c]))
                                                          for c in SET_IN)]
    for c in SET_IN:
        sets += [" %s (%d):" % (c, len(set_in[c]))] + set_in[c] + ([" %s after the fill rule: %s" % (c, " ".join(filled[c]))] if filled[c] else [])
    return [line + ", cut pieces with no mouth %d; of the laid, raised alone %d, face family unlike the room's others %d, %s %d, %s %d, "
            "%s: hillside %d, other %d" % (len(heaps), len(alone), len(odd), OPEN_BEHIND, len(behind), LEAF_UNLIKE, len(slabs), LOW_BARE,
                                           len(low_hill), len(low_other))] + sets + [" %s (%d):" % (OPEN_BEHIND, len(behind))] + behind + [
            " %s (%d):" % (HAND_PLACED, len(placed))] + placed + [
            " %s, hillside ways: the small closed rock after the next bake (%d):" % (LOW_BARE, len(low_hill))] + low_hill + [
            " %s, other ways: unchanged (%d):" % (LOW_BARE, len(low_other))] + low_other + [
            " stands proud (%d):" % len(proud)] + proud + [" raised alone (%d):" % len(alone)] + alone + [" %s (%d):" % (LEAF_UNLIKE, len(slabs))] + slabs + [" face family unlike the room's others (%d):" % len(odd)] + odd + \
        [" %s (%d):" % (knob, len(knobs))] + knobs + ([" asked:"] + asked if asked else [])


def main(argv):
    if len(argv) > 2 and argv[1] == "--census":
        print("\n".join(census(argv[2], argv[3:])))
        return 0
    folder = argv[1] if len(argv) > 1 else ""
    path = os.path.join(folder, "mouth_seats.json")
    if not os.path.exists(path):
        print("entrance report: no mouth_seats.json in %s" % (folder or "(no folder given)"))
        return 0
    with open(path) as handle:
        seats = json.load(handle)
    wet, table, dry, deep = frozenset(), (), frozenset(), frozenset()
    edges = os.path.join(folder, "edges.json.gz")
    if os.path.exists(edges):
        with gzip.open(edges) as handle:
            rows = json.load(handle).get("edges")
        wet, table, dry = frozenset(water_rooms(rows)), table_lines(rows, laid_keys(folder)), frozenset(land_rooms(rows))
        deep = frozenset(water_rooms(rows, "underwater"))
    lines = lines_of(seats, wet, table, dry, deep)
    print("\n".join(lines) if lines else "entrance report: every way in has its setting")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
