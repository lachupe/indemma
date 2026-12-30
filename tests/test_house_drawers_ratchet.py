# reads: world
import json
import os
import sys
import unittest
from unittest.mock import patch

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import house_drawers  # noqa: E402

from tests.old_bake_support import needs_bake  # noqa: E402
from tools.house_lab import elven_roofs  # noqa: E402

RECORD = os.path.join(ROOT, "tests", "house_drawers_ratchet.json")
EDGES = os.path.join(ROOT, "data", "world", "edges.json.gz")


BARE = {"lids": {}, "plain_lids": {"of": {}, "roofs": {}}, "plain_frames": {}, "room_crowns": {}}


@unittest.skipUnless(os.path.exists(EDGES), "no baked world")
class HouseDrawersRatchet(unittest.TestCase):
    @classmethod
    @needs_bake
    def setUpClass(cls):
        cls.world = house_drawers.Baked()
        cls.rows = house_drawers.census(cls.world)
        cls.made = elven_roofs.build(world=cls.world)
        with open(RECORD, encoding="utf-8") as handle:
            cls.record = json.load(handle)

    def test_no_known_room_comes_to_an_old_drawer(self):
        self.assertEqual(house_drawers.risen(house_drawers.rooms_on(self.rows), self.record), {},
                         "these rooms were not on an old drawer when the record was written; the kit takes new houses")

    def test_what_stays_says_why(self):
        for each in self.rows:
            stays = house_drawers.DRAWERS[each["drawer"]][0] == house_drawers.STAYS
            self.assertEqual(bool(each["reason"]), stays, each["place"])

    def test_the_elven_roofs_are_planned_on_this_map(self):
        made = self.made
        fresh = made["roofs"]
        older = sorted(room for room in fresh.keys() | self.world.lids.keys() if json.loads(json.dumps(fresh.get(room))) != self.world.lids.get(room))
        self.assertEqual(older, [], "elven_roofs.json is older than the map or its looks, run python3 -m tools.house_lab.elven_roofs")
        self.assertEqual(self.world.homes, json.loads(json.dumps(made["homes"])), "the legends' homes are older than the map or its looks, run python3 -m tools.house_lab.elven_roofs")
        self.assertEqual(self.world.houses, json.loads(json.dumps(made["houses"])), "the elven houses are older than the ways or the joined rows, run python3 -m tools.house_lab.elven_roofs")

    def test_shack_plans_cover_their_own_drawn_rooms(self):
        from tools.house_lab import havens_shacks
        drawn = {room: row["drawer"] for row in house_drawers.roofs(self.world) for room in row["rooms"]}
        for shack in (*havens_shacks.CROWN_SHACKS, *havens_shacks.ROOF_SHACKS):
            with self.subTest(shack=shack.name):
                self.assertEqual(drawn.get(shack.room), "kit_crown")

    def test_every_drawn_room_has_one_roof(self):
        covered = [room for row in house_drawers.roofs(self.world) for room in row["rooms"]]
        self.assertEqual(len(covered), len(set(covered)))
        self.assertEqual(set(covered), {str(room) for cluster in self.world.clusters.values() if house_drawers.drawn(cluster) for room in cluster["rooms"]})


class HouseDrawersRules(unittest.TestCase):
    def test_town_front_uses_the_drawn_socket_and_installed_piece(self):
        front = {"gem": "instance_front", "space": "town", "drawn": True, "piece": "hill"}
        pieces = {"hill": {"path": "res://assets/house_parts/small_towns/hill.glb"}}
        with patch("os.path.isfile", return_value=True):
            self.assertEqual(house_drawers.town_fronts([front], pieces, ROOT), {"town": "icon_model"})
            self.assertEqual(house_drawers.town_fronts([dict(front, drawn=False)], pieces, ROOT), {})
            self.assertEqual(house_drawers.town_fronts([dict(front, gem="object_model")], pieces, ROOT), {})
            self.assertEqual(house_drawers.town_fronts([front], {}, ROOT), {})
        with patch("os.path.isfile", return_value=False):
            self.assertEqual(house_drawers.town_fronts([front], pieces, ROOT), {})
        self.assertEqual(house_drawers.town_fronts([dict(front, settlement=True, piece=None)], {}, ROOT), {"town": "kit_portal"})

    def test_a_partly_planned_building_splits_by_room(self):
        plain = {"smial": False, "house": {}}
        world = type("World", (), {"rooms": {"1": {"text": "a kitchen . "}, "2": {"text": "a hall . "}}, "words": house_drawers.Baked.words})()
        self.assertEqual(list(house_drawers.split(world, ["1", "2"], plain, "mannish", {"1"}, set())), [("kit_crown", ["1"]), ("roof_older", ["2"])])
        self.assertEqual(list(house_drawers.split(world, ["1"], plain, "orcish", set(), set())), [("roof_stays", ["1"])])
        self.assertEqual(list(house_drawers.split(world, ["1"], plain, "orcish", set(), {"1"})), [("roof_older", ["1"])])
        self.assertEqual(list(house_drawers.split(world, ["1"], dict(plain, house={"model": "m"}), "mannish", set(), set())), [("roof_model", ["1"])])

    def test_a_tower_body_takes_the_whole_cluster_it_stands_on_off_the_older_lids(self):
        clusters = {"1": {"rooms": ["1", "2"]}, "4": {"rooms": ["4"]}}
        towers = {"1": {"rooms": ["1", "3"], "placements": [{}]}, "4": {"rooms": ["4"]},
                  "5": {"rooms": ["5"], "placements": [{}]}}
        world = type("World", (), {"towers": towers, "clusters": clusters})()
        self.assertEqual(house_drawers.tower_rooms(world), {"1", "2"})

    def test_tent_needs_its_own_approach_and_fabric_walls(self):
        rooms = {"a": {"text": "a hall . benches", "wall_look": "leather"},
                 "b": {"text": "a store . hides", "wall_look": "canvas"},
                 "road": {"text": "a fork . to the east, a leather tent stands in the grass."}}
        world = type("World", (), {"rooms": rooms, "words": house_drawers.Baked.words})()
        members = ["a", "b"]
        roof = {"smial": False, "ways": [[(1, 0, 0), 0, "road", False, "a"]]}

        def drawer():
            return list(house_drawers.split(world, members, roof, "mannish", set(), set()))

        self.assertEqual(drawer(), [("roof_stays", members)])
        self.assertIn("tent", house_drawers.roof_reason(world, members, roof, "mannish"))
        self.assertEqual(list(house_drawers.split(world, members, roof, "mannish", {"a"}, set())),
                         [("kit_crown", ["a"]), ("roof_older", ["b"])])
        self.assertEqual(list(house_drawers.split(world, members, roof, "mannish", set(), set(members))),
                         [("roof_older", members)])
        rooms["b"]["wall_look"] = "timber"
        self.assertEqual(drawer(), [("roof_older", members)])
        rooms["b"]["wall_look"] = "leather"
        for other in ("a tent lies to the west.", "tents surround the road to the east.",
                      "a tent stands nearby. the road runs east.", "a tent lies between east and west."):
            with self.subTest(other=other):
                rooms["road"]["text"] = "a fork . " + other
                self.assertEqual(drawer(), [("roof_older", members)])

    def test_only_a_registered_drawn_plan_is_a_fitted_house(self):
        plan = "res://data/house_kit/plain/cottage.json"
        world = type("World", (), {"fitted": {plan}})()
        for model, over, drawer in ((plan, True, "kit_fitted"), (plan, False, "roof_model"),
                                    (plan.replace("cottage", "missing"), True, "roof_model"), ("res://assets/cabin.glb", True, "roof_model")):
            roof = {"house": {"model": model}, "model_over": over}
            self.assertEqual(list(house_drawers.split(world, ["1", "2"], roof, "mannish", set(), set())), [(drawer, ["1", "2"])])

    def test_a_planned_lid_counts_only_where_it_is_drawn(self):
        house = {"rooms": ["1", "2"], "capped": [False, False]}
        self.assertTrue(house_drawers.lidded(house, {"1", "2"}))
        self.assertFalse(house_drawers.lidded(house, {"1"}))
        self.assertTrue(house_drawers.lidded(dict(house, capped=[False, True]), {"1"}))
        self.assertFalse(house_drawers.lidded(dict(house, capped=[True, True]), {"1", "2"}))

    def test_a_house_in_small_is_the_kits_only_under_roofs_planned_where_it_stands(self):
        record = {"display": "miniature", "claimed": ["1", "2"], "drawn": {"frame": "town"}}
        house = {"rooms": ["1", "2"], "cells": [1, 2], "capped": [True, False], "roof": {"house": {}}}

        def taken(lids, cluster=house):
            return house_drawers.roofed_by_kit(type("World", (), {**BARE, "clusters": {"1": cluster}, "lids": lids})(), record)

        self.assertTrue(taken({"2": {"frame": "town"}}))
        self.assertFalse(taken({"2": {"frame": "elsewhere"}}))
        self.assertFalse(taken({"1": {"frame": "town"}}))
        self.assertFalse(taken({}))
        self.assertFalse(taken({"2": {"frame": "town"}}, dict(house, rooms=["2", "3"], capped=[False, True])))
        self.assertFalse(taken({"2": {"frame": "town"}}, dict(house, capped=[True, True])))

    def test_a_house_in_small_is_the_kits_under_a_plain_lid_or_a_room_crown_where_every_roof_is_one(self):
        record = {"claimed": ["1", "2", "3"], "drawn": {"frame": "town"}}
        court = {"rooms": ["1", "2"], "cells": [1, 2], "capped": [False, False], "roof": {"house": {}}}
        inner = {"rooms": ["3"], "cells": [3], "capped": [False], "roof": {"house": {}}}
        lid = {"block": "1", "frame": "town", "at": {"1": [0.0, 0.0, 1.0, 1.0]}, "bare": ["2"]}
        held = {**BARE, "clusters": {"1": court, "3": inner}, "plain_lids": {"of": {"1": "1"}, "roofs": {"1": lid}},
                "plain_frames": {"town": {"rooms": {"1": [0.0, 0.0, 1.0, 1.0]}}}}

        def taken(**more):
            return house_drawers.roofed_by_kit(type("World", (), {**held, **more})(), record)

        self.assertTrue(taken(room_crowns={"3": {"rooms": ["3"]}}))
        self.assertFalse(taken())
        self.assertFalse(taken(room_crowns={"3": {"rooms": ["3"]}}, plain_lids=BARE["plain_lids"]))
        for over in ({"smial": True}, {"model_over": True}):
            hill = {"1": court, "3": dict(inner, roof={"house": {}, **over})}
            self.assertFalse(taken(room_crowns={"3": {"rooms": ["3"]}}, clusters=hill))

    def test_a_fitted_miniature_stands_only_in_its_drawn_frame(self):
        plan = "res://data/house_kit/plain/cottage.json"
        roof = {"house": {"model": plan}, "model_over": True}
        cluster = {"rooms": ["1", "2"], "cells": [1, 2], "roof": roof}
        world = type("World", (), {**BARE, "clusters": {"1": cluster}, "lids": {}, "fitted": {plan}, "drawn_in": {"1": "", "2": ""}})()
        record = {"claimed": ["1", "2"], "drawn": {"frame": ""}}
        self.assertTrue(house_drawers.roofed_by_kit(world, record))
        self.assertFalse(house_drawers.roofed_by_kit(world, dict(record, claimed=["1"])))
        self.assertFalse(house_drawers.roofed_by_kit(world, dict(record, drawn={"frame": "town"})))
        world.fitted.clear()
        self.assertFalse(house_drawers.roofed_by_kit(world, record))

    def test_a_covered_cluster_draws_only_by_its_model(self):
        plain = {"cells": [1, 2], "capped": [True, True], "roof": {"house": {}}}
        self.assertFalse(house_drawers.drawn(plain))
        self.assertTrue(house_drawers.drawn(dict(plain, capped=[True, False])))
        self.assertTrue(house_drawers.drawn(dict(plain, roof={"house": {"model": "m"}})))

    def test_a_known_room_never_comes_back_and_a_new_one_may(self):
        record = {"map": "1-9 12", "rooms": {"roofs, old": "1-3", "roofs, stays": "5"}}
        self.assertEqual(house_drawers.risen({"roofs, old": {"1", "3", "10"}}, record), {})
        self.assertEqual(house_drawers.risen({"roofs, old": {"1", "4"}}, record), {"roofs, old": ["4"]})
        self.assertEqual(house_drawers.risen({"roofs, old": {"5"}}, record), {"roofs, old": ["5"]})
        self.assertEqual(house_drawers.risen({"roofs, stays": {"2", "5"}}, record), {})
        self.assertEqual(house_drawers.risen({"ways in, old": {"12"}}, record), {"ways in, old": ["12"]})
        self.assertEqual(house_drawers.spans({"3", "1", "2", "12"}), "1-3 12")


def lower():
    with open(RECORD, encoding="utf-8") as handle:
        record = json.load(handle)
    world = house_drawers.Baked()
    now = house_drawers.rooms_on(house_drawers.census(world))
    if house_drawers.risen(now, record):
        raise SystemExit("risen, not written: %s" % house_drawers.risen(now, record))
    record["map"] = house_drawers.spans(world.rooms)
    record["rooms"] = {name: house_drawers.spans(rooms) for name, rooms in now.items()}
    with open(RECORD, "w", encoding="utf-8") as handle:
        handle.write(json.dumps(record, indent=1) + "\n")


if __name__ == "__main__":
    if "--lower-ratchet" in sys.argv:
        lower()
    else:
        unittest.main()
