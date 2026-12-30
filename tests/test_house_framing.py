# tier: unit
from __future__ import annotations

import itertools
import json
import math
import random
import unittest
from dataclasses import replace

import numpy as np

from tools.house_lab import bree, bree_crowns, checks, framing, plan
from tools.house_lab import parts as P

PIECES = json.loads((bree_crowns.ROOT / "data" / "house_kit" / "parts.json").read_text(encoding="utf-8"))["pieces"]
HIDES_BACK = {part for spec in PIECES.values() for part in spec.get("hides", {}).get("back", [])}
HIDES_ENDS = {part for spec in PIECES.values() for part in spec.get("hides", {}).get("ends", [])}
_BOX_SIGNS = np.array(list(itertools.product((-1, 1), repeat=3)), dtype=np.float64)
_BOX_WAYS = np.concatenate([np.eye(3), -np.eye(3)])
_BACK_XY = np.array([(x, y) for x in np.linspace(-0.9, 0.9, 7) for y in (-0.8, 0.0, 0.8)], dtype=np.float64)
_END_VZ = np.array([(v, z) for v in (-0.9, 0.0, 0.9) for z in (-0.9, 0.0, 0.9)], dtype=np.float64)


def faults(fixture: plan.Fixture) -> list[str]:
    doc = plan.build(fixture, 0)
    return [d["reason"] for d in doc["diagnostics"]] + checks.timber_faults(doc)


class Framing(unittest.TestCase):
    def test_every_timber_ends_on_a_timber(self) -> None:
        for pattern in framing.STYLES:
            for storeys in (1, 2):
                for ends in ("gable", "half", "hip"):
                    house = bree._westhill_house("house", "", storeys, "plaster", "cream", pattern, "shuttered")
                    self.assertEqual(faults(replace(house, roof_ends=ends)), [], f"{pattern} {storeys} {ends}")

    def test_the_planned_houses_stand_on_their_frames(self) -> None:
        for anchor, (make, _) in bree_crowns.NAMED_ANCHORS.items():
            self.assertEqual(faults(make()), [], anchor)
        for key, house in plan.fixtures().items():
            if not plan.build(house, 0)["diagnostics"]:
                for pattern in ("wilder_mann", "square_grid"):
                    self.assertEqual(faults(replace(house, face=plan.Face(pattern, "plaster"))), [], f"{key} {pattern}")

    def test_openings_anywhere_keep_the_frame_whole(self) -> None:
        dice = random.Random(633)
        for _ in range(300):
            low, high = framing.Post(0.0, 0.4, False), framing.Post(dice.uniform(5, 24), 0.0, False)
            high = framing.Post(high.start, high.start + 0.4, False)
            gaps, at = [], low.end + dice.uniform(0.3, 3)
            while at + 1.6 < high.start - 0.4:
                gaps.append(framing.Gap(at, at + 1.6, dice.choice((0.0, 1.2)), 3.0))
                at += 1.6 + dice.uniform(0.7, 6)
            for pattern in framing.STYLES:
                posts, fields = framing.posts_and_fields(low, high, gaps, framing.STYLES[pattern].panel)
                self.assertEqual([posts[0], posts[-1]], [low, high])
                self.assertEqual(len([f for f in fields if f.gap]), len(gaps))
                for a, b in itertools.pairwise(posts):
                    self.assertLessEqual(a.end, b.start + 1e-6)
                for gap in gaps:
                    self.assertFalse([p for p in posts if p.start < gap.end - 1e-6 and p.end > gap.start + 1e-6])
                for field in fields:
                    self.assertLessEqual(field.right.start - field.left.end, max(framing.STYLES[pattern].panel, 2.6) + 1e-6)
                for member in framing.wall(low, high, 0.3, 3.93, 4.15, gaps, pattern):
                    if member.kind != "brace":
                        self.assertFalse([g for g in gaps if _crosses(member, g)], f"{pattern} {member}")


def drawn(p: dict) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    pitch, yaw, roll = (math.radians(p.get(name) or 0.0) for name in ("pitch", "yaw", "roll"))
    (cp, sp), (cy, sy), (cr, sr) = ((math.cos(a), math.sin(a)) for a in (pitch, yaw, roll))
    turn = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cp, -sp], [0, sp, cp]]) @ np.array([[cr, -sr, 0], [sr, cr, 0], [0, 0, 1]])
    size = np.array(p["size"], float)
    deep = PIECES["beam"]["deep"].get(p["part"], size[2])
    origin = np.array(p["origin"], float) + turn @ np.array([0, 0, (deep - size[2]) / 2])
    return turn, origin, np.array([size[0], size[1], deep]) / 2


def solid_of(p: dict, geom: tuple[np.ndarray, np.ndarray, np.ndarray] | None = None) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    turn, origin, half = drawn(p) if geom is None else geom
    if p["shape"] == "box":
        ways = _BOX_WAYS @ turn.T
        corners = _BOX_SIGNS * half @ turn.T + origin
        return corners, ways, ways @ origin + np.tile(half, 2)
    corners = np.array(p["points"]) @ turn.T + origin
    ways = [np.cross(corners[f[1]] - corners[f[0]], corners[f[2]] - corners[f[0]]) for f in p["faces"]]
    ways = np.array([w / np.linalg.norm(w) * (1 if w @ (corners[f[0]] - corners.mean(axis=0)) > 0 else -1) for w, f in zip(ways, p["faces"], strict=False)])
    return corners, ways, np.array([w @ corners[f[0]] for w, f in zip(ways, p["faces"], strict=False)])


def hidden_spots(p: dict, geom: tuple[np.ndarray, np.ndarray, np.ndarray] | None = None) -> list[np.ndarray]:
    part = p["part"]
    has_back = part in HIDES_BACK
    has_ends = part in HIDES_ENDS
    if not (has_back or has_ends):
        return []
    turn, origin, half = drawn(p) if geom is None else geom
    along = 0 if half[0] >= half[1] else 1
    found = []
    if has_back:
        pts = np.empty((len(_BACK_XY), 3), dtype=np.float64)
        pts[:, 0] = _BACK_XY[:, 0] * half[0]
        pts[:, 1] = _BACK_XY[:, 1] * half[1]
        pts[:, 2] = -half[2] - 0.01
        found.append(pts)
    if has_ends:
        for end in (-1, 1):
            spots = np.empty((len(_END_VZ), 3), dtype=np.float64)
            spots[:, 0] = end * (half[along] + 0.01)
            spots[:, 1] = _END_VZ[:, 0] * half[1 - along]
            spots[:, 2] = _END_VZ[:, 1] * half[2]
            found.append(spots if along == 0 else spots[:, [1, 0, 2]])
    return [spots @ turn.T + origin for spots in found]


def exported(crown: dict) -> dict:
    rows = crown["miniature_ground"] + crown["placements"]
    return {"placements": [dict(p, roll=p.get("roll", 0.0), local={"origin": p["origin"], "yaw": p["yaw"]}) for p in rows]}


class ExportedFraming(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.crowns = json.loads(bree_crowns.OUT_PATH.read_text(encoding="utf-8"))["crowns"]

    def test_the_exported_timbers_meet(self) -> None:
        for anchor, crown in self.crowns.items():
            self.assertEqual(checks.timber_faults(exported(crown)), [], anchor)

    def test_the_frame_lies_on_the_wall_it_is_laid_on(self) -> None:
        cell = float(P.CELL)
        for anchor, crown in self.crowns.items():
            for room, sides in crown.get("frames", {}).items():
                x, y = crown["offsets"][crown["rooms"].index(room)]
                for side, frame in sides.items():
                    axis, hand, middle = {"north": (2, -1, -y), "south": (2, 1, -y), "east": (0, 1, x), "west": (0, -1, x)}[side]
                    half = cell / 2 * crown["size"][axis // 2]
                    for at in frame["rows"]:
                        p = crown["miniature_ground"][at]
                        if p["part"] in framing.TIMBERS:
                            back = hand * (p["origin"][axis] - cell * middle) - half - p["size"][2] / 2
                            self.assertAlmostEqual(back, frame["out"], delta=0.011, msg=f"{anchor} {side} {p['key']}")

    def test_a_hidden_face_has_something_solid_behind_it(self) -> None:
        for anchor, crown in self.crowns.items():
            rows = [q for q in crown["miniature_ground"] + crown["placements"] if q["shape"] in ("box", "hull") and q.get("material") != "glass"]
            geoms = [drawn(p) for p in rows]
            solids = [solid_of(p, g) for p, g in zip(rows, geoms, strict=True)]
            low = np.array([s[0].min(axis=0) for s in solids])
            high = np.array([s[0].max(axis=0) for s in solids])
            for at, (p, g) in enumerate(zip(rows, geoms, strict=True)):
                for spots in hidden_spots(p, g):
                    near = np.nonzero(((low <= spots.max(axis=0) + 0.05) & (high >= spots.min(axis=0) - 0.05)).all(axis=1))[0]
                    held = [np.all(spots @ solids[i][1].T <= solids[i][2] + 0.02, axis=1) for i in near if i != at]
                    self.assertTrue(held and np.any(held, axis=0).all(), f"{anchor} {p['key']}")

    def test_a_ground_row_belongs_to_one_side(self) -> None:
        for anchor, crown in self.crowns.items():
            rows = [at for sides in crown.get("frames", {}).values() for frame in sides.values() for at in frame["rows"]]
            self.assertEqual(len(rows), len(set(rows)), anchor)

    def test_no_storey_stands_behind_a_free_ground_wall(self) -> None:
        for size in ((1.0, 1.0), (1.25, 1.0)):
            rows = {"1": [0.0, 0.0, *size, 0, 0.0, 1, "", "roofed", "INDOORS"], "2": [size[0], 0.0, 1.0, 1.0, 0, 0.0, 1, "", "roofed", "INDOORS"],
                    "3": [0.0, -1.0, 1.0, 1.0, 0, 0.0, 1, "", "open", "CITY"]}
            crown = bree_crowns._extract_crown(bree._westhill_house("house", "", 2, "plaster", "cream", "posts", "shuttered"), (8.0, 8.0), ["1"], [(0, 0)], {}, rows)
            face, edge = float(bree_crowns.WALL_FACE), size[0] * float(P.CELL) / 2
            walls = [p for p in crown["placements"] if p["part"] in ("wall", "plain_end")]
            spans = [(p["size"][0], p["size"][2]) if p["yaw"] % 180 == 0 else (p["size"][2], p["size"][0]) for p in walls]
            reach = {"east": max(p["origin"][0] + wide / 2 for p, (wide, _) in zip(walls, spans, strict=False)), "west": min(p["origin"][0] - wide / 2 for p, (wide, _) in zip(walls, spans, strict=False)),
                     "south": max(p["origin"][2] + deep / 2 for p, (_, deep) in zip(walls, spans, strict=False)), "north": min(p["origin"][2] - deep / 2 for p, (_, deep) in zip(walls, spans, strict=False))}
            self.assertAlmostEqual(reach["east"], edge, places=2)
            self.assertAlmostEqual(reach["west"], -edge - face, places=2)
            self.assertAlmostEqual(reach["south"], 8 + face + float(P.TIMBER_HOUSE.jetty[0]), places=2)
            self.assertAlmostEqual(reach["north"], -8 - face, places=2)

    def test_only_exposed_faces_grow_and_the_anchor_stays_on_the_same_room(self) -> None:
        fixture = bree._westhill_house("house", "", 2, "plaster", "cream", "posts", "shuttered")
        face = bree_crowns.WALL_FACE
        for side in bree_crowns.SIDES:
            around = {name: {"out": name == side, "street": False, "held": []} for name in bree_crowns.SIDES}
            grown, anchor = bree_crowns.stood_out(fixture, (8.0, 8.0), around)
            axis = 0 if side in ("east", "west") else 1
            self.assertEqual(grown.size[axis], fixture.size[axis] + face)
            self.assertEqual(grown.size[1 - axis], fixture.size[1 - axis])
            self.assertAlmostEqual(anchor[axis], 8.0 + (float(face) if side in ("west", "north") else 0.0))
            self.assertAlmostEqual(anchor[1 - axis], 8.0)


def _crosses(member: framing.Member, gap: framing.Gap) -> bool:
    upright = member.start[0] == member.end[0]
    half = member.wide / 2
    t0, t1 = sorted((member.start[0], member.end[0]))
    y0, y1 = sorted((member.start[1], member.end[1]))
    if upright:
        t0, t1 = t0 - half, t1 + half
    else:
        y0, y1 = y0 - half, y1 + half
    return t0 < gap.end - 1e-6 and t1 > gap.start + 1e-6 and y0 < gap.head - 1e-6 and y1 > gap.sill + 1e-6


if __name__ == "__main__":
    unittest.main()
