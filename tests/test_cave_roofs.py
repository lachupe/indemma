import dataclasses
import os
import sys
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import blocks, mesh, relief, roofs, space, step, tone  # noqa: E402
from bake.cave_shell import field as fields  # noqa: E402
from bake.cave_shell import rooms as rooms_of  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from tests.test_cave_blocks import SMOOTH, row_of  # noqa: E402
from tests.test_cave_shell import place, room  # noqa: E402

WALLS_ONLY = "The walls of this tunnel are perfectly smooth."
DOOR = 3.65


def shell(p):
    was = {}

    def keep(f, parts):
        was["f"] = f
        return blocks_cut(f, parts)
    blocks_cut = blocks.cut
    with mock.patch.object(blocks, "cut", keep):
        parts = step.storey_parts(StoreyField(p, 0), p, 0)
    return was["f"], parts


def flat_shell(p):
    with mock.patch.object(roofs, "rise", lambda f, px, py, F, roof, limit, floor=None: np.zeros(np.shape(px))):
        return shell(p)


def by_a_built_room():
    rooms = [room(k + 1, 10 + k, 10, owner=owner) for k, owner in enumerate(("rough", "rough", "built"))]
    p = place(rooms, [("1", "2")])
    p.stubs.append(("2", rooms_of.STEP["east"], "open", "3"))
    return p


def spots(f, inside=0.0, step_by=0.5):
    x0, y0 = np.min([np.subtract(r.centre, r.half) for r in f.members], axis=0)
    x1, y1 = np.max([np.add(r.centre, r.half) for r in f.members], axis=0)
    x, y = (axis.ravel() for axis in np.meshgrid(np.arange(x0, x1, step_by), np.arange(y0, y1, step_by)))
    held = f(x, y) < -inside
    return x[held], y[held]


def same(one, other):
    return all(one[name][0].shape == other[name][0].shape and np.allclose(one[name][0], other[name][0]) for name in one)


class Roofs(unittest.TestCase):
    def test_natural_rock_a_smooth_ceiling_and_a_place_told_plain_keep_their_roof(self):
        told = row_of("rough", "rough")
        told.plain_walls = True
        for p in (row_of("natural", "natural"), row_of("rough", "finished", r1=SMOOTH, r2=SMOOTH), told):
            f, parts = shell(p)
            self.assertFalse(mesh.risen(f, *spots(f)).any())
            self.assertTrue(same(parts, flat_shell(p)[1]))

    def test_smooth_walls_alone_leave_the_roof_cut(self):
        p = row_of("rough", "rough", r1=WALLS_ONLY, r2=WALLS_ONLY)
        f, parts = shell(p)
        _f, flat = flat_shell(p)
        self.assertGreater(float(np.ptp(mesh.risen(f, *spots(f, 0.5)))), 0.5)
        self.assertGreater(len(parts["ceiling"][2]), len(flat["ceiling"][2]))
        self.assertTrue(same({"walls": parts["walls"], "floor": parts["floor"]}, {"walls": flat["walls"], "floor": flat["floor"]}))

    def test_a_cut_roof_is_whole_and_climbs_unevenly_to_its_crown(self):
        for owner, least in (("rough", 0.8), ("finished", 0.4)):
            f, parts = shell(row_of(owner, owner, owner))
            self.assertEqual([len(edges) for edges in mesh.loose_edges(f, parts)], [0, 0])
            x, y = spots(f, 1.0)
            up, deep = mesh.risen(f, x, y), -f(x, y)
            self.assertGreater(float(up.max()), least)
            self.assertGreaterEqual(float(up.min()), 0.0)
            self.assertGreater(float(up[deep > 3.0].mean()), float(up[deep < 1.5].mean()) + 0.1)
            self.assertGreater(float(np.std(up[deep > 3.0])), 0.05)

    def test_no_triangle_of_a_ceiling_is_turned_over(self):
        for owners in (("rough", "rough"), ("finished", "rough", "finished"), ("rough",) * 5):
            _f, parts = shell(row_of(*owners))
            v, _n, tri = parts["ceiling"]
            up = -np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])[:, 1]
            self.assertLess(float(up.max()), 1e-3, owners)

    def test_moves_that_turn_a_triangle_over_are_taken_back(self):
        at = np.array([[0.0, 0.0, 3.0], [1.0, 0.0, 3.0], [0.0, 1.0, 3.0], [1.0, 1.0, 3.0]])
        tri = np.array([[0, 1, 2], [1, 3, 2]])
        move = np.array([[0.1, 0.0], [0.0, 0.0], [0.0, 0.0], [-0.9, -0.9]])
        kept = blocks.unturned(at, tri, move)
        np.testing.assert_allclose(kept, [[0.1, 0.0], [0.0, 0.0], [0.0, 0.0], [0.0, 0.0]])

    def test_the_drawn_ceiling_stands_where_the_roof_is_read(self):
        f, parts = shell(row_of("rough", "rough"))
        v = parts["ceiling"][0]
        x, y = v[:, 0], -v[:, 2]
        deep = f(x, y) < -1.5
        read = mesh.roof_field(f, x, y, f(x, y), mesh.heights(f, x, y)[1], mesh.seed_of(f))
        self.assertLess(float(np.percentile(np.abs(v[deep, 1] - read[deep]), 95)), 0.15)

    def test_a_low_room_stays_low(self):
        p = row_of("rough", "rough")
        f, _parts = shell(p)
        x, y = spots(f, 0.5)
        plain = float(mesh.risen(f, x, y).max())
        with mock.patch.object(mesh, "room_height", return_value=2.6):
            low = float(roofs.rise(StoreyField(p, 0), x, y, f(x, y), 3.5, np.inf).max())
        self.assertLess(low, 0.5)
        self.assertLess(low, plain / 2.0)

    def test_the_roof_by_an_opening_and_over_an_arched_way_stays(self):
        f, _parts = shell(by_a_built_room())
        x, y = spots(f, step_by=0.25)
        by = relief.off_openings(f, x, y) < relief.OPENING_NEAR
        throats = f.kept("throats", lambda: None)
        self.assertTrue(by.any() and throats)
        for _across, (x0, y0, x1, y1) in throats:
            by |= (x > x0) & (x < x1) & (y > y0) & (y < y1)
        self.assertFalse(mesh.risen(f, x[by], y[by]).any())

    def test_under_a_built_room_the_roof_comes_down_at_its_walls_and_stays_over_the_door(self):
        p = by_a_built_room()
        limit = mesh.UNDER_ROOM
        with mock.patch.object(mesh, "roof_limit", lambda f, px, py: np.full(np.shape(px), limit)):
            f, parts = shell(p)
            x, y = spots(f, 0.2, 0.25)
            base = mesh.heights(f, x, y)[1]
            read = mesh.roof_field(f, x, y, f(x, y), base, mesh.seed_of(f))
            down, floor = mesh.risen(f, x, y), mesh.heights(f, x, y)[0]
        self.assertEqual([len(edges) for edges in mesh.loose_edges(f, parts)], [0, 0])
        self.assertLessEqual(float(read.max()), limit + 1e-9)
        self.assertLess(float(down.min()), -0.3)
        self.assertGreaterEqual(float(down.min()), -roofs.DOWN - 1e-9)
        by_door = relief.off_openings(f, x, y) < relief.OPENING_NEAR
        self.assertTrue(by_door.any())
        self.assertGreaterEqual(float((read - floor)[by_door].min()), min(DOOR, float((base - floor)[by_door].min())) - 1e-9)
        v = parts["ceiling"][0]
        self.assertLessEqual(float(v[:, 1].max()), limit + 0.02)
        deep = -f(v[:, 0], -v[:, 2])
        far = relief.off_openings(f, v[:, 0], -v[:, 2]) > relief.OPENING_NEAR + roofs.OPENING_OVER
        self.assertGreater(float(v[far & (deep > 3.0), 1].mean()), float(v[far & (deep < 0.5), 1].mean()) + 0.2)

    def test_a_roof_comes_down_no_farther_than_a_person_needs(self):
        f, _parts = shell(row_of("rough", "rough"))
        x, y = spots(f, 0.5)
        floor, F = mesh.heights(f, x, y)[0], f(x, y)
        for high, down in ((2.4, 0.0), (3.2, 0.2), (4.3, roofs.DOWN)):
            up = roofs.rise(f, x, y, F, floor + high, floor + high)
            self.assertGreaterEqual(float(up.min()), -down - 1e-9)
            self.assertLessEqual(float(up.max()), 1e-9)

    def test_a_told_height_is_the_height_of_the_crown(self):
        p = row_of("rough", "rough")
        for r in p.rooms.values():
            r.ceiling = 9.0
        f, parts = shell(p)
        self.assertEqual([len(edges) for edges in mesh.loose_edges(f, parts)], [0, 0])
        x, y = spots(f, 0.5)
        up, deep = mesh.risen(f, x, y), -f(x, y)
        self.assertLessEqual(float(up.max()), 1e-9)
        self.assertGreaterEqual(float(up.min()), -9.5 * roofs.TOLD_DOWN)
        self.assertLess(float(up[deep < 1.0].min()), -1.2)
        self.assertGreater(float(up[deep > 3.0].mean()), float(up[deep < 1.0].mean()) + 0.4)

    def test_a_halls_one_crown_is_left_alone(self):
        p = row_of("rough", "rough", "rough")
        middle = p.rooms["2"]
        (cx, cy), (hx, hy) = middle.centre, middle.half
        line = ((cx - hx, cy - hy), (cx + hx, cy - hy), (cx + hx, cy + hy), (cx - hx, cy + hy))
        hall = mock.Mock(rise=4.0, outline=line, boxes=[(cx - hx, cy - hy, cx + hx, cy + hy)], rooms=())
        f = StoreyField(p, 0)
        x, y = spots(f, 0.5)
        with mock.patch.object(roofs.isles, "of", return_value=[hall]), mock.patch.object(relief, "calm", return_value=1.0):
            up = roofs.rise(f, x, y, f(x, y), 3.5, np.inf)
        under = (np.abs(x - cx) < hx) & (np.abs(y - cy) < hy)
        self.assertFalse(up[under].any())
        self.assertTrue(up[~under].any())

    def test_deeper_walls_leave_the_roof_as_it_is(self):
        p = row_of("finished", "finished")
        f, _parts = shell(p)
        x, y = spots(f, 0.5)
        was = mesh.risen(f, x, y)
        with mock.patch.dict(fields.FINISHES, finished=dataclasses.replace(fields.FINISHES["finished"], block=0.3)):
            np.testing.assert_array_equal(mesh.risen(StoreyField(p, 0), x, y), was)

    def test_a_ceilings_faces_can_be_read_anywhere_on_the_storey(self):
        f, parts = shell(row_of("rough", "rough", r1=WALLS_ONLY, r2=WALLS_ONLY))
        v = np.concatenate([part[0] for part in parts.values() if len(part[0])])
        at = np.stack([v[:, 0], -v[:, 2], v[:, 1]], axis=1)
        roofs.Roof(f, at[:, 0], at[:, 1]).faces(at)

    def test_a_roof_that_fits_its_rock_changes_without_a_jump(self):
        share, up, over = np.array([0.58]), np.array([0.8]), np.array([0.3])
        room = np.linspace(-1.0, 4.0, 501)
        fitted = np.array([roofs.fitted(up, over, share, np.array([r]), roofs.DOWN * share)[0] for r in room])
        self.assertLess(float(np.abs(np.diff(fitted)).max()), 0.02)
        self.assertAlmostEqual(float(fitted[-1]), 1.1)
        self.assertTrue((fitted <= np.maximum(room, 0.0) + 1e-9).all())
        self.assertGreaterEqual(float(fitted.min()), -roofs.DOWN)

    def test_a_capped_roof_keeps_its_faces_before_its_climb(self):
        share, down = np.array([0.58, 0.58]), roofs.DOWN * 0.58
        deepest, farthest = np.array([0.0, roofs.faced(0.58)]), np.zeros(2)
        for rock in (0.0, 0.3, 1.0):
            faces = np.ptp(roofs.fitted(farthest, deepest, share, rock, down))
            self.assertGreaterEqual(float(faces), min(roofs.FACES_FIRST * (rock + down), roofs.faced(0.58)) - 1e-9)
            climb = np.ptp(roofs.fitted(np.array([0.0, 0.58 * roofs.CLIMB]), farthest, share, rock, down))
            self.assertLess(float(climb) / (0.58 * roofs.CLIMB), float(faces) / roofs.faced(0.58))

    def test_a_vault_keeps_its_own_shape(self):
        p = row_of("rough", "rough", "rough")
        middle = p.rooms["2"]
        (cx, cy), (hx, hy) = middle.centre, middle.half
        p.domes = [space.Dome(0, (cx - hx, cy - hy, cx + hx, cy + hy), 9.0, 0.0)]
        f = StoreyField(p, 0)
        x, y = spots(f, 0.5)
        up = roofs.rise(f, x, y, f(x, y), 3.5, np.inf)
        under = (np.abs(x - cx) < hx) & (np.abs(y - cy) < hy)
        self.assertFalse(up[under].any())
        self.assertTrue(up[~under].any())

    def test_the_rise_is_the_same_whatever_is_asked_with_it(self):
        f, _parts = shell(row_of("rough", "rough"))
        x, y = spots(f, 0.5)
        whole = mesh.risen(f, x, y)
        np.testing.assert_allclose(mesh.risen(f, x[40:60], y[40:60]), whole[40:60])

    def test_only_words_of_the_ceiling_make_it_smooth(self):
        cases = (
            ("The ceiling arches overhead, smooth and dome-shaped.", True),
            ("The walls and ceiling form a reasonably smooth arch.", True),
            ("The walls and ceiling are smooth and flat.", True),
            ("The walls, floor, and ceiling are quite smooth.", True),
            ("Polished smooth, the walls, floor, and ceiling are perfectly even.", True),
            ("Dust lies beneath a crack in the otherwise polished ceiling.", True),
            ("The walls, floor, and ceiling are perfectly square and plumb.", True),
            ("The ceilings and walls are smooth.", True),
            ("The walls are smooth.", False),
            ("The square room has a cracked ceiling.", False),
            ("The floor is worn smooth, and the ceiling is cracked.", False),
            ("Here are smooth walls and a high ceiling.", False),
            ("The ceiling arches high overhead, and the walls are extremely smooth.", False),
            ("The ceiling is not smooth.", False),
            ("", False),
        )
        for desc, want in cases:
            self.assertEqual(tone.smooth_ceiling(desc), want, desc)


if __name__ == "__main__":
    unittest.main()
