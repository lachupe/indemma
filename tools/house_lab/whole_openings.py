from __future__ import annotations

import math

SIDES = {"north": ("z", -1.0, 180.0), "south": ("z", 1.0, 0.0), "east": ("x", 1.0, 90.0), "west": ("x", -1.0, 270.0)}
WALL = 1.0
SKIN = 0.3
HOB = 1.44
FLUE_OUT = 0.08


def on_side(side: str, along: float, up: float, out: float) -> list[float]:
    axis, sign, _ = SIDES[side]
    return [round(v, 4) for v in ((along, up, sign * out) if axis == "z" else (sign * out, up, along))]


def box(side: str, key: str, part: str, along: float, up: float, out: float, size: tuple[float, float, float], material: str, colour: str = "", roll: float = 0.0, role: str = "detail") -> dict:
    row = {"key": f"{side}/{key}", "part": part, "shape": "box", "role": role, "layer": "walls", "origin": on_side(side, along, up, out), "size": [round(v, 4) for v in size],
           "yaw": SIDES[side][2], "pitch": 0.0, "material": material, "ground": True}
    if colour:
        row["colour"] = colour
    if roll:
        row["roll"] = round(roll, 2)
    return row


def round_lights(rows: list[dict], side: str, face: float, width: float, height: float) -> list[dict]:
    glass = [row for row in rows if row["part"] == "blind_glass"]
    bays = {row["key"].rsplit("/", 1)[0] for row in glass}
    rows = [row for row in rows if row["key"].rsplit("/", 1)[0] not in bays or row["key"].rsplit("/", 1)[1] not in ("anchor", "hood", "sill-ledge")]
    for pane in glass:
        at = pane["origin"][0 if SIDES[side][0] == "z" else 2]
        up = pane["origin"][1]
        key = pane["key"].split("/", 1)[1].rsplit("/", 1)[0]
        half = width / 2
        radius = half * 0.79
        depth = WALL + 0.14
        out = face - WALL + depth / 2
        count = 16
        corners = []
        for i in range(count):
            angle = i * math.tau / count
            x, y = math.cos(angle), math.sin(angle)
            reach = 1 / max(abs(x), abs(y))
            corners.append(((x * radius, y * radius), (x * reach * half, y * reach * height / 2)))
        for i, (a, b) in enumerate(corners):
            c, d = corners[(i + 1) % count]
            block = box(side, f"{key}/round-{i}", "round_casing", at, up, out, (width, height, depth), "timber", "735132")
            points = [[round(x, 4), round(y, 4), z] for z in (-depth / 2, depth / 2) for x, y in (a, b, d, c)]
            faces = [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]
            rows.append(dict(block, shape="hull", points=points, faces=faces))
        for name, wide, high in (("upright", 0.045, 2 * radius), ("cross", 2 * radius, 0.045)):
            rows.append(box(side, f"{key}/{name}", "glazing_bar", at, up, face - 0.01, (wide, high, 0.21), "timber", "65402a"))
    return rows


def workshop(side: str, face: float, middle: float, tall: float, half: float, span: float, *, outside: bool) -> list[dict]:
    back = face - WALL / 2
    right = middle + half
    centre = right + span / 2
    head = tall - 0.3
    stove_depth = WALL - 0.26
    stove = face - stove_depth / 2
    rows = [
        box(side, "bay/stack", "wall", middle, HOB / 2, stove, (2 * half, HOB, stove_depth + 0.16), "stone", "82786a"),
        box(side, "bay/flue", "wall", middle, (HOB + tall) / 2, face - (SKIN - FLUE_OUT) / 2, (2 * half, tall - HOB, SKIN + FLUE_OUT), "stone", "82786a"),
        box(side, "bay/through", "firebox", middle, 0.88, stove, (half * 1.65, 1.03, stove_depth + 0.32), "wrought_iron", "302521"),
        box(side, "bay/hob", "stove_plate", middle, HOB, stove, (2 * half, 0.1, stove_depth + 0.5), "wrought_iron"),
        box(side, "bay/beam", "wall_half", centre, tall - 0.15, back, (span, 0.3, WALL), "timber"),
        box(side, "bay/recess", "bay_recess", centre, head / 2, face - (0.86 if outside else 0.20), (span, head, 0.04), "home_paint", "261914"),
        box(side, "bay/outlook", "bay_light", centre, head / 2, face - 0.26, (span, head, 0.045), "glass", role="interior"),
    ]
    for sign, view in ((1, "yard"), (-1, "room")):
        out = stove + sign * (stove_depth / 2 + 0.18)
        rows.append(box(side, f"bay/{view}/door", "stoke_hatch", middle, 0.96, out, (half * 1.35, 0.58, 0.065), "rust_iron", "41291f"))
        for i in range(3):
            rows.append(box(side, f"bay/{view}/vent-{i}", "stove_vent", middle, 0.8 + i * 0.14, out + sign * 0.04, (half, 0.05, 0.025), "wrought_iron", "17110d"))
    rows.extend(draped_hide(side, right, span, head, back))
    return rows


def draped_hide(side: str, start: float, width: float, head: float, back: float) -> list[dict]:
    hand = -1 if side in ("east", "north") else 1
    pin = start + width * 0.78
    rows = [box(side, "bay/pin", "hide_pin", pin, head - 0.06, back, (0.1, 0.1, 0.38), "wrought_iron")]
    count = 8
    for i in range(count):
        points = []
        for edge in (i, i + 1):
            t = edge / count
            at = width * (t - 0.5)
            fold = 0.048 if edge % 2 else -0.048
            line = [(0.12 * at, head - 0.04 - 0.34 * abs(t - 0.5)),
                    (0.42 * at - width * 0.015, head * 0.58),
                    (0.54 * at - width * 0.08, head * (0.05 + 0.02 * (edge * 5 % 7)))]
            points.extend([round(hand * x, 4), round(y, 4), fold + dz] for dz in (-0.021, 0.021) for x, y in line)
        faces = [[0, 1, 7, 6], [1, 2, 8, 7], [3, 4, 10, 9], [4, 5, 11, 10], [0, 6, 9, 3], [2, 8, 11, 5], [0, 1, 4, 3], [1, 2, 5, 4], [6, 7, 10, 9], [7, 8, 11, 10]]
        row = box(side, f"bay/fold-{i}", "hide_fold", pin, 0.0, back, (width, head, 0.14), "orc_skin", ("845532", "785237", "916644")[i % 3])
        rows.append(dict(row, shape="hull", points=points, faces=faces))
    return rows
