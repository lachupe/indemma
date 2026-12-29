from __future__ import annotations

import json
from itertools import pairwise
from math import cos, pi, sin
from pathlib import Path

import numpy as np

from tools.house_lab.havens_small import MeshBuilder, srgb_hex, write_glb

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets/house_parts/rivendell_landmarks"
PILLAR_MODEL = FOLDER / "colonnade-pillar.glb"
ELVEN_ROOFS_PATH = ROOT / "data/house_kit/elven_roofs.json"
STONE = "e2ded2"
STONE_TRIM = "cfc8b8"
STONE_CAP = "ebe6da"


def _box(mesh: MeshBuilder, x0: float, y0: float, z0: float, x1: float, y1: float, z1: float, colour: str) -> None:
    paint = srgb_hex(colour)
    p = [
        np.array([x0, y0, z0]), np.array([x1, y0, z0]), np.array([x1, y1, z0]), np.array([x0, y1, z0]),
        np.array([x0, y0, z1]), np.array([x1, y0, z1]), np.array([x1, y1, z1]), np.array([x0, y1, z1]),
    ]
    for face in ((0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4), (3, 7, 6, 2), (0, 4, 7, 3), (1, 2, 6, 5)):
        mesh.add_fan([p[i] for i in face], paint)


def _frustum(mesh: MeshBuilder, y0: float, y1: float, r0: float, r1: float, colour: str, sides: int = 12) -> None:
    paint = srgb_hex(colour)
    ring0 = [np.array([r0 * cos(2.0 * pi * i / sides), y0, -r0 * sin(2.0 * pi * i / sides)]) for i in range(sides)]
    ring1 = [np.array([r1 * cos(2.0 * pi * i / sides), y1, -r1 * sin(2.0 * pi * i / sides)]) for i in range(sides)]
    for i in range(sides):
        j = (i + 1) % sides
        mesh.add_fan([ring0[i], ring0[j], ring1[j], ring1[i]], paint)
    mesh.add_fan(list(reversed(ring0)), paint)
    mesh.add_fan(ring1, paint)


def _torus_y(mesh: MeshBuilder, y_centre: float, radius: float, tube_r: float, colour: str, major: int = 16, minor: int = 8) -> None:
    paint = srgb_hex(colour)
    rings = []
    for i in range(major):
        a = 2.0 * pi * i / major
        ca, sa = cos(a), -sin(a)
        ring = []
        for j in range(minor):
            b = 2.0 * pi * j / minor
            r = radius + tube_r * cos(b)
            ring.append(np.array([r * ca, y_centre + tube_r * sin(b), r * sa]))
        rings.append(ring)
    for left, right in pairwise([*rings, rings[0]]):
        for k in range(minor):
            mesh.add_fan([left[k - 1], right[k - 1], right[k], left[k]], paint)


def colonnade_pillar() -> MeshBuilder:
    mesh = MeshBuilder()
    _box(mesh, -0.34, 0.0, -0.34, 0.34, 0.24, 0.34, STONE_TRIM)
    _box(mesh, -0.28, 0.24, -0.28, 0.28, 0.38, 0.28, STONE)
    _torus_y(mesh, 0.425, 0.23, 0.045, STONE_CAP, 16, 8)
    _frustum(mesh, 0.44, 3.96, 0.215, 0.175, STONE, 12)
    _torus_y(mesh, 3.96, 0.185, 0.032, STONE_CAP, 16, 8)
    _frustum(mesh, 3.98, 4.42, 0.185, 0.30, STONE_CAP, 12)
    _box(mesh, -0.34, 4.42, -0.34, 0.34, 4.60, 0.34, STONE_TRIM)
    return mesh


def _r4(v: float) -> float:
    val = round(float(v), 4)
    return 0.0 if val == 0.0 else val


def _box_row(key: str, part: str, material: str, at: tuple[float, float, float], size: tuple[float, float, float], colour: str = "", yaw: float = 0.0) -> dict:
    row = {
        "key": key,
        "part": part,
        "shape": "box",
        "role": "cutaway",
        "layer": "roof",
        "material": material,
        "origin": [_r4(c) for c in at],
        "size": [_r4(c) for c in size],
        "yaw": _r4(yaw),
        "pitch": 0.0,
    }
    if colour:
        row["colour"] = colour
    return row


def _hull_row(key: str, part: str, material: str, pts_world: list[tuple[float, float, float]], faces: list[list[int]], colour: str = "", detail: int = 0) -> dict:
    arr = np.asarray(pts_world, dtype=float)
    low, high = arr.min(axis=0), arr.max(axis=0)
    origin = (low + high) * 0.5
    local = arr - origin
    interior = local.mean(axis=0)
    oriented = []
    for face in faces:
        verts = local[face]
        centre = verts.mean(axis=0)
        normal = np.cross(verts[1] - verts[0], verts[2] - verts[0])
        oriented.append(list(reversed(face)) if float(np.dot(normal, centre - interior)) < 0.0 else list(face))
    row = {
        "key": key,
        "part": part,
        "shape": "hull",
        "role": "cutaway",
        "layer": "roof",
        "material": material,
        "origin": [_r4(c) for c in origin],
        "size": [_r4(c) for c in (high - low)],
        "yaw": 0.0,
        "pitch": 0.0,
        "points": [[_r4(c) for c in p] for p in local],
        "faces": oriented,
    }
    if colour:
        row["colour"] = colour
    if detail:
        row["detail"] = detail
    return row


def _poly_slab(key: str, part: str, material: str, top_ring: list[tuple[float, float, float]], bot_ring: list[tuple[float, float, float]], colour: str = "", detail: int = 0) -> dict:
    n = len(top_ring)
    pts = list(top_ring) + list(bot_ring)
    faces = [list(range(n)), list(range(2 * n - 1, n - 1, -1))]
    for i in range(n):
        j = (i + 1) % n
        faces.append([i, n + i, n + j, j])
    return _hull_row(key, part, material, pts, faces, colour, detail)


def _quad_slab(key: str, part: str, material: str, outer: list[tuple[float, float, float]], inner: list[tuple[float, float, float]], colour: str = "", detail: int = 0) -> dict:
    return _poly_slab(key, part, material, outer, inner, colour, detail)


def _square_edge_point(angle: float, half: float) -> tuple[float, float]:
    c, s = cos(angle), sin(angle)
    m = max(abs(c), abs(s))
    return half * c / m, half * s / m


def observatory_roof() -> dict:
    rows: list[dict] = []
    top = 4.15
    cornice_y = top + 0.25
    for name, at, size in (
        ("cornice/north", (0.0, cornice_y, -16.15), (33.1, 0.5, 0.8)),
        ("cornice/south", (0.0, cornice_y, 16.15), (33.1, 0.5, 0.8)),
        ("cornice/west", (-16.15, cornice_y, 0.0), (0.8, 0.5, 31.5)),
        ("cornice/east", (16.15, cornice_y, 0.0), (0.8, 0.5, 31.5)),
    ):
        rows.append(_box_row(name, "eave_run", "carved_wood", at, size, "efe2c6"))

    sides = 12
    r_outer, r_inner = 14.65, 14.15
    y_drum0, y_drum1 = top, top + 0.70
    for i in range(sides):
        a0, a1 = 2.0 * pi * i / sides, 2.0 * pi * (i + 1) / sides
        c0, s0, c1, s1 = cos(a0), sin(a0), cos(a1), sin(a1)
        out_q = [(r_outer * c0, y_drum0, r_outer * s0), (r_outer * c1, y_drum0, r_outer * s1),
                 (r_outer * c1, y_drum1, r_outer * s1), (r_outer * c0, y_drum1, r_outer * s0)]
        in_q = [(r_inner * c0, y_drum0, r_inner * s0), (r_inner * c1, y_drum0, r_inner * s1),
                (r_inner * c1, y_drum1, r_inner * s1), (r_inner * c0, y_drum1, r_inner * s0)]
        rows.append(_quad_slab(f"drum/seg-{i}", "look_eave", "carved_wood", out_q, in_q, "efe2c6"))

    infill_r = 14.55
    sq_half = 16.0
    for i in range(sides):
        a0, a1 = 2.0 * pi * i / sides, 2.0 * pi * (i + 1) / sides
        c0, s0, c1, s1 = cos(a0), sin(a0), cos(a1), sin(a1)
        p0 = (infill_r * c0, top + 0.42, infill_r * s0)
        p1 = (infill_r * c1, top + 0.42, infill_r * s1)
        q0x, q0z = _square_edge_point(a0, sq_half)
        q1x, q1z = _square_edge_point(a1, sq_half)
        if abs(q0x - q1x) < 1e-4 or abs(q0z - q1z) < 1e-4:
            top_ring = [p0, p1, (q1x, top + 0.42, q1z), (q0x, top + 0.42, q0z)]
        else:
            cx = sq_half if q0x + q1x > 0 else -sq_half
            cz = sq_half if q0z + q1z > 0 else -sq_half
            top_ring = [p0, p1, (q1x, top + 0.42, q1z), (cx, top + 0.42, cz), (q0x, top + 0.42, q0z)]
        bot_ring = [(p[0], top + 0.14, p[2]) for p in top_ring]
        rows.append(_poly_slab(f"infill/seg-{i}", "look_eave", "weathered_shingle", top_ring, bot_ring, "c6eaca"))

    dome_r = 14.35
    dome_h = 9.40
    dome_base = y_drum1
    rings = [0.0, 0.30, 0.60, 0.86]
    thick = 0.06
    for ri in range(len(rings) - 1):
        t0, t1 = rings[ri] * (pi * 0.5), rings[ri + 1] * (pi * 0.5)
        r0, y0 = dome_r * cos(t0), dome_base + dome_h * sin(t0)
        r1, y1 = dome_r * cos(t1), dome_base + dome_h * sin(t1)
        r0i, y0i = (dome_r - thick) * cos(t0), dome_base + (dome_h - thick) * sin(t0)
        r1i, y1i = (dome_r - thick) * cos(t1), dome_base + (dome_h - thick) * sin(t1)
        for i in range(sides):
            a0, a1 = 2.0 * pi * i / sides, 2.0 * pi * (i + 1) / sides
            c0, s0, c1, s1 = cos(a0), sin(a0), cos(a1), sin(a1)
            out_q = [(r0 * c0, y0, r0 * s0), (r0 * c1, y0, r0 * s1), (r1 * c1, y1, r1 * s1), (r1 * c0, y1, r1 * s0)]
            in_q = [(r0i * c0, y0i, r0i * s0), (r0i * c1, y0i, r0i * s1), (r1i * c1, y1i, r1i * s1), (r1i * c0, y1i, r1i * s0)]
            rows.append(_quad_slab(f"dome/glass-{ri}-{i}", "roof_plane", "clear_glass", out_q, in_q))

        rib_w = 0.14
        for i in range(sides):
            a = 2.0 * pi * i / sides
            ca, sa = cos(a), sin(a)
            tx, tz = -sa * rib_w * 0.5, ca * rib_w * 0.5
            r_o0, y_o0 = (dome_r + 0.08) * cos(t0), dome_base + (dome_h + 0.08) * sin(t0)
            r_o1, y_o1 = (dome_r + 0.08) * cos(t1), dome_base + (dome_h + 0.08) * sin(t1)
            r_i0, y_i0 = (dome_r - 0.10) * cos(t0), dome_base + (dome_h - 0.10) * sin(t0)
            r_i1, y_i1 = (dome_r - 0.10) * cos(t1), dome_base + (dome_h - 0.10) * sin(t1)
            out_q = [(r_o0 * ca - tx, y_o0, r_o0 * sa - tz), (r_o0 * ca + tx, y_o0, r_o0 * sa + tz),
                     (r_o1 * ca + tx, y_o1, r_o1 * sa + tz), (r_o1 * ca - tx, y_o1, r_o1 * sa - tz)]
            in_q = [(r_i0 * ca - tx, y_i0, r_i0 * sa - tz), (r_i0 * ca + tx, y_i0, r_i0 * sa + tz),
                    (r_i1 * ca + tx, y_i1, r_i1 * sa + tz), (r_i1 * ca - tx, y_i1, r_i1 * sa - tz)]
            rows.append(_quad_slab(f"dome/rib-{ri}-{i}", "glass_frame", "carved_wood", out_q, in_q, "efe2c6", detail=1))

    for pi_idx, frac in enumerate(rings[1:]):
        t = frac * (pi * 0.5)
        rp, yp = dome_r * cos(t), dome_base + dome_h * sin(t)
        for i in range(sides):
            a0, a1 = 2.0 * pi * i / sides, 2.0 * pi * (i + 1) / sides
            c0, s0, c1, s1 = cos(a0), sin(a0), cos(a1), sin(a1)
            out_q = [((rp + 0.10) * c0, yp - 0.07, (rp + 0.10) * s0), ((rp + 0.10) * c1, yp - 0.07, (rp + 0.10) * s1),
                     ((rp + 0.10) * c1, yp + 0.07, (rp + 0.10) * s1), ((rp + 0.10) * c0, yp + 0.07, (rp + 0.10) * s0)]
            in_q = [((rp - 0.10) * c0, yp - 0.07, (rp - 0.10) * s0), ((rp - 0.10) * c1, yp - 0.07, (rp - 0.10) * s1),
                    ((rp - 0.10) * c1, yp + 0.07, (rp - 0.10) * s1), ((rp - 0.10) * c0, yp + 0.07, (rp - 0.10) * s0)]
            rows.append(_quad_slab(f"dome/ring-{pi_idx}-{i}", "glass_frame", "patina_wood", out_q, in_q, "56664f", detail=1))

    t_top = rings[-1] * (pi * 0.5)
    r_cap, y_cap = dome_r * cos(t_top), dome_base + dome_h * sin(t_top)
    y_apex = dome_base + dome_h + 0.18
    cap_pts = [(r_cap * cos(2.0 * pi * i / sides), y_cap, r_cap * sin(2.0 * pi * i / sides)) for i in range(sides)]
    cap_in = [(r_cap * 0.96 * cos(2.0 * pi * i / sides), y_cap - 0.08, r_cap * 0.96 * sin(2.0 * pi * i / sides)) for i in range(sides)]
    for i in range(sides):
        j = (i + 1) % sides
        out_q = [cap_pts[i], cap_pts[j], (0.20 * cos(2.0 * pi * j / sides), y_apex, 0.20 * sin(2.0 * pi * j / sides)),
                 (0.20 * cos(2.0 * pi * i / sides), y_apex, 0.20 * sin(2.0 * pi * i / sides))]
        in_q = [cap_in[i], cap_in[j], (0.18 * cos(2.0 * pi * j / sides), y_apex - 0.08, 0.18 * sin(2.0 * pi * j / sides)),
                (0.18 * cos(2.0 * pi * i / sides), y_apex - 0.08, 0.18 * sin(2.0 * pi * i / sides))]
        rows.append(_quad_slab(f"dome/crown-{i}", "roof_plane", "clear_glass", out_q, in_q))

    rows.append(_box_row("dome/finial-base", "spire", "carved_wood", (0.0, y_apex + 0.18, 0.0), (0.65, 0.36, 0.65), "efe2c6"))
    rows.append(_box_row("dome/finial-spire", "spire", "patina_wood", (0.0, y_apex + 1.15, 0.0), (0.24, 1.60, 0.24), "56664f"))
    return {
        "family": "elven",
        "block": "8058",
        "frame": "space:rivendell-2",
        "size": [2.0, 2.0],
        "beside": {},
        "wall_top": top,
        "wall_head": {"material": "even_plaster", "colour": "efdfbf", "deep": 0.5},
        "clear_ceiling": True,
        "placements": rows,
    }


def temple_oculus_roof() -> dict:
    rows: list[dict] = []
    top = 4.15
    outer_r = 9.40
    south_z = 8.0
    oculus_r = 3.40
    y_eave = top
    y_oculus = top + 3.30
    thick = 0.16

    for name, at, size in (
        ("eave/north", (0.0, top + 0.16, -8.55), (18.8, 0.32, 1.5)),
        ("eave/south", (0.0, top + 0.16, 7.6), (18.8, 0.32, 0.8)),
        ("eave/west", (-8.55, top + 0.16, -0.3), (1.5, 0.32, 15.0)),
        ("eave/east", (8.55, top + 0.16, -0.3), (1.5, 0.32, 15.0)),
    ):
        rows.append(_box_row(name, "eave_run", "carved_wood", at, size, "efe2c6"))

    slopes = (
        ("north", [(-outer_r, y_eave, -outer_r), (outer_r, y_eave, -outer_r), (oculus_r, y_oculus, -oculus_r), (-oculus_r, y_oculus, -oculus_r)]),
        ("south", [(outer_r, y_eave, south_z), (-outer_r, y_eave, south_z), (-oculus_r, y_oculus, oculus_r), (oculus_r, y_oculus, oculus_r)]),
        ("west", [(-outer_r, y_eave, south_z), (-outer_r, y_eave, -outer_r), (-oculus_r, y_oculus, -oculus_r), (-oculus_r, y_oculus, oculus_r)]),
        ("east", [(outer_r, y_eave, -outer_r), (outer_r, y_eave, south_z), (oculus_r, y_oculus, oculus_r), (oculus_r, y_oculus, -oculus_r)]),
    )
    for side_name, top_quad in slopes:
        bot_quad = [(p[0], p[1] - thick, p[2]) for p in top_quad]
        rows.append(_quad_slab(f"roof/{side_name}", "roof_plane", "weathered_shingle", top_quad, bot_quad, "c6eaca"))

    for sx in (-1.0, 1.0):
        for sz in (-1.0, 1.0):
            tag = f"{'e' if sx > 0 else 'w'}{'s' if sz > 0 else 'n'}"
            oz = south_z - 0.12 if sz > 0 else -outer_r
            dx, dz = -sz * 0.10, sx * 0.10
            p0 = (sx * outer_r, y_eave + 0.08, oz)
            p1 = (sx * oculus_r, y_oculus + 0.12, sz * oculus_r)
            top_q = [(p0[0] - dx, p0[1], p0[2] - dz), (p0[0] + dx, p0[1], p0[2] + dz),
                     (p1[0] + dx, p1[1], p1[2] + dz), (p1[0] - dx, p1[1], p1[2] - dz)]
            bot_q = [(p[0], p[1] - 0.22, p[2]) for p in top_q]
            rows.append(_quad_slab(f"hip/{tag}", "hip_run", "patina_wood", top_q, bot_q, "56664f"))

    curb_y = y_oculus + 0.10
    curb_w = 0.42
    span = oculus_r * 2.0 + curb_w * 2.0
    for name, at, size in (
        ("oculus/north", (0.0, curb_y, -(oculus_r + curb_w * 0.5)), (span, 0.36, curb_w)),
        ("oculus/south", (0.0, curb_y, oculus_r + curb_w * 0.5), (span, 0.36, curb_w)),
        ("oculus/west", (-(oculus_r + curb_w * 0.5), curb_y, 0.0), (curb_w, 0.36, oculus_r * 2.0)),
        ("oculus/east", (oculus_r + curb_w * 0.5, curb_y, 0.0), (curb_w, 0.36, oculus_r * 2.0)),
    ):
        rows.append(_box_row(name, "glass_frame", "carved_wood", at, size, "efe2c6"))
        rows.append(_box_row(name + "-cap", "ridge_run", "patina_wood", (at[0], curb_y + 0.23, at[2]), (size[0], 0.10, size[2]), "56664f"))

    return {
        "family": "elven",
        "block": "8015",
        "frame": "space:rivendell-2",
        "size": [1.0, 1.0],
        "beside": {},
        "wall_top": top,
        "wall_head": {"material": "even_plaster", "colour": "efdfbf", "deep": 0.5},
        "clear_ceiling": True,
        "placements": rows,
    }


def bruinen_overhang(plan: dict) -> dict:
    x, z = (8.0 * span for span in plan["size"])
    y = plan["wall_top"]
    stone = "58585a"
    rings = [
        [(-x, y, -z), (x, y, -z), (x, y, z), (-x, y, z)],
        [(-x, y + 0.63, -z), (x, y + 0.71, -z), (x, y + 0.38, z), (-x, y + 0.24, z)],
        [(-x + 0.14, y + 1.17, -z), (x - 0.24, y + 1.09, -z),
         (x - 0.39, y + 0.67, z - 1.02), (-x + 0.22, y + 0.83, z - 0.58)],
        [(-x + 0.58, y + 1.62, -z + 0.18), (x - 0.71, y + 1.57, -z + 0.22),
         (x - 0.62, y + 1.25, z - 3.21), (-x + 0.91, y + 1.31, z - 2.64)],
    ]
    faces = [[0, 1, 2, 3], [12, 13, 14], [12, 14, 15]]
    for base in range(0, 12, 4):
        for side in range(4):
            a, b = base + side, base + (side + 1) % 4
            faces.extend([[a, b, b + 4], [a, b + 4, a + 4]])
    ledge = _hull_row("cliff/overhang", "rock", "rock", [p for ring in rings for p in ring], faces, stone)
    return {**plan, "wall_head": {**plan["wall_head"], "material": "rock", "colour": stone}, "placements": [ledge]}


def apply_elven_roofs(roofs: dict[str, dict]) -> dict[str, dict]:
    roofs["8058"] = observatory_roof()
    roofs["8015"] = temple_oculus_roof()
    return roofs


def write_all(folder: Path = FOLDER, roofs_path: Path | None = ELVEN_ROOFS_PATH) -> dict:
    folder = Path(folder)
    out = {"colonnade-pillar": write_glb(folder / PILLAR_MODEL.name, colonnade_pillar(), {"part": "colonnade-pillar"})}
    if roofs_path is not None:
        doc = json.loads(Path(roofs_path).read_text(encoding="utf-8"))
        apply_elven_roofs(doc["roofs"])
        Path(roofs_path).write_text(json.dumps(doc, separators=(",", ":")), encoding="utf-8")
        out["8058_placements"] = len(doc["roofs"]["8058"]["placements"])
        out["8015_placements"] = len(doc["roofs"]["8015"]["placements"])
    return out


if __name__ == "__main__":
    print(write_all())
