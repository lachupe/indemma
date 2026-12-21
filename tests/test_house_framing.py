# tier: unit
from __future__ import annotations

import random
import unittest
from dataclasses import replace

from tools.house_lab import bree, bree_crowns, checks, framing, plan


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
                for a, b in zip(posts, posts[1:]):
                    self.assertLessEqual(a.end, b.start + 1e-6)
                for gap in gaps:
                    self.assertFalse([p for p in posts if p.start < gap.end - 1e-6 and p.end > gap.start + 1e-6])
                for field in fields:
                    self.assertLessEqual(field.right.start - field.left.end, max(framing.STYLES[pattern].panel, 2.6) + 1e-6)
                for member in framing.wall(low, high, 0.3, 3.93, 4.15, gaps, pattern):
                    if member.kind != "brace":
                        self.assertFalse([g for g in gaps if _crosses(member, g)], f"{pattern} {member}")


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
