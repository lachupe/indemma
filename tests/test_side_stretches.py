"""FIX.793 S4a: one course a stretch. Two keys on one line (twins on one rectangle, two lone faces back to back, a room drawn inside another's
rectangle) lay ONE course there: bake/side_stretches.py names its one owner and takes the other keys' pieces off it; a way's own furniture stays
its key's; a stretch only one key lays is that key's. Rules over synthetic rooms and pieces.

    python3 -m unittest tests.test_side_stretches
"""
import unittest

from bake import coarse_bodies as cb
from bake import side_stretches as st


class P:
    """A piece as side_pieces.Piece: its place (world units) and role."""
    def __init__(self, t, fixed, axis="x", role="core", ar=0.125):
        w, f = t * cb.CELL - st.SHIFT, fixed * cb.CELL - st.SHIFT
        self.x, self.y = (w, f) if axis == "x" else (f, w)
        self.role, self.ar = role, ar * cb.CELL


def row(t0, t1, fixed, axis="x", role="core", step=0.25):
    out, t = [], t0 + step / 2.0
    while t < t1:
        out.append(P(t, fixed, axis, role))
        t += step
    return out


def rooms(**rects):
    return {r: {"rect": rect} for r, rect in rects.items()}


def lone(room, side):
    return {"key": "%s:%s|" % (room, side), "a": room, "dir_a": side}


def shared(a, da, b, db):
    return {"key": "%s:%s|%s:%s" % (a, da, b, db), "a": a, "dir_a": da, "b": b, "dir_b": db}


class OneCourse(unittest.TestCase):
    def test_twins_on_one_rectangle_lay_one_course(self):
        rs = rooms(**{"10": (0, 0, 2, 1), "11": (0, 0, 2, 1)})
        e1, e2 = lone("10", "north"), lone("11", "north")
        by = {e["key"]: e for e in (e1, e2)}
        ps = {e1["key"]: row(0, 2, 1), e2["key"]: row(0, 2, 1)}
        out, ceded = st.owned(rs, by, ps)
        self.assertEqual(sorted(len(v) for v in out.values()), [0, 8])
        self.assertEqual(len(ceded), 1)

    def test_two_lone_faces_back_to_back_lay_one_course(self):
        rs = rooms(**{"20": (0, 0, 1, 1), "21": (1, 0, 2, 1)})
        e1, e2 = lone("20", "east"), lone("21", "west")
        by = {e["key"]: e for e in (e1, e2)}
        out, _ = st.owned(rs, by, {e1["key"]: row(0, 1, 1, "y"), e2["key"]: row(0, 1, 1, "y")})
        self.assertEqual(sum(1 for v in out.values() if v), 1)

    def test_a_two_face_edge_owns_before_a_lone_face(self):
        rs = rooms(**{"30": (0, 0, 2, 1), "31": (0, 1, 2, 2), "32": (0, 0, 2, 1)})
        both, alone = shared("30", "north", "31", "south"), lone("32", "north")
        by = {e["key"]: e for e in (both, alone)}
        out, ceded = st.owned(rs, by, {both["key"]: row(0, 2, 1), alone["key"]: row(0, 2, 1)})
        self.assertEqual(len(out[both["key"]]), 8)
        self.assertEqual(out[alone["key"]], [])
        self.assertEqual(list(ceded), [alone["key"]])

    def test_only_the_shared_part_is_ceded(self):
        rs = rooms(**{"40": (0, 0, 3, 1), "41": (1, 0, 2, 1)})          # 41 drawn on 40's middle cell
        e1, e2 = lone("40", "north"), lone("41", "north")
        by = {e["key"]: e for e in (e1, e2)}
        out, ceded = st.owned(rs, by, {e1["key"]: row(0, 3, 1), e2["key"]: row(1, 2, 1)})
        self.assertEqual(ceded, {e2["key"]: [(1.0, 2.0)]})
        self.assertEqual(len(out[e1["key"]]), 12)

    def test_a_key_that_lays_nothing_there_owns_nothing(self):
        rs = rooms(**{"50": (0, 0, 2, 1), "51": (0, 0, 2, 1)})
        e1, e2 = lone("50", "north"), lone("51", "north")
        by = {e["key"]: e for e in (e1, e2)}
        ps = {e1["key"]: row(0, 1, 1), e2["key"]: row(0, 2, 1)}          # 50 laid only its first unit (a way, water)
        out, ceded = st.owned(rs, by, ps)
        self.assertEqual(ceded, {e2["key"]: [(0.0, 1.0)]})               # the first unit 50's (the lower key), the second 51's alone
        self.assertEqual((len(out[e1["key"]]), len(out[e2["key"]])), (4, 4))

    def test_a_ways_furniture_stays_its_keys(self):
        rs = rooms(**{"60": (0, 0, 2, 1), "61": (0, 0, 2, 1)})
        e1, e2 = lone("60", "north"), lone("61", "north")
        by = {e["key"]: e for e in (e1, e2)}
        door = [P(1.0, 1, role="kit_door")]
        out, _ = st.owned(rs, by, {e1["key"]: row(0, 2, 1), e2["key"]: row(0, 2, 1) + door})
        self.assertIn(door[0], out[e2["key"]] + out[e1["key"]])
        self.assertTrue(door[0] in out[e2["key"]])

    def test_other_storeys_and_lines_are_apart(self):
        rs = {"70": {"rect": (0, 0, 2, 1)}, "71": {"rect": (0, 0, 2, 1), "z": 1}, "72": {"rect": (0, 1, 2, 2)}}
        es = [lone("70", "north"), lone("71", "north"), lone("72", "north")]
        by = {e["key"]: e for e in es}
        out, ceded = st.owned(rs, by, {es[0]["key"]: row(0, 2, 1), es[1]["key"]: row(0, 2, 1), es[2]["key"]: row(0, 2, 2)})
        self.assertEqual(ceded, {})

    def test_a_key_the_run_made_names_its_faces(self):
        self.assertEqual(st.edges_of({}, {"5:north|": []})["5:north|"], {"key": "5:north|", "a": "5", "dir_a": "north"})
        self.assertEqual(st.edges_of({}, {"ring:town/1#0": []}), {})


if __name__ == "__main__":
    unittest.main()
