from __future__ import annotations

import json
import math
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/house_parts/barn_stalls/timber-stall-bay.glb"

STALL_DEPTH = 3.65
HALF_X = STALL_DEPTH * 0.5
POST_XS = (-1.64, 0.0, 1.66)
SURFACES = (
    ("timber", (0.376, 0.267, 0.192, 1.0), 0.90, 0.0),
    ("oak", (0.596, 0.443, 0.306, 1.0), 0.85, 0.0),
    ("stone", (0.612, 0.584, 0.537, 1.0), 0.95, 0.0),
    ("wrought_iron", (0.227, 0.216, 0.204, 1.0), 0.62, 0.3),
)


class MeshPart:
    def __init__(self) -> None:
        self.positions: list[tuple[float, float, float]] = []
        self.normals: list[tuple[float, float, float]] = []
        self.uvs: list[tuple[float, float]] = []
        self.indices: list[int] = []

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
            self.uvs.append((u, v))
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
            self.uvs.append((u, v))
        self.indices.extend((base, base + 1, base + 2))

    def box(self, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> None:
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
        cap_bot: bool = True,
        cap_top: bool = True,
    ) -> None:
        n = len(bot)
        for i in range(n):
            j = (i + 1) % n
            self.add_quad(bot[i], bot[j], top[j], top[i])
        if cap_top:
            cx = sum(p[0] for p in top) / n
            cy = sum(p[1] for p in top) / n
            cz = sum(p[2] for p in top) / n
            c = (cx, cy, cz)
            for i in range(n):
                j = (i + 1) % n
                self.add_tri(c, top[i], top[j])
        if cap_bot:
            cx = sum(p[0] for p in bot) / n
            cy = sum(p[1] for p in bot) / n
            cz = sum(p[2] for p in bot) / n
            c = (cx, cy, cz)
            for i in range(n):
                j = (i + 1) % n
                self.add_tri(c, bot[j], bot[i])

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
        bevel0: float,
        bevel1: float,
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

        self.frustum_ring(ring(y0, rx0, rz0, bevel0), ring(y1, rx1, rz1, bevel1))

    def pyramid_cap(self, cx: float, cz: float, y0: float, y1: float, rx: float, rz: float) -> None:
        b0 = (cx - rx, y0, cz + rz)
        b1 = (cx + rx, y0, cz + rz)
        b2 = (cx + rx, y0, cz - rz)
        b3 = (cx - rx, y0, cz - rz)
        tip = (cx, y1, cz)
        self.add_tri(b0, b1, tip)
        self.add_tri(b1, b2, tip)
        self.add_tri(b2, b3, tip)
        self.add_tri(b3, b0, tip)
        self.add_quad(b3, b2, b1, b0)

    def x_chamfer_beam(
        self,
        x0: float,
        x1: float,
        y0: float,
        y1: float,
        hz: float,
        chamfer: float,
    ) -> None:
        c = min(chamfer, (y1 - y0) * 0.35, hz * 0.45)
        prof = [
            (y0, -hz + c),
            (y0 + c, -hz),
            (y1 - c, -hz),
            (y1, -hz + c),
            (y1, hz - c),
            (y1 - c, hz),
            (y0 + c, hz),
            (y0, hz - c),
        ]
        left = [(x0, py, pz) for py, pz in prof]
        right = [(x1, py, pz) for py, pz in prof]
        self.frustum_ring(left, right)

    def knee_brace(
        self,
        px: float,
        py: float,
        bx: float,
        by: float,
        thick: float,
        hz: float,
    ) -> None:
        dx, dy = bx - px, by - py
        ln = math.hypot(dx, dy)
        nx, ny = -dy / ln * (thick * 0.5), dx / ln * (thick * 0.5)
        if ny < 0.0:
            nx, ny = -nx, -ny
        c0 = (px - nx, py - ny)
        c1 = (bx - nx, by - ny)
        c2 = (bx + nx, by + ny)
        c3 = (px + nx, py + ny)
        front = [(x, y, hz) for x, y in (c0, c1, c2, c3)]
        back = [(x, y, -hz) for x, y in (c0, c1, c2, c3)]
        if (c1[0] - c0[0]) * (c2[1] - c0[1]) - (c1[1] - c0[1]) * (c2[0] - c0[0]) < 0.0:
            front.reverse()
            back.reverse()
        self.frustum_ring(back, front)


def build_parts() -> dict[str, MeshPart]:
    parts = {name: MeshPart() for name, _, _, _ in SURFACES}
    timber = parts["timber"]
    oak = parts["oak"]
    stone = parts["stone"]
    iron = parts["wrought_iron"]

    for px in POST_XS:
        stone.oct_prism(px, 0.0, 0.0, 0.13, 0.145, 0.145, 0.12, 0.12, 0.025, 0.02)
        timber.oct_prism(px, 0.0, 0.12, 2.38, 0.105, 0.105, 0.105, 0.105, 0.022, 0.022)
        if px < -1.0:
            timber.oct_prism(px, 0.0, 2.38, 2.43, 0.125, 0.125, 0.115, 0.115, 0.02, 0.02)
            timber.pyramid_cap(px, 0.0, 2.43, 2.54, 0.105, 0.105)
        else:
            timber.oct_prism(px, 0.0, 2.38, 2.44, 0.12, 0.12, 0.10, 0.10, 0.02, 0.018)

    timber.x_chamfer_beam(-1.56, 1.76, 0.002, 0.14, 0.085, 0.02)
    timber.x_chamfer_beam(-1.56, 1.74, 1.30, 1.44, 0.085, 0.022)
    timber.x_chamfer_beam(-1.56, 1.74, 2.24, 2.375, 0.092, 0.025)
    timber.box(1.74, HALF_X, 0.135, 2.365, -0.12, 0.12)

    timber.knee_brace(-1.56, 1.88, -1.18, 2.26, 0.095, 0.055)
    timber.knee_brace(-0.08, 1.88, -0.46, 2.26, 0.095, 0.055)
    timber.knee_brace(0.08, 1.88, 0.46, 2.26, 0.095, 0.055)
    timber.knee_brace(1.58, 1.88, 1.20, 2.26, 0.095, 0.055)

    for span_x0, span_x1 in ((-1.55, -0.09), (0.09, 1.57)):
        for i in range(6):
            py0 = 0.14 + i * 0.193
            py1 = py0 + 0.184
            oak.x_chamfer_beam(span_x0, span_x1, py0, py1, 0.042, 0.012)
        count = 5
        for i in range(count):
            sx = span_x0 + (span_x1 - span_x0) * (i + 1) / (count + 1)
            oak.oct_prism(sx, 0.0, 1.43, 2.25, 0.034, 0.034, 0.034, 0.034, 0.01, 0.01)

    for px in POST_XS:
        for band_y in (1.37, 2.31):
            iron.box(px - 0.112, px + 0.112, band_y - 0.025, band_y + 0.025, -0.112, 0.112)
    iron.box(-1.785, -1.74, 1.06, 1.18, -0.045, 0.045)
    iron.box(-HALF_X, -1.78, 1.02, 1.12, -0.04, 0.04)

    return parts


def write_glb(parts: dict[str, MeshPart], out_path: Path) -> dict[str, int]:
    bin_chunks: list[bytes] = []
    buffer_views: list[dict] = []
    accessors: list[dict] = []
    primitives: list[dict] = []
    materials: list[dict] = []
    tri_counts: dict[str, int] = {}

    def push_view(raw: bytes, target: int) -> int:
        offset = sum(len(c) for c in bin_chunks)
        pad = (-len(raw)) % 4
        bin_chunks.append(raw + b"\x00" * pad)
        idx = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(raw), "target": target})
        return idx

    for mat_idx, (name, rgba, rough, metal) in enumerate(SURFACES):
        part = parts[name]
        tri_counts[name] = len(part.indices) // 3
        materials.append({
            "name": name,
            "pbrMetallicRoughness": {
                "baseColorFactor": list(rgba),
                "roughnessFactor": rough,
                "metallicFactor": metal,
            },
        })
        pos_raw = b"".join(struct.pack("<3f", *p) for p in part.positions)
        nrm_raw = b"".join(struct.pack("<3f", *n) for n in part.normals)
        uv_raw = b"".join(struct.pack("<2f", *t) for t in part.uvs)
        idx_raw = b"".join(struct.pack("<H", i) for i in part.indices)

        pos_bv = push_view(pos_raw, 34962)
        nrm_bv = push_view(nrm_raw, 34962)
        uv_bv = push_view(uv_raw, 34962)
        idx_bv = push_view(idx_raw, 34963)

        mins = [min(p[k] for p in part.positions) for k in range(3)]
        maxs = [max(p[k] for p in part.positions) for k in range(3)]

        pos_acc = len(accessors)
        accessors.append({
            "bufferView": pos_bv,
            "componentType": 5126,
            "count": len(part.positions),
            "type": "VEC3",
            "min": [round(v, 5) for v in mins],
            "max": [round(v, 5) for v in maxs],
        })
        nrm_acc = len(accessors)
        accessors.append({
            "bufferView": nrm_bv,
            "componentType": 5126,
            "count": len(part.normals),
            "type": "VEC3",
        })
        uv_acc = len(accessors)
        accessors.append({
            "bufferView": uv_bv,
            "componentType": 5126,
            "count": len(part.uvs),
            "type": "VEC2",
        })
        idx_acc = len(accessors)
        accessors.append({
            "bufferView": idx_bv,
            "componentType": 5123,
            "count": len(part.indices),
            "type": "SCALAR",
        })
        primitives.append({
            "attributes": {"POSITION": pos_acc, "NORMAL": nrm_acc, "TEXCOORD_0": uv_acc},
            "indices": idx_acc,
            "material": mat_idx,
        })

    body = b"".join(bin_chunks)
    doc = {
        "asset": {"version": "2.0", "generator": "Indemma barn_stall_bay"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"name": "timber-stall-bay", "mesh": 0}],
        "meshes": [{"name": "timber-stall-bay", "primitives": primitives}],
        "materials": materials,
        "bufferViews": buffer_views,
        "accessors": accessors,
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
    return tri_counts


def main() -> None:
    parts = build_parts()
    counts = write_glb(parts, OUT)
    total = sum(counts.values())
    print(f"Wrote {OUT.relative_to(ROOT)}: {total} tris ({counts})")


if __name__ == "__main__":
    main()
