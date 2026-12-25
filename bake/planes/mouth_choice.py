"""The seats a cave mouth's pocket tries and how one is chosen (beside bake/planes/mouth_land.py, which re-exports these; lay() runs them).

The order (seats_to_try(): along the side nearest first, from the face's foot back toward the room; a water room's up its water, then
bake/mouth_water.bank_seats()), a hand's site last (hand_seats()), and the graded choice (the user, 2026-11-16: "Keep the rules, add the
graded choice for E21"; grade()): among the seats that keep E12 and E21 and whose pocket holds, the first whose rim steps lie well inside
rim_most() (rim_margin() RIM_EASE or more) and whose frame model, a rock's (not a knoll's), stands set into the land laid there
(bake/planes/mouth_setin.py: its back and both sides in the land, 2026-11-18) is laid; else the first well inside (a mouth whose first seat
is well inside and set in keeps it, one no seat sets in the seat it had); else the one most inside the range (near its top, the first
of equals); none: a hand's shallower seats; none: unlaid (the game's small rock or waterline rock). Pure."""
from __future__ import annotations

HAND_DEEPEST = 0.6 + 1.6 + 0.5
RIM_EASE = 0.05


def rim_margin(up, down, up_most, down_most):
    """How far inside E21's range a footprint's rim steps (`up`, `down`) lie: the smaller share of rim_most()'s (`up_most`, `down_most`)
    left; 0 at the limit, 1 for no step."""
    return min(1.0 - up / up_most, 1.0 - down / down_most)


SET_IN = (2, 0.0)


def grade(margin, out, along, over, seat, fitted=None):
    """The rank of a seat that keeps the rules (rim_margin() `margin`), higher is better, the first of equals laid: SET_IN where it is well
    inside E21's range (RIM_EASE) and the frame chosen first (`fitted`: bake/planes/mouth_relief.py first_frame(), its `box`; lay_once() gives a
    rock's only, a knoll's rounded flanks fall away beside any frame) stands set into
    the land laid there (`over`: the land minus the door's floor, on points `out`, `along`; bake/planes/mouth_setin.py measure(), open_of()) or
    has no box to read (a bare opening, none: as before); (1, 0.0) well inside but not set in (a side over open land, water, another
    room's low ground, or the back over a dip: 12977 W, 98938 S, 112998 S, 2026-11-18); (0, margin) near E21's limit."""
    if margin < RIM_EASE:
        return (0, float(margin))
    box = (fitted or {}).get("box")
    if not box:
        return SET_IN
    from bake.planes import mouth_setin
    got = mouth_setin.measure(out, along, over, seat, box)
    return SET_IN if got is None or not mouth_setin.open_of(got, box[2]) else (1, 0.0)


def seats_to_try(foot, run, water=False, hand=None):
    """The seats [out, along] a pocket tries, in order (E20): along the side nearest first (|along| <= run/2 - POCKET_HALF - POCKET_RIM), and on
    each from the face's foot back toward the room, at most SLIDE_BACK into the own cell. A `water` room's first goes on from the foot up
    the water, to WATER_REACH past the side (the water is its threshold: its mouth is where the water meets the face, 18518 N, 116953 W).
    `hand`: where along the side a hand stood the way (its portal's hand_front `along`, FIX.555): "nearest" is to it, kept in the side
    (the hand's own place first, then the side's steps nearest it), where the game stands the model; else to the side's middle."""
    from bake.planes.mouth_land import ALONG_STEP, POCKET_HALF, POCKET_RIM, SLIDE_BACK, SLIDE_STEP, WATER_REACH
    most = max(run / 2.0 - POCKET_HALF - POCKET_RIM, 0.0)
    alongs = [0.0]
    k = 1
    while k * ALONG_STEP <= most + 1e-6:
        alongs += [k * ALONG_STEP, -k * ALONG_STEP]
        k += 1
    if hand is not None:
        said = round(min(max(float(hand), -most), most), 3)
        alongs = [said] + sorted((a for a in alongs if abs(a - said) > 1e-6), key=lambda a: abs(a - said))
    outs = [float(foot)]
    while water and outs[-1] + SLIDE_STEP <= WATER_REACH + 1e-6:
        outs.append(round(outs[-1] + SLIDE_STEP, 3))
    outs.append(float(foot))
    while outs[-1] - SLIDE_STEP > -SLIDE_BACK + 1e-6:
        outs.append(round(outs[-1] - SLIDE_STEP, 3))
    if outs[-1] > -SLIDE_BACK + 1e-6:
        outs.append(-SLIDE_BACK)
    outs = list(dict.fromkeys(outs))
    return [[o, a] for a in alongs for o in outs]


def hand_seats(hand):
    """A hand's site set into its room (MAPEDIT.606): the seats inside the room it tries last, the pocket's back on the side line at the
    hand's depth (at most HAND_DEEPEST) first, then shallower by SLIDE_STEP to the side line, each at the hand's `along` first, then slid
    along within its `width` (ALONG_STEP, nearest first)."""
    from bake.planes.mouth_land import ALONG_STEP, POCKET_WIDTH, SLIDE_STEP
    deep, at = min(float(hand.get("depth", HAND_DEEPEST)), HAND_DEEPEST), float(hand.get("along", 0.0))
    room = max((float(hand.get("width", POCKET_WIDTH)) - POCKET_WIDTH) / 2.0, 0.0)
    alongs = [at] + [at + sign * k * ALONG_STEP for k in range(1, int(room / ALONG_STEP + 1e-6) + 1) for sign in (1, -1)]
    return [[round(-deep + k * SLIDE_STEP, 3), round(a, 3)] for k in range(int(deep / SLIDE_STEP + 1e-6) + 1) for a in alongs]


DRAWN = ("pocket", "knob", "free_rock", "water_rock", "abutment_opening", "model", "front", "fall_opening", "none")
MOUTHS = ("pocket", "knob", "free_rock", "water_rock", "abutment_opening", "fall_opening")
ROCKS = ("knob", "free_rock", "water_rock", "abutment_opening")
WAY_OUT_WHY = "a way out only (MAPEDIT.83)"
WHY_NONE = ("a hand's outside: none", "a gem is its front", WAY_OUT_WHY)
SET_IN_PIECES = ("cut", "inset")
OPEN_CLASSES = ("land", "city")
WATER_CLASSES = ("water",)
DRAWN_KEY = "drawn"
SIDE_WHY = "the way's side draws it"
WHY_NONE += (SIDE_WHY,)


def ways_in(edges):
    primary, secondary = [], []
    for e in edges:
        p = e.get("portal") or {}
        face = p.get("face")
        if e.get("kind") != "drawn" or face not in ("a", "b"):
            continue
        primary.append(("%s:%s" % (e.get(face, ""), str(e.get("dir_" + face, "")).lower()), e, p))
        by_space = p.get("by_space") or {}
        for entry in p.get("spaces") or ():
            sub_face = entry.get("face")
            if sub_face not in ("a", "b") or str(entry.get("look", "")) == "none":
                continue
            sub = dict(entry, **(by_space.get(str(entry.get("space", ""))) or {}))
            secondary.append(("%s:%s" % (e.get(sub_face, ""), str(e.get("dir_" + sub_face, "")).lower()), e, sub))
    return primary + secondary


def one_ways(edges):
    """The keys of the edges of kind `drawn` with no portal row (one-way exits into a place: no way in is drawn there), for the report."""
    return sorted(str(e.get("key", "")) for e in edges if e.get("kind") == "drawn" and (e.get("portal") or {}).get("face") not in ("a", "b"))


def class_of(edge, face):
    """The class of the room on `face` of `edge` (its `class_pair` "a>b/passage"): land, city, water, indoors, under, underwater."""
    pair = str(edge.get("class_pair", "")).split("/")[0].split(">")
    return pair[0 if face == "a" else 1] if len(pair) == 2 else ""


def is_cave(portal):
    """Whether the way `portal` is drawn as a cave's mouth: the place's icon a cave, or its piece an opening set into the land (SET_IN_PIECES,
    CaveMouth.front_shown()); a miniature's window is its rooms', never a mouth."""
    return portal.get("piece") in SET_IN_PIECES or (portal.get("icon") == "cave" and portal.get("piece") != "window")


def framed_rooms(frames):
    """{room: space} of the rooms drawn in a place's own frame (the edge table's `frames`: no land of the world round them)."""
    out = {}
    for space, frame in (frames or {}).items():
        for room in (frame.get("rooms") or {}):
            out.setdefault(str(room), space)
    return out


def settlements(edges):
    """{space} whose place is a whole town or village drawn in its own frame (its portal's icon; CaveMouth's old SETTLEMENTS)."""
    return {str(p.get("space")) for _k, _e, p in ways_in(edges) if p.get("icon") in ("town", "village")}


def under_decks(fixed=None, frames=None):
    """{room} of the rooms of water under a bridge's deck: the river a world bridge spans (heights.json `fixed`, its rows of kind
    "bridge" and their `river`, the settling's river_under()) and, in a place's own frame (the edge table's `frames`, no plates there),
    a room of water with a dry room of its frame straight over it (a deck over the water: Tharbad's On the Bridge over 11595). Pure."""
    from bake.shared import vocab
    water, wet_or_under = vocab.terrain("water"), vocab.terrain("water_and_under")
    out = {str(row["river"]) for row in (fixed or {}).values() if row.get("kind") == "bridge" and row.get("river")}
    for frame in (frames or {}).values():
        rooms = frame.get("rooms") or {}
        wet = {r: v for r, v in rooms.items() if len(v) > 9 and v[9] in water}
        for room, v in wet.items():
            if any(other != room and len(w) > 9 and w[9] not in wet_or_under and abs(w[0] - v[0]) < 0.5
                   and abs(w[1] - v[1]) < 0.5 and w[4] > v[4] for other, w in rooms.items()):
                out.add(str(room))
    return out


def mouth_word(key, edge, portal, doc, falls, framed, towns, bridged=frozenset()):
    """(word, why) of the cave way `key` (is_cave()): fall_opening behind a waterfall (`falls` {room: side letter}, or the land stage's
    reason); knob out of a room under the water, whatever the land stage says (the game stands it on the bed, under the surface); pocket
    where the land stage seated it (its `seats`, not `unlaid`), or the bake's `hole`, or with no setting value in a walled room; else the
    rock with its hole: abutment_opening where that rock's room lies under a bridge's deck (`bridged`, under_decks(); or the land stage's
    reason "under a bridge"), water_rock in a room of water or with water before the side, free_rock in a room of a place's own frame
    that is no town's (`framed`, `towns`), knob on the world's land."""
    from bake.planes.mouth_land import UNLAID
    room, side = key.split(":", 1)
    face = portal.get("face")
    unlaid = str((doc.get("unlaid") or {}).get(key, ""))
    mouth = str(portal.get("mouth") or "")
    if falls.get(room) == side[:1] or unlaid == UNLAID["falls"]:
        return "fall_opening", ""
    if class_of(edge, face) == "underwater":
        return "knob", ""
    seated = key in (doc.get("seats") or {}) and not unlaid
    if mouth == "hole" or seated:
        return "pocket", ""
    if not mouth and class_of(edge, face) not in OPEN_CLASSES + WATER_CLASSES:
        return "pocket", ""
    if room in bridged or unlaid == UNLAID["bridge"]:
        return "abutment_opening", ""
    if class_of(edge, face) in WATER_CLASSES or unlaid == UNLAID["water"]:
        return "water_rock", ""
    space = framed.get(room)
    if space is not None and space not in towns:
        return "free_rock", ""
    return "knob", ""


def drawn_table(edges, doc, falls=None, outside=None, frames=None, fixed=None, sides=None, courses=None):
    """{"room:side": {"drawn": word, "why"?: reason, "untried"?: why a rock stands where no seat was tried}}: THE one decision of what every way into a place draws (fact wayin.drawn). Cave ways
    are this file's (mouth_word()), the rest entrance_fronts.drawn_word()'s (model, front or none), a bank way up out of a river
    (`banks`, mouth_water.up_banks()) the pocket the land stage seated in its bank side, else a water_rock there. `doc`: mouth_seats.json as the land stage and the building fronts
    wrote it; `falls` {room: side letter} (mouth_water.falls_sides()); `outside` the spaces a hand says draw nothing outside
    (entrance_fronts.outside_none()); `frames` the edge table's; `fixed` heights.json's (the bridges and the rivers they span:
    under_decks()). A side two edges share takes one word: the first way's. `sides`, `courses`: the edge
    table's side rows and ring_course.read()'s: a way in at a ring's own gate draws nothing beside it. Pure."""
    from bake.inputs import ring_course
    from bake.planes import entrance_fronts, mouth_land
    falls, outside = falls or {}, outside or set()
    judged = set(doc.get("seats") or {}) | set(doc.get("unlaid") or {})
    framed, towns, bridged = framed_rooms(frames), settlements(edges), under_decks(fixed, frames)
    room_rows = ring_course.frame_rooms(frames) if sides and courses else {}
    out = {}
    for key, edge, portal in ways_in(edges):
        if key in out:
            continue
        own_gate = bool(room_rows and portal.get("face") in ring_course.gate_faces(sides.get(edge.get("key")), room_rows, courses))
        if is_cave(portal) and not entrance_fronts.drawn_none(portal, outside, own_gate):
            word, why = mouth_word(key, edge, portal, doc, falls, framed, towns, bridged)
        else:
            word, why = entrance_fronts.drawn_word(key, edge, portal, doc, outside, own_gate)
        out[key] = {"drawn": word, "why": why} if why else {"drawn": word}
        if word in ROCKS and key not in judged and class_of(edge, portal.get("face")) != "underwater":
            reason = mouth_land.untried(edge, mouth_land.SEATED)
            if reason:
                out[key]["untried"] = reason
    for key in way_out_fronts(frames):
        out.setdefault(key, {"drawn": "none", "why": WAY_OUT_WHY})
    for up, bank in (doc.get("banks") or {}).items():
        key = "%s:%s" % (up.split(":")[0], bank.get("side", ""))
        out.setdefault(key, {"drawn": "pocket" if key in (doc.get("seats") or {}) and key not in (doc.get("unlaid") or {}) else "water_rock"})
    return dict(sorted(out.items()))


def way_out_fronts(frames):
    """The keys "room:side" of the spaces' fronts that lead into no room of theirs (the frame row's `front` with `in` false, bake_edges.gd
    mark_fronts()): a space with no way in, its front standing across its way out, or one with no way there at all. They draw nothing
    outside (the user, MAPEDIT.83: "Remove the instance 'entrance', its a one way out. This may be a general rule btw"; the door of the
    way out keeps its inside face, FIX.928): drawn_table() words them `none`, so every front the game draws has its word."""
    keys = []
    for row in (frames or {}).values():
        front = row.get("front") if isinstance(row, dict) else None
        if isinstance(front, dict) and front.get("room") and not front.get("in", True):
            keys.append("%s:%s" % (front["room"], str(front.get("dir", "")).lower()))
    return sorted(set(keys))


def untried_rows(table):
    """{"room:side": untried} of the rows of a drawn_table() that no seat was tried for: the bake report prints them."""
    return {k: v["untried"] for k, v in table.items() if "untried" in v}


def none_rows(table):
    """{"room:side": why} of the `none` rows of a drawn_table(): the bake report prints them."""
    return {k: v.get("why", "") for k, v in table.items() if v.get("drawn") == "none"}


def write_drawn(world, edges=None, falls=None, outside=None, say=print, sides=None, courses=None):
    from bake.inputs import ring_course
    from bake.planes import entrance_fronts, mouth_land
    from bake.water import mouth_water
    from bake.shared.world_io import as_folder
    import json
    world = as_folder(world)
    table = world.parsed("edges.json.gz") if world.exists("edges.json.gz") else {}
    edges = mouth_land.edges_of(world) if edges is None else edges
    doc = world.load(mouth_land.SEATS)
    doc[DRAWN_KEY] = drawn_table(edges, doc, mouth_water.falls_sides() if falls is None else falls,
                                 entrance_fronts.outside_none() if outside is None else outside, table.get("frames"),
                                 (world.load("heights.json") if world.exists("heights.json") else {}).get("fixed"),
                                 ((table.get("sides") or {}).get("rows") if sides is None else sides),
                                 ring_course.read() if courses is None else courses)
    world.dump(mouth_land.SEATS, doc, end="\n", indent="\t", ensure_ascii=False)
    counts = {}
    for row in doc[DRAWN_KEY].values():
        counts[row["drawn"]] = counts.get(row["drawn"], 0) + 1
    say("ways in drawn: %s" % json.dumps(counts, sort_keys=True))
    say("ways in drawn: none %d: %s" % (len(none_rows(doc[DRAWN_KEY])), json.dumps(none_rows(doc[DRAWN_KEY]), sort_keys=True)))
    say("ways in drawn: rock, no seat tried %d: %s" % (len(untried_rows(doc[DRAWN_KEY])), json.dumps(untried_rows(doc[DRAWN_KEY]), sort_keys=True)))
    say("ways in drawn: one-way edges with no way in (no row): %s" % one_ways(edges))
    return doc[DRAWN_KEY]


if __name__ == "__main__":
    import sys
    write_drawn(sys.argv[1] if len(sys.argv) > 1 else "data/world")
