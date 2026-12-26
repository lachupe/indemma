from __future__ import annotations

import math
from pathlib import Path

import numpy as np

from tools.house_lab.harlond_h3 import _write_uv_glb
from tools.house_lab.havens_small import MeshBuilder

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "assets" / "house_parts" / "small_places_b2"

OAK = (0.38, 0.25, 0.14)
OAK_DARK = (0.24, 0.15, 0.08)
PINE = (0.60, 0.44, 0.25)
WEATHERED_WOOD = (0.42, 0.39, 0.34)
WEATHERED_DARK = (0.30, 0.28, 0.25)
STONE_GREY = (0.48, 0.49, 0.47)
STONE_DARK = (0.36, 0.38, 0.36)
MOSS = (0.28, 0.40, 0.22)
STRAW = (0.76, 0.66, 0.36)
HAY_GREEN = (0.44, 0.56, 0.28)
SACK = (0.66, 0.58, 0.44)
SACK_WORN = (0.50, 0.46, 0.38)
IRON = (0.22, 0.22, 0.24)
CERAMIC = (0.84, 0.82, 0.76)
COPPER = (0.72, 0.42, 0.22)
GLASS_AMBER = (0.88, 0.64, 0.20)
GLASS_GOLD = (0.94, 0.78, 0.34)
BOOK_RED = (0.58, 0.16, 0.14)
BOOK_BLUE = (0.18, 0.32, 0.56)
BOOK_GREEN = (0.18, 0.44, 0.24)
BOOK_GOLD = (0.82, 0.66, 0.20)
BOOK_PLUM = (0.48, 0.20, 0.42)
WINE_DARK = (0.18, 0.28, 0.14)
CREAM = (0.90, 0.87, 0.78)
BLACK = (0.12, 0.12, 0.14)
CHOCO = (0.28, 0.16, 0.08)
WOOL = (0.64, 0.58, 0.48)
DAISY_Y = (0.92, 0.78, 0.18)

SEAT = 0.008


def _box(m: MeshBuilder, cx: float, y0: float, cz: float, sx: float, sy: float, sz: float, col: tuple[float, float, float]) -> None:
    c = np.array(col, dtype=float)
    m.add_box(cx - sx / 2.0, y0, cz - sz / 2.0, cx + sx / 2.0, y0 + sy, cz + sz / 2.0, c)


def _cyl(m: MeshBuilder, cx: float, y0: float, cz: float, r: float, h: float, segs: int, col: tuple[float, float, float]) -> None:
    c = np.array(col, dtype=float)
    y1 = y0 + h
    bot = [np.array((cx + r * math.cos(math.tau * i / segs), y0, cz + r * math.sin(math.tau * i / segs))) for i in range(segs)]
    top = [np.array((cx + r * math.cos(math.tau * i / segs), y1, cz + r * math.sin(math.tau * i / segs))) for i in range(segs)]
    cb = np.array((cx, y0, cz))
    ct = np.array((cx, y1, cz))
    for i in range(segs):
        j = (i + 1) % segs
        m.add_tri(bot[i], top[i], top[j], c)
        m.add_tri(bot[i], top[j], bot[j], c)
        m.add_tri(ct, top[j], top[i], c)
        m.add_tri(cb, bot[i], bot[j], c)


def build_study_bookcase_wine() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.24, 2.80, 2.05, 0.06, OAK_DARK)
    for sx in (-1.36, 0.46, 1.36):
        _box(m, sx, 0.0, 0.02, 0.07, 2.05, 0.44, OAK_DARK)
    for y in (0.04, 0.56, 1.04, 1.52, 1.98):
        _box(m, 0.0, y, 0.02, 2.68, 0.05, 0.40, OAK)
    colours = (BOOK_RED, BOOK_BLUE, BOOK_GREEN, BOOK_GOLD, BOOK_PLUM)
    for y in (0.61, 1.09, 1.57):
        for i, x in enumerate((-1.14, -0.86, -0.58, -0.30, -0.02, 0.24)):
            _box(m, x, y - SEAT, 0.02, 0.22, 0.34 + SEAT, 0.26, colours[(i + int(y * 3)) % len(colours)])
    for y in (0.61, 1.09, 1.57):
        for x in (0.68, 0.92, 1.16):
            _cyl(m, x, y - SEAT, 0.02, 0.06, 0.28 + SEAT, 8, WINE_DARK)
    return m


def build_study_yarn_cubbies() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.24, 2.40, 1.72, 0.06, OAK_DARK)
    for sx in (-1.16, -0.38, 0.38, 1.16):
        _box(m, sx, 0.0, 0.02, 0.07, 1.72, 0.42, OAK_DARK)
    for y in (0.04, 0.58, 1.12, 1.66):
        _box(m, 0.0, y, 0.02, 2.28, 0.05, 0.40, PINE)
    yarns = (BOOK_RED, BOOK_GOLD, BOOK_BLUE, BOOK_GREEN, BOOK_PLUM, CREAM)
    for r_i, y in enumerate((0.63, 1.17)):
        for c_i, x in enumerate((-0.78, 0.0, 0.78)):
            _box(m, x - 0.12, y - SEAT, 0.02, 0.24, 0.22 + SEAT, 0.26, yarns[(r_i * 3 + c_i) % len(yarns)])
            _cyl(m, x + 0.16, y - SEAT, 0.04, 0.10, 0.20 + SEAT, 8, yarns[(r_i * 3 + c_i + 2) % len(yarns)])
    return m


def build_study_couch_chess() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.38, 2.00, 0.96, 0.09, OAK_DARK)
    _box(m, 0.0, 0.0, 0.02, 1.92, 0.40, 0.66, OAK)
    _box(m, 0.0, 0.392, 0.03, 1.64, 0.148, 0.60, BOOK_PLUM)
    _box(m, 0.0, 0.495, -0.26, 1.60, 0.445, 0.12, BOOK_PLUM)
    _box(m, -0.28, 0.534, 0.08, 0.66, 0.04, 0.46, BOOK_GOLD)
    for sx in (-0.86, 0.86):
        _box(m, sx, 0.396, 0.01, 0.14, 0.284, 0.58, OAK_DARK)
    _box(m, 0.0, 0.0, 0.88, 0.86, 0.46, 0.66, OAK)
    _box(m, 0.0, 0.452, 0.88, 0.92, 0.05, 0.72, PINE)
    _box(m, 0.0, 0.496, 0.88, 0.52, 0.03, 0.52, CREAM)
    for dx, dz, c in ((-0.14, 0.76, BLACK), (0.04, 0.76, BLACK), (-0.06, 0.98, CREAM), (0.14, 0.98, CREAM)):
        _cyl(m, dx, 0.520, dz, 0.035, 0.10, 6, c)
    return m


def build_cozy_cookie_counter() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.36, 2.20, 1.48, 0.06, OAK_DARK)
    _box(m, 0.0, 0.0, 0.02, 2.16, 0.78, 0.66, OAK)
    _box(m, 0.0, 0.772, 0.02, 2.26, 0.068, 0.72, PINE)
    _cyl(m, -0.38, 0.832, 0.04, 0.24, 0.04, 10, CERAMIC)
    for dx, dz in ((-0.46, 0.0), (-0.30, 0.0), (-0.38, 0.12)):
        _cyl(m, dx, 0.866, dz, 0.06, 0.035, 8, CHOCO)
    _cyl(m, 0.48, 0.832, -0.02, 0.14, 0.22, 10, COPPER)
    for x, c in ((-0.68, BOOK_RED), (-0.22, BOOK_BLUE), (0.24, BOOK_GOLD), (0.70, BOOK_GREEN)):
        _cyl(m, x, 1.18, -0.28, 0.055, 0.11, 8, c)
    return m


def build_cozy_hobbit_table() -> MeshBuilder:
    m = MeshBuilder()
    _cyl(m, 0.0, 0.0, 0.0, 0.16, 0.56, 10, OAK_DARK)
    _cyl(m, 0.0, 0.55, 0.0, 0.72, 0.06, 12, PINE)
    for sx in (-0.98, 0.98):
        _box(m, sx, 0.0, 0.0, 0.36, 0.36, 0.36, OAK)
        _box(m, sx + (0.14 if sx > 0 else -0.14), 0.352, 0.0, 0.07, 0.42, 0.34, OAK_DARK)
    _box(m, 0.0, 0.0, -1.04, 0.46, 0.48, 0.44, OAK)
    _box(m, 0.0, 0.472, -1.21, 0.44, 0.62, 0.08, OAK_DARK)
    return m


def build_amber_skylight() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.02, 0.0, 1.80, 0.14, 1.80, OAK_DARK)
    _box(m, 0.0, 0.01, 0.0, 1.52, 0.06, 1.52, GLASS_AMBER)
    for sx in (-0.36, 0.36):
        for sz in (-0.36, 0.36):
            _box(m, sx, 0.005, sz, 0.56, 0.04, 0.56, GLASS_GOLD)
    _box(m, 0.0, 0.0, 0.0, 1.58, 0.05, 0.07, OAK)
    _box(m, 0.0, 0.004, 0.0, 0.07, 0.054, 1.58, OAK)
    return m


def build_candlelit_quilt_bed() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.92, 2.00, 1.10, 0.09, OAK_DARK)
    _box(m, 0.0, 0.0, 0.02, 1.94, 0.42, 1.72, OAK)
    _box(m, 0.0, 0.412, 0.04, 1.80, 0.20, 1.62, BOOK_RED)
    for sx, c in ((-0.44, BOOK_GOLD), (0.44, BOOK_BLUE)):
        _box(m, sx, 0.606, 0.20, 0.72, 0.03, 0.96, c)
    _box(m, 0.0, 0.606, -0.54, 1.46, 0.12, 0.36, CREAM)
    _box(m, -1.36, 0.0, -0.44, 0.52, 0.56, 0.50, OAK_DARK)
    _cyl(m, -1.36, 0.552, -0.44, 0.10, 0.16, 8, CERAMIC)
    for dx, dz in ((-0.05, -0.04), (0.05, -0.04), (0.0, 0.05)):
        _cyl(m, -1.36 + dx, 0.706, -0.44 + dz, 0.05, 0.06, 6, DAISY_Y)
    _box(m, 1.36, 0.0, -0.44, 0.52, 0.56, 0.50, OAK_DARK)
    _cyl(m, 1.36, 0.552, -0.44, 0.04, 0.18, 8, CREAM)
    return m


def build_untidy_sink_table() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.38, 2.50, 0.82, 0.08, OAK_DARK)
    _box(m, -0.64, 0.0, 0.02, 1.12, 0.80, 0.66, OAK)
    _box(m, -0.64, 0.792, 0.02, 1.18, 0.06, 0.70, STONE_GREY)
    for dx in (-0.88, -0.62, -0.38):
        _cyl(m, dx, 0.846, 0.02, 0.11, 0.14, 8, CERAMIC)
    _box(m, 0.68, 0.0, 0.04, 1.06, 0.74, 0.68, OAK)
    _box(m, 0.68, 0.732, 0.04, 1.14, 0.06, 0.74, PINE)
    for dx, c in ((0.38, COPPER), (0.68, CERAMIC), (0.96, COPPER)):
        _cyl(m, dx, 0.786, 0.02, 0.10, 0.18, 8, c)
    _cyl(m, -0.10, 0.0, 0.64, 0.24, 0.42, 10, SACK)
    return m


def build_simple_plank_bed() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -1.17, 1.88, 0.96, 0.08, OAK_DARK)
    _box(m, 0.0, 0.0, -0.27, 1.84, 0.36, 1.66, PINE)
    _box(m, 0.0, 0.352, -0.25, 1.72, 0.18, 1.56, STRAW)
    _box(m, 0.0, 0.526, -0.11, 1.66, 0.07, 1.18, WOOL)
    _box(m, -1.24, 0.0, -0.75, 0.42, 0.50, 0.42, OAK)
    _box(m, 0.0, 0.0, 0.97, 1.10, 0.48, 0.48, OAK_DARK)
    return m


def build_shed_straw_hoe() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.46, 2.60, 1.30, 0.08, WEATHERED_DARK)
    _box(m, -0.68, 0.0, 0.02, 1.12, 0.66, 0.82, HAY_GREEN)
    _box(m, 0.58, 0.0, 0.04, 1.24, 0.88, 0.88, STRAW)
    _box(m, 0.58, 0.872, 0.04, 0.96, 0.32, 0.66, STRAW)
    _box(m, 0.58, 1.186, 0.04, 1.16, 0.05, 0.06, OAK)
    _box(m, 1.12, 1.12, 0.04, 0.06, 0.24, 0.22, IRON)
    return m


def build_old_mill_stones_chute() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.66, 2.40, 1.90, 0.10, WEATHERED_DARK)
    _cyl(m, 0.0, 0.0, 0.06, 0.86, 0.42, 14, STONE_DARK)
    _cyl(m, 0.0, 0.412, 0.06, 0.74, 0.34, 14, STONE_GREY)
    _box(m, -0.18, 0.742, 0.08, 0.28, 0.05, 0.28, MOSS)
    _box(m, 0.0, 0.744, -0.34, 0.48, 0.84, 0.46, WEATHERED_WOOD)
    _box(m, 0.0, 1.576, -0.36, 0.76, 0.28, 0.64, WEATHERED_WOOD)
    for sx in (-1.14, 1.14):
        _cyl(m, sx, 0.0, 0.22, 0.22, 0.48, 10, SACK_WORN)
    return m


def build_old_mill_waterwheel() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -1.62, 3.20, 3.20, 0.12, STONE_DARK)
    for sx in (-1.28, 1.28):
        _box(m, sx, 0.0, 0.02, 0.24, 1.88, 0.64, WEATHERED_DARK)
    _box(m, 0.0, 1.60, 0.02, 2.76, 0.24, 0.24, WEATHERED_WOOD)
    cy, cz, r_in, r_out = 1.72, 0.02, 1.22, 1.48
    segs = 16
    for sx in (-0.82, 0.82):
        c = np.array(WEATHERED_WOOD, dtype=float)
        x0, x1 = sx - 0.08, sx + 0.08
        for i in range(segs):
            a0 = math.tau * i / segs
            a1 = math.tau * ((i + 1) % segs) / segs
            p0i = (cy + r_in * math.sin(a0), cz + r_in * math.cos(a0))
            p1i = (cy + r_in * math.sin(a1), cz + r_in * math.cos(a1))
            p0o = (cy + r_out * math.sin(a0), cz + r_out * math.cos(a0))
            p1o = (cy + r_out * math.sin(a1), cz + r_out * math.cos(a1))
            v = [
                np.array((x0, p0i[0], p0i[1])), np.array((x0, p0o[0], p0o[1])),
                np.array((x0, p1o[0], p1o[1])), np.array((x0, p1i[0], p1i[1])),
                np.array((x1, p0i[0], p0i[1])), np.array((x1, p0o[0], p0o[1])),
                np.array((x1, p1o[0], p1o[1])), np.array((x1, p1i[0], p1i[1])),
            ]
            # outer, inner, left, right faces of ring segment (outward winding under MeshBuilder's -x,-z mirror)
            for a, b, d, e in ((1, 5, 6, 2), (0, 3, 7, 4), (0, 1, 2, 3), (4, 7, 6, 5)):
                m.add_tri(v[a], v[b], v[d], c)
                m.add_tri(v[a], v[d], v[e], c)
        _box(m, sx, cy - 1.24, cz, 0.12, 2.48, 0.16, WEATHERED_WOOD)
        _box(m, sx, cy - 0.08, cz, 0.10, 0.16, 2.48, WEATHERED_WOOD)
    for k in range(8):
        ang = math.tau * k / 8.0
        py = cy + 1.44 * math.sin(ang)
        pz = cz + 1.44 * math.cos(ang)
        _box(m, 0.0, py - 0.09, pz, 1.88, 0.18, 0.24, WEATHERED_DARK)
    return m


def build_sandyman_mill_workings() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.58, 2.70, 2.15, 0.10, OAK_DARK)
    _cyl(m, -0.42, 0.0, 0.04, 0.74, 0.38, 14, STONE_DARK)
    _cyl(m, -0.42, 0.372, 0.04, 0.64, 0.32, 14, STONE_GREY)
    _box(m, -0.42, 0.684, -0.22, 0.52, 0.88, 0.50, OAK)
    _box(m, -0.42, 1.556, -0.24, 0.82, 0.30, 0.68, PINE)
    _cyl(m, 0.64, 0.0, -0.18, 0.14, 1.96, 10, OAK_DARK)
    _cyl(m, 0.64, 1.16, -0.18, 0.54, 0.16, 12, OAK)
    _cyl(m, 0.88, 0.0, 0.26, 0.20, 0.48, 10, SACK)
    _cyl(m, 1.32, 0.0, 0.22, 0.20, 0.52, 10, SACK)
    return m


PIECES = {
    "study-bookcase-wine": build_study_bookcase_wine,
    "study-yarn-cubbies": build_study_yarn_cubbies,
    "study-couch-chess": build_study_couch_chess,
    "cozy-cookie-counter": build_cozy_cookie_counter,
    "cozy-hobbit-table": build_cozy_hobbit_table,
    "amber-skylight": build_amber_skylight,
    "candlelit-quilt-bed": build_candlelit_quilt_bed,
    "untidy-sink-table": build_untidy_sink_table,
    "simple-plank-bed": build_simple_plank_bed,
    "shed-straw-hoe": build_shed_straw_hoe,
    "old-mill-stones-chute": build_old_mill_stones_chute,
    "old-mill-waterwheel": build_old_mill_waterwheel,
    "sandyman-mill-workings": build_sandyman_mill_workings,
}


def build_all() -> dict[str, Path]:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    made = {}
    for name, fn in PIECES.items():
        path = OUT_DIR / f"{name}.glb"
        _write_uv_glb(path, fn(), {"generator": "tools/house_lab/small_places_b2_props.py", "part": name})
        made[name] = path
    return made


if __name__ == "__main__":
    for name, path in build_all().items():
        print(f"{name}: {path.stat().st_size} bytes")
