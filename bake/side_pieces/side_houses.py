"""A settlement's own side on the open land (FEAT.271 step 1b, decided by Fable 2026-11-25, option (c); unparked by the user for open-world
settlements only, 2026-11-25: "In the outside world, I'd like not to use kit walls. For the houses we should use some models and proper socketing").

FIX.530 closed a town's side with no way out (MapPresentation.boundary() `town_side`) with a room-high town wall, "its houses' backs": KitFace.of()
gave it cause "building" and the bake laid room-high kit modules there (bake/side_pieces/side_kits.py). On the world's land such a side is never a kit wall now.
KitFace marks the face `town` (a town's side with no roofed room at it); here the bake decides its look, one rule for every such side (decide()):

  1. a wall: a sentence of either room about this side names a wall (city_ring.WALL_NAMED: 1365 Beside Massive Walls, "High walls rise up in the
     north", across 1122 Harlond East Gate): the land's wall course (WALL_COURSE) on the line, no kit. Never the ring's own modules: a ring piece
     stands only on a town's ring (tests/test_place_walls.py ring_inner; s1125t laid them on 1122 S, which no ring holds);
  2. the side's own words name its course (side_compose's `named`: a fence, a hedge, a wall course): that course, as on any side (returns None);
  3. ruins: the town room's words name ruins (13453 Ancient Settlement, "only the rundown ruins of the village remain"): the ruin course;
  4. houses: the town room's words name houses or a village (2744 Witfurrows, "formed by little houses of hobbits"; 110560 "a small elven
     village"): a row of house models along the side on the room's own floor, their fronts to the room, their backs on the side line (lay());
     never in a city (bake/side_pieces/town_houses.py, FEAT.116, ADR 0128: no small cottages in cities), whose side is open;
  5. else open (Fable E1): nothing stands on the side (OPEN, held by the bake so the room's old builders stand down).

The town's ring (bake/side_pieces/city_ring.py, ADR 0127) is untouched: it stands OUT units beyond the outline, so a row of houses on an outline side has the
ring behind its backs (city_ring.plan_ring() keeps a row's pieces and lays the ring under its own key, as behind a building), and an open side has the
ring alone where the town has one. Open places (a balcony, a terrace, a garden: the face's `low`) keep FIX.530's low parapet; a room of a frame
(an instance, a miniature: world["framed"]), a room drawn smaller than its cell and the rooms HELD (Hobbiton, the user's) keep what side_kits gives.

A house is an installed whole model (no door cut: nobody enters a row house; its painted door is shut) by the people the area and the words name
(PICKS): hobbit houses only in the Shire (ADR 0126: never by a word like "hobbit" elsewhere), Dunlending round houses in Dunland, elven or dwarven
by the words, Mannish otherwise; a dwarven place takes the Mannish stand-in (STAND_IN); an elven place takes the elven cottage and the two-storey
elven house (FIX.734, 2026-11-30: ADR 0126's "the spot stays empty until an elvish piece exists" is met; the request building:house-elven-village),
never a Mannish one. Every house
is one size (WIDTH along the side, its own proportions), a stable pick by the side's key (ADR 0133), never more than fit the side with GAP between.
"""
from __future__ import annotations

import json
import os
import re

from bake.inputs import side_words
from bake.room_rules import model_pool
from bake.shared import meet

ROW = "town_row"
OPEN = "town_open"
HOUSES = "houses"
WALL_COURSE = "drystone_wall"
RUIN_COURSE = "ruined_wall"
HELD_SPACES = ("space:north-farthing-lane",)
WIDTH = 7.2
GAP = 0.8
BACK = 0.25
SINK = 0.15
FENCE = "fence"
RUIN_SAID = re.compile(r"\b(?:ruin\w*|rundown|run-down|crumbl\w*|derelict)\b", re.I)
HOUSES_SAID = re.compile(r"\b(?:houses?|homes?|cottages?|dwellings?|smials?|hobbit[- ]holes?|villages?|hamlets?)\b", re.I)
ELVEN_SAID = re.compile(r"\b(?:elven|elvish|elves|elf)\b", re.I)
DWARVEN_SAID = re.compile(r"\b(?:dwarven|dwarvish|dwarves|dwarf)\b", re.I)
PEOPLE_OF_AREA = {"the Shire": "hobbit", "Dunland": "dunland"}
PICKS = {"hobbit": ("town/meshy-shire/Hobbit_Stone_Cottage", "town/meshy-shire/Hobbit_Thatched_House", "town/meshy-shire/Hobbit_Small_Hole_B",
                    "town/meshy-shire/Hobbit_Mossy_House"),
         "dunland": ("props/meshy-next/Dunland_Round_House",),
         "mannish": ("town/meshy-mannish/Tudor_Cottage", "props/meshy-urgent/Village_House_Timber_Mannish"),
         "elven": ("town/meshy-elven/Elven_Cottage", "town/meshy-elven/Elven_House")}
STAND_IN = {"dwarven": "mannish"}


def held_rooms(map_path, overlays_dir):
    """The map ids (str) of the rooms of HELD_SPACES (layout_hand.json `members`, overlay keys), whose sides stay as side_kits gives them."""
    path = os.path.join(overlays_dir, "layout_hand.json")
    try:
        with open(path, encoding="utf-8") as handle:
            spaces = json.load(handle).get("spaces") or {}
    except FileNotFoundError:
        return set()
    members = {k for s in HELD_SPACES for k in (spaces.get(s) or {}).get("members") or ()}
    if not members:
        return set()
    from bake.inputs import pandora_survey
    from bake.shared import keys as room_keys
    mm = pandora_survey.load_mmapper(map_path)
    return {str(i) for i, key in room_keys.overlay_keys(mm).items() if key in members}


def city_rooms(map_path):
    """The map ids (str) of the rooms of a city (bake/town_houses.cities(): FEAT.116, ADR 0128)."""
    from bake.side_pieces import town_houses
    from bake.inputs import room_reading
    return {str(i) for i in town_houses.cities(room_reading.load(map_path))}


def prepare(world, map_path, overlays_dir, table):
    """world["town_rows"]: the rooms held (held_rooms()), those drawn smaller than their cell (side_small.scales_of()) and a city's (city_rooms()):
    no row there."""
    from bake.side_pieces import side_small
    world["town_rows"] = {"held": held_rooms(map_path, overlays_dir), "small": set(side_small.scales_of(table)), "city": city_rooms(map_path)}


def faces(e):
    return [(k, e.get(k), e.get("kit_" + k)) for k in ("a", "b") if e.get(k)]


def town_side(world, e):
    """Whether closed edge `e` of the world's land is a settlement's own side: every face of it has KitFace's `town` and no `low` (an open place's
    parapet), both rooms are full rooms of the land, none of them held or drawn small, and one is a CITY room (the town's)."""
    if world.get("framed") or e.get("kind") not in ("closed", "void"):
        return False
    rooms, rows = world["rooms"], world.get("town_rows") or {}
    fs = faces(e)
    if not fs or any(rid not in rooms or not f or not f.get("town") or f.get("low") for _, rid, f in fs):
        return False
    if any(rid in (rows.get("held") or ()) or rid in (rows.get("small") or ()) for _, rid, _ in fs):
        return False
    return bool(town_faces(world, e))


def town_faces(world, e):
    """The faces ("a"/"b", room) of `e` whose room is the town's (CITY): the rooms a row of houses stands in."""
    return [(k, rid) for k, rid, f in faces(e) if (world["rooms"].get(rid) or {}).get("terrain") == "CITY"]


def text_of(room):
    return "%s. %s" % (room.get("name") or "", room.get("text") or "")


def what(world, e, named=()):
    """WALL_COURSE, None (the side's own words: `named`, side_compose's), RUIN_COURSE, HOUSES or OPEN for town side `e` (the module's order)."""
    from bake.side_pieces import city_ring as cr
    from bake.coarse_plan import plan_world as pw
    rooms = world["rooms"]
    for k, rid, _ in faces(e):
        side = e.get("dir_" + k) or (pw.OPPOSITE.get(e.get("dir_a")) if k == "b" else e.get("dir_a"))
        if cr.WALL_NAMED.search(side_words.side_sentences(cr.COMPOUND_SIDE.sub("corner", rooms[rid].get("text") or ""), side)):
            return WALL_COURSE
    if named:
        return None
    texts = [text_of(rooms[rid]) for _, rid in town_faces(world, e)]
    if any(RUIN_SAID.search(t) for t in texts):
        return RUIN_COURSE
    if any(HOUSES_SAID.search(t) for t in texts) and all(people_of(world, rid) for _, rid in town_faces(world, e)):
        return HOUSES
    return OPEN


def decide(world, e, named=()):
    """side_kits.decide() for every edge but a town side (town_side()), where it is ROW (a row of houses: record()), OPEN, a course side_compose
    lays (WALL_COURSE, RUIN_COURSE) or None (the side's own words: side_compose's named course)."""
    from bake.side_pieces import side_kits as sk
    if not town_side(world, e):
        return sk.decide(world, e)
    got = what(world, e, named)
    return ROW if got == HOUSES else got


def people_of(world, rid):
    """The people whose houses stand in town room `rid` (a key of PICKS): its area's (PEOPLE_OF_AREA), else its words' (elven, dwarven), else
    Mannish; a people with none of its own takes its stand-in (STAND_IN); "" for a city's room (FEAT.116)."""
    if rid in ((world.get("town_rows") or {}).get("city") or ()):
        return ""
    text = text_of(world["rooms"].get(rid) or {})
    area = ((world.get("town_edge") or ({}, {}))[0] or {}).get(rid, "")
    who = PEOPLE_OF_AREA.get(area) or ("elven" if ELVEN_SAID.search(text) else "dwarven" if DWARVEN_SAID.search(text) else "mannish")
    return STAND_IN.get(who, who)


def busy(world, e, k, rid):
    """The ends ("lo" at the stretch's start, "hi" at its end) of town face `k` of `e` (room `rid`) that meet a north or south side of the same room
    whose words give it houses too: a north or south row keeps its corners, an east or west one leaves them to it (lay(): a fence there)."""
    from bake.coarse_plan import plan_world as pw
    side = e.get("dir_" + k) or pw.OPPOSITE[e["dir_a"]]
    if side not in ("east", "west") or not HOUSES_SAID.search(text_of(world["rooms"][rid])):
        return []
    rows = (world.get("town_rows") or {}).get("sides") or {}
    p, q = pw.stretch_of(world["rooms"], e)
    out = []
    for other in ("north", "south"):
        if not rows.get((rid, other)):
            continue
        a, b = pw.corners_of(world["rooms"][rid], other)
        line = a[1]
        out += [end for end, pt in (("lo", p), ("hi", q)) if meet.on_one_line(pt[1], line) and meet.on_one_line(a[1], b[1])]
    return sorted(set(out))


def index(world, edges):
    """world["town_rows"]["sides"]: {(room, side): True} of the town sides of `edges` whose town room's words give them houses (busy())."""
    from bake.coarse_plan import plan_world as pw
    rows = world.setdefault("town_rows", {}).setdefault("sides", {})
    for e in edges:
        if e.get("dir_a") in pw.SIDES and town_side(world, e):
            for k, rid in town_faces(world, e):
                if HOUSES_SAID.search(text_of(world["rooms"][rid])) and not RUIN_SAID.search(text_of(world["rooms"][rid])):
                    rows[(rid, e.get("dir_" + k) or pw.OPPOSITE[e["dir_a"]])] = True


def record(world, e, named=()):
    """The kit record (side_kits.record()) of a ROW side, with its `row`: {"kind": HOUSES, "faces": [{"face", "room",
    "people", "files", "busy"}]}; side_kits.lay() hands it to lay(). The faces' facts are kept whole (the words read stay in the record)."""
    from bake.side_pieces import side_kits as sk
    rec = sk.record(world, e)
    tf = town_faces(world, e)
    rows = []
    for k, rid in tf:
        who = people_of(world, rid)
        picks = sorted(PICKS[who])
        start = picks.index(model_pool.pool_pick(picks, "%s|%s" % (e["key"], k)))
        rows.append({"face": k, "room": rid, "people": who, "files": [picks[(start + i) % len(picks)] for i in range(len(picks))],
                     "busy": busy(world, e, k, rid)})
    rec["row"] = {"kind": HOUSES, "faces": rows}
    return rec


def scale_of(file):
    """The uniform scale a house model is drawn at (WIDTH along x) and its (width, height, depth) there."""
    from bake.side_pieces import side_kits as sk
    lo, hi = sk.box(file)
    s = WIDTH / max(hi[0] - lo[0], 0.01)
    return s, (WIDTH, (hi[1] - lo[1]) * s, (hi[2] - lo[2]) * s)


def is_row_piece(p):
    """Whether piece `p` is a house of a row (PICKS): city_ring.plan_ring() keeps such a side's own pieces and stands the ring behind them."""
    return any(str(p.mesh) == "kit:" + f for files in PICKS.values() for f in files)


def lay(P, g, rec, ground, index=None, yielded=()):
    """The pieces of ROW record `rec` on side frame `g` (side_kits.lay() hands them here): each town face's row of houses (houses()), none in an
    exit's way (city_ring.clear()) and none on a stretch another key owns (`yielded` [(u0, u1)]: the row stands in what is left, as a kit wall's
    modules do); and a yard fence (FENCE, city_ring.lay_course()) along every other stretch of the line no house closes: a corner left to a
    perpendicular row (busy()), a place a way or an owner takes a house's room."""
    from bake.side_pieces import city_ring as cr
    from bake.side_pieces import gap_rule
    from bake.side_pieces import side_stretches as stretches
    row, taken = rec["row"], stretches.merged(yielded)
    ways = [w for w in (P.corridors_near(index, *P.box_of(g)) if index is not None else ()) if w["key"] != g.key]
    ps = cr.clear([p for face in row["faces"] for p in houses(P, g, face, ground, taken)], ways, ground)
    closed = stretches.merged(taken + [(p.u - WIDTH / 2.0, p.u + WIDTH / 2.0) for p in ps])
    fence = [p for a, b in stretches.minus([(0.0, g.L)], closed) if b - a >= gap_rule.GAP_MOST
             for p in cr.lay_course(P, {}, g, FENCE, front_of(g, row["faces"][0]), 0.0, ground, (g.xy(a, 0.0), g.xy(b, 0.0)))]
    for p in fence:
        p.u, p.v = g.uv(p.x, p.y)
    return ps + cr.clear(fence, ways, ground)


def slots(lo, hi):
    """The middles of the houses of a row along the stretch `lo` to `hi` of a side (WIDTH each, GAP between, GAP / 2 at the ends): as many as fit,
    centred in it. Pure."""
    n = int((hi - lo + 1e-6) // (WIDTH + GAP))
    if n < 1:
        return []
    first = (lo + hi) / 2.0 - (n - 1) * (WIDTH + GAP) / 2.0
    return [first + i * (WIDTH + GAP) for i in range(n)]


def front_of(g, face):
    """The way the houses of town face `face` look: into its room."""
    into = -1.0 if face["face"] == "a" else 1.0
    return g.nx * into, g.ny * into


def houses(P, g, face, ground, taken=()):
    """One town face's row on what the spans `taken` leave of the side: each house WIDTH along the side at its slot, its back BACK short of the line
    and its front (the model's +Z, its door) to the room, its foot under the lowest ground of its footprint and its origin (SINK; side_checks T1:
    no air under it); a busy end (busy()) leaves the corner to the perpendicular row."""
    import numpy as np

    from bake.side_pieces import city_ring as cr
    from bake.side_pieces import side_kits as sk
    from bake.side_pieces import side_stretches as stretches
    into = -1.0 if face["face"] == "a" else 1.0
    corner = max(scale_of(f)[1][2] for f in face["files"]) + GAP / 2.0
    ends = [(0.0, corner)] * ("lo" in face["busy"]) + [(g.L - corner, g.L)] * ("hi" in face["busy"])
    free = stretches.minus([(0.0, g.L)], stretches.merged(list(taken) + ends))
    ps = []
    for i, u in enumerate(u for lo, hi in free for u in slots(lo, hi)):
        file = face["files"][i % len(face["files"])]
        s, (w, h, d) = scale_of(file)
        sk.PROPS[file] = round(s, 4)
        X, Y = g.xy(u, into * (BACK + d / 2.0))
        p = cr.place(P, g, file, "kit_wall", X, Y, front_of(g, face), (w, h, d), 0.0)
        pts = [g.xy(u + a * w / 2.0, into * (BACK + b * d)) for a in (-1.0, -0.5, 0.0, 0.5, 1.0) for b in (0.0, 0.5, 1.0)] + [(p.x, p.y)]
        p.z = round(p.z + float(np.min(np.asarray(ground.at([q[0] for q in pts], [q[1] for q in pts]), float))) - SINK, 3)
        ps.append(p)
    return ps
