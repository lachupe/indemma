"""A way in never stands an arch model: an arch stands only in a built wall (ADR 0427), and a front's model is the whole side of its way.

    python3 -m unittest tests.test_no_arch_front
"""
import gzip
import json
import os
import unittest
from unittest import mock

from bake.edges import portals, step
from bake.planes import building_fronts as bf
from bake.planes import entrance_fronts as ef
from bake.planes import front_rules
from bake.room_rules import model_pool
from bake.side_pieces import side_compose as sc
from bake.verification import world_rules
from tests.test_side_compose import opening, room, run

WORLD = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "world")
BEFORE_1615 = 6
CULTURES = ("", "elven", "dunedain", "mannish")


def arches():
    return {p for p in model_pool.records() if model_pool.is_arch(p)}


def way(**portal):
    given = dict({"face": "a", "space": "space:s", "by": "front", "look": "model", "piece": "gate", "model": "", "entrance_model": "",
                  "entrance_piece": ""}, **portal)
    return {"a": "1", "b": "2", "dir_a": "east", "dir_b": "west", "key": "1:east|2:west", "way_kind": "portal", "portal": given}


def decided(**portal):
    edge = way(**portal)
    portals.no_lone_arch(edge["portal"], "")
    return edge


class NoArchFront(unittest.TestCase):
    def test_every_gate_look_of_a_front_is_an_arch(self):
        for look in bf.GATE_LOOK.values():
            self.assertTrue(set(model_pool.pieces_of(look)) <= arches(), look)

    def test_no_front_stands_an_arch_whatever_its_piece_and_look(self):
        ways = [decided(piece=piece) for piece in front_rules.PIECES]
        for piece in (*front_rules.PIECES, "", "cut"):
            for arch in sorted(arches()):
                looks = model_pool.records()[arch]["entrance"]["looks"]
                ways.append(decided(piece=piece, entrance_model=looks[0], entrance_piece=arch))
        for edge in ways:
            said = edge["portal"]
            fronts = front_rules.fronts_of([edge]) + ef.extra_fronts([edge], set())
            self.assertNotIn(said["entrance_piece"], arches(), said)
            for front in fronts:
                models = {bf.pick(front["piece"], culture, "", front.get("look", ""), front["key"]) for culture in CULTURES}
                self.assertFalse(models & arches(), (said, front))

    def test_a_gate_with_no_model_but_an_arch_is_drawn_by_its_side(self):
        for given in ({}, {"entrance_model": "ruin", "entrance_piece": "entrance_stone_archway"}):
            said = decided(**given)["portal"]
            self.assertEqual((said["piece"], said["look"], said["entrance_model"]), ("side", "model", ""), given)
            self.assertEqual(ef.drawn_word("1:east", {}, said, {}, set())[0], "none")

    def test_a_way_its_side_draws_is_no_way_whose_model_is_off(self):
        self.assertEqual(world_rules.off_model_faults([dict(decided(), kind="drawn", passage="into-space")]), [])

    def test_a_gatehouse_a_hand_model_and_a_tower_keep_their_front(self):
        for given in ({"entrance_model": "guardpost", "entrance_piece": "entrance_timber_gatehouse"}, {"model": "res://m.glb"}, {"by": "hand"},
                      {"piece": "tower"}):
            said = decided(**given)["portal"]
            self.assertEqual((said["piece"], said["look"]), (given.get("piece", "gate"), "model"), given)

    def test_a_gate_standing_in_a_built_wall_course_keeps_its_front(self):
        edge = way()
        portals.no_lone_arch(edge["portal"], "", {"file": "wallkits/numenorean/gate"})
        self.assertEqual((edge["portal"]["piece"], edge["portal"]["look"]), ("gate", "model"))

    def test_the_gate_of_a_kit_that_replaced_an_old_course_keeps_its_front(self):
        for kit in ("dwarven_hall", "dwarven_hewn", "fornost_blind", "old_stone_blind"):
            edge = way()
            portals.no_lone_arch(edge["portal"], "", {"file": "house_parts/any/gate", "kit": kit})
            self.assertEqual((edge["portal"]["piece"], edge["portal"]["look"]), ("gate", "model"), kit)

    def test_a_house_kit_or_bare_rock_gate_is_no_wall_course(self):
        for kit in ("bree_house", "dwarven_cavern", "orc_rock"):
            edge = way()
            portals.no_lone_arch(edge["portal"], "", {"file": "house_parts/any/gate", "kit": kit})
            self.assertEqual(edge["portal"]["piece"], "side", kit)

    def test_a_house_front_or_a_cave_mouth_is_no_wall_course(self):
        for file in ("house_parts/elven/gate-wide", "cavekit/gate"):
            edge = way(entrance_model="ruin", entrance_piece="single_arch_stone_mossy")
            portals.no_lone_arch(edge["portal"], "", {"file": file})
            self.assertEqual((edge["portal"]["piece"], edge["portal"]["entrance_piece"]), ("side", ""), file)

    def test_the_step_knows_the_wall_course_before_it_judges_the_arch(self):
        edge = dict(way(), door=None, discovery=None, b="")
        held = mock.MagicMock()
        held.doors.covers.return_value = {}
        held.portals.bare_arch.side_effect = lambda e, doorway: portals.no_lone_arch(e["portal"], "", doorway)
        stands = mock.patch.object(step.kit_face, "annotate", lambda _step, kept: kept.update(doorway={"file": "wallkits/numenorean/gate"}))
        with stands, mock.patch.object(step.runs, "segments", return_value=[]):
            kept = step.emitted(held, edge)
        self.assertEqual(kept["portal"]["piece"], "gate")


class SideDrawnWay(unittest.TestCase):
    def side(self, told="", text="", **more):
        rooms = {"a": room(0, 0, "FIELD", text=text)}
        edge = opening("a", "south", "", "", way="portal", kind="drawn", through=True,
                       portal={"space": "space:s", "look": "model", "piece": "side", "told": told}, **more)
        _, result = run(rooms, [edge])
        return result["sides"][edge["key"]]

    def test_the_gate_the_entered_room_tells_stands_in_the_course_it_names(self):
        rec = self.side("the trail ends at a high wooden fence enclosing the farm, with a wooden gate blocking the entrance.")
        self.assertEqual((rec["enclosure"]["family"], rec["entrance"]["type"]), ("fence", "gate"))

    def test_a_ruined_wall_the_words_name_stands_both_sides_and_no_arch(self):
        rec = self.side("here stands the gate of a long-ruined stone fortress, its archway collapsed and walls ivy-clad.")
        self.assertEqual(rec["enclosure"]["family"], "ruin")
        self.assertNotIn(rec["entrance"]["type"], sc.ARCH_TYPES)

    def test_a_gate_in_the_rock_stays_a_gap_in_the_rock(self):
        rec = self.side("the gate itself is two stone slabs at the foot of the cliff.")
        self.assertEqual((rec["enclosure"]["family"], rec["entrance"]["type"]), ("rock", "gap"))

    def test_a_high_wooden_fence_stands_high(self):
        rec = self.side("the trail ends at a high wooden fence enclosing the farm, with a wooden gate blocking the entrance.")
        self.assertEqual(rec["enclosure"]["kind"], "palisade")

    def test_a_way_no_words_wall_is_left_open(self):
        rec = self.side(text="A path leads to the south.")
        self.assertEqual(rec, {"reason": "open_way"})

    def test_a_way_with_a_door_is_never_left_open(self):
        rec = self.side(text="A path leads to the south.", door={"leaf": "pair", "flags": ["HIDDEN"], "secret": True})
        self.assertNotIn("reason", rec)
        self.assertEqual(rec["enclosure"]["gaps"], 1)


class MadeWorld(unittest.TestCase):
    @unittest.skipUnless(os.path.exists(os.path.join(WORLD, "mouth_seats.json")), "no made world here")
    def test_no_front_row_of_the_made_world_stands_an_arch(self):
        with open(os.path.join(WORLD, "mouth_seats.json"), encoding="utf-8") as handle:
            seats = json.load(handle)
        with gzip.open(os.path.join(WORLD, "edges.json.gz"), "rt", encoding="utf-8") as handle:
            looks = {(e.get("portal") or {}).get("piece") for e in json.load(handle)["edges"]}
        found = sorted(k for k, row in seats["buildings"].items() if (row.get("model") or seats["entrances"].get(k, "")) in arches())
        if "side" not in looks and len(found) == BEFORE_1615:
            self.skipTest("the world was baked before FIX.1615 (NEEDS BAKE): %s" % found)
        self.assertEqual(found, [])


if __name__ == "__main__":
    unittest.main()
