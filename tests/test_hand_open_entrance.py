import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import hand_entrances, portal_look, runs, way_sides  # noqa: E402
from bake.room_rules.room_facts.layout import WORLD  # noqa: E402
from bake.side_pieces import side_portals  # noqa: E402
from tests.test_edges_doors import door, emitted, piece, table, way, world  # noqa: E402

DEN = "space:den"
HIDDEN = ["HIDDEN"]


def den(inside="1", outside="2", stated="none", frame=DEN, flags=HIDDEN):
    to_out, to_in = ("east", "west") if int(inside) < int(outside) else ("west", "east")
    rooms = {inside: {to_out: door([outside], "crack", flags)}, outside: {to_in: door([inside], "crack", flags)}}
    step = world(rooms, terrain={inside: "TUNNEL", outside: "WATER"})
    piece(step, inside).update(frame=frame, space=DEN)
    piece(step, outside)["portals"] = [{"space": DEN, "dir": to_in, "to": inside, "look": "model", "icon": "cave", "by": "rule"}]
    entrance = {"room": int(outside), "side": to_in[0], "kind": "cave_mouth", "mouth": "fissure"}
    if stated:
        entrance["door"] = stated
    return step, {DEN: {"sites": [{"entrances": [entrance]}]}}


class HandOpenEntrance(unittest.TestCase):
    def decided(self, **made):
        step, spaces = den(**made)
        held = mock.patch.object(hand_entrances, "spaces", return_value=spaces)
        held.start()
        self.addCleanup(held.stop)
        edge = next(iter(emitted(step).values()))
        doors = table(step)[0].doors.section()
        row = way_sides.row(step, edge)
        faces = {face["room"]: face for face in row["faces"].values()}
        return edge, doors, row, faces

    def test_the_outer_face_has_no_cover_and_no_leaf_whichever_room_comes_first(self):
        for inside, outside, way_in in (("1", "2", "west"), ("2", "1", "east")):
            with self.subTest(outside=outside):
                edge, doors, row, faces = self.decided(inside=inside, outside=outside)
                look = doors["%s:%s" % (outside, way_in)]
                self.assertEqual((look["leaf"], look["cover"], look["found_leaf"], look["described"]), ("none", "", "", True))
                self.assertEqual((faces[outside]["covered"], faces[outside]["leafless"]), (False, True))
                self.assertNotIn("leafless", faces[inside])
                self.assertEqual(edge["a" if edge["door"]["face"] == "a" else "b"], inside)
                self.assertNotIn(row["leaf"]["kind"], ("", "none"))

    def test_the_game_still_knows_the_way_as_a_secret_with_a_door(self):
        edge, doors, row, faces = self.decided()
        self.assertTrue(faces["2"]["secret"] and edge["discovery"]["secret"] and edge["discovery"]["secret_b"] and doors["2:west"]["secret"])
        self.assertEqual(row["states"], ["open", "closed"])

    def test_without_the_hands_none_a_hidden_door_stays_hidden(self):
        for stated in ("hidden", "leaf", ""):
            with self.subTest(stated=stated):
                _edge, doors, row, faces = self.decided(stated=stated)
                self.assertEqual((faces["2"]["secret"], faces["2"]["covered"]), (True, True))
                self.assertNotIn("leafless", faces["2"])
                self.assertEqual(doors["2:west"]["cover"], "rocks")
                self.assertNotIn(row["leaf"]["kind"], ("", "none"))

    def test_one_hole_in_one_frame_is_open_from_both_rooms(self):
        _edge, doors, row, faces = self.decided(frame=WORLD)
        self.assertEqual((doors["1:east"]["leaf"], doors["2:west"]["leaf"], row["leaf"]["kind"]), ("none", "none", "none"))
        self.assertFalse(faces["1"]["covered"] or faces["2"]["covered"])

    def test_a_door_in_plain_sight_loses_its_leaf_too(self):
        _edge, doors, _row, faces = self.decided(flags=[])
        self.assertEqual((doors["2:west"]["leaf"], faces["2"]["leafless"]), ("none", True))

    def test_the_open_side_has_no_unfound_closure_and_the_inner_side_keeps_its_own(self):
        edge, _doors, _row, _faces = self.decided()
        self.assertNotIn("hidden", edge["runs_b"][runs.WHOLE_SIDE])
        self.assertIn("hidden", edge["runs_a"][runs.WHOLE_SIDE])

    def test_the_secret_of_another_room_beside_the_open_side_keeps_its_closure(self):
        rooms = {"1": {"south": way(["2"])}, "2": {"north": way(["1"])}, "3": {"north": door(["4"], "stone", HIDDEN)},
                 "4": {"south": door(["3"], "stone", HIDDEN)}}
        seen = {}
        for stated in ("none", "leaf"):
            step = world(rooms, [("1", "south", "3")])
            piece(step, "2").update(frame=DEN, space=DEN)
            piece(step, "1")["portals"] = [{"space": DEN, "dir": "south", "to": "2", "look": "model", "icon": "cave", "by": "rule"}]
            spaces = {DEN: {"sites": [{"entrances": [{"room": 1, "side": "s", "door": stated, "mouth": "rock_face"}]}]}}
            with mock.patch.object(hand_entrances, "spaces", return_value=spaces):
                seen[stated] = {key: edge["runs_a"][runs.WHOLE_SIDE].get("hidden") for key, edge in emitted(step).items() if key.startswith("1:south")}
        self.assertTrue(any(seen["none"].values()))
        self.assertEqual(seen["none"], seen["leaf"])

    def test_the_side_stage_gets_the_open_look_for_the_outer_face_alone(self):
        edge, doors, _row, _faces = self.decided()
        outer, inner = side_portals.one_face(edge, "b", doors)["door"], side_portals.one_face(edge, "a", doors)["door"]
        self.assertEqual((outer["described"], outer["leaf"]), (True, "none"))
        self.assertNotEqual(inner["leaf"], "none")

    def test_the_mouth_and_the_door_are_read_from_the_one_row(self):
        self.decided()
        self.assertEqual(portal_look.hand_mouth(DEN, "2", "west"), "fissure")
        self.assertTrue(hand_entrances.stated_open(DEN, "2", "west"))
        self.assertFalse(hand_entrances.stated_open(DEN, "1", "east"))


if __name__ == "__main__":
    unittest.main()
