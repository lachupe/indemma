"""BAKE.5 P2: the client's rim test and the bake's plate agree on what is on a plate.

The client (src/runtime/ground/room_ground.gd holds()) calls a point of radius PROP_RADIUS on the plate where
|offset| + PROP_RADIUS <= radius_toward(angle) - RIM_MARGIN, the radius being the bake's published rim (surface.json plates `rim`,
surface_plates.rim_of(): where plate_sd last crosses 0 at 32 bearings) eased linearly bearing to bearing. Wherever the client says a point is
on the plate, the bake's plate_sd must be <= -RIM_MARGIN (inside, with the margin to spare). Synthetic plates, no map.

    python3 -m unittest tests.test_plate_rim_contract
"""
import math
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import numpy as np  # noqa: E402
from bake.surface.surface_plates import RIM_BEARINGS, plate_sd, rim_of  # noqa: E402

PROP_RADIUS = 1.0   # room_ground.gd PROP_RADIUS
RIM_MARGIN = 0.3    # room_ground.gd RIM_MARGIN


def radius_toward(radii, angle):
    """Port of PlateRim.radius_toward(): the rim's radii eased linearly, bearing to bearing (radians from east, counter clockwise)."""
    count = len(radii)
    turns = (angle % math.tau) / (math.tau / count)
    first = int(math.floor(turns)) % count
    t = turns - math.floor(turns)
    return radii[first] + (radii[(first + 1) % count] - radii[first]) * t


def holds(radii, east, north, radius=PROP_RADIUS):
    """Port of RoomGround.holds() for a plate centred on the origin."""
    return math.hypot(east, north) + radius <= radius_toward(radii, math.atan2(north, east)) - RIM_MARGIN + 0.0001


def blob(radii, w=16.0, h=16.0, rects=(), clip=None, cap=7.0, least=3.0, phase=(1.3, 2.9), kind="blob", cls="field"):
    half_w, half_h = w / 2.0 - 0.9, h / 2.0 - 0.9
    return {"kind": kind, "cls": cls, "radii": [float(min(max(v, least), cap)) for v in radii], "phase": phase, "least": least, "cap": cap,
            "rects": list(rects), "clip": clip or (half_w, half_w, half_h, half_h), "w": w, "h": h, "ci": 3, "cj": 4}


def samples():
    for step in range(720):
        angle = step * math.tau / 720.0
        for radius in np.arange(0.0, 12.0, 0.05):
            yield float(radius * math.cos(angle)), float(radius * math.sin(angle))


def disagreements(plate):
    """[(east, north, shortfall)] of every sample point the client holds whose plate_sd is not <= -RIM_MARGIN (shortfall = sd + RIM_MARGIN)."""
    radii = rim_of(plate)
    found = [(e, n) for e, n in samples() if holds(radii, e, n)]
    if not found:
        return []
    sd = plate_sd(plate, np.array([e for e, _ in found]), np.array([n for _, n in found]))
    return [(e, n, float(v) + RIM_MARGIN) for (e, n), v in zip(found, sd) if v > -RIM_MARGIN]


class PlateRimContract(unittest.TestCase):
    def check(self, plate):
        bad = disagreements(plate)
        self.assertFalse(bad, "%d points the client holds are not inside the bake's plate by %.1f; worst %.3f units short"
                         % (len(bad), RIM_MARGIN, max((s for _, _, s in bad), default=0.0)))

    def test_the_client_port_matches_the_clients_numbers(self):
        # the port itself: an even plate is a circle; between two radii the radius is their line
        self.assertAlmostEqual(radius_toward([4.0] * RIM_BEARINGS, 1.234), 4.0)
        self.assertAlmostEqual(radius_toward([4.0, 6.0] + [4.0] * (RIM_BEARINGS - 2), math.tau / RIM_BEARINGS / 2.0), 5.0)
        self.assertTrue(holds([4.0] * RIM_BEARINGS, 2.6, 0.0))
        self.assertFalse(holds([4.0] * RIM_BEARINGS, 2.8, 0.0))

    def test_a_blob_with_wobble(self):
        # the margins (prop radius and rim margin, 1.3 units) cover the wobble (12 percent) and the cosine against the line
        self.check(blob([5.0, 3.5, 6.5, 4.0, 5.5, 3.2, 6.0, 4.5]))

    def test_a_blob_with_rects(self):
        self.check(blob([5.0, 3.5, 6.5, 4.0, 5.5, 3.2, 6.0, 4.5], rects=[(-1.0, 0.0, 9.0, 1.0), (-1.0, -9.0, 1.0, 0.0)]))

    def test_a_blob_with_clip(self):
        # a squeezed room: cap SQUEEZE_SHARE * short side, the clip at 0.9 inside its half
        self.check(blob([3.6] * 8, w=8.0, h=8.0, cap=3.6, clip=(3.1, 3.1, 3.1, 3.1)))

    def test_a_built_plate(self):
        self.check(blob([5.4] * 8, w=12.0, h=12.0, kind="built", cap=5.4))


if __name__ == "__main__":
    unittest.main()
