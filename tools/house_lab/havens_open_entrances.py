from __future__ import annotations

import json
import math
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GATE_GLB = ROOT / "assets/house_parts/grey_havens/gate.glb"
OUT_DIR = ROOT / "assets/house_parts/havens_open"

UV_U0, UV_U1 = 0.34, 0.74
UV_V0, UV_V1 = 0.04, 0.44


def read_gate_base() -> tuple[list[tuple[float, float, float]], list[tuple[float, float, float]], list[tuple[float, float]], list[int]]:
    raw = GATE_GLB.read_bytes()
    jlen = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + jlen].decode("utf-8"))
    body = raw[28 + jlen:]
    prim = doc["meshes"][0]["primitives"][0]
    accs = doc["accessors"]
    bvs = doc["bufferViews"]

    def read_vec(acc_idx: int, width: int) -> list[tuple[float, ...]]:
        a = accs[acc_idx]
        bv = bvs[a["bufferView"]]
        off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = bv.get("byteStride", width * 4)
        fmt = f"<{width}f"
        return [struct.unpack_from(fmt, body, off + i * stride) for i in range(a["count"])]

    a_idx = accs[prim["indices"]]
    bv_idx = bvs[a_idx["bufferView"]]
    off_idx = bv_idx.get("byteOffset", 0) + a_idx.get("byteOffset", 0)
    ctype = a_idx["componentType"]
    if ctype == 5123:
        indices = list(struct.unpack_from(f"<{a_idx['count']}H", body, off_idx))
    else:
        indices = list(struct.unpack_from(f"<{a_idx['count']}I", body, off_idx))

    positions = [(p[0], p[1], p[2]) for p in read_vec(prim["attributes"]["POSITION"], 3)]
    normals = [(n[0], n[1], n[2]) for n in read_vec(prim["attributes"]["NORMAL"], 3)]
    uvs = [(t[0], t[1]) for t in read_vec(prim["attributes"]["TEXCOORD_0"], 2)]
    return positions, normals, uvs, indices


class StoneMesh:
    def __init__(self) -> None:
        self.positions: list[tuple[float, float, float]] = []
        self.normals: list[tuple[float, float, float]] = []
        self.uvs: list[tuple[float, float]] = []
        self.indices: list[int] = []

    def _swatch_uv(self, u: float, v: float) -> tuple[float, float]:
        su = UV_U0 + (abs(u * 0.25) % 1.0) * (UV_U1 - UV_U0)
        sv = UV_V0 + (abs(v * 0.25) % 1.0) * (UV_V1 - UV_V0)
        return (su, sv)

    def add_quad(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        p2: tuple[float, float, float],
        p3: tuple[float, float, float],
    ) -> None:
        ux, uy, uz = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
        vx, vy, vz = p2[0] - p0[0], p2[1] - p0[1], p2[2] - p0[2]
        nx = uy * vz - uz * vy
        ny = uz * vx - ux * vz
        nz = ux * vy - uy * vx
        ln = math.sqrt(nx * nx + ny * ny + nz * nz)
        if ln < 1e-9:
            return
        nx, ny, nz = nx / ln, ny / ln, nz / ln
        anx, any_, anz = abs(nx), abs(ny), abs(nz)
        base = len(self.positions)
        for px, py, pz in (p0, p1, p2, p3):
            self.positions.append((px, py, pz))
            self.normals.append((nx, ny, nz))
            if any_ >= anx and any_ >= anz:
                u, v = px, pz
            elif anx >= anz:
                u, v = pz, py
            else:
                u, v = px, py
            self.uvs.append(self._swatch_uv(u, v))
        self.indices.extend((base, base + 1, base + 2, base, base + 2, base + 3))

    def add_tri(
        self,
        p0: tuple[float, float, float],
        p1: tuple[float, float, float],
        p2: tuple[float, float, float],
    ) -> None:
        ux, uy, uz = p1[0] - p0[0], p1[1] - p0[1], p1[2] - p0[2]
        vx, vy, vz = p2[0] - p0[0], p2[1] - p0[1], p2[2] - p0[2]
        nx = uy * vz - uz * vy
        ny = uz * vx - ux * vz
        nz = ux * vy - uy * vx
        ln = math.sqrt(nx * nx + ny * ny + nz * nz)
        if ln < 1e-9:
            return
        nx, ny, nz = nx / ln, ny / ln, nz / ln
        anx, any_, anz = abs(nx), abs(ny), abs(nz)
        base = len(self.positions)
        for px, py, pz in (p0, p1, p2):
            self.positions.append((px, py, pz))
            self.normals.append((nx, ny, nz))
            if any_ >= anx and any_ >= anz:
                u, v = px, pz
            elif anx >= anz:
                u, v = pz, py
            else:
                u, v = px, py
            self.uvs.append(self._swatch_uv(u, v))
        self.indices.extend((base, base + 1, base + 2))

    def box(self, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> None:
        x0, x1 = (x0, x1) if x0 < x1 else (x1, x0)
        y0, y1 = (y0, y1) if y0 < y1 else (y1, y0)
        z0, z1 = (z0, z1) if z0 < z1 else (z1, z0)
        self.add_quad((x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1))
        self.add_quad((x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0))
        self.add_quad((x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1))
        self.add_quad((x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0))
        self.add_quad((x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0))
        self.add_quad((x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1))

    def frustum_ring(
        self,
        bot: list[tuple[float, float, float]],
        top: list[tuple[float, float, float]],
    ) -> None:
        n = len(bot)
        for i in range(n):
            j = (i + 1) % n
            self.add_quad(bot[i], bot[j], top[j], top[i])
        tc = (sum(p[0] for p in top) / n, sum(p[1] for p in top) / n, sum(p[2] for p in top) / n)
        bc = (sum(p[0] for p in bot) / n, sum(p[1] for p in bot) / n, sum(p[2] for p in bot) / n)
        for i in range(n):
            j = (i + 1) % n
            self.add_tri(tc, top[i], top[j])
            self.add_tri(bc, bot[j], bot[i])

    def oct_prism(
        self,
        cx: float,
        cz: float,
        y0: float,
        y1: float,
        rx0: float,
        rz0: float,
        rx1: float,
        rz1: float,
        bv0: float,
        bv1: float,
    ) -> None:
        def ring(y: float, rx: float, rz: float, bv: float) -> list[tuple[float, float, float]]:
            bx = max(rx - bv, 0.0)
            bz = max(rz - bv, 0.0)
            return [
                (cx - bx, y, cz + rz),
                (cx + bx, y, cz + rz),
                (cx + rx, y, cz + bz),
                (cx + rx, y, cz - bz),
                (cx + bx, y, cz - rz),
                (cx - bx, y, cz - rz),
                (cx - rx, y, cz - bz),
                (cx - rx, y, cz + bz),
            ]

        self.frustum_ring(ring(y0, rx0, rz0, bv0), ring(y1, rx1, rz1, bv1))

    def branch_strut(
        self,
        x0: float,
        y0: float,
        x1: float,
        y1: float,
        thick: float,
        z0: float,
        z1: float,
    ) -> None:
        dx, dy = x1 - x0, y1 - y0
        ln = math.hypot(dx, dy)
        nx, ny = -dy / ln * (thick * 0.5), dx / ln * (thick * 0.5)
        if ny < 0.0:
            nx, ny = -nx, -ny
        c0 = (x0 - nx, y0 - ny)
        c1 = (x1 - nx, y1 - ny)
        c2 = (x1 + nx, y1 + ny)
        c3 = (x0 + nx, y0 + ny)
        front = [(x, y, z1) for x, y in (c0, c1, c2, c3)]
        back = [(x, y, z0) for x, y in (c0, c1, c2, c3)]
        if (c1[0] - c0[0]) * (c2[1] - c0[1]) - (c1[1] - c0[1]) * (c2[0] - c0[0]) < 0.0:
            front.reverse()
            back.reverse()
        self.frustum_ring(back, front)


def build_temple_additions() -> StoneMesh:
    m = StoneMesh()
    for sx in (-1.0, 1.0):
        cx = sx * 1.06
        for sz in (-1.0, 1.0):
            cz_base = sz * 0.67
            m.oct_prism(cx, cz_base, 0.002, 0.24, 0.19, 0.14, 0.175, 0.13, 0.03, 0.025)
            m.oct_prism(cx, cz_base, 0.238, 0.42, 0.165, 0.12, 0.14, 0.105, 0.025, 0.02)
            m.oct_prism(cx, cz_base, 0.418, 2.18, 0.135, 0.10, 0.13, 0.095, 0.025, 0.025)
            for rib in (-0.065, 0.0, 0.065):
                z_lo, z_hi = sorted((sz * 0.755, sz * 0.785))
                m.box(cx + rib - 0.016, cx + rib + 0.016, 0.46, 2.14, z_lo, z_hi)
            m.oct_prism(cx, cz_base, 2.178, 2.26, 0.155, 0.115, 0.155, 0.115, 0.025, 0.025)
            m.oct_prism(cx, cz_base, 2.258, 2.46, 0.145, 0.11, 0.195, 0.145, 0.025, 0.03)
            m.oct_prism(cx, cz_base, 2.458, 2.54, 0.205, 0.15, 0.195, 0.145, 0.03, 0.028)
            z_c0, z_c1 = sorted((sz * 0.788, sz * 0.840))
            z_f0, z_f1 = sorted((sz * 0.778, sz * 0.826))
            m.branch_strut(cx, 2.28, cx, 2.66, 0.042, z_c0, z_c1)
            m.branch_strut(cx - sx * 0.025, 2.30, cx - sx * 0.14, 2.62, 0.036, z_f0, z_f1)
            m.branch_strut(cx + sx * 0.025, 2.30, cx + sx * 0.14, 2.60, 0.036, z_f0, z_f1)
    for sz in (-1.0, 1.0):
        z_lo, z_hi = sorted((sz * 0.69, sz * 0.80))
        m.oct_prism(0.0, (z_lo + z_hi) * 0.5, 3.66, 3.88, 0.13, 0.055, 0.095, 0.05, 0.025, 0.02)
        m.oct_prism(0.0, (z_lo + z_hi) * 0.5, 3.876, 4.08, 0.09, 0.048, 0.035, 0.03, 0.02, 0.01)
    return m


def build_library_additions() -> StoneMesh:
    m = StoneMesh()
    for sx in (-1.0, 1.0):
        cx = sx * 1.18
        for sz in (-1.0, 1.0):
            cz = sz * 0.74
            m.oct_prism(cx, cz, 0.002, 0.26, 0.29, 0.20, 0.27, 0.19, 0.04, 0.035)
            m.oct_prism(cx, cz, 0.258, 0.46, 0.255, 0.18, 0.23, 0.165, 0.035, 0.03)
            m.oct_prism(cx, cz, 0.458, 3.18, 0.215, 0.155, 0.205, 0.15, 0.04, 0.04)
            for rib in (-0.095, 0.0, 0.095):
                z_lo, z_hi = sorted((sz * 0.88, sz * 0.915))
                m.box(cx + rib - 0.022, cx + rib + 0.022, 0.52, 3.12, z_lo, z_hi)
            m.oct_prism(cx, cz, 3.178, 3.28, 0.235, 0.17, 0.235, 0.17, 0.035, 0.035)
            m.oct_prism(cx, cz, 3.278, 3.50, 0.225, 0.165, 0.285, 0.20, 0.035, 0.04)
            m.oct_prism(cx, cz, 3.498, 3.62, 0.30, 0.21, 0.29, 0.205, 0.04, 0.035)
    for sz in (-1.0, 1.0):
        z_a, z_b = sorted((sz * 0.60, sz * 0.85))
        m.box(-1.52, 1.52, 3.616, 3.82, z_a, z_b)
        z_c, z_d = sorted((sz * 0.595, sz * 0.90))
        m.box(-1.58, 1.58, 3.816, 4.04, z_c, z_d)
        for sx in (-1.0, 1.0):
            z_e, z_f = sorted((sz * 0.84, sz * 0.91))
            m.box(sx * 1.18 - 0.18, sx * 1.18 + 0.18, 3.64, 3.80, z_e, z_f)
        z_k0, z_k1 = sorted((sz * 0.84, sz * 0.91))
        m.box(-0.16, 0.16, 3.63, 3.812, z_k0, z_k1)
    return m


def write_merged_glb(additions: StoneMesh, name: str, out_path: Path) -> tuple[int, int]:
    pos, nrm, uv, idx = read_gate_base()
    base_tris = len(idx) // 3
    offset = len(pos)
    pos.extend(additions.positions)
    nrm.extend(additions.normals)
    uv.extend(additions.uvs)
    idx.extend(i + offset for i in additions.indices)
    total_tris = len(idx) // 3

    pos_raw = b"".join(struct.pack("<3f", *p) for p in pos)
    nrm_raw = b"".join(struct.pack("<3f", *n) for n in nrm)
    uv_raw = b"".join(struct.pack("<2f", *t) for t in uv)
    idx_raw = b"".join(struct.pack("<H", i) for i in idx)

    chunks: list[bytes] = []
    bvs: list[dict] = []

    def push(raw: bytes, target: int) -> int:
        byte_off = sum(len(c) for c in chunks)
        pad = (-len(raw)) % 4
        chunks.append(raw + b"\x00" * pad)
        bv_idx = len(bvs)
        bvs.append({"buffer": 0, "byteOffset": byte_off, "byteLength": len(raw), "target": target})
        return bv_idx

    pos_bv = push(pos_raw, 34962)
    nrm_bv = push(nrm_raw, 34962)
    uv_bv = push(uv_raw, 34962)
    idx_bv = push(idx_raw, 34963)
    body = b"".join(chunks)

    mins = [min(p[k] for p in pos) for k in range(3)]
    maxs = [max(p[k] for p in pos) for k in range(3)]
    doc = {
        "asset": {"version": "2.0", "generator": "Indemma havens_open_entrances"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"name": name, "mesh": 0}],
        "meshes": [{
            "name": name,
            "primitives": [{
                "attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2},
                "indices": 3,
                "material": 0,
            }],
        }],
        "materials": [{
            "name": "stone",
            "doubleSided": True,
            "pbrMetallicRoughness": {
                "baseColorFactor": [0.92, 0.92, 0.90, 1.0],
                "roughnessFactor": 0.8,
                "metallicFactor": 0.0,
            },
        }],
        "bufferViews": bvs,
        "accessors": [
            {
                "bufferView": pos_bv,
                "componentType": 5126,
                "count": len(pos),
                "type": "VEC3",
                "min": [round(v, 5) for v in mins],
                "max": [round(v, 5) for v in maxs],
            },
            {"bufferView": nrm_bv, "componentType": 5126, "count": len(nrm), "type": "VEC3"},
            {"bufferView": uv_bv, "componentType": 5126, "count": len(uv), "type": "VEC2"},
            {"bufferView": idx_bv, "componentType": 5123, "count": len(idx), "type": "SCALAR"},
        ],
        "buffers": [{"byteLength": len(body)}],
    }
    j = json.dumps(doc, separators=(",", ":")).encode("utf-8")
    j += b" " * ((-len(j)) % 4)
    total = 12 + 8 + len(j) + 8 + len(body)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_bytes(
        struct.pack("<4sII", b"glTF", 2, total)
        + struct.pack("<II", len(j), 0x4E4F534A)
        + j
        + struct.pack("<II", len(body), 0x004E4942)
        + body
    )
    return base_tris, total_tris


def main() -> None:
    tb, tt = write_merged_glb(build_temple_additions(), "temple-open-entrance", OUT_DIR / "temple-open-entrance.glb")
    lb, lt = write_merged_glb(build_library_additions(), "library-open-entrance", OUT_DIR / "library-open-entrance.glb")
    print(f"temple-open-entrance.glb: {tt} tris (base {tb} + {tt - tb})")
    print(f"library-open-entrance.glb: {lt} tris (base {lb} + {lt - lb})")


if __name__ == "__main__":
    main()
