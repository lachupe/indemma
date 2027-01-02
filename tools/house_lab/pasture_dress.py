from __future__ import annotations

import math

from tools.house_lab.whole_openings import WALL, box

SHELF_TOP = 2.03
PIPE_GAP = 0.4
BRACKET = 0.14


def shelves(face: float, middle: float) -> list:
    rows = []
    end = 1.26
    for sign in (-1, 1):
        centre = middle + sign * (end + PIPE_GAP) / 2
        rows.append(box("east", f"herbs/board-{sign}", "spice_shelf", centre, SHELF_TOP - 0.04, face - 0.3,
                        (end - PIPE_GAP, 0.08, 0.6), "oak", "896342", role="interior"))
        for j, at in enumerate((PIPE_GAP + 0.12, end - 0.12)):
            along = middle + sign * at
            rows.append(box("east", f"herbs/support-{sign}-{j}", "shelf_support", along, SHELF_TOP - 0.08 - BRACKET / 2, face - 0.18,
                            (0.075, BRACKET, 0.36), "timber", "60432c", role="interior"))
    return rows


def joint(key: str, x: float, z: float, high: float, foot: float, colour: str, lean: float) -> dict:
    rings = []
    for level, radius, shift in ((0, 0.075, 0), (0.16, 0.16, 0), (0.46, 0.17, 0.02), (0.83, 0.052, lean), (1, 0.035, lean)):
        ring = []
        for i in range(7):
            angle = math.tau * i / 7
            ring.append((shift + radius * 0.76 * math.cos(angle), (level - 0.5) * (high - foot), radius * math.sin(angle)))
        rings.append(ring)
    points, faces = [], []
    for i, ring in enumerate(rings):
        first = len(points)
        points.extend([[round(v, 5) for v in point] for point in ring])
        if i:
            for j in range(len(ring)):
                start, end = first + j, first + (j + 1) % len(ring)
                faces.append([start - len(ring), start, end, end - len(ring)])
    faces.extend([list(range(7)), list(reversed(range(len(points) - 7, len(points))))])
    row = box("west", key, "haunch", z, (high + foot) / 2, -x, (0.34, high - foot, 0.34), "orc_skin", colour, role="interior")
    return dict(row, shape="hull", points=points, faces=faces, yaw=0.0)


def hanging(body, tall: float) -> list:
    z = body.middle[1]
    out = body.west - WALL - 2.2
    if out < 1.3 or tall < 3.3:
        raise ValueError("the hanging rail needs headroom and space beside the walk")
    rows = [box("west", "provisions/rail", "meat_rail", z, tall - 0.09, out, (body.size[1] - 2 * WALL, 0.18, 0.15), "timber", "58412d", role="interior")]
    for i, (offset, height, colour, lean) in enumerate(((-0.74, 0.7, "6a3529", -0.07), (-0.12, 0.62, "773b29", 0.06), (0.52, 0.76, "5e3024", 0.04))):
        along = z + offset
        top = tall - 0.32
        rows.append(box("west", f"provisions/peg-{i}", "iron_peg", along, tall - 0.23, out, (0.036, 0.24, 0.036), "wrought_iron", role="interior"))
        rows.append(joint(f"provisions/meat-{i}", -out - lean, along, top, top - height, colour, lean))
    return rows


def install(ground: dict, body, tall: float, stove: str, shelf: str, rail: str) -> None:
    if shelf:
        if shelf != "east" or stove != shelf:
            raise ValueError("the split herb shelf must stand above an east stove")
        ground[shelf].extend(shelves(body.east - WALL, body.middle[1]))
    if rail:
        if rail != "west" or rail == stove:
            raise ValueError("the provision rail must stand west and clear of the flue")
        ground[rail].extend(hanging(body, tall))
