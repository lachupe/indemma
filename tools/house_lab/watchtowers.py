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


def build_isengard_guardtower() -> TowerMesh:
    """Isengard Guardtower (space:guardpost-along-the-wall, 18525/18534/18547/18548):
    Square smooth dark stone guardhouse + watchtower (5.4 x 11.6 x 5.4 m), plain masonry
    front (18525 north exit is hidden), 4 large cardinal window frames at top (18548),
    severe angular Isengard piers and stepped corner crown."""
    m = TowerMesh(seed=18534)
    dark_stone = (0.36, 0.38, 0.42)
    dark_smooth = (0.42, 0.44, 0.48)
    trim_stone = (0.48, 0.50, 0.54)
    deep_recess = (0.16, 0.17, 0.20)
    iron_dark = (0.24, 0.25, 0.28)

    # Lower square guardhouse base (18525: "a small house of stone stands against the wall";
    # 18534/18547: square room, smooth bare stone walls; plain masonry front — no door!)
    m.box("body", -2.70, 0.0, -2.70, 2.70, 0.85, 2.70, dark_stone, CORE)
    m.box("body", -2.58, 0.85, -2.58, 2.58, 4.15, 2.58, dark_smooth, CORE)
    # Sharp angular Isengard corner buttress piers on lower guardhouse
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = (2.15, 2.72) if sx > 0 else (-2.72, -2.15)
            z0, z1 = (2.15, 2.72) if sz > 0 else (-2.72, -2.15)
            m.box("trim", x0, 0.0, z0, x1, 4.35, z1, trim_stone, CORE)
    # Crisp lower cornice band (y = 4.15..4.45)
    m.box("trim", -2.76, 4.15, -2.76, 2.76, 4.45, 2.76, trim_stone, MIDDLE)

    # Upper square watchtower shaft rising above the guardhouse (y = 4.45..8.15, 4.4 x 4.4 m)
    m.box("body", -2.20, 4.45, -2.20, 2.20, 8.15, 2.20, dark_smooth, CORE)
    # Vertical angular corner pilasters on the tower shaft
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = (1.82, 2.34) if sx > 0 else (-2.34, -1.82)
            z0, z1 = (1.82, 2.34) if sz > 0 else (-2.34, -1.82)
            m.box("trim", x0, 4.45, z0, x1, 10.95, z1, trim_stone, MIDDLE)
    # Mid-shaft string course (y = 7.95..8.22)
    m.box("trim", -2.40, 7.95, -2.40, 2.40, 8.22, 2.40, trim_stone, MIDDLE)

    # Top watchtower lookout storey (y = 8.22..10.75) with 4 LARGE cardinal window frames (18548)
    # Four solid corner piers + dark recessed core behind the 4 large window frames
    m.box("body", -2.25, 8.22, -2.25, 2.25, 8.65, 2.25, dark_stone, CORE)   # sill wall
    m.box("body", -2.25, 10.30, -2.25, 2.25, 10.75, 2.25, dark_stone, CORE)  # lintel wall
    m.box("body", -1.90, 8.65, -1.90, 1.90, 10.30, 1.90, deep_recess, CORE)  # inner recessed core
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = (0.95, 2.25) if sx > 0 else (-2.25, -0.95)
            z0, z1 = (0.95, 2.25) if sz > 0 else (-2.25, -0.95)
            m.box("body", x0, 8.65, z0, x1, 10.30, z1, dark_smooth, CORE)

    # Window frames, sills, lintels, mullions & iron transoms on all 4 cardinal sides (MIDDLE / FINE)
    # South (-Z) and North (+Z) faces
    for sz in (-1, 1):
        zf0, zf1 = (-2.36, -2.12) if sz < 0 else (2.12, 2.36)
        m.box("trim", -1.10, 8.55, zf0, 1.10, 8.72, zf1, trim_stone, MIDDLE)     # sill
        m.box("trim", -1.10, 10.22, zf0, 1.10, 10.42, zf1, trim_stone, MIDDLE)   # lintel
        m.box("trim", -1.08, 8.72, zf0, -0.90, 10.22, zf1, trim_stone, FINE)     # west jamb
        m.box("trim", 0.90, 8.72, zf0, 1.08, 10.22, zf1, trim_stone, FINE)       # east jamb
        m.box("accent", -0.07, 8.72, zf0, 0.07, 10.22, zf1, iron_dark, FINE)     # central mullion
        m.box("accent", -0.90, 9.42, zf0, 0.90, 9.52, zf1, iron_dark, FINE)      # horizontal transom
    # West (-X) and East (+X) faces
    for sx in (-1, 1):
        xf0, xf1 = (-2.36, -2.12) if sx < 0 else (2.12, 2.36)
        m.box("trim", xf0, 8.55, -1.10, xf1, 8.72, 1.10, trim_stone, MIDDLE)
        m.box("trim", xf0, 10.22, -1.10, xf1, 10.42, 1.10, trim_stone, MIDDLE)
        m.box("trim", xf0, 8.72, -1.08, xf1, 10.22, -0.90, trim_stone, FINE)
        m.box("trim", xf0, 8.72, 0.90, xf1, 10.22, 1.08, trim_stone, FINE)
        m.box("accent", xf0, 8.72, -0.07, xf1, 10.22, 0.07, iron_dark, FINE)
        m.box("accent", xf0, 9.42, -0.90, xf1, 9.52, 0.90, iron_dark, FINE)

    # Severe Isengard horned / stepped dark-stone parapet crown (y = 10.75..11.60)
    m.box("trim", -2.42, 10.75, -2.42, 2.42, 11.02, 2.42, trim_stone, CORE)
    # 4 sharp corner pinnacles rising to 11.60 m (unmistakable Isengard silhouette)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, x1 = (1.55, 2.42) if sx > 0 else (-2.42, -1.55)
            z0, z1 = (1.55, 2.42) if sz > 0 else (-2.42, -1.55)
            m.box("body", x0, 11.02, z0, x1, 11.40, z1, dark_stone, MIDDLE)
            ix0, ix1 = (1.78, 2.38) if sx > 0 else (-2.38, -1.78)
            iz0, iz1 = (1.78, 2.38) if sz > 0 else (-2.38, -1.78)
            m.box("trim", ix0, 11.40, iz0, ix1, 11.60, iz1, trim_stone, FINE)
    # Central battlements on each of the 4 sides
    for s in (-1, 1):
        z0, z1 = (-2.42, -1.96) if s < 0 else (1.96, 2.42)
        m.box("body", -0.58, 11.02, z0, 0.58, 11.34, z1, dark_stone, MIDDLE)
        x0, x1 = (-2.42, -1.96) if s < 0 else (1.96, 2.42)
        m.box("body", x0, 11.02, -0.58, x1, 11.34, 0.58, dark_stone, MIDDLE)

    # Clean horizontal ashlar relief courses & iron tie-bands (FINE LOD)
    for y_band in (2.25, 6.10):
        m.box("accent", -2.62 if y_band < 4 else -2.26, y_band, -2.62 if y_band < 4 else -2.26,
              2.62 if y_band < 4 else 2.26, y_band + 0.12, 2.62 if y_band < 4 else 2.26, iron_dark, FINE)
    # Narrow defensive slits on mid-shaft sides (FINE)
    for sy in (5.35, 6.75):
        for s in (-1, 1):
            zf0, zf1 = (-2.26, -2.16) if s < 0 else (2.16, 2.26)
            m.box("accent", -0.10, sy, zf0, 0.10, sy + 0.72, zf1, deep_recess, FINE)
            xf0, xf1 = (-2.26, -2.16) if s < 0 else (2.16, 2.26)
            m.box("accent", xf0, sy, -0.10, xf1, sy + 0.72, 0.10, deep_recess, FINE)
    # Crisp dark-stone quoin courses along the lower corners (FINE)
    for qy in (1.1, 1.9, 2.7, 3.5):
        for sx in (-1, 1):
            for sz in (-1, 1):
                x0, x1 = (2.25, 2.75) if sx > 0 else (-2.75, -2.25)
                z0, z1 = (2.25, 2.75) if sz > 0 else (-2.75, -2.25)
                m.box("trim", x0, qy, z0, x1, qy + 0.34, z1, trim_stone, FINE)

    return m


def build_dark_tower() -> TowerMesh:
    """Dark Tower (space:barracks, 7642/7870-7876):
    Round slate-grey Rhudaur stone watchtower (6.8 x 11.5 x 6.8 m), weathered disrepair
    (7642), front door with small metal plaque beside it (7642), narrow high slits (7874),
    and 4 cardinal upper lookout windows (7875)."""
    m = TowerMesh(seed=7874)
    slate_grey = (0.52, 0.54, 0.57)
    slate_dark = (0.44, 0.46, 0.49)
    slate_pale = (0.58, 0.60, 0.62)
    metal_plaque = (0.34, 0.36, 0.38)
    deep_recess = (0.18, 0.19, 0.21)

    # Battered slate-grey Rhudaur stone base (r = 3.40 -> 3.10, y = 0.0..1.45)
    m.frustum("body", 0.0, 0.0, 3.40, 3.10, 0.0, 1.45, 24, slate_dark, CORE)
    # Main round grey stone shaft (r = 3.10 -> 2.95, y = 1.45..8.00)
    m.frustum("body", 0.0, 0.0, 3.10, 2.95, 1.45, 8.00, 24, slate_grey, CORE)
    # Upper lookout drum (r = 2.95 -> 3.04, y = 8.00..10.50)
    m.frustum("body", 0.0, 0.0, 2.95, 3.04, 8.00, 10.50, 24, slate_grey, CORE)

    # Weathered Rhudaur parapet ring (y = 10.50..11.05) + deck
    m.ring_wall("trim", 0.0, 0.0, 2.58, 3.10, 10.50, 11.05, 24, slate_dark, CORE)
    m.frustum("trim", 0.0, 0.0, 2.65, 2.65, 10.44, 10.58, 24, slate_dark, CORE)

    # String courses (MIDDLE)
    for y0, y1, r in ((1.40, 1.60, 3.18), (5.20, 5.40, 3.08), (7.90, 8.12, 3.08), (10.35, 10.56, 3.14)):
        m.frustum("trim", 0.0, 0.0, r, r, y0, y1, 24, slate_dark, MIDDLE)

    # 10 weathered battlements around the crown (two slightly chipped for disrepair per 7642)
    for i in range(10):
        ang = math.tau * i / 10.0
        cx, cz = 2.86 * math.cos(ang), 2.86 * math.sin(ang)
        top_y = 11.32 if i in (2, 7) else 11.50
        m.rotated_box("trim", cx, cz, ang, 11.05, top_y, 0.25, 0.44, slate_dark if i % 2 else slate_grey, MIDDLE)

    # Southern front entrance (-Z face, facing 7642) + small metal plaque beside the door (7642)
    m.box("trim", -1.02, 0.0, -3.40, -0.68, 2.60, -2.88, slate_dark, MIDDLE)
    m.box("trim", 0.68, 0.0, -3.40, 1.02, 2.60, -2.88, slate_dark, MIDDLE)
    m.box("trim", -1.06, 2.52, -3.42, 1.06, 2.92, -2.86, slate_grey, MIDDLE)
    m.box("trim", -1.08, 0.0, -3.56, 1.08, 0.14, -3.10, slate_dark, MIDDLE)
    # Small metal plaque fixed to the tower wall beside the door (7642)
    m.box("accent", 1.08, 1.40, -3.32, 1.42, 1.72, -3.14, metal_plaque, FINE)

    # 4 prominent cardinal upper lookout windows (7875: "four windows, one in each cardinal direction")
    for deg in (0, 90, 180, 270):
        ang = math.radians(deg)
        cx, cz = 3.02 * math.cos(ang), 3.02 * math.sin(ang)
        # Window recess, projecting sill, lintel, and stone jambs
        m.rotated_box("accent", cx, cz, ang, 8.65, 9.85, 0.10, 0.56, deep_recess, MIDDLE)
        m.rotated_box("trim", cx, cz, ang, 8.48, 8.66, 0.18, 0.68, slate_pale, MIDDLE)   # sill
        m.rotated_box("trim", cx, cz, ang, 9.84, 10.04, 0.18, 0.68, slate_pale, MIDDLE)  # lintel
        # Left & right jambs
        for sgn in (-1.0, 1.0):
            tx, tz = -math.sin(ang), math.cos(ang)
            jx, jz = cx + sgn * 0.60 * tx, cz + sgn * 0.60 * tz
            m.rotated_box("trim", jx, jz, ang, 8.66, 9.84, 0.15, 0.12, slate_dark, FINE)

    # Narrow slit windows high above the ground floor (7874: "narrow slit windows high above the floor")
    for deg in (0, 90, 180):
        ang = math.radians(deg)
        cx, cz = 3.04 * math.cos(ang), 3.04 * math.sin(ang)
        m.rotated_box("accent", cx, cz, ang, 3.85, 4.75, 0.08, 0.11, deep_recess, FINE)
        m.rotated_box("trim", cx, cz, ang, 3.74, 3.86, 0.12, 0.22, slate_dark, FINE)
        m.rotated_box("trim", cx, cz, ang, 4.74, 4.86, 0.12, 0.22, slate_dark, FINE)

    # Weathered Rhudaur ashlar relief blocks and rough base stones (FINE LOD)
    for course in range(5):
        cy = 1.9 + course * 1.35
        r_here = 3.10 - (cy - 1.45) / (8.00 - 1.45) * 0.15
        for i in range(10):
            ang = math.tau * (i + 0.5 * (course % 2)) / 10.0
            if cy < 3.4 and math.sin(ang) < -0.70:
                continue
            cx, cz = (r_here + 0.02) * math.cos(ang), (r_here + 0.02) * math.sin(ang)
            tone = slate_dark if (i + course) % 2 == 0 else slate_pale
            m.rotated_box("body", cx, cz, ang, cy, cy + 0.36, 0.06, 0.34, tone, FINE)
    for i in range(14):
        ang = math.tau * i / 14.0
        if math.sin(ang) < -0.80:
            continue
        cx, cz = 3.38 * math.cos(ang), 3.38 * math.sin(ang)
        m.rotated_box("body", cx, cz, ang, 0.0, 0.32, 0.14, 0.26, slate_dark, FINE)

    return m


def main() -> int:
    for name, fn in (
        ("white-tower.glb", build_white_tower),
        ("isengard-guardtower.glb", build_isengard_guardtower),
        ("dark-tower.glb", build_dark_tower),
    ):
        out = FORT_DIR / name
        fn().write_glb(out)
        print(f"wrote {out}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
