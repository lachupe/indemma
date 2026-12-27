import json
import os
import sys
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import doors, way_sides  # noqa: E402
from bake.inputs import hand_layers  # noqa: E402
from bake.room_rules.room_facts import reads  # noqa: E402
from bake.ways import way_records  # noqa: E402
from tests import test_city_ring  # noqa: E402
from tests.test_edges_doors import door, emitted, piece, table, world  # noqa: E402

TOWN = "space:town"
GATE = {"kind": "gate", "look": "tall", "material": "", "said": "stated"}
HIDDEN = ["HIDDEN"]


def town(inside="1", outside="2", assembly="gate-a", line=None, icon="town", flags=HIDDEN, storey=0, side=""):
    out, back = ("east", "west") if int(inside) < int(outside) else ("west", "east")
    step = world({inside: {out: door([outside], "", flags)}, outside: {back: door([inside], "", flags)}}, terrain="CITY",
                 hand={inside: {"boundaries": {out: side}}} if side else None)
    piece(step, inside).update(frame=TOWN, space=TOWN, cell=[10, 10, storey], centre=[10, 10], size=[1, 1])
    piece(step, outside)["portals"] = [{"space": TOWN, "dir": back, "to": inside, "look": "model", "model": "res://assets/a.glb", "icon": icon, "by": "rule",
                                        "into": {"icon": icon, "front": {"room": outside, "dir": back, "to": inside}}}]
    x = line if line is not None else 10.5 if out == "east" else 9.5
    ends = [[x, 9.5], [x, 12.5]] if out == "west" else [[x, 12.5], [x, 9.5]]
    course = {"open": True, "parts": [{"kind": "stone", "points": ends, "reason": "quoted", **({"assembly": assembly} if assembly else {})}]}
    return step, {"spaces": {TOWN: {"ring_course": [course]}}}


class TownGate(unittest.TestCase):
    def decided(self, course=True, named="12", **made):
        step, layout = town(**made)
        real = hand_layers.read
        for target, name, found in ((hand_layers, "read", lambda path: (layout if course else {}) if path == "layout" else real(path)),
                                    (doors, "door_read", lambda _step, rid, _direction: GATE if rid in named else {})):
            held = mock.patch.object(target, name, side_effect=found)
            held.start()
            self.addCleanup(held.stop)
        edge = next(iter(emitted(step).values()))
        row = way_sides.row(step, edge)
        return edge, table(step)[0].doors.section(), row, {face["room"]: face for face in row["faces"].values()}

    def test_the_town_face_hangs_the_gate_and_the_face_of_the_model_none_whichever_room_comes_first(self):
        for inside, outside, out, back in (("1", "2", "east", "west"), ("2", "1", "west", "east")):
            with self.subTest(inside=inside):
                edge, looks, row, faces = self.decided(inside=inside, outside=outside)
                self.assertEqual((looks[f"{inside}:{out}"]["leaf"], looks[f"{outside}:{back}"]["leaf"]), ("timber_gate", "none"))
                self.assertEqual(edge[edge["door"]["face"]], inside)
                self.assertTrue(faces[outside]["leafless"])
                self.assertNotIn("leafless", faces[inside])
                self.assertEqual((row["leaf"]["kind"], row["frame"]["kind"], row["drawer"]), ("timber_gate", "none", "model:" + TOWN))
                self.assertEqual(row["states"], ["open", "closed"])

    def test_the_model_has_its_gate_on_its_own_face_alone_so_the_inner_face_hangs_a_leaf(self):
        for inside, outside, out, back in (("1", "2", "east", "west"), ("2", "1", "west", "east")):
            with self.subTest(inside=inside):
                edge, looks, row, faces = self.decided(course=False, named="", inside=inside, outside=outside)
                self.assertNotEqual(looks[f"{inside}:{out}"]["leaf"], "none")
                self.assertEqual(looks[f"{outside}:{back}"]["leaf"], "none")
                self.assertEqual(edge[edge["door"]["face"]], inside)
                self.assertTrue(faces[outside]["leafless"])
                self.assertNotIn("leafless", faces[inside])
                self.assertNotEqual(row["leaf"]["kind"], "none")

    def test_a_course_that_states_no_gate_on_this_side_changes_nothing(self):
        for said in ({"assembly": ""}, {"line": 14.5}, {"storey": 1}):
            with self.subTest(**said):
                self.assertEqual(json.dumps(self.decided(**said)[2], sort_keys=True), json.dumps(self.decided(course=False, **said)[2], sort_keys=True))

    def test_a_fence_of_the_inner_face_alone_hangs_its_own_gate_behind_a_town_model(self):
        for inside, outside, out, back in (("1", "2", "east", "west"), ("2", "1", "west", "east")):
            with self.subTest(inside=inside):
                edge, looks, row, faces = self.decided(course=False, named="", inside=inside, outside=outside, side="fence")
                self.assertEqual((looks[f"{inside}:{out}"]["leaf"], looks[f"{outside}:{back}"]["leaf"]), ("field_gate", "none"))
                self.assertEqual((looks[f"{inside}:{out}"]["found_leaf"], looks[f"{inside}:{out}"]["described"]), ("", False))
                self.assertEqual(edge[edge["door"]["face"]], inside)
                self.assertTrue(faces[outside]["leafless"])
                self.assertNotIn("leafless", faces[inside])
                self.assertTrue(faces[inside]["secret"] and faces[inside]["covered"])
                self.assertNotEqual(row["leaf"]["kind"], "none")

    def test_the_inner_fence_of_a_space_whose_gem_states_a_palisade_hangs_the_palisade_gate(self):
        for gem, leaf in (({"space": TOWN, "kit": "dunlending-village"}, "palisade_gate"),
                          ({"space": TOWN, "enclosure": {"kind": "palisade"}}, "palisade_gate"),
                          ({"space": TOWN, "kit": "dunlending-village", "enclosure": {"kind": "hedge"}}, "field_gate"),
                          ({"space": "space:other", "kit": "dunlending-village"}, "field_gate")):
            with self.subTest(gem=gem), mock.patch.object(hand_layers, "gems", return_value=[gem]):
                _edge, looks, _row, _faces = self.decided(course=False, named="", side="fence")
                self.assertEqual((looks["1:east"]["leaf"], looks["2:west"]["leaf"]), (leaf, "none"))

    def test_a_gems_palisade_changes_nothing_where_the_inner_side_is_no_fence(self):
        for made in ({"named": "", "side": "stone"}, {"named": "1", "side": "stone"}, {"named": "", "side": "stone", "icon": "cave"}):
            with self.subTest(**made):
                plain = self.decided(course=False, **made)[2]
                with mock.patch.object(hand_layers, "gems", return_value=[{"space": TOWN, "kit": "dunlending-village"}]):
                    self.assertEqual(json.dumps(self.decided(course=False, **made)[2], sort_keys=True), json.dumps(plain, sort_keys=True))

    def test_a_way_that_shows_no_town_model_takes_nothing_from_the_course(self):
        self.assertEqual(json.dumps(self.decided(icon="cave")[2]), json.dumps(self.decided(icon="cave", course=False)[2]))

    def test_the_gate_is_seen_from_the_start_only_by_the_room_whose_words_name_it(self):
        for named, covered in (("12", (False, False)), ("1", (False, True)), ("2", (True, False)), ("", (True, True))):
            with self.subTest(named=named):
                edge, looks, _row, faces = self.decided(named=named)
                self.assertEqual((faces["1"]["covered"], faces["2"]["covered"]), covered)
                self.assertTrue(faces["1"]["secret"] and faces["2"]["secret"], "it stays a secret for exits and the map")
                self.assertEqual("ADR 0145" in looks["1:east"]["by"].get("described", ""), "1" in named)
                self.assertEqual((looks["1:east"]["leaf"], looks["1:east"]["found_leaf"]), ("timber_gate", ""))
                self.assertEqual(edge[edge["door"]["face"]], "1")

    def test_a_changed_course_decides_the_room_again(self):
        step, layout = town()
        with mock.patch.object(hand_layers, "read", return_value=layout), mock.patch.object(reads, "touch") as touched:
            self.assertEqual(doors.course_gate(step, "1", "east"), "gate-a")
        touched.assert_any_call(reads.room_token("space", TOWN))


class TheRingAtATownShownAsItsModel(unittest.TestCase):
    def laid(self, covered=(), **said):
        course = test_city_ring.TownCourse()
        course.setUp()
        self.addCleanup(course.doCleanups)
        gate = course.log_gate

        def modelled(**how):
            key, views, pair = gate(**how)
            row = views["r"][0]["way_sides"][key]
            row.update(drawer="model:space:town", frame={"kind": "none", "file": "", "piece": ""})
            row["faces"]["b"].update(frame="world", leafless=True)
            return key, {"r": views["r"]}, pair

        with mock.patch.object(course, "log_gate", side_effect=modelled):
            key, views, _, answer = course.both_sides(covered=covered, **said)
        doc = {"sides": {"schema": 1, "rows": {key: json.loads(json.dumps(views["r"][0]["way_sides"][key]))}}}
        way_records.set_walls(doc, {key: answer})
        return key, answer, doc

    def test_the_gate_hangs_on_the_towns_face_alone_and_the_models_keeps_its_window(self):
        key, answer, doc = self.laid()
        row = doc["sides"]["rows"][key]
        self.assertEqual(set(row["leaf"]["hung"]["stands"]), {"a"})
        self.assertEqual([(row["faces"][f]["window"]["width"], row["faces"][f]["window"]["height"]) for f in "ab"], [(3.4, 4.2), (2.4, 3.2)])
        self.assertEqual((row["leaf"]["size"], row["opening"]["width"], row["frame"]["kind"]), ([3.4, 4.2], 3.4, "none"))
        self.assertEqual([row["faces"][f]["cover"] for f in "ab"], [None, None])
        self.assertEqual([(row["faces"][f]["wall"], row["faces"][f]["window"]["depth"], row["faces"][f]["frame"]) for f in "ab"],
                         [("course:palisade", 1.0, "space:town"), ("none", 0.0, "world")], "the town's face stands in the ring's wall, the model's in none")
        stand = answer["hung"]["stands"]["a"]
        for stands in ({}, {"b": stand}, {"a": stand, "b": stand}):
            with self.subTest(stands=sorted(stands)), self.assertRaisesRegex(ValueError, "leaf.hung"):
                way_records.set_walls(doc, {key: dict(answer, hung=dict(answer["hung"], stands=stands))})

    def test_a_covered_gate_is_a_run_of_the_ring_on_the_towns_face_alone(self):
        _, answer, _ = self.laid(covered=("a",))
        self.assertEqual(answer["faces"]["a"]["cover"]["of"], "ring")
        self.assertIsNone(answer["faces"]["b"]["cover"], "no run of the town's wall stands before the model outside")
        self.assertIn("hung", answer)

    def test_a_gap_no_run_closes_is_refused(self):
        fits = test_city_ring.TownCourse.ASSEMBLY
        apart = dict(fits, parts=dict(fits["parts"], left={"piece": "tower", "position": [-4.0, 0.0, 0.0]}))
        with mock.patch.object(test_city_ring.TownCourse, "ASSEMBLY", apart), self.assertRaisesRegex(ValueError, "inside none of its towers"):
            self.laid(covered=("a",))


if __name__ == "__main__":
    unittest.main()
