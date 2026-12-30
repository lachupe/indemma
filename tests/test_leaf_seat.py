"""FIX.907 (Fable, 2026-12-04): one owner for what stands on a way's face (fact face.wall, bake/side_pieces/side_pieces.py face_walls()), and the seat of a
way with a leaf (side_stretches.seat()): the face the leaf hangs on, first that applies: (1) its owner (side_pieces.leaf_owner(): the
miniature's room; the one face no cover hides, of two in one frame, FIX.1508; the kit doorway of the house whose model the other room sees);
(2) a face a model owns; (3) the one face whose side closes; (4) the door's word; (5) face a. A seat whose own record closes its side and laid
nothing is T8. Rules on made maps and made stage results, no map state.

    python3 -m unittest tests.test_leaf_seat
"""
# reads: world
import collections
import gzip
import json
import os
import unittest
from unittest import mock

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.room_rules import aloft_tree
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_frame as fr
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_stretches as st
from bake.ways import way_records
from bake.shared import gate_tower
from tools import door_fit
from tests import way_windows  # noqa: F401  (FIX.793 S3: the fixtures state their windows)
from tests import test_side_kits as tk
from tests import test_side_frames as tf
from tests import test_side_portals as tp
from bake.side_pieces import side_frames as sf
from bake.side_pieces import side_portals as portals
from tests.old_bake_support import needs_bake  # noqa: E402

KEY = "a:east|b:west"


def room(x, y):
    return {"x": x, "y": y, "z": 0, "terrain": "FIELD", "region": "r", "floor": 10.0, "text": ""}


def door_way(leaf="field_gate", face="a"):
    door = {"family": "", "flags": [], "secret": False, "size": 1.0, "leaf": leaf}
    if face:
        door["face"] = face
    return {"a": "a", "b": "b", "dir_a": "east", "dir_b": "west", "kind": "opening", "key": KEY, "way_kind": "door", "passage": "level",
            "exit_a": True, "exit_b": True, "closure_a": {"kind": "none"}, "closure_b": {"kind": "none"}, "door": door}


def leaf_row(key=KEY, leaf="field_gate", drawer="way_object"):
    """A way's side row as the edge step writes it (WaySides.rows()): step 4's guesses `kit` and 0.6 on both faces, hinge a."""
    window = {"at": [0.0, 0.0], "width": 1.2, "height": 2.2, "depth": 0.6}
    return {"key": key, "drawer": drawer, "kind": "door", "leaf": {"kind": leaf, "hinge": "a", "size": [1.2, 2.2]},
            "faces": {"a": {"room": "a", "dir": "east", "frame": "world", "wall": "kit", "window": dict(window)},
                      "b": {"room": "b", "dir": "west", "frame": "world", "wall": "kit", "window": dict(window)}}}


class Piece:
    def __init__(self, role):
        self.role = role
        self.kind = ""


def passes(pieces=None, held=None, sides=None, land=(), over_wall=None):
    return {"over_wall": dict(over_wall or {}), "pieces": {k: [Piece(r) for r in rs] for k, rs in (pieces or {}).items()}, "held": dict(held or {}), "sides": dict(sides or {}),
            "land": list(land), "interface": []}


def walls(result, rows=None, edges=None, through=None, framed=(), miniature_rooms=None, laid=None):
    rows = rows or {KEY: leaf_row()}
    args = (result, [{"result": f} for f in framed], rows, edges or {KEY: door_way()}, through, None, miniature_rooms)
    return sp.face_walls(*args, laid=laid) if laid is not None else sp.face_walls(*args)


def rock_way(face="b"):
    way = door_way(face=face)
    way["door"]["look"] = "rockdoor"
    return way


class OutlineRing(unittest.TestCase):
    """A gate in a ring on a town's outline: the ring stands under its own key (city_ring `apart`), and that is the wall the leaf hangs in."""
    def seated(self, stones):
        inside = passes({"ring:town/b#0": stones})
        inside["ring"] = {"apart": {"b:west|": "ring:town/b#0"}, "plan": {"b:west|": {"room": "b", "side": "west", "kind": "palisade", "gate": True}}}
        return walls(passes(), framed=[inside])

    def test_the_leaf_hangs_in_the_ring_that_stands_there(self):
        answers, unseated, unlaid = self.seated(["kit_wall"])
        faces = answers[KEY]["faces"]
        self.assertEqual((faces["a"]["wall"], faces["b"]["wall"], answers[KEY]["hinge"]), ("none", "course:city", "b"))
        self.assertEqual((unseated, unlaid), ([], []))

    def test_a_ring_that_laid_no_stone_is_no_wall(self):
        answers, unseated, _ = self.seated([])
        self.assertEqual(answers[KEY]["faces"]["b"]["wall"], "none")
        self.assertEqual(len(unseated), 1)


class Seat(unittest.TestCase):
    def test_the_rule_in_order(self):
        self.assertEqual(st.seat({"a": "course:fence", "b": "model:space:hut"}, "a"), "b")
        self.assertEqual(st.seat({"a": "course:reed_bed", "b": "course:reed_bed"}, "a", "b"), "b")
        self.assertEqual(st.seat({"a": "model:world", "b": "kit"}, "a", "b"), "b")
        self.assertEqual(st.seat({"a": "model:world", "b": "none"}, "b", "b"), "a")
        self.assertEqual(st.seat({"a": "model:world", "b": "model:space:hut"}, "b", "b"), "a")
        self.assertEqual(st.seat({"a": "none", "b": "kit"}, "b", "a"), "a")
        self.assertEqual(st.seat({"a": "none", "b": "kit"}, "a"), "b")
        self.assertEqual(st.seat({"a": "kit", "b": "course:fence"}, "b"), "b")
        self.assertEqual(st.seat({"a": "none", "b": "none"}, None), "a")
        self.assertEqual(st.seat({"a": "land"}, "b"), "a")


class SeatInARingsGate(unittest.TestCase):
    """A gate between two rooms of one frame is one way of the ring (city_ring `apart` by the way's own key): its leaf's seat is the ring's course."""

    def ring(self, key, gate=True):
        crow = {"course": True, "gate": gate, "kind": "palisade", "ring_wall": ("palisade-a", 8.0, 5.0, 0.9), "ring_kit": "", "cut": {}, "hung": None}
        ring = {"apart": {key: "ring:town/a#course.0"}, "plan": {key: crow}, "gate_ways": {}}
        return dict(passes(held={KEY: "open"}), geos={"ring:town/a#course.0": None}, ring=ring)

    def test_a_gate_the_ring_keeps_by_its_way_stands_in_the_rings_course_on_both_faces(self):
        for key in (KEY, "a:east|"):
            with self.subTest(key=key):
                answers, unseated, unlaid = walls(self.ring(key))
                self.assertEqual({f: face["wall"] for f, face in answers[KEY]["faces"].items()}, {"a": "course:palisade", "b": "course:palisade"})
                self.assertEqual((unseated, unlaid), ([], []))

    def test_a_ring_with_no_gate_there_seats_nothing(self):
        self.assertEqual(walls(self.ring(KEY, gate=False))[1], [(KEY, "a")])


class SeatOfAHalfHiddenDoor(unittest.TestCase):
    """FIX.1508: a leaf hangs once between two rooms of one frame, so a cover on that face left the room that sees the door an empty hole."""

    def hinge(self, covered=(), wall_a=("kit_wall",), wall_b=("kit_wall",), minis=None, word="a", portal="", leaf="field_gate", **face_b):
        row = leaf_row(leaf=leaf)
        for f in "ab":
            row["faces"][f].update(covered=f in covered, secret=f in covered)
        row["faces"]["b"].update(face_b)
        sides = {k: {"blocker": sk.KIT, "family": "worked"} for k in ("a:east|", "b:west|")}
        held = {"a:east|": "model"} if portal == "a" else {"b:west|": "model"} if portal == "b" else {}
        pieces = {k: list(roles) for k, roles in (("a:east|", wall_a), ("b:west|", wall_b)) if roles and k not in held}
        edge = dict(door_way(leaf, word), portal={"space": "space:hut"} if portal else {})
        answers, unseated, _ = walls(passes(pieces=pieces, sides=sides, held=held), {KEY: row}, {KEY: edge}, miniature_rooms=minis)
        self.assertEqual(unseated, [])
        return answers[KEY]["hinge"]

    def test_one_covered_face_leaves_the_leaf_to_the_other_whatever_the_doors_word(self):
        for word in "ab":
            self.assertEqual(self.hinge("a", word=word), "b")
            self.assertEqual(self.hinge("b", word=word), "a")

    def test_every_leaf_hangs_on_the_open_face_whatever_it_is_made_of(self):
        for leaf in ("plank", "kit", "timber_gate", "iron_gate", "portcullis", "field_gate", "palisade_gate", "curtain", "cloth", "furniture", "boulder",
                     "heap", "slab", "plug", "thicket", "branches", "burrow", "inlay", "rockdoor"):
            with self.subTest(leaf=leaf):
                self.assertEqual((self.hinge("a", leaf=leaf), self.hinge("b", word="b", leaf=leaf)), ("b", "a"))

    def test_both_covered_or_none_keeps_the_doors_word(self):
        for covered in ("", "ab"):
            for word in "ab":
                self.assertEqual(self.hinge(covered, word=word), word)

    def test_two_frames_seat_a_leaf_each_and_keep_the_word(self):
        self.assertEqual(self.hinge("a", frame="space:den"), "a")

    def test_a_covered_face_of_bare_land_is_covered_as_the_leaf_it_shows_asks(self):
        row = leaf_row(leaf="boulder")
        row["leaf"]["per_face"] = {"a": {"kind": "plank"}, "b": {}}
        for f in "ab":
            row["faces"][f].update(covered=True, secret=True)
        answers, _, _ = walls(passes(land=("a:east|", "b:west|")), {KEY: row})
        self.assertEqual({f: (face["wall"], face["cover"]["word"]) for f, face in answers[KEY]["faces"].items()}, {"a": ("land", "rocks"), "b": ("land", "")})

    def test_a_face_that_can_show_no_leaf_is_no_seat(self):
        self.assertEqual(self.hinge("a", exit=False), "a")
        self.assertEqual(self.hinge("a", leafless=True), "a")
        self.assertEqual(self.hinge("a", falls=True), "a")
        self.assertEqual(self.hinge("a", wall_b=()), "a")

    def test_a_miniatures_own_front_keeps_the_leaf(self):
        self.assertEqual(self.hinge("a", minis={"a": "space:hut"}), "a")

    def test_the_open_face_of_a_model_seats_the_leaf_of_a_covered_kit_wall(self):
        self.assertEqual(self.hinge("a", portal="b"), "b")
        self.assertEqual(self.hinge("b", portal="b"), "a")


class OpenLand(unittest.TestCase):
    """Two open land rooms with a door between: the seat stands its course either side of the window and its frame; the row names the hinge."""

    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def test_a_door_between_two_fields_hangs_in_its_course(self):
        rooms = {"a": room(0, 0), "b": room(1, 0)}
        world = pw.make_world(rooms)
        world["plates"] = {}
        way = door_way()
        composed = sc.compose(world, [way])
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        ground = tk.ground_of(lambda X, Y: np.full(X.shape, 10.0))
        result = sp.verify(sp.run(world, [way], doc, ground), world, [way], doc, ground)
        answers, unseated, unlaid = walls(result)
        hinge = answers[KEY]["hinge"]
        self.assertIn(hinge, ("a", "b"))
        seat = answers[KEY]["faces"][hinge]
        self.assertTrue(seat["wall"].startswith("course:"), seat)
        self.assertGreater(seat["depth"], 0.0)
        self.assertEqual((unseated, unlaid), ([], []))
        ps, g = result["pieces"][KEY], result["geos"][KEY]
        uc, w = sp.entrance_gap(g, result["sides"][KEY])
        course = [p.u for p in ps if p.role not in sp.CLOSING_OFF]
        self.assertTrue(any(u < uc - w / 2.0 for u in course) and any(u > uc + w / 2.0 for u in course), "a course either side of the window")
        self.assertTrue(any(p.role in fr.FRAME_ROLES for p in ps), "the seat stands its frame")
        self.assertTrue(all(min(face["flanks"]) > 0.0 for face in answers[KEY]["faces"].values()), answers[KEY])
        self.assertTrue(answers[KEY]["framed"])
        self.assertEqual(result["failures"]["T8"], [])

    def rock_door_run(self, laid_room):
        world = pw.make_world({"a": room(0, 0), "b": room(1, 0)})
        world["plates"] = {}
        way = rock_way()
        laid = {("b", "w"): {(0, 0)}} if laid_room else {}
        composed = sc.compose(world, [way])
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        sp.free_laid_rock(doc, [way], laid)
        ground = tk.ground_of(lambda X, Y: np.full(X.shape, 10.0))
        result = sp.verify(sp.run(world, [way], doc, ground), world, [way], doc, ground)
        return doc, result, walls(result, rows={KEY: leaf_row()}, edges={KEY: way}, laid=laid)

    def test_a_rock_door_whose_face_the_planes_laid_stands_in_the_rock_with_no_course_and_no_t8(self):
        doc, result, (answers, unseated, unlaid) = self.rock_door_run(True)
        self.assertEqual(doc["sides"][KEY]["enclosure"]["run"], {"left": 0.0, "right": 0.0, "to_corner": False})
        self.assertNotIn("flank", doc["sides"][KEY]["enclosure"])
        course = [p for p in result["pieces"].get(KEY, ()) if p.role not in sp.CLOSING_OFF and p.role not in fr.FRAME_ROLES]
        self.assertEqual(course, [])
        self.assertEqual([answers[KEY]["faces"][f]["wall"] for f in ("a", "b")], ["land", "land"])
        self.assertEqual((unseated, unlaid, result["failures"]["T8"]), ([], [], []))

    def test_a_rock_door_the_planes_found_no_place_for_keeps_its_course_and_seats_its_leaf_with_no_t8(self):
        doc, result, (answers, unseated, unlaid) = self.rock_door_run(False)
        self.assertTrue(doc["sides"][KEY]["enclosure"]["run"]["to_corner"])
        seat = answers[KEY]["faces"][answers[KEY]["hinge"]]
        self.assertTrue(seat["wall"].startswith("course:"), seat)
        self.assertEqual((unseated, unlaid, result["failures"]["T8"]), ([], [], []))

    def test_a_rock_door_stated_on_face_a_already_free_keeps_its_record_when_laid(self):
        world = pw.make_world({"a": room(0, 0), "b": room(1, 0)})
        world["plates"] = {}
        way = rock_way("a")
        composed = sc.compose(world, [way])
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        before = json.dumps(doc, sort_keys=True)
        sp.free_laid_rock(doc, [way], {("a", "e"): {(0, 0)}})
        self.assertEqual(json.dumps(doc, sort_keys=True), before)
        self.assertFalse(doc["sides"][KEY]["enclosure"]["run"]["to_corner"])


class Owner(unittest.TestCase):

    def test_a_model_owned_face_is_the_seat(self):
        res = passes(pieces={"a:east|": ["core", "core"]}, held={"b:west|": "model"})
        answers, unseated, _ = walls(res, edges={KEY: dict(door_way(), portal={"space": "space:hut"})})
        self.assertEqual(answers[KEY]["hinge"], "b")
        self.assertEqual(answers[KEY]["faces"]["b"]["wall"], "model:space:hut")
        self.assertEqual(unseated, [])

    def test_a_miniature_rooms_face_is_the_seat(self):
        res = passes(pieces={KEY: ["core", "core"]}, sides={KEY: {"blocker": "reed_bed", "family": "natural"}})
        answers, unseated, _ = walls(res, edges={KEY: door_way(face="a")}, miniature_rooms={"b": "space:ruin"})
        self.assertEqual(answers[KEY]["hinge"], "b")
        self.assertEqual(unseated, [])
        answers, _, _ = walls(res, edges={KEY: door_way(face="b")}, miniature_rooms={"a": "space:ruin", "b": "space:ruin"})
        self.assertEqual(answers[KEY]["hinge"], "b")

    def test_a_leaf_hangs_in_the_kit_doorway_of_the_house_whose_model_the_other_room_sees(self):
        res = passes(pieces={KEY: ["kit_wall", "kit_wall", "kit_door"]}, sides={KEY: {"blocker": "kit_wall", "family": "worked"}})
        res["inside"] = {KEY: ["b"]}
        answers, unseated, _ = walls(res, edges={KEY: door_way(face="a")})
        self.assertEqual([answers[KEY]["faces"][f]["wall"] for f in ("a", "b")], ["model:world", "kit"])
        self.assertEqual((answers[KEY]["hinge"], unseated), ("b", []))

    def test_a_gate_under_a_gate_tower_hangs_its_leaf_though_no_side_lays_a_piece_there(self):
        bare = passes(sides={KEY: {"enclosure": {"kind": "fence"}, "entrance": {}}})
        self.assertEqual(walls(bare)[1], [(KEY, "a")])
        answers, unseated, unlaid = walls(dict(bare, ring={"tower_gate": [KEY]}))
        self.assertEqual({f: face["wall"] for f, face in answers[KEY]["faces"].items()}, {"a": "course:city", "b": "course:city"})
        self.assertEqual((unseated, unlaid), ([], []))

    def test_a_gate_of_a_room_the_city_draws_hangs_its_leaf_in_the_citys_own_gate(self):
        bare = passes(sides={KEY: {"enclosure": {"kind": "fence"}, "entrance": {}}})
        with mock.patch.object(aloft_tree, "laid_rooms", return_value=frozenset({"b"})):
            answers, unseated, unlaid = walls(bare)
        self.assertEqual({f: face["wall"] for f, face in answers[KEY]["faces"].items()}, {"a": "course:city", "b": "course:city"})
        self.assertEqual((unseated, unlaid), ([], []))

    def test_a_door_of_a_flet_with_the_citys_screens_hangs_in_the_screen(self):
        bare = passes(sides={KEY: {"enclosure": {"kind": "fence"}, "entrance": {}}})
        self.assertEqual(walls(bare)[2], [(KEY, "seat unlaid")])
        row = leaf_row(leaf="plank")
        with mock.patch.object(aloft_tree, "screened_flets", return_value=frozenset({"a"})):
            answers, unseated, unlaid = walls(bare, rows={KEY: row})
        self.assertEqual({f: face["wall"] for f, face in answers[KEY]["faces"].items()}, {"a": "course:city", "b": "none"})
        self.assertEqual((answers[KEY]["hinge"], unseated, unlaid), ("a", [], []))
        self.assertEqual(answers[KEY]["opening"], dict(aloft_tree.screen_opening(), depth=way_records.depth_of("course:city", "worked")))
        way_records.set_walls({"sides": {"rows": {KEY: row}}}, answers)
        self.assertEqual(door_fit.misfit(row, {}), "")

    def test_a_gate_under_a_gate_tower_hangs_in_the_room_that_holds_the_tower(self):
        res = dict(passes(), ring={"tower_gate": [KEY]})
        for holds in ("a", "b"):
            for face in ("a", "b"):
                answers, unseated, _ = walls(res, edges={KEY: dict(door_way(face=face), doorway={"piece": gate_tower.KIND, "holds": holds})})
                self.assertEqual((answers[KEY]["hinge"], unseated), (holds, []), "the door names face %s" % face)

    def test_a_face_walked_through_is_its_models(self):
        rows = {KEY: leaf_row()}
        rows[KEY]["faces"]["b"]["frame"] = "space:house"
        answers, _, _ = walls(passes(pieces={"b:west|": ["kit_wall", "kit_door"]}), rows=rows, through={"a:east|": "b:west|"})
        self.assertEqual(answers[KEY]["faces"]["a"]["wall"], "model:space:house")
        self.assertEqual(answers[KEY]["hinge"], "a")

    def test_a_walled_face_b_and_a_door_naming_no_face(self):
        res = passes(pieces={"b:west|": ["kit_wall", "kit_wall", "kit_door"]}, sides={"b:west|": {"blocker": "kit_wall", "family": "natural"}})
        answers, unseated, _ = walls(res, edges={KEY: door_way(face=None)})
        self.assertEqual(answers[KEY]["hinge"], "b")
        self.assertEqual(answers[KEY]["faces"]["b"], {"wall": "kit", "depth": way_records.DEPTHS["natural"], "cover": None})
        self.assertEqual(answers[KEY]["faces"]["a"], {"wall": "none", "depth": 0.0, "cover": None})
        self.assertEqual(unseated, [])

    def test_two_frames_each_face_laid_in_its_own(self):
        res = passes(sides={"a:east|": {"blocker": "kit_wall", "family": "worked", "entrance": {}}})
        frame = passes(pieces={"b:west|": ["kit_wall", "kit_door"]})
        answers, unseated, unlaid = walls(res, framed=[frame])
        self.assertEqual(answers[KEY]["hinge"], "b")
        self.assertEqual((unseated, unlaid), ([], []))

    def test_an_unlaid_seat_course_is_t8(self):
        res = passes(sides={KEY: {"enclosure": {"kind": "fence"}, "entrance": {}}}, held={KEY: "open"})
        answers, unseated, unlaid = walls(res)
        self.assertEqual(answers[KEY]["hinge"], "a")
        self.assertEqual(unseated, [(KEY, "a")])
        self.assertEqual(unlaid, [(KEY, "seat unlaid")])

    def test_a_way_marking_another_rooms_wall_stands_in_that_wall(self):
        res = passes(pieces={"c:east|": ["core", "core"]}, held={KEY: "over_wall"}, over_wall={KEY: "c:east|"},
                     sides={KEY: {"enclosure": {"kind": "fence"}, "entrance": {}}, "c:east|": {"blocker": "drystone_wall"}})
        answers, unseated, unlaid = walls(res)
        self.assertEqual(answers[KEY]["faces"]["a"]["wall"], "course:drystone_wall")
        self.assertEqual((unseated, unlaid), ([], []))

    def test_a_doorless_way_has_no_seat_and_no_frame_without_a_course(self):
        rows = {KEY: dict(leaf_row(), leaf={"kind": "none"})}
        answers, unseated, unlaid = walls(passes(), rows=rows)
        self.assertIsNone(answers[KEY]["hinge"])
        self.assertEqual((unseated, unlaid), ([], []))
        rec = {"entrance": {"type": "gap"}, "enclosure": {"kind": "fence", "run": {"to_corner": True}}}
        self.assertFalse(fr.frame_stands(rec, [], 0.0))

    def test_the_answers_fit_the_row_shape(self):
        res = passes(pieces={KEY: ["core"]}, sides={KEY: {"enclosure": {"kind": "fence"}}})
        answers, _, _ = walls(res)
        doc = {"sides": {"schema": 1, "rows": {KEY: leaf_row()}}}
        self.assertEqual(way_records.set_walls(doc, answers), 1)
        self.assertEqual(doc["sides"]["rows"][KEY]["faces"]["a"]["wall"], "course:fence")

    def test_a_built_board_in_a_yard_course_is_its_field_gate_no_taller_than_its_posts(self):
        for board in way_records.YARD_BOARDS:
            row = dict(leaf_row(), leaf={"kind": board, "material": "stone", "size": [2.95, 3.5], "opening": {"width": 2.95, "height": 3.5, "shape": "arch"}},
                       opening={"width": 2.95, "height": 3.5, "shape": "arch"})
            doc = {"sides": {"schema": 1, "rows": {KEY: row}}}
            answers = {KEY: {"faces": {f: {"wall": "course:drystone_wall", "depth": 0.6} for f in row["faces"]}, "hinge": "a"}}
            way_records.set_walls(doc, answers)
            leaf = doc["sides"]["rows"][KEY]["leaf"]
            self.assertEqual((leaf["kind"], leaf["material"]), ("field_gate", "timber"), board)
            self.assertLessEqual(leaf["size"][1], fr.FIELD_GATE_H)
            self.assertTrue(all(face["window"]["height"] <= fr.FIELD_GATE_H for face in doc["sides"]["rows"][KEY]["faces"].values()))
            self.assertEqual((leaf["opening"]["shape"], doc["sides"]["rows"][KEY]["opening"]["shape"]), ("open", "open"), board)
            self.assertEqual(door_fit.form(doc["sides"]["rows"][KEY], doc["sides"]["rows"][KEY]["opening"]), "", board)

    def test_the_yard_rule_run_twice_leaves_the_rows_as_run_once(self):
        for board in way_records.YARD_BOARDS:
            row = dict(leaf_row(), leaf={"kind": board, "material": "stone", "size": [2.95, 3.5]})
            doc = {"sides": {"schema": 1, "rows": {KEY: row}}}
            answers = {KEY: {"faces": {f: {"wall": "course:hedgerow", "depth": 0.6} for f in row["faces"]}, "hinge": "a"}}
            way_records.set_walls(doc, answers)
            once = json.dumps(doc, sort_keys=True)
            self.assertEqual(way_records.set_walls(doc, answers), 0, board)
            self.assertEqual(json.dumps(doc, sort_keys=True), once, board)

    def test_a_gate_in_any_course_is_as_tall_as_the_course_beside_it(self):
        for kind in way_records.YARD_KINDS:
            for board in way_records.YARD_BOARDS:
                for tops, want in (((2.0, 2.0), (2.0, 2.0)), ((1.7, 3.4), (1.7, 3.4)), ((0.9, None), (0.9, 0.9)), ((None, None), (fr.FIELD_GATE_H, fr.FIELD_GATE_H))):
                    row = dict(leaf_row(), leaf={"kind": board, "size": [2.95, 3.5]})
                    doc = {"sides": {"schema": 1, "rows": {KEY: row}}}
                    faces = {f: dict({"wall": "course:" + kind, "depth": 0.6}, **({} if top is None else {"course_top": top})) for f, top in zip(row["faces"], tops, strict=True)}
                    for again in (1, 0):
                        self.assertEqual(way_records.set_walls(doc, {KEY: {"faces": faces, "hinge": "a"}}), again, (kind, board, tops))
                        got = doc["sides"]["rows"][KEY]
                        self.assertEqual((got["leaf"]["kind"], got["leaf"]["size"]), ("field_gate", [2.95, want[0]]), (kind, board, tops))
                        self.assertEqual(tuple(face["window"]["height"] for face in got["faces"].values()), want, (kind, board, tops))
                        seats = got["leaf"].get("per_face") or {}
                        self.assertEqual(tuple(seats.get(f, got["leaf"])["size"][1] for f in got["faces"]), want, (kind, board, tops))

    def test_a_leaf_no_course_flanks_gets_a_free_frame_of_its_own_size(self):
        for flanks, own, kind, want in (([0.0, 0.0], False, "plank", "posts"), ([1.6, 0.0], False, "kit", "posts"), ([1.6, 1.5], False, "plank", "none"),
                                        ([0.0, 0.0], True, "plank", "none"), ([0.0, 0.0], False, "thicket", "none"), ([0.0, 0.0], False, "boulder", "none"),
                                        (None, False, "plank", "none")):
            row = dict(leaf_row(), leaf={"kind": kind, "size": [2.0, 3.0]}, frame={"kind": "none", "file": "", "piece": ""})
            doc = {"sides": {"schema": 1, "rows": {KEY: row}}}
            faces = {f: dict({"wall": "course:building_back", "depth": 0.6}, **({} if flanks is None else {"flanks": flanks})) for f in row["faces"]}
            way_records.set_walls(doc, {KEY: {"faces": faces, "hinge": "a", "framed": own}})
            frame = doc["sides"]["rows"][KEY]["frame"]
            self.assertEqual(frame["kind"], want, (flanks, own, kind))
            if want == "posts":
                self.assertEqual(frame["size"], [2.0, 3.0])

    def test_one_face_in_its_course_is_enough_to_hang_in(self):
        row = dict(leaf_row(), leaf={"kind": "plank", "size": [2.0, 3.0]}, frame={"kind": "none", "file": "", "piece": ""})
        doc = {"sides": {"schema": 1, "rows": {KEY: row}}}
        faces = {"a": {"wall": "none", "depth": 0.0, "flanks": [0.0, 0.0]}, "b": {"wall": "course:fence", "depth": 0.6, "flanks": [1.2, 1.2]}}
        way_records.set_walls(doc, {KEY: {"faces": faces, "hinge": "b"}})
        self.assertEqual(doc["sides"]["rows"][KEY]["frame"]["kind"], "none")

    def test_a_natural_leaf_or_a_built_wall_keeps_its_own_leaf(self):
        for kind, wall in (("thicket", "course:hedgerow"), ("plank", "kit"), ("plank", "course:town_wall")):
            row = dict(leaf_row(), leaf={"kind": kind, "size": [2.0, 3.0]})
            doc = {"sides": {"schema": 1, "rows": {KEY: row}}}
            way_records.set_walls(doc, {KEY: {"faces": {f: {"wall": wall, "depth": 0.6} for f in row["faces"]}, "hinge": "a"}})
            self.assertEqual(doc["sides"]["rows"][KEY]["leaf"]["kind"], kind, wall)

    def test_a_kit_leaf_way_falls_back_to_its_course_with_the_gap(self):
        rec = {"blocker": "kit_wall", "family": "worked", "seed": 3,
               "entrance": {"type": "doorway", "width": 1.2, "at": [16.0, 8.0], "state": "closed", "frame": "kit_doorway", "leaf": "kit"}}
        got = sp.kit_way_course(rec, {"leaf": "plank"})
        self.assertEqual(got["enclosure"]["kind"], sp.KIT_COURSE["worked"])
        self.assertNotEqual(got["entrance"]["frame"], "kit_doorway")
        self.assertEqual(got["entrance"]["at"], rec["entrance"]["at"])


class InstanceBorder(unittest.TestCase):
    """FIX.907 slice 2: a door on an instance's border (a way between the world's land and a frame, side_portals.split(): a way of each face) whose
    frame face is an open room with no kit facts (its letter the room's kit, kit_less): the land pass lays no room of a frame, so the frame's
    pass lays that face's seat course (side_frames.seat_way()); before, the storey composed and laid it and kept nothing (113316 E, 9191 S)."""

    PAIR = "w:west|h0r0:east"

    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def table(self):
        table, facts = tf.house_frame(n=1, faceless=("h0r0",))
        facts["h0r0"] = tf.fact("FIELD")
        table["edges"] = [e for e in table["edges"] if e["key"] != "h0r0:east|"]
        table["edges"].append({"a": "w", "b": "h0r0", "dir_a": "west", "dir_b": "east", "kind": "opening", "key": self.PAIR, "way_kind": "door",
                               "passage": "level", "exit_a": True, "exit_b": True, "discovery": {},
                               "closure_a": {"kind": "hedge", "opening": True, "door": True}, "closure_b": {"kind": "hedge", "opening": True, "door": True},
                               "door": {"family": "", "flags": [], "secret": False, "size": 1.0, "leaf": "field_gate", "face": "b"}})
        return table, facts

    def test_the_frame_face_of_a_border_door_lays_its_seat_course(self):
        table, facts = self.table()
        row = leaf_row(self.PAIR)
        row["faces"]["a"].update(room="w", dir="west")
        row["faces"]["b"].update(room="h0r0", dir="east", frame=tf.HOUSE)
        base = pw.make_world(facts)
        base["way_sides"] = {self.PAIR: row}
        world = pw.make_world({"w": dict(tf.fact("FIELD"), x=0, y=0, floor=10.0)})
        world["plates"] = {"h0r0": dict(facts["h0r0"])}
        edges = portals.split(world, table)
        face = portals.face_key("h0r0", "east")
        self.assertIn(face, {e["key"] for e in edges})
        framed = sf.lay_frames(base, table, edges=edges)
        r = next(f["result"] for f in framed if face in f["result"]["pieces"])
        ps = r["pieces"][face]
        course = [p for p in ps if p.role not in sp.CLOSING_OFF]
        self.assertTrue(course, "the frame's pass lays the seat course of its face")
        self.assertTrue(any(p.role in fr.FRAME_ROLES for p in ps), "and the way's frame")
        self.assertNotIn(face, r.get("open_ways") or {})
        land = tp.land_pass(world, edges)
        answers, unseated, unlaid = sp.face_walls(land, framed, {self.PAIR: row}, {self.PAIR: table["edges"][-1]})
        self.assertEqual(answers[self.PAIR]["hinge"], "b")
        self.assertTrue(answers[self.PAIR]["faces"]["b"]["wall"].startswith("course:"), answers[self.PAIR])
        self.assertEqual((unseated, unlaid), ([], []))


class WhoLays(unittest.TestCase):
    """side_kits.decide() answers who lays a leaf way's side (FIX.793 r8b): a kit nobody has modules for is no 'client' hold a pass must undo
    later (the old kitless() strips): the way is the room's way through its course, composed as any way."""

    def world(self, rooms=("a", "b"), leaf=True):
        world = {"rooms": {r: room(i, 0) for i, r in enumerate(rooms)}, "way_sides": {KEY: leaf_row() if leaf else dict(leaf_row(), leaf={"kind": "none"})}}
        return world

    def test_a_leaf_way_whose_kit_nobody_lays_is_the_rooms_way(self):
        e = dict(door_way(), kit_a={"cause": "building", "family": "no_such_pack"}, kit_b={"cause": "building", "family": "no_such_pack"})
        self.assertIsNone(sk.decide(self.world(), e))
        self.assertEqual(sk.decide(self.world(leaf=False), e), "client")       # no leaf, no seat: the old answer stands

    def test_a_face_in_another_pass_stays_that_passs(self):
        e = dict(door_way(), kit_a={"cause": "building", "family": "no_such_pack"}, kit_b={"cause": "building", "family": "no_such_pack"})
        self.assertEqual(sk.decide(self.world(rooms=("a",)), e), "client")


class CededLine(unittest.TestCase):
    """A face that ceded its line to another key's course (one owner a stretch) stands in that owner's wall (side_stretches.owner_of() of the plan)."""

    def test_a_ceded_face_reads_its_owners_course(self):
        res = passes(pieces={"c:east|": ["core", "core"]}, sides={"c:east|": {"enclosure": {"kind": "drystone_wall"}}, "a:east|": {"enclosure": {"kind": "drystone_wall"}, "entrance": {}}})
        res["ceded_to"] = {"a:east|": "c:east|"}
        rows = {"a:east|": dict(leaf_row("a:east|"), faces={"a": leaf_row()["faces"]["a"]})}
        answers, unseated, unlaid = walls(res, rows=rows, edges={"a:east|": door_way()})
        self.assertEqual(answers["a:east|"]["faces"]["a"]["wall"], "course:drystone_wall")
        self.assertEqual((unseated, unlaid), ([], []))


class TakenOffModel(unittest.TestCase):

    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def test_the_way_lays_inside_and_the_yard_face_keeps_the_model(self):
        rooms = {"a": dict(room(0, 0), terrain="INDOORS"), "b": room(1, 0)}
        world = pw.make_world(rooms)
        world["plates"], world["over"] = {}, {"a": "building"}
        way = dict(door_way(), kit_a=tk.stone("building", "dwarven", roofed=True), side_kit="dwarven", doorway={"piece": "gate", "file": "wallkits/dwarven/gate", "family": "worked", "kit": "dwarven", "arch": "wallkits/dwarven/gate", "of": "gate"})
        composed = sc.compose(world, [way])
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        ground = tk.ground_of(lambda X, Y: np.full(X.shape, 10.0))
        result = sp.verify(sp.run(world, [way], doc, ground), world, [way], doc, ground)
        self.assertNotIn(KEY, result["held"])
        self.assertEqual(result["inside"], {KEY: ["a"]})
        g, ps = result["geos"][KEY], result["pieces"][KEY]
        uc, w = sp.entrance_gap(g, result["sides"][KEY])
        walls_at = [p.u for p in ps if p.role in st.KIT_ROLES]
        self.assertTrue(any(u < uc - w / 2.0 for u in walls_at) and any(u > uc + w / 2.0 for u in walls_at), "a wall either side of the doorway")
        self.assertFalse(any(abs(p.u - uc) < w / 2.0 - p.ar for p in ps if p.role in st.KIT_ROLES), "nothing in the doorway")
        self.assertEqual({k: v for k, v in result["failures"].items() if v}, {})
        self.assertEqual(sp.unproven_holds(result, world, [way]), [])
        answers, unseated, unlaid = walls(result)
        faces = answers[KEY]["faces"]
        self.assertEqual((faces["a"]["wall"], faces["b"]["wall"]), ("kit", "model:world"))
        self.assertEqual((unseated, unlaid), ([], []))

    def test_a_way_the_edge_bake_gave_no_kit_face_stays_the_models_and_the_proof_names_it(self):
        rooms = {"a": dict(room(0, 0), terrain="INDOORS"), "b": room(1, 0)}
        world = pw.make_world(rooms)
        world["plates"], world["over"] = {}, {"a": "building"}
        way = door_way()
        composed = sc.compose(world, [way])
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        ground = tk.ground_of(lambda X, Y: np.full(X.shape, 10.0))
        result = sp.run(world, [way], doc, ground)
        self.assertEqual(result["held"].get(KEY), "model")
        self.assertNotIn(KEY, result.get("inside") or {})
        self.assertEqual([k for k, _ in sp.unproven_holds(result, world, [way])], [KEY], "a held way with no kit faces is a gap the proof names")

    def test_record_refuses_an_edge_with_no_kit_facts(self):
        with self.assertRaises(ValueError):
            sk.record(pw.make_world({"a": room(0, 0), "b": room(1, 0)}), door_way())


class Ratchet(unittest.TestCase):
    """The drawn check on the baked rows (data/world/ways.json.gz, stamped by the side stage): leaf ways whose seat stands no wall stay under
    tests/leaf_seat_ratchet.json `most.unseated`. A world baked before FIX.907 carries no stamp."""

    def test_unseated_leaf_ways_stay_under_the_ceiling(self):
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        path = os.path.join(root, "data", "world", way_records.NAME)
        if not os.path.exists(path):
            self.skipTest("no ways file")
        with gzip.open(path, "rt", encoding="utf-8") as handle:
            doc = json.load(handle)
        if (doc.get("sides") or {}).get("walls_by") != way_records.WALLS_BY:
            self.skipTest("a world baked before FIX.907: the rows' face walls are not the side stage's")
        rows = way_records.sides(doc)
        unseated = sorted(k for k, r in rows.items() if sp.leaf_row(r) and ((r.get("faces") or {}).get((r.get("leaf") or {}).get("hinge")) or {}).get("wall", "none") == "none")
        self.assertLessEqual(len(unseated), sp.seat_ceiling(), unseated[:10])


class FramePieces(unittest.TestCase):
    """MAPEDIT.1346: the drawn check on the baked pieces (data/world/side_pieces.bin): pieces of a way's frame that stand by nothing (no post,
    block, rock, step or cobble on the ground, no lintel) stay under tests/frame_pieces_ratchet.json `most.unheld`; the rule itself is
    tests/test_side_frame.py NothingUnheld on made entrances."""

    STANDING = ("post", "block", "rock", "step", "cobble", "lintel")
    ROLES = ("frame", "lintel", "mouth")

    @needs_bake
    def test_unheld_frame_pieces_stay_under_the_ceiling(self):
        from bake.side_pieces import side_pieces_file
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        path = os.path.join(root, "data", "world", "side_pieces.bin")
        if not os.path.exists(path):
            self.skipTest("no side pieces file")
        head, rec = side_pieces_file.read(path)
        roles, meshes = [str(r) for r in head["roles"]], [str(m) for m in head["meshes"]]
        self.assertNotIn("recess", meshes, "a world baked before the recess mesh was retired (MAPEDIT.1346)")
        role = rec["role"] & 0x7F
        framed = np.isin(role, [i for i, r in enumerate(roles) if r in self.ROLES])
        loose = ~np.isin(rec["mesh"], [i for i, m in enumerate(meshes) if m in self.STANDING])
        found = collections.Counter(meshes[m] for m in rec["mesh"][framed & loose].tolist())
        with open(os.path.join(root, "tests", "frame_pieces_ratchet.json")) as handle:
            most = json.load(handle)["most"]["unheld"]
        self.assertLessEqual(sum(found.values()), most, dict(found))


class Hung(unittest.TestCase):

    def rows(self):
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        path = os.path.join(root, "data", "world", way_records.NAME)
        if not os.path.exists(path):
            self.skipTest("no ways file")
        with gzip.open(path, "rt", encoding="utf-8") as handle:
            rows = way_records.sides(json.load(handle))
        rows = {k: r for k, r in rows.items() if sp.leaf_row(r)}
        if not any(face.get("flanks") is not None for r in rows.values() for face in (r.get("faces") or {}).values()):
            self.skipTest("a world baked before the side stage measured a leaf's flanks")
        return rows

    def test_no_leaf_without_a_frame(self):
        bare = sorted(k for k, r in self.rows().items() if not way_records.hangs(r) and not (r.get("frame") or {}).get("laid")
                      and (r.get("frame") or {}).get("kind") != way_records.FREE_FRAME and r["leaf"]["kind"] not in way_records.OWN_STANDING)
        self.assertEqual(bare, [], "a built leaf with no course either side, no frame of its side and no frame of its own: %d, %s" % (len(bare), bare[:10]))

    def test_no_frame_or_leaf_taller_or_wider_than_its_course_allows(self):
        rows = self.rows()
        off = sorted(k for k, r in rows.items() if (r.get("frame") or {}).get("kind") == way_records.FREE_FRAME
                     and [float(v) for v in r["frame"]["size"]] != [float(v) for v in r["leaf"]["size"][:2]])
        self.assertEqual(off, [], "a free frame is its leaf's size")
        tall = sorted(k for k, r in rows.items() if way_records.yard_of(r.get("faces") or {}) and r["leaf"]["kind"] in way_records.YARD_BOARDS
                      and any("course_top" in face for face in r["faces"].values())
                      and float(r["leaf"]["size"][1]) > max(face["course_top"] for face in r["faces"].values() if "course_top" in face) + 0.01
                      and not way_records.house_door(r.get("frame"), r["leaf"]))
        self.assertEqual(tall, [], "a gate in a course is no taller than the course: %d, %s" % (len(tall), tall[:10]))


if __name__ == "__main__":
    unittest.main()
