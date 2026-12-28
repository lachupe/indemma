"""The inner face of a roofed or underground room's side whose line another key holds (side pieces, after owners_before() and the commit).

A room with no way on a side may lose the whole line to the way of the room beside it that does not lead to it: that room's doorway, its leaf
and its jambs would be the only thing on this side, so the room would show a door it has no exit through. Its own wall is laid flat instead, the module its own candidate turns to the room
(a wall, or the lining behind another face's wall; side_kits.lining_name()), a window module as its kit's plain wall because the other room
stands behind it (windowless()), over the stretches such a way holds, on its own side of the line: each module set back to what the holder's stones
beside it reach into the room. The leaf, the frame and the stone stay the holder's and are seen from its way's rooms. The side stays held
`stretch`: the line is still the holder's.

Left as they are: a way that leads into the room, a way of a twin drawn on the same spot (side_small.same_place()), a room the cave shell draws
(world["shell_rooms"]) or the frame draws as a shell, and a room that stands over the room across the line by a face step or more, which looks down into it.
A way a storey over the room (overhead()) is above its walls, not in them: the side below it is foot_course's (FIX.1778)."""
import copy
import math

from bake.coarse_plan import plan_world as pw
from bake.room_rules import wall_kits
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_small as sm
from bake.side_pieces import side_stretches as stretches
from bake.side_plan import side_stand as sstand

WALLS = (sk.KIT, sk.PLAIN, sk.LINING)
BESIDE = (sk.KIT, sk.PLAIN, sk.LINING, "kit_seam", "kit_door", "kit_mouth")


def lay(c, first, rows, whole):
    """Writes each such side's lining into the pass's state `c`, from the wall its own candidate stones (`first`) would have stood."""
    over = c.world.get("over") or sm.model_rooms(c.world, c.edges)
    for key in sorted(whole):
        e = c.by_key.get(key)
        if e is None or c.held.get(key) != stretches.HELD or not walled_room(c.world, e, first[key]["rec"], over):
            continue
        holders = [o for o in sorted({row[2] for row in rows[key]}) if shuts_out(c, e, o)]
        if not holders:
            continue
        g = first[key]["g"]
        theirs = stretches.on_side(g, c.world["rooms"], e, stretches.spans_of([r for r in rows[key] if r[2] in holders]))
        others = [m for o in holders for m in c.pieces.get(o) or () if m.role in BESIDE and m.mesh.startswith("kit:")]
        laid = [lining(g, p, others) for p in first[key]["stones"]
                if p.role in WALLS and faces_in(g, p) and any(lo <= p.u <= hi for lo, hi in theirs)]
        if not laid:
            continue
        c.pieces[key], c.geos[key] = laid, g
        c.counts["inner_linings"] += 1
        c.by_role[sk.LINING] += len(laid)
        c.by_kind[sk.KIT] += len(laid)
        under = set(first[key]["over_ways"]["over"].get(key) or ()) | {o for o in holders if o in c.ways}
        if under:
            c.over_ways["over"][key] = sorted(under)


def walled_room(world, e, rec, over):
    """Whether side `e` is the lone closed face of a roofed or underground room drawn whole, which its own kit wall would have stood on."""
    room = e.get("a")
    if e.get("b") or e.get("kind") != "closed" or rec.get("blocker") != sk.KIT:
        return False
    if not ((e.get("kit_a") or {}).get("roofed") or room in (world.get("underground") or ())):
        return False
    if room in (world.get("shell_rooms") or ()) or over.get(room) in (sm.SHELL, sm.SHELL_STOREY):
        return False
    here, there = (world["rooms"].get(r) or {} for r in (room, e.get("beside")))
    return here.get("floor") is None or there.get("floor") is None or here["floor"] - there["floor"] < sstand.FACE_STEP


def shuts_out(c, e, key):
    """Whether key `key` holds `e`'s line with a way, with a leaf or without, that does not lead to `e`'s room."""
    way = c.by_key.get(key)
    if not way or way.get("kind") not in sk.WAY_KINDS or e["a"] in sm.rooms_of(way) or way.get("far") == e["a"]:
        return False
    return not sm.same_place(c.world, e, way) and not overhead(c.world, e, way)


def overhead(world, e, way):
    """Whether every room of exit `way` stands a storey over side `e`'s room (plan_world.storey_apart()): the way is above that room's walls."""
    every = dict(world.get("plates") or {}, **world["rooms"])
    mine = every.get(e["a"])
    return all(pw.storey_apart(mine, every.get(r)) and every[r]["floor"] > mine["floor"] for r in sm.rooms_of(way))


def inward(g):
    """(origin, along, in) of side frame `g`: its start, the unit vector along it and the unit vector into its first face's room."""
    x, y = g.xy(0.0, 0.0)
    (tx, ty), (nx, ny) = g.xy(1.0, 0.0), g.xy(0.0, -1.0)
    return (x, y), (tx - x, ty - y), (nx - x, ny - y)


def faces_in(g, p):
    _, _, n = inward(g)
    return math.sin(p.yaw) * n[0] - math.cos(p.yaw) * n[1] < 0.0


def file_of(p):
    return p.mesh[4:].split(":")[0]


def across(p):
    """(lo, hi) of piece `p` across its side as drawn, in its own frame."""
    flat = sk.LINING_DEPTH / sk.depth_of(file_of(p)) if p.mesh.endswith(":" + sk.LINED) else 1.0
    return [z * flat * p.deep for z in sk.across_box(file_of(p))]


def windowless(file):
    """Module `file`, or where it is a kit's window module that kit's plain wall."""
    windows = wall_kits.windows()
    if file not in {wall_kits.kit_file(own) for own in windows}:
        return file
    for name in sorted(wall_kits.kits()):
        files, variants = wall_kits.row(name).get("files") or {}, wall_kits.row(name).get("variants") or {}
        hung = [*files.values(), *(own for those in variants.values() for own in those)]
        solid = files.get("wall", "")
        if solid and solid not in windows and any(own in windows and wall_kits.kit_file(own) == file for own in hung):
            return wall_kits.kit_file(solid)
    return file


def lining(g, wall, others):
    """Wall module `wall` laid flat on the first face of side frame `g`, its back where the stones `others` beside it end inside that room."""
    p = copy.copy(wall)
    file = windowless(file_of(wall))
    p.mesh, p.role, p.deep = sk.lining_name(file), sk.LINING, 1.0
    if wall.mesh.endswith(":m"):
        left, right = sk.stone_short(file)
        p.u = wall.u + (right - left) * 2.0 * wall.ar / sk.bounds(file)[0] * sk.along_of(g, wall.yaw)
    origin, t, n = inward(g)
    s = p.u
    back = 0.0
    for m in others:
        dx, dy = m.x - origin[0], m.y - origin[1]
        if abs(dx * t[0] + dy * t[1] - s) >= m.ar + p.ar or m.z >= p.z + p.h or m.z + m.h <= p.z:
            continue
        turn = math.sin(m.yaw) * n[0] - math.cos(m.yaw) * n[1]
        back = max(back, max(dx * n[0] + dy * n[1] + z * turn for z in across(m)))
    p.v = -back - across(p)[1]
    p.x, p.y = g.xy(p.u, p.v)
    return p
