"""way.side (FIX.794, FIX.793 S3): every way through a side is decided once, by WaySides' rows() in the edge step (edges.json.gz "sides"), and the
way records carry those rows unchanged into ways.json.gz "sides" for the game. The two files of one bake are held to it by the verify's check
`way_sides` (step 8y, bake/verification/way_rules.py drifted()); here its rule and the few stages that may write a row, on made-up rows.

    python3 -m unittest tests.test_way_sides_carried
"""
import json
import os
import sys
import unittest
from typing import ClassVar
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.verification import way_rules  # noqa: E402
from bake.verification.way_rules import gem_drawn, unstaged, yard_gated  # noqa: E402,F401
from bake.ways import wall_pieces, way_records  # noqa: E402


class Carried(unittest.TestCase):
    ROW: ClassVar = {"key": "1:south|2:north", "drawer": "way_object", "kind": "door", "by": {"drawer": "WayObject"},
           "leaf": {"kind": "door", "material": "wood", "size": [1.2, 2.2]}, "opening": {"width": 1.2, "height": 2.2},
           "faces": {"a": {"room": "1", "dir": "south", "frame": "space:g", "window": {"at": [0.0, -8.0], "width": 1.2, "height": 2.2, "depth": 0.6}},
                     "b": {"room": "2", "dir": "north", "frame": "world", "window": {"at": [0.0, 8.0], "width": 1.2, "height": 2.2, "depth": 0.6}}}}

    def drifted(self, change, shells=()):
        carried = json.loads(json.dumps(self.ROW))
        change(carried)
        return way_rules.drifted({"schema": 1, "rows": {"k": self.ROW}}, {"schema": 1, "rows": {"k": carried}}, shells)

    def test_the_game_reads_the_rows_the_edge_step_decided(self):
        self.assertEqual(self.drifted(lambda row: None), [])
        self.assertEqual(self.drifted(lambda row: row.update(kind="open")), ["k"])
        self.assertEqual(self.drifted(lambda row: row["leaf"].update(material="iron")), ["k"])
        self.assertEqual(self.drifted(lambda row: row["faces"]["a"].update(room="3")), ["k"])
        self.assertEqual(self.drifted(lambda row: row.update(drawer="model:space:h")), ["k"], "a drawer no stage may write")

    def test_the_side_stages_fields_are_no_drift(self):
        def staged(row):
            row["faces"]["a"].update(wall="kit", cover="x")
            row["leaf"].update(hinge="b", hung={"path": "res://assets/a.glb"})
            row["faces"]["b"]["window"].update(depth=1.0, near=0.2)
        self.assertEqual(self.drifted(staged), [])
        self.assertEqual(self.drifted(lambda row: row.update(drawer="model:space:h", by={"drawer": way_records.MODEL_LEAF_BY})), [])

    def test_what_the_cave_shell_hangs_a_leaf_by_is_no_drift_only_as_the_shell_writes_it(self):
        """FEAT.932 (bake0102, step 8y): a moving slab's `seat`, an arched leaf's `fixed` and `cut` (way_records.set_shell_slabs())."""
        shells = {"space:g"}

        def slab(**change):
            row = json.loads(json.dumps(self.ROW))
            row["leaf"]["kind"] = "slab"
            held = {"face": "a", "rim": [[0.0, 2.2], [0.6, 0.0]], "width": 1.2, "height": 2.2}
            carried = json.loads(json.dumps(row))
            carried["leaf"]["hinge"] = "a"
            way_records.set_shell_slabs({"sides": {"schema": 1, "rows": {"k": carried}}}, {"k": held})
            carried["leaf"].update(change)
            return [way_rules.drifted({"schema": 1, "rows": {"k": row}}, {"schema": 1, "rows": {"k": carried}}, where) for where in (shells, ())]

        self.assertEqual(slab(), [[], ["k"]], "the seat of a room of the shell, and of no other")
        for wrong in ({"seat": {"face": "b", "rim": [[0.0, 2.2]]}}, {"seat": {"face": "a"}}, {"fixed": True}, {"material": "iron"}):
            with self.subTest(wrong=wrong):
                self.assertEqual(slab(**wrong)[0], ["k"])

        def arched(row):
            row["leaf"].update(hinge="a", fixed=True, cut={"thick": 0.25})
            row["faces"]["a"]["window"]["near"] = 0.1

        self.assertEqual((self.drifted(arched, shells), self.drifted(arched)), ([], ["k"]))
        self.assertEqual(self.drifted(lambda row: row["leaf"].update(hinge="a", cut={"thick": 0.25}), shells), ["k"], "a cut of no hung leaf")
        self.assertEqual(self.drifted(lambda row: (arched(row), row["faces"]["a"]["window"].pop("near")), shells), ["k"])

    def test_a_standing_houses_own_door_is_no_drift_and_any_other_opening_is(self):
        doors = {"res://a/house.json": {"width": 1.5, "height": 2.7}}
        decided = dict(self.ROW, by={"drawer": "WayObject", "window": "the doorway piece's opening"})

        def drifted(file, yard=False):
            row = json.loads(json.dumps(decided))
            row.update(drawer="model:world", by={"drawer": way_records.MODEL_LEAF_BY}, opening={"width": 1.5, "height": 2.7})
            row["leaf"].update(size=[1.5, 2.7], opening={"width": 1.5, "height": 2.7})
            row["faces"]["a"].update(wall="model:world", model={"file": file, "face": "front"})
            for face in row["faces"].values():
                face["window"].update(width=1.5, height=2.7)
            if yard:
                row["by"]["leaf"] = way_records.YARD_GATE_BY
                row["leaf"]["per_face"] = {"a": {}, "b": {"kind": "field_gate"}}
                row["faces"]["b"]["window"]["height"] = 0.9
            with mock.patch.object(way_rules.model_doors, "standing_opening", side_effect=lambda model: doors.get(model["file"], {})):
                return way_rules.drifted({"schema": 1, "rows": {"k": decided}}, {"schema": 1, "rows": {"k": row}})
        self.assertEqual((drifted("res://a/house.json"), drifted("res://a/house.json", yard=True)), ([], []))
        self.assertEqual(drifted("res://a/hut.glb"), ["k"])

    def test_a_ring_gate_may_write_only_its_own_cut_and_frame(self):
        def drifted(change=None, by=wall_pieces.COURSE_GATE_BY):
            decided = dict(self.ROW, by={"window": "the doorway piece's opening"}, frame={"kind": "gate_towers", "file": "", "piece": "low"})
            row = json.loads(json.dumps(decided))
            row.update(by={"ring_gate": by}, opening={"width": 4.0, "height": 6.0}, frame={"kind": "none", "file": "", "piece": ""})
            row["leaf"].update(size=[4.0, 6.0], hung={"path": "res://assets/a.glb"})
            row["faces"]["a"]["window"].update(width=4.0, height=6.0)
            row["faces"]["b"]["frame"] = "space:g"
            if change:
                change(row)
            return way_rules.drifted({"schema": 1, "rows": {"k": decided}}, {"schema": 1, "rows": {"k": row}})
        self.assertEqual(drifted(), [])
        self.assertEqual(drifted(by="another"), ["k"])
        for wrong in (lambda row: row["leaf"].update(size=[4.0, 5.0]), lambda row: row["faces"]["a"]["window"].update(width=3.0),
                      lambda row: row["faces"]["a"]["window"].update(at=[1.0, -8.0]), lambda row: row["leaf"].pop("hung"),
                      lambda row: row["frame"].update(kind="kit_gate"), lambda row: row["faces"]["b"].update(frame="space:h"),
                      lambda row: row["leaf"].update(kind="field_gate"), lambda row: row.pop("opening")):
            self.assertEqual(drifted(wrong), ["k"])

    def test_the_side_stages_answer_marks_only_a_ring_gates_row(self):
        rows = {key: {"key": key, "faces": {"a": {"room": key, "window": {}}}, "leaf": {"kind": "none"}} for key in ("1", "2")}
        doc = {"sides": {"schema": 1, "rows": rows}}
        wall = {"faces": {"a": {"wall": "kit", "depth": 0.6}}}
        self.assertEqual(wall_pieces.lay(doc, mock.Mock(all=lambda kind: {"1": dict(wall, ring_gate=True), "2": wall})), 2)
        self.assertEqual([row.get("by") for row in rows.values()], [{"ring_gate": wall_pieces.COURSE_GATE_BY}, None])

    def test_only_the_shell_moves_a_window_along_its_side(self):
        def moved(row):
            row["faces"]["a"]["window"]["at"] = [1.5, -8.0]
        self.assertEqual(self.drifted(moved), ["k"])
        self.assertEqual(self.drifted(moved, {"space:g"}), [])

    def test_the_two_files_hold_the_same_edges(self):
        one, none = {"schema": 1, "rows": {"k": self.ROW}}, {"schema": 1, "rows": {}}
        self.assertEqual((way_rules.drifted(one, none), way_rules.drifted(none, one)), (["k"], ["k"]))
        self.assertEqual(way_rules.drifted(one, {"schema": 2, "rows": {"k": self.ROW}}), ["schema"])

    def test_take_in_writes_only_a_ring_gates_drawer(self):
        # the Coordinator, 2026-12-03: socket_bed.gates_of() owns "a ring gate stands on this way"; take_in() writes only that answer
        row = {"drawer": "way_object", "by": {"drawer": "WayObject"}, "kind": "open", "faces": {
            "a": {"room": "1", "frame": "world"}, "b": {"room": "2", "frame": "space:g"}}}
        other = {"drawer": "model:space:h", "faces": {"a": {"room": "1", "frame": "world"}, "b": {"room": "3", "frame": "space:g"}}}
        doc = {"sides": {"schema": 1, "rows": {"1:south|2:north": json.loads(json.dumps(row)), "1:east|3:west": json.loads(json.dumps(other))}}}
        ring = [{"space": "space:g", "enclosure": {"kind": "palisade", "gates": [{"side": "north", "offset": 0.0, "room": "1"}]}},
                {"space": "space:g", "enclosure": {"kind": "hedge", "gates": [{"room": "1"}]}}]
        self.assertEqual(way_records.ring_gates(doc, ring), 1)
        got = doc["sides"]["rows"]["1:south|2:north"]
        self.assertEqual(got["drawer"], way_records.GEM_DRAWER + "space:g")
        self.assertTrue(gem_drawn(row, got), "only drawer and by.drawer changed")
        self.assertEqual(doc["sides"]["rows"]["1:east|3:west"], other, "a model's way stays its model's")

    def test_a_gem_models_own_leaf_takes_over_only_the_way_it_stands_on(self):
        faces = {"a": {"room": "1", "dir": "east", "frame": "world"}, "b": {"room": "2", "dir": "west", "frame": "space:g"}}
        row = {"drawer": "way_object", "by": {"drawer": "WayObject"}, "kind": "door", "faces": faces}
        other = {"drawer": "way_object", "kind": "door", "faces": {
            "a": {"room": "1", "dir": "north", "frame": "world"}, "b": {"room": "3", "dir": "south", "frame": "space:g"}}}
        doc = {"sides": {"schema": 1, "rows": {"1:east|2:west": json.loads(json.dumps(row)), "1:north|3:south": json.loads(json.dumps(other))}}}
        gem = {"space": "space:g", "laid": True, "drawn": True, "leaves": [{"room": "1", "direction": "east"}]}
        self.assertEqual(way_records.ring_gates(doc, [dict(gem, drawn=False)]), 0, "an undrawn gem draws no door")
        self.assertEqual(way_records.ring_gates(doc, [gem]), 1)
        self.assertTrue(gem_drawn(row, doc["sides"]["rows"]["1:east|2:west"]))
        self.assertEqual(doc["sides"]["rows"]["1:north|3:south"], other, "the room's other way keeps its door")

    def test_set_walls_writes_only_the_face_walls_and_the_seat(self):
        # FIX.907 (Fable, 2026-12-04): the side stage owns face.wall; set_walls() is its one writer into the rows
        row = {"key": "1:south|2:north", "drawer": "way_object", "kind": "door", "leaf": {"kind": "door", "hinge": "a", "size": [1.2, 2.2]},
               "faces": {"a": {"room": "1", "wall": "kit", "window": {"at": [0.0, -8.0], "width": 1.2, "height": 2.2, "depth": 0.6}},
                         "b": {"room": "2", "wall": "kit", "window": {"at": [0.0, 8.0], "width": 1.2, "height": 2.2, "depth": 0.6}}}}
        doc = {"sides": {"schema": 1, "rows": {row["key"]: json.loads(json.dumps(row))}}}
        ans = {row["key"]: {"faces": {"a": {"wall": "none", "depth": 0.0}, "b": {"wall": "course:hedgerow", "depth": 0.6}}, "hinge": "b"}}
        self.assertEqual(way_records.set_walls(doc, ans), 1)
        got = doc["sides"]["rows"][row["key"]]
        self.assertEqual((got["faces"]["a"]["wall"], got["faces"]["b"]["wall"], got["leaf"]["hinge"]), ("none", "course:hedgerow", "b"))
        self.assertEqual(got["faces"]["a"]["window"]["depth"], 0.0)
        self.assertEqual(unstaged(got), unstaged(row), "nothing else of the row changes")
        self.assertEqual(way_records.set_walls(doc, ans), 0, "a second stamp changes nothing")
        for bad in ({"faces": {"a": {"wall": "stone", "depth": 0.6}}}, {"faces": {"a": {"wall": "kit", "depth": -1.0}}}, {"hinge": "c"},
                    {"faces": {"a": {"wall": "model:", "depth": 0.6}}}):
            with self.assertRaises(ValueError):
                way_records.set_walls(doc, {row["key"]: bad})

    def test_a_seat_on_a_model_row_is_the_side_stages_own_field(self):
        faces = {"a": {"room": "1", "dir": "east", "frame": "world", "wall": "course:fence"},
                 "b": {"room": "2", "dir": "west", "frame": "space:x", "wall": "model:space:x"}}
        row = {"drawer": "model:space:x", "kind": "door", "faces": faces}
        got = json.loads(json.dumps(row))
        got["faces"]["a"]["seat"] = "line"
        self.assertEqual(way_rules.drifted({"schema": 1, "rows": {"k": row}}, {"schema": 1, "rows": {"k": got}}), [])

    def seated(self, secret=False, gate=False, own=False, course="course:fence", **ans):
        row = {"key": "k", "drawer": "model:space:x", "kind": "door", "states": ["closed", "open"], "leaf": {"kind": "door", "size": [1.2, 2.2]},
               "faces": {"a": {"room": "1", "dir": "east", "frame": "world", "window": {}},
                         "b": {"room": "2", "dir": "west", "frame": "space:x", "window": {}}}}
        if secret:
            row["faces"]["b"]["secret"] = True
        doc = {"sides": {"schema": 1, "rows": {"k": json.loads(json.dumps(row))}}}
        answers = {"k": dict({"faces": {"a": {"wall": course, "depth": 0.6}, "b": {"wall": "model:space:x", "depth": 0.6}},
                              "own_door": {"a": own, "b": False}, "asks_gate": gate}, **ans)}
        way_records.set_walls(doc, answers)
        got = doc["sides"]["rows"]["k"]
        self.assertEqual(way_records.set_walls(doc, answers), 0, "a second stamp changes nothing")
        self.assertNotIn("seat", got["faces"]["b"], "the face inside the building takes no seat")
        return row, got

    def test_every_outer_face_of_a_models_door_says_what_stands_on_it(self):
        for kwargs, seat in (({"own": True}, "open"), ({"own": False}, "front"), ({"own": False, "gate": True}, "line"),
                             ({"own": True, "gate": True}, "line"), ({"own": False, "gate": True, "course": "land"}, "front")):
            row, got = self.seated(**kwargs)
            self.assertEqual(got["faces"]["a"]["seat"], seat, kwargs)
            self.assertEqual(way_rules.drifted({"schema": 1, "rows": {"k": row}}, {"schema": 1, "rows": {"k": got}}), [], kwargs)

    def test_the_gate_in_a_line_is_a_field_gate_never_the_house_door(self):
        arch = {"width": 2.75, "height": 3.4, "shape": "arch", "depth": 1.3}
        row = {"key": "k", "drawer": "model:space:x", "kind": "door", "states": ["closed", "open"], "by": {},
               "leaf": {"kind": "kit", "material": "timber", "size": [2.75, 3.4], "opening": arch,
                        "per_face": {"a": {"model": {"file": "res://assets/a/house_door.glb"}}, "b": {}}},
               "faces": {"a": {"room": "1", "dir": "east", "frame": "world", "window": {"width": 2.75, "height": 3.4}},
                         "b": {"room": "2", "dir": "west", "frame": "space:x", "window": {"width": 2.75, "height": 3.4}}}}
        doc = {"sides": {"schema": 1, "rows": {"k": json.loads(json.dumps(row))}}}
        answers = {"k": {"faces": {"a": {"wall": "land", "depth": 0.0}, "b": {"wall": "course:fence", "depth": 0.6}},
                         "own_door": {"a": False, "b": False}, "asks_gate": True}}
        way_records.set_walls(doc, answers)
        got = doc["sides"]["rows"]["k"]
        self.assertEqual(way_records.set_walls(doc, answers), 0, "a second stamp changes nothing")
        self.assertEqual(got["faces"]["a"]["seat"], "line")
        self.assertEqual(got["leaf"]["per_face"]["a"], {"kind": "field_gate", "material": "timber", "size": [2.75, 1.4],
                                                        "opening": {"width": 2.75, "height": 1.4, "shape": "open", "depth": 1.3}})
        self.assertEqual(got["faces"]["a"]["window"]["height"], 1.4)
        self.assertEqual(way_rules.drifted({"schema": 1, "rows": {"k": row}}, {"schema": 1, "rows": {"k": got}}), [])

    def two_on_a_line(self, secret=False, drawn=None):
        def row(key, drawer, face_a, face_b):
            return {"key": key, "drawer": drawer, "kind": "door", "states": ["closed", "open"], "by": {},
                    "leaf": {"kind": "timber_gate", "material": "timber", "size": [2.7, 3.4]}, "faces": {"a": face_a, "b": face_b}}

        yard = row("y", "model:space:x", {"room": "1", "dir": "east", "frame": "world", "window": {}},
                   {"room": "2", "dir": "west", "frame": "space:x", "window": {}})
        farm = row("f", "way_object", {"room": "3", "dir": "east", "frame": "space:y", "window": {}},
                   {"room": "4", "dir": "west", "frame": "world", "window": {}})
        if secret:
            farm["faces"]["b"]["secret"] = True
        if drawn is not None:
            farm["drawer"] = "model:space:y"
            farm["faces"]["a"]["frame"], farm["faces"]["b"]["frame"] = "space:y", "world"
        rows = {"y": yard, "f": farm}
        doc = {"sides": {"schema": 1, "rows": json.loads(json.dumps(rows))}}
        answers = {"y": {"faces": {"a": {"wall": "course:fence", "depth": 0.6}, "b": {"wall": "model:space:x", "depth": 0.6}},
                         "own_door": {"a": False, "b": False}, "asks_gate": True, "back": {"a": ["f", "b"]}},
                   "f": {"faces": {"a": {"wall": "kit", "depth": 0.6}, "b": {"wall": "course:drystone_wall", "depth": 0.6}},
                         "back": {"b": ["y", "a"]}}}
        if drawn is not None:
            answers["f"]["own_door"] = {"b": drawn}
        way_records.set_walls(doc, answers)
        got = doc["sides"]["rows"]
        self.assertEqual(way_records.set_walls(doc, answers), 0, "a second stamp changes nothing")
        return rows, got

    def test_the_way_behind_a_gate_in_the_line_hangs_nothing_on_it(self):
        rows, got = self.two_on_a_line()
        far = got["f"]["faces"]["b"]
        self.assertEqual((far.get("seat"), far.get("leafless")), ("behind", True))
        self.assertNotIn("leafless", got["f"]["faces"]["a"])
        self.assertNotIn("leafless", got["y"]["faces"]["a"])
        self.assertEqual(got["y"]["faces"]["a"].get("follows"), {"room": "4", "dir": "west"}, "the gate opens with the way behind it too")
        self.assertEqual(way_rules.drifted({"schema": 1, "rows": rows}, {"schema": 1, "rows": got}), [])

    def test_a_hidden_way_behind_a_gate_is_left_alone(self):
        got = self.two_on_a_line(secret=True)[1]
        far = got["f"]["faces"]["b"]
        self.assertNotIn("follows", got["y"]["faces"]["a"], "a gate that moved with a hidden way would give it away")
        self.assertNotIn("seat", far)
        self.assertNotIn("leafless", far)

    def test_two_ways_stand_back_to_back_where_their_world_faces_share_a_stretch(self):
        from bake.side_pieces import side_pieces as sp
        rooms = {"1": {"x": 4, "y": 7, "z": 0}, "2": {"x": 5, "y": 7, "z": 0}, "3": {"x": 5, "y": 7, "z": 1}}

        def row(room, side):
            return {"faces": {"a": {"room": room, "dir": side, "frame": "world"}, "b": {"room": "9", "dir": "west", "frame": "space:x"}}}

        self.assertEqual(sp.line_backs(rooms, {"y": row("1", "east"), "f": row("2", "west")}), {"y": {"a": ["f", "a"]}, "f": {"a": ["y", "a"]}})
        self.assertEqual(sp.line_backs(rooms, {"y": row("1", "east"), "f": row("3", "west")}), {}, "another storey")

    def test_a_way_with_no_model_at_it_hangs_its_leaf_in_the_way(self):
        for course, kind in (("course:fence", "field_gate"), ("land", "door"), ("kit", "door")):
            row, got = self.seated(own=None, course=course)
            self.assertEqual(got["faces"]["a"]["seat"], "line", course)
            self.assertEqual(got["leaf"].get("per_face", {}).get("a", got["leaf"])["kind"], kind, course)
            self.assertEqual(way_rules.drifted({"schema": 1, "rows": {"k": row}}, {"schema": 1, "rows": {"k": got}}), [], course)

    def test_a_door_a_building_draws_does_not_stand_against_a_gate_in_the_line(self):
        for seat in (False, True):
            got = self.two_on_a_line(drawn=seat)[1]
            far = got["f"]["faces"]["b"]
            self.assertEqual(far.get("seat"), "open" if seat else "front")
            self.assertNotIn("leafless", far)
            self.assertNotIn("follows", got["y"]["faces"]["a"])

    def test_a_hidden_way_takes_no_seat(self):
        self.assertNotIn("seat", self.seated(secret=True)[1]["faces"]["a"])

    def test_a_building_has_its_own_door_by_its_front_leaf_or_its_hole(self):
        from bake.room_rules import model_doors
        from bake.shared import outer_crowns
        cabin, stables = "res://assets/props/meshy-houses/Small_Cabin.glb", "res://assets/props/meshy-mapedits-b/Stables_Wooden_Hamlet.glb"
        edges = [{"key": "k", "portal": {}, "door": {"read": "gate"}}, {"key": "h", "portal": {"hole": {"size": 1}}}]
        gem = way_records.gem_doors({"space": "space:x", "laid": True, "drawn": True, "leaves": [{"room": "7", "direction": "west"}]})
        faces = model_doors.Faces({"models": {"1": cabin, "2": stables}, "edges": edges}, gem)
        out = {"room": "8", "dir": "west"}
        self.assertEqual([faces.has_own_door("k", room, "space:x", out) for room in ("1", "2", "3")], [True, True, None],
                         "a leaf of its own, a painted door, no model at this way")
        open_faced = model_doors.Faces({"models": {"4": "res://assets/props/meshy-ks2/Tower_Small_Elven.glb"}, "edges": []})
        self.assertIs(open_faced.has_own_door("k", "4", "space:x", out), False, "an open doorway")
        self.assertTrue(faces.has_own_door("k", "2", "space:x", {"room": "7", "dir": "west"}), "the gem in its socket hangs a leaf there")
        self.assertIs(faces.has_own_door("k", "3", "space:x", {"room": "7", "dir": "east"}), None)
        self.assertTrue(faces.has_own_door("h", "3", "space:x", out), "a hole with no model draws its own door")
        self.assertTrue(faces.has_own_door("k", "2", sorted(outer_crowns.crowned())[0], out), "a crown draws its own door")
        self.assertEqual((faces.asks_gate("k"), faces.asks_gate("h")), (True, False))

    def test_a_kit_house_that_hangs_a_leaf_has_its_own_door(self):
        from bake.room_rules import model_doors
        faces = model_doors.Faces({"models": {}, "edges": []})
        out = {"room": "118836", "dir": "east"}
        self.assertTrue(faces.has_own_door("k", "119163", "space:the-guardroom-by-the-covered-bridge", out))
        self.assertIs(faces.has_own_door("k", "1", "space:broken-hilltop", out), None, "a kit house with no leaf is no model to hang on")
        planned, hut = {"room": "101788", "dir": "south"}, "space:a-farmer-s-hut"
        self.assertTrue(faces.has_own_door("101788:south|101801:north", "101801", hut, planned))
        self.assertIs(faces.has_own_door("k", "101801", hut, planned), None, "the plan hangs one way's leaf, not this one's")

    def test_the_square_candidate_is_the_row_only_where_the_shell_takes_the_edge(self):
        arch, square = {"width": 2.7, "height": 3.4, "shape": "arch", "depth": 0.6}, {"width": 1.9, "height": 3.4, "shape": "square", "depth": 0.6}
        model, was = {"file": "res://assets/a/square.glb"}, {"file": "res://assets/a/arch.glb"}
        window = {"at": [0.0, 8.0], "width": 2.7, "height": 3.4, "depth": 0.6}
        row = {"key": "1:south|2:north", "drawer": "way_object", "kind": "door", "by": {}, "opening": arch,
               "leaf": {"kind": "kit", "material": "timber", "size": [2.7, 3.4], "opening": arch, "plain": True,
                        "per_face": {"a": {"model": was}, "b": {"model": was}},
                        "square": {"opening": square, "model": model, "by": "made up"}},
               "faces": {f: {"room": r, "wall": "kit", "window": dict(window)} for f, r in (("a", "1"), ("b", "2"))}}

        def stamped(**answer):
            doc = {"sides": {"schema": 1, "rows": {"k": json.loads(json.dumps(row))}}}
            faces = {f: {"wall": "kit", "depth": 0.6} for f in "ab"}
            way_records.set_walls(doc, {"k": dict({"faces": faces}, **answer)})
            return doc["sides"]["rows"]["k"]

        taken = stamped(shell=True)
        self.assertEqual((taken["opening"], taken["leaf"]["opening"], taken["leaf"]["size"]), (square, square, [1.9, 3.4]))
        self.assertEqual(taken["leaf"]["per_face"], {"a": {"model": model}, "b": {"model": model}})
        self.assertEqual({face["window"]["width"] for face in taken["faces"].values()}, {1.9})
        self.assertNotIn("plain", taken["leaf"])
        for kept in (stamped(shell=False), stamped()):
            self.assertEqual((kept["opening"], kept["leaf"]["per_face"]["a"]), (arch, {"model": was}))
        for got in (taken, stamped(shell=False)):
            self.assertNotIn("square", got["leaf"])
            self.assertEqual(way_rules.drifted({"schema": 1, "rows": {"k": row}}, {"schema": 1, "rows": {"k": got}}), [])
        yarded = json.loads(json.dumps(taken))
        yarded["leaf"]["per_face"]["a"] = {"kind": "field_gate"}
        self.assertTrue(way_rules.square_taken(row, yarded)[2], "a face a yard gates keeps its own leaf")
        other = json.loads(json.dumps(taken))
        other["leaf"]["per_face"]["a"] = {"model": was}
        self.assertEqual(way_rules.drifted({"schema": 1, "rows": {"k": row}}, {"schema": 1, "rows": {"k": other}}), ["k"])

    def test_the_shell_takes_an_edge_it_draws_but_for_a_built_rooms_kit_wall(self):
        from bake.side_pieces import side_pieces as sp
        told = {rid: {"frame": "space:g", "watery": False, "sky": "open", "undrawn": False} for rid in ("1", "2")}
        two, one = "1:south|2:north", "1:south"
        take = sp.shell_take(frozenset({"1"}), told)
        self.assertEqual(sp.shell_take(frozenset(), told)(two, True, False), sp.NOT_TAKEN)
        self.assertEqual(take(two, False, False), sp.TAKEN_SHELL, "no kit piece stands")
        self.assertEqual(take(one, True, False), sp.TAKEN_SHELL)
        self.assertEqual(sp.shell_take(frozenset({"1", "2"}), told)(two, True, False), sp.TAKEN_SHELL)
        self.assertEqual(take(two, True, False), sp.TAKEN_ROCK_WALL)
        self.assertEqual(take(two, True, True), sp.TAKEN_SHELL, "an entrance under the open sky")
        for field, value in (("frame", "world"), ("watery", True), ("undrawn", True)):
            wet = sp.shell_take(frozenset({"1"}), dict(told, **{"2": dict(told["2"], **{field: value})}))
            self.assertEqual(wet(two, True, False), sp.TAKEN_SHELL, field)

    def test_the_reader_takes_the_section(self):
        row = {"key": "1:north|3:south", "faces": {"a": {"room": "1", "window": {"at": [0.0, 8.0], "width": 1.2}}}}
        doc = {"sides": {"schema": 1, "rows": {row["key"]: row}}}
        self.assertEqual(way_records.sides(doc), {row["key"]: row})
        self.assertEqual(way_records.window_of(row, "1")["width"], 1.2)
        self.assertIsNone(way_records.window_of(row, "3"))
        self.assertEqual(way_records.sides({}), {})

    def test_a_leaf_wants_a_wall_on_each_face_and_a_frame_and_a_door_wants_a_leaf(self):
        from bake.verification import way_rules
        whole = {"kind": "door", "leaf": {"kind": "plank"}, "frame": {"kind": "timber"}, "faces": {"a": {"wall": "kit"}, "b": {"wall": "kit"}}}
        rows = {"1:east|2:west": whole, "3:east|4:west": dict(whole, faces={"a": {"wall": "kit"}, "b": {"wall": "none"}}),
                "5:east|6:west": dict(whole, frame={"kind": "none"}), "7:east|8:west": dict(whole, leaf={"kind": "none"}),
                "9:east|10:west": {"kind": "opening", "leaf": {"kind": "none"}, "faces": {"a": {"wall": "none"}}}}
        self.assertEqual(list(way_rules.door_parts(rows).values()), [["3:east|4:west plank"], ["5:east|6:west plank"], ["7:east|8:west"]])


if __name__ == "__main__":
    unittest.main()
