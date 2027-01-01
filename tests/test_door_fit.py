"""FIX.922 (MAPEDIT.1358): a door's leaf fits the opening its side cuts (tools/door_fit.py). Made rows hold the rule; the shipped rows stay under
tests/door_fit_ratchet.json (only falls)."""
# reads: world
import glob
import gzip
import json
import os
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from tools import (
    door_fit,  # noqa: E402
    doorway_openings,  # noqa: E402
)
from tests.old_bake_support import needs_bake  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def made(kind="kit", size=(2.7, 3.4), shape="arch", model=False, piece=True, opening_size=None):
    """A made row and edge: leaf `kind` of `size` in a doorway piece's opening of `shape` (2.7 x 3.4, or `opening_size`); `model` the seat's
    kit leaf model (a file under assets/, the table's `leaves`; True: the dwarven square leaf)."""
    width, height = opening_size or (2.7, 3.4)
    opening = {"width": width, "height": height, "shape": shape}
    if model is True:
        model = "wallkits/dwarven/door-leaf"
    row = {"drawer": "way_object", "leaf": {"kind": kind, "size": list(size), "hinge": "a",
                                            "per_face": {"a": {"model": {"file": "res://assets/%s.glb" % model,
                                                                         "pair": model == "wallkits/elven/door-leaf"}} if model else {}}}}
    edge = {"doorway": {"piece": "gate", "file": "dungeonkit/gate", **({"opening": opening} if piece else {})}} if piece \
        else {"doorway": {"piece": "", "file": ""}}
    return row, edge


class Rule(unittest.TestCase):
    def test_a_leaf_as_large_as_its_opening_and_of_its_form_fits(self):
        for kind in ("kit", "boulder", "thicket", "iron_gate"):
            self.assertEqual(door_fit.misfit(*made(kind, (2.7, 3.4), "arch")), "", kind)
        for kind in ("plank", "pair", "timber_gate", "boulder", "slab", "field_gate"):
            self.assertEqual(door_fit.misfit(*made(kind, (2.7, 3.4), "square")), "", kind)

    def test_a_folk_sized_leaf_in_a_wide_arch_does_not(self):
        why = door_fit.misfit(*made("kit", (1.3, 2.5)))
        self.assertIn("width", why)
        self.assertIn("height", why)

    def test_within_the_tolerance_fits(self):
        self.assertEqual(door_fit.misfit(*made("kit", (2.7 + door_fit.TOLERANCE * 0.5, 3.4 - door_fit.TOLERANCE * 0.5))), "")

    def test_the_plain_arched_leaf_does_not_fit_a_square_opening_a_square_kit_model_and_a_board_do(self):
        self.assertIn("arched", door_fit.misfit(*made("kit", shape="square")))
        self.assertIn("arched", door_fit.misfit(*made("kit", shape="open")))
        self.assertEqual(door_fit.misfit(*made("kit", (1.4, 2.7), shape="square", model=True, opening_size=(1.4, 2.7))), "")
        self.assertEqual(door_fit.misfit(*made("plank", shape="square")), "")


    def test_a_low_courses_field_gate_leaves_the_opening_to_the_other_face(self):
        row, edge = made("kit", shape="arch")
        row["leaf"]["per_face"] = {"a": {"kind": "field_gate"}, "b": {}}
        self.assertEqual(door_fit.misfit(row, edge), "")
        edge["doorway"]["opening"]["shape"] = "square"
        self.assertIn("arched", door_fit.misfit(row, edge))
        row["leaf"]["per_face"]["b"] = {"kind": "field_gate"}
        self.assertEqual(door_fit.misfit(row, edge), "")


class Form(unittest.TestCase):
    """The user, 2026-12-05: "About doors - but the door form has to pass." The leaf's outline is the opening's, both ways, and a model leaf
    keeps its own shape (door_fit.ASPECT_TOLERANCE, 15%), its native bounds and outline measured on its mesh (the table's `leaves`)."""

    def test_the_leaf_models_are_measured_with_their_form(self):
        leaves = door_fit.leaf_models()
        self.assertEqual(leaves[door_fit.PLAIN_LEAF]["shape"], "arch")
        self.assertEqual((leaves[door_fit.PLAIN_LEAF]["width"], leaves[door_fit.PLAIN_LEAF]["height"]), (2.62, 3.36), "the plain leaf's row in wall_kits.json")
        self.assertEqual(leaves["house_parts/timber/gate-leaf"]["shape"], "square")
        self.assertEqual(leaves["house_parts/mannish/gate-leaf-iron"]["shape"], "arch")

    def test_a_square_leaf_in_an_arch_does_not_fit(self):
        for kind in ("plank", "pair", "slab", "field_gate", "palisade_gate", "timber_gate"):
            self.assertIn("square leaf in an arch", door_fit.misfit(*made(kind)), kind)
        self.assertIn("square leaf in an arch", door_fit.misfit(*made("kit", model=True)), "a kit's square model in an arch")

    def test_an_arched_leaf_in_a_square_or_open_opening_does_not_fit(self):
        for shape in ("square", "open"):
            self.assertIn("arched leaf", door_fit.misfit(*made("kit", shape=shape)))
            self.assertIn("arched leaf", door_fit.misfit(*made("iron_gate", shape=shape)), "the bars are arched")
            self.assertIn("arched leaf", door_fit.misfit(*made("kit", shape=shape, model="wallkits/elven/door-leaf")), "the elven pair is arched")

    def test_a_leaf_with_no_outline_fits_any_form(self):
        for kind in ("thicket", "branches", "boulder", "heap", "cloth", "furniture"):
            for shape in ("arch", "square", "open"):
                self.assertEqual(door_fit.misfit(*made(kind, shape=shape)), "", (kind, shape))

    def test_a_model_stretched_past_the_tolerance_is_distorted_a_board_never(self):
        # the dwarven leaf (1.38 x 2.69, one leaf) in a 2.7 x 3.4 square: drawn as a pair 0.77 of its aspect
        self.assertIn("drawn 0.77 of its aspect", door_fit.misfit(*made("kit", shape="square", model=True)))
        # the timber gate's pair (1.43 x 3.46 a half) in a 2.95 x 3.5 square: within it
        self.assertEqual(door_fit.misfit(*made("timber_gate", (2.95, 3.5), "square", opening_size=(2.95, 3.5))), "")
        self.assertIn("aspect", door_fit.misfit(*made("timber_gate", (2.1, 3.15), "square", opening_size=(2.1, 3.15))))
        for size in ((5.0, 1.0), (0.6, 4.0)):
            self.assertEqual(door_fit.misfit(*made("plank", size, "square", opening_size=size)), "", "a board is built to any size")
        within = (2.62 * 3.4 / 3.36 * (1 + door_fit.ASPECT_TOLERANCE * 0.9), 3.4)
        self.assertEqual(door_fit.distortion(made("kit", within)[0]), "", "within the tolerance")
        beyond = (2.62 * 3.4 / 3.36 * (1 + door_fit.ASPECT_TOLERANCE * 1.1), 3.4)
        self.assertIn("aspect", door_fit.distortion(made("kit", beyond)[0]), "past the tolerance")

    def test_a_gate_lifted_in_its_town_is_built_to_its_opening_not_stretched(self):
        from unittest import mock
        row, edge = made("iron_gate", (4.2, 3.4), "open", opening_size=(4.2, 3.4))
        row["key"] = "1:north|2:south"
        row["faces"] = {"a": {"frame": "world"}, "b": {"frame": "space:town"}}
        self.assertIn("aspect", door_fit.distortion(row))
        with mock.patch.object(door_fit, "gate_models", return_value={row["key"]: {"lift_frame": "space:town", "bars": 7}}):
            self.assertEqual((door_fit.distortion(row), door_fit.misfit(row, edge)), ("", ""))

    def test_an_arched_leaf_out_of_shape_in_an_arch_waits_on_its_model_in_view(self):
        """The plain arched leaf in the rock's narrow arch (2.0 x 3.65): the form is right, the shape waits on module:door-leaf-arched-narrow;
        report() names it, misfits() does not count it. A board there would be a square leaf in an arch."""
        row, edge = made("kit", (2.0, 3.65), opening_size=(2.0, 3.65))
        self.assertIn("aspect", door_fit.distortion(row))
        self.assertEqual(door_fit.misfit(row, edge), "")
        self.assertEqual(door_fit.report({"k": row}, {"k": edge}), {"k": "%s %s" % (door_fit.WAITS, door_fit.WAITS_MODEL[door_fit.PLAIN_LEAF])})
        square, edge2 = made("kit", (2.0, 3.65), shape="square", opening_size=(2.0, 3.65))
        self.assertIn("arched leaf", door_fit.misfit(square, edge2), "a wrong form never waits")

    def test_a_cut_the_side_stage_makes_is_never_an_arch(self):
        from bake.ways import way_records
        key = "1:east|2:west"
        row = {"key": key, "faces": {"a": {"room": "1"}}, "leaf": {"kind": "plank", "size": [1.2, 2.2]}, "drawer": "way_object"}
        way_records.set_walls({"sides": {"rows": {key: row}}}, {key: {"faces": {}, "hinge": None,
                                                                     "opening": {"width": 2.0, "height": 3.0, "shape": "arch"}}})
        self.assertEqual(row["opening"]["shape"], "open")
        self.assertEqual(door_fit.misfit(row, {}), "")

    def test_a_way_with_no_opening_on_its_record_is_unowned(self):
        self.assertEqual(door_fit.misfit(*made(piece=False)), "unowned")

    def test_only_drawn_leaves_count(self):
        row, edge = made("kit", (1.0, 1.0))
        rows = {"k": row, "none": dict(row, leaf={"kind": "none"}), "model": dict(row, drawer="model:space:x")}
        self.assertEqual(list(door_fit.misfits(rows, {k: edge for k in rows})), ["k"])


class ModelSeat(unittest.TestCase):
    """Slice 5 (the Coordinator, applying Fable's conditions to the measured 17, 2026-12-05): a seat a model holds does not make the model the
    leaf's drawer by itself: tools/model_door_check.gd found 14 of 17 such models with no leaf of their own ("not allowed: dropping the leaf").
    FIX.934: the model draws the way's door only where its own leaf on the face the way meets is a measured fact (tools/model_doors.py,
    data/model_doors.json; bake/room_rules/model_doors.py answers per face); elsewhere WayObject keeps the leaf. A row the edge step gave a model (an
    entrance model's own door, a gem's gate) stays in view as "model-drawn"."""

    def row(self):
        return {"key": "1:west|2:east", "drawer": "way_object", "by": {"drawer": "WayObject"}, "kind": "door",
                "leaf": {"kind": "field_gate", "hinge": "a", "size": [1.2, 2.2]},
                "faces": {"a": {"room": "1", "window": {"width": 1.2, "height": 2.2}}, "b": {"room": "2", "window": {"width": 1.2, "height": 2.2}}}}

    def stamp(self, row, model):
        from bake.ways import way_records
        face = {"wall": "model:space:hut", "depth": 0.6}
        if model is not None:
            face["model"] = model
        way_records.set_walls({"sides": {"rows": {row["key"]: row}}}, {row["key"]: {"faces": {"a": face, "b": {"wall": "none", "depth": 0.0}},
                                                                                    "hinge": "a"}})
        return row

    def test_a_way_whose_seat_a_model_holds_keeps_way_objects_leaf(self):
        for model in (None, {"file": "res://assets/x/hut.glb", "face": "back", "leaf": False}):
            row = self.stamp(self.row(), model)
            self.assertEqual(row["drawer"], "way_object")
            self.assertTrue(door_fit.leaf_row(row), "the leaf stays WayObject's (never dropped)")

    def test_the_models_own_leaf_on_the_face_draws_the_door(self):
        from bake.ways import way_records
        row = self.stamp(self.row(), {"file": "res://assets/x/hut.glb", "face": "front", "leaf": True})
        self.assertEqual(row["drawer"], "model:space:hut")
        self.assertEqual(row["by"]["drawer"], way_records.MODEL_LEAF_BY)
        self.assertEqual(row["faces"]["a"]["model"], {"file": "res://assets/x/hut.glb", "face": "front"}, "the seat names its model's file")
        self.assertEqual(door_fit.report({row["key"]: row}, {}), {row["key"]: door_fit.MODEL_DRAWN})

    def test_a_standing_houses_doorway_is_the_ways_opening(self):
        from bake.room_rules import model_doors
        path, front = next((key, record["faces"]["front"]) for key, record in model_doors.table().items() if model_doors.standing_house(key))
        row = self.stamp(self.row(), {"file": path, "face": "front", "leaf": True})
        self.assertEqual([row["opening"][k] for k in ("width", "height")], [front["opening"][k] for k in ("width", "height")])
        self.assertEqual(row["leaf"]["size"], [front["opening"]["width"], front["opening"]["height"]])
        self.assertEqual({(f["window"]["width"], f["window"]["height"]) for f in row["faces"].values()}, {tuple(row["leaf"]["size"])})
        self.assertNotIn("opening", self.stamp(self.row(), {"file": "res://assets/x/hut.glb", "face": "front", "leaf": True}))

    def test_a_model_on_a_face_that_is_not_a_model_wall_is_refused(self):
        from bake.ways import way_records
        row = self.row()
        with self.assertRaises(ValueError):
            way_records.set_walls({"sides": {"rows": {row["key"]: row}}}, {row["key"]: {"faces": {"a": {
                "wall": "kit", "depth": 0.6, "model": {"file": "res://assets/x/hut.glb", "face": "front", "leaf": True}}}}})


class ModelFaces(unittest.TestCase):

    def edges(self, *ways):
        return [{"key": "%s:%s|%s:%s" % (a, da, b, db), "a": a, "b": b, "dir_a": da, "dir_b": db, "exit_a": True, "exit_b": True,
                 "door": {"leaf": "plank"} if door else None} for a, da, b, db, door in ways]

    CABIN = "res://assets/props/meshy-houses/Small_Cabin.glb"

    def test_the_way_the_house_record_fronts_meets_the_front(self):
        from bake.room_rules import model_doors
        edges = self.edges(("7", "north", "6", "south", True), ("7", "west", "9", "east", True), ("7", "south", "5", "north", False))
        faces = model_doors.Faces({"models": {"7": self.CABIN}, "edges": edges, "houses": [
            {"rooms": ["7"], "model": self.CABIN, "front": {"room": "7", "dir": "west", "to": "9", "door": True}}]})
        west = faces.of("7:west|9:east", {"room": "7", "dir": "west"})
        north = faces.of("7:north|6:south", {"room": "7", "dir": "north"})
        self.assertEqual((west["face"], north["face"]), ("front", "left"), "the record's front; with +Z turned west the model's +X points south")
        self.assertEqual((west["leaf"], north["leaf"]), (True, False), "the cabin's leaf is on its front only (measured)")
        self.assertEqual(faces.of("7:west|9:east", {"room": "9", "dir": "east"})["face"], "front", "the far face meets the same model face")

    def test_a_house_of_two_rooms_has_one_front_the_records(self):
        from bake.room_rules import model_doors
        edges = self.edges(("7", "north", "6", "south", True), ("8", "south", "5", "north", True), ("7", "east", "8", "west", False))
        faces = model_doors.Faces({"models": {"7": self.CABIN, "8": self.CABIN}, "edges": edges, "houses": [
            {"rooms": ["7", "8"], "model": self.CABIN, "front": {"room": "7", "dir": "north", "to": "6", "door": True}}]})
        front = faces.of("7:north|6:south", {"room": "7", "dir": "north"})
        back = faces.of("8:south|5:north", {"room": "8", "dir": "south"})
        self.assertEqual((front["face"], front["leaf"]), ("front", True), "the model draws the door the window turns it to")
        self.assertEqual((back["face"], back["leaf"]), ("back", False), "no leaf of the model's there: WayObject draws that door")
        self.assertEqual(faces.of("7:east|8:west", {"room": "7", "dir": "east"})["face"], "inside")

    def test_a_room_the_model_does_not_stand_on_meets_no_face_of_it(self):
        from bake.room_rules import model_doors
        edges = self.edges(("7", "north", "6", "south", True), ("8", "north", "5", "south", True))
        faces = model_doors.Faces({"models": {"7": self.CABIN, "8": self.CABIN}, "edges": edges, "houses": [
            {"rooms": ["7", "8"], "model": self.CABIN, "house_stands": ["7"], "front": {"room": "7", "dir": "north", "to": "6", "door": True}}]})
        self.assertEqual(faces.of("7:north|6:south", {"room": "7", "dir": "north"})["face"], "front")
        self.assertIsNone(faces.of("8:north|5:south", {"room": "8", "dir": "north"}), "its door is the window's own leaf")

    def test_a_house_with_no_way_out_on_a_side_gives_no_face(self):
        from bake.room_rules import model_doors
        edges = self.edges(("7", "north", "6", "south", True))
        faces = model_doors.Faces({"models": {"7": self.CABIN}, "edges": edges, "houses": [{"rooms": ["7"], "model": self.CABIN}]})
        got = faces.of("7:north|6:south", {"room": "7", "dir": "north"})
        self.assertEqual((got["face"], got["leaf"]), ("", False))

    def test_every_model_a_seat_names_is_in_the_table(self):
        from tools import model_doors as measure
        world = os.path.join(ROOT, "data", "world")
        if not os.path.exists(os.path.join(world, "edges.json.gz")):
            self.skipTest("no baked world")
        from bake.room_rules import model_doors
        missing = [m for m in measure.seat_models(world) if m not in model_doors.table()]
        self.assertEqual(missing, [], "tools/model_doors.py measures every model a seat can name")

    def test_the_table_is_what_the_models_measure(self):
        from tools import model_doors as measure
        if not os.path.exists(os.path.join(ROOT, "assets", "props", "meshy-houses", "Small_Cabin.glb")):
            self.skipTest("no assets/")
        from bake.room_rules import model_doors
        recorded = measure.record_faces()
        for name in ("props/meshy-houses/Small_Cabin", "props/meshy-houses/Village_Timber", "props/meshy-ks2/Tower_Small_Mannish"):
            self.assertEqual(model_doors.table().get(name), measure.measure(os.path.join(ROOT, "assets", name + ".glb"), recorded.get(name, ())), name)

    def test_every_model_file_has_a_row_and_every_recorded_way_in_is_a_doorway(self):
        from tools import model_doors as measure
        if not os.path.exists(os.path.join(ROOT, "assets", "props", "meshy-houses", "Small_Cabin.glb")):
            self.skipTest("no assets/")
        from bake.room_rules import model_doors
        table = model_doors.table()
        self.assertEqual([n for n in measure.names() if n not in table], [], "python3 tools/model_doors.py writes a row for every model file")
        short = {n: sorted(set(faces) - set(table[n]["doorways"])) for n, faces in measure.record_faces().items() if n in table}
        self.assertEqual({n: f for n, f in short.items() if f}, {}, "a piece row's way in is a doorway of its model")

    def test_a_row_a_model_draws_is_reported_model_drawn(self):
        key = "1:west|2:east"
        row = {"key": key, "drawer": "model:space:hut", "kind": "door", "leaf": {"kind": "plank", "hinge": "a"}, "faces": {"a": {}, "b": {}}}
        self.assertEqual(door_fit.misfits({key: row}, {}), {})
        self.assertEqual(door_fit.report({key: row}, {}), {key: door_fit.MODEL_DRAWN})


class NoLeafInNothing(unittest.TestCase):
    """Slice 5, B (Fable, 2026-12-05: "no leaf in nothing; the line's owner lays the seat course")."""

    class P:
        def __init__(self, h):
            self.h = h

    def test_a_course_rings_gate_cuts_the_gap_as_tall_as_its_course(self):
        from bake.side_pieces import city_ring
        self.assertEqual(city_ring.course_cut([self.P(1.1), self.P(1.6)], 2.6), {"width": 2.6, "height": 1.6, "shape": "open"})
        self.assertIsNone(city_ring.course_cut([], 2.6), "nothing stood: no seat, no opening (the way stays unowned, never a leaf in nothing)")

    def test_a_doors_way_is_never_the_interfaces(self):
        from unittest import mock

        from bake.side_pieces import side_city
        edges = [{"key": "1:east|2:west", "exit_a": True, "door": {"leaf": "thicket"}}, {"key": "3:east|4:west", "exit_a": True}]
        with mock.patch.object(side_city, "near_keys", return_value={"1:east|2:west", "3:east|4:west"}), \
                mock.patch.object(side_city, "city_keys", return_value=set()):
            self.assertEqual(side_city.interface_keys({"rooms": {}}, edges), {"3:east|4:west"})


class Cut(unittest.TestCase):
    """Slice 2: a way with no doorway piece: its opening is the cut the side stage made (side_pieces.cut_of()), written into the row once
    (way_records.set_walls()); the window and the leaf follow it. No entrance row: no cut, the folk's door stays."""

    class P:
        def __init__(self, h, role="core"):
            self.h, self.role = h, role

    ROW = {"key": "1:east|2:west", "faces": {"a": {"room": "1", "dir": "east", "window": {"width": 1.2, "height": 2.2}},
                                             "b": {"room": "2", "dir": "west", "window": {"width": 1.2, "height": 2.2}}},
           "leaf": {"kind": "thicket", "size": [1.2, 2.2]}, "drawer": "way_object"}

    def test_a_frame_that_sets_a_height_is_the_cut(self):
        from bake.side_pieces import side_pieces as sp
        ent = {self.ROW["key"]: [0.0, 1.2, "gate", "", {"frame": "posts_lintel", "opening": [1.2, 2.4]}]}
        self.assertEqual(sp.cut_of(self.ROW, ent, {}, 0.6), {"width": 1.2, "height": 2.4, "shape": "square", "depth": 0.6})

    def test_a_gap_with_no_top_is_as_tall_as_what_stands_beside_it(self):
        from bake.side_pieces import side_pieces as sp
        ent = {self.ROW["key"]: [0.0, 4.0, "doorway", "", {"frame": "none"}]}
        pieces = {self.ROW["key"]: [self.P(4.15), self.P(3.9), self.P(9.0, role=sorted(sp.CLOSING_OFF)[0])]}
        self.assertEqual(sp.cut_of(self.ROW, ent, pieces, 0.6), {"width": 4.0, "height": 4.15, "shape": "open", "depth": 0.6})

    def test_no_entrance_row_no_cut(self):
        from bake.side_pieces import side_pieces as sp
        self.assertIsNone(sp.cut_of(self.ROW, {}, {}, 0.6))
        self.assertIsNone(sp.cut_of(self.ROW, {self.ROW["key"]: [0.0, 1.2, "model", "", {}]}, {}, 0.6))

    def test_a_way_into_a_plot_house_keeps_the_house_s_doorway(self):
        from bake.side_pieces import side_pieces as sp
        from bake.ways import way_records
        key = self.ROW["key"]
        rows = {key: self.ROW, "2:east|3:west": {"key": "2:east|3:west", "faces": {"a": {"room": "2", "dir": "east"}, "b": {"room": "3", "dir": "west"}}},
                "8:east|9:west": {"key": "8:east|9:west", "faces": {"a": {"room": "8", "dir": "east"}, "b": {"room": "9", "dir": "west"}}}}
        doorways = sp.plot_doorways([{"rooms": ["2", "3"], "design": "hut"}], rows)
        self.assertEqual(doorways, {key}, "neither the way between the house's own rooms nor one far from it")
        laid = {"pieces": {key: [self.P(4.15)]}, "entrances": {key: [0.0, 4.0, "doorway", "", {"frame": "none"}]}}
        kit, _, _ = sp.face_walls(laid, [], {key: rows[key]}, {})
        house, _, _ = sp.face_walls(laid, [], {key: rows[key]}, {}, house_doorways=doorways)
        self.assertEqual((kit[key]["opening"]["width"], kit[key]["opening"]["height"]), (4.0, 4.15))
        self.assertEqual({k: house[key]["opening"][k] for k in ("width", "height", "shape")}, {"width": 1.2, "height": 2.2, "shape": "square"})
        row = json.loads(json.dumps(self.ROW))
        way_records.set_walls({"sides": {"rows": {key: row}}}, house)
        self.assertEqual(door_fit.misfit(row, {}), "", "the leaf hangs in an opening the record names")

    def test_the_side_stage_hands_the_plot_houses_of_its_table_to_the_face_walls(self):
        from bake.shared import world_io
        from bake.side_pieces import side_frames, side_variants
        from bake.side_pieces import side_pieces as sp
        from bake.sockets import gem_fronts
        outside = {"key": "1:east|2:west", "faces": {"a": {"room": "1", "dir": "east"}, "b": {"room": "2", "dir": "west"}}}
        inside = {"key": "2:east|3:west", "faces": {"a": {"room": "2", "dir": "east"}, "b": {"room": "3", "dir": "west"}}}
        rows = {row["key"]: row for row in (outside, inside)}

        class Reached(Exception):
            pass

        stubbed = ("drawn_floors", "sk", "pw", "landform_field", "side_open", "sc", "way_records", "side_miniature", "sc_city", "plan_of",
                   "portals", "support", "rim", "sm", "free_laid_rock", "st", "mouth_opening", "flat_of", "side_hand", "piece_footing",
                   "verify", "run", "bridges_of", "sb", "model_doors", "shell_take")
        stubs = {name: mock.MagicMock() for name in stubbed}
        stubs["pw"].load_world.return_value = {"rooms": {}}
        stubs["way_records"].sides.return_value = rows
        stubs["plan_of"].return_value = {"off": [], "sides": {}}
        face_walls = mock.Mock(side_effect=Reached)
        with tempfile.TemporaryDirectory() as out_dir, mock.patch.multiple(sp, face_walls=face_walls, **stubs), \
                mock.patch.object(world_io, "WorldFolder"), mock.patch.object(world_io, "surface_of"), \
                mock.patch.object(gem_fronts, "after_fit"), \
                mock.patch.object(world_io, "parse_edges", return_value={"edges": [], "plots": [{"rooms": ["2", "3"], "design": "hut"}]}), \
                mock.patch.object(side_frames, "table_rooms"), mock.patch.object(side_frames, "off_storeys"), \
                mock.patch.object(side_frames, "lay_all"), mock.patch.object(side_variants, "places_of"):
            with open(os.path.join(out_dir, "heights.json"), "w", encoding="utf-8") as handle:
                json.dump({"rooms": {}}, handle)
            with self.assertRaises(Reached):
                sp.stage("map", out_dir, "overlays", None)
        self.assertIn({outside["key"]}, face_walls.call_args.args)

    def test_a_ring_gate_is_the_cut_of_a_way_the_stage_handed_to_the_ring(self):
        """Slice 5: a town ring's gate (no entrance row of the side stage's) cuts the opening: the gap between its flanks, as tall as the
        flank module, open to the top (city_ring.gate_cut()); the face's own key finds it too (a way split between two frames)."""
        from bake.side_pieces import city_ring
        from bake.side_pieces import side_pieces as sp
        cut = city_ring.gate_cut({"ruined": False}, city_ring.STONE, 3.4, 1.0)
        self.assertEqual(cut, {"width": 3.4, "height": city_ring.MODULE[city_ring.STONE][2], "shape": "open"})
        self.assertEqual(city_ring.gate_cut({"ruined": True}, city_ring.STONE, 3.4, 1.0)["height"], city_ring.MODULE["ruin"][2])
        self.assertEqual(sp.cut_of(self.ROW, {}, {}, 0.6, {"1:east|": cut}), dict(cut, depth=0.6))
        self.assertEqual(sp.cut_of(self.ROW, {}, {}, 0.6, {self.ROW["key"]: cut}), dict(cut, depth=0.6))
        self.assertIsNone(sp.cut_of(self.ROW, {}, {}, 0.6, {}))

    def test_set_walls_writes_the_cut_once_and_the_leaf_fits_it(self):
        import copy

        from bake.ways import way_records
        doc = {"sides": {"rows": {self.ROW["key"]: copy.deepcopy(self.ROW)}}}
        cut = {"width": 4.0, "height": 4.15, "shape": "open", "depth": 0.6}
        way_records.set_walls(doc, {self.ROW["key"]: {"faces": {"a": {"wall": "kit", "depth": 0.6}}, "hinge": "a", "opening": cut}})
        row = doc["sides"]["rows"][self.ROW["key"]]
        self.assertEqual((row["opening"], row["leaf"]["size"], row["faces"]["b"]["window"]["width"]), (cut, [4.0, 4.15], 4.0))
        self.assertEqual(door_fit.misfit(row, {}), "")
        with self.assertRaises(ValueError):
            way_records.set_walls(doc, {self.ROW["key"]: {"faces": {}, "hinge": None, "opening": dict(cut, shape="round")}})


class Ratchet(unittest.TestCase):
    """The shipped rows (data/world): leaves that do not fit their opening stay under tests/door_fit_ratchet.json `most.misfits`."""

    def test_misfit_leaves_stay_under_the_ceiling(self):
        ways, edges = (os.path.join(ROOT, "data", "world", name) for name in ("ways.json.gz", "edges.json.gz"))
        if not (os.path.exists(ways) and os.path.exists(edges)):
            self.skipTest("no world")
        with gzip.open(ways, "rt", encoding="utf-8") as handle:
            rows = (json.load(handle).get("sides") or {}).get("rows") or {}
        with gzip.open(edges, "rt", encoding="utf-8") as handle:
            by_key = {e["key"]: e for e in json.load(handle).get("edges", [])}
        with open(os.path.join(ROOT, "tests", "door_fit_ratchet.json")) as handle:
            most = json.load(handle)["most"]["misfits"]
        found = door_fit.misfits(rows, by_key)
        drawn = [k for k, why in door_fit.report(rows, by_key).items() if why == door_fit.MODEL_DRAWN]
        self.assertLessEqual(len(found), most, "%s; model-drawn (no leaf of WayObject's): %d" % (sorted(found.items())[:10], len(drawn)))



class Opening(unittest.TestCase):
    def made(self, x, y, role=0x80 | 1, edge=0):
        import numpy as np

        from bake.side_pieces import side_pieces_file
        rec = np.zeros(1, side_pieces_file.RECORD)
        rec["x"], rec["y"], rec["role"], rec["edge"] = int(x / 64.0 * 65535), int(y / 64.0 * 65535), role, edge
        head = {"tile": 64.0, "tiles": [[0, 0, 0, 1, 0, 0]], "edges": ["k", "other"]}
        row = {"key": "k", "drawer": "way_object", "leaf": {"kind": "plank"}, "faces": {"a": {"window": {"depth": 0.6}}}}
        corridor = {"cx": 10.0, "cy": 10.0, "ax": 0.0, "ay": 1.0, "hw": 1.2, "hl": 4.0, "h": 0.4}
        return {"k": row}, head, rec, corridor

    def test_a_closing_piece_in_the_opening_is_counted(self):
        rows, head, rec, w = self.made(10.5, 10.2)
        self.assertEqual(door_fit.crossed(rows, {"k": [(0, (0, 0), w, frozenset())]}, head, rec), {"k": 1})

    def test_beside_the_opening_behind_it_or_not_closing_is_not(self):
        for x, y, role in ((11.4, 10.0, 0x81), (10.0, 10.5, 0x81), (10.2, 10.0, 0x01)):
            rows, head, rec, w = self.made(x, y, role)
            self.assertEqual(door_fit.crossed(rows, {"k": [(0, (0, 0), w, frozenset())]}, head, rec), {}, (x, y, role))

    def test_a_piece_of_rooms_stacked_on_another_deck_is_not(self):
        from bake.tools import place_walls_census
        rows, head, rec, w = self.made(10.2, 10.1, edge=1)
        for deck, found in ((2, {}), (0, {"k": 1})):
            ways = place_walls_census.WayIndex(list)
            ways.decks = {"other": deck}
            ways["k"].append((0, (0, 0), w, frozenset()))
            self.assertEqual(door_fit.crossed(rows, ways, head, rec), found, deck)

    def test_a_piece_t3_lets_stand_is_not(self):
        rows, head, rec, w = self.made(10.2, 10.1, edge=1)
        self.assertEqual(door_fit.crossed(rows, {"k": [(0, (0, 0), w, frozenset({"other"}))]}, head, rec), {})

    def laid(self, leaf, scale=1.0, h=0.08):
        import numpy as np

        from bake.side_pieces import side_pieces as sp
        g = sp.Geo("18548:south|", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -3.0, 3.0, {"amp": 0.0, "wave": 10.0, "swell": 40.0, "phase": 0.0}, 0.0, 16.0, True)
        rec = {"entrance": {"at": [8.0 + sp.PLAN_SHIFT, sp.PLAN_SHIFT], "width": 2.6, "type": "door", "state": "closed"}}
        way = sp.corridor_of(g, rec, scale=scale, leaf=leaf)
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
        tuft = sp.Piece(g, "tuft", "small", 8.2, 0.1, 0.06, 0.06, h * scale, 0.0, 0x808080, 0.2, 0.5, "tussock")
        tuft.z = 10.0
        return sp.clear_ways([tuft], [way], ground)[1]

    def test_a_low_piece_in_a_leaf_ways_opening_is_cleared_in_a_way_with_no_leaf_it_stands(self):
        self.assertEqual(self.laid(leaf=True), 1)
        self.assertEqual(self.laid(leaf=True, scale=0.219), 1, "18534's way at its room's scale")
        self.assertEqual(self.laid(leaf=False), 0)

    def test_every_way_the_side_pass_makes_for_a_leaf_row_clears_at_leaf_height(self):
        from bake.side_pieces import side_pieces as sp
        from bake.side_pieces import way_clear
        row = {"drawer": "way_object", "leaf": {"kind": "plank"}}
        e = {"key": "18525:north|18534:south", "a": "18525", "b": "18534", "dir_a": "north", "dir_b": "south", "exit_a": True}
        self.assertTrue(sp.leaf_way({"way_sides": {e["key"]: row}}, e))
        self.assertFalse(sp.leaf_way({"way_sides": {e["key"]: dict(row, leaf={"kind": "none"})}}, e))
        g = sp.Geo(e["key"], (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -3.0, 3.0, {"amp": 0.0, "wave": 10.0, "swell": 40.0, "phase": 0.0}, 0.0, 16.0, True)
        self.assertEqual(sp.exit_way(g, 8.0, 2.6, e, 1.0, True)["h"], way_clear.LEAF_CLEAR_H)
        self.assertEqual(sp.exit_way(g, 8.0, 2.6, e, 1.0, False)["h"], way_clear.CLEAR_H)

    @needs_bake
    def test_the_shipped_openings_stay_under_the_ceiling(self):
        from bake.side_pieces import side_pieces_file
        from bake.tools import place_walls_census
        world = os.path.join(ROOT, "data", "world")
        paths = [os.path.join(world, n) for n in ("ways.json.gz", "side_pieces.bin", "side_ways.json.gz")]
        if not all(os.path.exists(p) for p in paths):
            self.skipTest("no world")
        with gzip.open(paths[0], "rt", encoding="utf-8") as handle:
            rows = (json.load(handle).get("sides") or {}).get("rows") or {}
        head, rec = side_pieces_file.read(paths[1])
        with gzip.open(paths[2], "rt", encoding="utf-8") as handle:
            ways = place_walls_census.stage_ways(json.load(handle), head)
        with open(os.path.join(ROOT, "tests", "door_opening_ratchet.json")) as handle:
            most = json.load(handle)["most"]["crossed"]
        found = door_fit.crossed(rows, ways, head, rec)
        self.assertLessEqual(len(found), most, sorted(found.items())[:10])

class Table(unittest.TestCase):
    """FIX.922 review F2: data/doorway_openings.json is what the doorway models measure (tools/doorway_openings.py --check, run here): a
    re-exported or refitted gate model (fit_box.py, widen_opening.py) with the table left stale would size every leaf in it wrong."""

    def test_the_table_is_what_the_models_measure(self):
        if not glob.glob(os.path.join(ROOT, "assets", "wallkits", "*", "gate*.glb")):
            self.skipTest("no assets/ here (the store's models are not installed): the table cannot be measured")
        with open(os.path.join(ROOT, doorway_openings.OUT)) as handle:
            kept = json.load(handle)["openings"]
        made = doorway_openings.table(ROOT)
        wrong = {k: (kept.get(k), made.get(k)) for k in sorted(set(kept) | set(made)) if kept.get(k) != made.get(k)}
        self.assertEqual(wrong, {}, "the table differs from the models (table, model): run tools/doorway_openings.py")
        with open(os.path.join(ROOT, doorway_openings.OUT)) as handle:
            kept = json.load(handle)["leaves"]
        made = doorway_openings.leaves(ROOT)
        wrong = {k: (kept.get(k), made.get(k)) for k in sorted(set(kept) | set(made)) if kept.get(k) != made.get(k)}
        self.assertEqual(wrong, {}, "the leaf models differ from the table's leaves (table, model): run tools/doorway_openings.py")

    UNSEATED = {}
    BROKEN_OPEN = ("house_parts/dwarven/gate-breach",)

    def test_a_leaf_at_the_opening_face_stands_between_its_jambs(self):
        if not glob.glob(os.path.join(ROOT, "assets", "wallkits", "*", "gate*.glb")):
            self.skipTest("no assets/ here (the store's models are not installed): the table cannot be measured")
        step = doorway_openings.STEP
        outside = []
        for path in doorway_openings.pieces(ROOT):
            got = doorway_openings.measure(path)
            name = os.path.relpath(path, os.path.join(ROOT, "assets"))[:-4]
            if not got or got["shape"] == "open" or name in self.UNSEATED or name in self.BROKEN_OPEN:
                continue
            tris = doorway_openings.triangles(path)
            lo, hi = tris.reshape(-1, 3).min(0), tris.reshape(-1, 3).max(0)
            middle_x = (lo[0] + hi[0]) / 2.0
            ys = [lo[1] + got["height"] * share for share in (0.15, 0.25, 0.35, 0.45)]
            for face in (-1.0, 1.0):
                z = face * (got["depth"] / 2.0 - step)
                clear = sorted(doorway_openings.across(tris, middle_x, y, z) for y in ys)[1]
                if clear > got["width"] + doorway_openings.THROAT_SLACK + step:
                    outside.append((name, face, round(clear, 2), got["width"]))
        self.assertEqual(outside, [], "a leaf hung at the opening's face stands in a splay wider than its jambs (model, face, clear, width)")

    def test_troll_gate_depth_origin_and_throat(self):
        path = os.path.join(ROOT, "assets", "wallkits", "troll", "gate.glb")
        if not os.path.exists(path):
            self.skipTest("no assets/ here (the store's models are not installed): the table cannot be measured")
        tris = doorway_openings.triangles(path)
        lo, hi = tris.reshape(-1, 3).min(0), tris.reshape(-1, 3).max(0)
        whole_depth = float(hi[2] - lo[2])
        self.assertAlmostEqual(whole_depth, 1.4, delta=0.1)
        self.assertLess(float(lo[2]), 0.0)
        self.assertGreater(float(hi[2]), 0.0)
        got = doorway_openings.measure(path)
        self.assertIsNotNone(got)
        self.assertLess(got["depth"], whole_depth)

    def test_unseated_only_shrinks(self):
        self.assertEqual(self.UNSEATED, {}, "UNSEATED may only shrink: refit the model instead")


class WaitsOnlyShrink(unittest.TestCase):
    """FIX.922 (the Coordinator, 2026-12-05): tools/door_fit.py WAITS_MODEL, the leaves left out of the misfit count while their model request
    stands, may only shrink. No entry may be added; an entry goes when its model is installed and WayOpening.fitted_leaf() takes it. Each
    entry's request stays a row of docs/model-requests.md that names its count and examples."""

    ALLOWED = {door_fit.PLAIN_LEAF: "module:door-leaf-arched-narrow", "house_parts/mannish/gate-leaf-iron": "module:iron-gate-leaf-arched-wide"}

    def test_no_entry_is_added(self):
        for leaf, request in door_fit.WAITS_MODEL.items():
            self.assertEqual(self.ALLOWED.get(leaf), request, "WAITS_MODEL may only shrink (%s -> %s is new)" % (leaf, request))

    def test_each_request_is_a_row(self):
        with open(os.path.join(ROOT, "docs", "model-requests.md"), encoding="utf-8") as handle:
            text = handle.read()
        for request in set(door_fit.WAITS_MODEL.values()):
            self.assertIn("| `%s` |" % request, text, request)


class WalledOnlyShrink(unittest.TestCase):
    """FIX.934 (the Coordinator, 2026-12-05): tools/model_door_check.gd excuses a model-drawn way only by its walling, FIX.935's (the list
    tools/model_door_waits.json). It may only shrink: no row may be added, and each row says why it fails. Empty since slice 1c (the two
    rows were ways given to a model the run time never stood: fact house.model_stands)."""

    ALLOWED = ()

    def test_no_row_is_added_and_each_says_why(self):
        with open(os.path.join(ROOT, "tools", "model_door_waits.json"), encoding="utf-8") as handle:
            doc = json.load(handle)
        self.assertEqual(set(doc) - {"_comment"}, {"FIX.935"}, "only FIX.935's walling excuses a model door")
        for key, why in doc["FIX.935"].items():
            self.assertIn(key, self.ALLOWED, "the list may only shrink (%s is new)" % key)
            self.assertIn("FIX.935", why, key)
            self.assertTrue(why.startswith("walled"), key)


class LeafInOpening(unittest.TestCase):
    def sample(self, leaf_size=(1.5, 2.7), op_size=(1.5, 2.7), op_depth=0.9, leaf_depth=0.9, win_size=(1.5, 2.7), win_depth=0.6, drawn=""):
        row = {
            "drawer": "way_object",
            "leaf": {"kind": "kit", "size": list(leaf_size), "hinge": "a", "opening": {"width": op_size[0], "height": op_size[1], "depth": leaf_depth}},
            "opening": {"width": op_size[0], "height": op_size[1], "depth": op_depth, "shape": "square"},
            "faces": {"a": {"window": {"width": win_size[0], "height": win_size[1], "depth": win_depth}}},
        }
        edge = {"doorway": {"drawn": drawn, "opening": {"width": op_size[0], "height": op_size[1], "depth": op_depth, "shape": "square"}}}
        return row, edge

    def test_centered_leaf_in_throat_reports_no_offset(self):
        row, edge = self.sample()
        self.assertEqual(door_fit.leaf_offsets({"k": row}, {"k": edge}), {})

    def test_leaf_past_throat_over_limit_is_reported(self):
        row, edge = self.sample(op_depth=0.9, leaf_depth=1.4)
        got = door_fit.leaf_offsets({"k": row}, {"k": edge})
        self.assertIn("k", got)
        self.assertAlmostEqual(got["k"]["depth"], 0.25)

    def test_leaf_size_and_window_offsets_over_limit_are_reported(self):
        row, edge = self.sample(leaf_size=(1.3, 2.5), win_size=(1.8, 2.7))
        got = door_fit.leaf_offsets({"k": row}, {"k": edge})
        self.assertIn("width", got["k"])
        self.assertIn("height", got["k"])
        self.assertIn("window_width", got["k"])

    def test_offset_within_limit_is_not_reported(self):
        row, edge = self.sample(leaf_size=(1.58, 2.7), op_depth=0.9, leaf_depth=1.08)
        self.assertEqual(door_fit.leaf_offsets({"k": row}, {"k": edge}), {})

    def test_a_town_rings_gate_is_held_to_its_cut_not_the_doorway_no_arch_stands(self):
        row, edge = self.sample(op_depth=0.9, leaf_depth=2.4)
        row["opening"]["depth"] = 2.4
        row["by"] = {"ring_gate": "the course's gate"}
        self.assertEqual(door_fit.leaf_offsets({"k": row}, {"k": edge}), {})
        row["leaf"]["opening"]["depth"] = 0.9
        self.assertAlmostEqual(door_fit.leaf_offsets({"k": row}, {"k": edge})["k"]["depth"], 0.75)

    def test_every_shipped_leaf_way_is_in_its_opening(self):
        ways, edges = (os.path.join(ROOT, "data", "world", name) for name in ("ways.json.gz", "edges.json.gz"))
        if not (os.path.exists(ways) and os.path.exists(edges)):
            self.skipTest("no world")
        with gzip.open(ways, "rt", encoding="utf-8") as handle:
            rows = (json.load(handle).get("sides") or {}).get("rows") or {}
        with gzip.open(edges, "rt", encoding="utf-8") as handle:
            by_key = {e["key"]: e for e in json.load(handle).get("edges", [])}
        found = door_fit.leaf_offsets(rows, by_key)
        self.assertEqual(found, {}, sorted(found.items())[:10])


class RingGateLeaf(unittest.TestCase):
    LEAF = "house_parts/bree_line/iron-leaf"

    def hung(self):
        return {"path": "res://assets/%s.glb" % self.LEAF, "shade": 2, "size": [4.4, 4.48, 0.156], "offset": [1.0, 0.0, 0.0],
                "leaves": [{"hinge": [-2.15, 0.0, 0.0], "axis": [0.0, 1.0, 0.0], "stretch": [1.0, 1.0, 1.0]},
                           {"hinge": [2.15, 0.0, 0.0], "axis": [0.0, -1.0, 0.0], "stretch": [-1.0, 1.0, 1.0]}],
                "stands": {"a": {"foot": 0.0, "out": -0.8, "turned": True}, "b": {"foot": 0.0, "out": 0.8, "turned": False}}}

    def row(self, shape, depth=1.6):
        opening = {"width": 4.4, "height": 4.48, "shape": shape, "depth": depth}
        return {"drawer": "way_object", "key": "k", "opening": opening,
                "leaf": {"kind": "iron_gate", "size": [4.4, 4.48], "hinge": "a", "opening": dict(opening), "hung": self.hung()},
                "faces": {"a": {"room": "1", "window": {"width": 4.4, "height": 4.48, "depth": depth}},
                          "b": {"room": "2", "window": {"width": 4.4, "height": 4.48, "depth": depth}}}}

    def edge(self):
        return {"doorway": {"piece": "gate", "file": "wallkits/mannish/gate", "drawn": "wallkits/mannish/gate",
                            "opening": {"width": 2.75, "height": 3.4, "shape": "arch", "depth": 1.3}}}

    def test_the_hung_model_is_the_leaf_drawn(self):
        self.assertEqual(door_fit.drawn(self.row("arch"))[1:], (self.LEAF, True))

    def test_a_hung_leaf_keeps_its_modelled_size_its_crest_over_the_cuts_head(self):
        model = door_fit.leaf_models()[self.LEAF]
        row = self.row("arch")
        row["leaf"]["size"] = row["opening"]["size"] = [2.0 * model["width"], 0.75 * model["height"]]
        self.assertEqual(door_fit.distortion(row), "")
        row["leaf"]["size"] = [2.0 * model["width"], 1.3 * model["height"]]
        self.assertIn("reaches", door_fit.distortion(row))
        row["leaf"]["size"] = [3.0 * model["width"], model["height"]]
        self.assertIn("spans", door_fit.distortion(row))
        row["leaf"]["size"] = [2.0 * model["width"], model["height"]]
        row["leaf"]["hung"]["leaves"][1]["stretch"] = [-1.0, 0.8, 1.0]
        self.assertIn("aspect", door_fit.distortion(row))

    def test_an_arched_leaf_model_hangs_in_an_arched_cut_only(self):
        self.assertEqual(door_fit.misfit(self.row("arch"), self.edge()), "")
        self.assertIn("arched leaf", door_fit.misfit(self.row("open"), self.edge()))

    def test_the_leaf_stands_in_the_cut_not_in_the_edges_doorway_piece(self):
        self.assertEqual(door_fit.leaf_offsets({"k": self.row("arch")}, {"k": self.edge()}), {})

    def test_the_ring_cuts_the_form_of_the_leaf_model_it_hangs(self):
        from types import SimpleNamespace

        from bake.edges import doorway_openings
        from bake.side_pieces import city_ring
        for name, measured in doorway_openings.leaves().items():
            want = "arch" if measured["shape"] == "arch" else "open"
            self.assertEqual(city_ring.hung_shape(SimpleNamespace(leaf=name)), want, name)
        self.assertEqual(city_ring.hung_shape(SimpleNamespace(leaf="house_parts/none/unmeasured")), "open")

    def test_every_assemblys_hung_leaf_is_measured(self):
        from bake.edges import doorway_openings
        from tools import doorway_openings as measure
        for name in sorted(measure.assembly_leaves()):
            self.assertIn(name, doorway_openings.leaves(), "%s hangs in a ring gate and has no measured form" % name)

    def test_set_walls_keeps_an_arched_cut_for_a_hung_leaf_and_opens_it_for_any_other(self):
        from bake.ways import way_records
        key = "1:east|2:west"

        def stamp(hung):
            row = self.row("open")
            row["key"] = key
            row["leaf"].pop("hung")
            answer = {"faces": {f: {"wall": "course:town_wall", "depth": 1.6, "cover": None} for f in "ab"}, "hinge": "a",
                      "opening": {"width": 4.4, "height": 4.48, "shape": "arch", "depth": 1.6}}
            if hung:
                answer["hung"] = self.hung()
            way_records.set_walls({"sides": {"rows": {key: row}}}, {key: answer})
            return row

        self.assertEqual(stamp(True)["opening"]["shape"], "arch")
        self.assertEqual(stamp(False)["opening"]["shape"], "open")


class LeafOutline(unittest.TestCase):
    def board(self, x0, x1, y0, y1):
        import numpy as np
        a, b, c, d = (x0, y0, 0.0), (x1, y0, 0.0), (x1, y1, 0.0), (x0, y1, 0.0)
        return np.array([[a, b, c], [a, c, d]])

    def test_a_flat_top_with_one_uneven_row_is_square(self):
        import numpy as np

        from tools import doorway_openings
        tris = np.concatenate([self.board(0.0, 2.6, 0.0, 4.8), self.board(0.0, 0.7, 4.8, 4.9)])
        self.assertEqual(doorway_openings.leaf_outline(tris)["shape"], "square")

    def test_a_closing_crown_is_arched(self):
        import numpy as np

        from tools import doorway_openings
        body = [self.board(0.0, 2.0, 0.0, 3.0)]
        crown = [self.board(0.095 * (i + 1), 2.0 - 0.095 * (i + 1), 3.0 + 0.1 * i, 3.1 + 0.1 * i) for i in range(10)]
        self.assertEqual(doorway_openings.leaf_outline(np.concatenate(body + crown))["shape"], "arch")

    def test_a_plain_board_is_square(self):
        from tools import doorway_openings
        self.assertEqual(doorway_openings.leaf_outline(self.board(0.0, 1.4, 0.0, 2.7))["shape"], "square")


if __name__ == "__main__":
    unittest.main()
