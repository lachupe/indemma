from __future__ import annotations

import itertools
import math

from tools.house_lab import broken_parts, rough
from tools.house_lab.rough_houses import SIDES, Body, ring_of
from tools.house_lab.ruins import BURNT

CHAR_DEEP = ("211d1a", "2a2420", "191614")
ASH = "4a4540"
SILL = 0.24
STUB_DEEP = 0.11
FRAME_POST = 0.13
FRAME_HIGH = 3.2
STUBS = {"north": ((-1.0, -0.42, 1.35), (0.2, 0.62, 0.55), (0.76, 1.0, 2.3)), "south": ((-1.0, -0.66, 0.9), (0.7, 1.0, 1.2)),
         "east": ((-1.0, -0.45, 2.1), (0.05, 0.32, 0.7)), "west": ((-0.3, 0.12, 0.8), (0.55, 1.0, 1.15))}
PILES = (("south", -0.5, -1.0), ("south", 0.55, 0.7), ("east", 0.55, -1.0), ("east", -0.1, 0.9), ("north", -0.05, -1.2),
         ("north", 0.45, 0.8), ("west", 0.3, -1.1), ("west", -0.2, 0.8))
POSTS = {(-1, -1): 1.5, (1, -1): 3.0, (1, 1): 1.9, (-1, 1): 1.1}
CELLAR = (2.3, 2.0, 1.9, 1.5)
SPILL = 0.9
INSET = 0.55
MOUND = (2.7, 1.7, 0.28)


def house(name: str, body: Body) -> list[dict]:
    """A wooden house burnt down: charred sill and posts, snapped stubs of board wall, the fallen walls in heaps of blackened wood,
    the frame of its door left standing and a hole into the cellar toward the north-west corner."""
    site = rough.Site(name, body.doorsteps())
    footing(site, body)
    for side in SIDES:
        stubs(site, body, side)
    posts(site, body)
    frames(site, body)
    cellar(site, body)
    piles(site, body)
    rafters(site, body)
    site.bank(ring_of(body), [(*spot, 1.0) for spot in body.doorsteps()], 0.4)
    for row in site.rows:
        if row["part"] in ("log", "bank") or row["key"].startswith("heap/"):
            row["detail"] = 1
        elif row["part"] == "tuft":
            row["detail"] = 0
    return site.rows


def spans_of(body: Body, side: str, t0: float, t1: float) -> list[tuple[float, float]]:
    out = [(t0, t1)]
    for hole in (h for h in body.holes[side] if h.door):
        lo, hi = hole.at - hole.wide / 2 - 0.3, hole.at + hole.wide / 2 + 0.3
        out = [(a, b) for s, e in out for a, b in ((s, min(e, lo)), (max(s, hi), e)) if b - a > 0.2]
    return out


def footing(site: rough.Site, body: Body) -> None:
    for side in SIDES:
        length = body.wall(side)[0]
        for a, b in spans_of(body, side, -length, length):
            for t0, t1 in itertools.pairwise(rough.stretch(a, b, 1.9)):
                top = SILL + site.rng.uniform(-0.04, 0.03)
                slab(site, body, "sill", "wall", side, (t0, t1), (-0.25, -0.25), (top, top + site.rng.uniform(-0.03, 0.03)), (0.05, -0.2), "timber", site.rng.choice(BURNT))
                site.stone("padstone", body.on(side, t0 + 0.2, -0.02, -0.06), (0.55, 0.3, 0.5), leans=False)


def slab(site, body, name, part, side, ts, lows, highs, outs, material, colour) -> None:
    ends = [[body.on(side, t, y, o) for y, o in ((low, outs[0]), (high, outs[0]), (high, outs[1]), (low, outs[1]))] for t, low, high in zip(ts, lows, highs, strict=True)]
    site.prism(name, part, *ends, material, colour, leans=False)


def stubs(site: rough.Site, body: Body, side: str) -> None:
    length, rng = body.wall(side)[0], site.rng
    for a, b, high in STUBS[side]:
        for s, e in spans_of(body, side, a * length, b * length):
            t = s
            while t < e - 0.08:
                end = e if e - t < 0.42 else t + rng.uniform(0.2, 0.3)
                mid = (t + end) / 2
                share = min(1.0, abs(mid - (s if abs(a) >= abs(b) else e)) / max(0.1, e - s))
                top = max(0.35, high * (1.0 - 0.55 * share) + rng.uniform(-0.28, 0.2))
                points = [top + rng.uniform(-0.05, 0.3), max(0.3, top - rng.uniform(0.1, 0.35)), top + rng.uniform(-0.15, 0.2)]
                deep = rng.uniform(-0.03, 0.0)
                for k, (p, q) in enumerate(((t, mid), (mid, end))):
                    slab(site, body, f"stub/{side}", "wall", side, (p, q), (SILL - 0.1,) * 2, (points[k], points[k + 1]), (deep, deep - STUB_DEEP), "plank", rng.choice(BURNT[:3]))
                t = end


def charred_post(site: rough.Site, name: str, x: float, z: float, high: float, thick: float) -> None:
    rng = site.rng
    ring = [(-thick, -thick), (thick, -thick), (thick, thick), (-thick, thick)]
    tops = [high + rng.uniform(-0.22, 0.05) for _ in ring]
    tops[rng.randrange(4)] = high + 0.28
    site.prism(name, "wall", [(x + u, -0.3, z + w) for u, w in ring], [(x + u * 0.9, y, z + w * 0.9) for (u, w), y in zip(ring, tops, strict=True)],
               "timber", rng.choice(BURNT[:3]), leans=False)


def corner(body: Body, sx: int, sz: int) -> tuple[float, float]:
    east, south = body.on("east", 0.0, 0.0)[0], body.on("south", 0.0, 0.0)[2]
    return sx * east, sz * south


def posts(site: rough.Site, body: Body) -> None:
    for (sx, sz), high in POSTS.items():
        x, z = corner(body, sx, sz)
        charred_post(site, "post", x - 0.06 * sx, z - 0.06 * sz, high, 0.14)
    for side in SIDES:
        length = body.wall(side)[0]
        x, _, z = body.on(side, 0.14 * length, 0.0, -0.08)
        if all(not h.door or abs(h.at - 0.14 * length) > h.wide / 2 + 0.6 for h in body.holes[side]):
            charred_post(site, "post", x, z, site.rng.uniform(0.6, 2.2), 0.11)


def frames(site: rough.Site, body: Body) -> None:
    for side in SIDES:
        for hole in (h for h in body.holes[side] if h.door):
            reach = hole.wide / 2 + FRAME_POST
            for s in (-1, 1):
                x, _, z = body.on(side, hole.at + s * reach, 0.0, -0.08)
                charred_post(site, "frame/post", x, z, FRAME_HIGH + 0.16, FRAME_POST)
            ends = (hole.at - reach - 0.3, hole.at + reach + 0.22)
            slab(site, body, "frame/lintel", "wall", side, ends, (FRAME_HIGH, FRAME_HIGH), (FRAME_HIGH + 0.24, FRAME_HIGH + 0.19), (0.07, -0.21), "timber", BURNT[1])


def cellar_at(body: Body) -> tuple[float, float]:
    west = body.on("west", 0.0, 0.0)[0]
    north = body.on("north", 0.0, 0.0)[2]
    return west + CELLAR[0], north + CELLAR[1]


def cellar(site: rough.Site, body: Body) -> None:
    (x, z), rng = cellar_at(body), site.rng
    wide, deep = CELLAR[2] / 2, CELLAR[3] / 2
    ring = [(x + wide * math.cos(w) * rng.uniform(0.85, 1.15), z + deep * math.sin(w) * rng.uniform(0.85, 1.15)) for w in (math.tau * i / 11 for i in range(11))]
    site.prism("cellar/dark", "bank", [(px, -0.1, pz) for px, pz in ring], [(px, 0.03, pz) for px, pz in ring], "earth", "0e0c0b", leans=False)
    for (ax, az), (bx, bz) in itertools.pairwise([*ring, ring[0]]):
        out = lambda px, pz, much: (x + (px - x) * much, z + (pz - z) * much)
        ends = []
        for px, pz in ((ax, az), (bx, bz)):
            inner, outer, crest = out(px, pz, 0.96), out(px, pz, 1.45), out(px, pz, 1.12)
            ends.append([(inner[0], -0.1, inner[1]), (crest[0], 0.15 + rng.uniform(-0.04, 0.05), crest[1]), (outer[0], -0.1, outer[1])])
        site.prism("cellar/rim", "bank", *ends, "earth", ASH, leans=False)
    site.pole("cellar/joist", (x - wide * 1.3, 0.16, z - 0.3), (x + wide * 0.35, -0.04, z - 0.1), 0.09, 0.08, BURNT[0], sides=5, leans=False)
    site.pole("cellar/joist", (x + wide * 1.3, 0.16, z + 0.32), (x - wide * 0.1, -0.05, z + 0.22), 0.09, 0.07, BURNT[1], sides=5, leans=False)


def clear_of(body: Body, x: float, z: float, reach: float) -> bool:
    cx, cz = cellar_at(body)
    if math.dist((x, z), (cx, cz)) < reach + max(CELLAR[2:]) * 0.6:
        return False
    for dx, dz in body.doorsteps():
        share = max(0.0, min(1.0, (x * dx + z * dz) / max(0.01, dx * dx + dz * dz)))
        if math.dist((x, z), (dx * share, dz * share)) < reach + 0.7 and share > 0.05:
            return False
    return True


def piles(site: rough.Site, body: Body) -> None:
    rng, ground = site.rng, broken_parts.Ground()

    def stick(x, z, yaw, long, wide, thick) -> None:
        east, south = corner(body, 1, 1)
        reach_x, reach_z = abs(math.cos(yaw)) * long / 2 + abs(math.sin(yaw)) * wide / 2, abs(math.sin(yaw)) * long / 2 + abs(math.cos(yaw)) * wide / 2
        x = max(-(east + SPILL - reach_x), min(east + SPILL - reach_x, x))
        z = max(-(south + SPILL - reach_z), min(south + SPILL - reach_z, z))
        if not clear_of(body, x, z, long * 0.4):
            return
        place = broken_parts.lying(ground, x, z, yaw, long, wide, thick)
        first, last = (broken_parts.splinters(rng, range(3), end, 0.14) for end in (-long / 2 + 0.08, long / 2 - 0.08))
        colour = rng.choice((*BURNT, *CHAR_DEEP))
        for k, (w0, w1) in enumerate(((-wide / 2, 0.0), (0.0, wide / 2))):
            a = [first[k], first[k + 1], first[k + 1], first[k]]
            b = [last[k], last[k + 1], last[k + 1], last[k]]
            corners = ((w0, 0.0), (w1, 0.0), (w1, thick), (w0, thick))
            ends = [[place(u, w, t) for u, (w, t) in zip(us, corners, strict=True)] for us in (a, b)]
            site.prism("heap/board", "board", *ends, "plank", colour, leans=False)

    for side, share, out in PILES:
        length = body.wall(side)[0]
        cx, _, cz = body.on(side, share * length, 0.0, out)
        a, b = body.on(side, 0.0, 0.0), body.on(side, 1.0, 0.0)
        run = math.atan2(b[2] - a[2], b[0] - a[0])
        east, south = corner(body, 1, 1)
        cx, cz = max(-(east - INSET), min(east - INSET, cx)), max(-(south - INSET), min(south - INSET, cz))
        if clear_of(body, cx, cz, 0.9):
            mound(site, ground, cx, cz, run)
        for _ in range(2):
            stick(cx + rng.uniform(-0.6, 0.6), cz + rng.uniform(-0.3, 0.3), run + rng.uniform(-0.5, 0.5), rng.uniform(1.6, 2.6), 0.18, 0.16)
        for _ in range(rng.randrange(8, 12)):
            stick(cx + rng.uniform(-1.1, 1.1), cz + rng.uniform(-0.6, 0.6), run + rng.uniform(-1.3, 1.3), rng.uniform(0.6, 1.8), rng.uniform(0.16, 0.3), rng.uniform(0.04, 0.08))
    for _ in range(26):
        stick(rng.uniform(-0.7, 0.7) * abs(corner(body, 1, 1)[0]), rng.uniform(-0.6, 0.7) * abs(corner(body, 1, 1)[1]), rng.uniform(0, math.pi), rng.uniform(0.4, 1.3), rng.uniform(0.12, 0.22), 0.04)


def mound(site: rough.Site, ground: broken_parts.Ground, x: float, z: float, run: float) -> None:
    ahead, side = (math.cos(run), math.sin(run)), (-math.sin(run), math.cos(run))
    ring = []
    for i in range(13):
        turn, reach = math.tau * i / 13, site.rng.uniform(0.6, 1.15)
        u, w = MOUND[0] / 2 * math.cos(turn) * reach, MOUND[1] / 2 * math.sin(turn) * reach
        ring.append((ahead[0] * u + side[0] * w, ahead[1] * u + side[1] * w))
    site.prism("heap/ash", "bank", [(x + u, -0.1, z + w) for u, w in ring], [(x + u * 0.3, MOUND[2] + site.rng.uniform(-0.07, 0.05), z + w * 0.3) for u, w in ring],
               "earth", site.rng.choice(CHAR_DEEP), leans=False)
    for _, spot in ground.spots(x, z, run, MOUND[0] * 0.45, MOUND[1] * 0.45):
        ground.held[spot] = MOUND[2] - 0.03


def rafters(site: rough.Site, body: Body) -> None:
    x, z = corner(body, 1, -1)
    post = (x - 0.06, 2.85, z + 0.06)
    site.pole("rafter", post, (x - 3.4, -0.05, z + 2.3), 0.12, 0.1, BURNT[0], sides=5, leans=False)
    site.pole("rafter", (post[0], 2.4, post[2]), (x - 1.0, -0.05, z + 3.8), 0.1, 0.085, BURNT[1], sides=5, leans=False)
    x, z = corner(body, 1, 1)
    site.pole("rafter", (x - 0.06, 1.75, z - 0.06), (x - 4.2, -0.05, z - 0.9), 0.11, 0.09, BURNT[3], sides=5, leans=False)
