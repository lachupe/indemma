"""Hand side lines (data/overlays/sides_hand.json) are laid or reported, never dropped (the coordinator's night plan, 2026-12-03: "wherever a hand
line about sides or walls is silently ignored, make it either applied or reported"): side_hand.hand_sides() stops on a line it cannot read;
side_hand.note_fates() answers every side of every line in the bake's receipt book (bake/inputs/hand_receipts.py, FIX.832), exactly once; side_compose lets the hand's kind decide over a town's edge, a yard's course, a field
wall and a place. Rules over synthetic records.

    python3 -m unittest tests.test_side_hand
"""
import json
import os
import tempfile
import unittest
import unittest.mock

from bake.coarse_plan import plan_world as pw
from bake.room_rules import wall_kits
from bake.side_plan import side_hand as sh
from bake.side_pieces import side_compose as sc


def overlay(lines):
    folder = tempfile.mkdtemp()
    with open(os.path.join(folder, "sides_hand.json"), "w", encoding="utf-8") as handle:
        json.dump({"lines": lines}, handle)
    return folder


class Read(unittest.TestCase):
    def test_a_line_it_cannot_lay_stops_the_bake(self):
        with self.assertRaises(sh.HandLineError):
            sh.hand_sides(overlay({"odd": {"kind": "lava", "sides": ["5 north"]}}))
        with self.assertRaises(sh.HandLineError):
            sh.hand_sides(overlay({"up": {"kind": "cliff", "sides": ["5 up"]}}))
        self.assertEqual(sh.hand_sides(overlay({"ok": {"kind": "cliff", "sides": ["5 north"]}})), {("5", "north"): ("cliff_face", "ok")})

    def test_a_hand_line_can_lay_every_mound_the_words_lay(self):
        self.assertLessEqual(set(sh.MOUND_KINDS), set(sh.HAND_KINDS.values()))

    def test_the_shipped_lines_read(self):
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        sh.hand_sides(os.path.join(root, "data", "overlays"))       # raises on a line it cannot lay

    def test_the_dead_end_between_hazels_has_its_wall_on_the_south_side_only(self):
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        hand = sh.hand_sides(os.path.join(root, "data", "overlays"))
        self.assertEqual(hand[("98679", "south")][0], "drystone_wall")
        self.assertNotIn(("98679", "east"), hand)
        self.assertNotIn(("98679", "west"), hand)

    def test_the_tool_writes_only_kinds_the_bake_lays(self):
        from bake.planes import side_kinds
        path = os.path.join(tempfile.mkdtemp(), "sides_hand.json")
        with self.assertRaises(ValueError):
            side_kinds.add_line(path, "fog", "mist", ["5 north"], "test")      # a word's barrier, no kind the bake lays
        side_kinds.add_line(path, "edge", "cliff", ["5 north"], "test", "up")      # a face line states its way (FIX.798 call C)
        self.assertEqual(sh.hand_sides(os.path.dirname(path)), {("5", "north"): ("cliff_face", "edge")})


class Fates(unittest.TestCase):
    HAND = {("5", "north"): ("fence", "a"), ("6", "east"): ("cliff_face", "b"), ("7", "west"): ("boulder_field", "c"), ("8", "south"): ("fence", "d"),
            ("9", "north"): ("fence", "e"), ("10", "west"): ("boulder_field", "f")}

    def test_every_side_gets_exactly_one_receipt_taken_moved_or_waiting_with_why(self):
        from bake.inputs import hand_receipts as hr
        sides = {"5:north|": {"blocker": "fence", "by": "hand"}, "6:east|60:west": {"blocker": "scree", "by": "hand", "moved": sc.NO_STEP},
                 "7:west|": {"blocker": "scree", "by": "hand", "moved": sc.UNFIT}, "8:south|80:north": {"blocker": "fence", "by": "hand"},
                 "10:west|": {"reason": sc.HAND_UNLAID}}
        book = hr.new_book()
        hr.note(book, "layout_hand.json", "1", "elevation", "taken")          # the story's receipts stay beside the side stage's
        sh.note_fates(book, self.HAND, sides, {"5:north|": [1], "6:east|60:west": [1], "7:west|": [1]}, {"8:south|80:north": "stretch"})
        got = {(e["row"], e["verdict"], e["why"]) for e in hr.receipts(book) if e["field"] == sh.FIELD}
        self.assertEqual(got, {("a 5 north", "taken", ""), ("b 6 east", "moved", "scree: " + sc.NO_STEP), ("c 7 west", "moved", "scree: " + sc.UNFIT),
                               ("d 8 south", "taken", ""), ("e 9 north", "waiting", "no record"), ("f 10 west", "waiting", sh.UNLAID)})
        self.assertEqual(len(book), len(self.HAND) + 1)
        self.assertTrue(all(e["file"] == sh.FILE for e in book.values() if e["field"] == sh.FIELD))
        self.assertEqual(hr.counts(book)[sh.FIELD], {"moved": 2, "taken": 2, "waiting": 2})
        self.assertTrue(sh.refused(book, "10:west|"))
        self.assertFalse(sh.refused(book, "5:north|"))

    def test_a_second_pass_replaces_not_adds(self):
        from bake.inputs import hand_receipts as hr
        book = hr.new_book()
        for _ in range(2):
            sh.note_fates(book, {("5", "north"): ("fence", "a")}, {"5:north|": {"blocker": "fence", "by": "hand"}}, {"5:north|": [1]}, {})
        self.assertEqual(len(book), 1)


class SharedLine(unittest.TestCase):
    def test_a_hand_line_never_becomes_the_twin_of_another_side_on_its_line(self):
        def room(x, floor):
            return {"x": x, "y": 0, "z": 0, "terrain": "FIELD", "region": "r", "floor": floor, "text": ""}

        def closed(rid, side, b="", dir_b=""):
            return {"a": rid, "b": b, "dir_a": side, "dir_b": dir_b, "kind": "closed", "closure_a": {"kind": "none"},
                    "key": "%s:%s|%s" % (rid, side, ("%s:%s" % (b, dir_b)) if b else "")}
        rooms = {"over": room(0, 13.0), "beyond": room(1, 10.0), "under": room(0, 10.0)}
        edges = [closed("beyond", "west", "over", "east"), closed("under", "east")]
        first, second = (e["key"] for e in edges)
        free = sc.compose(pw.make_world(rooms), edges)["sides"]
        self.assertEqual(free[second]["same_as"], first)
        for kind in ("crag", "cliff_face"):
            world = pw.make_world(rooms)
            world["hand_sides"] = {("under", "east"): (kind, "line")}
            result = sc.compose(world, edges)
            mine = result["sides"][second]
            self.assertNotIn("same_as", mine)
            self.assertEqual(mine["by"], sc.HAND_BY)
            self.assertIn(mine["blocker"], [kind] + sc.stand_ins(kind))
            self.assertIn(second, result["runs"][mine["run"]]["edges"])
            self.assertIn(first, result["runs"][result["sides"][first]["run"]]["edges"])


class StandIns(unittest.TestCase):
    """Fable's call C (2026-12-03): "a stand-in is always the same family: rock for a cliff, earth for a bank"; a face kind with no step is
    never handed to the words."""

    def test_a_stand_in_is_of_the_hands_family(self):
        self.assertEqual(sc.stand_ins("cliff_face")[0], "scree")                 # the lowest rock that is no face
        self.assertTrue(all(sc.CATALOGUE[k][0] == "rock" and k not in sc.FACE_KINDS for k in sc.stand_ins("cliff_face")))
        self.assertEqual(sc.stand_ins("boulder_field")[:2], ["boulder_field", "scree"])
        self.assertTrue(all(sc.CATALOGUE[k][0] == "bank" for k in sc.stand_ins("earth_bank")))

    def test_a_cliff_with_no_step_is_its_familys_kind_not_the_words(self):
        world = {"hand_sides": {("1", "north"): ("cliff_face", "gorge")}, "rooms": {"1": {}, "2": {}}}
        e = {"key": "1:north|2:south", "a": "1", "dir_a": "north", "b": "2", "dir_b": "south"}
        with unittest.mock.patch.object(sc, "faces_of", lambda w, e: [("1", {}, "north"), ("2", {}, "south")]):
            weights, why = sc.candidates(world, e, drop=0.0)
        self.assertEqual((list(weights), why), (["scree"], {"scree": sc.HAND_MOVED}))
        with unittest.mock.patch.object(sc, "faces_of", lambda w, e: [("1", {}, "north"), ("2", {}, "south")]):
            weights, why = sc.candidates(world, e, drop=3.0)
        self.assertEqual((list(weights), why), (["cliff_face"], {"cliff_face": sc.HAND_BY}))

    def test_every_hand_kind_fits_a_two_plate_band(self):
        from bake.coarse_plan import plan_world as pw
        band = sc.CELL - 2.0 * max(pw.PLATE_HALF.values())
        for hand_kind, comp_kind in sh.HAND_KINDS.items():
            tries = [comp_kind] + [k for k in sc.stand_ins(comp_kind) if k != comp_kind]
            self.assertTrue(any(sc.fits(k, band, 0.0, False) for k in tries), (hand_kind, comp_kind, band))
            self.assertTrue(any(sc.fits(k, band, 0.0, False) for k in sc.stand_ins(comp_kind)), (hand_kind, comp_kind, band))

    def test_a_hand_rock_line_between_open_city_plates_seats_its_own_kind(self):
        from bake.coarse_plan import plan_world as pw
        rooms = {
            "1618": {"x": 44, "y": -82, "z": 0, "terrain": "CITY", "floor": 0.0, "name": "Pier", "text": ""},
            "1619": {"x": 43, "y": -82, "z": 0, "terrain": "CITY", "floor": 0.0, "name": "Rocky Crag", "text": ""},
        }
        world = pw.make_world(rooms)
        world["hand_sides"] = {("1619", "east"): ("boulder_field", "havens-rocky-crag")}
        edge = {
            "key": "1618:west|1619:east", "a": "1618", "b": "1619", "dir_a": "west", "dir_b": "east", "kind": "closed",
            "kit_a": {"built": False}, "kit_b": {"built": False},
            "closure_a": {"kind": "rock"}, "closure_b": {"kind": "rock"},
        }
        rec = sc.compose(world, [edge])["sides"][edge["key"]]
        self.assertEqual(rec.get("blocker"), "boulder_field")
        self.assertEqual(rec.get("by"), sc.HAND_BY)
        self.assertIsNone(rec.get("reason"))
        self.assertIsNone(rec.get("moved"))

    def test_a_hand_mountain_line_takes_the_place_of_a_caves_wall_beside_an_open_road(self):
        rooms = {"5": {"x": 10, "y": 10, "z": 0, "terrain": "ROAD", "floor": 0.0, "name": "Road", "text": ""}}
        edge = {"key": "5:north|", "a": "5", "dir_a": "north", "kind": "closed", "closure_a": {"kind": "rock"},
                "kit_a": {"built": False, "cause": "cave", "family": "natural", "hewn": False, "pack": wall_kits.packs()["natural"], "plain": True, "roofed": False}}
        world = pw.make_world(rooms)
        self.assertEqual(sc.compose(world, [dict(edge)])["sides"][edge["key"]].get("by"), "kit")
        world = dict(pw.make_world(rooms), hand_sides={("5", "north"): ("crag", "road-rock")})
        rec = sc.compose(world, [dict(edge)])["sides"][edge["key"]]
        self.assertEqual((rec.get("blocker"), rec.get("by"), rec.get("family")), ("crag", sc.HAND_BY, "rock"))
        self.assertTrue(rec.get("closing"))


class OverWall(unittest.TestCase):
    def test_a_hand_closed_face_under_a_one_way_stands(self):
        world = {"hand_sides": {("1199", "north"): ("cliff_face", "river")}, "rooms": {"1197": {}, "1199": {}}}
        way = {"key": "1197:south|1199:north", "a": "1197", "dir_a": "south", "b": "1199", "dir_b": "north", "kind": "opening", "exit_a": True}
        self.assertTrue(sc.hand_walled(world, way))                                     # Fable's call D: the cliff stands, the way is a marker
        self.assertFalse(sc.hand_walled(world, dict(way, exit_b=True)))                  # its own exit there: the way opens it
        self.assertFalse(sc.hand_walled(dict(world, hand_sides={}), way))

    def test_a_frames_way_into_a_land_rooms_hand_face_is_laid_apart_and_still_walled(self):
        """FIX.843: 119686 (a local frame's room) has a one-way south into 12379, whose north the hand closes (mapedit470-forglanduin-north):
        the way is laid as two faces (side_portals.one_face()); the land's face stands closed, the frame's face is the wall's marker."""
        from bake.side_pieces import side_portals as portals
        world = {"hand_sides": {("12379", "north"): ("ruin", "ford")}, "rooms": {"12379": {}}}
        way = {"key": "12379:north|119686:south", "a": "12379", "dir_a": "north", "b": "119686", "dir_b": "south", "kind": "opening",
               "exit_b": True}
        land, frame = portals.one_face(way, "a"), portals.one_face(way, "b")
        self.assertTrue(sc.hand_walled(world, land))
        self.assertIsNone(sc.hand_marked(world, land))
        frame_world = dict(world, rooms={"119686": {}})
        self.assertFalse(sc.hand_walled(frame_world, frame))
        self.assertEqual(sc.hand_marked(frame_world, frame), "12379:north|")
        self.assertIsNone(sc.hand_marked(dict(frame_world, hand_sides={}), frame))
        self.assertFalse(sc.hand_walled(world, portals.one_face(dict(way, exit_a=True), "a")))


if __name__ == "__main__":
    unittest.main()
