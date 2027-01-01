"""An ice room's faces and floor are its ice (FIX.2042): the stone, the dirt and the tint of a room of rock beside it never lie over them.
They come in only close to the shared side, where the seam is mostly ice, and take over past it without a step. The rock's ochre staining
does not lie on ice either.

    python3 -m unittest tests.test_cave_ice_rooms
"""
import os
import sys
import unittest
from functools import partial
from types import SimpleNamespace
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.cave_shell import surface, tone  # noqa: E402
from bake.cave_shell.field import StoreyField, columns  # noqa: E402

ICE_AT, ROCK_AT, HALF = (0.0, 0.0), (0.0, 16.0), (8.0, 8.0)
SIDE = 8.0


def room(centre, stone, tint):
    return SimpleNamespace(centre=centre, half=HALF, stone=stone, tint=tint, tone="", owner="natural", name="", folk="",
                           overlays={})


def field(*members):
    inner = columns([(*r.centre, r.half[0] * 0.6, r.half[1] * 0.6) for r in members], 4)
    f = SimpleNamespace(members=list(members), clearance=lambda px, py: np.ones(px.shape), worked=[], shapes=SimpleNamespace(inner=inner))
    for name in ("apart", "lent", "height_weights", "stone_weights"):
        setattr(f, name, partial(getattr(StoreyField, name), f))
    return f


class IceRoomsTest(unittest.TestCase):
    def setUp(self):
        self.ice = room(ICE_AT, "ice", (1.0, 1.0, 1.0))
        self.rock = room(ROCK_AT, "", (0.4, 0.3, 0.2))
        self.both = field(self.ice, self.rock)
        self.px = np.array([-7.0, -2.0, 0.0, 3.0, 7.0])
        self.in_ice = np.array([7.0, 6.5, 6.0, 4.0, 0.0])

    def layers(self, py, floor=False):
        return tone.layers_at(self.both, self.px, py, floor)

    def test_no_rock_lies_on_the_ice_rooms_faces_or_floor(self):
        for floor in (False, True):
            got = self.layers(self.in_ice, floor)
            self.assertEqual(got[:, 0].tolist(), [tone.LAYERS.index("ice")] * 5)
            self.assertEqual(got[:, 2].tolist(), [255] * 5)
            self.assertEqual(got[:, 3 + tone.OVERLAYS.index("dirt")].tolist(), [0] * 5)

    def test_no_rock_tint_lies_on_the_ice(self):
        np.testing.assert_allclose(tone.at(self.both, self.px, self.in_ice), np.ones((5, 3)))

    def test_the_seam_at_the_shared_side_shows_both_and_mostly_ice(self):
        got = self.layers(np.full(5, SIDE))[2]
        self.assertEqual(got[:2].tolist(), [tone.LAYERS.index("ice"), tone.LAYERS.index("")])
        self.assertTrue(160 < got[2] < 200, got[2])

    def test_the_rock_takes_over_past_the_ice_rooms_side_without_a_step(self):
        py = SIDE + np.linspace(-2.0, 6.0, 81)
        px = np.zeros(py.shape)
        red = tone.at(self.both, px, py)[:, 0]
        self.assertAlmostEqual(red[0], 1.0)
        self.assertAlmostEqual(red[-1], 0.4, places=2)
        self.assertLess(np.max(np.abs(np.diff(red))), 0.06)
        self.assertEqual(tone.layers_at(self.both, px, py)[-1, 0], tone.LAYERS.index(""))

    def test_no_ochre_stains_the_ice(self):
        def warmth(member):
            f = field(member)
            f.blended, f.trunk = lambda px, py, what: np.ones(px.shape), False
            xs, ys = np.meshgrid(np.linspace(-8, 8, 60), np.linspace(-8, 8, 60))
            v = np.stack([xs.ravel(), np.resize(np.linspace(0, 6, 7), xs.size), -ys.ravel()], axis=1)
            with mock.patch.object(surface, "creased", lambda f, px, h, py, out: out):
                out = surface.shades(f, v)
            return out[:, 0] / out[:, 2]

        self.ice.trunk, self.rock.trunk, self.rock.centre = None, None, ICE_AT
        self.assertGreater(warmth(self.rock).max(), 1.3)
        self.assertLess(warmth(self.ice).max(), 1.1)

    def test_a_crust_of_ice_is_no_mineral_stain(self):
        for words in ("The walls are cold stone that is encrusted in many places by a thin layer of ice.",
                      "The fish are packed in a crust of ice.", "An icy crust covers the walls."):
            self.assertNotIn("mineral", tone.overlays_of_text(words), words)
        for words in ("The walls are encrusted with salt.", "The walls are encrusted with ice, and a vein of ore runs through the stone.",
                      "Frost and damp have left the rock with a hard crust."):
            self.assertIn("mineral", tone.overlays_of_text(words), words)

    def test_rooms_of_rock_blend_as_before(self):
        other = room(ICE_AT, "", (1.0, 1.0, 1.0))
        got = tone.at(field(other, self.rock), np.zeros(1), np.array([SIDE]))
        np.testing.assert_allclose(got[0], (0.7, 0.65, 0.6))


if __name__ == "__main__":
    unittest.main()
