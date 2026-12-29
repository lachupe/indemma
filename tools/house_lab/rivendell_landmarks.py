from __future__ import annotations

import hashlib
import json
import math
import struct
from collections.abc import Callable
from pathlib import Path

import numpy as np

STAND_IN_STEP = 0.0001
ROOT = Path(__file__).resolve().parents[2]


def srgb_hex(code: str) -> np.ndarray:
    c = code.lstrip("#")
    vals = []
    for i in (0, 2, 4):
        s = int(c[i:i + 2], 16) / 255.0
        lin = s / 12.92 if s <= 0.04045 else ((s + 0.055) / 1.055) ** 2.4
        vals.append(lin)
    return np.array(vals, dtype=np.float64)


def _signed_area_2d(pts: list[tuple[float, float]]) -> float:
    total = 0.0
    n = len(pts)
    for i in range(n):
        x0, y0 = pts[i]
        x1, y1 = pts[(i + 1) % n]
        total += x0 * y1 - x1 * y0
    return 0.5 * total


def _cross_2d(a: tuple[float, float], b: tuple[float, float], c: tuple[float, float]) -> float:
    return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])


def _point_in_tri_2d(
    p: tuple[float, float],
    a: tuple[float, float],
    b: tuple[float, float],
    c: tuple[float, float],
) -> bool:
    c1 = _cross_2d(a, b, p)
    c2 = _cross_2d(b, c, p)
    c3 = _cross_2d(c, a, p)
    return c1 >= -1e-9 and c2 >= -1e-9 and c3 >= -1e-9


def ear_clip_2d(poly: list[tuple[float, float]]) -> list[tuple[int, int, int]]:
    n = len(poly)
    if n < 3:
        return []
    verts = list(range(n))
    tris: list[tuple[int, int, int]] = []
    guard = 0
    while len(verts) > 3 and guard < n * n + 8:
        guard += 1
        clipped = False
        m = len(verts)
        for i in range(m):
            i0 = verts[(i - 1) % m]
            i1 = verts[i]
            i2 = verts[(i + 1) % m]
            a, b, c = poly[i0], poly[i1], poly[i2]
            if _cross_2d(a, b, c) <= 1e-10:
                continue
            inside = False
            for j in verts:
                if j in (i0, i1, i2):
                    continue
                if _point_in_tri_2d(poly[j], a, b, c):
                    inside = True
                    break
            if not inside:
                tris.append((i0, i1, i2))
                verts.pop(i)
                clipped = True
                break
        if not clipped:
            break
    if len(verts) == 3:
        tris.append((verts[0], verts[1], verts[2]))
    return tris


def _clean_poly_2d(poly: list[tuple[float, float]]) -> list[tuple[float, float]]:
    out: list[tuple[float, float]] = []
    for p in poly:
        if not out or math.hypot(p[0] - out[-1][0], p[1] - out[-1][1]) > 1e-6:
            out.append((float(p[0]), float(p[1])))
    if len(out) > 1 and math.hypot(out[0][0] - out[-1][0], out[0][1] - out[-1][1]) <= 1e-6:
        out.pop()
    if _signed_area_2d(out) < 0.0:
        out.reverse()
    return out


class WatertightMesh:
    def __init__(self) -> None:
        self.verts: list[tuple[float, float, float]] = []
        self.norms: list[tuple[float, float, float]] = []
        self.uvs: list[tuple[float, float]] = []
        self.cols: list[tuple[float, float, float, float]] = []
        self.indices: list[int] = []

    def _emit_tri(
        self,
        p0: np.ndarray,
        p1: np.ndarray,
        p2: np.ndarray,
        col: np.ndarray,
        uv0: tuple[float, float] | None = None,
        uv1: tuple[float, float] | None = None,
        uv2: tuple[float, float] | None = None,
    ) -> None:
        cross = np.cross(p1 - p0, p2 - p0)
        length = float(np.linalg.norm(cross))
        if length < 1e-10:
            return
        n = cross / length
        cc = np.clip(col, 0.0, 1.0)
        color = (float(cc[0]), float(cc[1]), float(cc[2]), 1.0)
        normal = (float(n[0]), float(n[1]), float(n[2]))
        base = len(self.verts)
        defaults = (
            (0.0, 0.0) if uv0 is None else uv0,
            (1.0, 0.0) if uv1 is None else uv1,
            (0.5, 1.0) if uv2 is None else uv2,
        )
        for p, uv in zip((p0, p1, p2), defaults, strict=True):
            self.verts.append((float(p[0]), float(p[1]), float(p[2])))
            self.norms.append(normal)
            self.uvs.append((float(max(0.0, min(1.0, uv[0]))), float(max(0.0, min(1.0, uv[1])))))
            self.cols.append(color)
        self.indices.extend((base, base + 1, base + 2))

    def add_solid(self, tris: list[tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]]) -> None:
        if not tris:
            return
        vol6 = 0.0
        for p0, p1, p2, _ in tris:
            vol6 += float(np.dot(p0, np.cross(p1, p2)))
        flip = vol6 < 0.0
        for p0, p1, p2, col in tris:
            if flip:
                self._emit_tri(p0, p2, p1, col)
            else:
                self._emit_tri(p0, p1, p2, col)

    def add_box(
        self,
        x0: float,
        y0: float,
        z0: float,
        x1: float,
        y1: float,
        z1: float,
        col: np.ndarray,
        top_col: np.ndarray | None = None,
        bottom_col: np.ndarray | None = None,
    ) -> None:
        if x1 <= x0 + 1e-6 or y1 <= y0 + 1e-6 or z1 <= z0 + 1e-6:
            return
        tc = col if top_col is None else top_col
        bc = col * 0.82 if bottom_col is None else bottom_col
        sc = col * 0.94
        p000 = np.array([x0, y0, z0], dtype=np.float64)
        p100 = np.array([x1, y0, z0], dtype=np.float64)
        p101 = np.array([x1, y0, z1], dtype=np.float64)
        p001 = np.array([x0, y0, z1], dtype=np.float64)
        p010 = np.array([x0, y1, z0], dtype=np.float64)
        p110 = np.array([x1, y1, z0], dtype=np.float64)
        p111 = np.array([x1, y1, z1], dtype=np.float64)
        p011 = np.array([x0, y1, z1], dtype=np.float64)
        tris = [
            (p011, p111, p110, tc),
            (p011, p110, p010, tc),
            (p000, p100, p101, bc),
            (p000, p101, p001, bc),
            (p001, p101, p111, col),
            (p001, p111, p011, col),
            (p100, p000, p010, col),
            (p100, p010, p110, col),
            (p101, p100, p110, sc),
            (p101, p110, p111, sc),
            (p000, p001, p011, sc),
            (p000, p011, p010, sc),
        ]
        self.add_solid(tris)

    def add_prism(
        self,
        ring_xz: list[tuple[float, float]],
        y0: float,
        y1: float,
        side_col: np.ndarray,
        top_col: np.ndarray | None = None,
        bottom_col: np.ndarray | None = None,
    ) -> None:
        if y1 <= y0 + 1e-6 or len(ring_xz) < 3:
            return
        poly = _clean_poly_2d(ring_xz)
        if len(poly) < 3:
            return
        cap_tris = ear_clip_2d(poly)
        tc = side_col if top_col is None else top_col
        bc = side_col * 0.82 if bottom_col is None else bottom_col
        bot = [np.array([x, y0, z], dtype=np.float64) for x, z in poly]
        top = [np.array([x, y1, z], dtype=np.float64) for x, z in poly]
        tris: list[tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]] = []
        n = len(poly)
        for i in range(n):
            j = (i + 1) % n
            shade = 0.92 + 0.08 * math.cos(2.0 * math.pi * i / n)
            sc = side_col * shade
            tris.append((bot[i], top[i], top[j], sc))
            tris.append((bot[i], top[j], bot[j], sc))
        for i0, i1, i2 in cap_tris:
            tris.append((bot[i0], bot[i1], bot[i2], bc))
            tris.append((top[i0], top[i2], top[i1], tc))
        self.add_solid(tris)

    def add_extruded_xy(
        self,
        poly_xy: list[tuple[float, float]],
        z0: float,
        z1: float,
        col: np.ndarray,
        side_col: np.ndarray | None = None,
    ) -> None:
        if z1 <= z0 + 1e-6 or len(poly_xy) < 3:
            return
        poly = _clean_poly_2d(poly_xy)
        if len(poly) < 3:
            return
        cap_tris = ear_clip_2d(poly)
        sc = col * 0.92 if side_col is None else side_col
        front = [np.array([x, y, z1], dtype=np.float64) for x, y in poly]
        back = [np.array([x, y, z0], dtype=np.float64) for x, y in poly]
        tris: list[tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]] = []
        n = len(poly)
        for i in range(n):
            j = (i + 1) % n
            tris.append((back[i], front[j], front[i], sc))
            tris.append((back[i], back[j], front[j], sc))
        for i0, i1, i2 in cap_tris:
            tris.append((front[i0], front[i1], front[i2], col))
            tris.append((back[i0], back[i2], back[i1], col * 0.96))
        self.add_solid(tris)

    def add_extruded_zy(
        self,
        poly_zy: list[tuple[float, float]],
        x0: float,
        x1: float,
        col: np.ndarray,
        side_col: np.ndarray | None = None,
    ) -> None:
        if x1 <= x0 + 1e-6 or len(poly_zy) < 3:
            return
        poly = _clean_poly_2d(poly_zy)
        if len(poly) < 3:
            return
        cap_tris = ear_clip_2d(poly)
        sc = col * 0.92 if side_col is None else side_col
        pos_x = [np.array([x1, y, z], dtype=np.float64) for z, y in poly]
        neg_x = [np.array([x0, y, z], dtype=np.float64) for z, y in poly]
        tris: list[tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]] = []
        n = len(poly)
        for i in range(n):
            j = (i + 1) % n
            tris.append((neg_x[i], pos_x[j], neg_x[j], sc))
            tris.append((neg_x[i], pos_x[i], pos_x[j], sc))
        for i0, i1, i2 in cap_tris:
            tris.append((pos_x[i0], pos_x[i2], pos_x[i1], col))
            tris.append((neg_x[i0], neg_x[i1], neg_x[i2], col * 0.96))
        self.add_solid(tris)

    def add_loft(
        self,
        rings: list[list[np.ndarray]],
        col_fn: Callable[[int, int], np.ndarray],
        closed_caps: bool = True,
    ) -> None:
        if len(rings) < 2 or len(rings[0]) < 3:
            return
        m = len(rings[0])
        tris: list[tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]] = []
        for s in range(len(rings) - 1):
            r0 = rings[s]
            r1 = rings[s + 1]
            for i in range(m):
                j = (i + 1) % m
                col = col_fn(s, i)
                tris.append((r0[i], r0[j], r1[j], col))
                tris.append((r0[i], r1[j], r1[i], col))
        if closed_caps:
            first = rings[0]
            last = rings[-1]
            c_first = sum(first) / float(m)
            c_last = sum(last) / float(m)
            col_start = col_fn(0, 0) * 0.9
            col_end = col_fn(len(rings) - 2, 0) * 0.9
            for i in range(m):
                j = (i + 1) % m
                tris.append((c_first, first[j], first[i], col_start))
                tris.append((c_last, last[i], last[j], col_end))
        self.add_solid(tris)

    def add_tube(
        self,
        points: list[np.ndarray],
        radii: list[float],
        sides: int,
        col_fn: Callable[[int, int], np.ndarray],
        up_hint: np.ndarray | None = None,
    ) -> None:
        if len(points) < 2:
            return
        hint = np.array([0.0, 1.0, 0.0], dtype=np.float64) if up_hint is None else up_hint
        rings: list[list[np.ndarray]] = []
        prev_u: np.ndarray | None = None
        for idx, pt in enumerate(points):
            if idx == 0:
                tangent = points[1] - points[0]
            elif idx == len(points) - 1:
                tangent = points[-1] - points[-2]
            else:
                tangent = points[idx + 1] - points[idx - 1]
            tlen = float(np.linalg.norm(tangent))
            t = np.array([0.0, 1.0, 0.0]) if tlen < 1e-8 else tangent / tlen
            if prev_u is None:
                ref = hint if abs(float(np.dot(t, hint))) < 0.92 else np.array([1.0, 0.0, 0.0])
                u = np.cross(t, ref)
                u = u / max(float(np.linalg.norm(u)), 1e-8)
            else:
                u = prev_u - t * float(np.dot(prev_u, t))
                ulen = float(np.linalg.norm(u))
                if ulen < 1e-8:
                    ref = hint if abs(float(np.dot(t, hint))) < 0.92 else np.array([1.0, 0.0, 0.0])
                    u = np.cross(t, ref)
                    u = u / max(float(np.linalg.norm(u)), 1e-8)
                else:
                    u = u / ulen
            v = np.cross(t, u)
            prev_u = u
            r = radii[idx]
            ring: list[np.ndarray] = []
            for k in range(sides):
                ang = 2.0 * math.pi * k / sides
                ring.append(pt + (u * math.cos(ang) + v * math.sin(ang)) * r)
            rings.append(ring)
        self.add_loft(rings, col_fn, closed_caps=True)

    def add_octa_cluster(
        self,
        centre: np.ndarray,
        rx: float,
        ry: float,
        rz: float,
        col: np.ndarray,
        yaw: float = 0.0,
        pitch: float = 0.0,
    ) -> None:
        cy, sy = math.cos(yaw), math.sin(yaw)
        cp, sp = math.cos(pitch), math.sin(pitch)

        def xform(x: float, y: float, z: float) -> np.ndarray:
            x1 = x * rx
            y1 = y * ry
            z1 = z * rz
            y2 = y1 * cp - z1 * sp
            z2 = y1 * sp + z1 * cp
            x3 = x1 * cy + z2 * sy
            z3 = -x1 * sy + z2 * cy
            return centre + np.array([x3, y2, z3], dtype=np.float64)

        top = xform(0.0, 1.0, 0.0)
        bot = xform(0.0, -1.0, 0.0)
        eq = [
            xform(1.0, 0.0, 0.0),
            xform(0.0, 0.0, -1.0),
            xform(-1.0, 0.0, 0.0),
            xform(0.0, 0.0, 1.0),
        ]
        tris: list[tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]] = []
        for i in range(4):
            j = (i + 1) % 4
            shade = 0.94 + 0.08 * (i % 2)
            tris.append((eq[i], eq[j], top, col * shade))
            tris.append((eq[j], eq[i], bot, col * (0.8 * shade)))
        self.add_solid(tris)


def regular_ring(cx: float, cz: float, radius: float, sides: int, phase: float = 0.0) -> list[tuple[float, float]]:
    return [
        (cx + radius * math.cos(phase + 2.0 * math.pi * i / sides), cz + radius * math.sin(phase + 2.0 * math.pi * i / sides))
        for i in range(sides)
    ]


def write_glb(path: Path, mesh: WatertightMesh, name: str, generator: str, roughness: float = 0.88) -> dict:
    verts = np.array(mesh.verts, dtype="<f4")
    norms = np.array(mesh.norms, dtype="<f4")
    uvs = np.array(mesh.uvs, dtype="<f4")
    cols = np.array(mesh.cols, dtype="<f4")
    idx_dtype = "<u2" if len(verts) < 65535 else "<u4"
    idx_comp = 5123 if idx_dtype == "<u2" else 5125
    indices = np.array(mesh.indices, dtype=idx_dtype)

    v_bytes = verts.tobytes()
    n_bytes = norms.tobytes()
    t_bytes = uvs.tobytes()
    c_bytes = cols.tobytes()
    i_bytes = indices.tobytes()

    def pad4(b: bytes, fill: bytes = b"\x00") -> bytes:
        rem = len(b) % 4
        return b if rem == 0 else b + fill * (4 - rem)

    off_v = 0
    off_n = off_v + len(v_bytes)
    off_t = off_n + len(n_bytes)
    off_c = off_t + len(t_bytes)
    off_i = off_c + len(c_bytes)
    blob = pad4(v_bytes + n_bytes + t_bytes + c_bytes + i_bytes)

    vmin = [float(x) for x in verts.min(axis=0)]
    vmax = [float(x) for x in verts.max(axis=0)]

    gltf = {
        "asset": {
            "version": "2.0",
            "generator": generator,
        },
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0, "name": name}],
        "materials": [
            {
                "name": name,
                "pbrMetallicRoughness": {
                    "baseColorFactor": [1.0, 1.0, 1.0, 1.0],
                    "metallicFactor": 0.0,
                    "roughnessFactor": roughness,
                },
            }
        ],
        "meshes": [
            {
                "name": name,
                "primitives": [
                    {
                        "attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2, "COLOR_0": 3},
                        "indices": 4,
                        "material": 0,
                    }
                ],
            }
        ],
        "buffers": [{"byteLength": len(blob)}],
        "bufferViews": [
            {"buffer": 0, "byteOffset": off_v, "byteLength": len(v_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_n, "byteLength": len(n_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_t, "byteLength": len(t_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_c, "byteLength": len(c_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": off_i, "byteLength": len(i_bytes), "target": 34963},
        ],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": len(verts), "type": "VEC3", "min": vmin, "max": vmax},
            {"bufferView": 1, "componentType": 5126, "count": len(norms), "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": len(uvs), "type": "VEC2"},
            {"bufferView": 3, "componentType": 5126, "count": len(cols), "type": "VEC4"},
            {"bufferView": 4, "componentType": idx_comp, "count": len(indices), "type": "SCALAR"},
        ],
    }

    json_bytes = pad4(json.dumps(gltf, separators=(",", ":"), sort_keys=True).encode("utf-8"), b" ")
    total_len = 12 + 8 + len(json_bytes) + 8 + len(blob)
    header = struct.pack("<III", 0x46546C67, 2, total_len)
    chunk_json = struct.pack("<II", len(json_bytes), 0x4E4F534A) + json_bytes
    chunk_bin = struct.pack("<II", len(blob), 0x004E4942) + blob
    data = header + chunk_json + chunk_bin
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)

    vsize = [vmax[i] - vmin[i] for i in range(3)]
    return {
        "min": vmin,
        "max": vmax,
        "size": vsize,
        "triangles": len(indices) // 3,
        "sha256_16": hashlib.sha256(data).hexdigest()[:16],
    }


STAND_BODY = 0.3
STAND_LOW = 0.25
STAND_HIGH = 1.5
STAND_UNDER = 0.6
STAND_TOO_WIDE = 14.0
FLOOR_CLEAR_REACH = 0.022
FLOOR_CLEAR_UP = 0.98
FLOOR_CLEAR_GRAIN = 0.0001
EXACT_PIECE_KEYS = ("dx", "dy", "dz", "yaw", "roll", "height", "tallest", "width", "stretch", "centred")


def _snap(value: float, grain: float) -> float:
    return round(value / grain) * grain


def floor_clear_lift_for_mesh(mesh_surfaces: list[dict]) -> float:
    tops: set[float] = set()
    for surface in mesh_surfaces:
        verts = surface["vertices"]
        for i0, i1, i2 in surface["triangles"]:
            a = np.array([_snap(float(v), FLOOR_CLEAR_GRAIN) for v in verts[i0]], dtype=np.float64)
            b = np.array([_snap(float(v), FLOOR_CLEAR_GRAIN) for v in verts[i1]], dtype=np.float64)
            c = np.array([_snap(float(v), FLOOR_CLEAR_GRAIN) for v in verts[i2]], dtype=np.float64)
            normal = np.cross(b - a, c - a)
            length = float(np.linalg.norm(normal))
            if length < 1e-12 or float(normal[1]) / length < FLOOR_CLEAR_UP:
                continue
            tops.add(_snap(max(float(a[1]), float(b[1]), float(c[1])), FLOOR_CLEAR_GRAIN))
    sorted_tops = sorted(tops)
    if not sorted_tops:
        return 0.0
    tries = [0.0]
    for height in sorted_tops:
        if FLOOR_CLEAR_REACH - height > 0.0:
            tries.append(FLOOR_CLEAR_REACH - height)
    tries.sort()
    for lift in tries:
        clear = True
        for height in sorted_tops:
            if -FLOOR_CLEAR_REACH - lift + 1e-6 < height < FLOOR_CLEAR_REACH - lift - 1e-6:
                clear = False
                break
        if clear:
            return float(lift)
    return float(tries[-1])


def _effective_piece_cfg(item: dict, index: int, rules_kinds: dict) -> dict:
    kind = str(item["prop"]).split(":", 1)[0]
    own = rules_kinds.get(kind, {}).get("pieces", [])
    cfg: dict = {}
    if index < len(own) and isinstance(own[index], dict):
        for key in EXACT_PIECE_KEYS:
            if key in own[index]:
                cfg[key] = own[index][key]
    return cfg


def exact_item_piece_scales(item: dict, rules_kinds: dict, imported_pieces: dict) -> list[float]:
    scales: list[float] = []
    for index, name in enumerate(item["pieces"]):
        cfg = _effective_piece_cfg(item, index, rules_kinds)
        entry = imported_pieces[name]
        native_h = float(entry.get("height", 0.0))
        native_w = float(entry.get("width", 0.0))
        drawn = float(entry.get("drawn", 0.0))
        scale = 1.0
        if drawn > 0.0 and native_h > 0.0:
            scale = drawn / native_h
        elif "height" in cfg and native_h > 0.0:
            scale = float(cfg["height"]) / native_h
        elif "width" in cfg and native_w > 0.0:
            scale = float(cfg["width"]) / native_w
        if "tallest" in cfg and native_h > 0.0:
            scale = min(scale, float(cfg["tallest"]) / native_h)
        scales.append(scale)
    return scales


def exact_item_world_aabbs(
    item: dict,
    dims: list[float],
    piece_bounds: dict[str, tuple[np.ndarray, np.ndarray]],
    rules_kinds: dict,
    imported_pieces: dict,
    holder_y: float = 0.0,
) -> list[tuple[str, np.ndarray, np.ndarray]]:
    scales = exact_item_piece_scales(item, rules_kinds, imported_pieces)
    child_boxes: list[tuple[str, np.ndarray, np.ndarray]] = []
    extent_lo: np.ndarray | None = None
    extent_hi: np.ndarray | None = None
    for index, name in enumerate(item["pieces"]):
        cfg = _effective_piece_cfg(item, index, rules_kinds)
        lo, hi = piece_bounds[name]
        scale = scales[index]
        stretch = float(cfg.get("stretch", 1.0))
        base = float(imported_pieces[name].get("base", 0.0))
        dx = float(cfg.get("dx", 0.0))
        dy = float(cfg.get("dy", 0.0))
        dz = float(cfg.get("dz", 0.0))
        piece_yaw = float(cfg.get("yaw", 0.0))
        pc, ps = math.cos(piece_yaw), math.sin(piece_yaw)
        corners = []
        for x in (float(lo[0]), float(hi[0])):
            for y in (float(lo[1]), float(hi[1])):
                for z in (float(lo[2]), float(hi[2])):
                    lx = x * scale * stretch
                    ly = y * scale - base * scale
                    lz = z * scale
                    corners.append((pc * lx + ps * lz + dx, ly + dy, -ps * lx + pc * lz + dz))
        arr = np.array(corners, dtype=np.float64)
        clo = arr.min(axis=0)
        chi = arr.max(axis=0)
        child_boxes.append((name, clo, chi))
        extent_lo = clo if extent_lo is None else np.minimum(extent_lo, clo)
        extent_hi = chi if extent_hi is None else np.maximum(extent_hi, chi)
    if extent_lo is None or extent_hi is None:
        return []
    extent_h = float(extent_hi[1] - extent_lo[1])
    if extent_h <= 0.0:
        return []
    holder_scale = float(item["height"]) / extent_h
    room_scale = min(1.0, math.sqrt(float(dims[0]) * float(dims[1])))
    rendered_scale = holder_scale * room_scale
    yaw = math.radians(180.0 - float(item["facing"]))
    c, s = math.cos(yaw), math.sin(yaw)
    tx = float(item["at"][0]) * float(dims[0])
    tz = -float(item["at"][1]) * float(dims[1])
    shift_y = float(extent_lo[1])
    out: list[tuple[str, np.ndarray, np.ndarray]] = []
    for name, clo, chi in child_boxes:
        corners = []
        for x in (float(clo[0]), float(chi[0])):
            for y in (float(clo[1]), float(chi[1])):
                for z in (float(clo[2]), float(chi[2])):
                    rx = (c * x + s * z) * rendered_scale
                    ry = (y - shift_y) * rendered_scale + holder_y
                    rz = (-s * x + c * z) * rendered_scale
                    corners.append((tx + rx, ry, tz + rz))
        arr = np.array(corners, dtype=np.float64)
        wmin = arr.min(axis=0)
        wmax = arr.max(axis=0)
        if float(wmax[0] - wmin[0]) < STAND_TOO_WIDE or float(wmax[2] - wmin[2]) < STAND_TOO_WIDE:
            out.append((name, wmin, wmax))
    return out


def stand_clear_is_free(boxes: list[tuple[str, np.ndarray, np.ndarray]], point: tuple[float, float, float]) -> bool:
    px, py, pz = float(point[0]), float(point[1]), float(point[2])
    for _name, bmin, bmax in boxes:
        if float(bmin[1]) > py + STAND_HIGH or float(bmax[1]) < py + STAND_LOW or float(bmin[1]) < py - STAND_UNDER:
            continue
        if (
            px > float(bmin[0]) - STAND_BODY
            and px < float(bmax[0]) + STAND_BODY
            and pz > float(bmin[2]) - STAND_BODY
            and pz < float(bmax[2]) + STAND_BODY
        ):
            return False
    return True


def snapped(value: float) -> float:
    return round(math.floor(value / STAND_IN_STEP + 0.5) * STAND_IN_STEP, 4) + 0.0


def model_stand_in_row(path: Path, shape: str) -> list:
    data = path.read_bytes()
    length = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + length])
    begin = size = None
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            box = doc["accessors"][primitive["attributes"]["POSITION"]]
            low = np.array(box["min"], np.float32)
            extent = np.array(box["max"], np.float32) - low
            if begin is None:
                begin, size = low, extent
                continue
            end = np.maximum(begin + size, low + extent)
            begin = np.minimum(begin, low)
            size = end - begin
    return [shape, [snapped(float(v)) for v in begin], [snapped(float(v)) for v in size], hashlib.sha256(data).hexdigest()[:16]]
