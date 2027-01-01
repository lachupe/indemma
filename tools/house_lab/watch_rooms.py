from __future__ import annotations

import functools
import json
from pathlib import Path

SPLAY = 0.32


@functools.cache
def profiles() -> dict:
    return json.loads((Path(__file__).resolve().parents[2] / "data/house_kit/watch_rooms.json").read_text(encoding="utf-8"))


def openings(windows: dict, side: str, span: tuple, doors: list) -> list[tuple]:
    if side not in windows.get("faces", ()):
        return []
    half = windows["width"] * 0.5 + SPLAY
    holes = []
    for centre in windows["centres"]:
        left, right = centre - half, centre + half
        if left <= span[0] + 0.32 or right >= span[1] - 0.32:
            continue
        if any(a < right + 0.32 and b > left - 0.32 for a, b in doors):
            continue
        if holes and left <= holes[-1][1] + 0.32:
            raise ValueError("watch windows need a pier between them")
        holes.append((left, right))
    return holes


def reveal(place, span, low, floor, high, windows, outer, depth, stuff):
    sill = floor + windows["sill"]
    head = sill + windows["height"]
    if not floor < sill < head < high:
        raise ValueError("watch window outside its storey")
    middle = outer - depth * 0.5
    inner = outer - depth
    left, right = span
    place("tower_wall", span, low, sill, middle, depth, stuff)
    place("tower_spandrel", span, head, high, middle, depth, stuff)
    for step in range(1, 4):
        reach = SPLAY * step / 3
        out = inner + (step - 0.5) * depth / 3
        for cheek in ((left, left + reach), (right - reach, right)):
            place("tower_splay", cheek, sill, head, out, depth / 3, stuff)
    stone = (stuff[0], "9ba0a2")
    place("tower_sill", (left - 0.16, right + 0.16), sill - 0.14, sill + 0.024, inner, 0.38, stone)
    place("tower_hood", (left - 0.22, right + 0.22), head - 0.038, head + 0.19, inner, 0.25, stuff)


def sentry(rows, shift, half_width, half_depth, floor):
    x, z = shift
    back = z - half_depth

    def pigment(at, y, width, height, colour, relief):
        rows.box("tower_fresco", (x + at, floor + y, back + relief), (width, height, 0.016), "paint", colour)

    rows.box("tower_plaster", (x, floor + 1.49, back), (8.92, 2.06, 0.068), "plaster", "a79677")
    for y in (0.58, 2.39):
        pigment(0, y, 8.82, 0.082, "683c34", 0.038)
    for side, dye in ((-1, "405665"), (1, "883e32")):
        for index in range(4):
            at = side * (0.63 + index * 1.01)
            pigment(at, 1.39, 0.43, 0.72, dye, 0.04)
            pigment(at, 1.93, 0.26, 0.26, "755239", 0.04)
            pigment(at, 2.04, 0.32, 0.13, "453f37", 0.052)
            pigment(at - side * 0.34, 1.49, 0.053, 1.48, "483b35", 0.042)
            for offset in (-0.12, 0.12):
                pigment(at + offset, 0.88, 0.095, 0.3, "413836", 0.04)
            if index != 2 or side > 0:
                pigment(at - side * 0.18, 1.42, 0.42, 0.5, "c49853", 0.055)
                pigment(at - side * 0.18, 1.42, 0.26, 0.38, dye, 0.068)
    for start, direction in ((-2.7, 1), (0.92, -1), (3.3, -1)):
        for i, width in enumerate((0.18, 0.38, 0.54, 0.47, 0.22, 0.13)):
            pigment(start + direction * i * 0.12, 2.23 - 0.24 * i, width, 0.24, "585858", 0.081)
    for side in (-1, 1):
        centre = x + side * (half_width - 0.74)
        for along in (-0.88, 0.88):
            rows.box("tower_trestle", (centre, floor + 0.25, back + 2.4 + along), (0.54, 0.5, 0.17), "oak", "46372c")
        for plank, length in ((-0.15, 2.18), (0.15, 2.52)):
            rows.box("tower_bench", (centre + plank, floor + 0.56, back + 2.4), (0.28, 0.12, length), "oak", "705038")


def furnish(rows, theme, shift, half_width, half_depth, floor):
    if theme == "sentry":
        sentry(rows, shift, half_width, half_depth, floor)
    elif theme in ("library", "bedchamber"):
        from tools.house_lab import black_chambers

        black_chambers.furnish(rows, theme, shift, half_width, half_depth, floor)
    else:
        raise ValueError(f"Unknown watch room furnishing {theme}")

def battlements(place, span, head, middle, depth, stuff):
    runs = round((span[1] - span[0]) / 2.1)
    if not runs:
        return
    stride = (span[1] - span[0]) / runs
    place("tower_breast", span, head, head + 0.86, middle, depth, stuff)
    for index in range(runs):
        centre = span[0] + (index + 0.5) * stride
        turn = 1 if index % 2 else -1
        for step in range(3):
            at = centre + turn * step * 0.1
            base = head + 0.86 + step * 0.28
            place("tower_tooth", (at - 0.48, at + 0.48), base, base + 0.28, middle + step * 0.052, depth, stuff)
