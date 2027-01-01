from __future__ import annotations

import math

from tools.house_lab.whole_openings import SIDES, box

COURSE = 0.28
END = 0.25
FACE = 0.028
GRAIN = ("ac7749", "b67d50", "a46b43", "b17848")
BOARDS = ("93846f", "82786a", "968875", "857862", "887e70")


def courses(bottom: float, top: float):
    count = math.ceil((top - bottom) / COURSE)
    for i in range(count):
        yield i, bottom + i * COURSE, min(top, bottom + (i + 1) * COURSE)


def openings(rows: list, side: str) -> list:
    across = 0 if SIDES[side][0] == "z" else 2
    found = {}
    for row in rows:
        key, name = row["key"].rsplit("/", 1)
        if name in ("jamb-left", "jamb-right"):
            at, up = row["origin"][across], row["origin"][1]
            wide, high = row["size"][:2]
            found.setdefault(key, []).append((at - wide / 2, at + wide / 2, up - high / 2, up + high / 2))
    return [(min(a[0], b[0]), max(a[1], b[1]), a[2], a[3]) for a, b in found.values()]


def field(span: tuple, cut: list):
    low, high, foot, head = span
    if not cut:
        yield span
        return
    (left, right, sill, lintel), *rest = cut
    left, right = max(low, left), min(high, right)
    sill, lintel = max(foot, sill), min(head, lintel)
    if left >= right or sill >= lintel:
        yield from field(span, rest)
        return
    for part in ((low, left, foot, head), (right, high, foot, head), (left, right, foot, sill), (left, right, lintel, head)):
        if part[1] - part[0] > 0.001 and part[3] - part[2] > 0.001:
            yield from field(part, rest)


def squared(side: str, face: float, ends: tuple, bottom: float, top: float, cut: list) -> list:
    low, high = ends
    made = []
    for i, foot, head in courses(bottom, top):
        full = i % 2 == (side in ("east", "west"))
        spans = [(low - FACE, high + FACE, GRAIN[i % len(GRAIN)])] if full else [
            (low, low + END, "d49c66"), (low + END, high - END, GRAIN[i % len(GRAIN)]), (high - END, high, "d49c66")]
        for j, (left, right, colour) in enumerate(spans):
            for k, (a, b, y, h) in enumerate(field((left, right, foot, head), cut)):
                made.append(box(side, f"course-{i}/{j}-{k}", "hewn_beam", (a + b) / 2, (y + h) / 2, face + FACE / 2,
                                (b - a, max((h - y) * 0.9, h - y - 0.012), FACE), "timber", colour))
    return made


def patched(side: str, face: float, ends: tuple, bottom: float, top: float, cut: list) -> list:
    low, high = ends
    left, right = low + 0.17, low + 1.73
    made = []
    if side == "north":
        if any(a < right and b > left for a, b, *_ in cut):
            raise ValueError("the patch must fit between the corner and doorway")
        for i in range(2):
            made.append(box(side, f"patch-{i}", "repair_board", (left + right) / 2, bottom + 0.095 + 0.19 * i,
                            face + 0.018, (right - left, 0.18, 0.036), "plank", ("c49961", "b68c57")[i]))
        cut = [*cut, (left, right, bottom, bottom + 0.38)]
    count = round((high - low) / 0.235)
    step = (high - low) / count
    for i in range(count):
        x = low + i * step
        for j, (a, b, y, h) in enumerate(field((x, x + step, bottom, top), cut)):
            if b - a > 0.012:
                made.append(box(side, f"board-{i}/{j}", "upright_board", (a + b) / 2, (y + h) / 2,
                                face + 0.012, (b - a - 0.009, h - y, 0.024), "plank", BOARDS[(i * 3 + i // 4) % len(BOARDS)]))
    posts = [low + 0.085, high - 0.085]
    if side == "north":
        posts += [right + 0.085, high - 1.815]
    for i, x in enumerate(posts):
        made.append(box(side, f"upright-{i}", "stud", x, (bottom + top) / 2, face + 0.032, (0.17, top - bottom, 0.016), "timber", "604735"))
    return made


def shutters(side: str, face: float, pane: dict) -> list:
    x, y, _ = pane["origin"]
    wide, high, _ = pane["size"]
    half = (wide + 0.04) / 2
    made = []
    for sign in (-1, 1):
        pivot = x + sign * half
        centre = pivot + sign * half / 2
        made.append(box(side, f"shutter-{sign}", "shutter", centre, y, face + 0.142, (half, high, 0.06), "plank", "6e422a"))
        for j, at in enumerate((y - high * 0.31, y + high * 0.31)):
            made.append(box(side, f"strap-{sign}/{j}", "strap", centre, at, face + 0.178, (half * 0.97, 0.045, 0.012), "wrought_iron"))
            made.append(box(side, f"pin-{sign}/{j}", "hinge", pivot, at, face + 0.136, (0.035, 0.105, 0.093), "wrought_iron"))
    return made


def lining(row: dict, bottom: float, top: float) -> list:
    if row["role"] != "interior" or row["part"] not in ("wall", "wall_half", "plain_end"):
        return [row]
    x, y, z = row["origin"]
    w, h, d = row["size"]
    result = []
    for i, a, b in [(-1, 0, bottom), *courses(bottom, top)]:
        lo, hi = max(a, y - h / 2), min(b, y + h / 2)
        if hi - lo > 0.001:
            result.append(dict(row, key=f"{row['key']}/beam-{i}", origin=[x, round((lo + hi) / 2, 4), z], size=[w, round(hi - lo, 4), d], colour=GRAIN[i % len(GRAIN)]))
    return result


def walls(ground: dict, body, bottom: float, tall: float, braced: bool) -> None:
    for side, rows in ground.items():
        face, ends = body.line(side), body.reach(side)
        cut = openings(rows, side)
        for row in rows:
            if row["part"] == "sill_beam":
                row.update(material="oak", colour="85603e")
            elif row["part"] == "door" and row["role"] == "frame":
                row.update(colour="76472e" if braced else "594532")
        if braced:
            rows[:] = [piece for row in rows for piece in lining(row, bottom, tall)]
            pane = next((p for p in rows if p["part"] == "blind_glass"), None)
            if pane:
                if side != "south":
                    raise ValueError("the hinged pair needs a south outlook")
                rows[:] = [row for row in rows if row["part"] != "shutter"]
                rows.extend(shutters(side, face, pane))
            rows.extend(squared(side, face, ends, bottom, tall, cut))
        else:
            rows.extend(patched(side, face, ends, bottom, tall, cut))
