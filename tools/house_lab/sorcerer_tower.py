from __future__ import annotations

import math
from itertools import pairwise

from tools.house_lab import plan
from tools.house_lab.bree_dome import roof_bounds
from tools.house_lab.parts import q
from tools.house_lab.rough import Site, unit

BASE = "117694"
BALCONY = "117695"


def fixture() -> plan.Fixture:
    return plan.Fixture(
        "sorcerers-stone-tower", "Bree's western tower, stone foot, timber upper hall and shielded balcony", (),
        (plan.room("hall", 0, 0, 16, 16), plan.room("gallery", 0, 0, 16, 16, 1, decorative=True)),
        (),
        (plan.Opening("hall", "east", q(8), "door", q(4), "way:garden"),
         plan.Opening("gallery", "east", q(5), "window", q(4), "window:garden-left"),
         plan.Opening("gallery", "east", q(11), "window", q(4), "window:garden-right"),
         plan.Opening("gallery", "north", q(8), "window", q(4), "window:north")),
        (q(16), q(16)), "z", look=plan.Look(covering="shingle"), roof_ends="hip",
        face=plan.Face(pattern="kopfband", infill="plaster", paint="lime_warm", windows="multipane"),
        stone_to=q("1.524"),
    )


def block(site: Site, name: str, part: str, centre: tuple, size: tuple, material: str, yaw: float = 0.0) -> None:
    site.count[name] = site.count.get(name, -1) + 1
    site.rows.append({
        "key": f"{name}/{site.count[name]}", "part": part, "shape": "box", "role": "exterior", "layer": "wall",
        "origin": [round(x, 4) for x in centre], "size": [round(x, 4) for x in size], "yaw": yaw, "pitch": 0.0,
        "material": material,
    })


def stone_foot(crown: dict) -> None:
    for side, frame in crown["frames"][BASE].items():
        if side == "south":
            continue
        for at, row in enumerate(crown["miniature_ground"]):
            if row["part"] != "base_course" or not row["key"].startswith(side + "/") or not row["key"].endswith("/stone"):
                continue
            if "/reveal-" in row["key"]:
                continue
            row["size"][2] = round(row["size"][2] + 0.18, 4)
            frame["rows"].append(at)


def garden_arch(crown: dict) -> None:
    frame = crown["frames"][BASE]["east"]
    wall, middle, width, height = frame["way"]
    face = wall + frame["out"]
    radius, spring = width / 2 + 0.26, height - 0.04
    site = Site("garden-arch", [])
    for side in (-1, 1):
        block(site, "garden/jamb", "pier", (face + 0.22, spring / 2, -middle + side * (radius + 0.17)),
              (0.50, spring, 0.34), "cut_stone")
    for bay in range(13):
        key = bay == 6
        outer = radius + (0.46 if key else 0.31)
        angles = ((bay + 0.015) * math.pi / 13, (bay + 0.985) * math.pi / 13)
        section = [(spring + r * math.sin(t), -middle + r * math.cos(t))
                   for r, t in ((radius, angles[0]), (radius, angles[1]), (outer, angles[1]), (outer, angles[0]))]
        site.prism("garden/arch", "arch", *([(x, y, z) for y, z in section] for x in (face - 0.03, face + (0.56 if key else 0.47))),
                   "cut_stone")
    ground = crown["miniature_ground"]
    frame["rows"].extend(range(len(ground), len(ground) + len(site.rows)))
    ground.extend(dict(row, ground=True) for row in site.rows)


def gallery(site: Site, west: float, floor: float, top: float) -> None:
    spacing = 0.432
    end = 15 * spacing
    width = 2 * end
    rail = west - 1.05
    block(site, "gallery/floor", "tower_band", (west, floor - 0.13, 0), (2.50, 0.30, width + 0.44), "oak")
    block(site, "gallery/lintel", "tower_band", (rail, top - 0.16, 0), (width, 0.32, 0.36), "timber", 270)
    for h in (0.16, 1.05):
        block(site, "gallery/rail", "tower_band", (rail, floor + h, 0), (width, 0.14, 0.18), "timber", 270)
    for i in range(-15, 16):
        z = i * spacing
        if (i + 15) % 6 == 0:
            block(site, "gallery/post", "tower_core", (rail, (floor + top) / 2, z), (0.26, top - floor, 0.26), "timber", 270)
            site.board("gallery/knee", (west + 0.05, floor - 1.31, z), (rail, floor - 0.18, z),
                       0.21, 0.25, (0, 0, 1), "timber")
            for sign in (-1, 1):
                if abs(i + sign) <= 15:
                    site.board("gallery/brace", (rail, top - 1.23, z), (rail, top - 0.20, z + sign * 1.07),
                               0.18, 0.16, (-1, 0, 0), "timber")
        else:
            block(site, "gallery/picket", "baluster", (rail, floor + 0.60, z), (0.09, 0.90, 0.09), "oak")
    for side in (-1, 1):
        z = side * end
        for y in (floor + 0.16, floor + 1.05, top - 0.16):
            block(site, "gallery/return", "rail", (west, y, z), (2.18, 0.16, 0.16), "oak")


def cap(site: Site, top: float, bounds: list) -> dict:
    west, north, east, south = bounds
    eave = [(west - 1.60, north - 0.70), (east + 0.70, north - 0.70), (east + 0.70, south), (west - 1.60, south)]
    lower = []
    for (x, z), (a, b) in pairwise([*eave, eave[0]]):
        for t in (0.035, 0.965):
            lower.append((x + t * (a - x), top, z + t * (b - z)))

    def ring(radius: float, height: float) -> list:
        return [(radius * math.sin(math.radians(45 * i - 22.5)), top + height,
                 -radius * math.cos(math.radians(45 * i - 22.5))) for i in range(8)]

    def course(low: list, high: list, part: str, material: str) -> None:
        site.prism(f"spire/{part}", part, low, high, material, layer="roof")

    def hips(low: list, high: list, width: float) -> None:
        for a, b in zip(low, high, strict=True):
            way = unit(tuple(q - p for p, q in zip(a, b, strict=True)))
            span = math.hypot(a[0], a[2])
            radial = (a[0] / span, 0.0, a[2] / span)
            lean = sum(r * w for r, w in zip(radial, way, strict=True))
            out = unit(tuple(r - lean * w for r, w in zip(radial, way, strict=True)))
            foot, head = (tuple(p - 0.05 * o for p, o in zip(at, out, strict=True)) for at in (a, b))
            site.board("spire/hip", foot, head, width, 0.13, out, "ridge", layer="roof")
            site.rows[-1]["part"] = "ridge"

    course([(x, y - 0.18, z) for x, y, z in lower], lower, "tower_band", "timber")
    shoulder = ring(4.3, 3.65)
    course(lower, shoulder, "roof_plane", "slate")
    hips(lower, shoulder, 0.32)
    course(shoulder, ring(3.55, 4.65), "roof_plane", "slate")
    course(ring(3.59, 4.60), ring(3.59, 4.84), "tower_band", "oak")
    course(ring(3.30, 4.81), ring(3.30, 7.00), "tower_core", "plaster")
    for i, (x, y, z) in enumerate(ring(3.30, 4.80)):
        block(site, "lantern/post", "tower_core", (x, y + 1.1, z), (0.25, 2.2, 0.25), "timber", 202.5 - i * 45)
        angle = math.radians(i * 45)
        for side in (-1, 1):
            u = 3.08 * math.sin(angle) + side * 0.39 * math.cos(angle)
            v = -3.08 * math.cos(angle) + side * 0.39 * math.sin(angle)
            block(site, "lantern/recess", "frame", (u, y + 1.1, v), (0.79, 1.78, 0.14), "oak", 180 - i * 45)
            block(site, "lantern/pane", "window_pane", (u + 0.09 * math.sin(angle), y + 1.1, v - 0.09 * math.cos(angle)),
                  (0.56, 1.50, 0.06), "glass", yaw=180 - i * 45)
    course(ring(3.67, 6.95), ring(3.79, 7.19), "tower_band", "oak")
    course(ring(4.05, 7.19), ring(3.00, 8.00), "tower_cap", "slate")
    course(ring(3.00, 8.00), ring(0.20, 14.0), "tower_cap", "slate")
    hips(ring(3.00, 8.00), ring(0.20, 14.0), 0.24)
    course(ring(0.24, 13.90), ring(0.05, 15.58), "finial", "wrought_iron")
    course(ring(0.09, 14.32), ring(0.45, 14.75), "finial", "wrought_iron")
    course(ring(0.45, 14.75), ring(0.09, 15.18), "finial", "wrought_iron")
    return {"spring": top, "shoulder": top + 4.65, "lantern": top + 7.19, "tip": top + 14.0}


def finish(crown: dict, rows: dict) -> None:
    base, upper = rows[BASE], rows[BALCONY]
    if base[:5] != upper[:5] or upper[5] <= base[5]:
        raise ValueError("The shielded balcony must stand above the tower on its footprint")
    stone_foot(crown)
    garden_arch(crown)
    pieces = crown["placements"]
    bounds = roof_bounds(pieces)
    top = max(p["origin"][1] + p["size"][1] / 2 for p in pieces if p["part"] == "top_rail")
    pieces[:] = [p for p in pieces if p["layer"] != "roof" and not p["key"].startswith("s1/west/")]
    site = Site("shielded-balcony", [])
    gallery(site, bounds[0], upper[5] - base[5], top)
    crown["spire"] = cap(site, top, bounds)
    for row in site.rows:
        row.pop("colour", None)
        if row["material"] == "plaster":
            row["colour"] = crown["finish"]["colour"]
    pieces.extend(site.rows)
    crown["upper_rooms"] = [BALCONY]
