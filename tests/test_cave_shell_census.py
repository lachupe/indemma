"""The cave shell census's classes (bake/tools/cave_shell_census.py, FIX.655, block B1) on a made-up cave: a clean shell lands in none, and each kind of
break lands in its own class. Rules of the classifier, not the map's numbers.

    python3 -m pytest tests/test_cave_shell_census.py
"""
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.cave_shell import mesh, rooms as R  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.tools import cave_shell_census as C  # noqa: E402


def room(k, x, y, owner="natural"):
    return R.Room(str(k), "Cavern", "CAVERN", x - 0.5, y - 0.5, 1.0, 1.0, 0, 0.0, "", owner, True)


def cave(way_out=True):
    """Two chambers joined east-west, the west one with a way out west to a room of another frame."""
    p = R.Place("test", {r.id: r for r in (room(1, 10, 10), room(2, 11, 10))})
    p.links.append(("1", "2", "open", R.walking_path(p.rooms["1"], p.rooms["2"])))
    if way_out:
        p.stubs.append(("1", R.STEP["west"], "open", "99"))
    return p


def view_of(p):
    return C.from_parts(mesh.build(StoreyField(p, 0)))


def quad(a, b, c, d):
    """Four points (x, height, z), wound so that their front (mesh.normals()) faces the way a -> b -> c turns."""
    return np.array([a, b, c, d], float), np.array([[0, 1, 2], [0, 2, 3]])


def view(*parts):
    out = {}
    for batch, (v, t) in parts:
        ov, ot = out.get(batch, (np.zeros((0, 3)), np.zeros((0, 3), int)))
        out[batch] = (np.vstack([ov, v]), np.vstack([ot, t + len(ov)]))
    return out


def opening(face_top):
    """The made-up opening of the cut_end_gap test: shell room 1 (south) and built room 2 (north) on the side y = 8; the way's hollow from
    x = -3 to 3 roofed at 3.5, the rock beside it capped at 3.8, a face toward the built room either side of the way up to `face_top`."""
    p = R.Place("test", {r.id: r for r in (room(1, 0, 0), room(2, 0, 1, owner="built"))})
    p.stubs.append(("1", R.STEP["north"], "open", "2"))
    z = -8.0
    parts = [(C.FLOOR, quad((-3, 0.03, z), (3, 0.03, z), (3, 0.03, z + 6), (-3, 0.03, z + 6))),
             (C.HIGH, quad((-3, 3.5, z + 6), (3, 3.5, z + 6), (3, 3.5, z), (-3, 3.5, z))),
             (C.WALLS, quad((3, -0.7, z + 6), (3, 3.5, z + 6), (-3, 3.5, z + 6), (-3, -0.7, z + 6)))]
    parts += [(C.RIM_CAP, quad((x0, 3.8, z), (x1, 3.8, z), (x1, 3.8, z + 6), (x0, 3.8, z + 6))) for x0, x1 in ((-8, -3), (3, 8))]
    parts += [(C.WALLS, quad((x1, -0.7, z + 0.02), (x1, face_top, z + 0.02), (x0, face_top, z + 0.02), (x0, -0.7, z + 0.02)))
              for x0, x1 in ((-8, -3), (3, 8))]
    return p, view(*parts)


def classes(found):
    return {c: sorted(found[c]) for c in C.CLASSES if found[c]}


class Census(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.place = cave()
        cls.view = view_of(cls.place)

    def test_a_clean_cave_lands_in_no_class(self):
        self.assertEqual(classes(C.classify(self.place, 0, self.view)), {})

    def test_a_room_with_no_ceiling_has_no_hollow(self):
        roofless = {b: part for b, part in self.view.items() if b not in (C.HIGH, C.DARK)}
        self.assertEqual(classes(C.classify(self.place, 0, roofless)), {"no_hollow": ["1", "2"]})

    def test_a_wall_torn_open_is_an_open_edge(self):
        v, t = self.view[C.WALLS]
        mid = v[t].mean(axis=1)
        (cx, cy), (_hx, hy) = self.place.rooms["2"].centre, self.place.rooms["2"].half
        north = mid[:, 2] < -(cy + hy * 0.3)             # the north wall of room 2, a strip two units wide across it (its columns stand
        torn = north & (np.abs(mid[:, 0] - cx) < 1.0)    # on the grid's edges, from a fifth of a unit to 1.4 apart: outline.cells())
        self.assertTrue(torn.any())
        view = dict(self.view)
        view[C.WALLS] = (v, t[~torn])
        got = classes(C.classify(self.place, 0, view))
        self.assertEqual(got.pop("open_edge", None), ["2"])
        self.assertEqual(got, {"rim_step": ["2"]}, "the rim over the tear stands in the air too")

    def test_shell_inside_a_built_room_is_in_built(self):
        p = cave()
        p.rooms["2"].owner = "built"        # the same mesh, now standing in a room whose builder's kit stays
        found = C.classify(p, 0, self.view)
        self.assertEqual(sorted(found["in_built"]), ["2"])

    def test_a_way_with_no_opening_cut_is_uncut(self):
        closed = view_of(cave(way_out=False))           # the rock as if the way west were not there
        found = C.classify(self.place, 0, closed)
        self.assertEqual(sorted(found["way_uncut"]), ["1"])
        self.assertEqual([w["to"] for w in found["way_uncut"]["1"]], ["99"])


    def test_the_void_beside_a_ways_opening_into_a_built_room_is_a_cut_end_gap(self):
        # A made-up opening: shell room 1 (south) and built room 2 (north) share the side y = 8 from x = -8 to 8; the way's hollow meets it
        # from x = -3 to 3 (a floor and a roof there), the rock beside it has its cap, and a face toward the built room or none.
        p = R.Place("test", {r.id: r for r in (room(1, 0, 0), room(2, 0, 1, owner="built"))})
        p.stubs.append(("1", R.STEP["north"], "open", "2"))
        self.assertEqual(C.opening_rows(p, 0), [("1", "2", (-8.0, 8.0, 8.0, 8.0))])
        z = -8.0                     # the side, in the shell's space (z = -y)
        floor = (C.FLOOR, quad((-3, 0.03, z), (3, 0.03, z), (3, 0.03, z + 6), (-3, 0.03, z + 6)))          # facing up
        roof = (C.HIGH, quad((-3, 3.5, z + 6), (3, 3.5, z + 6), (3, 3.5, z), (-3, 3.5, z)))              # down
        back = (C.WALLS, quad((3, -0.7, z + 6), (3, 3.5, z + 6), (-3, 3.5, z + 6), (-3, -0.7, z + 6)))   # north, to the side
        caps = [(C.RIM_CAP, quad((x0, 3.8, z), (x1, 3.8, z), (x1, 3.8, z + 6), (x0, 3.8, z + 6))) for x0, x1 in ((-8, -3), (3, 8))]
        faces = [(C.WALLS, quad((x1, -0.7, z + 0.02), (x1, 3.85, z + 0.02), (x0, 3.85, z + 0.02), (x0, -0.7, z + 0.02))) for x0, x1 in ((-8, -3), (3, 8))]

        def looks(part):
            _b, (v, t) = part
            return tuple(np.sign(-np.cross(v[t[0, 1]] - v[t[0, 0]], v[t[0, 2]] - v[t[0, 0]])).astype(int))
        self.assertEqual([looks(floor), looks(roof), looks(back)], [(0, 1, 0), (0, -1, 0), (0, 0, -1)])
        self.assertEqual({looks(c) for c in caps}, {(0, 1, 0)})
        self.assertEqual({looks(f) for f in faces}, {(0, 0, -1)}, "the faces look north, into the built room (z = -y)")
        shut = view(floor, roof, back, *caps, *faces)
        self.assertEqual(C.cut_end_gaps(p, 0, shut), {})
        self.assertIn("1", C.cut_end_gaps(p, 0, view(floor, roof, back, *caps)))      # no face: the rock's inside shows
        turned = [(b, (v, t[:, ::-1])) for b, (v, t) in faces]                         # a face turned to the cave: seen through from the room
        self.assertIn("1", C.cut_end_gaps(p, 0, view(floor, roof, back, *caps, *turned)))
        self.assertEqual(sorted(C.classify(p, 0, view(floor, roof, back, *caps))["cut_end_gap"]), ["1"])

    def test_the_void_over_the_jambs_under_a_built_rooms_ceiling_is_over_jamb(self):
        low, low_view = opening(3.85)
        self.assertEqual(C.cut_end_gaps(low, 0, low_view), {})
        self.assertEqual(sorted(C.over_jambs(low, 0, low_view)), ["1"])
        tall, tall_view = opening(C.JAMB_EYES[-1] + 0.5)
        roofed = dict(tall_view)
        lid = (C.HIGH, quad((-3, 5.0, -2.0), (3, 5.0, -2.0), (3, 5.0, -8.0), (-3, 5.0, -8.0)))     # the way's roof over the eyes too
        roofed = view(*[(b, part) for b, part in tall_view.items()], lid)
        self.assertEqual(C.over_jambs(tall, 0, roofed), {})
        for kit in ("dwarven", "dwarven_ruined", ""):
            low.rooms["2"].kit = kit
            self.assertEqual(sorted(C.over_jambs(low, 0, low_view)), ["1"], "a %r kit draws nothing on a way side beside the shell" % kit)
        self.assertEqual(sorted(C.classify(low, 0, low_view)["over_jamb"]), ["1"])

    def test_a_hole_in_the_lid_is_a_lid_hole(self):
        # MAPEDIT.1261 (118902 Lofty Cavern): the lid torn over the walked area. The clean cave has none; with the ceiling cut away round
        # room 1's middle the lines up through it meet nothing.
        self.assertEqual(C.lid_holes(self.place, 0, self.view), {})
        v, t = self.view[C.HIGH]
        mid = v[t].mean(axis=1)
        (cx, cy), _half = self.place.rooms["1"].centre, self.place.rooms["1"].half
        hole = (np.abs(mid[:, 0] - cx) < 2.0) & (np.abs(mid[:, 2] + cy) < 2.0) & (mid[:, 1] > 2.0)
        self.assertTrue(hole.any())
        torn = dict(self.view)
        torn[C.HIGH] = (v, t[~hole])
        found = C.classify(self.place, 0, torn, lid=True)
        self.assertEqual(sorted(found["lid_hole"]), ["1"])
        self.assertGreater(found["lid_hole"]["1"]["through"], 0)
        self.assertNotIn("1", found["no_hollow"], "a tear, not a room without a roof")

    def test_an_exit_with_no_opening_is_exit_uncut(self):
        # MAPEDIT.1201 (101112 "no opening to the east"): the edge table's exits, not only the planned ways. A second exit north that the
        # plan has no way for, and the way west with the rock standing across its side.
        exits = {"1": [("west", "99"), ("north", "98")], "2": [("west", "1")]}
        found = C.exits_uncut(self.place, 0, self.view, exits)
        self.assertEqual(found, {"1": [{"to": "98", "side": "north", "why": "unplanned"}]})
        closed = view_of(cave(way_out=False))
        walled = C.exits_uncut(self.place, 0, closed, {"1": [("west", "99")]})
        self.assertEqual(walled, {"1": [{"to": "99", "side": "west", "why": "walled"}]})

    def test_a_tunnel_to_a_room_of_water_is_a_water_tunnel(self):
        # MAPEDIT.1206 (110036 Landing: "there is no tunnel to the south, south is the lake"): the cave's hollow across its side to its water
        # spans the side, not a tunnel's width.
        cave_room, water = room(1, 0, 0), room(2, 0, 1)
        water.terrain = "WATER"
        p = R.Place("test", {"1": cave_room, "2": water})
        p.links.append(("1", "2", "ford", R.walking_path(cave_room, water)))

        def hollow(x0, x1):
            return view((C.FLOOR, quad((x0, 0.03, -4), (x1, 0.03, -4), (x1, 0.03, -12), (x0, 0.03, -12))),
                        (C.HIGH, quad((x0, 3.5, -12), (x1, 3.5, -12), (x1, 3.5, -4), (x0, 3.5, -4))))
        self.assertEqual(C.water_tunnels(p, 0, hollow(-3, 3)), {"1": {"to": "2", "open": 0.38}})
        self.assertEqual(C.water_tunnels(p, 0, hollow(-7.5, 7.5)), {})

    def test_the_rocks_top_standing_over_its_edge_is_a_rim_step(self):
        # FIX.655 (110035): the rock's top ended in steps over the void (its cap cut cell by cell) and the rim of the vine veil's patch flew
        # over its rolled-down rock. A flat slab of the top standing a unit over the void west of the cave, and one standing high over the
        # rock's own top, each land in rim_step; the clean cave lands in none (test_a_clean_cave_lands_in_no_class).
        v, _t = self.view[C.RIM_CAP]
        west = float(v[:, 0].min())
        (cx, cy), (_hx, hy) = self.place.rooms["1"].centre, self.place.rooms["1"].half
        z0, z1 = -(cy + hy * 0.5), -(cy - hy * 0.5)
        floor = self.place.rooms["1"].floor

        def slab(x0, x1, h):        # facing up (mesh.normals(): -cross(b - a, c - a))
            q = np.array([(x0, h, z0), (x0, h, z1), (x1, h, z1), (x1, h, z0)], float)
            return q, np.array([[0, 1, 2], [0, 2, 3]])

        def with_slab(x0, x1, h):
            view = dict(self.view)
            ov, ot = view[C.RIM_CAP]
            q, qt = slab(x0, x1, h)
            view[C.RIM_CAP] = (np.vstack([ov, q]), np.vstack([ot, qt + len(ov)]))
            return view
        over_void = with_slab(west - 3.0, west - 1.0, floor + 1.0)
        self.assertEqual(classes(C.classify(self.place, 0, over_void)), {"rim_step": ["1"]})
        top = float(v[np.abs(v[:, 0] - (cx - 3.0)) < 1.0, 1].max())
        flying = with_slab(cx - 4.0, cx - 2.0, top + 3.0)
        self.assertIn("1", C.classify(self.place, 0, flying)["rim_step"])

    def test_ground_standing_up_out_of_the_floor_is_a_stray_shard(self):
        v, t = self.view[C.FLOOR]
        (cx, cy), _half = self.place.rooms["2"].centre, self.place.rooms["2"].half
        shard = np.array([(cx, 0.0, -cy), (cx + 0.6, 0.0, -cy), (cx + 0.3, 2.0, -cy - 0.1)], float)
        view = dict(self.view)
        view[C.FLOOR] = (np.vstack([v, shard]), np.vstack([t, np.array([[0, 1, 2]]) + len(v)]))
        self.assertEqual(sorted(C.classify(self.place, 0, view)["stray_shard"]), ["2"])

    def test_a_cut_clips_triangles_exactly_at_its_rect(self):
        q = np.array([(0.0, 1.0, 0.0), (4.0, 1.0, 0.0), (0.0, 1.0, 4.0)], float)
        out = C.clip_out({C.RIM_CAP: (q, np.array([[0, 1, 2]]))}, [(1.0, 1.0, 3.0, 3.0)])
        v, t = out[C.RIM_CAP]
        p = v[t]
        area = 0.5 * np.abs(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])[:, 1]).sum()
        self.assertAlmostEqual(area, 8.0 - 2.0, places=6)          # the triangle less the part of the rect under it (x + z <= 4)
        mid = p.mean(axis=1)
        self.assertFalse(((mid[:, 0] > 1.0) & (mid[:, 0] < 3.0) & (mid[:, 2] > 1.0) & (mid[:, 2] < 3.0)).any())


if __name__ == "__main__":
    unittest.main()


def way_cave(direction="down"):
    """Shell room 1 with one way `direction` to room 2, seated as the step seats it (test_cave_shell_ways.cave())."""
    sys.path.insert(0, os.path.join(ROOT, "tests"))
    from test_cave_shell_ways import cave as one_way
    from bake.cave_shell import ways
    p = one_way(direction, "hole" if direction == "down" else "ladder")
    ways.seat({0: StoreyField(p, 0)}, p)
    return p


class Openings(unittest.TestCase):
    """MAPEDIT.1404, MAPEDIT.1400: a way's opening up or down stands closed round its cut and uncovered."""

    def test_a_cut_and_lined_opening_lands_in_no_opening_class(self):
        from bake.cave_shell import step
        for direction in ("down", "up"):
            p = way_cave(direction)
            found = C.classify(p, 0, C.from_parts(step.built_parts(StoreyField(p, 0), p, 0)))
            self.assertEqual((found["way_seam"], found["way_covered"]), ({}, {}), direction)

    def test_an_opening_cut_with_no_lining_on_its_edge_is_a_way_seam(self):
        from bake.cave_shell import ways
        for direction in ("down", "up"):
            p = way_cave(direction)
            box = (ways.shaft_boxes if direction == "down" else ways.up_boxes)(p, 0)[0][1]
            cut = ways.cut_shafts(mesh.build(StoreyField(p, 0)), [box], ways.CUT_PARTS if direction == "down" else ways.CEILING_PARTS)
            self.assertEqual(sorted(C.classify(p, 0, C.from_parts(cut))["way_seam"]), ["1"], direction)

    def test_an_opening_left_uncut_is_covered(self):
        for direction in ("down", "up"):
            p = way_cave(direction)
            self.assertEqual(sorted(C.classify(p, 0, C.from_parts(mesh.build(StoreyField(p, 0))))["way_covered"]), ["1"], direction)


class FramedWindows(unittest.TestCase):
    """MAPEDIT.1405: a framed window between two cave rooms fills the shell's opening; the rock closes the rest of the side."""

    def framed(self):
        p = cave(way_out=False)
        window = {"at": [8.0, 0.0], "width": 2.7, "height": 3.4, "depth": 1.2}
        p.windows = [("1", "east", window, "2"), ("2", "west", dict(window, at=[-8.0, 0.0]), "1")]
        return p

    def test_the_rock_closes_the_side_round_a_framed_window(self):
        p = self.framed()
        f = StoreyField(p, 0)
        x = p.rooms["1"].centre[0] + p.rooms["1"].half[0]
        ys = np.linspace(p.rooms["1"].centre[1] - 8.0, p.rooms["1"].centre[1] + 8.0, 321)
        hollow = f(np.full(len(ys), x), ys) < 0
        middle = len(ys) // 2
        lo, hi = middle, middle
        while lo > 0 and hollow[lo - 1]:
            lo -= 1
        while hi < len(ys) - 1 and hollow[hi + 1]:
            hi += 1
        self.assertLess(abs(float(ys[hi] - ys[lo]) - 2.7), 0.3, "the opening round the window's middle is the window")
        self.assertEqual(C.classify(p, 0, C.from_parts(mesh.build(f)))["frame_gap"], {})

    def test_a_framed_window_in_a_wider_hollow_is_a_frame_gap(self):
        p = self.framed()
        f = StoreyField(p, 0)
        f.necks = []
        self.assertEqual(sorted(C.classify(p, 0, C.from_parts(mesh.build(f)))["frame_gap"]), ["1", "2"])


class PlainWindows(unittest.TestCase):
    """A level way with nothing in its opening on a shell room: the shell's hollow is the opening, and the one width of its window
    (mesh.plain_widths(), way_records.set_shell_windows()): the side stage's guess is written over."""

    def test_a_plain_windows_width_is_the_shells_hollow(self):
        from bake import way_records
        p = cave(way_out=False)
        window = {"at": [8.0, 0.0], "width": 2.7, "height": 3.4, "depth": 0.0}
        p.plain = [("1:east|2:west", "a", "1", "east", window, "2"), ("1:east|2:west", "b", "2", "west", dict(window, at=[-8.0, 0.0]), "1")]
        f = StoreyField(p, 0)
        widths = mesh.plain_widths(f, p, 0)
        self.assertEqual(sorted(widths), [("1:east|2:west", "a"), ("1:east|2:west", "b")])
        x = p.rooms["1"].centre[0] + p.rooms["1"].half[0]
        ys = np.linspace(p.rooms["1"].centre[1] - 8.0, p.rooms["1"].centre[1] + 8.0, 1601)
        hollow = f(np.full(len(ys), x), ys) < 0
        middle = len(ys) // 2
        lo, hi = middle, middle
        while lo > 0 and hollow[lo - 1]:
            lo -= 1
        while hi < len(ys) - 1 and hollow[hi + 1]:
            hi += 1
        self.assertLess(abs(widths[("1:east|2:west", "a")] - 2.0 * min(ys[hi] - ys[middle], ys[middle] - ys[lo])), 0.25)
        doc = {"sides": {"rows": {"1:east|2:west": {"faces": {"a": {"room": "1", "dir": "east", "window": dict(window)},
                                                              "b": {"room": "2", "dir": "west", "window": dict(window)}}}}}}
        self.assertEqual(way_records.set_shell_windows(doc, widths), 2)
        for name in ("a", "b"):
            self.assertEqual(doc["sides"]["rows"]["1:east|2:west"]["faces"][name]["window"]["width"], widths[("1:east|2:west", name)])

    def test_a_way_into_a_built_room_keeps_the_built_sides_width(self):
        p = R.Place("test", {r.id: r for r in (room(1, 10, 10), room(2, 11, 10, owner="built"))})
        p.stubs.append(("1", R.STEP["east"], "open", "2"))
        p.plain = [("1:east|2:west", "a", "1", "east", {"at": [8.0, 0.0], "width": 2.7}, "2")]
        self.assertEqual(mesh.plain_widths(StoreyField(p, 0), p, 0), {})

    def test_only_faces_with_nothing_in_them_are_plain(self):
        from bake import way_records
        faces = {"a": {"room": "1", "dir": "east", "window": {"at": [8.0, 0.0], "width": 2.7}}}
        doc = {"sides": {"rows": {"k1": {"frame": {"kind": "kit_gate"}, "faces": faces}, "k2": {"leaf": {"kind": "boulder"}, "faces": faces},
                                  "k3": {"frame": {"kind": "none"}, "leaf": {"kind": "none"}, "faces": faces}}}}
        self.assertEqual([row[0] for row in way_records.plain_windows(doc, ["1"])], ["k3"])
        self.assertEqual(len(way_records.framed_windows(doc, ["1"])), 2)
