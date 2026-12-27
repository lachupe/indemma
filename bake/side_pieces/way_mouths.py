"""The mouth of a way that passes under a room a storey or a floor up (FIX.2030): the way's room meets that room's wall across the line, and the
far room lies below it in its cell. Exits decide passage, so the higher room's wall starts at its own floor across the mouth and keeps its foot
beside it. The way of a hidden exit cuts nothing: the wall stays plain. A wall whose foot clears a walker's HEADROOM over the way is no wall in
its mouth, nor is a course that ends within a SILL over the way's floor.
The bake's header lists the sides so opened (`under_ways`), and no longer under `over_ways`, the walls left whole across a way (side_kits.lay())."""
import copy
from collections import defaultdict

from bake.coarse_plan import plan_world as pw
from bake.room_rules.side_records.frame_rect import lattice_rect as rect_of
from bake.shared import edge_way, meet
from bake.shared.grid import LEVEL_HEIGHT
from bake.side_pieces import foot_course

FLUSH = 0.05
HEADROOM = 2.2
SILL = 0.3


def cut(pieces, world, base, frame_rooms, edges_of):
    """Cuts the mouths out of `pieces` {key: [Piece]} of this storey's walls; every room of the frame may be the way's own or its far one.
    Returns {key: the keys of the ways under it} of the sides it cut."""
    from bake.side_pieces import side_pieces as sp
    from bake.side_pieces import side_frames as sf
    faces = defaultdict(list)
    for over, room in sf.storey_rooms(base, frame_rooms, sorted(world["rooms"])).items():
        for side in pw.SIDES:
            face = pw.stretch_of({over: room}, {"key": "", "a": over, "dir_a": side})
            faces[side, round(foot_course._place(face, side))].append((over, face))
    done = defaultdict(set)
    for near, side, e, far in _exits(frame_rooms, edges_of):
        rooms = sf.storey_rooms(base, frame_rooms, [near, far])
        line = pw.stretch_of(rooms, e) if near in rooms and far in rooms else None
        if line is None:
            continue
        opposite, place = pw.OPPOSITE[side], foot_course._place(line, side)
        low_end = max(_height(frame_rooms[near]), _height(frame_rooms[far]))
        for over, face in [f for n in (-1, 0, 1) for f in faces.get((opposite, round(place) + n), ())]:
            if over in (near, far) or _height(frame_rooms[over]) <= low_end + FLUSH:
                continue
            if not meet.on_one_line(foot_course._place(face, opposite), place) or not pw.rects_share(rect_of(frame_rooms[far]), rect_of(frame_rooms[over])):
                continue
            own = "%s:%s" % (over, opposite)
            for key in sorted(k for k in pieces if own in k.split("|") and pieces[k]):
                g = foot_course._frame(key, face, opposite)
                low, high = foot_course._span(g, line)
                middle, half = (low + high) / 2.0, sp.window_width(world.get("way_sides") or {}, e, near) / 2.0
                start, end = max(middle - half, 0.0), min(middle + half, g.L)
                floor = float(frame_rooms[over][5])
                way_floor = _height(frame_rooms[near]) - int(frame_rooms[over][4]) * LEVEL_HEIGHT
                parts = [q for p in pieces[key] for q in _opened(g, p, start, end, floor, way_floor)]
                if parts != pieces[key]:
                    pieces[key] = parts
                    done[key].add(e["key"])
    return {key: sorted(ways) for key, ways in done.items()}


def still_across(listed, cut_sides):
    """`listed` {side: way keys its whole wall stands across} (`over_ways`) without the ways `cut_sides` (cut()'s result) opened it for."""
    left = {side: [w for w in ways if w not in cut_sides.get(side, ())] for side, ways in listed.items()}
    return {side: ways for side, ways in left.items() if ways}


def _exits(frame_rooms, edges_of):
    """(room, side, edge, far) of every exit in sight from a room of the frame to another of its rooms."""
    for near in sorted(frame_rooms):
        for e in edges_of.get(near, ()):
            face = "a" if e.get("a") == near else "b"
            far = e.get("b" if face == "a" else "a")
            side = e.get("dir_" + face)
            hidden = (e.get("discovery") or {}).get("secret") or (e.get("door") or {}).get("secret")
            if side in pw.SIDES and far in frame_rooms and not hidden and edge_way.is_way(e, face):
                yield near, side, e, far


def _height(row):
    return int(row[4]) * LEVEL_HEIGHT + float(row[5])


def _opened(g, p, start, end, floor, way_floor):
    """`p` as it is, or, where it stands in the mouth (across [start, end] of the side, below `floor`, reaching over the way's floor and starting
    under its HEADROOM), its parts: beside the mouth as it was, in it from `floor` up."""
    u = g.uv(p.x, p.y)[0]
    low, high = u - p.ar, u + p.ar
    if p.z >= min(floor - FLUSH, way_floor + HEADROOM) or p.z + p.h <= way_floor + SILL or min(high, end) - max(low, start) <= FLUSH:
        return [p]
    parts = []
    for a, b, foot in ((low, start, p.z), (max(low, start), min(high, end), floor), (end, high, p.z)):
        tall = p.z + p.h - foot
        if b - a <= FLUSH or tall <= FLUSH:
            continue
        q = copy.copy(p)
        q.ar = q.wr = (b - a) / 2.0
        q.x, q.y = g.xy((a + b) / 2.0, g.uv(p.x, p.y)[1])
        q.u, q.z, q.h = (a + b) / 2.0, foot, tall
        if foot == floor:
            q.lift = max(q.lift, 0.01)
        parts.append(q)
    return parts
