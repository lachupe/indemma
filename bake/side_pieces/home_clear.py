"""The house behind a portal and the loose rocks that close a side beside it. A filler rock of a closed side that would stand in the house's wall or
under its eave is moved across the side to the nearest place clear of the roof; the side keeps every stone, and the house its stored plan
(data/house_kit/outer/homes.json, tools/house_lab/outer_homes.py, which refuses a site with rock in it: home_site.problem())."""
import json
import os

from bake.coarse_plan import plan_world as pw
from bake.planes import mouth_land
from bake.shared import outer_crowns
from bake.side_pieces import side_small as sm

EAVE, VERGE = 0.45, 0.6
SPARE = 0.1
STEP = 0.05
MOST = 2.0
CLOSED = ("closed", "void")


def body_of(look):
    """(width across the door's wall, depth behind it) of a stored look."""
    return (look["length"], look["depth"]) if look["front"] == "long" else (look["depth"], look["length"])


def fronts_of(folder):
    """{(room, side)} of the bake folder's buildings (mouth_seats.json) whose door stands on the middle of the outside room's side: not one
    that stands inside the room, nor one set along its side."""
    path = os.path.join(folder, mouth_land.SEATS)
    if not os.path.exists(path):
        return set()
    with open(path, encoding="utf-8") as handle:
        rows = json.load(handle).get("buildings") or {}
    return {tuple(key.rsplit(":", 1)) for key, row in rows.items() if not row.get("inside") and not row.get("along")}


def boxes(world, edges):
    """The roofs of the stored houses that stand at the middle of an outside room's side (`home_fronts` of `world`: fronts_of()), as (x, y of the door, into the house x, y, from, to
    along the wall, from, to into the house), in world units."""
    plans = {plan["way"]: plan for plan in outer_crowns.kit_plans().values() if plan.get("family") == "home" and plan.get("way") and plan.get("look")}
    fronts, out = world.get("home_fronts") or (), []
    for e in edges:
        plan = plans.get(e.get("edge") or e["key"])
        if plan is None:
            continue
        inside = set(plan["rooms"])
        for room, side in ((e.get("a"), e.get("dir_a")), (e.get("b"), e.get("dir_b"))):
            if (room, side) not in fronts or room in inside or room not in world["rooms"]:
                continue
            ends = sm.mouth_ends(world, {"a": room, "dir_a": side})
            if ends is None:
                continue
            look, into = plan["look"], pw.SIDES[side]
            wide, deep = body_of(look)
            front, edge = (EAVE, VERGE) if look["front"] == "long" else (VERGE, EAVE)
            x, y = ((ends[0][i] + ends[1][i]) / 2.0 for i in (0, 1))
            out.append((x, y, float(into[0]), float(into[1]), -look["shift"] - wide / 2.0 - edge, -look["shift"] + wide / 2.0 + edge, -front, deep + front))
    return out


def near(found, by_key, geos):
    """{key: the boxes of `found` within reach of the closed side's line} for the closed sides among `geos`."""
    out = {}
    for key, g in geos.items():
        if (by_key.get(key) or {}).get("kind") not in CLOSED:
            continue
        for box in found:
            reach = max(abs(box[4]), abs(box[5])) + abs(box[7]) + MOST
            u, v = g.uv(box[0], box[1])
            if -reach < u < g.L + reach and abs(v) < reach:
                out.setdefault(key, []).append(box)
    return out


def stands_in(x, y, r, box):
    east, north, ix, iy, low, high, start, end = box
    dx, dy = x - east, y - north
    along, into = dx * iy - dy * ix, dx * ix + dy * iy
    return low - r < along < high + r and start - r < into < end + r


def clear(sp, g, pieces, found, ground, ways):
    """`pieces` of side `g`, each filler rock that stands in a house of `found` moved across the side to the nearest place that is clear of it, of
    the ways and of water and carries it. One that finds none stays."""
    for p in pieces:
        if p.role != "filler" or p.mesh not in sp.ROCK_MESHES or not any(stands_in(p.x, p.y, p.wr, box) for box in found):
            continue
        was = p.v, p.x, p.y, p.z, p.r, p.h
        for n in range(1, int(MOST / STEP) + 1):
            if any(moved(sp, g, p, was, was[0] + way * n * STEP, found, ground, ways) for way in (1, -1)):
                break
    return pieces


def moved(sp, g, p, was, v, found, ground, ways):
    x, y = g.xy(p.u, v)
    if any(stands_in(x, y, p.wr + SPARE, box) for box in found):
        return False
    p.v, p.x, p.y = v, x, y
    if not sp.out_of_band(g, p) and not sp.clear_ways([p], ways, ground)[1] and sp.stand(ground, [p], side=g)[0] and sp.sw.out_of_water([p], ground)[0]:
        return True
    p.v, p.x, p.y, p.z, p.r, p.h = was
    return False
