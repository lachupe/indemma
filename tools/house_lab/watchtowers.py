from __future__ import annotations

import json
import math
import random
import struct
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
FORT_DIR = ROOT / "assets" / "house_parts" / "fort"

CORE, MIDDLE, FINE = 1.0, 0.7, 0.0


class TowerMesh:
    def __init__(self, seed: int = 113019) -> None:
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

    def rotated_box(self, surf: str, cx: float, cz: float, angle: float, y0: float, y1: float,
                    half_r: float, half_t: float, rgb, lod: float) -> None:
        ca, sa = math.cos(angle), math.sin(angle)
        tx, tz = -sa, ca

        def pt(dr: float, dt: float, y: float):
            return (cx + dr * ca + dt * tx, y, cz + dr * sa + dt * tz)

        p00 = pt(-half_r, -half_t, y0)
        p10 = pt(half_r, -half_t, y0)
        p11 = pt(half_r, half_t, y0)
        p01 = pt(-half_r, half_t, y0)
        q00 = pt(-half_r, -half_t, y1)
        q10 = pt(half_r, -half_t, y1)
        q11 = pt(half_r, half_t, y1)
        q01 = pt(-half_r, half_t, y1)
        # +r face (outward radial)
        self.add_quad(surf, p10, q10, q11, p11, (ca, 0.0, sa), rgb, lod)
        # -r face (inward radial)
        self.add_quad(surf, p01, q01, q00, p00, (-ca, 0.0, -sa), rgb, lod)
        # +t face
        self.add_quad(surf, p11, q11, q01, p01, (tx, 0.0, tz), rgb, lod)
        # -t face
        self.add_quad(surf, p00, q00, q10, p10, (-tx, 0.0, -tz), rgb, lod)
        # top (+y)
        self.add_quad(surf, q00, q01, q11, q10, (0.0, 1.0, 0.0), rgb, lod)
        # bottom (-y)
        self.add_quad(surf, p00, p10, p11, p01, (0.0, -1.0, 0.0), rgb, lod)

    def frustum(self, surf: str, cx: float, cz: float, r0: float, r1: float, y0: float, y1: float,
                segs: int, rgb, lod: float) -> None:
        s = self.surfs[surf]
        dy = y1 - y0
        dr = r0 - r1
        slope_len = math.hypot(dy, dr) or 1.0
        ny_s = dr / slope_len
        nr_s = dy / slope_len
        for i in range(segs):
            a0 = math.tau * i / segs
            a1 = math.tau * (i + 1) / segs
            c0, s0 = math.cos(a0), math.sin(a0)
            c1, s1 = math.cos(a1), math.sin(a1)
            b0 = (cx + r0 * c0, y0, cz + r0 * s0)
            b1 = (cx + r0 * c1, y0, cz + r0 * s1)
            t0 = (cx + r1 * c0, y1, cz + r1 * s0)
            t1 = (cx + r1 * c1, y1, cz + r1 * s1)
            am = 0.5 * (a0 + a1)
            nx, nz = math.cos(am) * nr_s, math.sin(am) * nr_s
            self.add_quad(surf, b0, t0, t1, b1, (nx, ny_s, nz), rgb, lod)
            for verts, n in ((((cx, y1, cz), t1, t0), (0.0, 1.0, 0.0)),
                             (((cx, y0, cz), b0, b1), (0.0, -1.0, 0.0))):
                base = len(s["pos"])
                for p in verts:
                    s["pos"].append([float(p[0]), float(p[1]), float(p[2])])
                    s["norm"].append([float(n[0]), float(n[1]), float(n[2])])
                    s["uv"].append([0.5, 0.5])
                    s["col"].append([float(rgb[0]), float(rgb[1]), float(rgb[2]), float(lod)])
                s["idx"].extend([base, base + 1, base + 2])

    def ring_wall(self, surf: str, cx: float, cz: float, r_in: float, r_out: float,
                  y0: float, y1: float, segs: int, rgb, lod: float) -> None:
        for i in range(segs):
            a0 = math.tau * i / segs
            a1 = math.tau * (i + 1) / segs
            c0, s0 = math.cos(a0), math.sin(a0)
            c1, s1 = math.cos(a1), math.sin(a1)
            am = 0.5 * (a0 + a1)
            nx, nz = math.cos(am), math.sin(am)
            ob0 = (cx + r_out * c0, y0, cz + r_out * s0)
            ob1 = (cx + r_out * c1, y0, cz + r_out * s1)
            ot0 = (cx + r_out * c0, y1, cz + r_out * s0)
            ot1 = (cx + r_out * c1, y1, cz + r_out * s1)
            ib0 = (cx + r_in * c0, y0, cz + r_in * s0)
            ib1 = (cx + r_in * c1, y0, cz + r_in * s1)
            it0 = (cx + r_in * c0, y1, cz + r_in * s0)
            it1 = (cx + r_in * c1, y1, cz + r_in * s1)
            # outer face
            self.add_quad(surf, ob0, ot0, ot1, ob1, (nx, 0.0, nz), rgb, lod)
            # inner face
            self.add_quad(surf, ib1, it1, it0, ib0, (-nx, 0.0, -nz), rgb, lod)
            # top face
            self.add_quad(surf, ot0, it0, it1, ot1, (0.0, 1.0, 0.0), rgb, lod)
            # bottom face
            self.add_quad(surf, ib0, ob0, ob1, ib1, (0.0, -1.0, 0.0), rgb, lod)

    def write_glb(self, path: Path) -> None:
        buf = bytearray()
        views, accessors, materials, primitives = [], [], [], []
        for name in ("body", "trim", "accent"):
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
            materials.append({"name": name, "pbrMetallicRoughness": {"baseColorFactor": [1, 1, 1, 1], "metallicFactor": 0.0, "roughnessFactor": 0.85}})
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


def build_white_tower() -> TowerMesh:
    """White Tower (space:stone-walled-corridor-2, 112849/113019-113031):
    Round gleaming white stone tower (7.8 m diameter, 13.2 m tall), hard grey rock parapet
    (113030), sturdy oak southern door (112849)."""
    m = TowerMesh(seed=113019)
    white = (0.98, 0.97, 0.95)
    white_pale = (0.92, 0.91, 0.89)
    silver_grey = (0.83, 0.84, 0.86)
    grey_rock = (0.56, 0.58, 0.60)
    grey_dark = (0.48, 0.50, 0.53)
    oak_frame = (0.58, 0.44, 0.30)

    # Battered gleaming white stone base (r = 3.90 -> 3.55, y = 0.0..1.55)
    m.frustum("body", 0.0, 0.0, 3.90, 3.55, 0.0, 1.55, 24, white, CORE)
    # Main round white stone shaft (r = 3.55 -> 3.35, y = 1.55..10.60)
    m.frustum("body", 0.0, 0.0, 3.55, 3.35, 1.55, 10.60, 24, white, CORE)
    # Flared white stone corbel crown under the parapet (r = 3.35 -> 3.68, y = 10.60..11.20)
    m.frustum("body", 0.0, 0.0, 3.35, 3.68, 10.60, 11.20, 24, white_pale, CORE)

    # Tall hard grey rock parapet ring (113030: "A tall parapet made of hard, grey rock")
    m.ring_wall("trim", 0.0, 0.0, 3.16, 3.70, 11.20, 12.55, 24, grey_rock, CORE)
    # Recessed grey stone turret deck floor
    m.frustum("trim", 0.0, 0.0, 3.22, 3.22, 11.12, 11.28, 24, grey_dark, CORE)

    # White string courses dividing storeys (MIDDLE)
    for y0, y1, r in ((1.50, 1.72, 3.63), (5.55, 5.77, 3.53), (9.90, 10.10, 3.44)):
        m.frustum("body", 0.0, 0.0, r, r, y0, y1, 24, white_pale, MIDDLE)

    # 12 grey rock merlons topping the parapet (12.55..13.20 m)
    for i in range(12):
        ang = math.tau * i / 12.0
        cx, cz = 3.44 * math.cos(ang), 3.44 * math.sin(ang)
        m.rotated_box("trim", cx, cz, ang, 12.55, 13.12, 0.27, 0.50, grey_rock, MIDDLE)
        m.rotated_box("trim", cx, cz, ang, 13.12, 13.20, 0.30, 0.54, grey_dark, FINE)

    # Southern front entrance portal (-Z face, facing 112849)
    # White stone portal surround + stepped threshold + oak door frame (forts.py adds the oak door_leaf)
    m.box("body", -1.12, 0.0, -3.88, -0.74, 2.72, -3.30, white, MIDDLE)
    m.box("body", 0.74, 0.0, -3.88, 1.12, 2.72, -3.30, white, MIDDLE)
    m.box("body", -1.16, 2.65, -3.90, 1.16, 3.10, -3.28, white_pale, MIDDLE)
    m.box("body", -0.88, 3.10, -3.86, 0.88, 3.36, -3.30, white, FINE)
    m.box("accent", -0.82, 0.0, -3.84, -0.68, 2.52, -3.48, oak_frame, MIDDLE)
    m.box("accent", 0.68, 0.0, -3.84, 0.82, 2.52, -3.48, oak_frame, MIDDLE)
    m.box("accent", -0.82, 2.45, -3.84, 0.82, 2.65, -3.48, oak_frame, MIDDLE)
    m.box("trim", -1.15, 0.0, -4.08, 1.15, 0.16, -3.55, grey_rock, MIDDLE)

    # 24 white stone corbel brackets beneath the parapet flare (FINE)
    for i in range(24):
        ang = math.tau * i / 24.0
        cx, cz = 3.42 * math.cos(ang), 3.42 * math.sin(ang)
        m.rotated_box("body", cx, cz, ang, 10.18, 10.65, 0.22, 0.14, white_pale, FINE)

    # Narrow recessed arrow slits / tall lancet frames at mid and upper levels (FINE)
    for level_y in (3.85, 7.35):
        for deg in (0, 90, 180, 270):
            if level_y < 4.5 and deg == 270:
                continue  # keep front above door clean
            ang = math.radians(deg)
            r_here = 3.55 - (level_y - 1.55) / (10.60 - 1.55) * 0.20
            cx, cz = (r_here + 0.02) * math.cos(ang), (r_here + 0.02) * math.sin(ang)
            m.rotated_box("body", cx, cz, ang, level_y - 0.12, level_y + 0.02, 0.10, 0.24, white_pale, FINE)
            m.rotated_box("body", cx, cz, ang, level_y + 1.05, level_y + 1.19, 0.10, 0.24, white_pale, FINE)
            m.rotated_box("accent", cx, cz, ang, level_y, level_y + 1.05, 0.07, 0.12, grey_dark, FINE)

    # Alternating smooth white and pale silver-grey stone ashlar relief blocks (112849: "large white and grey stones")
    for course in range(5):
        cy = 2.1 + course * 1.65
        r_here = 3.55 - (cy - 1.55) / (10.60 - 1.55) * 0.20
        for i in range(10):
            ang = math.tau * (i + 0.5 * (course % 2)) / 10.0
            # Skip southern entrance zone on lower course
            if cy < 3.6 and math.sin(ang) < -0.75:
                continue
            cx, cz = (r_here + 0.02) * math.cos(ang), (r_here + 0.02) * math.sin(ang)
            tone = silver_grey if (i + course) % 3 == 0 else white
            m.rotated_box("body", cx, cz, ang, cy, cy + 0.42, 0.06, 0.38, tone, FINE)

    return m


def main() -> int:
    wt = FORT_DIR / "white-tower.glb"
    build_white_tower().write_glb(wt)
    print(f"wrote {wt}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
