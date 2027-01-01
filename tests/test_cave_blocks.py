import dataclasses
import itertools
import json
import os
import sys
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import blocks, field, mesh, relief, step  # noqa: E402
from bake.cave_shell import rooms as cave_rooms  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from tests import test_cave_shell_ways  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402

SMOOTH = "The walls and ceiling of this tunnel are perfectly smooth."


def row_of(*owners, **texts):
    rooms = [room(k + 1, 10 + k, 10, owner=owner) for k, owner in enumerate(owners)]
    for r in rooms:
        r.desc = texts.get("r" + r.id, "")
    shell = [r.id for r in rooms if r.shell]
    return place(rooms, list(itertools.pairwise(shell)))


def built(p):
    was = {}

    def keep(f, parts):
        was["f"], was["parts"] = f, parts
        return parts
    with mock.patch.object(blocks, "cut", keep):
        step.storey_parts(StoreyField(p, 0), p, 0)
    return was["f"], was["parts"], blocks.cut(was["f"], was["parts"])


def moved(before, after, name):
    old = {tuple(row) for row in np.rint(before[name][0] * 64).astype(int).tolist()}
    v = after[name][0]
    return v[[tuple(row) not in old for row in np.rint(v * 64).astype(int).tolist()]]


def off_surface(points, parts):
    corner = np.concatenate([parts[name][0][np.asarray(parts[name][2])] for name in blocks.WALLS])
    a, u, w = corner[:, 0], corner[:, 1] - corner[:, 0], corner[:, 2] - corner[:, 0]
    normal = np.cross(u, w)
    size = np.maximum((normal ** 2).sum(axis=1), 1e-12)
    out = []
    for p in points:
        r = p - a
        s, t = (np.cross(r, w) * normal).sum(axis=1) / size, (np.cross(u, r) * normal).sum(axis=1) / size
        on = (s > -0.02) & (t > -0.02) & (s + t < 1.02)
        out.append(np.min(np.where(on, np.abs((r * normal).sum(axis=1)) / np.sqrt(size), np.inf)))
    return np.array(out)


class Blocks(unittest.TestCase):
    def test_natural_and_smooth_rooms_keep_their_mesh(self):
        for p in (row_of("natural", "natural"), row_of("rough", "finished", r1=SMOOTH, r2=SMOOTH)):
            _f, before, after = built(p)
            self.assertIs(after, before)

    def test_a_place_told_plain_keeps_its_mesh(self):
        p = row_of("rough", "rough")
        p.plain_walls = True
        _f, before, after = built(p)
        self.assertIs(after, before)

    def test_moria_is_told_plain_by_the_data_and_goblin_town_is_not(self):
        with open(step.PILOT, encoding="utf-8") as handle:
            pilot = json.load(handle)
        tables = ("rows", "mine", "names", "doors", "forms", "chambers", "art", "spans", "tight", "trunks", "shown", "ceilings", "envelopes", "halls")
        empty = {name: {} for name in tables}
        inputs = {**empty, "pilot": pilot, "bridges": (), "open_land": (), "floor_rows": [], "records": None, "index": None}
        told = {frame: cave_rooms.load_from({**inputs, "frame": frame}).plain_walls for frame in ("space:moria", "space:goblin-town")}
        self.assertEqual(told, {"space:moria": True, "space:goblin-town": False})

    def test_cut_walls_stay_closed_and_go_back_into_the_rock_only(self):
        f, before, after = built(row_of("rough", "rough", "finished"))
        self.assertEqual([len(edges) for edges in mesh.loose_edges(f, after)], [0, 0])
        back = np.concatenate([moved(before, after, name) for name in blocks.WALLS])
        self.assertGreater(len(back), 100)
        inner = [float(np.min(f(parts["walls"][0][:, 0], -parts["walls"][0][:, 2]))) for parts in (before, after)]
        self.assertGreaterEqual(inner[1], inner[0] - 0.05)
        deep = [float(np.mean(f(parts["walls"][0][:, 0], -parts["walls"][0][:, 2]))) for parts in (before, after)]
        self.assertGreater(deep[1], deep[0] + 0.05)

    def test_the_floor_stays(self):
        _f, before, after = built(row_of("rough", "rough"))
        self.assertEqual(set(map(tuple, before["floor"][0].round(4).tolist())), set(map(tuple, after["floor"][0].round(4).tolist())))

    def test_a_sloping_floor_stays_and_its_edge_keeps_the_walls_light(self):
        rooms = [room(k + 1, 10 + k, 10, owner="rough") for k in range(3)]
        rooms[1].floor, rooms[2].floor = 1.5, 3.0
        _f, before, after = built(place(rooms, [("1", "2"), ("2", "3")]))
        self.assertGreater(float(np.ptp(before["floor"][0][:, 1])), 2.0)
        self.assertEqual(set(map(tuple, before["floor"][0].round(4).tolist())), set(map(tuple, after["floor"][0].round(4).tolist())))
        foot = {tuple(row) for row in np.rint(before["floor"][0] * 64).astype(int).tolist()}
        up = []
        for parts in (before, after):
            v, n, _tri = parts["walls"]
            up.append(float(np.mean([m[1] for p, m in zip(np.rint(v * 64).astype(int).tolist(), n.tolist(), strict=True) if tuple(p) in foot])))
        self.assertAlmostEqual(up[0], up[1], delta=0.03)

    def test_a_full_tile_keeps_its_shape_and_loses_only_sharp_edges(self):
        _f, before, whole = built(row_of("rough", "rough"))
        with mock.patch.object(blocks, "fits", side_effect=[False, False, False, True]):
            _f, _before, fewer = built(row_of("rough", "rough"))
        for name in blocks.WALLS:
            self.assertLess(len(fewer[name][0]), len(whole[name][0]))
            self.assertEqual({tuple(p) for p in whole[name][0].round(4).tolist()}, {tuple(p) for p in fewer[name][0].round(4).tolist()})
        with mock.patch.object(blocks, "MOST", 10), self.assertRaises(ValueError):
            built(row_of("rough", "rough"))

    def test_a_smooth_room_beside_a_rough_one_keeps_its_walls(self):
        p = row_of("rough", "rough", "finished", r3=SMOOTH)
        f, before, after = built(p)
        far = np.concatenate([moved(before, after, name) for name in blocks.WALLS])
        apart = f.apart(far[:, 0], -far[:, 2])
        own = [r.id for r in f.members].index("3")
        nearer = apart[own] < np.min(np.delete(apart, own, axis=0), axis=0) - 0.6
        self.assertLess(float(np.max(off_surface(far[nearer], before), initial=0.0)), 0.03)
        self.assertGreater(float(np.max(off_surface(far[apart[own] > 8.0], before))), 0.2)

    def test_a_hidden_ways_patch_is_cut_as_the_tiles_round_it(self):
        cut, seen = blocks.cut, []

        def told(f, parts):
            out = cut(f, parts)
            seen.append(out is not parts)
            return out
        natural = dataclasses.replace(field.FINISHES["natural"], block=0.6)
        some = tuple((way, (5.5, 5.5), False, True) for way in ("up", "down"))
        with mock.patch.dict(field.FINISHES, natural=natural), mock.patch.object(blocks, "cut", told), \
                mock.patch.object(test_cave_shell_ways.Found, "CASES", some):
            test_cave_shell_ways.Found("test_its_patch_meets_the_tiles_all_round").debug()
        self.assertTrue(all(seen))
        self.assertEqual(len(seen), 2 * len(some))

    def test_nothing_goes_into_a_built_room_beside_it(self):
        f, before, after = built(row_of("rough", "rough", "built"))
        self.assertTrue(f.built)
        for name in blocks.WALLS:
            v = moved(before, after, name)
            self.assertFalse(mesh.in_built(f, v[:, 0], -v[:, 2]).any())

    def test_only_the_recesses_of_tool_cut_rock_lose_light(self):
        most = field.FINISHES["finished"].recess
        for p, dark in ((row_of("finished", "finished"), True), (row_of("rough", "rough"), False), (row_of("natural", "natural"), False),
                        (row_of("finished", "finished", r1=SMOOTH, r2=SMOOTH), False)):
            f, _before, parts = built(p)
            v = np.concatenate([parts[name][0] for name in blocks.WALLS])
            lost = blocks.recessed(f, v[:, 0], v[:, 1], -v[:, 2])
            self.assertEqual(bool(lost.any()), dark)
            self.assertLessEqual(float(lost.max()), most + 1e-9)
            if dark:
                self.assertGreater(float(lost.max()), most * 0.8)
                deep = blocks.Blocks(np.stack([v[:, 0], -v[:, 2], v[:, 1]], axis=1)).faces(np.stack([v[:, 0], -v[:, 2], v[:, 1]], axis=1))[1]
                self.assertLess(float(lost[deep < 0.05].max()), most * 0.05)
                x, y = np.array([r.centre for r in f.members]).T
                self.assertFalse(blocks.recessed(f, x, mesh.heights(f, x, y)[1], y).any())
                cap = parts["cap"][0]
                far = f(cap[:, 0], -cap[:, 2]) > blocks.WALL_BACK[1]
                self.assertTrue(far.any())
                self.assertFalse(blocks.recessed(f, cap[far, 0], cap[far, 1], -cap[far, 2]).any())

    def test_thin_rock_shows_no_dark_where_it_has_no_recess(self):
        f, _before, parts = built(row_of("finished", "finished"))
        v = parts["walls"][0]
        with mock.patch.object(blocks, "solid", return_value=np.zeros(1)):
            self.assertFalse(blocks.recessed(f, v[:, 0], v[:, 1], -v[:, 2]).any())

    def test_thin_rock_is_not_broken_through(self):
        def hollow(x, y):
            return np.minimum(np.abs(x - 0.0), np.abs(x - 0.5))
        hollow.built = False
        way = np.array([[1.0, 0.0]])
        self.assertLessEqual(float(blocks.solid(hollow, np.array([0.0]), np.array([0.0]), way)[0]), 0.25)

    def test_new_points_keep_apart_however_many_meet(self):
        made = np.random.default_rng(5).uniform(0.0, 0.6, (400, 3))
        kept = made[blocks.apart(np.array([[0.3, 0.3, 0.3]]), made)]
        far = np.linalg.norm(kept[:, None] - kept[None], axis=2) + np.eye(len(kept))
        self.assertGreater(len(kept), 10)
        self.assertGreaterEqual(float(far.min()), blocks.CLOSE)
        self.assertGreaterEqual(float(np.linalg.norm(kept - 0.3, axis=1).min()), blocks.CLOSE)

    def test_faces_are_the_same_whatever_is_asked_with_them(self):
        at = np.random.default_rng(3).uniform(0.0, 20.0, (400, 3))
        whole = blocks.Blocks(at).faces(at)[1]
        np.testing.assert_allclose(blocks.Blocks(at[:50]).faces(at[:50])[1], whole[:50])


class Faces(unittest.TestCase):
    STEP = 0.1

    def wall(self, bearing):
        along, up = np.meshgrid(np.arange(0.0, 60.0, self.STEP), np.arange(0.0, 5.0, self.STEP), indexing="ij")
        at = np.stack([along.ravel() * np.cos(bearing) + 300.0, along.ravel() * np.sin(bearing) + 100.0, up.ravel()], axis=1)
        return at, along.shape

    def test_most_faces_lean_six_to_twelve_degrees_and_a_few_more(self):
        angles = []
        for bearing in (0.0, 0.8, 1.6, 2.4):
            at, shape = self.wall(bearing)
            face, deep = (row.reshape(shape) for row in relief.Blocks(at).faces(at))
            inside = (face // 2 % 7 == 0) & (deep > 0.0) & (deep < 1.0)
            for axis, by in itertools.product((0, 1), (1, -1)):
                inside &= np.roll(face, by, axis) == face
            rise = np.hypot(*np.gradient(deep * field.FINISHES["rough"].block, self.STEP))
            angles.append(np.degrees(np.arctan(rise[inside])))
        angles = np.concatenate(angles)
        self.assertGreater(np.mean((angles > 5.0) & (angles < 12.5)), 0.7)
        self.assertLess(np.mean(angles > 12.5), 0.15)
        self.assertLess(float(np.percentile(angles, 99)), 19.5)

    def test_a_leaning_face_is_lit_as_a_face_and_none_off_the_lamp(self):
        least = min(relief.WALL_LEAN.most[0], blocks.roofs.LEAN.most[0])
        self.assertLess(np.degrees(np.arccos(blocks.BLUNT[0])), least / 2.0)
        smooth = np.tile([1.0, 0.0, 0.0], (5, 1))
        angle = np.radians([0.0, 8.0, 40.0, 88.0, 130.0])
        flat = np.stack([np.cos(angle), np.sin(angle), np.zeros(5)], axis=1)
        lit = blocks.held_near(flat, smooth)
        np.testing.assert_allclose(lit[:3], flat[:3])
        np.testing.assert_allclose(np.linalg.norm(lit, axis=1), 1.0)
        np.testing.assert_allclose(lit[3:] @ smooth[0], blocks.AWAY)

    def test_one_face_has_one_tone_and_few_differ_much(self):
        at, _shape = self.wall(0.3)
        rock = relief.Blocks(at)
        face, tone = rock.faces(at)[0] // 14 * 2 + rock.faces(at)[0] % 2, rock.tones(at)
        order = np.argsort(face, kind="stable")
        same = np.diff(face[order]) == 0
        np.testing.assert_array_equal(np.diff(tone[order])[same], 0.0)
        self.assertLessEqual(float(np.abs(tone).max()), relief.MINERAL_RARE + 1e-9)
        self.assertLess(np.mean(np.abs(tone) > relief.MINERAL + 1e-9), 0.2)
        part = relief.Blocks(at[:500]).tones(at[:500])
        np.testing.assert_allclose(part, tone[:500])

    def test_only_rock_cut_by_tools_has_tones(self):
        for form, some in (("rough", True), ("natural", False)):
            f, _was, parts = built(row_of(form, form))
            middle = np.concatenate([parts[name][0][np.asarray(parts[name][2]).reshape(-1, 3)].mean(axis=1) for name in (*blocks.WALLS, "ceiling") if name in parts])
            tone = blocks.mineral(f, middle[:, 0], middle[:, 1], -middle[:, 2])
            self.assertEqual(bool((tone != 0.0).any()), some, form)


if __name__ == "__main__":
    unittest.main()
