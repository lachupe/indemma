from __future__ import annotations

import math
from pathlib import Path

import numpy as np

from tools.house_lab.harlond_h3 import _write_uv_glb
from tools.house_lab.havens_small import MeshBuilder

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "assets" / "house_parts" / "small_places"

OAK = (0.36, 0.23, 0.13)
OAK_DARK = (0.24, 0.15, 0.08)
PINE = (0.58, 0.42, 0.24)
LOG_BARK = (0.30, 0.21, 0.13)
LOG_CUT = (0.64, 0.48, 0.30)
GREEN_WALL = (0.20, 0.36, 0.22)
EMERALD = (0.12, 0.34, 0.20)
CREAM = (0.86, 0.82, 0.72)
LINEN = (0.90, 0.87, 0.80)
COPPER = (0.72, 0.40, 0.22)
BRASS = (0.78, 0.62, 0.24)
GILT = (0.82, 0.66, 0.22)
PARCHMENT = (0.85, 0.78, 0.62)
CERAMIC = (0.82, 0.80, 0.74)
BLUE_TROUT = (0.20, 0.42, 0.58)
BOOK_RED = (0.52, 0.16, 0.14)
BOOK_BLUE = (0.18, 0.28, 0.48)
BOOK_GREEN = (0.18, 0.36, 0.22)
GLASS_AMBER = (0.86, 0.66, 0.24)
GLASS_BLUE = (0.34, 0.58, 0.78)
GLASS_GREEN = (0.36, 0.62, 0.42)
IRON = (0.20, 0.20, 0.22)
FELT_GREEN = (0.18, 0.38, 0.22)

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


def build_brandy_feast_dressers() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.34, 2.80, 2.10, 0.08, OAK_DARK)
    _box(m, 0.0, 0.0, 0.01, 2.76, 0.82, 0.62, OAK)
    _box(m, 0.0, 0.82 - SEAT, 0.02, 2.88, 0.06 + SEAT, 0.68, PINE)
    for y in (1.28, 1.66, 2.02):
        _box(m, 0.0, y, -0.14, 2.70, 0.05, 0.34, OAK)
    for sx in (-1.35, 1.35):
        _box(m, sx, 0.88 - SEAT, -0.14, 0.08, 1.22 + SEAT, 0.32, OAK_DARK)
    for x in (-1.05, -0.65, -0.25, 0.15, 0.55, 0.95):
        _box(m, x, 1.33 - SEAT, -0.24, 0.26, 0.26 + SEAT, 0.04, CERAMIC)
    for x in (-1.0, -0.45, 0.10, 0.65, 1.08):
        _cyl(m, x, 1.71 - SEAT, -0.12, 0.12, 0.18 + SEAT, 10, COPPER)
    for x in (-0.85, -0.20, 0.45, 0.95):
        _cyl(m, x, 0.88 - SEAT, 0.08, 0.15, 0.16 + SEAT, 10, COPPER)
    return m


def build_brandy_prep_table() -> MeshBuilder:
    m = MeshBuilder()
    for sx in (-0.95, 0.95):
        for sz in (-0.38, 0.38):
            _box(m, sx, 0.0, sz, 0.10, 0.79, 0.10, OAK_DARK)
    _box(m, 0.0, 0.18, 0.0, 1.88, 0.05, 0.72, OAK)
    _box(m, 0.0, 0.78, 0.0, 2.15, 0.08, 0.96, PINE)
    _box(m, -0.58, 0.86 - SEAT, 0.04, 0.46, 0.04 + SEAT, 0.34, OAK)
    _cyl(m, 0.10, 0.86 - SEAT, -0.08, 0.18, 0.14 + SEAT, 10, CERAMIC)
    _cyl(m, 0.62, 0.86 - SEAT, 0.06, 0.16, 0.18 + SEAT, 10, COPPER)
    _box(m, 0.84, 0.93, 0.06, 0.26, 0.03, 0.04, IRON)
    return m


def build_brandy_history_plaque() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.24, 1.90, 2.10, 0.06, GREEN_WALL)
    _box(m, 0.0, 0.0, 0.01, 1.50, 0.76, 0.40, OAK)
    _box(m, 0.0, 0.76 - SEAT, 0.02, 1.58, 0.06 + SEAT, 0.44, OAK_DARK)
    _box(m, 0.0, 1.02, -0.19, 1.44, 0.94, 0.08, OAK_DARK)
    _box(m, 0.0, 1.09, -0.14, 1.28, 0.80, 0.05, BRASS)
    _box(m, 0.0, 1.15, -0.11, 1.12, 0.68, 0.04, PARCHMENT)
    for y in (1.28, 1.44, 1.60, 1.72):
        _box(m, 0.0, y, -0.085, 0.88, 0.03, 0.03, OAK_DARK)
    return m


def build_brandy_family_tree_wall() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.16, 3.20, 2.35, 0.06, OAK_DARK)
    _box(m, 0.0, 0.0, 0.0, 3.10, 0.68, 0.28, OAK)
    _box(m, 0.0, 0.92, -0.11, 1.06, 1.28, 0.08, GILT)
    _box(m, 0.0, 1.00, -0.06, 0.90, 1.12, 0.05, PARCHMENT)
    _box(m, 0.0, 1.10, -0.03, 0.08, 0.68, 0.03, OAK_DARK)
    for dx, dy, w in ((-0.22, 1.52, 0.34), (0.22, 1.52, 0.34), (-0.18, 1.74, 0.28), (0.18, 1.74, 0.28)):
        _box(m, dx, dy, -0.025, w, 0.06, 0.03, GREEN_WALL)
    for sx in (-1.05, 1.05):
        _box(m, sx, 1.04, -0.11, 0.72, 0.92, 0.08, GILT)
        _box(m, sx, 1.12, -0.06, 0.58, 0.76, 0.05, OAK)
        _cyl(m, sx, 1.48, -0.03, 0.12, 0.16, 10, CREAM)
        _box(m, sx, 1.20, -0.025, 0.32, 0.28, 0.04, EMERALD)
    return m


def build_brandy_fine_settee() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.37, 1.96, 1.05, 0.09, OAK_DARK)
    _box(m, 0.0, 0.0, 0.03, 1.90, 0.42, 0.66, OAK)
    _box(m, 0.0, 0.412, 0.04, 1.64, 0.148, 0.60, EMERALD)
    _box(m, 0.0, 0.515, -0.26, 1.62, 0.485, 0.12, EMERALD)
    for sx in (-0.86, 0.86):
        _box(m, sx, 0.416, 0.02, 0.14, 0.304, 0.60, OAK_DARK)
    _cyl(m, 1.36, 0.0, -0.06, 0.28, 0.55, 10, OAK_DARK)
    _cyl(m, 1.36, 0.54, -0.06, 0.34, 0.05, 10, PINE)
    _cyl(m, 1.36, 0.59 - SEAT, -0.06, 0.09, 0.14 + SEAT, 10, BRASS)
    return m


def build_stock_shop_counter() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.34, 2.20, 0.82, 0.08, OAK_DARK)
    _box(m, 0.0, 0.0, 0.02, 2.18, 0.80, 0.66, OAK)
    _box(m, 0.0, 0.80 - SEAT, 0.02, 2.30, 0.06 + SEAT, 0.74, PINE)
    _box(m, -0.62, 0.86 - SEAT, 0.04, 0.52, 0.06 + SEAT, 0.22, OAK_DARK)
    _box(m, -0.62, 0.92 - SEAT, 0.02, 0.48, 0.36 + SEAT, 0.06, PARCHMENT)
    _cyl(m, 0.20, 0.86 - SEAT, -0.04, 0.05, 0.29 + SEAT, 8, BRASS)
    _box(m, 0.20, 1.105, -0.04, 0.36, 0.03, 0.03, BRASS)
    for dx in (-0.16, 0.16):
        _cyl(m, 0.20 + dx, 0.97, -0.04, 0.012, 0.15, 6, BRASS)
        _cyl(m, 0.20 + dx, 0.95, -0.04, 0.09, 0.03, 8, BRASS)
    for dx, c in ((0.68, CERAMIC), (0.90, COPPER)):
        _cyl(m, dx, 0.86 - SEAT, 0.02, 0.09, 0.18 + SEAT, 10, c)
    return m


def build_stock_wares_shelves() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.24, 2.40, 1.80, 0.06, OAK_DARK)
    for sx in (-1.16, 1.16):
        _box(m, sx, 0.0, 0.02, 0.08, 1.80, 0.44, OAK_DARK)
    for y in (0.04, 0.56, 1.06, 1.54):
        _box(m, 0.0, y, 0.02, 2.28, 0.05, 0.42, PINE)
    for x, c in ((-0.78, BOOK_RED), (-0.42, BOOK_BLUE), (-0.06, EMERALD)):
        _box(m, x, 0.61 - SEAT, 0.02, 0.30, 0.18 + SEAT, 0.28, c)
    for x in (0.36, 0.68, 0.96):
        _cyl(m, x, 0.61 - SEAT, 0.02, 0.10, 0.22 + SEAT, 10, CERAMIC)
    for x in (-0.82, -0.34, 0.14, 0.62):
        _box(m, x, 1.11 - SEAT, 0.02, 0.34, 0.16 + SEAT, 0.22, PINE)
    for x in (-0.72, -0.24, 0.24, 0.72):
        _cyl(m, x, 1.59 - SEAT, 0.02, 0.11, 0.16 + SEAT, 10, COPPER)
    return m


def build_stock_shirriffs_desk() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.34, 1.70, 0.73, 0.06, OAK_DARK)
    for sx in (-0.76, 0.76):
        _box(m, sx, 0.0, 0.02, 0.18, 0.73, 0.66, OAK)
    _box(m, 0.0, 0.72, 0.02, 1.78, 0.06, 0.74, PINE)
    _cyl(m, -0.32, 0.78 - SEAT, 0.0, 0.14, 0.18 + SEAT, 10, CERAMIC)
    _cyl(m, -0.32, 0.96 - SEAT, 0.0, 0.07, 0.05 + SEAT, 10, CERAMIC)
    for dx in (-0.04, 0.16):
        _cyl(m, dx, 0.78 - SEAT, 0.12, 0.06, 0.08 + SEAT, 8, CERAMIC)
    _box(m, 0.46, 0.78 - SEAT, -0.08, 0.36, 0.08 + SEAT, 0.28, PARCHMENT)
    _box(m, 0.46, 0.86 - SEAT, -0.08, 0.32, 0.05 + SEAT, 0.24, BOOK_GREEN)
    _cyl(m, -0.62, 0.78 - SEAT, -0.14, 0.13, 0.10 + SEAT, 10, FELT_GREEN)
    _box(m, -0.56, 0.88 - SEAT, -0.14, 0.03, 0.20 + SEAT, 0.03, CREAM)
    return m


def build_stock_church_altar() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.26, 1.70, 0.30, 0.06, OAK_DARK)
    _box(m, 0.0, 0.0, 0.01, 1.66, 0.28, 0.50, OAK)
    _box(m, 0.0, 0.28 - SEAT, 0.01, 1.74, 0.04 + SEAT, 0.56, LINEN)
    for sx in (-0.64, 0.64):
        _cyl(m, sx, 0.32 - SEAT, -0.06, 0.06, 0.16 + SEAT, 8, BRASS)
        _cyl(m, sx, 0.48 - SEAT, -0.06, 0.03, 0.14 + SEAT, 8, CREAM)
    _box(m, 0.0, 0.32 - SEAT, -0.04, 0.34, 0.06 + SEAT, 0.24, BOOK_RED)
    return m


def build_stock_priest_skylight() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.02, 0.0, 1.50, 0.14, 1.50, OAK_DARK)
    _box(m, 0.0, 0.01, 0.0, 1.24, 0.06, 1.24, GLASS_AMBER)
    for sx in (-0.30, 0.30):
        for sz in (-0.30, 0.30):
            c = GLASS_BLUE if (sx * sz > 0) else GLASS_GREEN
            _box(m, sx, 0.005, sz, 0.44, 0.04, 0.44, c)
    _box(m, 0.0, 0.0, 0.0, 1.32, 0.05, 0.07, OAK)
    _box(m, 0.0, 0.004, 0.0, 0.07, 0.054, 1.32, OAK)
    return m


def build_stock_priest_desk() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.32, 1.56, 0.73, 0.06, OAK_DARK)
    for sx in (-0.68, 0.68):
        _box(m, sx, 0.0, 0.02, 0.14, 0.73, 0.62, OAK)
    _box(m, 0.0, 0.72, 0.02, 1.64, 0.06, 0.70, PINE)
    for i, (dx, dz, c) in enumerate(((-0.46, -0.08, BOOK_RED), (-0.44, -0.06, BOOK_BLUE), (-0.12, 0.06, BOOK_GREEN), (0.36, -0.04, BOOK_RED), (0.38, -0.02, PARCHMENT))):
        y = (0.78 if i not in (1, 4) else 0.84) - SEAT
        _box(m, dx, y, dz, 0.30, 0.06 + SEAT, 0.22, c)
    _cyl(m, 0.16, 0.78 - SEAT, 0.14, 0.04, 0.08 + SEAT, 8, IRON)
    return m


def build_bluetrout_bar_sign() -> MeshBuilder:
    m = MeshBuilder()
    _box(m, 0.0, 0.0, -0.52, 2.80, 2.25, 0.08, LOG_BARK)
    _box(m, 0.0, 0.0, 0.02, 2.76, 1.01, 0.76, LOG_BARK)
    _box(m, 0.0, 1.00, 0.04, 2.86, 0.08, 0.84, LOG_CUT)
    _box(m, 0.0, 1.34, -0.46, 1.88, 0.78, 0.08, OAK_DARK)
    _box(m, 0.0, 1.40, -0.41, 1.72, 0.66, 0.05, PINE)
    _box(m, -0.08, 1.66, -0.38, 0.96, 0.22, 0.04, BLUE_TROUT)
    _box(m, 0.48, 1.66, -0.376, 0.22, 0.32, 0.04, BLUE_TROUT)
    _cyl(m, -0.88, 1.08 - SEAT, 0.0, 0.18, 0.32 + SEAT, 10, OAK)
    for dx in (0.28, 0.52, 0.76):
        _cyl(m, dx, 1.08 - SEAT, 0.12, 0.06, 0.14 + SEAT, 8, CERAMIC)
    return m


PIECES = {
    "brandy-feast-dressers": build_brandy_feast_dressers,
    "brandy-prep-table": build_brandy_prep_table,
    "brandy-history-plaque": build_brandy_history_plaque,
    "brandy-family-tree-wall": build_brandy_family_tree_wall,
    "brandy-fine-settee": build_brandy_fine_settee,
    "stock-shop-counter": build_stock_shop_counter,
    "stock-wares-shelves": build_stock_wares_shelves,
    "stock-shirriffs-desk": build_stock_shirriffs_desk,
    "stock-church-altar": build_stock_church_altar,
    "stock-priest-skylight": build_stock_priest_skylight,
    "stock-priest-desk": build_stock_priest_desk,
    "bluetrout-bar-sign": build_bluetrout_bar_sign,
}


def build_all() -> dict[str, Path]:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    made = {}
    for name, fn in PIECES.items():
        path = OUT_DIR / f"{name}.glb"
        _write_uv_glb(path, fn(), {"generator": "tools/house_lab/small_places_props.py", "part": name})
        made[name] = path
    return made


if __name__ == "__main__":
    for name, path in build_all().items():
        print(f"{name}: {path.stat().st_size} bytes")
