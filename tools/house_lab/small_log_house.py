from __future__ import annotations

import math
import random
from collections.abc import Callable
from dataclasses import dataclass
from itertools import pairwise

import numpy as np

from tools.house_lab.log_houses import SIDES, THICK, Roof, side_of

LOG_OUT = 0.02
GROOVE, NOSE, CUT = 0.70, 1.10, 1.22
CORE_IN = 0.05
CORE_OVER = 0.25
STUB = 0.12
FRAME_OUT, PANE_OUT, BAR_OUT = 0.36, 0.44, 0.50
SHUTTER_OUT = 0.46
COURSES = 4
LAP, LAP_WIDE = 0.30, 0.16
STRAW = (1.0, 0.95, 0.90, 0.97)
FOOT_SHADE = 0.58
CREST_WIDE, CREST_RISE = 0.95, 0.30
BAND = 1.35


@dataclass
class Face:
    kind: str
    points: np.ndarray
    tones: np.ndarray
    normals: np.ndarray | None = None


def _newell(points: np.ndarray) -> np.ndarray:
    return sum((np.cross(b - points[0], c - points[0]) for b, c in pairwise(points[1:])), np.zeros(3))


def _merged(spans: list[tuple[float, float]], gap: float) -> list[tuple[float, float]]:
    found: list[list[float]] = []
    for low, high in sorted(spans):
        if found and low - found[-1][1] <= gap:
            found[-1][1] = max(found[-1][1], high)
        else:
            found.append([low, high])
    return [(low, high) for low, high in found]


class SmallLogHouse:
    def __init__(self, plot: dict, roof: Roof, tones: dict, sink: float, name: str):
        self.plot, self.roof, self.tones, self.sink = plot, roof, tones, sink
        self.rng = random.Random("small-log|" + name)
        self.rows = [*plot["miniature_ground"], *plot["placements"]]
        self.faces: list[Face] = []
        self.hidden: Callable[[np.ndarray], bool] = lambda _points: False
        self.runs = self._log_runs()
        self.wall = self._wall_faces()
        self.top = roof.top + CORE_OVER
        self.core = (-self.wall["west"] + CORE_IN, -self.wall["north"] + CORE_IN, self.wall["east"] - CORE_IN, self.wall["south"] - CORE_IN)
        self.gable_sides = ("west", "east") if roof.axis == "x" else ("north", "south")
        self.chimney = [row for row in self.rows if row["part"] in ("chimney", "chimney_cap")]

    def _log_runs(self) -> list[dict]:
        courses: dict[str, list[dict]] = {}
        for row in self.rows:
            if row["part"] == "vale_log" and "/beside/" not in row["key"] and "/inside/" not in row["key"]:
                courses.setdefault(row["key"].rpartition("/")[0], []).append(row)
        found = []
        for key, rows in courses.items():
            side = side_of(rows[0])
            if key.startswith("roof/logs-"):
                side = (("west", "east") if self.roof.axis == "x" else ("north", "south"))[int(key.split("/")[1][-1])]
            elif side not in key.split("/"):
                side = next(word for word in key.split("/") if word in SIDES)
            axis, way, _yaw = SIDES[side]
            for low, high in _merged([(r["origin"][2 - axis] - r["size"][0] / 2, r["origin"][2 - axis] + r["size"][0] / 2) for r in rows], 0.05):
                found.append({"side": side, "low": low, "high": high, "y": sum(r["origin"][1] for r in rows) / len(rows),
                              "reach": max(r["size"][1] for r in rows) / 2, "face": max(way * r["origin"][axis] for r in rows) - LOG_OUT,
                              "gable": key.startswith("roof/")})
        return found

    def _wall_faces(self) -> dict[str, float]:
        faces = {}
        for side, (axis, way, _yaw) in SIDES.items():
            found = [run["face"] for run in self.runs if run["side"] == side and not run["gable"]]
            if not found:
                found = [way * row["origin"][axis] + row["size"][2] / 2 for row in self.rows
                         if row["shape"] == "box" and row["part"] in ("wall", "wall_half", "plain_end") and side_of(row) == side]
            faces[side] = max(found)
        return faces

    def spot(self, side: str, along: float, y: float, out: float) -> np.ndarray:
        axis, way, _yaw = SIDES[side]
        at = np.array([along, y, along], float)
        at[axis] = way * (self.wall[side] + out)
        return at

    @staticmethod
    def outward(side: str) -> np.ndarray:
        axis, way, _yaw = SIDES[side]
        out = np.zeros(3)
        out[axis] = way
        return out

    @staticmethod
    def along(side: str) -> np.ndarray:
        out = np.zeros(3)
        out[2 - SIDES[side][0]] = 1.0
        return out

    def add(self, kind: str, points: list, out, tones, normals=None) -> None:
        points = np.asarray(points, float)
        tones = np.broadcast_to(np.asarray(tones, float), points.shape)
        normals = None if normals is None else np.asarray(normals, float)
        if _newell(points) @ np.asarray(out, float) < 0:
            points, tones = points[::-1], tones[::-1]
            normals = None if normals is None else normals[::-1]
        self.faces.append(Face(kind, points, tones, normals))

    def block(self, kind: str, side: str, span: tuple[float, float], rise: tuple[float, float], reach: tuple[float, float], tone, shown: str = "front sides top") -> None:
        a, b = span
        low, high = rise
        near, far = reach
        spot = lambda t, y, o: self.spot(side, t, y, o)
        if "front" in shown:
            self.add(kind, [spot(a, low, far), spot(b, low, far), spot(b, high, far), spot(a, high, far)], self.outward(side), tone)
        if "sides" in shown:
            for t, way in ((a, -1.0), (b, 1.0)):
                self.add(kind, [spot(t, low, near), spot(t, low, far), spot(t, high, far), spot(t, high, near)], self.along(side) * way, np.asarray(tone) * 0.86)
        if "top" in shown:
            self.add(kind, [spot(a, high, near), spot(b, high, near), spot(b, high, far), spot(a, high, far)], (0.0, 1.0, 0.0), np.asarray(tone) * 1.06)
        if "under" in shown:
            self.add(kind, [spot(a, low, near), spot(b, low, near), spot(b, low, far), spot(a, low, far)], (0.0, -1.0, 0.0), np.asarray(tone) * 0.6)

    def buries(self, points: np.ndarray) -> bool:
        x0, z0, x1, z1 = self.core
        if points[:, 0].min() < x0 or points[:, 0].max() > x1 or points[:, 2].min() < z0 or points[:, 2].max() > z1:
            return False
        if points[:, 1].max() < self.roof.top:
            return True
        middle = points.mean(axis=0)
        return all(y < self.roof.under(x, z) - 0.05 for x, y, z in (*points, middle))

    def body(self) -> None:
        x0, z0, x1, z1 = self.core
        tone = self.tones["log"] * GROOVE * 0.85
        corners = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
        for (a, b), (c, d) in zip(corners, [*corners[1:], corners[0]], strict=True):
            self.add("core", [(a, self.sink, b), (c, self.sink, d), (c, self.top, d), (a, self.top, b)], ((a + c - x0 - x1), 0.0, (b + d - z0 - z1)), tone)
        self.add("core", [(a, self.top, b) for a, b in corners], (0.0, 1.0, 0.0), tone)

    def crossing(self, side: str, end: float) -> tuple[float, float] | None:
        low, high = ("west", "east") if SIDES[side][0] == 2 else ("north", "south")
        other = high if end > 0 else low
        way = SIDES[other][1]
        corner = way * self.wall[other]
        return (corner, way) if way * (end - corner) > STUB else None

    def shown(self, run: dict) -> list[dict]:
        count = max(1, math.ceil((run["high"] - run["low"]) / 0.4))
        marks = np.linspace(run["low"], run["high"], count + 1)
        seen = [not self.hidden(np.array([self.spot(run["side"], t, run["y"] + up, 0.3) for t in ends for up in (-0.2, 0.2)])) for ends in pairwise(marks)]
        return [{**run, "low": low, "high": high} for low, high in _merged([ends for ends, clear in zip(pairwise(marks), seen, strict=True) if clear], 1e-6)]

    def logs(self) -> None:
        for run in [part for whole in self.runs for part in self.shown(whole)]:
            side, y, reach = run["side"], run["y"], run["reach"]
            shade = self.rng.uniform(0.93, 1.07)
            tone = self.tones["log"] * shade
            low, high = run["low"], run["high"]
            spot = lambda t, up, out, side=side: self.spot(side, t, up, out)
            groove, nose = tone * GROOVE, tone * NOSE
            out = self.outward(side)
            under, over = y - reach, y + reach
            for foot, lean in ((under, -0.6), (over, 0.6)):
                self.add("log", [spot(low, foot, LOG_OUT), spot(high, foot, LOG_OUT), spot(high, y, LOG_OUT + reach), spot(low, y, LOG_OUT + reach)],
                         out + (0.0, lean, 0.0), [groove, groove, nose, nose])
            if run["gable"]:
                continue
            for end in (low, high):
                crossed = self.crossing(side, end)
                if crossed is None:
                    continue
                corner, way = crossed
                for foot, lean in ((under, -0.6), (over, 0.6)):
                    self.add("log", [spot(corner, foot, LOG_OUT), spot(end, foot, LOG_OUT), spot(end, y, LOG_OUT - reach), spot(corner, y, LOG_OUT - reach)],
                             -out + (0.0, lean, 0.0), [groove, groove, nose, nose])
                self.add("log", [spot(end, under, LOG_OUT), spot(end, y, LOG_OUT + reach), spot(end, over, LOG_OUT), spot(end, y, LOG_OUT - reach)],
                         self.along(side) * way, tone * CUT)

    def bands(self) -> None:
        for side in SIDES:
            runs = [part for run in self.runs if run["side"] == side and not run["gable"] for part in self.shown(run)]
            if not runs:
                continue
            low, high = (self.core[0], self.core[2]) if SIDES[side][0] == 2 else (self.core[1], self.core[3])
            foot, top = min(r["y"] - r["reach"] for r in runs), max(r["y"] + r["reach"] for r in runs)
            count = max(1, round((top - foot) / BAND))
            marks = np.linspace(foot, top, count + 1)
            tone = self.tones["log"]
            for a, b in pairwise(marks):
                nose = (a + b) / 2
                for edge, lean in ((a, -0.6), (b, 0.6)):
                    self.add("log", [self.spot(side, low, edge, LOG_OUT), self.spot(side, high, edge, LOG_OUT),
                                     self.spot(side, high, nose, LOG_OUT + 0.28), self.spot(side, low, nose, LOG_OUT + 0.28)],
                             self.outward(side) + (0.0, lean, 0.0), [tone * GROOVE, tone * GROOVE, tone * NOSE, tone * NOSE])
            for end in (min(r["low"] for r in runs), max(r["high"] for r in runs)):
                crossed = self.crossing(side, end)
                if crossed is None:
                    continue
                corner, way = crossed
                span = (min(corner, end), max(corner, end))
                for out in (LOG_OUT - 0.2, LOG_OUT + 0.2):
                    self.add("log", [self.spot(side, span[0], foot, out), self.spot(side, span[1], foot, out), self.spot(side, span[1], top, out), self.spot(side, span[0], top, out)],
                             self.outward(side) * (out - LOG_OUT), tone * 0.9)
                self.add("log", [self.spot(side, end, foot, LOG_OUT - 0.2), self.spot(side, end, foot, LOG_OUT + 0.2), self.spot(side, end, top, LOG_OUT + 0.2), self.spot(side, end, top, LOG_OUT - 0.2)],
                         self.along(side) * way, tone)

    def gables(self, plain: bool) -> None:
        for row in self.rows:
            if row["part"] != "gable":
                continue
            points = np.asarray(row["points"], float) + row["origin"]
            side = self.gable_sides[int(points[:, SIDES[self.gable_sides[0]][0]].mean() > 0)]
            axis, way, _yaw = SIDES[side]
            face = points[way * points[:, axis] > (way * points[:, axis]).mean()]
            face[:, axis] = way * (self.wall[side] + (0.14 if plain else -0.02))
            self.add("log" if plain else "core", face, self.outward(side), self.tones["log"] * (0.93 if plain else GROOVE * 0.85))

    def footing(self) -> None:
        for side in SIDES:
            rows = [row for row in self.rows if row["part"] == "home_foot" and side_of(row) == side
                    and SIDES[side][1] * row["origin"][SIDES[side][0]] > self.wall[side]]
            across = 2 - SIDES[side][0]
            for low, high in _merged([(r["origin"][across] - r["size"][0] / 2, r["origin"][across] + r["size"][0] / 2) for r in rows], 0.05):
                count = max(1, round((high - low) / 6.0))
                marks = np.linspace(low, high, count + 1)
                heights = [self.rng.uniform(0.36, 0.62) for _ in marks]
                reaches = [self.rng.uniform(0.44, 0.60) for _ in marks]
                for i, (a, b) in enumerate(pairwise(marks)):
                    tone = self.tones["stone_foot"] * self.rng.uniform(0.86, 1.1)
                    top = [self.spot(side, a, heights[i], reaches[i] - 0.08), self.spot(side, b, heights[i + 1], reaches[i + 1] - 0.08)]
                    self.add("foot", [self.spot(side, a, self.sink, reaches[i]), self.spot(side, b, self.sink, reaches[i + 1]), top[1], top[0]], self.outward(side), tone)
                    self.add("foot", [top[0], top[1], self.spot(side, b, heights[i + 1] + 0.05, -0.02), self.spot(side, a, heights[i] + 0.05, -0.02)], (0.0, 1.0, 0.0), tone * 1.08)
                for t, h, r, way in ((low, heights[0], reaches[0], -1.0), (high, heights[-1], reaches[-1], 1.0)):
                    self.add("foot", [self.spot(side, t, self.sink, -0.02), self.spot(side, t, self.sink, r), self.spot(side, t, h, r - 0.08), self.spot(side, t, h + 0.05, -0.02)],
                             self.along(side) * way, self.tones["stone_foot"] * 0.88)

    def doors(self) -> list[dict]:
        found = []
        for row in self.plot["miniature_ground"]:
            if row["part"] == "door" and row["key"].endswith("/lintel"):
                side = side_of(row)
                found.append({"side": side, "at": row["origin"][2 - SIDES[side][0]], "half": row["size"][0] / 2, "head": row["origin"][1] - row["size"][1] / 2})
        return found

    def windows(self) -> list[dict]:
        return [{"side": side_of(row), "at": row["origin"][2 - SIDES[side_of(row)][0]], "y": row["origin"][1], "wide": row["size"][0], "high": row["size"][1]}
                for row in self.rows if row["part"] == "blind_glass"]

    def openings(self, fine: bool) -> None:
        timber, oak = self.tones["timber"], self.tones["door"]
        for door in self.doors():
            side, at, half, head = door["side"], door["at"], door["half"], door["head"]
            jamb = 0.34
            leaf_out = 0.16 if fine else FRAME_OUT
            self.block("door", side, (at - half, at + half), (self.sink, head), (0.0, leaf_out), oak, "front")
            if fine:
                for hand in (-1.0, 1.0):
                    a, b = sorted((at + hand * half, at + hand * (half + jamb)))
                    self.block("timber", side, (a, b), (self.sink, head), (0.0, FRAME_OUT), timber, "front sides")
                for share in (-0.33, 0.33):
                    self.block("door", side, (at + share * half - 0.06, at + share * half + 0.06), (0.0, head - 0.1), (0.0, leaf_out + 0.06), oak * 0.62, "front")
                self.block("timber", side, (at - half - jamb - 0.12, at + half + jamb + 0.12), (head, head + 0.42), (0.0, FRAME_OUT + 0.06), timber * 1.12, "front sides top")
            else:
                self.block("timber", side, (at - half - jamb, at + half + jamb), (head, head + 0.42), (0.0, FRAME_OUT), timber, "front")
        for pane in self.windows():
            side, at, y, wide, high = pane["side"], pane["at"], pane["y"], pane["wide"] / 2, pane["high"] / 2
            edge = 0.26
            self.block("timber", side, (at - wide - edge, at + wide + edge), (y - high - edge, y + high + edge), (0.0, FRAME_OUT), timber, "front top" if fine else "front")
            self.block("pane", side, (at - wide, at + wide), (y - high, y + high), (0.0, PANE_OUT), self.tones["pane"], "front")
            if fine:
                self.block("timber", side, (at - 0.07, at + 0.07), (y - high, y + high), (0.0, BAR_OUT), timber * 1.1, "front")
        for row in self.rows:
            if "/casing/" in row["key"]:
                continue
            side = side_of(row)
            across = 2 - SIDES[side][0] if side else 0
            span = (row["origin"][across] - row["size"][0] / 2, row["origin"][across] + row["size"][0] / 2)
            rise = (row["origin"][1] - row["size"][1] / 2, row["origin"][1] + row["size"][1] / 2)
            if row["part"] == "shutter":
                self.block("shutter", side, span, rise, (0.2, SHUTTER_OUT if fine else FRAME_OUT), self.tones["shutter"], "front top" if fine else "front")
            elif row["part"] == "sign_board":
                self.block("shutter", side, span, rise, (0.2, 0.62), self.tones["sign"], "front sides top under" if fine else "front")
            elif row["part"] == "home_timber" and fine:
                self.block("timber", side, span, rise, (0.0, 0.33), timber * 0.92, "front")

    def world(self, u: float, v: float) -> tuple[float, float]:
        return (u, v) if self.roof.axis == "x" else (v, u)

    def slope(self, u: float, v: float) -> np.ndarray:
        x, z = self.world(u, v)
        d = 0.35
        way = np.array([-(self.roof.at(x + d, z) - self.roof.at(x - d, z)) / (2 * d), 1.0, -(self.roof.at(x, z + d) - self.roof.at(x, z - d)) / (2 * d)])
        return way / np.linalg.norm(way)

    def ridge_ends(self) -> tuple[float, float]:
        low, high = self.roof.long
        reach = [max(0.0, self.roof.half - self.roof.lead(end)) if self.roof.lead(end) < math.inf else 0.0 for end in (0, 1)]
        return low + reach[0], high - reach[1]

    def lengths(self, fine: bool) -> list[float]:
        low, high = self.roof.long
        first, last = self.ridge_ends()
        marks = [low]
        if first > low:
            marks.append(first)
        count = max(1, round((last - first) / 4.4)) if fine else max(1, round((last - first) / 9.0))
        marks += [first + (last - first) * i / count for i in range(1, count)]
        if last < high:
            marks.append(last)
        return [*marks, high]

    def sheet(self, fine: bool) -> None:
        roof, rng = self.roof, self.rng
        us = self.lengths(fine)
        low, high = roof.cross
        middle = (low + high) / 2
        if fine:
            rows = [(low, LAP, 1.0)]
            for k in range(1, COURSES):
                at = low + roof.half * k / COURSES
                rows += [(at - LAP_WIDE, 0.0, FOOT_SHADE), (at, LAP, 1.0)]
            rows = [*rows, (middle, 0.0, 0.9), *((2 * middle - v, lift, shade) for v, lift, shade in reversed(rows))]
        else:
            rows = [(v, LAP / 2, 1.0) for v in (low, (low + middle) / 2, middle, (high + middle) / 2, high)]
        wide, tall = len(us), len(rows)
        rag = {(i, j): rng.uniform(-0.16, 0.16) for i in range(wide) for j in range(COURSES * 2 + 1)}
        lay = {}
        spots = {}
        for i, u in enumerate(us):
            for j, (v, lift, _shade) in enumerate(rows):
                inner = fine and 0 < j < tall - 1 and v != middle and 0 < i < wide - 1
                at = v + (rag[i, (j + 1) // 2 if j < tall // 2 else COURSES + (j - tall // 2 + 1) // 2] if inner else 0.0)
                x, z = self.world(u, at)
                spots[i, j] = np.array([x, roof.at(x, z) + lift + (rng.uniform(-0.05, 0.05) if fine else 0.0), z])
                lay[i, j] = self.slope(min(max(u, us[0] + 0.4), us[-1] - 0.4), at)
        straw = self.tones["thatch"]
        for i in range(wide - 1):
            for j in range(tall - 1):
                ring = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                tint = STRAW[rng.randrange(4)] * rng.uniform(0.93, 1.04) if fine else 1.0
                tones = np.array([straw * rows[b][2] * tint for _a, b in ring])
                points = np.array([spots[at] for at in ring])
                normals = np.array([lay[at] for at in ring])
                centre = points.mean(axis=0)
                real = roof.at(centre[0], centre[2]) + (rows[j][1] + rows[j + 1][1]) / 2
                order = (0, 1, 2, 3) if abs((points[0, 1] + points[2, 1]) / 2 - real) <= abs((points[1, 1] + points[3, 1]) / 2 - real) else (1, 2, 3, 0)
                for half in ((order[0], order[1], order[2]), (order[0], order[2], order[3])):
                    pick = list(half)
                    self.add("thatch", points[pick], (0.0, 1.0, 0.0), tones[pick], normals[pick])
        self.rim(us, [row[0] for row in rows], spots, fine)

    def rim(self, us: list[float], vs: list[float], spots: dict, fine: bool) -> None:
        wide, tall = len(us), len(vs)
        ring = [(i, 0) for i in range(wide)] + [(wide - 1, j) for j in range(1, tall)] + [(i, tall - 1) for i in range(wide - 2, -1, -1)] + [(0, j) for j in range(tall - 2, 0, -1)]
        straw = self.tones["thatch"]
        inward = lambda at, count: 0.22 if at == 0 else -0.22 if at == count - 1 else 0.0
        x0, z0, x1, z1 = self.core
        feet, walls = {}, {}
        for i, j in ring:
            x, z = self.world(us[i] + inward(i, wide), vs[j] + inward(j, tall))
            feet[i, j] = np.array([x, self.roof.at(*self.world(us[i], vs[j])) - THICK + (self.rng.uniform(-0.12, 0.06) if fine else 0.0), z])
            a, b = min(max(x, x0), x1), min(max(z, z0), z1)
            walls[i, j] = np.array([a, self.roof.under(a, b) - 0.04, b])
        for a, b in zip(ring, [*ring[1:], ring[0]], strict=True):
            along = spots[b] - spots[a]
            out = np.array([along[2], 0.0, -along[0]])
            if out @ (spots[a] - feet[a] + spots[b] - feet[b]) < 0:
                out = -out
            shade = self.rng.uniform(0.78, 0.92) if fine else 0.85
            self.add("thatch", [spots[a], spots[b], feet[b], feet[a]], out, [straw * shade, straw * shade, straw * shade * 0.7, straw * shade * 0.7])

        tucked = np.array([0.0, 0.22 if fine else 0.14, 0.0])
        middle = tall // 2
        turns = [middle // 2, middle, tall - 1 - middle // 2]
        bends = [*((i, 0) for i in (0, wide // 2, wide - 1)), *((wide - 1, j) for j in turns), *((i, tall - 1) for i in (wide - 1, wide // 2, 0)), *((0, j) for j in reversed(turns))]
        for a, b in zip(bends, [*bends[1:], bends[0]], strict=True):
            if min(math.hypot(*(walls[at] - feet[at])[[0, 2]]) for at in (a, b)) > 0.1:
                self.add("soffit", [feet[a] + tucked, feet[b] + tucked, walls[b], walls[a]], (0.0, -1.0, 0.0), straw * 0.42)

    def crest(self) -> None:
        roof = self.roof
        middle = sum(roof.cross) / 2
        low, high = self.ridge_ends()
        low, high = low - 0.12, high + 0.12
        count = max(2, round((high - low) / 2.3))
        cuts = np.linspace(low, high, count + 1)

        def spot(u: float, off: float, rise: float) -> np.ndarray:
            x, z = self.world(u, middle + off)
            inside = self.world(min(roof.long[1], max(roof.long[0], u)), middle + off)
            return np.array([x, roof.at(*inside) + rise, z])

        for i, (a, b) in enumerate(pairwise(cuts)):
            for way in (-1.0, 1.0):
                reach = way * (CREST_WIDE + (0.16 if (i % 2 == 0) == (way > 0) else -0.12))
                out = np.array([*self.world(0.0, way * roof.rise)])
                out = np.array([out[0], 1.0, out[1]])
                tone = self.tones["thatch"] * self.rng.uniform(0.74, 0.88)
                top = [spot(a, 0.0, CREST_RISE), spot(b, 0.0, CREST_RISE), spot(b, reach, CREST_RISE), spot(a, reach, CREST_RISE)]
                self.add("thatch", top, out, tone)
                side = self.world(0.0, way)
                self.add("thatch", [top[3], top[2], top[2] - (0.0, 0.42, 0.0), top[3] - (0.0, 0.42, 0.0)], (side[0], 0.0, side[1]), tone * 0.55)
        for end, way in ((low, -1.0), (high, 1.0)):
            side = self.world(way, 0.0)
            for reach in (-CREST_WIDE, CREST_WIDE):
                self.add("thatch", [spot(end, 0.0, CREST_RISE), spot(end, reach, CREST_RISE), spot(end, reach, -0.15), spot(end, 0.0, -0.15)],
                         (side[0], 0.0, side[1]), self.tones["thatch"] * 0.6)

    def stack(self, fine: bool) -> None:
        for row in self.chimney:
            kind = row["part"]
            x, y, z = row["origin"]
            half, rise = row["size"][0] / 2, row["size"][1] / 2
            tone = self.tones["stone"]
            low, high = y - rise, y + rise
            if kind == "chimney_cap" and fine:
                high -= 0.03
            corners = [(x - half, z - half), (x + half, z - half), (x + half, z + half), (x - half, z + half)]
            marks = np.linspace(low, high, 5) if kind == "chimney" and fine else (low, high)
            for (a, b), (c, d) in zip(corners, [*corners[1:], corners[0]], strict=True):
                for k, (foot, head) in enumerate(pairwise(marks)):
                    self.add("stack", [(a, foot, b), (c, foot, d), (c, head, d), (a, head, b)], (a + c - 2 * x, 0.0, b + d - 2 * z), tone * ((0.86, 1.02)[k % 2] if len(marks) > 2 else 0.94))
            if kind == "chimney_cap":
                self.add("stack", [(a, high, b) for a, b in corners], (0.0, 1.0, 0.0), tone * 1.06)
                flue = [(x + (a - x) * 0.55, y + rise, z + (b - z) * 0.55) for a, b in corners]
                if fine:
                    self.add("stack", flue, (0.0, 1.0, 0.0), tone * 0.25)
            if kind == "chimney_cap":
                self.add("stack", [(a, low, b) for a, b in corners], (0.0, -1.0, 0.0), tone * 0.6)

    def far(self) -> None:
        x0, z0, x1, z1 = self.core
        wall, straw = self.tones["log_mean"], self.tones["thatch_mean"]
        roof = self.roof
        corners = [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
        eave = roof.eave + LAP / 2
        for (a, b), (c, d) in zip(corners, [*corners[1:], corners[0]], strict=True):
            self.add("log", [(a, self.sink, b), (c, self.sink, d), (c, roof.top, d), (a, roof.top, b)], (a + c - x0 - x1, 0.0, b + d - z0 - z1), wall)
        first, last = self.ridge_ends()
        middle = sum(roof.cross) / 2
        point = lambda u, v, y: np.array([self.world(u, v)[0], y, self.world(u, v)[1]])
        ridge = [point(u, middle, roof.at(*self.world(u, middle)) + CREST_RISE) for u in (first, last)]
        low, high = roof.long
        for v in roof.cross:
            self.add("thatch", [point(low, v, eave), point(high, v, eave), ridge[1], ridge[0]], (0.0, 1.0, 0.0), straw)
        for end, (u, top) in enumerate(zip(roof.long, ridge, strict=True)):
            side = self.world(-1.0 if end == 0 else 1.0, 0.0)
            tone = straw if roof.lead(end) < math.inf else (wall + straw) / 2
            self.add("thatch", [point(u, roof.cross[0], eave), point(u, roof.cross[1], eave), top], (side[0], 0.5, side[1]), tone)

    def build(self, level: int) -> list[Face]:
        if level == 2:
            self.far()
            return self.faces
        if level == 1:
            self.tones = {**self.tones, "log": self.tones["log_mean"] * 2 / (GROOVE + NOSE), "thatch": self.tones["thatch_mean"]}
        self.body()
        fine = level == 0
        if fine:
            self.logs()
            self.footing()
        else:
            self.bands()
        self.gables(not fine)
        self.openings(fine)
        self.sheet(fine)
        if fine:
            self.crest()
        self.stack(fine)
        return self.faces


def mean_tone(faces: list[Face], kind: str) -> np.ndarray:
    total, weight = np.zeros(3), 0.0
    for face in faces:
        if face.kind == kind:
            area = float(np.linalg.norm(_newell(face.points)))
            total += face.tones.mean(axis=0) * area
            weight += area
    return total / weight
