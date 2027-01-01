import itertools
import os
import sys
import unittest
from types import SimpleNamespace
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import brows, mesh, outline, rooms, secrets, step, ways  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.tools import cave_shell_census as C  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402
from tests.test_cave_shell_blocks import way_end  # noqa: E402
from tests.test_cave_throats import OWNERS, ROCK, SPOTS, WINDOW, overhead, wide  # noqa: E402
from tests.test_cave_untangle import turned  # noqa: E402

HIGH, MIDDLE, LOW = 12.0, 8.0, 4.4
WALLS = ("walls", "walls_high")
PERSON = 1.9


def openings(low_ceiling=LOW):
    for kind, window in (("framed", WINDOW), ("bare", None)):
        for owner in OWNERS:
            for x, y in SPOTS:
                high, low = room(1, x, y, owner=owner, ceiling=HIGH), room(2, x, y + 1, owner=owner, ceiling=low_ceiling)
                p = place([high, low], [("1", "2")])
                if window is not None:
                    p.windows = [("1", "north", window, "2"), ("2", "south", dict(window, at=[0.0, -8.0]), "1")]
                f = StoreyField(p, 0)
                yield "%s %s at %s" % (kind, owner, (x, y)), f, mesh.build(f), high.centre[0], high.centre[1] + high.half[1]


def two_lower_rooms(owners=OWNERS, spots=SPOTS):
    """A high room with a lower one on each of two sides that meet at a corner, its bare mouths nearly as wide as the room."""
    for owner in owners:
        for x, y in spots:
            for across, along in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
                lower = [room(2, x, y + along, owner=owner, ceiling=LOW), room(3, x + across, y, owner=owner, ceiling=LOW)]
                p = place([room(1, x, y, owner=owner, ceiling=HIGH)] + lower, [("1", "2"), ("1", "3")])
                yield "%s at %s, lower %s" % (owner, (x, y), (across, along)), StoreyField(p, 0)


def beside_a_kept_way(p, window, down_from, off, size):
    """The place `p` of rooms 1 and 2 with the opening of a kept way down cut into the rock beside the level way between them."""
    toward = 1.0 if down_from == "1" else -1.0
    end = way_end("down", size / 2.0, at=[off[0], off[1] * toward])
    rooms.spot_ways(p, {"schema": 1, "ends": {down_from: {"down": end}}}, set())
    p.way_spots[(down_from, "down")]["stays"] = True
    p.vertical.append((down_from, "down", "98", "hole"))
    if window is not None:
        p.windows = [("1", "north", window, "2"), ("2", "south", dict(window, at=[0.0, -8.0]), "1")]
    ways.seat({0: StoreyField(p, 0)}, p)
    return StoreyField(p, 0)


def round_a_pillar():
    """A high and a low room with two openings between them, the level way and the hollow a kept way's opening cuts beside it."""
    spots = [(WINDOW, down_from, off, size) for down_from in "12" for off, size in (((6.0, 7.0), 2.0), ((6.5, 7.0), 1.0), ((7.0, 8.0), 2.0))]
    for owner in ("rough", "finished"):
        for window, down_from, off, size in spots + ([(None, "2", (6.5, 6.0), 1.0)] if owner == "finished" else []):
            p = place([room(1, 10, 10, owner=owner, ceiling=HIGH), room(2, 10, 11, owner=owner, ceiling=LOW)], [("1", "2")])
            said = "%s %s, kept way of %s at %s" % ("bare" if window is None else "framed", owner, down_from, off)
            yield said, beside_a_kept_way(p, window, down_from, off, size)


def brows_of(f):
    """(the storey's cuts, its brows, the points of the plan mesh the brows stand on)."""
    _x, _y, _hollow, pts, tri, _cells, rings, loops, _grid = mesh.plan_of(f)
    mouths = mesh.mouths_of(f, pts, tri, rings, loops)
    return mouths.cuts, mouths.laid, mouths.pts


def pillars_at(f, cut):
    """How many pillars of the drawn rock, loops of their own in the plan's outline, stand on the line of a `cut`'s mouth."""
    _x, _y, _hollow, pts, _tri, _cells, rings, _loops, _grid = mesh.plan_of(f)
    deep = [cut.seen(*pts[ring].T)[0] for ring in sorted(rings, key=lambda ring: np.ptp(pts[ring], axis=0).max())[:-1]]
    return sum(bool(d.min() < cut.deep - brows.SCAN < d.max()) for d in deep)


def meet(a, b):
    """Whether two lines of points share a point or cross."""
    return any(brows.crossed(p, q, b[:-1], b[1:]).any() for p, q in itertools.pairwise(a))


def wall_from(parts, x, line, height, reach=6.0):
    start = (x, height, -(line - reach))
    for deep in np.arange(0.1, 2.0 * reach, 0.1):
        stop = (x, height, -(line - reach + deep))
        if any(len(parts[name][2]) and C.segment_hits(start, stop, parts[name][0], parts[name][2]).any() for name in WALLS):
            return reach - deep
    return -reach


def clear(parts, x, y):
    tri = np.concatenate([parts[name][0][parts[name][2]] for name in ROCK if len(parts[name][2])])
    a, b, c = (tri[:, k][:, [0, 2]] for k in range(3))
    at = np.array([[x, -y]])

    def twice(u, v):
        return u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0]

    whole = twice(b - a, c - a)
    level = np.abs(whole) > 1e-9
    whole = np.where(level, whole, 1.0)
    to_b, to_c = twice(at - a, c - a) / whole, twice(b - a, at - a) / whole
    over = level & (to_b >= 0.0) & (to_c >= 0.0) & (to_b + to_c <= 1.0)
    heights = (tri[:, 0, 1] + to_b * (tri[:, 1, 1] - tri[:, 0, 1]) + to_c * (tri[:, 2, 1] - tri[:, 0, 1]))[over]
    return float(np.min(heights[heights > 0.5], initial=HIGH))


def bare_neck(wall, lean, wide, half, corner=(0.0, 0.0), turns=0):
    """outline.cells() of a room `half` to either side whose far wall runs at y `wall`, `lean` further with every unit along it, and of a
    straight bare neck `wide` to either side that leaves through it: turned by `turns` quarters, its lowest grid point at `corner`."""
    x, y = np.meshgrid(np.arange(0.0, 15.0), np.arange(0.0, 11.0))
    solid = np.rot90(np.minimum(np.maximum(y - wall - lean * (x - 7.0), np.abs(x - 7.0) - half), np.abs(x - 7.0) - wide), turns)
    return outline.cells(corner[0] + np.arange(solid.shape[1]), corner[1] + np.arange(solid.shape[0]), solid)


def seen_pairs(pts, loops, reach):
    """[(start, end)] of the outline's points up to `reach` apart with nothing but hollow on the straight line between them, no third
    point of the outline either."""
    rim, after = np.concatenate(loops), np.concatenate([np.roll(loop, -1) for loop in loops])
    for start in rim:
        for end in rim[np.hypot(*(pts[rim] - pts[start]).T) < reach]:
            others = (rim != start) & (rim != end) & (after != start) & (after != end)
            next_to = ((rim == start) & (after == end)) | ((rim == end) & (after == start))
            inside = 0
            middle = (pts[start] + pts[end]) / 2.0
            for u, v in zip(pts[rim], pts[after], strict=True):
                if (u[1] > middle[1]) != (v[1] > middle[1]):
                    inside += int(middle[0] < u[0] + (middle[1] - u[1]) * (v[0] - u[0]) / (v[1] - u[1]))
            way = pts[end] - pts[start]
            ahead, beside = (pts[rim] - pts[start]) @ way, (pts[rim] - pts[start]) @ np.array([-way[1], way[0]])
            on_it = (np.abs(beside) < 1e-9) & (ahead > 0.0) & (ahead < way @ way)
            if start != end and not on_it.any() and not next_to.any() and inside % 2 and not brows.crossed(pts[start], pts[end], pts[rim[others]], pts[after[others]]).any():
                yield int(start), int(end)


def area(pts, tri):
    a, b, c = (pts[tri[:, k]] for k in range(3))
    return ((b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (b[:, 1] - a[:, 1]) * (c[:, 0] - a[:, 0])) / 2.0


class Brows(unittest.TestCase):
    def test_the_rooms_wall_goes_on_over_a_lower_passage(self):
        for said, _f, parts, x, line in openings():
            start = overhead(parts, x, line)
            self.assertLess(start, HIGH - 2.0, said)
            for off in (-0.6, 0.0, 0.6):
                for height in start + (HIGH - start) * np.array([0.4, 0.6, 0.8]):
                    self.assertGreater(wall_from(parts, x + off, line, height), 0.2, "%s: open at %s, %s" % (said, off, height))

    def test_no_brow_hangs_upside_down_from_a_frame_to_a_taller_room_across(self):
        built, turned_over = 0, []
        for owner in OWNERS:
            for x, y in SPOTS:
                p = place([room(1, x, y, owner=owner, ceiling=5.6), room(2, x, y + 1, owner=owner, ceiling=18.0)], [("1", "2")])
                p.windows = [("1", "north", WINDOW, "2"), ("2", "south", dict(WINDOW, at=[0.0, -8.0]), "1")]
                f = StoreyField(p, 0)
                *_grid, pts, tri, _cells, rings, loops, coarse = mesh.plan_of(f)
                mouths = mesh.mouths_of(f, pts, tri, rings, loops)
                for foot, head in mesh.walls(f, loops, [ring < coarse for ring in rings], mesh.SEED, mouths)[-1]:
                    built += 1
                    if (head[:, 1] - foot[:, 1]).min() < -0.02:
                        turned_over.append((owner, x, y, round(float((head[:, 1] - foot[:, 1]).min()), 2)))
        self.assertGreater(built, 0)
        self.assertEqual(turned_over, [])

    def test_a_person_passes_under_the_wall(self):
        for said, _f, parts, x, line in openings():
            self.assertGreater(wide(parts, x, line, PERSON), 1.2, said)
            for d in np.arange(-3.0, 3.1, 0.5):
                self.assertGreater(overhead(parts, x, line + d), 2.6, "%s: low at %s" % (said, d))

    def test_the_wall_over_a_passage_is_joined_to_the_rock_around_it(self):
        for said, f, parts, _x, _line in openings():
            loose, folded = mesh.loose_edges(f, parts)
            self.assertEqual((len(loose), len(folded)), (0, 0), said)

    def test_a_passage_is_as_high_as_the_lower_of_the_lower_room_and_no_brow(self):
        for low in (LOW, MIDDLE):
            for said, f, parts, x, line in openings(low):
                with mock.patch.object(brows, "cuts", return_value=[]):
                    plain = mesh.build(StoreyField(f.place, 0))
                for d in np.arange(-3.0, 3.1, 0.5):
                    for off in (-0.8, -0.4, 0.0, 0.4, 0.8):
                        without = min(clear(plain, x + off, line + d + by) for by in (-0.25, 0.0, 0.25))
                        mine = clear(parts, x + off, line + d)
                        at = "%s, room of %s: %.2f, without a brow %.2f at %s, %s" % (said, low, mine, without, off, d)
                        self.assertGreater(mine, min(without, low) - 0.1, at)

    def test_a_bare_passage_is_no_higher_than_the_lower_rooms_own_ceiling_on_either_side_of_its_crossing(self):
        """Over the whole way through, but for the lumps of the rock (a natural cave's are the largest)."""
        for said, _f, parts, x, line in openings():
            if said.startswith("bare"):
                lumps = 1.5 if "natural" in said else 0.5
                for d in np.arange(-1.5, 3.1, 0.25):
                    for off in (-2.0, -0.4, 0.0, 0.4, 2.0):
                        self.assertLess(clear(parts, x + off, line + d), LOW + lumps, "%s at %s, %s" % (said, off, d))

    def test_the_roof_beside_a_brow_gives_way_and_turns_no_cell_over(self):
        for said, _f, parts, _x, _line in openings():
            self.assertEqual(turned(parts["ceiling"]), 0, said)

    def test_the_rock_across_a_ways_end_does_not_press_its_arch_down(self):
        """A framed way out to a room on no storey here ends in rock: its arch is as high at its outer end as at its inner one."""
        for owner in OWNERS:
            for x, y in SPOTS:
                p = place([room(1, x, y, owner=owner, ceiling=HIGH)])
                p.stubs.append(("1", (0, 1), "open", "9"))
                p.windows = [("1", "north", WINDOW, "9")]
                r, parts = p.rooms["1"], mesh.build(StoreyField(p, 0))
                line = r.centre[1] + r.half[1]
                for off in (-1.0, -0.6, 0.6, 1.0):
                    inner, outer = (clear(parts, r.centre[0] + off, line + d) for d in (-0.25, 0.25))
                    self.assertGreater(outer, inner - 0.1, "%s at %s, %s: %.2f, %.2f" % (owner, (x, y), off, inner, outer))

    def test_a_passages_arch_ends_at_its_crossing_and_does_not_press_the_room_past_it(self):
        along = np.linspace(-0.95, 0.95, 9)
        for said, f, _parts, _x, _line in openings():
            if said.startswith("framed"):
                for k, cut in enumerate(mesh.brow_cuts(f)):
                    side = np.where(along < 0.0, -cut.lo, cut.hi) * along
                    for d, pressed in ((cut.deep / 2.0, True), (-1.0, False), (-3.0, False)):
                        px, py = cut.at(np.full(9, d), side)
                        ce = mesh.rounded(f, px, py, np.zeros(9), np.full(9, LOW), np.full(9, k))
                        self.assertEqual(bool((ce < LOW).any()), pressed, "%s, %s from the crossing" % (said, d))

    def test_the_floor_under_a_brow_lies_where_it_lies_without_one(self):
        for said, f, parts, _x, _line in openings():
            with mock.patch.object(brows, "cuts", return_value=[]):
                plain = mesh.build(StoreyField(f.place, 0))
            self.assertTrue(np.array_equal(np.unique(parts["floor"][0], axis=0), np.unique(plain["floor"][0], axis=0)), said)

    def test_a_line_cut_through_the_plan_is_edges_of_its_mesh_from_end_to_end(self):
        necks = ((5.15, 0.0, 3.0, 9.0), (5.1, 0.0, 2.2, 3.1), (5.85, 0.02, 2.85, 4.1))
        for (wall, lean, reach, half), turns in itertools.product(necks, range(4)):
            pts, tri, _cells, loops = bare_neck(wall, lean, reach, half, (5200.0, 5200.0), turns)
            fixed = np.isin(np.arange(len(pts)), np.concatenate(loops))
            for ends in seen_pairs(pts, loops, 8.0):
                said = "wall at %s leaning %s, neck %s, room %s, turned %s, from %s to %s" % (wall, lean, reach, half, turns, *pts[list(ends)].tolist())
                cut_pts, cut_tri, _parents, chain = outline.slit(pts, tri, *ends, fixed)
                edges = brows.edges_of(cut_tri)[0]
                shared = [int((edges == piece).all(axis=1).sum()) for piece in np.sort(np.stack([chain[:-1], chain[1:]], axis=1), axis=1)]
                self.assertEqual(shared, [2] * len(shared), said)
                self.assertGreater(area(cut_pts, cut_tri).min(), 0.0, said)
                self.assertAlmostEqual(area(cut_pts, cut_tri).sum(), area(pts, tri).sum(), 6, said)

    def test_every_mouth_has_its_brow_where_two_meet_at_a_rooms_corner(self):
        for said, f in itertools.chain(two_lower_rooms(), two_lower_rooms(("natural",), ((12, 13), (15, 9), (17, 13)))):
            cuts, laid, pts = brows_of(f)
            self.assertEqual(sorted(cut.other for cut in cuts if cut.room == 0), [1, 2], said)
            self.assertEqual([brow.cut for brow in laid], list(range(len(cuts))), said)
            for k, brow in enumerate(laid):
                for other in laid[:k]:
                    self.assertFalse(meet(pts[brow.chain], pts[other.chain]), said)
            self.assertEqual([len(edges) for edges in mesh.loose_edges(f, mesh.build(f))], [0, 0], said)

    def test_a_wide_mouth_is_laid_after_the_narrow_ones_it_would_close_off(self):
        p = place([room(1, 10, 10, owner="rough", ceiling=HIGH), room(2, 10, 11, owner="rough", ceiling=LOW)], [("1", "2")])
        f = beside_a_kept_way(p, WINDOW, "2", (5.5, 5.0), 2.0)
        cuts, laid, _pts = brows_of(f)
        self.assertEqual([brow.cut for brow in laid], list(range(len(cuts))))
        self.assertEqual([cut.room for cut in cuts], [0, 0, 1])
        self.assertGreater(cuts[2].hi - cuts[2].lo, 2.0 * max(cut.hi - cut.lo for cut in cuts[:2]))
        self.assertEqual([len(edges) for edges in mesh.loose_edges(f, mesh.build(f))], [0, 0])

    def test_a_bare_mouth_whose_hollow_runs_on_lies_at_the_neck_behind_it(self):
        """The neck may reach past the room's side. A framed mouth lies at its band, and a way open to a side all along has none."""
        high, low = room(1, 10, 10, ceiling=HIGH), room(2, 11, 10, ceiling=LOW)
        side, middle = high.centre[0] + high.half[0], high.centre[1]
        crown = ((side - 0.3, middle - 1.0, side + 0.3, middle + 1.0), LOW)
        rows = ((6.0, 3.0, 0.0, None, 5.0), (2.0, 3.0, 0.0, None, 2.0), (2.0, 10.0, 0.0, None, 2.0), (4.0, 3.0, 2.0, None, 2.0),
                (2.0, 3.0, 0.0, crown, None), (-9.0, 3.0, 0.0, None, None))
        for neck, reach, flare, framed, found in rows:

            def distance(px, py, _cut, neck=neck, reach=reach, flare=flare):
                deep, along = side - np.asarray(px), np.asarray(py) - middle
                wider = flare * np.maximum(deep - 2.0, 0.0)
                return np.minimum(neck - deep, np.maximum(along - reach - wider, -3.0 - along - wider))

            f = SimpleNamespace(members=[high, low], distance=distance, grid=lambda: (np.array([side]), np.array([middle])),
                                place=SimpleNamespace(way_spots={}, rooms={}, hidden_passages={}), storey=0, kept=lambda _name, make: make())
            cut = brows.Cut(room=0, other=1, step=(1, 0), x=side, y=middle, deep=5.0, lo=0.0, hi=0.0, crown=framed)
            mouth = brows.open_between(f, cut, high.half[1])
            said = "a neck from %.1f, %.1f to one side, %.1f wider a unit, %s" % (neck, reach, flare, "framed" if framed else "bare")
            self.assertEqual(mouth is None, found is None, said)
            if mouth is not None:
                np.testing.assert_allclose((mouth.deep, mouth.lo, mouth.hi), (found, -3.0, reach), atol=2.0 * brows.SCAN, err_msg=said)

    def test_a_brow_ends_at_the_high_rooms_roof_where_the_wall_there_leans_over_the_room_beside(self):
        beside = 0
        for said, f in two_lower_rooms(("natural",), ((12, 13), (14, 18), (17, 13))):
            with mock.patch.object(mesh, "walls", wraps=mesh.walls) as walls:
                mesh.build(f)
            mouths = walls.call_args.args[4]
            for brow, (_foot, head) in zip(mouths.laid, mesh.walls(*walls.call_args.args)[-1], strict=True):
                ends = mouths.soft[brow.chain[[0, -1]]]
                beside += int((mesh.own_cell(f, *ends.T) != mouths.cuts[brow.cut].room).sum())
                self.assertGreater(head[[0, -1], 1].min(), (LOW + HIGH) / 2.0, said)
        self.assertGreater(beside, 0)

    def test_every_mouth_has_its_brow_where_two_openings_run_round_a_pillar(self):
        mouths = set()
        for said, f in round_a_pillar():
            cuts, laid, _pts = brows_of(f)
            self.assertEqual([brow.cut for brow in laid], list(range(len(cuts))), said)
            self.assertEqual([len(edges) for edges in mesh.loose_edges(f, mesh.build(f))], [0, 0], said)
            own = [cut for cut in cuts if cut.room == 0]
            self.assertEqual(len(own), 1 + pillars_at(f, own[0]), said)
            mouths.add(len(own))
        self.assertEqual(mouths, {1, 2})

    def test_every_mouth_has_its_brow_wherever_a_kept_way_leaves_the_rock_thin_beside_it(self):
        for owner, down_from, window in itertools.product(("rough", "natural"), "12", (WINDOW, None)):
            for off in itertools.product(np.arange(5.0, 7.1, 0.5), np.arange(5.0, 6.6, 0.5)):
                p = place([room(1, 10, 10, owner=owner, ceiling=HIGH), room(2, 10, 11, owner=owner, ceiling=LOW)], [("1", "2")])
                f = beside_a_kept_way(p, window, down_from, off, 2.0)
                cuts, laid, _pts = brows_of(f)
                said = "%s %s, kept way of %s at %s, %s" % ("framed" if window else "bare", owner, down_from, *off)
                self.assertEqual([brow.cut for brow in laid], list(range(len(cuts))), said)
                self.assertTrue(any(cut.room == 0 for cut in cuts), said)

    def test_a_bay_in_the_passages_wall_beside_a_mouth_is_no_second_mouth(self):
        high, low = room(1, 10, 10, ceiling=HIGH), room(2, 11, 10, ceiling=LOW)
        side, middle = high.centre[0] + high.half[0], high.centre[1]
        cut = brows.Cut(room=0, other=1, step=(1, 0), x=side, y=middle, deep=2.0, lo=-2.0, hi=2.0, crown=None)
        for bay, mouths in ((2.4, 0), (20.0, 1)):

            def distance(px, py, _cut, bay=bay):
                deep, along = side - np.asarray(px), np.asarray(py) - middle
                hollow = (np.abs(along) < 2.0) | (deep < 0.0) | (deep > 4.0) | ((along > 3.0) & (along < 5.0) & (deep < bay))
                return np.where(hollow, -1.0, 1.0)

            f = SimpleNamespace(members=[high, low], distance=distance, grid=lambda: (np.array([side]), np.array([middle])))
            self.assertEqual(len(brows.beside(f, cut, high.half[1])), mouths, "a hollow %.1f deep" % bay)

    def test_a_roof_is_not_brought_down_over_a_mouth_without_its_brow(self):
        f = StoreyField(place([room(1, 10, 10, ceiling=HIGH), room(2, 10, 11, ceiling=LOW)], [("1", "2")]), 0)
        with mock.patch.object(brows, "ends_of", return_value=None), self.assertRaisesRegex(ValueError, "mouth of 1 to 2"):
            mesh.build(f)

    def test_a_hidden_way_has_no_brow_though_its_rock_stands_open(self):
        for owner in OWNERS:
            p = place([room(1, 10, 10, owner=owner, ceiling=HIGH), room(2, 10, 11, owner=owner, ceiling=LOW)], [])
            p.secrets += [("1", rooms.STEP["north"], "north", "2"), ("2", rooms.STEP["south"], "south", "1")]
            f = beside_a_kept_way(p, None, "2", (0.0, 7.0), 2.0)
            line = p.rooms["1"].centre[1] + p.rooms["1"].half[1]
            along = np.arange(line - 2.0, line + 2.0, 0.1)
            self.assertLess(f.distance(np.full(len(along), p.rooms["1"].centre[0]), along, False).max(), 0.0, owner)
            self.assertEqual(mesh.brow_cuts(f), [], owner)

    def test_the_rooms_own_roof_clears_a_built_rooms_doorway_as_the_roof_that_is_built_does(self):
        for owner, low_ceiling, floor in (("natural", 3.0, 0.0), ("natural", 3.0, 1.5), ("natural", LOW, 1.5)):
            built = room(3, 11, 11, name="Hewn Halls", owner="built")
            built.floor = floor
            caves = [room(1, 10, 10, owner=owner, ceiling=HIGH), room(2, 10, 11, owner=owner, ceiling=low_ceiling)]
            p = place([*caves, built], [("1", "2")])
            p.stubs.append(("2", rooms.STEP["east"], "open", "3"))
            f = StoreyField(p, 0)
            said = "%s, %.1f high, the built room's floor at %.1f" % (owner, low_ceiling, floor)
            self.assertTrue(f.lofts, said)
            for (x0, y0, x1, y1), _least in f.lofts:
                along = np.linspace(y0 + 0.3, y1 - 0.3, 9)
                across = np.full(len(along), (x0 + x1) / 2.0)
                np.testing.assert_allclose(mesh.unparted(f, across, along)[1], mesh.heights(f, across, along)[1], atol=0.05, err_msg=said)

    def test_a_mouth_beside_a_way_into_a_built_room_has_its_brow(self):
        for owner in OWNERS:
            built = room(3, 11, 10, name="Hewn Halls", owner="built")
            p = place([room(1, 10, 10, owner=owner, ceiling=HIGH), room(2, 10, 11, owner=owner, ceiling=LOW), built], [("1", "2")])
            p.stubs.append(("1", rooms.STEP["east"], "open", "3"))
            f = StoreyField(p, 0)
            self.assertEqual(len(mesh.brow_cuts(f)), 1, owner)
            self.assertEqual([len(edges) for edges in mesh.loose_edges(f, mesh.build(f))], [0, 0], owner)

    def test_a_window_past_a_passage_is_built(self):
        for x, y in SPOTS:
            p = place([room(1, x, y, ceiling=HIGH), room(2, x, y + 1, ceiling=LOW)], [("1", "2")])
            high = p.rooms["1"]
            line = high.centre[1] + high.half[1]
            for end in np.arange(-9.0, 3.1, 0.5):
                box = (high.centre[0] - 8.0, line - 18.0, high.centre[0] + 8.0, line + end)
                f = StoreyField(p, 0, window=box)
                loose, folded = mesh.loose_edges(f, mesh.build(f))
                xs, ys = f.grid()
                inside = [(px, py) for px, py in loose[:, [0, 2]] * (1.0, -1.0) if xs[1] < px < xs[-2] and ys[1] < py < ys[-2]] if len(loose) else []
                self.assertEqual((inside, len(folded)), ([], 0), "%s: window's end %s" % ((x, y), end))

    def test_no_wall_hangs_in_a_way_up_beside_the_mouth(self):
        for owner in OWNERS:
            for off in (6.6, 7.0, 7.4):
                high, low = room(1, 10, 10, owner=owner, ceiling=HIGH), room(2, 10, 11, owner=owner, ceiling=LOW)
                p = place([high, low], [("1", "2")])
                rooms.spot_ways(p, {"schema": 1, "ends": {"1": {"up": way_end("up", 1.0, at=[1.0, off])}}}, set())
                p.way_spots[("1", "up")]["stays"] = True
                p.vertical.append(("1", "up", "98", "stairs"))
                ways.seat({0: StoreyField(p, 0)}, p)
                f = StoreyField(p, 0)
                x0, y0, x1, y1 = ways.up_boxes(p, 0)[0][1]
                cuts, laid, pts = brows_of(f)
                for brow in laid:
                    x, y = pts[brow.chain].T
                    self.assertFalse(((x > x0) & (x < x1) & (y > y0) & (y < y1)).any(), (owner, off))
                self.assertEqual([len(edges) for edges in mesh.loose_edges(f, step.built_parts(f, p, 0))], [0, 0], (owner, off))

    def test_a_hidden_way_up_beside_the_mouth_has_one_roof_in_the_tiles_and_in_its_patch(self):
        found = 0
        for owner in OWNERS:
            for off in ((1.0, 5.0), (1.0, 7.4), (4.5, 6.0), (4.5, 7.0), (1.0, -6.0)):
                high, low = room(1, 10, 10, owner=owner, ceiling=HIGH), room(2, 10, 11, owner=owner, ceiling=LOW)
                p = place([high, low], [("1", "2")])
                rooms.spot_ways(p, {"schema": 1, "ends": {"1": {"up": way_end("up", 1.0, at=list(off))}}}, {("1", "up")})
                p.way_spots[("1", "up")]["stays"] = True
                p.vertical.append(("1", "up", "98", "stairs"))
                ways.seat({0: StoreyField(p, 0)}, p)
                self.assertTrue(p.way_spots[("1", "up")]["hidden"])
                main = StoreyField(p, 0)
                f = secrets.field_with(p, (("1", "up"),), main)[0]
                key = lambda cut: (cut.step, *(round(float(v), 3) for v in (cut.x, cut.y, cut.deep, cut.lo, cut.hi)))
                self.assertEqual({key(cut) for cut in mesh.brow_cuts(f)}, {key(cut) for cut in mesh.brow_cuts(main) if brows.on_grid(f, cut)}, (owner, off))
                self.assertEqual([len(edges) for edges in mesh.loose_edges(f, step.built_parts(f, f.place, 0))], [0, 0], (owner, off))
                found += len(mesh.brow_cuts(main))
        self.assertGreater(found, 0, "no way stands clear of the brow")

    def test_a_hollow_wider_than_the_room_is_no_mouth_of_it(self):
        high, low = room(1, 10, 10, ceiling=HIGH), room(2, 11, 10, ceiling=LOW)
        side, middle = high.centre[0] + high.half[0], high.centre[1]
        for reach, found in ((7.0, True), (9.0, False)):

            def distance(px, py, _cut, reach=reach):
                return np.abs(np.asarray(py) - middle) - reach + 0.0 * np.asarray(px)

            f = SimpleNamespace(members=[high, low], distance=distance, grid=lambda: (np.array([side]), np.array([middle])))
            cut = brows.Cut(room=0, other=1, step=(1, 0), x=side, y=middle, deep=5.0, lo=0.0, hi=0.0, crown=None)
            self.assertEqual(brows.closed(f, cut, high.half[1]) is not None, found, reach)

    def test_a_brow_never_runs_through_the_rock(self):
        """An outline bent like a hook: the straight line between its two tips crosses no wall and lies in the rock."""
        pts = np.array([(0.0, 0.0), (10.0, 0.0), (10.0, 6.0), (8.0, 6.0), (8.0, 2.0), (2.0, 2.0), (2.0, 6.0), (0.0, 6.0)])
        ring = np.arange(len(pts))
        rim = np.stack([ring, np.roll(ring, -1)], axis=1)
        self.assertFalse(brows.hollow_at((pts[3] + pts[6]) / 2.0, pts, rim))
        self.assertTrue(brows.hollow_at((pts[1] + pts[5]) / 2.0, pts, rim))
        cut = brows.Cut(room=0, other=1, step=(0, 1), x=5.0, y=7.0, deep=1.0, lo=-3.0, hi=3.0, crown=None)
        ends = brows.ends_of(cut, pts, [ring], [])
        self.assertTrue(ends is None or brows.hollow_at((pts[ends[0]] + pts[ends[1]]) / 2.0, pts, rim), ends)


if __name__ == "__main__":
    unittest.main()
