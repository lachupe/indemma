from __future__ import annotations

import argparse
import bisect
import json
import math
import random
import struct
import sys
from itertools import pairwise
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from tools.house_lab import log_houses, plot_houses
from tools.house_lab.log_houses import LEAST, THICK, Roof

FOLDER = ROOT / "assets" / "house_parts" / "vale_village"
FINE, MIDDLE, CORE = 0.0, 0.7, 1.0
LOG_LONG, LOG_WIDE = 4.0, 0.56
COURSE, STRAW_LIFT, TIE = 1.12, 0.12, 0.05
LEAST_THICK, MIDDLE_SHARE = 0.02, 0.305
STRAW = ((1.0, 0.93, 0.76), (0.97, 0.89, 0.7), (0.93, 0.85, 0.68), (0.96, 0.87, 0.66))
MOSS = (0.66, 0.74, 0.46)


def unit(way):
    way = np.asarray(way, float)
    return way / max(np.linalg.norm(way), 1e-9)


class Shape:
    def __init__(self, name: str):
        self.name, self.rng = name, random.Random(name)
        self.rows, self.faces = [], []

    def vertex(self, at, normal, tone, level, uv) -> int:
        self.rows.append((*at, *unit(normal), *(min(1.0, max(0.0, c)) for c in tone), level, *uv))
        return len(self.rows) - 1

    def face(self, ids, out) -> None:
        p = [np.array(self.rows[i][:3]) for i in ids]
        n = sum((np.cross(b - p[0], c - p[0]) for b, c in pairwise(p[1:])), np.zeros(3))
        ids = ids if n @ np.asarray(out, float) > 0 else ids[::-1]
        self.faces += [self.outward(ids[0], b, c) for b, c in pairwise(ids[1:])]

    def outward(self, a, b, c) -> tuple[int, int, int]:
        """The triangle wound to the side its corners' normals look to: a bent quad's halves can lean apart."""
        p, q, r = (np.array(self.rows[i][:3]) for i in (a, b, c))
        return (a, b, c) if np.cross(q - p, r - p) @ sum(np.array(self.rows[i][3:6]) for i in (a, b, c)) >= 0 else (a, c, b)

    def flat(self, points, out, tone, level, uvs) -> None:
        self.face([self.vertex(p, out, tone, level, uv) for p, uv in zip(points, uvs, strict=True)], out)

    def glb(self, look: dict | None = None, pictures: tuple[str, ...] = ()) -> bytes:
        plain = {"name": "body", "pbrMetallicRoughness": {"baseColorFactor": [0.5, 0.42, 0.3, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.95}}
        shown = {"images": [{"name": Path(p).stem, "uri": p} for p in pictures], "textures": [{"source": i} for i in range(len(pictures))]} if pictures else {}
        rows, order = np.array(self.rows, float), np.array(self.faces, np.uint32)
        area = np.linalg.norm(np.cross(rows[order[:, 1], :3] - rows[order[:, 0], :3], rows[order[:, 2], :3] - rows[order[:, 0], :3]), axis=1)
        order = order[area > 1e-7]
        blocks = [("POSITION", rows[:, 0:3].astype("<f4"), 5126, "VEC3", {"min": rows[:, 0:3].astype("<f4").min(0).tolist(), "max": rows[:, 0:3].astype("<f4").max(0).tolist()}),
                  ("NORMAL", rows[:, 3:6].astype("<f4"), 5126, "VEC3", {}), ("COLOR_0", np.round(rows[:, 6:10] * 255).astype("u1"), 5121, "VEC4", {"normalized": True}),
                  ("TEXCOORD_0", rows[:, 10:12].astype("<f4"), 5126, "VEC2", {}), ("", order.astype("<u4").reshape(-1), 5125, "SCALAR", {})]
        return packed(self.name, blocks, look or plain, shown)


def packed(name: str, blocks: list, look: dict, more: dict) -> bytes:
    data, views, accessors = b"", [], []
    for said, values, kind, shape, extra in blocks:
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": values.nbytes, "target": 34962 if said else 34963})
        accessors.append({"bufferView": len(views) - 1, "componentType": kind, "count": len(values), "type": shape, **extra})
        data += values.tobytes()
        data += b"\0" * (-len(data) % 4)
    doc = {"asset": {"version": "2.0", "generator": "Indemma tools/house_lab"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": name}],
           "meshes": [{"name": name, "primitives": [{"attributes": {said: i for i, (said, *_) in enumerate(blocks) if said}, "indices": len(blocks) - 1, "material": 0}]}],
           "materials": [look], "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(data)}], **more}
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    chunks = struct.pack("<II", len(text), 0x4E4F534A) + text + struct.pack("<II", len(data), 0x004E4942) + data
    return struct.pack("<III", 0x46546C67, 2, 12 + len(chunks)) + chunks


def tube(made: Shape, marks, sides: int, level: float, share: float, bend, wave, tones, crest: float = 0.0) -> None:
    reach, start = LOG_WIDE / 2 * share, made.rng.uniform(0.0, 3.0)
    rings, lines = [], []
    for x in marks:
        ring = []
        for k in range(sides + 1):
            turn = crest + math.tau * k / sides
            out = np.array((0.0, math.sin(turn), math.cos(turn)))
            thick = reach * (1.0 + max(0.0, wave(x, turn)) * (level == FINE))
            tone = tones(x, turn)
            ring.append(made.vertex((x, bend(x) + out[1] * thick, out[2] * thick), out, (tone, tone, tone), level, (x + LOG_LONG / 2 + start, reach * turn + start)))
        rings.append(ring)
        lines.append([tuple(made.rows[at][:3]) for at in ring[:-1]])
    for low, high in pairwise(rings):
        for k in range(sides):
            mid = crest + math.tau * (k + 0.5) / sides
            made.face([low[k], low[k + 1], high[k + 1], high[k]], (0.0, math.sin(mid), math.cos(mid)))
    for points, way in ((lines[0], -1.0), (lines[-1], 1.0)):
        made.flat(points, (way, 0.0, 0.0), (0.78, 0.72, 0.62), level, [(p[1] * 0.4, p[2]) for p in points])


def log(name: str) -> Shape:
    made = Shape(name)
    rng = made.rng
    half, bow = LOG_LONG / 2, rng.uniform(-0.02, 0.02)
    knots = [(rng.uniform(-0.8, 0.8) * half, rng.uniform(0, math.tau)) for _ in range(3)]
    bend = lambda x: bow * math.cos(math.pi * x / LOG_LONG)
    wave = lambda x, turn: 0.045 * math.sin(2 * turn + x * 0.9 + bow * 90) + 0.03 * math.sin(3 * turn - x * 1.7) + sum(0.07 * math.exp(-((x - at) / 0.18) ** 2 - (math.remainder(turn - way, math.tau) / 0.5) ** 2) for at, way in knots)
    tones = lambda x, turn: 0.93 + 0.07 * math.sin(turn + 0.4) - 0.34 * max(0.0, -math.sin(turn)) ** 2
    tube(made, np.linspace(-half, half, 4), 9, FINE, 1.01, bend, wave, tones)
    tube(made, (-half + 0.01, half - 0.01), 6, MIDDLE, 1.0, bend, wave, tones, math.pi / 2)
    tube(made, (-half + 0.03, half - 0.03), 4, CORE, 1.0, bend, wave, tones)
    return made


class Thatch:
    def __init__(self, name: str, roof: Roof):
        self.made, self.roof = Shape(name), roof
        self.slope = math.hypot(1.0, roof.rise)
        self.step = COURSE / self.slope
        self.sheets: dict[float, tuple] = {}

    def flow(self, x: float, z: float) -> int:
        ways = self.roof.ways(*self.roof.along(x, z))
        return min(range(4), key=lambda i: ways[i])

    def back(self, u: float, v: float, plane: int, by: float) -> tuple[float, float]:
        """The spot (u, v) moved `by` up the slope `plane`."""
        return {0: (u, v + by), 1: (u, v - by), 2: (u + by, v), 3: (u - by, v)}[plane]

    def marks(self, low: float, high: float, lead: tuple[float, float], detail: float) -> list[tuple[float, float]]:
        """The grid's lines from `low` to `high`, each with how proud the straw lies there: a pair at the foot of every course of the slopes that run this way."""
        middle, found = (low + high) / 2, {round(low, 4): 1.0, round(high, 4): 1.0}
        for edge, way, off in ((low, 1.0, lead[0]), (high, -1.0, lead[1])):
            if off == math.inf:
                continue
            limit = min((high - low) / 2, self.roof.half) if off == 0.0 else self.roof.half - off
            k = math.floor(off / self.step) + 1
            while (k * self.step - off) < limit - 0.12:
                at = edge + way * (k * self.step - off)
                for spot, proud in ((at - way * TIE, 0.0), (at, 1.0)):
                    if low + 0.05 < spot < high - 0.05:
                        found[round(spot, 4)] = proud
                k += 1
        found.setdefault(round(middle, 4), 0.0)
        spots = sorted(found)
        more = {}
        for a, b in pairwise(spots):
            count = math.ceil((b - a) / detail)
            more |= {round(a + (b - a) * i / count, 4): 0.5 for i in range(1, count)}
        return sorted({**more, **found}.items())

    def proud(self, up: float) -> float:
        share = (up + 1e-6) / self.step
        return STRAW_LIFT * (1.0 - (share - math.floor(share)))

    def world(self, u: float, v: float) -> tuple[float, float]:
        return (u, v) if self.roof.axis == "x" else (v, u)

    def normal(self, x: float, z: float) -> np.ndarray:
        d = 0.3
        return unit((-(self.roof.at(x + d, z) - self.roof.at(x - d, z)) / (2 * d), 1.0, -(self.roof.at(x, z + d) - self.roof.at(x, z - d)) / (2 * d)))

    def coat(self) -> None:
        roof, made, rng = self.roof, self.made, self.made.rng
        us = self.marks(*roof.long, (roof.lead(0), roof.lead(1)), 0.95)
        vs = self.marks(*roof.cross, (0.0, 0.0), 0.95)
        tints = {}
        drift = {(i, j): rng.uniform(-1.0, 1.0) for i in range(len(us)) for j in range(len(vs))}
        held, drifts, spots = {}, {}, {}
        flows = {(i, j): self.flow(*self.world((a[0] + b[0]) / 2, (c[0] + d[0]) / 2)) for i, (a, b) in enumerate(pairwise(us)) for j, (c, d) in enumerate(pairwise(vs))}
        meet = {(i, j): {flows[at] for at in ((i, j), (i - 1, j), (i, j - 1), (i - 1, j - 1)) if at in flows} for i in range(len(us)) for j in range(len(vs))}
        on_rim = lambda i, j: i in (0, len(us) - 1) or j in (0, len(vs) - 1)
        course = lambda i, j, plane: (plane, round(roof.ways(us[i][0], vs[j][0])[plane] / self.step), i if plane < 2 else j)
        still = {course(i + (by if plane > 1 else 0), j + (by if plane < 2 else 0), plane) for (i, j), planes in meet.items() if len(planes) > 1 for plane in planes for by in (-1, 0, 1)
                 if 0 <= i + (by if plane > 1 else 0) < len(us) and 0 <= j + (by if plane < 2 else 0) < len(vs)}

        def lift_of(i, j, plane):
            lines = (vs[j] if plane < 2 else us[i])[1]
            return 0.0 if lines == 0.0 and not on_rim(i, j) else STRAW_LIFT if lines == 1.0 else self.proud(roof.ways(us[i][0], vs[j][0])[plane])

        def spot_of(i, j, plane, rag):
            """Where the straw lies at a corner of the grid: one spot for every slope that meets there, so the coat has no slit."""
            seam = on_rim(i, j) or len(meet[i, j]) > 1
            key = (i, j) if seam else (i, j, plane)
            if key not in spots:
                (u, pu), (v, pv) = us[i], vs[j]
                lift = STRAW_LIFT if on_rim(i, j) else max(lift_of(i, j, each) for each in meet[i, j]) if seam else lift_of(i, j, plane)
                x, z = self.world(*self.back(u, v, plane, rag if not seam and (pv if plane < 2 else pu) in (0.0, 1.0) else 0.0))
                spots[key] = np.array((x, roof.at(x, z) + lift + 0.02 * drift[i, j] * (not on_rim(i, j)), z))
            return spots[key]

        def corner(i, j, plane):
            if (i, j, plane) in held:
                return held[i, j, plane]
            (u, pu), (v, pv) = us[i], vs[j]
            up = roof.ways(u, v)[plane]
            hip = sorted(roof.ways(u, v))
            line = course(i, j, plane)
            rag = 0.0 if on_rim(i, j) or line in still or hip[1] - hip[0] < 0.3 else drifts.setdefault(line, rng.uniform(-1.0, 1.0)) * (0.075 + 0.05 * roof.wear)
            lines = pv if plane < 2 else pu
            low = lines == 0.0 and not on_rim(i, j)
            at = spot_of(i, j, plane, rag)
            lay = int(up / self.step + 0.01 - (0.5 if low else 0.0))
            tint = tints.setdefault((plane, lay, i // 2 if plane < 2 else j // 2), list(np.array(MOSS if rng.random() < 0.05 * roof.wear else rng.choice(STRAW)) * rng.uniform(0.9 - 0.08 * roof.wear, 1.0)))
            shade = 0.56 if low else 1.0 if lines == 1.0 else 0.93
            across = u if plane < 2 else v
            held[i, j, plane] = made.vertex(at, self.normal(at[0], at[2]), [c * shade for c in tint], FINE, (up * self.slope + 0.7 * lay + plane, across))
            return held[i, j, plane]

        for (i, j), plane in flows.items():
            made.face([corner(i, j, plane), corner(i + 1, j, plane), corner(i + 1, j + 1, plane), corner(i, j + 1, plane)], (0.0, 1.0, 0.0))
        rag, foot = {}, {}
        for i, j in self.outline(len(us), len(vs)):
            x, z = self.world(us[i][0], vs[j][0])
            rag[i, j] = rng.uniform(-0.07, 0.07)
            foot[i, j] = np.array((*self.world(us[i][0] + self.inward(i, len(us)), vs[j][0] + self.inward(j, len(vs))), roof.at(x, z) - THICK + rag[i, j]))[[0, 2, 1]]
        self.rim([u for u, _ in us], [v for v, _ in vs], spots, foot, FINE)

    @staticmethod
    def outline(wide: int, high: int) -> list[tuple[int, int]]:
        """The corners of a grid's edge, once each, in turn all round."""
        return [(i, 0) for i in range(wide)] + [(wide - 1, j) for j in range(1, high)] + [(i, high - 1) for i in range(wide - 2, -1, -1)] + [(0, j) for j in range(high - 2, 0, -1)]

    @staticmethod
    def inward(at: int, count: int, by: float = 0.2) -> float:
        return by if at == 0 else -by if at == count - 1 else 0.0

    def plain(self, count: int, level: float, sunk: float, inset: float) -> None:
        """A coarse body of the whole thatch, closed all round: its sheet, its under side and the cut edge between them, `inset` inside the straw."""
        roof, made = self.roof, self.made
        us, vs, high = self.sheets[level] = self.laid(count, level, sunk, inset)
        over, foot = {}, {}
        for (i, j), y in high.items():
            x, z = self.world(us[i], vs[j])
            over[i, j] = np.array((x, y, z))
            foot[i, j] = np.array((*self.world(us[i] + self.inward(i, len(us)), vs[j] + self.inward(j, len(vs))), roof.at(x, z) - THICK + inset))[[0, 2, 1]]
        for up, spots in ((1.0, over), (-1.0, foot)):
            for i in range(len(us) - 1):
                for j in range(len(vs) - 1):
                    points = [spots[at] for at in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))]
                    plane = self.flow(*(sum(points) / 4)[[0, 2]])
                    tone = np.array(STRAW[1]) * (0.92 if up > 0 else 0.5)
                    ids = [made.vertex(p, self.normal(p[0], p[2]) * up, tone, level,
                                       (roof.ways(*roof.along(p[0], p[2]))[plane] * self.slope, roof.along(p[0], p[2])[0 if plane < 2 else 1])) for p in points]
                    made.face(ids, (0.0, up, 0.0))
        self.rim(us, vs, over, foot, level)

    def laid(self, count: int, level: float, sunk: float, inset: float) -> tuple:
        """The lines and heights of a coarse sheet: of `count` steps up a slope, or of more where so few would let it sag to the thatch's under side."""
        roof = self.roof
        us = self.few(roof.long, (roof.lead(0), roof.lead(1)), count)
        vs = self.few(roof.cross, (0.0, 0.0), count)
        vs = sorted({*vs, *(edge + way * roof.lead(end) for edge, way in zip(roof.cross, (1.0, -1.0), strict=True) for end in (0, 1) if 0.0 < roof.lead(end) < math.inf)})
        us, vs = ([line[0] + inset, *line[1:-1], line[-1] - inset] for line in (us, vs))
        self.sheets[level] = (us, vs, self.sheet(us, vs, sunk))
        sag = max(roof.at(*self.world(u, v)) - self.on_sheet(level, u, v) for u in np.linspace(us[0], us[-1], 40) for v in np.linspace(vs[0], vs[-1], 40))
        return self.sheets[level] if sag < THICK - LEAST_THICK else self.laid(count + 1, level, sunk, inset)

    def sheet(self, us: list[float], vs: list[float], sunk: float) -> dict[tuple[int, int], float]:
        """The heights of a coarse sheet over the lines `us` and `vs`: `sunk` under the thatch, and lower only where it would stand out of it."""
        high = {(i, j): self.roof.at(*self.world(u, v)) - sunk for i, u in enumerate(us) for j, v in enumerate(vs)}
        low = dict.fromkeys(high, 0.0)
        for i, ends in enumerate(pairwise(us)):
            for j, sides in enumerate(pairwise(vs)):
                proud = self.stands_proud(list(ends), list(sides))
                for spot in ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)):
                    low[spot] = max(low[spot], proud)
        return {spot: y - low[spot] for spot, y in high.items()}

    def on_sheet(self, level: float, u: float, v: float) -> float:
        us, vs, high = self.sheets[level]
        i, j = (min(len(line) - 2, max(0, bisect.bisect_right(line, at) - 1)) for line, at in ((us, u), (vs, v)))
        s, t = (min(1.0, max(0.0, (at - line[k]) / (line[k + 1] - line[k]))) for line, at, k in ((us, u, i), (vs, v, j)))
        p, q, r, w = high[i, j], high[i + 1, j], high[i + 1, j + 1], high[i, j + 1]
        return max(p + (q - p) * s + (r - q) * t if s > t else p + (w - p) * t + (r - w) * s, p + (q - p) * s + (w - p) * t if s + t < 1 else r + (w - r) * (1 - s) + (q - r) * (1 - t))

    def stands_proud(self, us: list[float], vs: list[float]) -> float:
        """How far a sheet laid over the lines `us` and `vs` stands over the thatch between them at most."""
        most, shares = 0.0, (0.2, 0.4, 0.6, 0.8)
        high = lambda u, v: self.roof.at(*self.world(u, v))
        for a, b in pairwise(us):
            for c, d in pairwise(vs):
                p, q, r, s = high(a, c), high(b, c), high(b, d), high(a, d)
                for i in shares:
                    for k in shares:
                        flat = max((p + (q - p) * i + (r - q) * k) if i > k else (p + (s - p) * k + (r - s) * i), (p + (q - p) * i + (s - p) * k) if i + k < 1 else (r + (s - r) * (1 - i) + (q - r) * (1 - k)))
                        most = max(most, flat - high(a + (b - a) * i, c + (d - c) * k))
        return most

    def few(self, span: tuple[float, float], lead: tuple[float, float], count: int) -> list[float]:
        low, high = span
        marks = {low, high, (low + high) / 2}
        for edge, way, off in ((low, 1.0, lead[0]), (high, -1.0, lead[1])):
            if off < math.inf:
                reach = min(self.roof.half - off, (high - low) / 2)
                marks |= {edge + way * reach * i / count for i in range(1, count + 1)}
        found = sorted(round(v, 4) for v in marks)
        found = [v for i, v in enumerate(found) if i == 0 or v - found[i - 1] > 0.05]
        widest = 9.0 / count
        return [a + (b - a) * i / k for a, b in pairwise(found) for k in [math.ceil((b - a) / widest)] for i in range(k)] + [found[-1]]

    def rim(self, us: list[float], vs: list[float], top: dict, foot: dict, level: float) -> None:
        """The cut edge of the straw all round, from the rim of the sheet `top` down to its foot, which is drawn in."""
        made, rng = self.made, self.made.rng
        ring = self.outline(len(us), len(vs))
        for k, (a, b) in enumerate(zip(ring, [*ring[1:], ring[0]], strict=True)):
            along = top[b] - top[a]
            out = np.array((along[2], 0.0, -along[0]))
            out = unit(out if out @ (top[a] - foot[a] + top[b] - foot[b]) > 0 else -out) - (0.0, 0.25, 0.0)
            tone = np.array(STRAW[k % 4]) * (rng.uniform(0.82, 0.95) if level == FINE else 0.88)
            run = [us[i] if a[1] == b[1] else vs[j] for i, j in (a, b, b, a)]
            made.face([made.vertex(p, out, tone * (0.5 if i > 1 else 1.0), level, (i // 2 * 0.5 + k * 0.3, run[i])) for i, p in enumerate((top[a], top[b], foot[b], foot[a]))], out)

    def crest(self) -> None:
        roof, made, rng = self.roof, self.made, self.made.rng
        middle = sum(roof.cross) / 2
        low, high = (edge + way * max(0.0, (roof.half - roof.lead(end)) if roof.lead(end) < math.inf else 0.0) for end, (edge, way) in enumerate(zip(roof.long, (1.0, -1.0), strict=True)))
        low, high = low + (0.14 if roof.lead(0) < math.inf else -0.14), high - (0.14 if roof.lead(1) < math.inf else -0.14)
        if high - low < LEAST:
            return
        cuts, at = [low], low
        while at < high - 0.75:
            at += rng.uniform(0.42, 0.8)
            cuts.append(at)
        cuts[-1] = high
        spot = lambda u, off, rise: np.array((*self.world(u, middle + off),)) if rise is None else np.insert(np.array(self.world(u, middle + off)), 1, roof.at(*self.world(min(roof.long[1], max(roof.long[0], u)), middle + off)) + rise)
        for way in (-1.0, 1.0):
            out = np.insert(np.array(self.world(0.0, way * roof.rise)), 1, 1.0)
            for a, b in pairwise(cuts):
                reach, tip, tone = rng.uniform(0.82, 1.05), rng.uniform(0.3, 0.7), np.array(rng.choice(STRAW)) * rng.uniform(0.84, 0.97)
                ring = [(a, 0.0, 0.24), (b, 0.0, 0.24), (b, way * (reach - rng.uniform(0.1, 0.26)), 0.2), (a + (b - a) * tip, way * reach, 0.19), (a, way * (reach - rng.uniform(0.1, 0.26)), 0.2)]
                points = [spot(*p) for p in ring]
                made.flat(points, out, tone, FINE, [(abs(p[1]) * self.slope + a, p[0]) for p in ring])
                made.flat([p - (0.0, 0.4, 0.0) for p in points], -out, tone * 0.52, FINE, [(abs(p[1]) * self.slope + a, p[0]) for p in ring])
                for p, q in ((2, 3), (3, 4), (1, 2), (4, 0), (0, 1)):
                    edge = [points[p], points[q], points[q] - (0.0, 0.4, 0.0), points[p] - (0.0, 0.4, 0.0)]
                    face = np.insert(np.array(self.world(0.0, way if p else -way) if 3 in (p, q) or (p, q) == (0, 1) else self.world(1.0 if p == 1 else -1.0, 0.0)), 1, -0.3 if 3 in (p, q) else 0.0)
                    made.flat(edge, face, tone * 0.52, FINE, [(0.0, 0.0), (0.4, 0.0), (0.4, 0.2), (0.0, 0.2)])
            for off in (0.34, 0.66):
                self.rod([spot(u, way * off, 0.215) for u in np.linspace(low, high, max(3, round((high - low) / 1.6)))])
            for a, b in pairwise(cuts):
                self.rod([spot(a + 0.08, way * 0.34, 0.22), spot(b - 0.08, way * 0.66, 0.22)])
        for level, wide in ((MIDDLE, 0.9), (CORE, 0.8)):
            lines = [low, *(u for u in self.sheets[level][0] if low + 0.05 < u < high - 0.05), high]
            over = lambda u, off, rise, level=level: np.insert(np.array(self.world(u, middle + off)), 1, self.on_sheet(level, u, middle + off) + rise)
            section = ((0.0, 0.12), (wide, 0.05), (0.0, -0.1), (-wide, 0.05))
            rings = [[over(u, *p) for p in section] for u in lines]
            for (a, one), (b, other) in pairwise(zip(lines, rings, strict=True)):
                for k, (p, q) in enumerate(zip(section, (*section[1:], section[0]), strict=True)):
                    way, up = 1.0 if p[0] + q[0] > 0 else -1.0, 1.0 if k in (0, 3) else -1.0
                    made.flat([one[k], other[k], other[(k + 1) % 4], one[(k + 1) % 4]], np.insert(np.array(self.world(0.0, way * roof.rise)), 1, 1.0) * up, np.array(STRAW[2]) * 0.85, level,
                              [(abs(p[0]), a), (abs(p[0]), b), (abs(q[0]), b), (abs(q[0]), a)])
            for ring, way in ((rings[0], -1.0), (rings[-1], 1.0)):
                for half in ((0, 1, 2), (0, 2, 3)):
                    made.flat([ring[k] for k in half], np.insert(np.array(self.world(way, 0.0)), 1, 0.0), np.array(STRAW[2]) * 0.7, level, [section[k] for k in half])

    def rod(self, path: list, reach: float = 0.028) -> None:
        for a, b in pairwise(path):
            side = unit(np.cross(b - a, (0.0, 1.0, 0.0))) * reach
            up = np.array((0.0, reach * 1.2, 0.0))
            for spot, way in ((a, a - b), (b, b - a)):
                self.made.flat([spot + side, spot + up, spot - side], way, (0.5, 0.42, 0.32), FINE, [(0.0, 0.0), (0.05, 0.0), (0.05, 0.05)])
            for p, q, out in ((side, up, side + up), (up, -side, up - side), (-side, side, -up)):
                self.made.flat([a + p, b + p, b + q, a + q], out, (0.5, 0.42, 0.32), FINE, [(0.0, 0.0), (1.0, 0.0), (1.0, 0.05), (0.0, 0.05)])

    def build(self, count: int = 5) -> Shape:
        """The whole thatch, its middle body of `count` steps up a slope, or of more where that leaves it too small a share of the near one."""
        self.coat()
        self.plain(count, MIDDLE, 0.1, 0.07)
        self.plain(3, CORE, 0.13, 0.11)
        self.crest()
        bold = sum(min(self.made.rows[at][9] for at in face) > 0.5 for face in self.made.faces)
        if bold > MIDDLE_SHARE * len(self.made.faces):
            return self.made
        self.made, self.sheets = Shape(self.made.name), {}
        return self.build(count + 1)


def roofs() -> dict[str, Roof]:
    found = {}
    for design in log_houses.table()["houses"]:
        plot = plot_houses.plots.Plot.read(design).base
        found[log_houses.look_of(log_houses.house_of(plot))["name"]] = plot_houses.roof_over(plot)
    return found


def parts() -> dict[str, Shape]:
    return {**{f"log-{word}": log(f"log-{word}") for word in "abc"}, **{f"thatch-{name}": Thatch(f"thatch-{name}", roof).build() for name, roof in roofs().items()}}


def rows() -> dict[str, dict]:
    whole = [1.0, 1.0, 1.0]
    folder = FOLDER.name + "/"
    held = {"vale_log": {"files": [f"{folder}log-{word}" for word in "abc"], "made": [LOG_LONG, LOG_WIDE, LOG_WIDE], "hold": [0.0, 0.0, 0.0], "size": [[0.2, 0.45, 0.45], [9.5, 0.7, 0.7]], "along": True, "takes": ["vale_log"]}}
    return held | {f"vale_thatch_{name}": {"files": [f"{folder}thatch-{name}"], "made": whole, "hold": [0.0, 0.0, 0.0], "size": [whole, whole], "takes": [f"vale_thatch_{name}"]} for name in roofs()}


def main() -> None:
    ask = argparse.ArgumentParser(description="Models the logs and the thatched roofs of the Beornings' log houses (data/house_kit/log_houses.json, docs/current/house-parts.md)")
    ask.add_argument("--out", default=str(FOLDER))
    given = ask.parse_args()
    Path(given.out).mkdir(parents=True, exist_ok=True)
    for name, made in parts().items():
        (Path(given.out) / f"{name}.glb").write_bytes(made.glb())
        level = np.array([row[9] for row in made.rows])
        marks = np.array([min(level[i] for i in face) for face in made.faces])
        print(f"log_parts: {name} {len(marks)} triangles, {int((marks > 0.5).sum())} middle, {int((marks > 0.9).sum())} far")


if __name__ == "__main__":
    main()
