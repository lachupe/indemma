"""Which closed sides of plate rooms are plates, and which are open (Fable E1+E2, 2026-11-12, in the side pass).

E2: KitFace.of() calls a side a building's only where a roofed room faces it (`built` in the edge bake's kit facts); E1: a side with no way
out under the open sky is closed only where something states it (MapPresentation.local_boundary()'s closure, else "none"). A street, a
bridge, a gate square or a tunnel the game draws open is therefore no plate (bake/side_pieces/side_compose.py: the kit's walls, nothing laid): a stated
closure there is the land's course, and one nothing states is unstated(): nothing laid, a header row of its own, no closed side of T0's
listing (side_frames.listing_of()).
"""

from bake.room_rules.side_records import frame_rect
from bake.shared import edge_way, meet

UNSTATED = "unstated"
STOREY, SKY = 4, 8


def face_letter(e, rid):
    return "a" if rid == e.get("a") else "b"


def no_exit(e):
    """Whether `e` is a closed side with no way out at all (not a void: an exit to a room the map lacks keeps its way's rules)."""
    return e.get("kind") == "closed" and not e.get("void")


def open_sky(e, rid):
    """Whether face `rid` of closed side `e` is under the open sky: no roofed room faces the side (the edge bake's kit facts of the face say
    `built` only where a roofed room faces it, this one or the one across; `roofed` alone, a roof or rock over a room the sky rule leaves
    open, is no building's), or the edge bake calls the room outdoors."""
    facts = e.get("kit_" + face_letter(e, rid)) or {}
    return bool(e.get("outdoors_" + face_letter(e, rid))) or not facts.get("built")


def plate_rooms(world, e):
    """Whether every face of edge `e` is a room of a PLATE_TERRAINS terrain the edge bake does not call outdoors (KitFace.annotate()'s `outdoors_a`/
    `outdoors_b`, S4 B4: a room MMapper calls INDOORS under the open sky, a deathtrap's fall, a room the overlay gives the sky)."""
    from bake.side_pieces import side_compose as sc
    fs = sc.faces_of(world, e)
    return bool(fs) and all(room.get("terrain", "") in sc.PLATE_TERRAINS and not e.get("outdoors_" + face_letter(e, rid)) for rid, room, _ in fs)


def plate_pair(world, e):
    """Whether edge `e` stands between plates (every face a room of a PLATE_TERRAINS terrain, heights fixed: the kit's walls, no course), FEAT.67
    S4 B4: not where a face's room is under the open sky though MMapper calls it INDOORS (plate_rooms()), which no kit walls and whose side is
    the land's course. E2: on a side with no way out, not where a face is under the open sky (open_sky()): its stated closure (a town's
    natural rock, a stone side's field wall, the words' wall) is the land's course, not a plate's nothing; a side nothing states is unstated()'s."""
    from bake.side_pieces import side_compose as sc
    if not plate_rooms(world, e):
        return False
    return not (no_exit(e) and any(open_sky(e, rid) for rid, _, _ in sc.faces_of(world, e)))


def unstated(world, e, named=()):
    """E1 (the user, 2026-11-12: "there should be nothing blocking roads, trails etc. unless explicitly stated so"): a side with no way out
    between rooms of plate terrain under the open sky (plate_rooms(), open_sky() on every face; a room the edge bake calls outdoors keeps the
    land's course, S4 B4) that nothing states: every face's closure "none" and no words `named` for it. Nothing closes it and nothing is laid:
    no kit wall (no roofed room faces it) and no course the terrain alone would give a street.
    FIX.530 (decided by Fable, 2026-11-15; the user, 2026-11-13: "north is fully open, though there is no exit at all"): only where the edge
    bake says WHY the side is open (a face's closure `open_by`, Settlements.town_open(): a waterfront's room, a bridge's deck, a hand's
    none). A built place closes its own sides; one the table leaves bare with no reason is never held open here: it gets its course."""
    from bake.side_pieces import side_compose as sc
    fs = sc.faces_of(world, e)
    return bool(fs) and plate_rooms(world, e) and no_exit(e) and not named and stated_open(e) \
        and all(open_sky(e, rid) and (e.get("closure_" + face_letter(e, rid)) or {}).get("kind") == "none" for rid, _, _ in fs)


def mark_rooms(rooms, marks):
    for rid, mark in dict(marks).items():
        if rid in rooms:
            rooms[rid].update(mark)


def stated_open(e):
    """FIX.530: whether a face of closed side `e` says why nothing closes it (the edge bake's closure `open_by`)."""
    return any((e.get(c) or {}).get("open_by") for c in ("closure_a", "closure_b"))


def sky_of(row):
    return row[SKY] if row and len(row) > SKY else ""


def stairwell_heads(rows, edges):
    out = []
    for e in edges:
        foot, head = rows.get(e.get("a")), rows.get(e.get("across"))
        if foot is None or head is None or e.get("dir_a") in ("up", "down") or not edge_way.is_way(e):
            continue
        if head[STOREY] - foot[STOREY] == 1 and sky_of(foot) == sky_of(head) == "roofed":
            out.append(frame_rect.lattice_rect(head))
    return out


def on_outline(rect, stretch):
    (x0, y0), (x1, y1) = sorted(map(tuple, stretch))
    west, south, east, north = rect
    if meet.on_one_line(x0, x1):
        return any(meet.on_one_line(x0, x) for x in (west, east)) and y0 >= south - meet.MEET_WITHIN and y1 <= north + meet.MEET_WITHIN
    return any(meet.on_one_line(y0, y) for y in (south, north)) and x0 >= west - meet.MEET_WITHIN and x1 <= east + meet.MEET_WITHIN


def left_to_tower(rows, rests, edges):
    heads = stairwell_heads(rows, edges)
    return [e for e in rests if e.get("b") or sky_of(rows.get(e.get("a"))) != "open" or not any(on_outline(rect, e["stretch"]) for rect in heads)]
