# tier: fast
import json
import unittest
from dataclasses import replace

from tools.house_lab import checks, plan, town
from tools.house_lab import parts as P

ROWS = ("A1", "A2", "A3", "A4", "A5", "B1", "B2", "B3", "B4", "B5", "B6", "B7", "C1", "C2", "C3", "C4", "C5", "C7", "D1", "D2",
        "D3", "D4", "D5", "E1", "E2", "E3", "E4", "E5", "F1", "F2", "F3", "F4", "F5", "G1", "G6", "I1", "I2", "I3", "P1", "P4",
        "P6", "Q1", "Q2", "Q4", "Q5", "Q6", "Q7", "S1", "S3", "S6")


class LabTown(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.town = town.build_town()
        cls.by_key = {h.key: h for h in cls.town.houses}

    def test_the_spec_is_deterministic(self):
        a = town.build_town()
        self.assertEqual(a, self.town)
        docs = [json.dumps(plan.build(h.fixture, 0), sort_keys=True) for h in a.houses if h.fixture]
        again = [json.dumps(plan.build(h.fixture, 0), sort_keys=True) for h in town.build_town().houses if h.fixture]
        self.assertEqual(docs, again)

    def test_every_house_key_and_fixture_key_is_unique(self):
        keys = [h.key for h in self.town.houses]
        self.assertEqual(len(keys), len(set(keys)))
        fixture_keys = [h.fixture.key for h in self.town.houses if h.fixture]
        self.assertEqual(len(fixture_keys), len(set(fixture_keys)))
        self.assertEqual(set(fixture_keys) & set(plan.fixtures()), set())

    def test_every_checklist_row_the_design_maps_has_a_fixture(self):
        for row in ROWS:
            self.assertIn(row, self.town.checklist, row)
            for key in self.town.checklist[row]:
                self.assertTrue(key in self.by_key or any(r.key == key for r in self.town.rings), f"{row}: {key}")

    def test_the_town_passes_its_own_checks(self):
        self.assertEqual(town.town_faults(self.town), {})

    def test_every_house_passes_the_house_lab_check_at_four_headings(self):
        for h in self.town.houses:
            if h.fixture:
                self.assertEqual(checks.run_all(h.fixture), {}, h.key)

    def test_the_matrix_is_covered(self):
        houses = self.town.houses
        self.assertTrue(any(h.base == "stone" and h.size_class == "small" for h in houses))
        self.assertTrue(any(h.base == "stone" and h.size_class == "big" for h in houses))
        self.assertTrue(any(h.base == "timber" for h in houses))
        self.assertTrue(any(-1 in h.storeys() for h in houses))
        self.assertTrue(any(len(h.real_storeys()) >= 2 for h in houses))
        self.assertTrue(any(len(h.storeys()) > len(h.real_storeys()) for h in houses))
        self.assertEqual({h.role for h in houses}, {"playable", "miniature", "placeholder", "instance_entrance",
                                                    "walkable_outer_house", "underground_hall"})
        kinds = {s.kind for s in self.town.streets}
        self.assertTrue({"lane", "alley", "wide", "square", "slope", "cross"} <= kinds)
        widths = {s.key: min(s.x1 - s.x0, s.z1 - s.z0) for s in self.town.streets}
        self.assertLess(widths["lane"], widths["wide"])
        self.assertLess(widths["alley"], widths["lane"])

    def test_the_three_roles_keep_one_silhouette(self):
        design = [h for h in self.town.houses if h.design == "guild" and h.role in ("placeholder", "instance_entrance")]
        self.assertEqual(len({h.footprint for h in design}), 1)

    def test_khuzur_is_two_rooms_under_one_roof(self):
        k = self.by_key["khuzur"]
        self.assertEqual(len(k.fixture.rooms), 2)
        doc = plan.build(k.fixture, 0)
        self.assertEqual(len({p["key"].split("/")[1] for p in doc["placements"] if p["key"].startswith("roof/r") and "/" in p["key"]}), 1)

    def test_thin_rooms_are_thinner_than_a_wall(self):
        thin = [d for h in self.town.houses for _, d in h.thin]
        self.assertTrue(thin)
        for d in thin:
            self.assertLess(d, P.COURSE)

    def test_the_towns_rings_enclose_what_they_hold(self):
        ring = next(r for r in self.town.rings if r.kind == "town_wall")
        x0, z0, x1, z1 = ring.rect
        for h in self.town.houses:
            if h.street in {s.key for s in self.town.streets}:
                hx0, hz0, hx1, hz1 = h.extent()
                self.assertTrue(x0 <= hx0 and hx1 <= x1 and z0 <= hz0 and hz1 <= z1, h.key)
        for r in self.town.rings:
            for gx, gz in r.gates:
                self.assertTrue(r.rect[0] <= gx <= r.rect[2] and r.rect[1] <= gz <= r.rect[3], r.key)

    def test_touching_houses_without_a_party_wall_are_refused(self):
        h2 = self.by_key["h2"]
        h1 = self.by_key["h1"]
        moved = replace(h2, at=(h1.at[0] + h1.footprint[0], h2.at[1]))
        crowded = replace(self.town, houses=tuple(moved if h.key == "h2" else h for h in self.town.houses))
        self.assertTrue(town.town_faults(crowded)["neighbours"])

    def test_a_declared_party_wall_must_touch(self):
        h1 = replace(self.by_key["h1"], party=("h2",))
        loose = replace(self.town, houses=tuple(h1 if h.key == "h1" else h for h in self.town.houses))
        self.assertTrue(any("party wall" in r for r in town.town_faults(loose)["neighbours"]))

    def test_a_porch_into_the_street_is_refused_beyond_its_allowance(self):
        pony = self.by_key["h7"]
        tight = replace(self.town, houses=tuple(replace(pony, allow=P.q(0)) if h.key == "h7" else h for h in self.town.houses))
        self.assertTrue(any(r.startswith("h7") for r in town.town_faults(tight)["streets"]))

    def test_a_house_on_a_prop_is_refused(self):
        well = next(p for p in self.town.props if p.kind == "well")
        h = replace(self.by_key["h12"], at=(well.x - 4, well.z - 16))
        bad = replace(self.town, houses=tuple(h if x.key == "h12" else x for x in self.town.houses))
        self.assertTrue(any("well" in r for r in town.town_faults(bad)["streets"]))

    def test_the_town_draws_every_post_kind_once_a_vertex(self):
        kinds = set()
        for h in self.town.houses:
            if h.fixture:
                doc = plan.build(h.fixture, 0)
                self.assertEqual(checks.vertex_faults(doc), [], h.key)
                kinds |= {v["kind"] for v in doc["vertices"]}
        self.assertTrue({"outside", "inside", "tee"} <= kinds)

    def test_a_second_post_on_a_town_house_is_refused(self):
        fixture = next(h.fixture for h in self.town.houses if h.fixture and h.key == "h5")
        doc = plan.build(fixture, 0)
        post = next(p for p in doc["placements"] if p["part"] in P.POST_PARTS)
        doc["placements"].append(dict(post, key="extra/post"))
        self.assertTrue(checks.vertex_faults(doc))


if __name__ == "__main__":
    unittest.main()
