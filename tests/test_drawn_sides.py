"""Route A of the land faces (2026-11-29; bake/rooms/drawn_sides.py): the land readings and the sides' composition read who stands beside a
room where the client DRAWS it, never MMapper's cells. Rules on made-up layouts:
  - several narrow rooms drawn against one wide side all stand beside it, and the wide room beside each of them;
  - a room the hand moved stands beside its new neighbours, not its old ones; a local space's rooms touch only each other;
  - the land compiler reads a moved room's crest place and its sides' neighbours at its drawn place, and a squeezed strip's side is
    joined to the wide room it lies against (never "no neighbour");
  - a one-faced closed side a drawn room touches is composed with that room as its second face."""
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
from bake.side_pieces import side_compose
from bake.rooms import drawn_sides  # noqa: E402
from bake.surface import land_compile  # noqa: E402
from bake.surface import land_sides  # noqa: E402
from bake.surface.land_world import Room  # noqa: E402

OPP = {"n": "s", "s": "n", "e": "w", "w": "e"}


def squeezed():
    """A wide room W (cell 0, 0) and three strips drawn a third of a cell high each in the cell east of it (MMapper had them in a row)."""
    cells = {"W": (0, 0, 0), "a": (1, 0, 0), "b": (2, 0, 0), "c": (3, 0, 0)}
    third = 1.0 / 3.0
    rects = {"a": (0.5, -0.5, 1.0, third), "b": (0.5, -0.5 + third, 1.0, third), "c": (0.5, -0.5 + 2 * third, 1.0, third)}
    return drawn_sides.DrawnLayout(cells, rects)


class Beside(unittest.TestCase):
    def test_narrow_rooms_against_one_wide_side_all_touch_it(self):
        layout = squeezed()
        self.assertEqual(sorted(layout.beside("W", "e")), ["a", "b", "c"])
        for strip in "abc":
            self.assertEqual(layout.beside(strip, "w"), ["W"])
        self.assertEqual(layout.beside("a", "n"), ["b"])           # the strips touch each other along their long sides
        self.assertEqual(layout.beside("b", "s"), ["a"])

    def test_a_moved_room_stands_beside_its_new_neighbours(self):
        rooms = {"1": {"x": 0, "y": 0, "z": 0}, "2": {"x": 1, "y": 0, "z": 0}, "3": {"x": 0, "y": 1, "z": 0}}
        layout = drawn_sides.drawn_of(rooms, positions={"2": (1, 1, 0)})     # the hand moved 2 one north
        self.assertEqual(layout.beside("1", "e"), [])
        self.assertEqual(layout.beside("3", "e"), ["2"])
        self.assertEqual(layout.cell("2"), (1, 1, 0))

    def test_a_spaces_rooms_touch_only_each_other(self):
        rooms = {"1": {"x": 0, "y": 0, "z": 0}, "2": {"x": 1, "y": 0, "z": 0}, "3": {"x": 2, "y": 0, "z": 0}}
        layout = drawn_sides.drawn_of(rooms, left_out={"2": "s1", "3": "s1"})
        self.assertEqual(layout.beside("1", "e"), [])
        self.assertEqual(layout.beside("2", "e"), ["3"])

    def test_who_is_across_an_edge(self):
        self.assertEqual(drawn_sides.across({"a": "1", "b": "2"}), "2")
        self.assertEqual(drawn_sides.across({"a": "1", "b": "", "beside": "3"}), "3")
        self.assertEqual(drawn_sides.across({"a": "1", "b": ""}), "")


def room(i, name, landform, x, y, exits=None, summary=""):
    from bake.surface import land_fields
    word = land_fields.EARLIER_FORM.get(landform, landform)
    reading = {"verdicts": {"indoors": [False, "x"], "landform": [landform, "x"]}, "rises": [], "features": [], "summary": summary}
    return Room(i, "k%d" % i, name, "A", 0, {d: tuple(t) for d, t in (exits or {}).items()}, reading, None, None, "MOUNTAINS", x, y,
                land={"form": [word if word in land_fields.FORM else "unknown", 0.7, None], "sides": {}})


class LandReadsTheDrawnLayout(unittest.TestCase):
    def test_a_moved_rooms_faces_follow_it(self):
        # a hill 1 with a plain 2 east of it on MMapper's grid; the hand moved 2 away and 3 into its place
        rooms = {1: room(1, "Hill", "hilltop", 0, 0), 2: room(2, "Path", "plain", 1, 0), 3: room(3, "Field", "plain", 5, 5)}
        layout = drawn_sides.DrawnLayout({1: (0, 0, 0), 2: (1, 3, 0), 3: (1, 0, 0)})
        rows = land_sides.room_rows(rooms, land_compile.compile_world(rooms, layout=layout), layout)
        self.assertEqual(rows["1"]["edges"]["e"]["nb"], 3)       # the face toward who is beside it now, never toward 2
        self.assertEqual(rows["2"]["edges"]["w"], {"edge": "open", "why": "no neighbour"})

    def test_a_moved_crest_members_place_is_its_drawn_cell(self):
        rooms = {1: room(1, "Narrow Ridge", "ridge", 0, 0, {"n": [2]}), 2: room(2, "Narrow Ridge", "ridge", 0, 1, {"s": [1], "n": [3]}),
                 3: room(3, "High Ridge", "ridge", 0, 2, {"s": [2]})}
        layout = drawn_sides.DrawnLayout({1: (0, 0, 0), 2: (1, 1, 0), 3: (1, 2, 0)})
        crest = next(c for c in land_compile.compile_world(rooms, layout=layout)["crest"] if c["line"])
        for i, row in crest["rooms"].items():
            self.assertEqual(tuple(row["at"]), layout.cell(int(i))[:2])

    def test_a_squeezed_strip_is_joined_to_the_wide_room_beside_it(self):
        rooms = {1: room(1, "Rocky Path", "plain", 0, 0), 2: room(2, "Crack", "plain", 1, 0), 3: room(3, "Crack", "plain", 2, 0),
                 4: room(4, "Crack", "plain", 3, 0)}
        third = 1.0 / 3.0
        layout = drawn_sides.DrawnLayout({1: (0, 0, 0), 2: (1, 0, 0), 3: (1, 0, 0), 4: (1, 0, 0)},
                                         {k: (0.5, -0.5 + n * third, 1.0, third) for n, k in enumerate((2, 3, 4))})
        rows = land_sides.room_rows(rooms, land_compile.compile_world(rooms, layout=layout), layout)
        for strip in ("2", "3", "4"):
            self.assertEqual(rows[strip]["edges"]["w"].get("nb"), 1, strip)


class ComposedJoined(unittest.TestCase):
    def test_a_touched_one_faced_side_has_two_faces(self):
        world = {"rooms": {"1": {"x": 0, "y": 0, "floor": 10.0}, "2": {"x": 1, "y": 0, "floor": 10.5}}}
        e = {"key": "1:east|", "a": "1", "dir_a": "east", "b": "", "kind": "closed", "beside": "2"}
        faces = side_compose.faces_of(world, e)
        self.assertEqual([(f[0], f[2]) for f in faces], [("1", "east"), ("2", "west")])
        self.assertAlmostEqual(side_compose.drop_across(world, e), 0.5)
        self.assertEqual(len(side_compose.faces_of(world, dict(e, beside=""))), 1)


if __name__ == "__main__":
    unittest.main()
