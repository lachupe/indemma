# tier: unit
from __future__ import annotations

import unittest
from dataclasses import replace

from tests import house_lab_support
from tools.house_lab import bree, checks, fornost, parts as P, plan, town, town_dump
from tools.house_lab.plan import Face
from tools.house_lab.vary import Variation, vary


def setUpModule():
    house_lab_support.hold()


class BreeFace(unittest.TestCase):
    def test_patterns_produce_framing_pieces_and_pass_checks(self) -> None:
        base = plan.fixtures()["cottage"]
        for pattern, expected in (("posts", "top_rail"), ("braces", "brace"), ("cross", "brace")):
            f = replace(base, face=Face(pattern=pattern, infill="plank", paint="pale_blue", windows="shuttered"))
            doc = plan.build(f, 0)
            self.assertEqual(doc["diagnostics"], [])
            self.assertTrue(any(p["part"] == expected for p in doc["placements"]), pattern)
            self.assertTrue(any(p["part"] == "shutter" for p in doc["placements"]), pattern)
            self.assertEqual(checks.run_all(f, headings=(0, 90)), {})

    def test_window_styles_place_expected_details(self) -> None:
        base = plan.fixtures()["cottage"]
        for style, part in (("shuttered", "shutter"), ("multipane", "mullion"), ("boarded", "window_board")):
            f = replace(base, face=Face(pattern="posts", windows=style))
            doc = plan.build(f, 0)
            self.assertEqual(doc["diagnostics"], [])
            self.assertTrue(any(p["part"] == part for p in doc["placements"]), style)
            self.assertEqual(checks.run_all(f, headings=(0,)), {})

    def test_unknown_face_words_refused(self) -> None:
        base = plan.fixtures()["cottage"]
        for bad, code in (
            (Face(pattern="zigzag"), "face_pattern_unknown"),
            (Face(infill="marble"), "face_infill_unknown"),
            (Face(paint="neon"), "face_paint_unknown"),
            (Face(frame_paint="neon"), "face_frame_paint_unknown"),
            (Face(windows="stained"), "face_windows_unknown"),
        ):
            doc = plan.build(replace(base, face=bad), 0)
            self.assertIn(code, [d["code"] for d in doc["diagnostics"]])

    def test_vary_draws_face_while_preserving_stated_words(self) -> None:
        base = plan.fixtures()["cottage"]
        drawn = vary(base, Variation(7, 1.0))
        self.assertNotEqual(drawn.face.pattern, "")
        self.assertNotEqual(drawn.face.infill, "")
        self.assertNotEqual(drawn.face.windows, "")
        locked = vary(replace(base, face=Face(pattern="cross", infill="plank", paint="dark_brown", frame_paint="white",
                                              windows="boarded")), Variation(7, 1.0))
        self.assertEqual(locked.face.pattern, "cross")
        self.assertEqual(locked.face.infill, "plank")
        self.assertEqual(locked.face.paint, "dark_brown")
        self.assertEqual(locked.face.frame_paint, "white")
        self.assertEqual(locked.face.windows, "boarded")

    def test_touching_stretch_gets_no_framing_relief(self) -> None:
        base = plan.fixtures()["cottage"]
        touched = replace(base, touch=(("east", P.q(0), P.q(16)),),
                          face=Face(pattern="cross", infill="plaster", windows="shuttered"))
        doc = plan.build(touched, 0)
        self.assertEqual(doc["diagnostics"], [])
        east_relief = [p for p in doc["placements"] if p["part"] in ("top_rail", "stud", "brace", "shutter")
                       and p["origin"][0] > float(touched.size[0]) - 0.01]
        self.assertEqual(east_relief, [])

    def test_h5_and_h9_upper_storeys_have_street_openings(self) -> None:
        for key, room_key in (("h5", "h5-up"), ("h9", "h9-up")):
            f = town.fixtures()[key]
            self.assertTrue(any(o.room == room_key and o.side == "south" for o in f.openings), key)

    def test_dormers_gable_framing_and_old_ridge_sag(self) -> None:
        base = plan.fixtures()["cottage"]
        f = replace(base, face=Face(pattern="braces", infill="plank", paint="pale_blue"), dormers=2, old=True)
        doc = plan.build(f, 0)
        self.assertEqual(doc["diagnostics"], [])
        self.assertEqual(len(doc["roof"]["dormers"]), 2)
        parts = {p["part"] for p in doc["placements"]}
        self.assertIn("dormer_wall", parts)
        self.assertIn("dormer_roof", parts)
        self.assertIn("gable_beam", parts)
        self.assertIn("gable_post", parts)
        self.assertIn("bargeboard", parts)
        self.assertIn("window_sill", parts)
        self.assertIn("chimney_pot", parts)
        self.assertTrue(any(p["key"].endswith("/ridge-lo") for p in doc["placements"]))
        self.assertEqual(checks.run_all(f, headings=(0, 90)), {})

    def test_portcullis_and_thatch_eave_details(self) -> None:
        gate = fornost._south_gatehouse()
        gdoc = plan.build(gate, 0)
        self.assertEqual(gdoc["diagnostics"], [])
        self.assertTrue(any(p["part"] == "portcullis" for p in gdoc["placements"]))
        pony = bree._prancing_pony()
        pdoc = plan.build(pony, 0)
        self.assertEqual(pdoc["diagnostics"], [])
        self.assertTrue(any(p["part"] == "thatch_eave" for p in pdoc["placements"]))

    def test_fachwerk_blocks_bay_and_stoop(self) -> None:
        base = bree._westhill_house("fw-test", "test", 2, "plaster", "cream", "fachwerk", "bay")
        f = replace(base, look=plan.Look(pitch=58.0, covering="shingle"), stone_to=P.LEVEL / 2)
        doc = plan.build(f, 0)
        self.assertEqual(doc["diagnostics"], [])
        keys = [p["key"] for p in doc["placements"]]
        self.assertTrue(any(p["part"] == "mid_rail" for p in doc["placements"]))
        self.assertTrue(any("/bay-roof-top" in k for k in keys))
        self.assertTrue(any("/stoop-curb-l" in k for k in keys))
        self.assertEqual(checks.run_all(f, headings=(0,)), {})


class BreeMockup(unittest.TestCase):
    def test_bree_mockup_passes_town_and_house_checks(self) -> None:
        t = bree.build_bree()
        self.assertGreaterEqual(len(t.houses), 30)
        self.assertEqual(len(t.props), 0)
        self.assertEqual(len(t.rings), 0)
        faults = {k: v for k, v in town.town_faults(t).items() if k not in ("checklist", "rings", "props")}
        self.assertEqual(faults, {})
        for h in t.houses:
            self.assertEqual(checks.run_all(h.fixture, headings=(0,)), {}, h.key)
        doc = town_dump.build_dump(t)
        self.assertEqual(len(doc["houses"]), len(t.houses))
        self.assertEqual(len(doc["props"]), 0)


class FornostMockup(unittest.TestCase):
    def test_fornost_mockup_passes_town_and_house_checks(self) -> None:
        t = fornost.build_fornost()
        self.assertGreaterEqual(len(t.houses), 20)
        self.assertEqual(len(t.props), 0)
        faults = {k: v for k, v in town.town_faults(t).items() if k not in ("checklist", "rings", "props")}
        self.assertEqual(faults, {})
        for h in t.houses:
            self.assertEqual(checks.run_all(h.fixture, headings=(0,)), {}, h.key)
        doc = town_dump.build_dump(t)
        self.assertEqual(len(doc["houses"]), len(t.houses))


if __name__ == "__main__":
    unittest.main()
