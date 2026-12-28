"""FIX.963 (ADR 0331): the bake chooses each side piece's model (bake/side_pieces/side_variants.py) and the game only draws it. Rules on
made-up places: a fence follows desolation, then its rooms' people, then its course kind; a hand line wins; the choice is stable.

    python3 -m unittest tests.test_side_variants
"""
import json
import os
import tempfile
import unittest
from types import SimpleNamespace

from bake.side_pieces import side_variants as sv

FENCE = sv.families()["fence"]["models"]


def piece(mesh="fence", kind="fence", x=10.0, y=20.0):
    return SimpleNamespace(mesh=mesh, kind=kind, x=x, y=y)


def places(desolation=None, people=None, hand=None):
    return {"desolation": desolation or {}, "people": people or {}, "hand": hand or {}}


def fence_models(key, place, kind="fence", runs=12):
    return {FENCE[sv.choose("fence", kind, key, 3.0 * i, 1.0, False, place)[0]] for i in range(runs)}


class FenceRule(unittest.TestCase):
    def test_hobbit_elven_ruined_orc_and_plain_fences_differ_by_rule(self):
        rule = sv.table()["rules"]["fence"]
        hobbit = places(people={"1": "hobbit"})
        elven = places(people={"1": "elven"})
        orc = places(desolation={"1": ("ruined", ())}, people={"1": "orc"})
        road = places(people={"1": "mannish"})
        seen = {}
        for name, place in (("hobbit", hobbit), ("elven", elven), ("orc", orc), ("road", road)):
            seen[name] = set().union(*(fence_models("1:north|%d:south" % n, place) for n in range(2, 40)))
        self.assertLessEqual(seen["hobbit"], set(rule["people"]["hobbit"]))
        self.assertLessEqual(seen["elven"], set(rule["people"]["elven"]))
        self.assertLessEqual(seen["orc"], set(rule["desolation"]["ruined"]))
        self.assertLessEqual(seen["road"], set(rule["plain"]))
        names = list(seen)
        for i, a in enumerate(names):
            for b in names[i + 1:]:
                self.assertFalse(seen[a] & seen[b], "%s and %s fences share a model" % (a, b))

    def test_hand_palisade_overrides_only_the_named_orc_fence_in_the_column(self):
        line = {"kind": "fence", "sides": ["5 north"], "model": "orc_palisade_run"}
        with tempfile.TemporaryDirectory() as tmp:
            with open(os.path.join(tmp, "sides_hand.json"), "w", encoding="utf-8") as handle:
                json.dump({"lines": {"outpost": line}}, handle)
            place = sv.places_of({}, {"5": "orc"}, tmp)
        keys = ["5:north|", "5:north|", "5:east|"]
        picks = sv.column([piece() for _ in keys], keys, [False, True, True], place)
        self.assertEqual([FENCE[i] for i in picks], ["orc_palisade_run", "orc_palisade_run", "rustic_fence_rail_heavy"])

    def test_desolation_wins_over_people(self):
        _, why = sv.choose("fence", "fence", "1:north|", 0.0, 0.0, False, places({"1": ("razed", ())}, {"1": "hobbit"}))
        self.assertEqual(why, "desolation razed")

    def test_either_room_of_the_edge_gives_its_people(self):
        _, why = sv.choose("fence", "fence", "1:north|2:south", 0.0, 0.0, False, places(people={"2": "elven"}))
        self.assertEqual(why, "people elven")

    def test_an_edge_between_two_peoples_chooses_the_same_either_way_the_places_are_held(self):
        people = {"1": "hobbit", "2": "orc"}
        first = sv.choose("fence", "fence", "1:north|2:south", 0.0, 0.0, False, places(people=people))
        again = sv.choose("fence", "fence", "1:north|2:south", 5.0, 9.0, False, places(people=dict(reversed(list(people.items())))))
        self.assertEqual(first, again)
        self.assertEqual(first[1], "people hobbit")

    def test_a_field_fence_with_no_people_follows_its_kind(self):
        _, why = sv.choose("fence", "field_fence", "1:north|", 0.0, 0.0, False, places())
        self.assertEqual(why, "kind field_fence")

    def test_one_course_draws_one_model(self):
        self.assertEqual(len(fence_models("7:east|8:west", places())), 1)


class HandAndStability(unittest.TestCase):
    def test_a_hand_line_wins(self):
        place = places({"1": ("ruined", ())}, {"1": "orc"}, {("1", "north"): "m1121_fence_wattle"})
        variant, why = sv.choose("fence", "fence", "1:north|2:south", 0.0, 0.0, False, place)
        self.assertEqual((FENCE[variant], why), ("m1121_fence_wattle", "hand"))

    def test_a_hand_model_of_another_family_leaves_the_rule(self):
        place = places(hand={("1", "north"): "m1121_thicket_dense"})
        self.assertNotEqual(sv.choose("fence", "fence", "1:north|", 0.0, 0.0, False, place)[1], "hand")

    def test_the_same_room_draws_the_same_model_after_a_rebake(self):
        ps = [piece(x=float(i), y=float(i) * 0.7) for i in range(20)] + [piece("rock", "crag", 4.2, 9.9), piece("thicket", "hedge", 1.0, 1.0)]
        keys = ["%d:north|" % (i % 5) for i in range(len(ps))]
        closes = [i % 3 == 0 for i in range(len(ps))]
        place = places(people={"1": "hobbit", "2": "elven"})
        self.assertEqual(sv.column(ps, keys, closes, place).tolist(), sv.column(ps, keys, closes, dict(place)).tolist())

    def test_a_closing_thicket_draws_its_closed_model(self):
        row = sv.families()["thicket"]
        self.assertEqual(sv.choose("thicket", "hedge", "1:north|", 3.3, 4.4, True), (int(row["closed"]), "closes"))

    def test_one_model_is_variant_zero(self):
        self.assertEqual(sv.choose("log", "fallen_log", "1:north|", 1.0, 2.0, False)[0], 0)

    def test_a_hand_line_naming_no_family_model_is_refused(self):
        with tempfile.TemporaryDirectory() as tmp:
            with open(os.path.join(tmp, "sides_hand.json"), "w", encoding="utf-8") as handle:
                json.dump({"lines": {"odd": {"sides": ["5 north"], "model": "no_such_model"}}}, handle)
            with self.assertRaises(sv.UnknownModel):
                sv.places_of({}, {}, tmp)

    def test_a_hand_line_reaches_the_places(self):
        with tempfile.TemporaryDirectory() as tmp:
            with open(os.path.join(tmp, "sides_hand.json"), "w", encoding="utf-8") as handle:
                json.dump({"lines": {"farm": {"sides": ["5 north"], "model": "m1121_fence_wattle"}}}, handle)
            self.assertEqual(sv.places_of({}, {5: "hobbit"}, tmp)["hand"], {("5", "north"): "m1121_fence_wattle"})


if __name__ == "__main__":
    unittest.main()
