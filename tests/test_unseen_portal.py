"""The portal look "unseen" (MAPEDIT.1799): a way into a legend home that draws nothing from outside, while the exit, the door and the inside stay.

    python3 -m unittest tests.test_unseen_portal
"""
import os
import sys
import unittest
from collections import Counter
from types import MappingProxyType, SimpleNamespace
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import portals, way_sides  # noqa: E402
from bake.layout_py import overlay_check, space_doors, space_schema  # noqa: E402
from bake.shared import edge_way  # noqa: E402
from bake.side_pieces import city_ring as ring  # noqa: E402
from bake.side_pieces import hold_proofs, side_compose, side_pieces, side_portals  # noqa: E402
from bake.verification import way_rules  # noqa: E402
from bake.ways import way_records  # noqa: E402
from tests.test_edges_doors import door, emitted  # noqa: E402
from tests.test_edges_portals import OPEN_WAY, entered_world, row  # noqa: E402

KEY = "1:east|2:west"
DOORED = {"1": {"east": door(["2"], "oakdoor")}, "2": {"west": door(["1"], "oakdoor")}}
WINDOW = {"at": [0.0, 8.0], "width": 2.95, "height": 3.5}


class TheHandStatesIt(unittest.TestCase):
    def test_it_keeps_the_legend_home_and_only_it_is_unseen(self):
        for look, unseen in ((space_schema.LOOK_UNSEEN, True), (space_schema.LOOK_DOOR, False)):
            entry = {"front": "1 south", "portals": {"1 south": {"look": look}}}
            self.assertEqual(space_schema.said_display(entry), space_schema.LEGEND_HOME, look)
            self.assertEqual(space_schema.said_unseen(entry), unseen, look)
            self.assertEqual(space_doors.front_look({"display": space_schema.LEGEND_HOME, "entry": entry}), look)

    def test_the_look_none_is_as_it_was(self):
        entry = {"front": "1 south", "portals": {"1 south": {"look": space_schema.LOOK_NONE}}}
        self.assertTrue(space_schema.said_nothing_outside(entry))
        self.assertFalse(space_schema.said_unseen(entry))
        self.assertEqual(space_doors.front_look({"display": "hidden", "entry": entry}), "none")
        self.assertEqual(space_doors.front_look({"display": "portal", "outside": "none", "entry": entry}), "none")

    def test_it_is_said_of_a_side_and_never_of_a_way_up_or_down(self):
        self.assertTrue(overlay_check.valid_portals({"1 south": {"look": "unseen"}}))
        self.assertFalse(overlay_check.valid_portals({"1 up": {"look": "unseen"}}))
        self.assertTrue(overlay_check.valid_portals({"1 up": {"look": "door"}}))


class TheEdgeKeepsTheWay(unittest.TestCase):
    def built(self, look, rooms, at):
        direction = "east" if at == "1" else "west"
        step = entered_world(rooms, {at: [row(direction, look=look)]})
        edge = emitted(step)[KEY]
        return edge, way_sides.row(step, edge)

    def test_only_the_look_and_the_outer_face_differ_from_a_door_front(self):
        for rooms in (OPEN_WAY, DOORED):
            for at, face in (("1", "a"), ("2", "b")):
                with self.subTest(at=at, door=rooms is DOORED):
                    seen, seen_row = self.built("door", rooms, at)
                    unseen, unseen_row = self.built("unseen", rooms, at)
                    self.assertEqual((unseen["portal"]["look"], unseen["portal"]["face"]), ("unseen", face))
                    self.assertEqual(dict(unseen, portal=dict(unseen["portal"], look="door")), seen)
                    self.assertTrue(unseen_row["faces"][face].pop("unseen"))
                    self.assertNotIn("unseen", unseen_row["faces"]["b" if face == "a" else "a"])
                    self.assertEqual(unseen_row, seen_row)
                    self.assertEqual(unseen_row["states"], ["open", "closed"] if rooms is DOORED else ["open"])
                    self.assertTrue(all(f["exit"] for f in unseen_row["faces"].values()))

    def test_no_other_look_marks_a_face(self):
        for look in ("door", "none", "model"):
            _, made = self.built(look, DOORED, "1")
            self.assertFalse(any("unseen" in face for face in made["faces"].values()), look)
            self.assertEqual(edge_way.unseen_face({"portal": {"face": "a", "look": look}}), "", look)

    def test_the_piece_facts_read_it_as_a_door(self):
        self.assertEqual([portals.drawn_as(look) for look in ("unseen", "door", "none", "model")], ["door", "door", "none", "model"])


class TheSideStageHoldsIt(unittest.TestCase):
    EDGE = MappingProxyType({"key": KEY, "a": "1", "dir_a": "east", "b": "2", "dir_b": "west", "exit_a": True, "exit_b": True, "kind": "drawn",
            "portal": {"face": "a", "look": "unseen", "space": "space:home"}})

    def test_only_the_outer_face_is_unseen(self):
        outer = side_portals.one_face(dict(self.EDGE), "a")
        inner = side_portals.one_face(dict(self.EDGE), "b")
        self.assertEqual((edge_way.unseen_face(outer), edge_way.unseen_face(inner)), ("a", "across"))
        self.assertTrue(inner["across"])

    def test_the_outer_face_is_held_and_has_a_proof(self):
        sides, reasons = {}, Counter()
        outer = side_portals.one_face(dict(self.EDGE), "a")
        side_compose.plan_openings({"rooms": {}}, [outer], sides, {}, {}, reasons)
        self.assertEqual((sides, dict(reasons)), ({outer["key"]: {"reason": "unseen"}}, {"unseen": 1}))
        self.assertIn(edge_way.UNSEEN_LOOK, hold_proofs.HOLD_PROOFS)


class TheFacesStandNothing(unittest.TestCase):
    CUT = MappingProxyType({"width": 5.9, "height": 2.4, "shape": "open"})
    WAY = "r:north|o:south"
    OTHER = "s:north|p:south"

    def row(self, key, near, far, unseen=False):
        faces = {"a": {"room": near, "dir": "north", "frame": "world", "window": dict(WINDOW)},
                 "b": {"room": far, "dir": "south", "frame": "world", "window": dict(WINDOW)}}
        if unseen:
            faces["a"]["unseen"] = True
        return {"key": key, "leaf": {"kind": "none"}, "faces": faces}

    def laid(self, rows, gated):
        plan = {"%s:north|" % room: {"gate": True, "kind": ring.PALISADE, "cut": dict(self.CUT), "course": True,
                                     "ring_wall": ("palisade-a", 8.0, 5.0, 0.9), "ring_kit": ""} for room in gated}
        result = {"pieces": {}, "sides": {}, "composed": {}, "geos": {"ring:%s" % room: SimpleNamespace(nx=0.0, ny=1.0, dx=1.0, dy=0.0) for room in gated},
                  "gate_cuts": {}, "ring": {"plan": plan, "apart": {"%s:north|" % room: "ring:%s" % room for room in gated}}}
        seen = []
        real = side_pieces.ring_covers
        with mock.patch.object(side_pieces, "ring_covers", lambda faces, answers, gates, bays: seen.append(sorted(gates)) or real(faces, answers, gates, bays)):
            answers = side_pieces.face_walls(result, [], rows, {}, {}, None, None, set())[0]
        return answers, seen

    def test_a_gate_on_the_first_row_gives_the_unseen_face_nothing(self):
        answers, gates = self.laid({self.WAY: self.row(self.WAY, "r", "o", unseen=True)}, ["r"])
        self.assertEqual(gates, [["b"]])
        outer = answers[self.WAY]["faces"]["a"]
        self.assertEqual((outer["wall"], outer["cover"], outer.get("flanks")), ("none", None, None))

    def test_the_far_face_is_answered_as_without_it(self):
        plain = self.laid({self.WAY: self.row(self.WAY, "r", "o")}, ["r"])[0][self.WAY]["faces"]
        unseen = self.laid({self.WAY: self.row(self.WAY, "r", "o", unseen=True)}, ["r"])[0][self.WAY]["faces"]
        self.assertEqual(unseen["b"], plain["b"])
        self.assertNotEqual(plain["a"]["wall"], "none")

    def test_a_gate_after_an_unseen_row_keeps_both_its_faces(self):
        rows = {self.WAY: self.row(self.WAY, "r", "o", unseen=True), self.OTHER: self.row(self.OTHER, "s", "p")}
        _, gates = self.laid(rows, ["r", "s"])
        self.assertEqual(gates, [["b"], ["a", "b"]])

    def doc(self):
        made = self.row(KEY, "1", "2", unseen=True)
        made["faces"]["b"].update(covered=True, secret=True)
        return {"sides": {"schema": 1, "rows": {KEY: made}}}

    def test_a_covered_far_face_keeps_its_cover_and_the_unseen_face_takes_none(self):
        cover = {"of": "shell"}
        doc = self.doc()
        way_records.set_walls(doc, {KEY: {"faces": {"a": {"wall": "none", "depth": 0.0}, "b": {"wall": "kit", "depth": 0.5, "cover": cover}}, "hinge": "b"}})
        faces = doc["sides"]["rows"][KEY]["faces"]
        self.assertEqual((faces["a"]["cover"], faces["b"]["cover"]), (None, cover))
        for given in (cover, {"of": "ring", "kind": "stone", "mesh": "wall", "piece": 1.0, "colour": "808080", "stones": []}):
            with self.assertRaises(ValueError, msg=given["of"]):
                way_records.set_walls(self.doc(), {KEY: {"faces": {"a": {"wall": "none", "depth": 0.0, "cover": given}}, "hinge": "b"}})

    def test_a_leaf_needs_no_wall_on_the_unseen_face_alone(self):
        made = self.row(KEY, "1", "2", unseen=True)
        made.update(leaf={"kind": "plank"}, frame={"kind": "portal"}, kind="door")
        made["faces"]["a"]["wall"], made["faces"]["b"]["wall"] = "none", "kit"
        self.assertEqual(way_rules.door_parts({KEY: made})["door leaves with no wall on a face"], [])
        made["faces"]["b"]["wall"] = "none"
        self.assertEqual(way_rules.door_parts({KEY: made})["door leaves with no wall on a face"], ["%s plank" % KEY])


if __name__ == "__main__":
    unittest.main()
