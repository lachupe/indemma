from __future__ import annotations

import json
import math
import struct
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "assets" / "house_parts" / "hobbit_holes"


class MeshBuilder:
    def __init__(self) -> None:
        self.pos: list[list[float]] = []
        self.norm: list[list[float]] = []
        self.col: list[list[float]] = []
        self.idx: list[int] = []

    def add_quad(self, p0, p1, p2, p3, n, rgb):
        base = len(self.pos)
        for p in (p0, p1, p2, p3):
            self.pos.append([float(p[0]), float(p[1]), float(p[2])])
            self.norm.append([float(n[0]), float(n[1]), float(n[2])])
            self.col.append([float(rgb[0]), float(rgb[1]), float(rgb[2]), 1.0])
        self.idx.extend([base, base + 1, base + 2, base, base + 2, base + 3])

    def box(self, cx, cy, cz, sx, sy, sz, rgb):
        hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
        x0, x1 = cx - hx, cx + hx
        y0, y1 = cy - hy, cy + hy
        z0, z1 = cz - hz, cz + hz
        self.add_quad((x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1), (0, 0, 1), rgb)
        self.add_quad((x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0), (0, 0, -1), rgb)
        self.add_quad((x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0), (0, 1, 0), rgb)
        self.add_quad((x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1), (0, -1, 0), rgb)
        self.add_quad((x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (1, 0, 0), rgb)
        self.add_quad((x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0), (-1, 0, 0), rgb)

    def cylinder(self, cx, y0, y1, cz, rx, rz, segs, rgb):
        for i in range(segs):
            a0 = 2.0 * math.pi * i / segs
            a1 = 2.0 * math.pi * (i + 1) / segs
            c0, s0 = math.cos(a0), math.sin(a0)
            c1, s1 = math.cos(a1), math.sin(a1)
            x0, z0 = cx + rx * c0, cz + rz * s0
            x1, z1 = cx + rx * c1, cz + rz * s1
            nx, nz = math.cos(0.5 * (a0 + a1)), math.sin(0.5 * (a0 + a1))
            self.add_quad((x0, y0, z0), (x1, y0, z1), (x1, y1, z1), (x0, y1, z0), (nx, 0, nz), rgb)
            base = len(self.pos)
            for p, n in (((cx, y1, cz), (0, 1, 0)), ((x1, y1, z1), (0, 1, 0)), ((x0, y1, z0), (0, 1, 0))):
                self.pos.append([float(p[0]), float(p[1]), float(p[2])])
                self.norm.append([float(n[0]), float(n[1]), float(n[2])])
                self.col.append([float(rgb[0]), float(rgb[1]), float(rgb[2]), 1.0])
            self.idx.extend([base, base + 1, base + 2])
            base = len(self.pos)
            for p, n in (((cx, y0, cz), (0, -1, 0)), ((x0, y0, z0), (0, -1, 0)), ((x1, y0, z1), (0, -1, 0))):
                self.pos.append([float(p[0]), float(p[1]), float(p[2])])
                self.norm.append([float(n[0]), float(n[1]), float(n[2])])
                self.col.append([float(rgb[0]), float(rgb[1]), float(rgb[2]), 1.0])
            self.idx.extend([base, base + 1, base + 2])

    def write_glb(self, path: Path) -> tuple[list[float], list[float]]:
        pos = np.asarray(self.pos, dtype=np.float32)
        norm = np.asarray(self.norm, dtype=np.float32)
        col = np.asarray(self.col, dtype=np.float32)
        idx = np.asarray(self.idx, dtype=np.uint32)
        b_pos, b_norm, b_col, b_idx = pos.tobytes(), norm.tobytes(), col.tobytes(), idx.tobytes()
        buf = b_pos + b_norm + b_col + b_idx
        while len(buf) % 4:
            buf += b"\x00"
        p_min = pos.min(axis=0).tolist()
        p_max = pos.max(axis=0).tolist()
        doc = {
            "asset": {"version": "2.0"},
            "scene": 0,
            "scenes": [{"nodes": [0]}],
            "nodes": [{"mesh": 0}],
            "materials": [{"pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0.05, "roughnessFactor": 0.82}}],
            "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "COLOR_0": 2}, "indices": 3, "material": 0}]}],
            "buffers": [{"byteLength": len(buf)}],
            "bufferViews": [
                {"buffer": 0, "byteOffset": 0, "byteLength": len(b_pos), "target": 34962},
                {"buffer": 0, "byteOffset": len(b_pos), "byteLength": len(b_norm), "target": 34962},
                {"buffer": 0, "byteOffset": len(b_pos) + len(b_norm), "byteLength": len(b_col), "target": 34962},
                {"buffer": 0, "byteOffset": len(b_pos) + len(b_norm) + len(b_col), "byteLength": len(b_idx), "target": 34963},
            ],
            "accessors": [
                {"bufferView": 0, "componentType": 5126, "count": len(pos), "type": "VEC3", "min": p_min, "max": p_max},
                {"bufferView": 1, "componentType": 5126, "count": len(norm), "type": "VEC3"},
                {"bufferView": 2, "componentType": 5126, "count": len(col), "type": "VEC4"},
                {"bufferView": 3, "componentType": 5125, "count": len(idx), "type": "SCALAR"},
            ],
        }
        jbytes = json.dumps(doc, separators=(",", ":")).encode("utf-8")
        while len(jbytes) % 4:
            jbytes += b" "
        total = 12 + 8 + len(jbytes) + 8 + len(buf)
        path.parent.mkdir(parents=True, exist_ok=True)
        with open(path, "wb") as handle:
            handle.write(struct.pack("<III", 0x46546C67, 2, total))
            handle.write(struct.pack("<II", len(jbytes), 0x4E4F534A) + jbytes)
            handle.write(struct.pack("<II", len(buf), 0x004E4942) + buf)
        return p_min, p_max


OAK = (0.38, 0.25, 0.14)
OAK_DARK = (0.28, 0.18, 0.10)
OAK_WARM = (0.46, 0.31, 0.18)
BRASS = (0.72, 0.58, 0.26)
CREAM = (0.82, 0.78, 0.68)
GREEN_PLUSH = (0.22, 0.38, 0.24)
RED_QUILT = (0.58, 0.20, 0.18)
GOLD_QUILT = (0.72, 0.56, 0.24)
BLUE_QUILT = (0.22, 0.32, 0.48)
TEAPOT = (0.58, 0.28, 0.18)
BREAD = (0.66, 0.48, 0.26)
CHEESE = (0.78, 0.66, 0.32)
JAR = (0.48, 0.42, 0.34)
BOOK_COLORS = [(0.52, 0.18, 0.16), (0.18, 0.34, 0.22), (0.20, 0.26, 0.44), (0.48, 0.36, 0.20), (0.36, 0.20, 0.34)]


def build_hall_knickknacks() -> MeshBuilder:
    m = MeshBuilder()
    m.box(0.0, 0.54, -0.20, 2.08, 1.08, 0.06, OAK_DARK)
    m.box(0.0, 0.28, 0.01, 2.02, 0.52, 0.42, OAK)
    m.box(0.0, 0.55, 0.02, 2.10, 0.05, 0.46, OAK_WARM)
    m.box(0.0, 0.96, -0.05, 2.00, 0.04, 0.24, OAK_WARM)
    for x in (-0.80, -0.40, 0.0, 0.40, 0.80):
        m.cylinder(x, 0.78, 0.82, -0.14, 0.03, 0.03, 8, BRASS)
    m.cylinder(-0.62, 0.575, 0.78, 0.02, 0.04, 0.04, 10, BRASS)
    m.cylinder(-0.62, 0.78, 0.88, 0.02, 0.025, 0.025, 10, CREAM)
    m.cylinder(0.55, 0.575, 0.74, 0.04, 0.08, 0.08, 12, JAR)
    m.box(0.0, 0.66, 0.02, 0.24, 0.16, 0.18, OAK_DARK)
    m.box(0.0, 1.05, -0.05, 0.18, 0.14, 0.14, BRASS)
    m.cylinder(-0.55, 0.98, 1.12, -0.05, 0.06, 0.06, 10, TEAPOT)
    m.cylinder(0.58, 0.98, 1.10, -0.05, 0.05, 0.05, 10, CREAM)
    return m


def build_study_shelves() -> MeshBuilder:
    m = MeshBuilder()
    m.box(0.0, 0.69, -0.18, 2.20, 1.38, 0.05, OAK_DARK)
    m.box(-1.07, 0.69, 0.01, 0.06, 1.38, 0.40, OAK)
    m.box(1.07, 0.69, 0.01, 0.06, 1.38, 0.40, OAK)
    m.box(0.0, 0.69, 0.0, 0.05, 1.34, 0.36, OAK)
    for y in (0.04, 0.42, 0.80, 1.18, 1.35):
        m.box(0.0, y, 0.01, 2.18, 0.05, 0.40, OAK_WARM)
    idx = 0
    for shelf_y in (0.445, 0.825):
        for side in (-1.0, 1.0):
            x = side * 0.12
            for _ in range(9):
                bw = 0.075
                bh = 0.22 + (idx % 4) * 0.025
                m.box(x + side * bw * 0.5, shelf_y + bh * 0.5, 0.02, bw, bh, 0.22, BOOK_COLORS[idx % len(BOOK_COLORS)])
                x += side * (bw + 0.015)
                idx += 1
    for i in range(4):
        m.cylinder(-0.75 + i * 0.16, 0.065, 0.32, 0.04, 0.045, 0.045, 10, CREAM)
    for i in range(5):
        m.box(0.25 + i * 0.14, 0.18, 0.03, 0.10, 0.24, 0.22, BOOK_COLORS[i % len(BOOK_COLORS)])
    return m


def build_dining_table() -> MeshBuilder:
    m = MeshBuilder()
    m.box(0.0, 0.49, 0.0, 2.26, 0.06, 1.20, OAK_WARM)
    for lx in (-0.92, 0.92):
        for lz in (-0.44, 0.44):
            m.box(lx, 0.23, lz, 0.09, 0.46, 0.09, OAK_DARK)
    m.box(0.0, 0.14, 0.0, 1.76, 0.06, 0.10, OAK_DARK)
    for px in (-0.72, 0.0, 0.72):
        for pz in (-0.36, 0.36):
            m.cylinder(px, 0.52, 0.545, pz, 0.13, 0.13, 12, CREAM)
    m.cylinder(0.0, 0.52, 0.62, 0.0, 0.16, 0.16, 12, BRASS)
    for cx in (-0.72, 0.0, 0.72):
        for cz, back_dz in ((-0.74, -0.15), (0.74, 0.15)):
            m.box(cx, 0.28, cz, 0.36, 0.04, 0.34, OAK)
            for dx in (-0.14, 0.14):
                for dz in (-0.13, 0.13):
                    m.box(cx + dx, 0.14, cz + dz, 0.045, 0.28, 0.045, OAK_DARK)
            m.box(cx, 0.47, cz + back_dz, 0.34, 0.34, 0.04, OAK)
    return m


def build_kitchen_dresser() -> MeshBuilder:
    m = MeshBuilder()
    m.box(0.0, 0.69, -0.22, 2.10, 1.38, 0.05, OAK_DARK)
    m.box(0.0, 0.34, 0.0, 2.04, 0.68, 0.46, OAK)
    m.box(0.0, 0.69, 0.02, 2.12, 0.05, 0.50, OAK_WARM)
    for sx in (-1.02, 1.02):
        m.box(sx, 1.04, -0.06, 0.05, 0.68, 0.28, OAK)
    for y in (1.02, 1.35):
        m.box(0.0, y, -0.06, 2.08, 0.04, 0.28, OAK_WARM)
    for px in (-0.72, -0.36, 0.0, 0.36, 0.72):
        m.cylinder(px, 1.04, 1.18, -0.06, 0.10, 0.04, 12, CREAM)
    m.cylinder(-0.55, 0.715, 0.86, 0.04, 0.09, 0.09, 12, TEAPOT)
    for cx in (-0.25, -0.05, 0.15):
        m.cylinder(cx, 0.715, 0.79, 0.05, 0.045, 0.045, 10, CREAM)
    m.cylinder(0.62, 0.715, 0.84, 0.04, 0.11, 0.11, 12, JAR)
    return m


def build_pantry_larder() -> MeshBuilder:
    m = MeshBuilder()
    m.box(-0.22, 0.69, -0.22, 1.84, 1.38, 0.05, OAK_DARK)
    for sx in (-1.12, -0.22, 0.68):
        m.box(sx, 0.69, 0.0, 0.05, 1.38, 0.46, OAK)
    for y in (0.04, 0.46, 0.88, 1.34):
        m.box(-0.22, y, 0.0, 1.84, 0.05, 0.46, OAK_WARM)
    for bx in (-0.88, -0.54):
        m.cylinder(bx, 0.485, 0.62, 0.02, 0.13, 0.10, 12, BREAD)
    for cx in (0.05, 0.42):
        m.cylinder(cx, 0.485, 0.64, 0.02, 0.14, 0.14, 12, CHEESE)
    for jx in (-0.92, -0.68, -0.44, 0.02, 0.26, 0.50):
        m.cylinder(jx, 0.905, 1.12, 0.0, 0.08, 0.08, 10, JAR)
    for kx, kz in ((0.96, -0.02), (0.96, 0.36)):
        m.cylinder(kx, 0.0, 0.44, kz, 0.19, 0.19, 14, OAK_DARK)
        m.cylinder(kx, 0.08, 0.12, kz, 0.20, 0.20, 14, BRASS)
        m.cylinder(kx, 0.32, 0.36, kz, 0.20, 0.20, 14, BRASS)
    return m


def build_living_sofa() -> MeshBuilder:
    m = MeshBuilder()
    m.box(-0.28, 0.38, -0.30, 1.76, 0.74, 0.10, OAK_DARK)
    m.box(-0.28, 0.44, -0.21, 1.66, 0.52, 0.12, GREEN_PLUSH)
    m.box(-0.28, 0.18, 0.02, 1.72, 0.24, 0.56, GREEN_PLUSH)
    for ax in (-1.10, 0.54):
        m.box(ax, 0.32, 0.02, 0.14, 0.38, 0.60, GREEN_PLUSH)
    for lx in (-1.08, 0.52):
        for lz in (-0.26, 0.26):
            m.box(lx, 0.04, lz, 0.08, 0.08, 0.08, OAK_DARK)
    m.box(0.92, 0.29, 0.0, 0.42, 0.54, 0.36, OAK)
    m.box(0.92, 0.57, 0.0, 0.48, 0.04, 0.42, OAK_WARM)
    m.box(0.84, 0.61, 0.0, 0.22, 0.04, 0.26, CREAM)
    m.cylinder(1.06, 0.59, 0.65, 0.06, 0.04, 0.04, 10, CREAM)
    return m


def build_bed(length: float, quilt_rgb, with_stand: bool) -> MeshBuilder:
    m = MeshBuilder()
    hz = length * 0.5
    m.box(0.0, 0.32, -hz + 0.04, 1.38, 0.64, 0.08, OAK_DARK)
    m.box(0.0, 0.24, hz - 0.04, 1.38, 0.48, 0.08, OAK_DARK)
    m.box(0.0, 0.16, 0.0, 1.34, 0.20, length - 0.08, OAK)
    m.box(0.0, 0.32, 0.0, 1.28, 0.14, length - 0.16, CREAM)
    m.box(0.0, 0.39, 0.14, 1.30, 0.08, length - 0.46, quilt_rgb)
    for px in (-0.32, 0.32):
        m.box(px, 0.43, -hz + 0.24, 0.44, 0.10, 0.28, CREAM)
    if with_stand:
        m.box(0.96, 0.27, -hz + 0.24, 0.40, 0.54, 0.38, OAK)
        m.box(0.96, 0.56, -hz + 0.24, 0.22, 0.04, 0.24, CREAM)
    return m


PIECES = {
    "hobbit-hall-knickknacks": build_hall_knickknacks,
    "hobbit-study-shelves": build_study_shelves,
    "hobbit-dining-table": build_dining_table,
    "hobbit-kitchen-dresser": build_kitchen_dresser,
    "hobbit-pantry-larder": build_pantry_larder,
    "hobbit-living-sofa": build_living_sofa,
    "hobbit-master-bed": lambda: build_bed(1.42, RED_QUILT, True),
    "hobbit-guest-bed": lambda: build_bed(1.58, BLUE_QUILT, False),
}


def main() -> int:
    for slug, fn in PIECES.items():
        path = OUT_DIR / f"{slug}.glb"
        mn, mx = fn().write_glb(path)
        size = [round(mx[i] - mn[i], 3) for i in range(3)]
        print(f"{slug}: size={size} min={[round(v, 3) for v in mn]} max={[round(v, 3) for v in mx]}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
