from __future__ import annotations

import argparse
import math
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab.log_parts import packed

ROOT = Path(__file__).resolve().parents[2]
FOLDER = ROOT / "assets" / "house_parts" / "havens_open"
BAY_HALF = 2.05
WALL_TOP = 4.15
WALL_HALF_Z = 0.58
OPEN_HALF = 0.85
SPRING_Y = 3.12
ARCH_RISE = 0.36
UV_U0, UV_U1 = 0.34, 0.84
UV_V0, UV_V1 = 0.04, 0.56
LONG = {"x": 0, "y": 1, "z": 2}


class StoneMesh:
    def __init__(self, name: str):
        self.name = name
        self.rows: list[tuple] = []
        self.faces: list[tuple[int, int, int]] = []

    def prism(self, outline: list[tuple[float, float]], low: float, high: float, axis: str, tone: float = 1.0) -> None:
        along = LONG[axis]
        across = [a for a in range(3) if a != along]

        def spot(at: float, corner: tuple[float, float]) -> np.ndarray:
            out = np.zeros(3)
            out[along], out[across[0]], out[across[1]] = at, corner[0], corner[1]
            return out

        centre = spot((low + high) / 2, tuple(np.mean(outline, axis=0)))
        walked = 0.0
        for a, b in pairwise([*outline, outline[0]]):
            step = math.dist(a, b)
            self.face([spot(low, a), spot(high, a), spot(high, b), spot(low, b)], centre, [(low * 0.5, walked * 0.5), (high * 0.5, walked * 0.5), (high * 0.5, (walked + step) * 0.5), (low * 0.5, (walked + step) * 0.5)], tone)
            walked += step
        for at in (low, high):
            self.face([spot(at, corner) for corner in outline], centre, [(corner[0] * 0.5, corner[1] * 0.5) for corner in outline], tone * 0.94)

    def box(self, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, tone: float = 1.0) -> None:
        self.prism([(x0, z0), (x1, z0), (x1, z1), (x0, z1)], y0, y1, "y", tone)

    def face(self, points: list[np.ndarray], centre: np.ndarray, uvs: list[tuple[float, float]], tone: float) -> None:
        normal = np.cross(points[1] - points[0], points[2] - points[0])
        if np.dot(normal, points[0] - centre) < 0:
            points, uvs, normal = points[::-1], uvs[::-1], -normal
        length = float(np.linalg.norm(normal))
        if length < 1e-8:
            return
        normal = normal / length
        first = len(self.rows)
        u_vals = [uv[0] for uv in uvs]
        v_vals = [uv[1] for uv in uvs]
        u_min, v_min = min(u_vals), min(v_vals)
        u_span = max(max(u_vals) - u_min, 1e-6)
        v_span = max(max(v_vals) - v_min, 1e-6)
        scale = min((UV_U1 - UV_U0) / max(u_span, 2.5), (UV_V1 - UV_V0) / max(v_span, 2.5))
        for point, uv in zip(points, uvs, strict=True):
            su = UV_U0 + (uv[0] - u_min) * scale
            sv = UV_V0 + (uv[1] - v_min) * scale
            self.rows.append((*point, *normal, tone, tone, tone, 1.0, su, sv))
        self.faces.extend((first, first + i, first + i + 1) for i in range(1, len(points) - 1))

    def glb(self) -> bytes:
        rows = np.array(self.rows, float)
        pos = rows[:, 0:3].astype("<f4")
        blocks = [("POSITION", pos, 5126, "VEC3", {"min": pos.min(0).tolist(), "max": pos.max(0).tolist()}),
                  ("NORMAL", rows[:, 3:6].astype("<f4"), 5126, "VEC3", {}),
                  ("COLOR_0", np.round(rows[:, 6:10] * 255).astype("u1"), 5121, "VEC4", {"normalized": True}),
                  ("TEXCOORD_0", rows[:, 10:12].astype("<f4"), 5126, "VEC2", {}),
                  ("", np.array(self.faces, "<u4").reshape(-1), 5125, "SCALAR", {})]
        return packed(self.name, blocks, {"name": "stone", "pbrMetallicRoughness": {"baseColorFactor": [0.92, 0.91, 0.87, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.82}}, {})


def chamfered_rect(x0: float, x1: float, z0: float, z1: float, cut: float) -> list[tuple[float, float]]:
    return [
        (x0 + cut, z0), (x1 - cut, z0),
        (x1, z0 + cut), (x1, z1 - cut),
        (x1 - cut, z1), (x0 + cut, z1),
        (x0, z1 - cut), (x0, z0 + cut),
    ]


def add_shared_base(made: StoneMesh) -> None:
    for sign in (-1.0, 1.0):
        x_in, x_out = sorted((sign * 1.255, sign * BAY_HALF))
        made.box(x_in, x_out, 0.42, 3.98, -WALL_HALF_Z, WALL_HALF_Z, 0.98)
        sk_in, sk_out = sorted((sign * 1.32, sign * BAY_HALF))
        made.box(sk_in, sk_out, 0.0, 0.42, -0.63, 0.63, 0.92)
        made.box(*sorted((sign * 1.255, sign * 1.32)), 0.34, 0.42, -WALL_HALF_Z, WALL_HALF_Z, 0.98)
        p_in, p_out = sorted((sign * OPEN_HALF, sign * 1.32))
        made.prism(chamfered_rect(p_in, p_out, -0.76, 0.76, 0.03), 0.0, 0.34, "y", 0.90)
        c_in, c_out = sorted((sign * (OPEN_HALF + 0.015), sign * 1.295))
        made.prism(chamfered_rect(c_in, c_out, -0.73, 0.73, 0.025), 0.34, 0.48, "y", 0.94)
        s_in, s_out = sorted((sign * (OPEN_HALF + 0.03), sign * 1.26))
        made.prism(chamfered_rect(s_in, s_out, -0.70, 0.70, 0.025), 0.48, 2.86, "y", 1.0)
        for rib in (-0.11, 0.0, 0.11):
            cx = sign * 1.07 + rib
            for face_z in (-1.0, 1.0):
                z0, z1 = sorted((face_z * 0.695, face_z * 0.722))
                made.box(cx - 0.022, cx + 0.022, 0.52, 2.82, z0, z1, 0.95)
        n_in, n_out = sorted((sign * (OPEN_HALF + 0.02), sign * 1.28))
        made.prism(chamfered_rect(n_in, n_out, -0.72, 0.72, 0.02), 2.86, 2.94, "y", 0.93)
        k_in, k_out = sorted((sign * OPEN_HALF, sign * 1.32))
        made.prism(chamfered_rect(k_in, k_out, -0.75, 0.75, 0.025), 2.94, SPRING_Y, "y", 0.96)
    made.box(-2.00, 2.00, 3.98, WALL_TOP, -0.64, 0.64, 0.94)


def temple() -> StoneMesh:
    made = StoneMesh("temple-open-entrance")
    add_shared_base(made)
    for sign in (-1.0, 1.0):
        cx = sign * 1.085
        for face_z in (-1.0, 1.0):
            z0, z1 = sorted((face_z * 0.745, face_z * 0.785))
            made.box(cx - 0.024, cx + 0.024, 2.945, 3.13, z0, z1, 0.90)
            bz0, bz1 = sorted((face_z * 0.745, face_z * 0.780))
            for branch in (-1.0, 1.0):
                bx0 = cx + branch * 0.024
                bx1 = cx + branch * 0.145
                outline = [
                    (bx0, 2.948), (bx0 + branch * 0.03, 2.948),
                    (bx1, 3.10), (bx1 - branch * 0.03, 3.12),
                ]
                made.prism(outline, bz0, bz1, "z", 0.89)
    steps = 8
    inner_pts = []
    outer_pts = []
    ring_r_out = 0.24
    for i in range(steps + 1):
        ang = math.pi * (1.0 - i / steps)
        ix = OPEN_HALF * math.cos(ang)
        iy = SPRING_Y + ARCH_RISE * math.sin(ang)
        ox = (OPEN_HALF + ring_r_out) * math.cos(ang)
        oy = SPRING_Y + (ARCH_RISE + ring_r_out) * math.sin(ang)
        inner_pts.append((ix, iy))
        outer_pts.append((ox, oy))
    for i in range(steps):
        p0, p1 = inner_pts[i], inner_pts[i + 1]
        q0, q1 = outer_pts[i], outer_pts[i + 1]
        made.prism([p0, p1, q1, q0], -0.71, 0.71, "z", 0.96)
        if q0[0] <= q1[0]:
            spandrel = [q0, q1, (q1[0], 3.98), (q0[0], 3.98)]
        else:
            spandrel = [q1, q0, (q0[0], 3.98), (q1[0], 3.98)]
        made.prism(spandrel, -WALL_HALF_Z, WALL_HALF_Z, "z", 0.98)
    for sign in (-1.0, 1.0):
        x0, x1 = sorted((sign * (OPEN_HALF + ring_r_out), sign * 1.255))
        made.box(x0, x1, SPRING_Y, 3.98, -WALL_HALF_Z, WALL_HALF_Z, 0.98)
    key = [(-0.09, SPRING_Y + ARCH_RISE - 0.02), (0.09, SPRING_Y + ARCH_RISE - 0.02), (0.12, SPRING_Y + ARCH_RISE + ring_r_out + 0.06), (-0.12, SPRING_Y + ARCH_RISE + ring_r_out + 0.06)]
    made.prism(key, -0.75, 0.75, "z", 0.91)
    return made


def library() -> StoneMesh:
    made = StoneMesh("library-open-entrance")
    add_shared_base(made)
    made.prism(chamfered_rect(-1.38, 1.38, -0.71, 0.71, 0.015), SPRING_Y, 3.24, "y", 0.95)
    made.prism(chamfered_rect(-1.42, 1.42, -0.74, 0.74, 0.02), 3.24, 3.48, "y", 0.98)
    made.prism(chamfered_rect(-1.46, 1.46, -0.77, 0.77, 0.02), 3.48, 3.58, "y", 0.94)
    for sign in (-1.0, 1.0):
        for offset in (1.28, 1.36):
            cx = sign * offset
            for face_z in (-1.0, 1.0):
                z0, z1 = sorted((face_z * 0.735, face_z * 0.768))
                made.box(cx - 0.022, cx + 0.022, 3.25, 3.47, z0, z1, 0.90)
    made.box(-1.255, 1.255, 3.58, 3.98, -WALL_HALF_Z, WALL_HALF_Z, 0.98)
    return made


def main() -> None:
    ask = argparse.ArgumentParser(description="Model the reusable pale stone open entrances for Grey Havens")
    ask.add_argument("--out", default=str(FOLDER))
    out = Path(ask.parse_args().out)
    out.mkdir(parents=True, exist_ok=True)
    for builder in (temple, library):
        part = builder()
        (out / f"{part.name}.glb").write_bytes(part.glb())


if __name__ == "__main__":
    main()
