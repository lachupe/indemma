# tier: fast
import ast
import json
import math
import unittest
import unittest.mock
from dataclasses import fields, replace
from fractions import Fraction
from pathlib import Path

from tests import house_lab_support
from tools.house_lab import checks, footprint, plan, roof, town
from tools.house_lab import parts as P
from tools.house_lab.wall_fit import aperture, coverage_faults, fit_run

HEADINGS = (0, 90, 180, 270)


def by_key(doc):
    return {p["key"]: p for p in doc["placements"]}


def setUpModule():
    house_lab_support.hold()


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
        post = next(p for p in doc["placements"] if p["part"] in P.POST_PARTS)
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
        self.assert_run(fit_run("s", 16, [aperture("window", 4, 4, "a"), aperture("window", 12, 4, "b")]),
                        [(0, 2, "wall_half"), (2, 6, "window"), (6, 10, "wall"), (10, 14, "window"), (14, 16, "wall_half")])

    def test_touching_surrounds_are_refused(self):
        result = fit_run("s", 16, [aperture("window", 6, 4, "a"), aperture("window", 10, 4, "b")])
        self.assertEqual([d.code for d in result.diagnostics], ["surrounds_too_close"])
        self.assertEqual(result.segments, ())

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
                    self.assertAlmostEqual(c["size"][2], float(P.MEASURES[doc["inputs"]["family"]].wall_depth))

    def test_a_piece_in_the_opening_is_seen(self):
        doc = plan.build(plan.fixtures()["wall16-centred"])
        clear = next(p for p in doc["placements"] if p["role"] == "clear")
        doc["placements"].append(dict(clear, key="extra/block", role="solid"))
        self.assertTrue(checks.clear_faults(doc))


def _rooms(*rows) -> plan.Fixture:
    rooms = tuple(plan.room(*row) for row in rows)
    return plan.Fixture("probe", "probe", rooms=rooms, size=(P.q(48), P.q(48)), pivot=(P.q(16), P.q(16)))


def _post_faults(f) -> dict:
    return {k: v for k, v in checks.run_all(f).items() if not k.endswith(" reach")}


class VertexPosts(unittest.TestCase):
    def test_an_l_has_outside_corners_one_inside_corner_and_one_tee(self):
        f = _rooms(("a", 0, 0, 32, 16), ("b", 0, 16, 16, 32))
        kinds = sorted(v.kind for v in footprint.vertices_of(list(f.rooms)).values())
        self.assertEqual(kinds, ["inside", "outside", "outside", "outside", "outside", "outside", "tee"])
        self.assertEqual(_post_faults(f), {})

    def test_an_interior_tee_where_a_room_meets_two_others(self):
        f = _rooms(("a", 0, 0, 16, 16), ("b", 16, 0, 32, 16), ("c", 8, 16, 24, 32))
        table = footprint.vertices_of(list(f.rooms))
        self.assertEqual(table[(0, (P.q(16), P.q(16)))].kind, "tee")
        self.assertEqual(table[(0, (P.q(16), P.q(16)))].part, "post_tee")
        self.assertEqual(_post_faults(f), {})

    def test_a_cross_where_four_cells_meet(self):
        f = _rooms(("a", 0, 0, 16, 16), ("b", 16, 0, 32, 16), ("c", 0, 16, 16, 32), ("d", 16, 16, 32, 32))
        table = footprint.vertices_of(list(f.rooms))
        self.assertEqual(table[(0, (P.q(16), P.q(16)))].kind, "cross")
        self.assertEqual(sorted(v.kind for v in table.values()).count("cross"), 1)
        self.assertEqual(_post_faults(f), {})

    def test_a_courtyard_has_four_inside_corners(self):
        kinds = [v.kind for v in footprint.vertices_of(list(FIXTURES["courtyard"].rooms)).values()]
        self.assertEqual(kinds.count("inside"), 4)
        self.assertEqual(checks.run_all(FIXTURES["courtyard"]), {})

    def test_the_kind_follows_the_four_cells(self):
        self.assertEqual(footprint.kind_of(("a", "", "", ""), {}), "outside")
        self.assertEqual(footprint.kind_of(("a", "a", "", ""), {}), "along")
        self.assertEqual(footprint.kind_of(("a", "b", "", ""), {}), "tee")
        self.assertEqual(footprint.kind_of(("a", "", "", "b"), {}), "cross")
        self.assertEqual(footprint.kind_of(("a", "b", "c", ""), {}), "inside")
        walls = {"n": True, "e": False, "s": True, "w": False}
        self.assertEqual(footprint.kind_of(("a", "b", "a", "b"), walls), "along")

    def test_one_post_a_vertex_and_every_run_end_on_one(self):
        for key in ("cottage", "pony", "courtyard", "hall3", "return-narrow", "upper-real", "height-change"):
            for h in HEADINGS:
                doc = plan.build(FIXTURES[key], h)
                self.assertEqual(checks.vertex_faults(doc), [], f"{key} {h}")
                posts = [p for p in doc["placements"] if p["part"] in P.POST_PARTS]
                self.assertEqual(len(posts), len({p["source"]["vertex"] for p in posts}), f"{key} {h}")
                self.assertEqual(len(posts), len([v for v in doc["vertices"] if v["part"]]), f"{key} {h}")

    def test_runs_meeting_at_a_vertex_stop_alike(self):
        doc = plan.build(FIXTURES["pony"])
        by_vertex: dict[str, set] = {}
        for r in doc["runs"]:
            if r["kind"] == "exterior":
                for v, m in zip(r["vertices"], r["margins"]):
                    by_vertex.setdefault(v, set()).add(m)
        self.assertTrue(by_vertex)
        for v, margins in by_vertex.items():
            self.assertEqual(len(margins), 1, v)

    def test_no_run_draws_its_own_corner(self):
        doc = plan.build(FIXTURES["cottage"])
        for p in doc["placements"]:
            if p["part"] in P.POST_PARTS:
                self.assertIn("vertex", p["source"])
                self.assertNotIn("run", p["source"])

    def test_a_planted_second_post_is_refused(self):
        doc = plan.build(FIXTURES["rooms-partition"])
        post = next(p for p in doc["placements"] if p["part"] == "post_tee")
        doc["placements"].append(dict(post, key="extra/post"))
        self.assertTrue(any("2 posts" in f for f in checks.vertex_faults(doc)))
        self.assertTrue(checks.solid_overlaps(doc))

    def test_a_post_that_belongs_to_no_vertex_is_refused(self):
        doc = plan.build(FIXTURES["cottage"])
        post = next(p for p in doc["placements"] if p["part"] in P.POST_PARTS)
        doc["placements"].append(dict(post, key="extra/post", source={"rule": "a run's own corner", "run": "south"}))
        self.assertTrue(any("no vertex" in f for f in checks.vertex_faults(doc)))

    def test_a_post_off_its_vertex_and_a_missing_post_are_refused(self):
        doc = plan.build(FIXTURES["cottage"])
        post = next(p for p in doc["placements"] if p["part"] in P.POST_PARTS)
        post["local"] = dict(post["local"], origin=[post["local"]["origin"][0] + 2.0] + post["local"]["origin"][1:])
        self.assertTrue(any("not on the post" in f for f in checks.vertex_faults(doc)))
        doc = plan.build(FIXTURES["cottage"])
        gone = next(p for p in doc["placements"] if p["part"] in P.POST_PARTS)
        doc["placements"].remove(gone)
        self.assertTrue(any("not one" in f for f in checks.vertex_faults(doc)))

    def test_a_run_end_on_no_vertex_is_refused(self):
        doc = plan.build(FIXTURES["cottage"])
        doc["runs"][0]["vertices"][0] = "vertex/missing"
        self.assertTrue(any("ends on no vertex" in f for f in checks.vertex_faults(doc)))

    def test_a_run_end_away_from_its_vertex_is_refused(self):
        doc = plan.build(FIXTURES["cottage"])
        doc["runs"][0]["start"][0] += 1.0
        self.assertTrue(any("ends away from" in f for f in checks.vertex_faults(doc)))

    def test_a_run_end_of_the_wrong_kind_is_refused(self):
        doc = plan.build(FIXTURES["cottage"])
        doc["runs"][0]["ends"][0] = "tee"
        self.assertTrue(any("is marked tee" in f for f in checks.vertex_faults(doc)))

    def test_two_vertices_at_one_point_are_refused(self):
        doc = plan.build(FIXTURES["cottage"])
        doc["vertices"].append(dict(doc["vertices"][0], key="vertex/twin"))
        self.assertTrue(any("2 vertices at" in f for f in checks.vertex_faults(doc)))

    def test_a_shared_run_that_stops_short_or_runs_in_is_refused(self):
        doc = plan.build(FIXTURES["courtyard"])
        row = next(r for r in doc["runs"] if r["kind"] != "exterior" and "inside" in r["ends"])
        side = row["ends"].index("inside")
        row["margins"][side] += 0.5
        self.assertTrue(checks.vertex_faults(doc))
        doc = plan.build(FIXTURES["courtyard"])
        row = next(r for r in doc["runs"] if r["kind"] != "exterior" and "inside" in r["ends"])
        row["margins"][row["ends"].index("inside")] = 0.0
        self.assertTrue(any("runs into the post" in f for f in checks.vertex_faults(doc)))

    def test_a_lone_run_end_takes_its_post_by_the_same_rule(self):
        for kind in ("outside", "inside"):
            run = plan.Run("south", (P.q(0), P.q(0)), (P.CELL, P.q(0)), (), (kind, kind))
            f = plan.Fixture("lone", "lone", runs=(run,), size=(P.CELL, P.q(0)), pivot=(P.CELL / 2, P.q(0)))
            doc = plan.build(f)
            posts = [p for p in doc["placements"] if p["part"] in P.POST_PARTS]
            self.assertEqual(len(posts), 2, kind)
            self.assertEqual(checks.vertex_faults(doc), [], kind)
            self.assertEqual({v["kind"] for v in doc["vertices"]}, {kind})

    def test_an_aperture_into_a_tee_post_is_named(self):
        doc = plan.build(FIXTURES["fail-tee"])
        self.assertEqual(doc["diagnostics"][0]["code"], "aperture_in_tee")


if __name__ == "__main__":
    unittest.main()


FIXTURES = plan.fixtures()
STAGE2 = ("rooms-open", "rooms-partition", "rooms-door", "rooms-secret", "return-narrow", "height-change")
STAGE3 = ("cottage", "hall3", "block2x2", "block2x2-broad", "pony", "courtyard", "leanto", "slope", "upper-real",
          "upper-deco", "height-change")


class StandIns(unittest.TestCase):
    def test_roof_numbers_are_a_named_stand_in_for_their_owner(self):
        from pathlib import Path
        facts = json.loads((Path(__file__).resolve().parents[1] / "docs" / "contracts" / "facts.json").read_text())
        rows = facts["facts"] if isinstance(facts, dict) and "facts" in facts else facts
        text = json.dumps(rows)
        doc = plan.build(FIXTURES["cottage"])
        stand_in = doc["inputs"]["stand_ins"]["roof"]
        self.assertEqual(stand_in["owner"], "roof.numbers")
        self.assertIn('"roof.numbers"', text)
        roofing, _ = plan.roof_look(FIXTURES["cottage"])
        self.assertEqual(stand_in["eave"], float(roofing.eave))
        self.assertEqual(stand_in["thick"], float(roofing.covering.thick))
        self.assertEqual(stand_in["verge"], float(P.ROOF_STAND_IN.verge))


class SharedSides(unittest.TestCase):
    def test_stage2_fixtures_pass_every_check_at_four_headings(self):
        for key in STAGE2:
            self.assertEqual(checks.run_all(FIXTURES[key]), {}, key)

    def test_partition_tees_into_the_through_wall(self):
        doc = plan.build(FIXTURES["rooms-partition"])
        part = next(r for r in doc["runs"] if r["kind"] == "partition")
        self.assertEqual(part["ends"], ["tee", "tee"])
        self.assertEqual(part["margins"], [float(P.MEASURES[doc["inputs"]["family"]].corner)] * 2)
        self.assertEqual(checks.vertex_faults(doc), [])

    def test_open_passage_has_no_wall_and_a_clear_volume(self):
        doc = plan.build(FIXTURES["rooms-open"])
        line = next(r for r in doc["runs"] if r["kind"] == "open")
        pieces = [p for p in doc["placements"] if p["source"].get("run") == line["key"]]
        self.assertEqual({p["role"] for p in pieces}, {"frame", "clear", "anchor"})
        self.assertEqual([s["part"] for s in line["segments"]], ["open_passage"])

    def test_door_states_from_both_sides(self):
        for key in ("rooms-door", "pony", "height-change", "cottage"):
            for state in plan.DOOR_STATES:
                for h in HEADINGS:
                    doc = plan.build(FIXTURES[key], h, door_state=state)
                    self.assertEqual(doc["diagnostics"], [], f"{key} {state} {h}")
                    self.assertEqual(checks.door_faults(doc), [], f"{key} {state} {h}")
                    self.assertEqual(checks.solid_overlaps(doc), [], f"{key} {state} {h}")
                    self.assertEqual(checks.clear_faults(doc), [], f"{key} {state} {h}")
        doc = plan.build(FIXTURES["rooms-door"])
        door = next(d for d in doc["doors"] if not d["exterior"])
        reserves = {p["key"].rsplit("/", 1)[1] for p in doc["placements"] if p["key"].startswith(door["key"] + "/")
                    and p["role"] == "reserve"}
        self.assertEqual(reserves, {"swing", "approach-swing", "approach-other"})
        closed = door["states"]["closed"]["corners"]
        again = plan.build(FIXTURES["rooms-door"], 0, door_state="return")
        self.assertEqual(next(d for d in again["doors"] if not d["exterior"])["states"]["closed"]["corners"], closed)

    def test_swing_side_follows_the_way(self):
        for into, sign in (("b", -1), ("a", 1)):
            f = FIXTURES["rooms-door"]
            spec = plan.Shared("a", "b", "door", P.q(8), swing_into=into, source="way:a-b")
            doc = plan.build(plan.Fixture(**{**f.__dict__, "shared": (spec,)}))
            self.assertEqual(next(d for d in doc["doors"] if not d["exterior"])["swing"], sign)
            self.assertEqual(checks.door_faults(doc), [])

    def test_a_secret_way_stays_hidden_until_opened(self):
        secret = plan.build(FIXTURES["rooms-secret"])
        line = next(r for r in secret["runs"] if r["kind"] == "secret")["key"]
        plain = plan.build(FIXTURES["rooms-partition"])
        self.assertEqual(checks.face_samples(secret, line), checks.face_samples(plain, line))
        roles = {p["role"] for p in secret["placements"] if p["source"].get("run") == line or p["key"].startswith(line)}
        self.assertNotIn("clear", roles)
        self.assertNotIn("frame", roles)
        self.assertNotIn("reserve", roles)
        clean = {p["material"] for p in secret["placements"] if p["key"].startswith(line + "/") and p["role"] != "anchor"}
        self.assertEqual(clean, {"plaster"})
        opened = plan.build(FIXTURES["rooms-secret"], 0, door_state="open")
        self.assertTrue([p for p in opened["placements"] if p["key"].startswith(line + "/") and p["role"] == "clear"])
        self.assertEqual(checks.clear_faults(opened), [])

    def test_narrow_returns_close(self):
        doc = plan.build(FIXTURES["return-narrow"])
        short = [r for r in doc["runs"] if r["kind"] == "exterior" and r["length"] <= 4]
        self.assertEqual(len(short), 4)
        self.assertEqual({tuple(sorted(r["ends"])) for r in short}, {("inside", "outside")})
        for h in HEADINGS:
            self.assertEqual(checks.run_all(FIXTURES["return-narrow"], (h,)), {})

    def test_no_scaled_leaf_or_cut_off_frame_on_a_narrow_remainder(self):
        seen = set()
        for tenths in range(54, 101):
            length = Fraction(tenths, 10)
            centre = Fraction(13, 10) + 2
            while centre + 2 <= length - Fraction(13, 10) + Fraction(1, 100):
                f = plan.Fixture("narrow", "narrow", runs=(plan.Run("south", (P.q(0), P.q(0)), (length, P.q(0)),
                                 (aperture("door", centre, 4, "way:south"),), (True, True)),), size=(length, P.q(0)),
                                 pivot=(length / 2, P.q(0)))
                doc = plan.build(f)
                self.assertEqual(doc["diagnostics"], [], f"{length} {centre}")
                stem = next(p["key"].rsplit("/", 1)[0] for p in doc["placements"] if p["part"] == "door")
                rows = {p["key"].rsplit("/", 1)[1]: p for p in doc["placements"] if p["key"].rsplit("/", 1)[0] == stem}
                trim = float(P.MEASURES[P.DEFAULT_FAMILY].trim)
                for side in ("left", "right"):
                    self.assertAlmostEqual(rows[f"jamb-{side}"]["size"][0], trim, msg=f"{length} {centre}")
                    self.assertAlmostEqual(rows[f"jamb-{side}"]["size"][0] + rows[f"field-{side}"]["size"][0], 1.0,
                                           msg=f"{length} {centre}")
                self.assertAlmostEqual(rows["clear"]["size"][0], 2.0)
                for s in fit_run("s", length, [aperture("door", centre, 4, "w")], (True, True)).segments:
                    if s.part == "plain_end":
                        self.assertLessEqual(s.width, 2)
                seen.add(length)
                centre += Fraction(1, 10)
            if length < Fraction(66, 10):
                result = fit_run("s", length, [aperture("door", length / 2, 4, "w")], (True, True))
                self.assertEqual([d.code for d in result.diagnostics], ["aperture_in_corner_post"], str(length))
        self.assertIn(Fraction(66, 10), seen)

    def test_wall_top_steps_at_the_height_change(self):
        doc = plan.build(FIXTURES["height-change"])
        tops = {(r["key"], r["storey"]): r["top"] for r in doc["runs"] if r["kind"] == "exterior"}
        self.assertIn(("s1/south", 1), tops)
        self.assertEqual(tops[("south-1", 0)], float(P.STOREY))
        self.assertAlmostEqual(tops[("s1/south", 1)], float(P.LEVEL + P.STOREY))
        party = next(r for r in doc["runs"] if r["kind"] == "door")
        self.assertEqual(party["rooms"][0], "tall")
        upper_east = next(r for r in doc["runs"] if r["key"] == "s1/east")
        lower = next(p for p in doc["placements"] if p["key"].startswith(party["key"] + "/") and p["role"] == "interior")
        upper = next(p for p in doc["placements"] if p["key"].startswith("s1/east/") and p["role"] == "exterior")
        self.assertAlmostEqual(lower["origin"][0] + lower["size"][2] / 2, upper["origin"][0] + upper["size"][2] / 2 + 0.7,
                               delta=0.71)

    def test_failures_are_named(self):
        codes = {"fail-swing": "swing_blocked", "fail-tee": "aperture_in_tee", "fail-valley": "valley_without_outlet"}
        for key, code in codes.items():
            doc = plan.build(FIXTURES[key])
            self.assertEqual(doc["diagnostics"][0]["code"], code, key)
            self.assertEqual(doc["placements"], [])


class RoofsAndFloors(unittest.TestCase):
    def test_stage3_fixtures_pass_every_check(self):
        for key in STAGE3:
            for h in HEADINGS:
                doc = plan.build(FIXTURES[key], h)
                self.assertEqual(doc["diagnostics"], [], f"{key} {h}")
                for name in ("roof_cover_faults", "seam_faults", "valley_faults", "seat_faults", "clash_faults",
                             "absent_storey_faults", "group_faults", "footing_faults"):
                    self.assertEqual(getattr(checks, name)(doc), [], f"{key} {h} {name}")
            self.assertEqual(checks.run_all(FIXTURES[key]), {}, key)

    def test_one_ridge_runs_the_length_of_the_hall(self):
        doc = plan.build(FIXTURES["hall3"])
        self.assertEqual(len(doc["roof"]["ranges"]), 1)
        self.assertEqual(len(doc["roof"]["fields"]), 2)
        self.assertEqual(len(doc["roof"]["gables"]), 2)
        self.assertEqual(checks.vertex_faults(doc), [])
        self.assertEqual(len([p for p in doc["placements"] if p["part"] in P.POST_PARTS]),
                         len([v for v in doc["vertices"] if v["part"]]))

    def test_valleys_drain_outside(self):
        for key, count in (("block2x2", 1), ("pony", 1), ("courtyard", 4)):
            doc = plan.build(FIXTURES[key])
            valleys = doc["roof"]["valleys"]
            self.assertEqual(len(valleys), count, key)
            for v in valleys:
                self.assertTrue(any(o["open"] for o in v["outlets"]), v["key"])

    def test_broad_roof_rises_higher_than_the_valley_pair(self):
        pair = max(f["ridge_y"] for f in plan.build(FIXTURES["block2x2"])["roof"]["fields"])
        broad = max(f["ridge_y"] for f in plan.build(FIXTURES["block2x2-broad"])["roof"]["fields"])
        self.assertAlmostEqual(broad - pair, math.tan(math.radians(plan.roof_look(FIXTURES["block2x2"])[0].pitch)) * float(P.CELL) / 2)

    def test_pony_leaves_its_empty_cell_and_courtyard_open(self):
        for key in ("pony", "courtyard"):
            doc = plan.build(FIXTURES[key])
            self.assertTrue(doc["holes"])
            self.assertEqual(checks.roof_cover_faults(doc), [])

    def test_a_drawn_field_off_its_wall_is_seen(self):
        doc = plan.build(FIXTURES["cottage"])
        field = doc["roof"]["fields"][0]["key"]
        for p in doc["placements"]:
            if p["key"] == field:
                p["local"]["origin"][1] += 0.5
        self.assertTrue(checks.seat_faults(doc))

    def test_lean_to_stays_under_the_core_eave_with_headroom(self):
        doc = plan.build(FIXTURES["leanto"])
        lean = next(r for r in doc["roof"]["ranges"] if r["kind"] == "lean")
        field = next(f for f in doc["roof"]["fields"] if f["range"] == lean["key"])
        self.assertGreaterEqual(math.degrees(math.atan(field["tan"])), P.LEAN_MIN_PITCH)
        self.assertGreaterEqual(field["ridge_y"] - abs(lean["v"][1] - field["ridge"]) * field["tan"], float(P.STOREY) - 1e-6)
        self.assertEqual(checks.clash_faults(doc), [])

    def test_real_and_decorative_upper_floors_differ(self):
        real = plan.build(FIXTURES["upper-real"])
        deco = plan.build(FIXTURES["upper-deco"])
        self.assertTrue([p for p in real["placements"] if p["storey"] == 1 and p["role"] == "interior"])
        self.assertTrue([p for p in real["placements"] if p["storey"] == 1 and p["part"] == "floor"])
        self.assertTrue([p for p in real["placements"] if p["storey"] == 1 and p["role"] == "furnishing"])
        self.assertFalse([p for p in deco["placements"] if p["storey"] == 1 and p["role"] in ("interior", "furnishing")])
        self.assertFalse([p for p in deco["placements"] if p["part"] == "floor" and p["storey"] == 1])
        self.assertTrue([p for p in deco["placements"] if p["part"] == "ceiling" and p["group"] == "lid"])
        self.assertFalse([p for p in deco["placements"] if p["role"] == "clear" and p["storey"] == 1])

    def test_no_gap_between_storeys_on_the_face(self):
        for key in ("upper-real", "upper-deco", "height-change"):
            doc = plan.build(FIXTURES[key])
            for run in (next(r["key"] for r in doc["runs"] if r["key"].startswith("south") and r["storey"] == 0),):
                ys = sorted({round(y, 3) for t, y, d in checks.face_samples(doc, run) if d == -0.15})
                self.assertEqual(ys[0], 0.125)

    def test_lid_and_children_leave_and_return_together(self):
        for key in ("cottage", "pony", "upper-deco", "upper-real"):
            doc = plan.build(FIXTURES[key])
            self.assertEqual(checks.group_faults(doc), [])
            outside = checks.visible(doc, None)
            inside = checks.visible(doc, 0)
            for _ in range(10):
                self.assertEqual(checks.visible(doc, 0), inside)
                self.assertEqual(checks.visible(doc, None), outside)
            hidden = outside - inside
            keys = {p["key"]: p for p in doc["placements"]}
            for k in hidden:
                for p in doc["placements"]:
                    if p["parent"] == k:
                        self.assertIn(p["key"], hidden)
            self.assertTrue(all(keys[k]["group"] == "lid" or keys[k]["storey"] > 0 for k in hidden))
            self.assertTrue([k for k in hidden if keys[k]["part"] == "chimney"] or not FIXTURES[key].chimney)
        doc = plan.build(FIXTURES["cottage"])
        for p in doc["placements"]:
            if p["part"] == "chimney_cap":
                p["group"] = ""
        self.assertTrue(checks.group_faults(doc))

    def test_stepped_footing_reaches_the_ground(self):
        doc = plan.build(FIXTURES["slope"])
        footing = [p for p in doc["placements"] if p["part"] == "footing"]
        self.assertTrue(footing)
        self.assertEqual(len({round(p["size"][1], 3) for p in footing}) > 1, True)
        self.assertEqual(checks.footing_faults(doc), [])
        self.assertTrue([p for p in doc["placements"] if p["part"] == "step"])
        threshold = next(p for p in doc["placements"] if p["part"] == "threshold")
        self.assertAlmostEqual(threshold["origin"][1] - threshold["size"][1] / 2, doc["inputs"]["floor"])


class Chimney(unittest.TestCase):
    def test_one_upright_chimney_stands_in_its_own_material(self):
        for h in HEADINGS:
            doc = plan.build(FIXTURES["cottage"], h)
            stacks = [p for p in doc["placements"] if p["part"] == "chimney"]
            self.assertEqual(len(stacks), 1)
            stack = stacks[0]
            self.assertEqual((stack["pitch"], stack["roll"]), (0.0, 0.0))
            parent = next(p for p in doc["placements"] if p["key"] == stack["parent"])
            self.assertEqual(parent["part"], "roof_plane")
            self.assertNotEqual(stack["material"], parent["material"])
            pitched = [p for p in doc["placements"] if p["pitch"] and p["part"] not in ("roof_plane", "lean_to")]
            self.assertEqual(pitched, [])


class Scaling(unittest.TestCase):
    def test_house_scales_as_one_unit_about_its_door_foot(self):
        from tools.house_lab import scale
        d = scale.dial()
        smallest = scale.structure_at(d, 1.0)
        self.assertLess(smallest, 1.0)
        factors = [scale.structure_at(d, i / 10) for i in range(11)]
        cycle = factors + factors[::-1]
        for key in ("cottage", "pony"):
            for h in HEADINGS:
                doc = plan.build(FIXTURES[key], h)
                foot = scale.door_foot(doc)
                pivot = next(m["at"] for m in doc["markers"] if m["key"] == "pivot")
                near = scale.stood(37.0, [100.0, 3.0, -50.0])
                foot_world = scale.apply(near, foot)
                joints = [(r["end"], nxt["start"]) for r in doc["runs"] if r["loop"] >= 0
                          for nxt in doc["runs"] if nxt["loop"] >= 0 and nxt["storey"] == r["storey"]
                          and math.dist(r["end"], nxt["start"]) < 1e-6]
                self.assertTrue(joints)
                for _ in range(10):
                    for factor in cycle:
                        m = scale.sized(near, foot, factor)
                        got = scale.apply(m, foot)
                        self.assertLess(math.dist(got, foot_world), 1e-3)
                        for a, b in joints:
                            self.assertLess(math.dist(scale.apply(m, a), scale.apply(m, b)), 1e-3)
                        span = math.dist(scale.apply(m, pivot), foot_world)
                        self.assertAlmostEqual(span, math.dist(scale.apply(near, pivot), foot_world) * factor, delta=1e-3)
                self.assertEqual(scale.sized(near, foot, cycle[-1]), near)

    def test_off_centre_door_foot_is_the_threshold_not_the_box_centre(self):
        from tools.house_lab import scale
        doc = plan.build(FIXTURES["pony"])
        foot = scale.door_foot(doc)
        lo, hi = scale.near_box(doc)
        self.assertGreater(abs(foot[0] - (lo[0] + hi[0]) / 2), 4.0)

    def test_factor_curve_is_the_games(self):
        from tools.house_lab import scale
        d = scale.dial()
        self.assertEqual(scale.structure_at(d, 0.0), 1.0)
        self.assertAlmostEqual(scale.structure_at(d, 1.0), d.structure_far)
        self.assertEqual(scale.zoom_of(d, 500.0, True), 0.0)
        previous = 1.0
        for i in range(1, 21):
            f = scale.structure_at(d, i / 20)
            self.assertLessEqual(f, previous)
            previous = f
        off = scale.Dial(False, d.distance, d.zoom, d.structure_far)
        self.assertEqual(scale.structure_at(off, 1.0), 1.0)


def _split(drop, kind="door", slope="0.12"):
    rooms = plan.terrace((plan.room("low", 0, 0, 16, 16, drop=drop), plan.room("high", 16, 0, 32, 16)), P.q(slope))
    shared = (footprint.Shared("low", "high", kind, P.q(8), source="way:low-high") if kind == "door"
              else footprint.Shared("low", "high", kind),)
    return plan.Fixture("split", "split", rooms=rooms, shared=shared, size=(P.q(32), P.q(16)), pivot=(P.q(16), P.q(16)),
                        slope=P.q(slope))


def _level_faults(f) -> dict:
    return {k: v for k, v in checks.run_all(f, headings=(0, 90)).items() if not k.endswith(" reach")}


class SplitLevels(unittest.TestCase):
    def test_a_terraced_house_keeps_whole_risers_and_passes(self):
        for slope in ("0.03", "0.06", "0.12"):
            f = _split(0, slope=slope)
            for r in f.rooms:
                self.assertEqual(r.drop % P.RISER, 0, (slope, r.key))
                self.assertLess(r.drop, P.STOREY)
            self.assertEqual(_level_faults(f), {}, slope)

    def test_every_seam_kind_within_steps_passes(self):
        for kind in ("door", "open"):
            f = _split(0, kind, P.STEPS_DROP / 16)
            self.assertEqual(f.rooms[0].drop, P.STEPS_DROP)
            self.assertEqual(_level_faults(f), {}, kind)

    def test_drops_that_cannot_stand_are_named(self):
        cases = {"drop_off_the_risers": (plan.room("low", 0, 0, 16, 16, drop="0.3"), plan.room("high", 16, 0, 32, 16)),
                 "drop_without_a_stair": (plan.room("low", 0, 0, 16, 16, drop=P.STEPS_DROP + P.RISER),
                                          plan.room("high", 16, 0, 32, 16)),
                 "drop_over_a_room": (plan.room("low", 0, 0, 16, 16), plan.room("high", 16, 0, 32, 16),
                                      plan.room("up", 0, 0, 16, 16, 1, drop="0.5"))}
        for code, rooms in cases.items():
            doc = plan.build(replace(_split(0), rooms=rooms))
            self.assertIn(code, {d["code"] for d in doc["diagnostics"]}, code)
            self.assertEqual(doc["placements"], [])

    def _doc(self):
        doc = plan.build(_split(0))
        self.assertEqual(doc["diagnostics"], [])
        self.assertEqual(checks.level_faults(doc), [])
        return doc

    def test_a_wall_off_the_lower_floor_is_seen(self):
        doc = self._doc()
        seam = next(r for r in doc["runs"] if r["kind"] == "door")
        seam["base"] += float(P.RISER)
        self.assertTrue(checks.level_faults(doc))

    def test_a_step_off_the_risers_is_seen(self):
        doc = self._doc()
        step = next(p for p in doc["placements"] if p["part"] == "step" and p["source"].get("rule") == "steps across a split level")
        step["size"] = [step["size"][0], step["size"][1] + 0.1, step["size"][2]]
        self.assertTrue(checks.level_faults(doc))

    def test_low_headroom_over_the_steps_is_seen(self):
        doc = self._doc()
        clear = next(p for p in doc["placements"] if p["source"].get("rule") == "stair clear")
        clear["size"] = [clear["size"][0], clear["size"][1] - 0.5, clear["size"][2]]
        self.assertTrue(checks.level_faults(doc))

    def test_a_solid_on_the_steps_is_seen(self):
        doc = self._doc()
        clear = next(p for p in doc["placements"] if p["source"].get("rule") == "stair clear")
        doc["placements"].append(dict(clear, key="extra/block", role="solid", source={}))
        self.assertIn("stair_blocked", {d["code"] for d in plan.plan_faults(doc)})

    def test_a_sunk_room_is_seen(self):
        doc = self._doc()
        low = next(r for r in doc["rooms"] if r["key"] == "low")
        low["floor"] -= 2.0
        self.assertTrue(any("sunk" in f for f in checks.level_faults(doc)))

    def test_a_floor_off_its_room_level_is_seen(self):
        doc = self._doc()
        self.assertEqual(checks.floor_cover_faults(doc), [])
        low = next(r for r in doc["rooms"] if r["key"] == "low")
        low["floor"] += float(P.RISER)
        self.assertTrue(checks.floor_cover_faults(doc))

    def test_the_lower_room_owns_the_seam_wall(self):
        doc = self._doc()
        seam = next(r for r in doc["runs"] if r["kind"] == "door")
        floors = {r["key"]: r["floor"] for r in doc["rooms"]}
        self.assertEqual(floors[seam["rooms"][0]], min(floors.values()))


def _terraced_hall(form="axial", base="solid", drop=4, stairs=True, toward="end", rows=2):
    f = town._hall("t", "terraced", 2, rows, 1, "square", False)
    rooms = tuple(replace(r, drop=Fraction(drop)) if r.x0 >= 16 else r for r in f.rooms)
    return replace(f, rooms=rooms, stairs=(plan.Stair("t-00", "t-10", form=form, base=base, toward=toward),) if stairs else ())


def _codes(f) -> set[str]:
    return {d["code"] for d in plan.build(f)["diagnostics"]}


class DwarvenStairs(unittest.TestCase):
    def test_every_stair_form_and_base_passes(self):
        for form, base, toward in (("axial", "solid", "end"), ("axial", "arch", "end"), ("wall", "solid", "end"),
                                   ("wall", "arch", "start")):
            self.assertEqual(checks.run_all(_terraced_hall(form, base, toward=toward)), {}, (form, base))

    def test_the_stair_holds_the_kit_numbers(self):
        for form in ("axial", "wall"):
            doc = plan.build(_terraced_hall(form))
            s = doc["stairs"][0]
            self.assertEqual(round((s["high"] - s["low"]) / float(P.RISER)), len(s["walk"]) + 1)
            self.assertTrue(s["landings"], form)
            self.assertEqual(doc["terraces"][0]["opening"], s["opening"])
            self.assertTrue(all(t["rails"] for t in doc["terraces"]))

    def _doc(self, form="axial"):
        doc = plan.build(_terraced_hall(form))
        self.assertEqual(doc["diagnostics"], [])
        self.assertEqual(checks.stair_faults(doc), [])
        return doc, by_key(doc), doc["stairs"][0]

    def _seen(self, doc, words):
        faults = checks.stair_faults(doc)
        self.assertTrue(any(words in f for f in faults), faults)

    def test_a_step_off_the_riser_is_seen(self):
        doc, keys, s = self._doc()
        keys[s["walk"][3]]["local"]["origin"][1] += 0.1
        self._seen(doc, "not one riser")

    def test_a_shallow_tread_is_seen(self):
        for form in ("axial", "wall"):
            doc, keys, s = self._doc(form)
            p = keys[s["walk"][2]]
            p["size"] = [min(p["size"][0], 0.3), p["size"][1], min(p["size"][2], 0.3)]
            self._seen(doc, "a tread needs")

    def test_a_long_flight_without_a_landing_is_seen(self):
        doc, keys, s = self._doc()
        s["landings"] = []
        self._seen(doc, "more than a flight")

    def test_a_short_landing_is_seen(self):
        doc, keys, s = self._doc("wall")
        p = keys[s["landings"][-1]]
        p["size"] = [min(p["size"][0], 1.0), p["size"][1], min(p["size"][2], 1.0)]
        self._seen(doc, "a landing needs")

    def test_a_step_out_of_line_is_seen(self):
        doc, keys, s = self._doc()
        keys[s["walk"][5]]["local"]["origin"][2] += 20
        self._seen(doc, "does not join")

    def test_a_stair_that_misses_its_lower_floor_is_seen(self):
        doc, keys, s = self._doc()
        keys[s["foot"]]["local"]["origin"][1] += 0.5
        self._seen(doc, "does not stand on the floor")

    def test_a_missing_clear_is_seen(self):
        doc, keys, s = self._doc()
        doc["placements"].remove(keys[s["clears"][s["walk"][4]]])
        self._seen(doc, "has no clear")

    def test_low_headroom_over_a_step_is_seen(self):
        doc, keys, s = self._doc()
        p = keys[s["clears"][s["walk"][4]]]
        p["size"] = [p["size"][0], p["size"][1] - 0.5, p["size"][2]]
        self._seen(doc, "does not keep")

    def test_a_solid_on_the_stair_is_seen(self):
        doc, keys, s = self._doc()
        clear = keys[s["clears"][s["walk"][6]]]
        doc["placements"].append(dict(clear, key="extra/block", role="solid", layer="walls", source={}))
        self._seen(doc, "extra/block blocks")
        self.assertIn("stair_blocked", {d["code"] for d in plan.plan_faults(doc)})

    def test_a_terrace_edge_without_its_rail_is_seen(self):
        doc, keys, s = self._doc()
        edge = next(t for t in doc["terraces"] if t["opening"] is None)
        doc["placements"].remove(keys[edge["rails"][0]])
        self._seen(doc, "misses a rail")
        edge["rails"] = []
        self._seen(doc, "has no rail")

    def test_a_deep_seam_without_a_terrace_is_seen(self):
        doc, keys, s = self._doc()
        doc["terraces"] = []
        self._seen(doc, "with no terrace edge")

    def test_a_low_rail_is_seen(self):
        doc, keys, s = self._doc()
        p = keys[doc["terraces"][0]["rails"][0]]
        p["size"] = [p["size"][0], p["size"][1] - 0.5, p["size"][2]]
        self._seen(doc, "does not stand")

    def test_a_hall_cut_by_a_deep_seam_needs_a_stair(self):
        self.assertIn("drop_without_a_stair", _codes(_terraced_hall(stairs=False)))
        self.assertNotIn("drop_without_a_stair", _codes(_terraced_hall()))

    def test_a_stair_off_a_terrace_is_named(self):
        self.assertIn("stair_off_a_terrace", _codes(_terraced_hall(drop=P.STEPS_DROP)))
        f = _terraced_hall()
        self.assertIn("stair_off_a_terrace", _codes(replace(f, stairs=(plan.Stair("t-10", "t-00"),))))
        self.assertIn("stair_off_a_terrace", _codes(replace(f, stairs=(plan.Stair("t-00", "t-01"),))))

    def test_a_stair_too_long_for_its_room_is_named(self):
        f = _terraced_hall()
        self.assertIn("stair_too_long", _codes(replace(f, stairs=(plan.Stair("t-00", "t-10", width=Fraction(15)),))))
        self.assertIn("stair_too_long", _codes(replace(f, stairs=(plan.Stair("t-00", "t-10", "wall", width=Fraction(15)),))))
        self.assertIn("stair_too_long", _codes(_terraced_hall("wall", drop=8)))


class FamilyWallDepth(unittest.TestCase):
    def test_no_module_aliases_for_wall_depth_or_post_size_in_house_lab(self):
        for name in ("WALL_DEPTH", "CORNER", "PROUD"):
            self.assertFalse(hasattr(P, name), f"parts.{name} must not exist")
        self.assertNotIn("proud", {f.name for f in fields(P.Measures)})
        for key, m in P.MEASURES.items():
            self.assertEqual(m.proud, max(P.q(0), m.corner - m.wall_depth), key)
        root = Path(P.__file__).resolve().parent
        forbidden = {"WALL_DEPTH", "CORNER", "PROUD"}
        hits = []
        for path in sorted(root.glob("*.py")):
            tree = ast.parse(path.read_text(encoding="utf-8"), filename=str(path))
            for node in ast.walk(tree):
                if isinstance(node, ast.Name) and node.id in forbidden:
                    hits.append(f"{path.name}:{node.lineno}:{node.id}")
                elif isinstance(node, ast.Attribute) and node.attr in forbidden:
                    hits.append(f"{path.name}:{node.lineno}:.{node.attr}")
        self.assertEqual(hits, [])

    def test_family_wall_depth_drives_walls_posts_and_joint_faults(self):
        base = P.MEASURES[P.DEFAULT_FAMILY]
        for corner, want_proud, face in ((P.q("1.5"), P.q(0), None), (P.q("1.8"), P.q("0.3"), base.face)):
            custom = replace(base, wall_depth=P.q("1.5"), corner=corner, column=corner, face=face)
            self.assertEqual(custom.proud, want_proud)
            with unittest.mock.patch.dict(P.MEASURES, {P.DEFAULT_FAMILY: custom}):
                for key in ("cottage", "rooms-partition"):
                    doc = plan.build(FIXTURES[key], 0)
                    self.assertEqual(doc["diagnostics"], [], f"{key} {corner}")
                    self.assertAlmostEqual(doc["inputs"]["wall_depth"], 1.5)
                    self.assertAlmostEqual(doc["inputs"]["proud"], float(want_proud))
                    clears = [p for p in doc["placements"] if p["role"] == "clear"]
                    self.assertTrue(clears, key)
                    for c in clears:
                        self.assertAlmostEqual(c["size"][2], 1.5, msg=f"{key} {c['key']}")
                    verts = [v for v in doc["vertices"] if v["kind"] in ("outside", "inside") and v["box"] is not None]
                    self.assertTrue(verts, key)
                    for v in verts:
                        b = v["box"]
                        self.assertAlmostEqual(b[2] - b[0], float(corner), msg=f"{key} {v['key']}")
                        self.assertAlmostEqual(b[3] - b[1], float(corner), msg=f"{key} {v['key']}")
                    posts = [p for p in doc["placements"] if p["part"] in ("post_outside", "post_inside")]
                    self.assertTrue(posts, key)
                    if face is None:
                        for post in posts:
                            self.assertAlmostEqual(post["size"][0], float(corner), msg=f"{key} {post['key']}")
                            self.assertAlmostEqual(post["size"][2], float(corner), msg=f"{key} {post['key']}")
                    self.assertEqual(checks.joint_faults(doc), [], f"{key} {corner}")
                    self.assertEqual(checks.vertex_faults(doc), [], f"{key} {corner}")
                    self.assertEqual(checks.wall_faults(doc), [], f"{key} {corner}")
                    if doc["roof"] is not None:
                        self.assertEqual(checks.roof_form_faults(doc), [], f"{key} {corner}")
                    posts[0]["size"] = [float(corner) + 0.5, posts[0]["size"][1], float(corner) + 0.5]
                    self.assertTrue(checks.joint_faults(doc), f"{key} {corner}")
