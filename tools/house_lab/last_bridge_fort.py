from __future__ import annotations

import json
import math
import random
import struct
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "house_parts" / "fort" / "river-fort.glb"

CORE, MIDDLE, FINE = 1.0, 0.7, 0.0
STONE_BASE = ((0.64, 0.62, 0.57), (0.58, 0.56, 0.52), (0.68, 0.65, 0.59), (0.54, 0.52, 0.49))
TRIM_STONE = (0.52, 0.50, 0.46)
MOSS_STONE = (0.46, 0.50, 0.38)
RUBBLE_TONES = ((0.56, 0.54, 0.49), (0.48, 0.46, 0.43), (0.60, 0.57, 0.51))


class FortMesh:
    def __init__(self, seed: int = 5567) -> None:
        self.rng = random.Random(seed)
        self.surfs: dict[str, dict[str, list]] = {
            name: {"pos": [], "norm": [], "uv": [], "col": [], "idx": []}
            for name in ("body", "trim", "accent")
        }

    def add_quad(self, surf: str, p0, p1, p2, p3, n, rgb, lod: float) -> None:
        s = self.surfs[surf]
        base = len(s["pos"])
        uvs = ((0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0))
        for p, uv in zip((p0, p1, p2, p3), uvs, strict=True):
            s["pos"].append([float(p[0]), float(p[1]), float(p[2])])
            s["norm"].append([float(n[0]), float(n[1]), float(n[2])])
            s["uv"].append([uv[0], uv[1]])
            s["col"].append([float(rgb[0]), float(rgb[1]), float(rgb[2]), float(lod)])
        s["idx"].extend([base, base + 1, base + 2, base, base + 2, base + 3])

    def box(self, surf: str, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, rgb, lod: float) -> None:
        self.add_quad(surf, (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1), (0, 0, 1), rgb, lod)
        self.add_quad(surf, (x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0), (0, 0, -1), rgb, lod)
        self.add_quad(surf, (x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0), (0, 1, 0), rgb, lod)
        self.add_quad(surf, (x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1), (0, -1, 0), rgb, lod)
        self.add_quad(surf, (x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (1, 0, 0), rgb, lod)
        self.add_quad(surf, (x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0), (-1, 0, 0), rgb, lod)

    def cylinder(self, surf: str, cx: float, cz: float, r: float, y0: float, y1_fn, segs: int, rgb, lod: float) -> None:
        s = self.surfs[surf]
        top_y = sum(y1_fn(math.tau * i / segs) for i in range(segs)) / segs
        for i in range(segs):
            a0 = math.tau * i / segs
            a1 = math.tau * (i + 1) / segs
            c0, s0 = math.cos(a0), math.sin(a0)
            c1, s1 = math.cos(a1), math.sin(a1)
            x0, z0 = cx + r * c0, cz + r * s0
            x1, z1 = cx + r * c1, cz + r * s1
            h0, h1 = y1_fn(a0), y1_fn(a1)
            am = 0.5 * (a0 + a1)
            nx, nz = math.cos(am), math.sin(am)
            self.add_quad(surf, (x0, y0, z0), (x0, h0, z0), (x1, h1, z1), (x1, y0, z1), (nx, 0.0, nz), rgb, lod)
            for verts, n in ((((cx, top_y, cz), (x1, h1, z1), (x0, h0, z0)), (0.0, 1.0, 0.0)),
                             (((cx, y0, cz), (x0, y0, z0), (x1, y0, z1)), (0.0, -1.0, 0.0))):
                base = len(s["pos"])
                for p in verts:
                    s["pos"].append([float(p[0]), float(p[1]), float(p[2])])
                    s["norm"].append([float(n[0]), float(n[1]), float(n[2])])
                    s["uv"].append([0.5, 0.5])
                    s["col"].append([float(rgb[0]), float(rgb[1]), float(rgb[2]), float(lod)])
                s["idx"].extend([base, base + 1, base + 2])

    def stone_blocks_band(self, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, count: int) -> None:
        for i in range(count):
            bx = self.rng.uniform(x0, x1)
            bz = self.rng.uniform(z0, z1)
            by = self.rng.uniform(y0, y1)
            bw = self.rng.uniform(0.28, 0.58)
            bh = self.rng.uniform(0.18, 0.34)
            bd = self.rng.uniform(0.24, 0.48)
            rgb = self.rng.choice(RUBBLE_TONES)
            self.box("body", bx - bw * 0.5, max(0.0, by), bz - bd * 0.5, bx + bw * 0.5, max(0.0, by) + bh, bz + bd * 0.5, rgb, MIDDLE if i % 2 == 0 else FINE)

    def write_glb(self, path: Path) -> None:
        buf = bytearray()
        views, accessors, materials, primitives = [], [], [], []
        for mat_idx, name in enumerate(("body", "trim", "accent")):
            s = self.surfs[name]
            if not s["idx"]:
                continue
            pos = np.asarray(s["pos"], dtype=np.float32)
            norm = np.asarray(s["norm"], dtype=np.float32)
            uv = np.asarray(s["uv"], dtype=np.float32)
            col = np.asarray(s["col"], dtype=np.float32)
            idx = np.asarray(s["idx"], dtype=np.uint32)
            p_min, p_max = pos.min(axis=0).tolist(), pos.max(axis=0).tolist()
            attrs = {}
            for attr_name, arr, atype, target in (
                ("POSITION", pos, "VEC3", 34962),
                ("NORMAL", norm, "VEC3", 34962),
                ("TEXCOORD_0", uv, "VEC2", 34962),
                ("COLOR_0", col, "VEC4", 34962),
            ):
                off = len(buf)
                raw = arr.tobytes()
                buf.extend(raw)
                while len(buf) % 4:
                    buf.append(0)
                bv_idx = len(views)
                views.append({"buffer": 0, "byteOffset": off, "byteLength": len(raw), "target": target})
                acc = {"bufferView": bv_idx, "componentType": 5126, "count": len(arr), "type": atype}
                if attr_name == "POSITION":
                    acc["min"], acc["max"] = p_min, p_max
                attrs[attr_name] = len(accessors)
                accessors.append(acc)
            off = len(buf)
            iraw = idx.tobytes()
            buf.extend(iraw)
            while len(buf) % 4:
                buf.append(0)
            ibv = len(views)
            views.append({"buffer": 0, "byteOffset": off, "byteLength": len(iraw), "target": 34963})
            iacc = len(accessors)
            accessors.append({"bufferView": ibv, "componentType": 5125, "count": len(idx), "type": "SCALAR"})
            materials.append({"name": name, "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0.0, "roughnessFactor": 0.9}})
            primitives.append({"attributes": attrs, "indices": iacc, "material": len(materials) - 1})

        doc = {
            "asset": {"version": "2.0"},
            "scene": 0,
            "scenes": [{"nodes": [0]}],
            "nodes": [{"mesh": 0}],
            "materials": materials,
            "meshes": [{"primitives": primitives}],
            "buffers": [{"byteLength": len(buf)}],
            "bufferViews": views,
            "accessors": accessors,
        }
        jbytes = json.dumps(doc, separators=(",", ":")).encode("utf-8")
        while len(jbytes) % 4:
            jbytes += b" "
        total = 12 + 8 + len(jbytes) + 8 + len(buf)
        path.parent.mkdir(parents=True, exist_ok=True)
        with open(path, "wb") as handle:
            handle.write(struct.pack("<III", 0x46546C67, 2, total))
            handle.write(struct.pack("<II", len(jbytes), 0x4E4F534A) + jbytes)
            handle.write(struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))


def build() -> FortMesh:
    m = FortMesh(seed=5567)

    # Courtyard paving inside compact 7.8 x 5.8 m footprint
    m.box("body", -3.7, 0.0, -3.3, 3.7, 0.08, 2.2, STONE_BASE[1], CORE)

    # Gatehouse (plain masonry front, 5.5 m tall, facing -Z toward 5567)
    m.box("body", -1.45, 0.0, -3.55, 1.45, 5.15, -1.65, STONE_BASE[0], CORE)
    m.box("trim", -1.52, 4.95, -3.62, 1.52, 5.18, -1.58, TRIM_STONE, MIDDLE)
    for mx in (-1.30, -0.55, 0.20, 0.95):
        m.box("body", mx, 5.15, -3.55, mx + 0.42, 5.52, -3.15, STONE_BASE[2], MIDDLE)
        m.box("body", mx, 5.15, -2.05, mx + 0.42, 5.50, -1.65, STONE_BASE[2], MIDDLE)
    for qy in (0.6, 1.8, 3.0, 4.2):
        m.box("trim", -1.50, qy, -3.60, -1.25, qy + 0.55, -3.30, TRIM_STONE, FINE)
        m.box("trim", 1.25, qy, -3.60, 1.50, qy + 0.55, -3.30, TRIM_STONE, FINE)

    # Intact southern & western curtain walls (4.0 m tall with parapet merlons)
    m.box("body", -3.75, 0.0, -3.45, -1.45, 3.65, -2.65, STONE_BASE[1], CORE)
    for mx in (-3.25, -2.45, -1.85):
        m.box("body", mx, 3.65, -3.45, mx + 0.42, 4.02, -3.05, STONE_BASE[2], MIDDLE)
    m.box("body", -3.85, 0.0, -2.65, -3.05, 3.65, 1.85, STONE_BASE[0], CORE)
    for mz in (-1.40, -0.45, 0.50, 1.35):
        m.box("body", -3.85, 3.65, mz, -3.45, 4.02, mz + 0.42, STONE_BASE[2], MIDDLE)

    # Collapsed northern & eastern curtain walls (ruins per 5567 & 5589)
    m.box("body", 1.45, 0.0, -3.45, 3.45, 2.35, -2.65, STONE_BASE[3], CORE)
    m.box("body", 2.85, 0.0, -2.65, 3.65, 1.95, 1.35, STONE_BASE[3], CORE)
    m.box("body", -2.45, 0.0, 1.45, 2.65, 1.75, 2.20, STONE_BASE[3], CORE)

    # Tall 3-storey ruined corner tower (8.0 m max, sliced off toward north)
    def tower_top(angle: float) -> float:
        return 7.98 - 1.55 * max(0.0, math.sin(angle))

    m.cylinder("body", -2.90, -2.55, 1.32, 0.0, tower_top, 16, STONE_BASE[0], CORE)
    m.cylinder("trim", -2.90, -2.55, 1.38, 3.85, lambda a: 4.10, 16, TRIM_STONE, MIDDLE)
    m.cylinder("trim", -2.90, -2.55, 1.36, 0.0, lambda a: 0.75, 16, TRIM_STONE, MIDDLE)

    # Fallen tower low stone ring at SE corner
    m.cylinder("body", -2.90, 1.55, 1.05, 0.0, lambda a: 1.55 + 0.35 * math.cos(a), 14, STONE_BASE[3], CORE)

    # Ashlar surface blocks, mossy weathering, and ruined rubble heaps (FINE LOD so far < 0.6 * near)
    for bx, bz in ((2.6, -2.2), (3.1, 1.2), (1.2, 1.7), (-0.8, 1.8)):
        m.stone_blocks_band(bx - 0.85, bx + 0.85, bz - 0.65, bz + 0.65, 0.0, 0.85, 18)
    for i in range(28):
        ang = math.tau * i / 28.0
        tx = -2.90 + 1.30 * math.cos(ang)
        tz = -2.55 + 1.30 * math.sin(ang)
        ty = m.rng.uniform(0.8, 6.0)
        m.box("trim", tx - 0.14, ty, tz - 0.14, tx + 0.14, ty + 0.24, tz + 0.14, TRIM_STONE, FINE)
    for _ in range(36):
        mx = m.rng.uniform(-3.6, 3.4)
        mz = m.rng.uniform(-3.3, 2.0)
        my = m.rng.uniform(0.0, 0.18)
        m.box("accent", mx - 0.18, my, mz - 0.18, mx + 0.18, my + 0.14, mz + 0.18, MOSS_STONE, FINE)
    return m


def main() -> int:
    build().write_glb(OUT)
    print(f"wrote {OUT}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
