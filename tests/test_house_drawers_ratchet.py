# reads: world
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import house_drawers  # noqa: E402

from tools.house_lab import elven_roofs  # noqa: E402

RECORD = os.path.join(ROOT, "tests", "house_drawers_ratchet.json")


class HouseDrawersRatchet(unittest.TestCase):
    @classmethod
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
        self.assertEqual(self.world.houses, json.loads(json.dumps(made["houses"])), "the elven houses are older than the ways or the joined rows, run python3 -m tools.house_lab.elven_roofs")
        self.assertEqual(self.world.walls, json.loads(json.dumps(made["walls"])), "the walls of the ground rooms are older than the map, run python3 -m tools.house_lab.elven_roofs")

    def test_a_side_beside_unknown_rooms_is_that_of_a_house_that_never_had_them(self):
        looks = elven_roofs.read(elven_roofs.LOOKS_PATH)
        shape, frames = elven_roofs.shape_of(looks), elven_roofs.read(elven_roofs.ROOT / "data" / "world" / "edges.json.gz")["frames"]
        profile = elven_roofs.B.Profile(**shape["profile"])
        for frame in looks["places"]:
            rows = frames[frame]["rooms"]
            held, stands = elven_roofs.held_in(self.world, rows), elven_roofs.stands_in(self.world, rows)
            roofs = {room: roof for room, roof in self.made["roofs"].items() if roof["frame"] == frame}
            own = {room: cover for level in elven_roofs.levels_of(rows, held, stands, profile) for room, cover in level.covers.items()}
            for room, untold in ((room, untold) for room, roof in roofs.items() for untold in roof.get("untold", [])):
                gone = frozenset(other for side in untold["sides"] for other in roofs[room]["tells"][side])
                level = next(one for one in elven_roofs.levels_of(elven_roofs.without(rows, gone), held, stands, profile) if room in one.covers)
                alone = level.plan(room, profile, elven_roofs.finish_of(looks, shape, level.look))
                drawn = [*(row for row in roofs[room]["placements"] if row["key"] not in untold["gone"]), *untold["placements"]]
                if {row["key"]: row for row in drawn} != {row["key"]: row for row in alone["placements"]}:
                    self.assertTrue({*level.covers[room].ridge} - {*own[room].ridge},
                                    f"{room} without {sorted(gone)} is not the roof of a house that never had them, and no known neighbour's roof is the reason")

    def test_every_drawn_room_has_one_roof(self):
        covered = [room for row in house_drawers.roofs(self.world) for room in row["rooms"]]
        self.assertEqual(len(covered), len(set(covered)))
        self.assertEqual(set(covered), {str(room) for cluster in self.world.clusters.values() if house_drawers.drawn(cluster) for room in cluster["rooms"]})


class HouseDrawersRules(unittest.TestCase):
    def test_a_partly_planned_building_splits_by_room(self):
        plain = {"smial": False, "house": {}}
        world = type("World", (), {"rooms": {"1": {"text": "a kitchen . "}, "2": {"text": "a hall . "}}, "words": house_drawers.Baked.words})()
        self.assertEqual(list(house_drawers.split(world, ["1", "2"], plain, "mannish", {"1"}, set())), [("kit_crown", ["1"]), ("roof_older", ["2"])])
        self.assertEqual(list(house_drawers.split(world, ["1"], plain, "orcish", set(), set())), [("roof_stays", ["1"])])
        self.assertEqual(list(house_drawers.split(world, ["1"], plain, "orcish", set(), {"1"})), [("roof_older", ["1"])])
        self.assertEqual(list(house_drawers.split(world, ["1"], dict(plain, house={"model": "m"}), "mannish", set(), set())), [("roof_model", ["1"])])

    def test_a_planned_lid_counts_only_where_it_is_drawn(self):
        house = {"rooms": ["1", "2"], "capped": [False, False]}
        self.assertTrue(house_drawers.lidded(house, {"1", "2"}))
        self.assertFalse(house_drawers.lidded(house, {"1"}))
        self.assertTrue(house_drawers.lidded(dict(house, capped=[False, True]), {"1"}))
        self.assertFalse(house_drawers.lidded(dict(house, capped=[True, True]), {"1", "2"}))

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
