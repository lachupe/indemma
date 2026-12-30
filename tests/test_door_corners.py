"""FEAT.888: a gate of the house parts and the leaf hung in it have one shape, so no sky shows in the corners of the doorway."""
# reads: tree
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from bake.edges import way_opening  # noqa: E402
from bake.room_rules import wall_kits  # noqa: E402
from tools import doorway_openings  # noqa: E402

CELL = 0.02
CORNER = 0.6
LEAST = 0.06
PLAIN = "../house_parts/mannish/door-leaf"
BARS_STEP = 0.25
BARS_SHORT = 0.15
BESIDE = 0.15
OVERLAPPED = 2.15
TALL_CHECKED = 4.0


def mesh(name):
    return doorway_openings.triangles(os.path.join(ROOT, "assets", name + ".glb"))


def hung(leaf, opening, pair):
    low, high = leaf.reshape(-1, 3).min(axis=0), leaf.reshape(-1, 3).max(axis=0)
    halves = 2 if pair else 1
    wide = opening["width"] / halves
    out = []
    for k in range(halves):
        placed = (leaf - low) / (high - low)
        if pair and not k:
            placed[..., 0] = 1.0 - placed[..., 0]
        placed *= (wide, opening["height"], 1.0)
        placed[..., 0] += -opening["width"] / 2 + k * wide
        out.append(placed)
    return np.concatenate(out)


def sky(gate, leaf, opening):
    """m2 of the doorway's two top corners that neither the gate nor its leaf covers."""
    half, high = opening["width"] / 2, opening["height"]
    xs = np.arange(-half + CELL / 2, half, CELL)
    ys = np.arange(high - CORNER + CELL / 2, high, CELL)
    xs = xs[np.abs(xs) > half - CORNER]
    return float((~(doorway_openings.covered(gate, xs, ys) | doorway_openings.covered(leaf, xs, ys))).sum()) * CELL ** 2


def gates():
    plain = wall_kits.leaf_from({"file": PLAIN, "size": [2.62, 3.36, 0.25]})
    looks = wall_kits.part("look_gates")["models"]
    for kit in ("cut_rock", "lorien_guard", "orc_logs", "orc_stone"):
        yield kit, wall_kits.path_of(kit, "gate")[len("res://assets/"):-4], wall_kits.leaf_of(kit) or plain
    yield "timber look", looks["timber"], wall_kits.leaf_from({"leaf": "timber_gate"})
    yield "rough look", looks["rough"], plain
    yield "earth look", looks["earth"], plain


def short_of_head(gate, leaf, opening):
    """The most the leaf's top stays under the opening's head, over strips BARS_STEP wide."""
    half = opening["width"] / 2
    xs = np.arange(-half + CELL / 2, half, CELL)
    ys = np.arange(CELL / 2, opening["height"] + CELL, CELL)
    frame = doorway_openings.covered(gate, xs, ys) & (ys > opening["height"] / 2)[:, None]
    head = np.where(frame.any(axis=0), ys[frame.argmax(axis=0)], ys[-1])
    bars = doorway_openings.covered(leaf, xs, ys)
    top = np.where(bars.any(axis=0), ys[::-1][bars[::-1].argmax(axis=0)], 0.0)
    strips = int(round(BARS_STEP / CELL))
    return max(float(head[k:k + strips].min() - top[k:k + strips].max()) for k in range(0, len(xs) - strips + 1, strips))


class DoorCorners(unittest.TestCase):
    def openings(self, gate):
        got = doorway_openings.measure(os.path.join(ROOT, "assets", gate + ".glb"))
        self.assertTrue(got, gate)
        return got

    def test_each_leaf_has_the_shape_of_its_opening(self):
        for name, gate, leaf in gates():
            with self.subTest(name):
                opening = self.openings(gate)
                pair = bool(leaf.get("pair", False))
                file = way_opening.model_name(leaf)
                self.assertTrue(way_opening.model_fits(file, pair, True, opening))
                self.assertLessEqual(sky(mesh(gate), hung(mesh(file), opening, pair), opening), LEAST)

    def test_the_iron_bars_reach_the_arch_and_the_floor(self):
        gate = wall_kits.part("look_gates")["models"]["rough"]
        opening = self.openings(gate)
        leaf = wall_kits.leaf_from({"leaf": "iron_gate"})
        bars = hung(mesh(way_opening.model_name(leaf)), opening, True)
        self.assertLessEqual(short_of_head(mesh(gate), bars, opening), BARS_SHORT)
        self.assertLessEqual(float(mesh(way_opening.model_name(leaf))[..., 1].min()), CELL)

    def test_no_sky_shows_through_a_gate_beside_its_opening(self):
        for name, gate, _leaf in gates():
            with self.subTest(name):
                half = self.openings(gate)["width"] / 2
                xs = np.arange(half + BESIDE, OVERLAPPED, CELL / 2)
                xs = np.concatenate([-xs, xs])
                ys = np.arange(CELL * 10, TALL_CHECKED, CELL * 2)
                self.assertEqual(int((~doorway_openings.covered(mesh(gate), xs, ys)).sum()), 0)

    def test_an_arched_leaf_in_a_square_opening_is_caught(self):
        gate = wall_kits.path_of("lorien_guard", "gate")[len("res://assets/"):-4]
        opening = self.openings(gate)
        arched = "house_parts/mannish/door-leaf"
        self.assertFalse(way_opening.model_fits(arched, False, True, opening))
        self.assertGreater(sky(mesh(gate), hung(mesh(arched), opening, False), opening), LEAST * 3)


if __name__ == "__main__":
    unittest.main()
