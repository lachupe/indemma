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
from bake.cave_shell import field as fields, mesh, rooms as R  # noqa: E402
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

    def test_an_opening_to_the_open_sky_is_no_way_seam_but_a_missing_lining_is(self):
        from bake.cave_shell import step, ways
        p = way_cave("up")
        p.way_spots[("1", "up")]["far"], p.open_land = "2", frozenset({"2"})
        found = C.classify(p, 0, C.from_parts(step.built_parts(StoreyField(p, 0), p, 0)))
        self.assertEqual((found["way_seam"], found["way_covered"]), ({}, {}))
        cut = ways.cut_shafts(mesh.build(StoreyField(p, 0)), [ways.up_boxes(p, 0)[0][1]], ways.CEILING_PARTS)
        self.assertEqual(sorted(C.classify(p, 0, C.from_parts(cut))["way_seam"]), ["1"])

    def test_the_open_end_of_a_way_up_is_no_seam_of_the_way_down_beside_it(self):
        """A room with a way down next to its way up to open land (111549): the way up's open end is counted against neither."""
        from bake.cave_shell import step, ways
        from test_cave_shell_ways import cave_of, record
        spots = {("1", "up"): record("up", "ladder", at=(1.5, 3.0)), ("1", "down"): record("down", "hole", at=(-1.5, 3.0))}
        p = cave_of(spots)
        for k, spot in spots.items():
            spot.update(far="9", hidden=False)
        p.open_land = frozenset({"9"})
        ways.seat({0: StoreyField(p, 0)}, p)
        parts = step.built_parts(StoreyField(p, 0), p, 0)
        self.assertIn("sky", parts)
        self.assertEqual(C.way_seams(p, 0, C.from_parts(parts)), {})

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
        from bake.ways import way_records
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
        from bake.ways import way_records
        faces = {"a": {"room": "1", "dir": "east", "window": {"at": [8.0, 0.0], "width": 2.7}}}
        doc = {"sides": {"rows": {"k1": {"frame": {"kind": "kit_gate"}, "faces": faces}, "k2": {"leaf": {"kind": "boulder"}, "faces": faces},
                                  "k3": {"frame": {"kind": "none"}, "leaf": {"kind": "none"}, "faces": faces}}}}
        self.assertEqual([row[0] for row in way_records.plain_windows(doc, ["1"])], ["k3"])
        self.assertEqual(len(way_records.framed_windows(doc, ["1"])), 2)


class SquareDoorOpenings(unittest.TestCase):
    """A door's square opening: its window is marked `upright` (way_records.framed_windows()) and the shell leans no wall to a crown round it
    (field.throats())."""

    def test_only_a_doors_square_opening_is_upright(self):
        from bake.ways import way_records
        faces = {"a": {"room": "1", "dir": "east", "window": {"at": [8.0, 0.0], "width": 1.5}}}
        held = {"leaf": {"kind": "kit"}, "faces": faces}
        for kind, shape, upright in (("door", "square", True), ("door", "arch", False), ("portal", "square", False)):
            doc = {"sides": {"rows": {"k": dict(held, kind=kind, opening={"shape": shape})}}}
            self.assertEqual(bool(way_records.framed_windows(doc, ["1"])[0][2].get("upright")), upright, (kind, shape))

    def test_no_crown_is_leaned_round_an_upright_window(self):
        window = {"at": [8.0, 0.0], "width": 1.5, "height": 3.0}
        for upright, throats in ((False, 1), (True, 0)):
            p = cave(way_out=False)
            own = dict(window, upright=True) if upright else window
            p.windows = [("1", "east", own, "2"), ("2", "west", dict(own, at=[-8.0, 0.0]), "1")]
            self.assertEqual(len(fields.throats(p, 0)), throats, upright)


def side_doc(rows):
    return {"sides": {"rows": rows}}


class Crossings(unittest.TestCase):
    """A way crosses its side at ONE place, the way record's window, and the shell's hollow, its rock round a frame and the census's
    walking line all go through it ("cave system not realising where the exit is")."""

    def test_two_faces_that_stand_apart_give_one_crossing_on_the_shared_side(self):
        tall = R.Room("1", "Tunnel", "TUNNEL", 9.5, 9.5, 1.0, 2.0, 0, 0.0, "", "natural", True)
        rooms = {"1": tall, "2": room(2, 11, 10.5)}
        doc = side_doc({"1:east|2:west": {"faces": {"a": {"room": "1", "dir": "east", "window": {"at": [8.0, -4.0], "width": 2.0}},
                                                    "b": {"room": "2", "dir": "west", "window": {"at": [-8.0, 0.0], "width": 2.0}}}}})
        R.set_crossings(rooms, doc)
        side = R.shared_side(rooms["1"], rooms["2"])
        self.assertEqual(rooms["1"].crossings[(1, 0)], rooms["2"].crossings[(-1, 0)])
        self.assertEqual(rooms["1"].crossings[(1, 0)], ((side[0] + side[2]) / 2, (side[1] + side[3]) / 2))
        self.assertIn(rooms["1"].crossings[(1, 0)], R.walking_path(rooms["1"], rooms["2"]))

    def test_a_built_rooms_window_is_where_the_way_crosses(self):
        rooms = {"1": room(1, 10, 10), "2": R.Room("2", "Hall", "INDOORS", 10.5, 9.5, 1.0, 2.0, 0, 0.0, "", "built", True)}
        doc = side_doc({"1:east|2:west": {"faces": {"a": {"room": "1", "dir": "east", "window": {"at": [8.0, 0.0], "width": 2.0}},
                                                    "b": {"room": "2", "dir": "west", "window": {"at": [-8.0, -2.0], "width": 2.0}}}}})
        R.set_crossings(rooms, doc)
        self.assertEqual(rooms["1"].crossings[(1, 0)], rooms["2"].way_frame.in_plan([-8.0, -2.0]))

    def test_ways_of_built_rooms_alone_are_left_alone(self):
        rooms = {"1": room(1, 10, 10, owner="built"), "2": room(2, 11, 10, owner="built")}
        doc = side_doc({"1:east|2:west": {"faces": {"a": {"room": "1", "dir": "east", "window": {"at": [8.0, 7.5], "width": 2.0}}}}})
        R.set_crossings(rooms, doc)
        self.assertEqual(rooms["1"].crossings, {})

    def off_middle(self, framed):
        p = R.Place("test", {"1": R.Room("1", "Cavern", "CAVERN", 9.5, 9.5, 3.0, 1.0, 0, 0.0, "", "natural", True)})
        window = {"at": [-5.0, 8.0], "width": 1.6, "height": 3.4, "depth": 1.2}
        R.set_crossings(p.rooms, side_doc({"1:north|": {"frame": {"kind": "kit_gate" if framed else "none"},
                                                        "faces": {"a": {"room": "1", "dir": "north", "window": window}}}}))
        p.stubs.append(("1", R.STEP["north"], "open", "99"))
        if framed:
            p.windows = [("1", "north", window, "99")]
        return p

    def test_a_way_out_leaves_where_its_window_stands_not_at_the_sides_middle(self):
        for framed in (False, True):
            p = self.off_middle(framed)
            r = p.rooms["1"]
            at = r.crossings[(0, 1)]
            self.assertEqual(at, r.way_frame.in_plan([-5.0, 8.0]))
            self.assertNotAlmostEqual(at[0], r.centre[0])
            f = StoreyField(p, 0)
            for (x0, y0), (x1, y1) in zip(R.way_leg(r, (0, 1))[:-1], R.way_leg(r, (0, 1))[1:]):
                t = np.linspace(0.0, 1.0, 50)
                self.assertTrue((f(x0 + (x1 - x0) * t, y0 + (y1 - y0) * t) < 0).all(), "the walking line to the window is hollow")
            found = C.classify(p, 0, C.from_parts(mesh.build(f)), exits={"1": [("north", "99")]})
            self.assertEqual(found["way_uncut"], {})
            self.assertEqual(found["exit_uncut"], {})
            self.assertEqual(found["frame_gap"], {})
            if framed:
                self.assertGreater(float(f(np.array([r.centre[0]]), np.array([at[1] - 0.8]))[0]), 0.0,
                                   "the rock closes the side's middle, where no window stands")

    def test_the_census_walks_a_way_at_eye_height_over_its_own_ground(self):
        p = cave(way_out=False)
        p.rooms["2"].floor = -6.0
        found = C.classify(p, 0, view_of(p), exits={"1": [("east", "2")], "2": [("west", "1")]})
        self.assertEqual(found["way_uncut"], {})
        self.assertEqual(found["exit_uncut"], {})

    def test_a_wall_across_the_walking_line_is_still_a_way_uncut(self):
        p = cave(way_out=False)
        v = view_of(p)
        x = p.rooms["1"].centre[0] + 8.0
        y = p.rooms["1"].centre[1]
        wall = quad((x, -2.0, -(y - 4.0)), (x, 6.0, -(y - 4.0)), (x, 6.0, -(y + 4.0)), (x, -2.0, -(y + 4.0)))
        ov, ot = v[C.WALLS]
        v[C.WALLS] = (np.vstack([ov, wall[0]]), np.vstack([ot, wall[1] + len(ov)]))
        self.assertEqual(sorted(C.classify(p, 0, v)["way_uncut"]), ["1"])

    def test_the_shell_moves_a_window_onto_its_crossing(self):
        from bake.ways import way_records
        doc = side_doc({"1:east|2:west": {"faces": {"a": {"room": "1", "dir": "east", "window": {"at": [8.0, -4.0], "width": 2.0}},
                                                    "b": {"room": "2", "dir": "west", "window": {"at": [-8.0, 0.0], "width": 2.0}}}}})
        self.assertEqual(way_records.set_shell_crossings(doc, {("1", "east"): (8.0, 0.0), ("2", "west"): (-8.0, 0.0)}), 1)
        self.assertEqual(doc["sides"]["rows"]["1:east|2:west"]["faces"]["a"]["window"]["at"], [8.0, 0.0])


class NeckOpenings(unittest.TestCase):
    """A neck opens for every way on its line, each as wide as what stands in it: a frame's window, or the shell's own tunnel."""

    def test_a_way_with_nothing_in_it_opens_a_neck_as_wide_as_its_tunnel(self):
        from bake.cave_shell import field
        tall = R.Room("1", "Cavern", "CAVERN", 9.5, 9.5, 1.0, 2.0, 0, 0.0, "", "natural", True)
        p = R.Place("test", {"1": tall, "2": room(2, 11, 10), "3": room(3, 11, 11)})
        p.links.append(("1", "2", "open", R.walking_path(p.rooms["1"], p.rooms["2"])))
        p.links.append(("3", "1", "open", R.walking_path(p.rooms["3"], p.rooms["1"])))
        p.windows = [("1", "east", {"at": [8.0, -4.0], "width": 2.0, "depth": 1.2}, "2")]
        rows = field.necks(p, 0)
        self.assertEqual(len(rows), 1)
        _side, opens, _half = rows[0]
        widths = sorted(round(y1 - y0, 2) for _x0, y0, _x1, y1 in opens)
        self.assertEqual(widths, sorted([2.0, round(2.0 * field.link_radius(p.rooms["3"], p.rooms["1"])[0], 2)]))

    def test_a_necks_top_is_closed(self):
        p = cave(way_out=False)
        window = {"at": [8.0, 0.0], "width": 2.7, "height": 3.4, "depth": 1.2}
        p.windows = [("1", "east", window, "2"), ("2", "west", dict(window, at=[-8.0, 0.0]), "1")]
        self.assertEqual(C.classify(p, 0, view_of(p))["rim_step"], {})

    def test_a_way_down_beside_a_framed_side_leaves_its_wall_standing(self):
        from bake.cave_shell import step, ways
        sys.path.insert(0, os.path.join(ROOT, "tests"))
        from test_cave_shell_ways import cave as one_way
        p = one_way("down", "hole", at=(6.0, 3.0))
        p.rooms["5"] = room(5, 11, 10)
        p.links.append(("1", "5", "open", R.walking_path(p.rooms["1"], p.rooms["5"])))
        window = {"at": [8.0, 0.0], "width": 2.7, "height": 3.4, "depth": 1.2}
        p.windows = [("1", "east", window, "5"), ("5", "west", dict(window, at=[-8.0, 0.0]), "1")]
        ways.seat({0: StoreyField(p, 0)}, p)
        f = StoreyField(p, 0)
        x0, y0, x1, y1 = ways.shaft_boxes(p, 0)[0][1]
        px, py = np.meshgrid(np.linspace(x0, x1, 9), np.linspace(y0, y1, 9))
        self.assertLessEqual(float(np.max(f.neck_rock(px.ravel(), py.ravel()))), 0.0, "the opening stands clear of the neck's rock")
        found = C.classify(p, 0, C.from_parts(step.built_parts(f, p, 0)))
        self.assertEqual((found["frame_gap"], found["way_covered"]), ({}, {}))


class Hollow(unittest.TestCase):
    """What a sight line's end must stand in to end in the cave: its floor (or a way down's opening) under it and a roof over it."""

    def test_a_steep_roof_is_a_roof(self):
        floor = (C.FLOOR, quad((-3, 0.0, -3), (3, 0.0, -3), (3, 0.0, 3), (-3, 0.0, 3)))
        steep = (C.HIGH, quad((-3, 3.0, 3), (3, 3.0, 3), (3, 9.0, 2), (-3, 9.0, 2)))
        self.assertTrue(C.hollow_at(0.0, 2.5, 0.0, view(floor, steep)))
        self.assertFalse(C.hollow_at(0.0, 0.0, 0.0, view(floor, steep)), "no roof over it")

    def test_a_way_downs_opening_is_the_hollows_floor(self):
        from bake.cave_shell import ways
        p = way_cave("down")
        x0, y0, x1, y1 = ways.shaft_boxes(p, 0)[0][1]
        pit = C.over_pit(p, 0)
        self.assertTrue(pit((x0 + x1) / 2.0, -(y0 + y1) / 2.0))
        self.assertFalse(pit(x1 + 3.0, -(y0 + y1) / 2.0))


class BentWays(unittest.TestCase):
    """An exit that leaves its room by another side than the one its far room lies beside is its own opening on the side it names."""

    def test_an_exit_tunnels_to_its_far_room_only_through_the_side_they_share(self):
        a, b = room(1, 10, 10), room(2, 10, 9)
        straight = {"exit_a": True, "dir_a": "south", "exit_b": True, "dir_b": "north"}
        bent = {"exit_a": True, "dir_a": "east", "dir_b": "west"}
        self.assertTrue(R.leaves_by_their_side(a, b, straight))
        self.assertFalse(R.leaves_by_their_side(a, b, bent))
        self.assertTrue(R.leaves_by_their_side(a, room(3, 14, 14), bent), "a far way: the rooms share no side")
