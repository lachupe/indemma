import math
import unittest

from bake.coarse_plan import plan_world as pw
from bake.shared.grid import LEVEL_HEIGHT
from bake.side_pieces import foot_course, side_portals, way_mouths
from bake.side_pieces import side_frames as sf
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp
from tests.test_side_kits import face as kit_face


def row(x, y, storey, floor):
    return [x + 0.5, y + 0.5, 1.0, 1.0, storey, floor, 1.0, "----"]


class UnderAWay(unittest.TestCase):
    FOOT = -2.0

    def setUp(self):
        self.rows = {"low": row(0, 0, 0, self.FOOT), "over": row(0, 1, 0, 0.0), "far": row(0, 1, -1, 1.0)}
        self.base = {"rooms": {rid: {"x": int(r[0]), "y": int(r[1]), "z": r[4], "name": rid} for rid, r in self.rows.items()}}
        self.way = {"key": "far:south|low:north", "a": "far", "b": "low", "dir_a": "south", "dir_b": "north", "kind": "opening", "exit_b": True}
        self.world = {"rooms": {"low": {}, "over": {}}, "way_sides": {}}

    def wall(self, key, room, side):
        rooms = sf.storey_rooms(self.base, self.rows, [room])
        g = foot_course._frame(key, pw.stretch_of(rooms, {"key": key, "a": room, "dir_a": side}), side)
        piece = sp.Piece(g, "kit:wall", "kit_wall", g.L / 2.0, 0.0, 0.01, g.L / 2.0, 6.0, g.face_yaw, 0, 0.0, 1000.0, "kit", wr=g.L / 2.0)
        piece.z = self.FOOT
        return g, piece

    def cut(self, key, piece):
        pieces = {key: [piece]}
        way_mouths.cut(pieces, self.world, self.base, self.rows, {"low": [self.way], "far": [self.way]})
        return pieces[key]

    def test_the_higher_rooms_wall_starts_at_its_floor_across_the_mouth_only(self):
        g, piece = self.wall("over:south|", "over", "south")
        parts = sorted((g.uv(p.x, p.y)[0] - p.ar, g.uv(p.x, p.y)[0] + p.ar, p.z, p.z + p.h) for p in self.cut("over:south|", piece))
        self.assertEqual(len(parts), 3, parts)
        left, mouth, right = parts
        self.assertAlmostEqual(mouth[2], 0.0)
        self.assertAlmostEqual(mouth[3], self.FOOT + 6.0)
        self.assertAlmostEqual((mouth[0] + mouth[1]) / 2.0, g.L / 2.0)
        self.assertGreater(mouth[1] - mouth[0], 2.0)
        for side in (left, right):
            self.assertAlmostEqual(side[2], self.FOOT)
        self.assertTrue(math.isclose(left[0], 0.0, abs_tol=1e-6) and math.isclose(right[1], g.L, abs_tol=1e-6), parts)

    def untouched(self, key="over:south|", room="over", side="south"):
        _, piece = self.wall(key, room, side)
        self.assertEqual([(p.z, p.h, p.ar) for p in self.cut(key, piece)], [(self.FOOT, 6.0, piece.ar)])

    def test_the_cut_reports_every_side_it_opened_and_the_way_under_it(self):
        _, piece = self.wall("over:south|", "over", "south")
        done = way_mouths.cut({"over:south|": [piece]}, self.world, self.base, self.rows, {"low": [self.way], "far": [self.way]})
        self.assertEqual(done, {"over:south|": [self.way["key"]]})

    def test_a_side_opened_for_a_way_no_longer_says_it_stands_across_it(self):
        listed = {"over:south|": ["other:east|", self.way["key"]], "low:north|": [self.way["key"]]}
        self.assertEqual(way_mouths.still_across(listed, {"over:south|": [self.way["key"]]}), {"over:south|": ["other:east|"], "low:north|": [self.way["key"]]})
        self.assertEqual(way_mouths.still_across({"over:south|": [self.way["key"]]}, {"over:south|": [self.way["key"]]}), {})

    def test_a_wall_with_no_exit_below_it_stands_whole(self):
        del self.way["exit_b"]
        self.way["kind"] = "closed"
        self.untouched()

    def test_a_hidden_way_cuts_nothing(self):
        self.way["door"] = {"secret": True}
        self.untouched()

    def test_a_way_to_a_room_that_is_not_under_the_wall_s_room_cuts_nothing(self):
        self.rows["far"] = row(5, 5, -1, 1.0)
        self.untouched()

    def test_a_wall_that_only_sinks_below_a_floor_over_the_way_s_head_stands_as_it_is(self):
        self.rows["over"] = row(0, 1, 1, 0.0)
        _, piece = self.wall("over:south|", "over", "south")
        piece.z = -0.3
        self.assertEqual([(p.z, p.h) for p in self.cut("over:south|", piece)], [(-0.3, 6.0)])

    def test_a_course_wholly_under_the_way_s_floor_stands(self):
        _, piece = self.wall("over:south|", "over", "south")
        piece.z, piece.h = self.FOOT - 5.0, 2.0
        self.assertEqual([(p.z, p.h) for p in self.cut("over:south|", piece)], [(self.FOOT - 5.0, 2.0)])

    def test_the_way_s_own_side_is_not_cut(self):
        self.untouched("low:north|", "low", "north")

    def laid_under_the_cut(self, edge):
        _, piece = self.wall("over:south|", "over", "south")
        pieces = {"over:south|": self.cut("over:south|", piece)}
        rooms = sf.storey_rooms(self.base, self.rows, sorted(self.rows))
        for room in rooms.values():
            room["sky"] = "underground"
        return foot_course.lay(pieces, {"rooms": rooms}, [edge])

    def test_no_course_is_laid_back_into_the_mouth_the_cut_opened(self):
        stone = kit_face()
        wall = {"key": "low:north|", "a": "low", "dir_a": "north", "kind": "closed", "kit_a": stone}
        self.assertEqual(list(self.laid_under_the_cut(wall)), ["over:south|"], "with no way on the line the same gap takes a course")
        self.assertEqual(self.laid_under_the_cut(dict(self.way, kit_b=stone)), {})


class UnderAWayThroughAGate(unittest.TestCase):
    """Frame space:moria, 37854's way north down to 37853, a storey apart, under 37852's south wall."""
    ROWS = {"37852": [129.5, -210.5, 1.0, 1.0, -8, 0.0, 1.0, "kkkk"], "37853": [129.5, -210.5, 1.0, 1.0, -9, 1.0, 1.0, "-kkk"],
            "37854": [129.5, -211.5, 1.0, 1.0, -8, -2.001, 1.0, "-k-k"]}
    GATE = "wallkits/dwarven/gate"
    WAY = {"key": "37853:south|37854:north", "a": "37853", "b": "37854", "dir_a": "south", "dir_b": "north", "kind": "open", "exit_a": True,
           "exit_b": True, "discovery": {"secret": False, "secret_a": False, "secret_b": False}, "doorway": {"file": GATE, "piece": "gate"}}

    def cut(self, way):
        base = {"rooms": {rid: {} for rid in self.ROWS}}
        world = {"rooms": {"37852": {}, "37854": {}}, "way_sides": {}}
        g = foot_course._frame("37852:south|", pw.stretch_of(sf.storey_rooms(base, self.ROWS, ["37852"]), {"key": "37852:south|", "a": "37852", "dir_a": "south"}), "south")
        wall = sp.Piece(g, "kit:wall", "kit_wall", g.L / 2.0, 0.0, 0.01, g.L / 2.0, 6.15, g.face_yaw, 0, 0.0, 1000.0, "kit", wr=g.L / 2.0)
        wall.z = -2.0
        pieces = {"37852:south|": [wall]}
        faces = [side_portals.one_face(way, k) for k in ("a", "b")]
        way_mouths.cut(pieces, world, base, self.ROWS, {f["a"]: [f] for f in faces})
        return sorted((g.uv(p.x, p.y)[0], p.z, p.z + p.h) for p in pieces["37852:south|"])

    def test_the_wall_over_a_way_from_another_storey_opens_to_the_gate_s_top(self):
        parts = self.cut(self.WAY)
        self.assertEqual(len(parts), 3, parts)
        over = -8 * LEVEL_HEIGHT + 0.0
        gate_top = -9 * LEVEL_HEIGHT + 1.0 + sk.bounds(self.GATE)[1]
        self.assertGreater(gate_top, over)
        self.assertAlmostEqual(parts[1][1], gate_top - over, places=2)
        self.assertAlmostEqual(parts[1][2], 4.15, places=2)
        self.assertEqual([parts[0][1], parts[2][1]], [-2.0, -2.0])
        self.assertAlmostEqual(2.0 * (parts[1][0] - 2.0 * parts[0][0]), sk.bounds(self.GATE)[0], places=2)

    def test_a_way_hidden_from_either_face_leaves_the_wall_over_it_whole(self):
        for face in ("a", "b"):
            hidden = dict(self.WAY, discovery={"secret": True, "secret_a": face == "a", "secret_b": face == "b"})
            self.assertEqual(len(self.cut(hidden)), 1, face)



if __name__ == "__main__":
    unittest.main()