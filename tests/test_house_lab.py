# tier: fast
import json
import math
import unittest
from fractions import Fraction

from tools.house_lab import checks, plan
from tools.house_lab import parts as P
from tools.house_lab.wall_fit import aperture, coverage_faults, fit_run

HEADINGS = (0, 90, 180, 270)


def by_key(doc):
    return {p["key"]: p for p in doc["placements"]}


class PlacementRules(unittest.TestCase):
    def setUp(self):
        self.table = plan.fixtures()
        self.cottage = self.table["cottage"]

    def test_same_input_same_plan(self):
        for h in HEADINGS:
            a = json.dumps(plan.build(self.cottage, h), sort_keys=True)
            b = json.dumps(plan.build(self.cottage, h), sort_keys=True)
            self.assertEqual(a, b)

    def test_aperture_order_does_not_change_the_plan(self):
        runs = tuple(plan.Run(r.name, r.start, r.end, tuple(reversed(r.apertures)), r.ends) for r in self.cottage.runs)
        flipped = plan.Fixture(**{**self.cottage.__dict__, "runs": runs})
        self.assertEqual(json.dumps(plan.build(self.cottage), sort_keys=True), json.dumps(plan.build(flipped), sort_keys=True))

    def test_every_piece_has_a_source_and_a_unique_key(self):
        doc = plan.build(self.cottage)
        keys = [p["key"] for p in doc["placements"]]
        self.assertEqual(len(keys), len(set(keys)))
        for p in doc["placements"]:
            self.assertTrue(p["source"].get("rule"), p["key"])
            self.assertEqual(len(p["origin"]), 3)
            self.assertEqual(len(p["size"]), 3)

    def test_four_headings_close_the_square(self):
        for h in HEADINGS:
            doc = plan.build(self.cottage, h)
            self.assertEqual(checks.loop_faults(doc), [], h)
            self.assertEqual(checks.solid_overlaps(doc), [], h)

    def test_heading_turns_every_piece_about_the_pivot(self):
        base = by_key(plan.build(self.cottage, 0))
        for h in HEADINGS:
            turned = by_key(plan.build(self.cottage, h))
            self.assertEqual(set(base), set(turned))
            a = math.radians(h)
            for key, p in base.items():
                x, y, z = p["origin"]
                want = (math.cos(a) * x + math.sin(a) * z, y, -math.sin(a) * x + math.cos(a) * z)
                for got, expect in zip(turned[key]["origin"], want):
                    self.assertAlmostEqual(got, expect, delta=checks.JOINT_TOLERANCE, msg=f"{key} at {h}")
                self.assertAlmostEqual((turned[key]["yaw"] - p["yaw"] - h) % 360 % 360, 0.0, delta=1e-6)

    def test_overlap_check_sees_a_doubled_post(self):
        doc = plan.build(self.cottage)
        post = next(p for p in doc["placements"] if p["part"] == "corner_post")
        doc["placements"].append(dict(post, key="extra/post"))
        self.assertTrue(checks.solid_overlaps(doc))

    def test_replacement_part_keeps_its_joints_and_its_neighbours(self):
        plain = by_key(plan.build(self.cottage))
        swapped = by_key(plan.build(self.cottage, 0, {"east/0-4": "beam"}))
        segment = "east/0-4/"
        for key, p in plain.items():
            if not key.startswith(segment):
                self.assertEqual(p, swapped[key], key)
        anchor = dict(swapped[segment + "anchor"], variant="block")
        self.assertEqual(anchor, plain[segment + "anchor"])
        self.assertIn(segment + "beam", swapped)
        self.assertEqual(checks.solid_overlaps(plan.build(self.cottage, 0, {"east/0-4": "beam"})), [])

    def test_unknown_variant_is_refused(self):
        with self.assertRaises(ValueError):
            plan.build(self.cottage, 0, {"east/0-4": "gold"})

    def test_detail_comes_off_alone(self):
        full = by_key(plan.build(self.cottage))
        bare = by_key(plan.build(self.cottage, 0, None, False))
        self.assertEqual({k for k in full if not k.startswith("detail/")}, set(bare))
        for key, p in bare.items():
            self.assertEqual(p, full[key])

    def test_reserved_volumes_are_placed(self):
        roles = {p["key"]: p["role"] for p in plan.build(self.cottage)["placements"]}
        self.assertEqual(roles["porch/envelope"], "reserve")
        self.assertEqual(roles["street/lamp"], "reserve")
        self.assertTrue(any(k.endswith("shutter-swing-left") for k in roles))
        self.assertTrue(any(k.endswith("/approach") for k in roles))
        sockets = {s["key"] for s in plan.build(self.cottage)["sockets"]}
        self.assertEqual(sockets, {"roof/chimney", "detail/sign"})


class WallFit(unittest.TestCase):
    def assert_run(self, result, rows):
        self.assertEqual(result.diagnostics, ())
        self.assertEqual(coverage_faults(result), [])
        got = [(s.start, s.end, s.part) for s in result.segments]
        self.assertEqual(got, [(P.q(a), P.q(b), part) for a, b, part in rows])

    def test_centred_surround(self):
        self.assert_run(fit_run("s", 16, [aperture("door", 8, 4, "w")]),
                        [(0, 4, "wall"), (4, 6, "wall_half"), (6, 10, "door"), (10, 12, "wall_half"), (12, 16, "wall")])

    def test_reserved_span_of_four_point_four(self):
        self.assert_run(fit_run("s", 16, [aperture("door", 8, "4.4", "w")]),
                        [(0, 4, "wall"), (4, "5.8", "plain_end"), ("5.8", "10.2", "gate"), ("10.2", 12, "plain_end"),
                         (12, 16, "wall")])

    def test_displaced_entrance(self):
        self.assert_run(fit_run("s", 16, [aperture("door", 11, 4, "w")]),
                        [(0, 4, "wall"), (4, 8, "wall"), (8, 9, "plain_end"), (9, 13, "door"), (13, 14, "plain_end"),
                         (14, 16, "wall_half")])

    def test_two_windows(self):
        self.assert_run(fit_run("s", 16, [aperture("window", 6, 4, "a"), aperture("window", 10, 4, "b")]),
                        [(0, 4, "wall"), (4, 8, "window"), (8, 12, "window"), (12, 16, "wall")])

    def test_every_door_offset_covers_exactly_once(self):
        centre = Fraction(33, 10)
        while centre <= Fraction(127, 10):
            result = fit_run("s", 16, [aperture("door", centre, 4, "w")], (True, True))
            self.assertEqual(result.diagnostics, (), str(centre))
            self.assertEqual(coverage_faults(result), [], str(centre))
            for s in result.segments:
                part = P.PARTS[s.part]
                if part.opening is not None or part.length is not None:
                    self.assertEqual(s.width, part.length)
            door = [s for s in result.segments if s.part == "door"]
            self.assertEqual([(door[0].start, door[0].end)], [(centre - 2, centre + 2)])
            centre += Fraction(1, 10)

    def test_impossible_fits_are_named(self):
        cases = {
            "aperture_in_corner_post": [aperture("door", "2.5", 4, "w")],
            "aperture_outside_run": [aperture("door", 15, 4, "w")],
            "apertures_overlap": [aperture("door", 7, 4, "w"), aperture("window", 9, 4, "x")],
            "no_part_for_aperture": [aperture("door", 8, 3, "w")],
        }
        for code, openings in cases.items():
            result = fit_run("s", 16, openings, (True, True))
            self.assertEqual([d.code for d in result.diagnostics][:1], [code])
            self.assertEqual(result.segments, ())

    def test_failing_fixtures_draw_nothing_and_say_why(self):
        for key, f in plan.fixtures().items():
            doc = plan.build(f)
            if key.startswith("fail-"):
                self.assertTrue(doc["diagnostics"], key)
                self.assertFalse([p for p in doc["placements"] if p["role"] in checks.SOLID_ROLES], key)
            else:
                self.assertEqual(checks.run_all(f), {}, key)

    def test_apertures_stay_clear_through_both_faces(self):
        for key in ("wall16-centred", "wall16-gate", "wall16-offset", "wall16-windows", "wall16-surround", "cottage"):
            for h in HEADINGS:
                doc = plan.build(plan.fixtures()[key], h)
                self.assertEqual(checks.clear_faults(doc), [], f"{key} {h}")
                clears = [p for p in doc["placements"] if p["role"] == "clear"]
                self.assertTrue(clears)
                for c in clears:
                    self.assertAlmostEqual(c["size"][2], float(P.WALL_DEPTH))

    def test_a_piece_in_the_opening_is_seen(self):
        doc = plan.build(plan.fixtures()["wall16-centred"])
        clear = next(p for p in doc["placements"] if p["role"] == "clear")
        doc["placements"].append(dict(clear, key="extra/block", role="solid"))
        self.assertTrue(checks.clear_faults(doc))


if __name__ == "__main__":
    unittest.main()
