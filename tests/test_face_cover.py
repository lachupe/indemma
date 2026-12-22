"""FIX.1199: an unfound secret way's cover is the face's own wall, as the side stage's stretch owner lays it (fact face.cover, owner
bake/side_pieces/side_pieces.py cover_of()): a course's own pieces, the kit's own wall, the cave shell's rock, else the leaf drawn as a
secret's; never a look from the kit's wear record. Rules on made faces and records, no map state.

    python3 -m unittest tests.test_face_cover
"""
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.room_rules import wall_kits  # noqa: E402
from bake.side_pieces import side_kits, side_pieces  # noqa: E402
from bake.ways import way_records  # noqa: E402

KIT_REC = {"blocker": "kit", "family": "worked", "faces": {"a": {"kit": "mannish"}, "b": {"kit": "dwarven"}}}


WIDTH = 2.95


def face(room="1", covered=True):
    return {"room": room, "dir": "north", "covered": covered, "window": {"width": WIDTH, "height": 1.4}}


class TheCoverIsTheFacesOwnWall(unittest.TestCase):
    def test_a_drystone_course_is_continued_by_its_own_stones_to_its_height(self):
        got = side_pieces.cover_of(face(), "a", "course:drystone_wall", "worked", {"blocker": "drystone_wall"}, set(), "1:north|2:south", 1.79)
        spec = side_pieces.SPEC["drystone_wall"]
        self.assertEqual({k: got[k] for k in ("of", "kind", "mesh", "piece", "colour")},
                         {"of": "course", "kind": "drystone_wall", "mesh": spec[0], "piece": float(spec[1]), "colour": "%06x" % spec[6]})
        stones = got["stones"]
        self.assertTrue(stones and all(s[0] == "block" for s in stones), stones)
        base = sorted((s[2] - s[5] / 2.0, s[2] + s[5] / 2.0) for s in stones if s[3] == 0.0)
        self.assertLessEqual(base[0][0], -WIDTH / 2.0 + 0.01)
        self.assertGreaterEqual(base[-1][1], WIDTH / 2.0 - 0.01)
        self.assertTrue(all(b[0] <= a[1] + 0.01 for a, b in zip(base, base[1:])), "the base course leaves no gap across the window: %s" % base)
        self.assertAlmostEqual(max(s[3] + s[6] for s in stones), 1.79, delta=0.03)
        self.assertGreater(len({s[3] for s in stones}), 1, "the wall's courses stand one on another, not one stretched block a column")
        self.assertTrue(all(s[5] <= 1.0 and s[6] <= 0.9 for s in stones), "every stone keeps a stone's size: %s" % stones)

    def test_a_cover_is_laid_by_the_courses_own_laying(self):
        got = side_pieces.cover_of(face(), "a", "course:drystone_wall", "worked", {}, set(), "1:north|2:south", 1.79)
        again = side_pieces.cover_of(face(), "a", "course:drystone_wall", "worked", {}, set(), "1:north|2:south", 1.79)
        self.assertEqual(got["stones"], again["stones"], "the same stones every bake")
        tints = {int(s[8], 16) for s in got["stones"]}
        self.assertGreater(len(tints), 1, "each stone its own tint, as the course's")

    def test_a_hedge_is_continued_by_its_own_thicket(self):
        got = side_pieces.cover_of(face(), "b", "course:hedgerow", "natural", {}, set(), "1:north|2:south")
        self.assertEqual((got["of"], got["kind"], got["mesh"]), ("course", "hedgerow", side_pieces.SPEC["hedgerow"][0]))
        self.assertTrue(got["stones"] and all(s[0] == side_pieces.SPEC["hedgerow"][0] for s in got["stones"]), got["stones"])

    def test_a_cave_shell_room_is_closed_by_the_shells_own_rock(self):
        self.assertEqual(side_pieces.cover_of(face("6859"), "b", "kit", "natural", KIT_REC, {"6859"}), {"of": "shell"})

    def test_a_kit_wall_is_continued_by_the_stretch_owners_own_kit(self):
        self.assertEqual(side_pieces.cover_of(face(), "b", "kit", "worked", KIT_REC, set(), reach=[0.15, 0.5]),
                         {"of": "kit", "family": "worked", "kit": "dwarven", "reach": [0.15, 0.5]})

    def test_a_face_with_no_wall_of_its_own_is_covered_by_the_leaf(self):
        for wall in ("land", "none", "model:space:inn", "course:canopy"):
            self.assertEqual(side_pieces.cover_of(face(), "a", wall, "", {}, set()), {"of": "leaf"}, wall)

    def test_a_face_not_covered_has_no_cover(self):
        self.assertIsNone(side_pieces.cover_of(face(covered=False), "a", "kit", "worked", KIT_REC, set()))


class TheWallAcrossTheWay(unittest.TestCase):
    """FIX.1195: how deep a way's window, its cover and its leaf stand is read from the one wall laid beside the way, on the side the face looks from."""

    KEY = "1:north|2:south"

    def rec(self, owner, **more):
        wear = {"look": ["", -1.0, "", [1.0, 1.0, 1.0]], "kit": "", "family": "worked", "pack": wall_kits.packs()["worked"]}
        return dict({"blocker": "kit", "faces": {k: dict(wear, cause="building" if k == owner else "stone") for k in "ab"}}, **more)

    def side(self):
        return side_pieces.Geo(self.KEY, (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -2.0, 2.0, None)

    def test_each_face_reads_the_wall_from_its_own_side(self):
        for owner, deep, thin in (("a", "north", "south"), ("b", "south", "north")):
            for way in ({}, {"doorway": {"file": "dungeonkit/gate", "opening": {"width": 2.7, "height": 3.4, "depth": 1.1}}}):
                rec = self.rec(owner, **way)
                span = side_kits.wall_span(rec, self.KEY)
                own, other = (side_pieces.kit_across(rec, self.KEY, self.side(), d) for d in (deep, thin))
                self.assertGreater(span[owner], side_kits.LINING_DEPTH)
                self.assertEqual((own["depth"], other["depth"]), (side_kits.LINING_DEPTH, span[owner]))
                self.assertEqual(own["reach"], other["reach"][::-1])
                self.assertEqual(own["through"], other["through"])
                for got, into in ((own, span[owner]), (other, side_kits.LINING_DEPTH)):
                    self.assertAlmostEqual(got["reach"][0], into, places=2)
                    self.assertLessEqual(got["near"], got["reach"][0] + 0.001, "the leaf does not stand out of the wall")


class SetWallsWritesTheCover(unittest.TestCase):
    def doc(self):
        row = {"key": "1:north|2:south", "drawer": "way_object", "kind": "door", "leaf": {"kind": "field_gate", "hinge": "a", "size": [2.9, 1.4]},
               "faces": {"a": {"room": "1", "covered": True, "window": {"at": [0.0, 8.0], "width": 2.9, "height": 1.4}},
                         "b": {"room": "2", "covered": False, "window": {"at": [0.0, -8.0], "width": 2.9, "height": 1.4}}}}
        return {"sides": {"schema": 1, "rows": {row["key"]: json.loads(json.dumps(row))}}}, row["key"]

    def test_the_cover_is_written_with_the_wall(self):
        doc, key = self.doc()
        cover = side_pieces.cover_of(face(), "a", "course:drystone_wall", "worked", {}, set())
        way_records.set_walls(doc, {key: {"faces": {"a": {"wall": "course:drystone_wall", "depth": 0.6, "cover": cover},
                                                    "b": {"wall": "course:drystone_wall", "depth": 0.6, "cover": None}}, "hinge": "a"}})
        faces = doc["sides"]["rows"][key]["faces"]
        self.assertEqual((faces["a"]["cover"], faces["b"]["cover"]), (cover, None))

    def test_the_jamb_a_leaf_stands_at_is_written_and_taken_back(self):
        doc, key = self.doc()
        window = doc["sides"]["rows"][key]["faces"]["b"]["window"]
        way_records.set_walls(doc, {key: {"faces": {"b": {"wall": "kit", "depth": 0.5, "near": -0.0214}}, "hinge": "b"}})
        self.assertEqual((window["depth"], window["near"]), (0.5, -0.021))
        way_records.set_walls(doc, {key: {"faces": {"b": {"wall": "course:fence", "depth": 0.6}}, "hinge": "b"}})
        self.assertNotIn("near", window)

    def test_a_cover_that_is_not_the_faces_wall_is_refused(self):
        kit = {"of": "kit", "family": "worked", "kit": "", "reach": [0.7, 0.7]}
        course = side_pieces.cover_of(face(), "a", "course:hedgerow", "natural", {}, set())
        for wall, cover in (("course:drystone_wall", kit), ("kit", course), ("course:drystone_wall", course), ("kit", {"of": "slab"}), ("kit", None),
                            ("kit", dict(kit, reach=0.7)), ("kit", dict(kit, reach=[0.7, -0.1]))):
            doc, key = self.doc()
            with self.assertRaises(ValueError, msg="%s %s" % (wall, cover)):
                way_records.set_walls(doc, {key: {"faces": {"a": {"wall": wall, "depth": 0.6, "cover": cover}}, "hinge": "a"}})

    def test_a_face_not_covered_takes_no_cover(self):
        doc, key = self.doc()
        with self.assertRaises(ValueError):
            way_records.set_walls(doc, {key: {"faces": {"b": {"wall": "kit", "depth": 0.6, "cover": {"of": "kit", "family": "worked", "kit": "", "reach": [0.7, 0.7]}}},
                                              "hinge": "a"}})


if __name__ == "__main__":
    unittest.main()
