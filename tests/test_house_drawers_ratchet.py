# reads: world
import json
import os
import subprocess
import sys
import tempfile
import types
import unittest
from unittest.mock import patch

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import house_drawers  # noqa: E402
import old_kit  # noqa: E402

from tests.old_bake_support import needs_bake  # noqa: E402
from tools.house_lab import elven_roofs  # noqa: E402

EDGES = os.path.join(ROOT, "data", "world", "edges.json.gz")


BARE = {"lids": {}, "plain_lids": {"of": {}, "roofs": {}}, "plain_frames": {}, "room_crowns": {}}

BARE_LIDS = {key: BARE[key] for key in ("plain_lids", "plain_frames", "room_crowns")}


@unittest.skipUnless(os.path.exists(EDGES), "no baked world")
class HouseDrawersRatchet(unittest.TestCase):
    @classmethod
    @needs_bake
    def setUpClass(cls):
        cls.world = house_drawers.Baked()
        cls.rows = house_drawers.census(cls.world)
        cls.made = elven_roofs.build(world=cls.world)
        cls.now, _ = old_kit.census(ROOT)
        cls.listed = old_kit.listed_in(ROOT)

    def test_no_place_is_drawn_old_that_is_not_on_the_list(self):
        self.assertEqual(old_kit.grown(self.now, self.listed), {}, "a new or changed building needs a plan or a whole model, never an old drawer (ADR 0616)")

    def test_every_place_on_the_list_is_still_drawn_old(self):
        self.assertEqual(old_kit.outdated(self.now, self.listed), [], "converted places leave the list: python3 tools/old_kit.py --write")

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

    def test_a_place_leaves_the_list_and_never_joins_it(self):
        row = {"group": "houses", "draws": ["house_walls", "roof_older"]}
        listed = {"1": row, "2": {"group": "forts", "draws": ["roof_stays"]}}
        self.assertEqual(old_kit.grown({"1": row}, listed), {})
        self.assertEqual(old_kit.outdated({"1": row}, listed), ["2"])
        self.assertEqual(old_kit.grown({"3": row}, listed), {"3": ["house_walls", "roof_older"]})
        self.assertEqual(old_kit.grown({"1": dict(row, draws=["stone_walls"])}, listed), {}, "another panel on the same wall is the same exception")
        self.assertEqual(old_kit.grown({"1": dict(row, draws=["house_walls", "icon_code"])}, listed), {"1": ["icon_code"]})
        self.assertEqual(old_kit.grown({"2": {"group": "forts", "draws": ["roof_older"]}}, listed), {"2": ["roof_older"]})
        self.assertEqual(old_kit.grown({"1": dict(row, draws=["house_walls", "roof_stays"])}, listed), {})

    def test_the_command_writes_less_and_refuses_more(self):
        rows = {str(room): {"group": "houses", "draws": ["house_walls"]} for room in (1, 2, 10)}
        with tempfile.TemporaryDirectory() as root:
            path = os.path.join(root, old_kit.LIST)
            os.makedirs(os.path.dirname(path))

            def after(now, listed):
                with open(path, "w", encoding="utf-8") as handle:
                    handle.write(old_kit.text(listed))
                with patch.object(old_kit, "ROOT", root), patch.object(old_kit, "census", return_value=(now, None)), \
                        patch.object(old_kit, "report", return_value=""), patch.object(sys, "argv", ["old_kit.py", "--write"]), patch("builtins.print"):
                    old_kit.main()
                return old_kit.listed_in(root)

            fewer = {"10": rows["10"]}
            self.assertEqual(after(fewer, rows), fewer)
            with self.assertRaises(SystemExit):
                after(rows, fewer)
            self.assertEqual(old_kit.listed_in(root), fewer)

    def test_the_list_holds_room_numbers_known_kinds_and_known_groups_only(self):
        with open(os.path.join(ROOT, old_kit.LIST), encoding="utf-8") as handle:
            held = handle.read()
        rooms = json.loads(held)["rooms"]
        self.assertEqual(held, old_kit.text(rooms))
        for room, row in rooms.items():
            self.assertTrue(room.isdigit(), room)
            self.assertEqual(set(row), {"group", "draws"}, room)
            self.assertIn(row["group"], old_kit.GROUPS)
            self.assertTrue(row["draws"] and set(row["draws"]) <= set(old_kit.KINDS), room)

    def test_this_branch_adds_no_place_by_hand(self):
        def git(*args):
            return subprocess.run(["git", "-C", ROOT, *args], capture_output=True, text=True, check=False)

        base = git("merge-base", "HEAD", "origin/main").stdout.strip()
        held = git("show", "%s:%s" % (base, old_kit.LIST.replace(os.sep, "/"))) if base else None
        if held is None or held.returncode:
            self.skipTest("main holds no list yet")
        self.assertEqual(old_kit.grown(old_kit.listed_in(ROOT), json.loads(held.stdout)["rooms"]), {})

    def test_the_kind_of_a_wall_is_read_from_its_piece(self):
        for file, kind in (("house_parts/bree/board-wall.glb", "house_walls"), ("house_parts/dwarven/hewn-wall.glb", "hewn_walls"),
                           ("house_parts/dwarven/gate-cave-rock.glb", "cave_walls"), ("house_parts/dwarven/wall-band.glb", "dwarven_walls"),
                           ("look/canvas/wall_half", "tent_walls"), ("wallkits/elven/wall.glb", "old_file_walls"), ("house_parts/bree_line/hedge-a.glb", ""),
                           ("house_parts/town_finish/black-rock-wall.glb", "smooth_rock_walls"), ("house_parts/town_finish/black-stone-wall.glb", "house_walls")):
            with self.subTest(file=file):
                self.assertEqual(old_kit.family(file), kind)

    def test_a_lower_storey_is_roofed_old_when_the_one_above_is_not_shown(self):
        rooms = {room: {"look": {}, "culture": "elven", "people": "", "sky": "roofed", "exits": {}} for room in "123"}
        cells = [(0, 0, 0), (0, 0, 1), (5, 0, 0)]
        roof = {"smial": False, "culture_around": "elven", "house": {}, "ways": ()}
        house = {"rooms": ["1", "2"], "cells": cells[:2], "capped": [True, False], "roof": roof}
        lone = {"rooms": ["3"], "cells": cells[2:], "capped": [False], "roof": roof}
        modelled = {"rooms": ["3"], "cells": cells[2:], "capped": [False], "roof": dict(roof, house={"model": "a.glb"})}
        with patch.object(old_kit.house_drawers, "roof_reason", return_value=""):
            for clusters, towers, lids, want in ((house, {}, {"2": {}}, {"1": "roof_older"}), (house, {}, {"1": {}, "2": {}}, {}), (lone, {}, {}, {"3": "roof_older"}),
                                                 (lone, {"3": {"placements": [1]}}, {}, {}), (modelled, {}, {}, {})):
                world = types.SimpleNamespace(rooms=rooms, clusters={"a": clusters}, towers=towers, lids=lids, homes={}, fornost={}, bree={}, plot_rooms=set(), **BARE_LIDS)
                with self.subTest(rooms=clusters["rooms"], lids=lids, towers=towers):
                    self.assertEqual(old_kit.old_lids(world), want)


if __name__ == "__main__":
    unittest.main()
