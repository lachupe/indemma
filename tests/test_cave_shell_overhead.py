"""The rock under and beside what is built on the storey above it, on made-up maps: what any correct shell holds.

    python3 -m unittest tests/test_cave_shell_overhead.py
"""
import itertools
import os
import sys
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import field as F
from bake.cave_shell import joins as J
from bake.cave_shell import mesh, overhead, secrets, space
from bake.cave_shell import rooms as R
from bake.cave_shell import step as S
from bake.cave_shell import ways as shell_ways
from bake.cave_shell.distinct import distinct
from bake.cave_shell.field import StoreyField
from bake.tiles import pack
from tests.test_cave_shell import first_hit, place, room, segment_hits, water_room

PLACES = ((10, 10), (23, -7), (41, 18))
ARCH = {"at": [0.0, 8.0], "depth": 0.5, "height": 3.4, "near": 0.127, "width": 4.0}
HOLLOW = ("floor", "walls", "walls_high", "ceiling", "dark")


def built(k, x, y, floor=0.0, storey=1, bridge=False, **size):
    return R.Room(str(k), "Hall", "CITY", x - 0.5, y - 0.5, size.get("width", 1.0), size.get("height", 1.0), storey, floor, "dwarven", "built", False,
                  bridge=bridge, sky="roofed")


def way(p, k, side, other):
    p.stubs.append((str(k), R.STEP[side], "open", str(other)))


def in_cell(o, v, tri, off=1e-6):
    points = v[tri].mean(axis=1)
    (cx, cy), (hx, hy) = o.centre, o.half
    return (np.abs(points[:, 0] - cx) < hx - off) & (np.abs(-points[:, 2] - cy) < hy - off)


def in_room(o, storey, v, tri, off=1e-6):
    return in_cell(o, v, tri, off) & (v[tri].mean(axis=1)[:, 1] > mesh.under(o, storey) + 1.0 / pack.QUANTUM)


def above_floor(o, v, tri):
    """The faces inside room `o` over its floor, their places across taken as the shipped file holds them (pack.QUANTUM)."""
    return in_cell(o, np.rint(v * pack.QUANTUM) / pack.QUANTUM, tri) & (v[tri].mean(axis=1)[:, 1] > R.over_base(o, 0) + 1e-6)


def corners(part, only=slice(None)):
    v, _n, tri = part
    return {tuple(sorted(map(tuple, face))) for face in np.rint(v[tri[only]] * 1024.0).astype(np.int64).tolist()}


def loose_under(parts, o):
    """The edges of the hollow that one triangle alone uses, under or round room `o`, wherever they lie."""
    vs, ts, at = [], [], 0
    for name in HOLLOW:
        if name in parts and len(parts[name][2]):
            vs.append(parts[name][0])
            ts.append(parts[name][2] + at)
            at += len(parts[name][0])
    v, tri = np.concatenate(vs), np.concatenate(ts)
    _rows, first, which, _count = distinct(np.rint(v * pack.QUANTUM).astype(np.int64))
    tri = which[tri]
    tri = tri[(tri[:, 0] != tri[:, 1]) & (tri[:, 1] != tri[:, 2]) & (tri[:, 2] != tri[:, 0])]
    edges, _first, _which, count = distinct(np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1))
    middle = v[first][edges[count == 1]].mean(axis=1)
    (cx, cy), (hx, hy) = o.centre, o.half
    return middle[(np.abs(middle[:, 0] - cx) < hx + 2.0) & (np.abs(-middle[:, 2] - cy) < hy + 2.0)]


def without_undersides(part, plane):
    """`part` without its faces that lie on `plane` and look down, which nobody above it sees."""
    v, n, tri = part
    a, b, c = (v[tri[:, k]] for k in range(3))
    down = np.cross(b - a, c - a)[:, 1] > 0.0
    return v, n, tri[~(down & np.isclose(v[tri][:, :, 1], plane).all(axis=1))]


def facing(part):
    v, _n, tri = part
    a, b, c = (v[tri[:, k]] for k in range(3))
    return a, b - a, c - a, -np.cross(b - a, c - a)


def seen(parts, eye, look, far=200.0):
    """Whether a look from `eye` meets a face that looks back at it; the faces' backs are not drawn."""
    for a, one, two, front in parts.values():
        cross = np.cross(np.broadcast_to(look, two.shape), two)
        size = (one * cross).sum(axis=1)
        good = (np.abs(size) > 1e-12) & (front @ look < 0.0)
        share = np.where(good, 1.0 / np.where(good, size, 1.0), 0.0)
        off = eye - a
        u, over = share * (off * cross).sum(axis=1), np.cross(off, one)
        w, t = share * (over @ look), share * (two * over).sum(axis=1)
        if (good & (u >= -1e-9) & (w >= -1e-9) & (u + w <= 1.0 + 1e-9) & (t > 1e-4) & (t < far)).any():
            return True
    return False


class Cut(unittest.TestCase):
    def test_a_pressed_box_stays_closed_and_leaves_the_slab_empty(self):
        corners = np.array([[x, h, z] for x in (0.0, 4.0) for h in (0.0, 4.0) for z in (0.0, -4.0)])
        faces = np.array([[0, 1, 3], [0, 3, 2], [4, 6, 7], [4, 7, 5], [0, 4, 5], [0, 5, 1], [2, 3, 7], [2, 7, 6], [0, 2, 6], [0, 6, 4], [1, 5, 7], [1, 7, 3]])
        slab = overhead.Slab(1.3, -1.0, 9.0, 2.7, 2.1)
        for parts in ({"walls": (corners, faces)}, {"walls": (corners, faces[:7]), "ceiling": (corners, faces[7:])}):
            made = overhead.pressed(parts, [slab])
            v = np.concatenate([part[0][part[1]].reshape(-1, 3) for part in made.values()])
            self.assertFalse(slab.holds(v.reshape(-1, 3, 3).mean(axis=1)).any())
            _rows, _first, which, _count = distinct(np.rint(v * 1024).astype(np.int64))
            tri = which.reshape(-1, 3)
            directed = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]])
            edges, count = np.unique(np.sort(directed, axis=1), axis=0, return_counts=True)
            self.assertTrue((count == 2).all(), edges[count != 2])
            self.assertEqual(len(np.unique(directed, axis=0)), len(directed), "every face looks the same way")
            volume = abs(np.einsum("ij,ij->i", v[0::3], np.cross(v[1::3], v[2::3])).sum() / 6.0)
            self.assertAlmostEqual(volume, 64.0 - 2.7 * 2.7 * 1.9, places=6)

    def test_what_meets_no_slab_is_handed_back_as_it_was(self):
        part = (np.array([[0.0, 0.0, 0.0], [1.0, 0.0, 0.0], [0.0, 0.0, 1.0]]), np.array([[0, 1, 2]]))
        parts = {"floor": part}
        self.assertIs(overhead.pressed(parts, [overhead.Slab(-5.0, -5.0, 5.0, 5.0, 4.3)])["floor"], part)


class DryRoofs(unittest.TestCase):
    def test_a_cave_under_a_built_room_is_closed_and_no_rock_stands_in_that_room(self):
        for x, y in PLACES:
            for floor, told, wear in ((0.0, 0.0, ""), (0.0, 9.0, ""), (2.3, 9.0, "collapsed"), (-0.6, 0.0, "")):
                with self.subTest(at=(x, y), floor=floor, told=told, wear=wear):
                    caves = [room(1, x, y, ceiling=told, wear=wear), room(2, x + 1, y, ceiling=told, wear=wear)]
                    over = built(9, x + 0.5, y, floor)
                    parts = mesh.build(StoreyField(place([*caves, over], [("1", "2")]), 0))
                    for name, (v, _n, tri) in parts.items():
                        self.assertFalse(in_room(over, 0, v, tri).any(), name)
                    self.assertEqual(len(loose_under(parts, over)), 0)


class Decks(unittest.TestCase):
    def rooms(self, x, y, bridge=True, floors=(4.0, 4.0, 4.0), ceiling=0.0):
        wet = [water_room(k, x, y + k - 1) for k in (1, 2, 3)]
        for r, floor in zip(wet, floors, strict=True):
            r.floor, r.ceiling = floor, ceiling
        return place([*wet, built(9, x, y, bridge=bridge)], [("1", "2"), ("2", "3")])

    def test_nothing_stands_between_a_bridge_and_the_water_under_it(self):
        for x, y in PLACES:
            p = self.rooms(x, y)
            f = StoreyField(p, 0)
            parts = mesh.build(f)
            deck = p.rooms["9"]
            (cx, cy), (hx, hy) = deck.centre, deck.half
            for name, (v, _n, tri) in parts.items():
                self.assertFalse(in_room(deck, 0, v, tri).any(), name)
            X, Y = (grid.ravel() for grid in np.meshgrid(np.linspace(cx - hx + 0.1, cx + hx - 0.1, 9), np.linspace(cy - hy + 0.1, cy + hy - 0.1, 9)))
            wet = f(X, Y) < -1.0
            self.assertTrue(wet.any())
            for px, py in zip(X[wet], Y[wet], strict=True):
                self.assertEqual(first_hit(parts, (px, 6.0, -py), (px, -3.0, -py)), "floor", (px, py))

    def test_the_water_under_a_bridge_is_open_up_to_it_however_low_its_own_roof(self):
        for x, y in PLACES:
            for floor, told in ((0.0, 0.0), (0.0, 1.6), (2.0, 1.0), (-0.8, 2.6)):
                with self.subTest(at=(x, y), floor=floor, told=told):
                    p = self.rooms(x, y, floors=(floor,) * 3, ceiling=told)
                    f, deck = StoreyField(p, 0), p.rooms["9"]
                    parts = mesh.build(f)
                    self.assertEqual(len(mesh.loose_edges(f, parts)[0]), 0)
                    (cx, cy), (hx, hy) = deck.centre, deck.half
                    for name, (v, _n, tri) in parts.items():
                        self.assertFalse(in_room(deck, 0, v, tri).any(), name)
                        self.assertFalse(name in ("ceiling", "dark") and in_cell(deck, v, tri).any(), name)
                    X, Y = (grid.ravel() for grid in np.meshgrid(np.linspace(cx - hx + 0.1, cx + hx - 0.1, 9), np.linspace(cy - hy + 0.1, cy + hy - 0.1, 9)))
                    wet = f(X, Y) < -2.5
                    self.assertTrue(wet.any())
                    for px, py in zip(X[wet], Y[wet], strict=True):
                        self.assertEqual(first_hit(parts, (px, 6.0, -py), (px, floor - 9.0, -py)), "floor", (px, py))
                        up = [name for name, (v, _n, tri) in parts.items() if segment_hits((px, floor + 0.6, -py), (px, 20.0, -py), v, tri).any()]
                        self.assertEqual(up, [], (px, py))

    def test_a_built_room_that_is_no_bridge_keeps_its_rock_over_the_water(self):
        for x, y in PLACES:
            p = self.rooms(x, y, bridge=False)
            parts = mesh.build(StoreyField(p, 0))
            self.assertEqual(len(loose_under(parts, p.rooms["9"])), 0)

    def test_the_dry_half_under_a_bridge_has_a_top_and_a_closed_roof(self):
        for x, y in PLACES:
            wet, dry = water_room(1, x, y), room(2, x + 0.5, y)
            wet.width = dry.width = 0.5
            dry.west = x
            wet.floor = 4.0
            deck = built(9, x, y, bridge=True)
            parts = mesh.build(StoreyField(place([wet, dry, deck]), 0))
            (cx, cy), (hx, hy) = deck.centre, deck.half
            seen = {name: without_undersides(part, mesh.under(deck, 0)) for name, part in parts.items()}
            for px in np.linspace(cx + 0.3, cx + hx - 0.3, 5):
                for py in np.linspace(cy - hy + 0.3, cy + hy - 0.3, 7):
                    self.assertEqual(first_hit(seen, (px, 7.0, -py), (px, -3.0, -py)), "cap", (px, py))
            loose = loose_under(parts, deck)
            within = (np.abs(loose[:, 0] - cx - hx / 2) < hx / 2 - 0.02) & (np.abs(-loose[:, 2] - cy) < hy - 0.02)
            self.assertFalse(within.any())

    def test_a_look_from_a_bridge_ends_on_rock_unless_it_goes_into_the_room_beside_it(self):
        rng = np.random.default_rng(1)
        for x, y in PLACES:
            p = self.rooms(x, y)
            p.rooms["10"] = built(10, x - 1, y)
            parts = {name: facing(part) for name, part in mesh.build(StoreyField(p, 0)).items()}
            (cx, cy), (hx, hy) = p.rooms["9"].centre, p.rooms["9"].half
            lost = 0
            for _ in range(250):
                eye, look = np.array([cx, 6.2, -cy]) + rng.uniform(-3.0, 3.0, 3) * (1.0, 0.3, 1.0), rng.normal(size=3)
                look = look / np.linalg.norm(look)
                if look[1] > 0.0:
                    look[1] = -look[1]
                aside = (cx - hx - eye[0]) / look[0] if look[0] < 0.0 else np.inf
                into_room = np.isfinite(aside) and eye[1] + look[1] * aside > mesh.LEVEL and abs(-(eye[2] + look[2] * aside) - cy) < hy
                lost += not into_room and not seen(parts, eye, look)
            self.assertEqual(lost, 0, (x, y))

    def test_a_look_over_the_water_that_falls_away_past_a_bridge_ends_on_rock(self):
        for x, y in PLACES:
            for floors, told in (((4.0, -4.0, -4.0), 0.0), ((4.0, 0.0, 0.0), 0.0), ((0.0, -2.0, -2.0), 1.6), ((0.0, 0.0, 0.0), 0.0)):
                with self.subTest(at=(x, y), floors=floors, told=told):
                    p = self.rooms(x, y, floors=floors, ceiling=told)
                    parts = {name: facing(part) for name, part in mesh.build(StoreyField(p, 0)).items()}
                    (cx, cy), (hx, hy) = p.rooms["9"].centre, p.rooms["9"].half
                    lost = [(px, h, drop) for px in np.arange(cx - hx + 0.1, cx + hx, 0.3) for h in np.arange(4.45, 8.8, 0.35) for drop in (0.0, -0.3, -1.0)
                            if not seen(parts, np.array([px, h, -(cy + hy - 0.4)]), np.array([0.0, drop, -1.0]))]
                    self.assertEqual(lost, [])

    def test_a_room_filled_with_water_keeps_its_roof_under_a_bridge(self):
        full, deck = water_room(1, 10, 10), built(9, 10, 10, bridge=True)
        self.assertTrue(R.deck_over_water(deck, full))
        full.terrain = "UNDERWATER"
        self.assertFalse(R.deck_over_water(deck, full))
        self.assertEqual(len(loose_under(mesh.build(StoreyField(place([full, deck]), 0)), deck)), 0)


class Mouths(unittest.TestCase):
    def rooms(self, x, y, side="north", way="open"):
        dx, dy = R.STEP[side]
        wet, past = water_room(1, x, y), water_room(2, x + dx, y + dy)
        wet.floor = past.floor = 4.0
        p = place([wet, past, built(9, x, y, bridge=True)], [("1", "2")])
        p.links = [(a, b, way, path) for a, b, _way, path in p.links]
        p.ribs = [row for row in p.ribs if "9" not in row[:2]]
        return p

    def split(self, x, y):
        wet, dry, past = water_room(1, x, y), room(2, x, y), water_room(3, x, y + 1)
        wet.width = dry.width = 0.5
        dry.west = x
        wet.floor = past.floor = 4.0
        p = place([wet, dry, past, built(9, x, y, bridge=True)], [("1", "3")])
        p.ribs = [row for row in p.ribs if "9" not in row[:2]]
        return p

    def test_a_bridge_looks_out_over_the_water_that_goes_on_past_its_side(self):
        for x, y in PLACES:
            for side, (dx, dy) in R.STEP.items():
                for split in (False, True) if side == "north" else (False,):
                    with self.subTest(at=(x, y), side=side, split=split):
                        p = self.split(x, y) if split else self.rooms(x, y, side)
                        f = StoreyField(p, 0)
                        made = mesh.build(f)
                        self.assertEqual(len(mesh.loose_edges(f, made)[0]), 0)
                        parts = {name: facing(part) for name, part in made.items()}
                        (cx, cy), (hx, hy) = p.rooms["9"].centre, p.rooms["9"].half
                        for along in np.linspace(-hx + 4.0, hx - 4.0, 9):
                            for h in (4.9, 5.5, 6.0, 6.5):
                                eye = np.array([cx + dx * (hx - 1.0) + abs(dy) * along, h, -(cy + dy * (hy - 1.0) + abs(dx) * along)])
                                self.assertFalse(seen(parts, eye, np.array([dx, 0.0, -dy], float), 5.0), (along, h))

    def test_no_look_out_of_a_bridge_over_its_water_ends_on_nothing(self):
        for x, y in PLACES:
            for p in (self.rooms(x, y), self.split(x, y)):
                parts = {name: facing(part) for name, part in mesh.build(StoreyField(p, 0)).items()}
                (cx, cy), (hx, hy) = p.rooms["9"].centre, p.rooms["9"].half
                lost = [(px, h, up) for px in np.linspace(cx - hx + 0.3, cx + hx - 0.3, 25) for h in np.arange(4.6, 8.9, 0.6) for up in (0.0, 0.1, 0.3)
                        if not seen(parts, np.array([px, h, -(cy + hy - 0.4)]), np.array([0.0, up, -1.0]))]
                self.assertEqual(lost, [], (x, y))

    def test_a_look_up_past_the_closed_side_of_a_bridge_ends_on_rock_below_its_ceiling(self):
        rng = np.random.default_rng(7)
        for x, y in PLACES:
            for p in (self.rooms(x, y), self.split(x, y)):
                parts = {name: facing(part) for name, part in mesh.build(StoreyField(p, 0)).items()}
                (cx, cy), (_hx, hy) = p.rooms["9"].centre, p.rooms["9"].half
                lost, top = [], mesh.LEVEL + mesh.BUILT_CEILING
                for _ in range(120):
                    eye = np.array([cx + rng.uniform(-6.0, 6.0), mesh.LEVEL + 1.7, -(cy + rng.uniform(-7.0, 6.0))])
                    aim = np.array([cx + rng.uniform(-7.0, 7.0), rng.uniform(mesh.LEVEL, top - 0.05), -(cy - hy)])
                    look = (aim - eye) / np.linalg.norm(aim - eye)
                    if not seen(parts, aim - look * 0.01, look):
                        lost.append((aim.round(2).tolist(), look.round(2).tolist()))
                self.assertEqual(lost, [], (x, y))

    def test_no_look_from_the_water_passes_over_the_ceiling_the_client_draws_over_a_bridge(self):
        """The ceiling as RoomCeiling draws it whatever its finish (tests/ceiling_open_side_smoke.gd): flat boards at 3.93 over the floor, the
        lowest there are, and on an open side a face from there up, 0.35 high."""
        rng = np.random.default_rng(7)
        for x, y in PLACES:
            for side, (dx, dy) in R.STEP.items():
                p = self.rooms(x, y, side)
                parts = {name: facing(part) for name, part in mesh.build(StoreyField(p, 0)).items()}
                (cx, cy), (hx, _hy) = p.rooms["9"].centre, p.rooms["9"].half
                boards = mesh.LEVEL + 3.93
                at = lambda along, h, out, cx=cx, cy=cy, dx=dx, dy=dy: [cx + dx * out + dy * along, h, -(cy + dy * out + dx * along)]
                flat = [at(-hx, boards, -hx), at(hx, boards, -hx), at(hx, boards, hx), at(-hx, boards, hx)]
                trim = [at(-hx, boards, hx), at(hx, boards, hx), at(hx, boards + 0.35, hx), at(-hx, boards + 0.35, hx)]
                v, tri = np.array(flat + trim), np.array([[0, 1, 2], [0, 2, 3], [4, 5, 6], [4, 6, 7]])
                parts["client"] = facing((v, None, np.concatenate([tri, tri[:, ::-1]])))
                lost = []
                for _ in range(80):
                    eye = np.array(at(rng.uniform(-5.0, 5.0), rng.uniform(4.4, 5.7), hx + rng.uniform(2.0, 14.0)))
                    aim = np.array(at(rng.uniform(-6.5, 6.5), mesh.LEVEL + rng.uniform(3.6, 4.6), hx))
                    if not seen(parts, eye, (aim - eye) / np.linalg.norm(aim - eye)):
                        lost.append(round(float(aim[1]) - mesh.LEVEL, 2))
                self.assertEqual(lost, [], (x, y, side))

    def test_a_bridge_offset_from_its_water_looks_out_along_the_stretch_they_share(self):
        for along, shared in ((0.5, 8.0), (0.75, 4.0), (0.875, None), (0.95, None)):
            with self.subTest(along=along):
                p = self.rooms(10, 10)
                p.rooms["9"].west += along
                p.rooms["4"] = built(4, 13, 13)
                found = R.water_past(p, 0)
                self.assertEqual([round(side[2] - side[0], 6) for _deck, _step, side, _room in found], [] if shared is None else [shared])
                self.assertEqual(len(mesh.loose_edges(StoreyField(p, 0), mesh.build(StoreyField(p, 0)))[0]), 0)

    def test_the_dry_cave_beside_that_water_stays_closed(self):
        for x, y in PLACES:
            p = self.split(x, y)
            f = StoreyField(p, 0)
            parts = {name: facing(part) for name, part in mesh.build(f).items() if name in HOLLOW}
            (cx, cy), (hx, hy) = p.rooms["2"].centre, p.rooms["2"].half
            line = np.linspace(cx - hx + 0.1, cx + hx - 0.1, 40)
            depths = cy + hy - np.arange(0.0, hy, 0.1)
            self.assertTrue((np.max([f(line, np.full(40, d)) for d in depths], axis=0) > 0.0).all(), (x, y))
            X, Y = (grid.ravel() for grid in np.meshgrid(line, np.linspace(cy - hy + 0.5, cy + hy - 4.5, 12)))
            inside = f(X, Y) < -1.0
            self.assertTrue(inside.any())
            for px, py in zip(X[inside], Y[inside], strict=True):
                self.assertTrue(seen(parts, np.array([px, 1.2, -py]), np.array([0.0, 1.0, 0.0]), 4.0), (px, py))

    def test_the_rock_under_a_bridge_beside_its_water_stands_upright_from_the_ground_to_the_bridge(self):
        for x, y in PLACES:
            p = self.split(x, y)
            deck, dry = p.rooms["9"], p.rooms["2"]
            parts = {name: facing(part) for name, part in mesh.build(StoreyField(p, 0)).items()}
            (cx, cy), (hx, hy) = dry.centre, dry.half
            for px in np.linspace(cx - hx + 0.3, cx + hx - 1.5, 9):
                for h in np.arange(3.6, mesh.under(deck, 0), 0.2):
                    self.assertTrue(seen(parts, np.array([px, h, -(cy + hy + 0.3)]), np.array([0.0, 0.0, 1.0]), 0.5), (px, h))

    def test_the_bank_over_a_dry_cave_under_a_bridge_stands_over_the_water_as_far_as_the_bridges_side(self):
        for x, y in PLACES:
            p = self.split(x, y)
            dry, wet = p.rooms["2"], p.rooms["1"]
            parts = {name: facing(part) for name, part in mesh.build(StoreyField(p, 0)).items()}
            (cx, cy), (hx, hy) = dry.centre, dry.half
            over = lambda px, back, parts=parts, top=cy + hy, water=wet.floor: seen(
                parts, np.array([px, mesh.LEVEL, -(top - back)]), np.array([0.0, -1.0, 0.0]), mesh.LEVEL - water)
            for px in np.linspace(cx - hx + 0.5, cx + hx - 1.3, 30):
                for back in np.arange(0.05, F.MOUTH_IN - 0.1, 0.1):
                    self.assertTrue(over(px, back), (x, y, px, back))
            self.assertFalse(over(wet.centre[0], 0.4), (x, y))

    def test_only_open_water_joined_across_a_side_past_which_nothing_stands_is_a_mouth(self):
        def past(change=None, **how):
            p = self.rooms(10, 10, **how)
            if change is not None:
                change(p)
            return [(deck, step, room) for deck, step, _side, room in R.water_past(p, 0)]

        self.assertEqual(past(), [("9", (0, 1), "2")])
        for way in sorted(R.SHUT_WAYS):
            self.assertEqual(past(way=way), [], way)
        for k in ("1", "2"):
            for terrain in ("UNDERWATER", "CAVERN"):
                self.assertEqual(past(lambda p, k=k, terrain=terrain: setattr(p.rooms[k], "terrain", terrain)), [], (k, terrain))
        self.assertEqual(past(lambda p: p.links.clear()), [])
        self.assertEqual(past(lambda p: setattr(p.rooms["9"], "bridge", False)), [])
        self.assertEqual(past(lambda p: setattr(p.rooms["9"], "height", 2.0)), [])
        self.assertEqual(past(lambda p: p.rooms.update({"8": built(8, 10, 11)})), [])


class Banks(unittest.TestCase):
    def test_a_level_way_joins_rooms_by_their_height_whatever_their_storeys(self):
        for floor, joined in ((4.0, True), (2.4, True), (2.2, False), (0.0, False)):
            wet, bank = water_room(1, 10, 10), built(2, 11, 10)
            wet.floor = floor
            p = place([wet, bank])
            way(p, 1, "east", 2)
            self.assertEqual(R.end_of(p, "1", "2", R.STEP["east"]), R.ROOM_END if joined else R.OUT_END, floor)
            seen = R.seen_from(p, 0)
            self.assertEqual((seen.rooms["2"].storey, round(seen.rooms["2"].floor, 6)), (0, mesh.LEVEL) if joined else (1, 0.0))
            self.assertIs(R.seen_from(p, 1), p)

    def test_a_cave_room_of_the_next_storey_is_a_bank_as_a_built_one_is(self):
        for x, y in PLACES:
            wet, bank, behind = water_room(1, x, y), room(2, x + 1, y), room(3, x + 2, y)
            wet.floor, bank.storey, behind.storey = 4.0, 1, 1
            p = place([wet, bank, behind], [("2", "3")])
            way(p, 1, "east", 2)
            way(p, 2, "west", 1)
            self.assertEqual(R.sights(p), {"1": ["2"], "2": ["1"]})
            for storey, far in ((0, "2"), (1, "1")):
                with self.subTest(at=(x, y), storey=storey):
                    f = StoreyField(p, storey)
                    self.assertEqual(f.place.banks, (far,))
                    parts = mesh.build(f)
                    self.assertEqual(len(mesh.loose_edges(f, parts)[0]), 0)
                    drawn = {name: facing(part) for name, part in parts.items()}
                    eye = 4.0 + 1.6 - storey * mesh.LEVEL
                    for aside in (-1.0, 0.0, 1.0):
                        for look, start in ((1.0, x), (-1.0, x + 1)):
                            self.assertFalse(seen(drawn, np.array([start * 16.0, eye, aside - y * 16.0]), np.array([look, 0.0, 0.0]), 16.0), (look, aside))

    def test_a_level_way_between_dry_cave_rooms_of_two_storeys_ends_on_rock(self):
        for x, y in PLACES:
            for floor in (4.0, mesh.LEVEL):
                with self.subTest(at=(x, y), floor=floor):
                    low, high = room(1, x, y), room(2, x + 1, y)
                    low.floor, high.storey = floor, 1
                    p = place([low, high])
                    way(p, 1, "east", 2)
                    way(p, 2, "west", 1)
                    self.assertEqual(R.end_of(p, "1", "2", R.STEP["east"]), R.OUT_END)
                    self.assertEqual(R.end_of(p, "2", "1", R.STEP["west"]), R.OUT_END)
                    self.assertEqual(R.sights(p), {})
                    for storey in (0, 1):
                        self.assertIs(R.seen_from(p, storey), p)

    def test_the_waters_bank_is_none_to_a_dry_cave_room_beside_it(self):
        for x, y in PLACES:
            wet, bank, dry = water_room(1, x, y), room(2, x + 1, y), room(3, x + 2, y)
            wet.floor, bank.storey, dry.floor = 4.0, 1, 4.0
            p = place([wet, bank, dry])
            way(p, 1, "east", 2)
            way(p, 3, "west", 2)
            f = StoreyField(p, 0)
            self.assertEqual(f.place.banks, ("2",))
            for q in (p, f.place):
                self.assertEqual(R.end_of(q, "1", "2", R.STEP["east"]), R.ROOM_END)
                self.assertEqual(R.end_of(q, "3", "2", R.STEP["west"]), R.OUT_END)
            self.assertEqual([k for k, _other, _side in mesh.fields.opening_rows(f.place, 0)], ["1"])
            self.assertEqual(len(mesh.loose_edges(f, mesh.build(f))[0]), 0)

    def test_a_level_way_joins_a_bank_for_itself_alone(self):
        for x, y in PLACES:
            high, low, bank = water_room(1, x, y), water_room(3, x + 2, y), built(2, x + 1, y)
            high.floor = 4.0
            p = place([high, low, bank])
            way(p, 1, "east", 2)
            way(p, 3, "west", 2)
            f = StoreyField(p, 0)
            for q in (p, f.place):
                self.assertEqual(R.end_of(q, "1", "2", R.STEP["east"]), R.ROOM_END)
                self.assertEqual(R.end_of(q, "3", "2", R.STEP["west"]), R.OUT_END)
            self.assertEqual([k for k, _other, _side in mesh.fields.opening_rows(f.place, 0)], ["1"])
            self.assertEqual(len(mesh.loose_edges(f, mesh.build(f))[0]), 0)

    def test_a_way_that_ends_on_its_own_outside_cell_makes_no_bank_of_the_room_past_it(self):
        for floor in (0.0, 4.0):
            cave, field = room(1, 10, 10), built(2, 11, 10)
            cave.floor, field.sky = floor, "open"
            p = place([cave, field])
            way(p, 1, "east", 2)
            p.outside[("1", R.STEP["east"])] = R.outside_of(cave, "east")
            self.assertIs(R.seen_from(p, 0), p)
            self.assertEqual(R.end_of(p, "1", "2", R.STEP["east"]), R.OPEN_END)

    def bank_parts(self, x, y, floor, storey, water=4.0):
        wet, bank = water_room(1, x, y), built(2, x + 1, y, floor, storey)
        wet.floor = water
        p = place([wet, bank])
        way(p, 1, "east", 2)
        return bank, mesh.build(StoreyField(p, 0))

    def test_a_bank_of_the_next_storey_is_cut_as_one_of_the_waters_own_but_for_the_rock_under_its_floor(self):
        for x, y in PLACES:
            bank, parts = self.bank_parts(x, y, 0.0, 1)
            _own, same = self.bank_parts(x, y, mesh.LEVEL, 0)
            self.assertTrue(seen({name: facing(part) for name, part in parts.items()}, np.array([x * 16.0, 4.2, -y * 16.0]), np.array([1.0, 0.0, 0.0]), 8.1),
                            "rock closes the step between the water and the bank's floor")
            self.assertEqual(sorted(parts), sorted(same))
            for name, (v, _n, tri) in parts.items():
                self.assertFalse(above_floor(bank, v, tri).any(), name)
                past = v[tri][:, :, 0].max(axis=1) > bank.centre[0] - bank.half[0] - 1.0
                v0, _n0, tri0 = same[name]
                past0 = v0[tri0][:, :, 0].max(axis=1) > bank.centre[0] - bank.half[0] - 1.0
                self.assertEqual(corners(parts[name], ~past), corners(same[name], ~past0), name)

    def test_a_look_under_the_raised_floor_of_a_room_of_the_caves_own_storey_ends_on_rock(self):
        for x, y in PLACES:
            for floor, make in ((1.0, room), (4.6, room), (4.6, water_room)):
                with self.subTest(at=(x, y), floor=floor, cave=make.__name__):
                    hall = built(2, x + 1, y, floor, 0)
                    p = place([make(1, x, y), hall])
                    way(p, 1, "east", 2)
                    f = StoreyField(p, 0)
                    parts = mesh.build(f)
                    drawn = {name: facing(part) for name, part in parts.items()}
                    (cx, cy), (_hx, hy) = hall.centre, hall.half
                    side = cx - hall.half[0]
                    looked, lost = 0, []
                    for py in np.linspace(cy - hy + 0.3, cy + hy - 0.3, 25):
                        near = np.array([side - 0.3]), np.array([py])
                        if f(*near)[0] >= 0.0:
                            continue
                        for h in np.arange(mesh.floor_field(f, *near, f(*near), mesh.SEED)[0] + 0.3, floor - 0.05, 0.3):
                            looked += 1
                            if not seen(drawn, np.array([side - 1.5, h, -py]), np.array([1.0, 0.0, 0.0]), 3.0):
                                lost.append((round(float(py), 2), round(float(h), 2)))
                    self.assertGreater(looked, 10)
                    self.assertEqual(lost, [])
                    self.assertEqual(len(mesh.loose_edges(f, parts)[0]), 0)
                    with mock.patch.object(mesh, "step_under", return_value=(np.zeros((0, 3)), np.zeros((0, 3), int))):
                        open_under = mesh.build(StoreyField(p, 0))
                    for name, (v, _n, tri) in parts.items():
                        had = open_under[name]
                        self.assertEqual(corners(parts[name], above_floor(hall, v, tri)), corners(had, above_floor(hall, had[0], had[2])), name)

    def test_a_room_of_the_caves_own_storey_level_with_its_floor_gets_no_rock_under_it(self):
        with mock.patch.object(mesh, "step_under", side_effect=AssertionError("no step")):
            for x, y in PLACES:
                for floor in (0.0, 4.0):
                    self.bank_parts(x, y, floor, 0, floor)

    def test_the_rock_under_a_banks_floor_is_drawn_once_a_side(self):
        with mock.patch.object(mesh, "jamb_runs", return_value=([(0.0, 3.0), (6.0, 10.0), (13.0, 16.0)], [(3.0, 6.0), (10.0, 13.0)])), \
                mock.patch.object(mesh, "step_under", side_effect=mesh.step_under) as step:
            self.bank_parts(10, 10, 0.0, 1)
        self.assertEqual(step.call_count, 1)

    def test_a_face_a_grid_step_inside_a_bank_or_just_over_its_floor_counts_as_rock_in_it(self):
        grid, face = 1.0 / pack.QUANTUM, np.array([[0, 1, 2]])
        for x, y in PLACES:
            bank = built(8, x, y)
            (cx, cy), (hx, hy), floor = bank.centre, bank.half, R.over_base(bank, 0)
            for dx, dy in R.STEP.values():
                for inside, up, counts in ((grid, 1.0, True), (0.0021, 1.0, False), (0.0, 1.0, False), (-grid, 1.0, False), (grid, 1e-4, True), (grid, -1e-4, False)):
                    with self.subTest(at=(x, y), side=(dx, dy), inside=inside, up=up):
                        px, py = cx + dx * (hx - inside), cy + dy * (hy - inside)
                        upright = np.array([[px + dy * at, floor + up + high, -(py + dx * at)] for at, high in ((-2.0, -0.25), (2.0, -0.25), (0.0, 0.5))])
                        self.assertEqual(above_floor(bank, upright, face).tolist(), [counts])

    def test_no_rock_stands_in_a_bank_beside_a_bridge_under_a_hill(self):
        for x, y in PLACES:
            for corner in (0, 1):
                with self.subTest(at=(x, y), corner=corner):
                    wet = [water_room(k, x, y + k - 1) for k in (1, 2, 3)]
                    for r in wet:
                        r.floor = 4.0
                    bank = built(8, x - 1, y + corner)
                    field = built(7, x - 1, y + 3 * corner - 1, storey=0)
                    field.sky = "open"
                    p = place([*wet, built(9, x, y, bridge=True), bank, field], [("1", "2"), ("2", "3")])
                    way(p, 1 + corner, "west", 8)
                    f = StoreyField(p, 0)
                    self.assertEqual(f.place.banks, ("8",))
                    parts = mesh.build(f)
                    self.assertTrue(len(parts["hill"][2]))
                    for name, (v, _n, tri) in parts.items():
                        self.assertFalse(above_floor(bank, v, tri).any(), name)
                    self.assertEqual(len(mesh.loose_edges(f, parts)[0]), 0)



class Tops(unittest.TestCase):
    def test_the_rocks_top_runs_to_a_built_rooms_side_and_never_over_its_floor(self):
        for (x, y), shift in zip(PLACES, (0.0, 0.0, 0.3 / 16.0), strict=True):
            with self.subTest(at=(x, y), shift=shift):
                cave = room(1, x, y)
                cave.owner = "rough"
                hall = built(2, x + 1 + shift, y, 0.0, 0)
                p = place([cave, hall, room(3, x - 1, y), room(4, x, y + 1), room(5, x, y - 1)], [("1", "3"), ("1", "4"), ("1", "5")])
                way(p, 1, "east", 2)
                f = StoreyField(p, 0)
                parts = mesh.build(f)
                top = {name: facing(parts[name]) for name in ("cap", "rim", "bed")}
                (cx, cy), (hx, hy) = hall.centre, hall.half
                looked, lost = 0, []
                for py in np.arange(cy - hy + 0.5, cy + hy - 0.4, 0.5):
                    for off in (0.05, 0.15, 0.35, 0.6, 0.8, 1.0):
                        at = np.array([cx - hx - off]), np.array([py])
                        if f(*at)[0] <= mesh.CAP_IN + 0.05 or mesh.rock_edge(f, *at)[0] >= mesh.EDGE_OUT - 0.1:
                            continue
                        looked += 1
                        if not seen(top, np.array([at[0][0], 40.0, -py]), np.array([0.0, -1.0, 0.0])):
                            lost.append((round(float(py - cy), 2), off))
                self.assertGreater(looked, 60)
                self.assertEqual(lost, [])
                v, _n, tri = parts["cap"]
                points = v[tri].reshape(-1, 3)
                over = (points[:, 0] > cx - hx + 0.001) & (points[:, 0] < cx + hx - 0.001) & (np.abs(-points[:, 2] - cy) < hy - 0.001)
                self.assertFalse(over.any())


class Corners(unittest.TestCase):
    def test_a_look_past_a_jambs_end_from_a_cave_two_halls_meet_at_ends_on_rock(self):
        looks, lost = 0, []
        for x, y in PLACES:
            cave = room(1, x, y, wear="collapsed")
            p = place([cave, built(2, x - 1, y, 0.0, 0), built(3, x, y + 1, 0.0, 0)])
            way(p, 1, "west", 2)
            way(p, 1, "north", 3)
            f = StoreyField(p, 0)
            faces = {name: facing(part) for name, part in mesh.build(f).items()}
            for step, side, hall, met in F.closing_rows(f.place, 0):
                line = J.Side(side, step)
                ground, _holes, crossed = F.hollows(f, side, step, met)
                for along in np.arange(0.1, line.length, 0.2):
                    if any(ground[i] - 0.6 <= along <= ground[j - 1] + 0.6 for i, j in crossed):
                        continue
                    ex, ey = line.at(along, 1.0)
                    if f(np.array([ex]), np.array([ey]))[0] >= -0.1:
                        continue
                    for height in (0.4, 1.2, 2.0):
                        looks += 1
                        if not seen(faces, np.array([ex, height, -ey]), np.array([-step[0], 0.0, step[1]]), 1.6):
                            lost.append(((x, y), hall.id, round(float(along), 1), height))
        self.assertGreater(looks, 0)
        self.assertEqual(lost, [])


class Vaults(unittest.TestCase):
    def test_a_look_from_a_cave_over_the_hall_that_lies_below_it_ends_on_rock(self):
        looks, lost = 0, []
        for (x, y), floor in itertools.product(PLACES, (-1.5, -2.5)):
            p = place([room(1, x, y), built(2, x, y + 1, floor, 0)])
            way(p, 1, "north", 2)
            f = StoreyField(p, 0)
            faces = {name: facing(part) for name, part in mesh.build(f).items()}
            for step, side, _hall, met in F.closing_rows(f.place, 0):
                line = J.Side(side, step)
                for way_at in met:
                    for along in np.linspace(way_at - 1.0, way_at + 1.0, 9):
                        roof = float(mesh.lintel_at(f, *line.at(np.array([along]), 0.5), mesh.SEED)[0])
                        for height, deep in itertools.product(np.arange(floor + mesh.BUILT_CEILING + 0.2, roof - 0.2, 0.3), (2.0, 4.0)):
                            ex, ey = line.at(along, deep)
                            eye = np.array([ex, 1.7, -ey])
                            tx, ty = line.at(along, 0.0)
                            to = np.array([tx, height, -ty]) - eye
                            far = float(np.linalg.norm(to))
                            looks += 1
                            if not seen(faces, eye, to / far, far + 0.5):
                                lost.append(((x, y), floor, round(float(along), 1), round(float(height), 2), deep))
        self.assertGreater(looks, 0)
        self.assertEqual(lost, [])

    def test_a_look_past_the_ways_ends_over_a_lower_hall_ends_on_rock(self):
        for arched in (False, True):
            with self.subTest(arched=arched):
                looks, lost = self.looks_over_a_lower_hall(arched)
                self.assertGreater(looks, 0)
                self.assertEqual(lost, [])

    def looks_over_a_lower_hall(self, arched):
        looks, lost = 0, []
        for (x, y), floor in itertools.product(PLACES, (-1.5, -2.5)):
            p = place([room(1, x, y), built(2, x, y + 1, floor, 0)])
            way(p, 1, "north", 2)
            if arched:
                p.windows = [("1", "north", ARCH, "2"), ("2", "south", dict(ARCH, at=[0.0, -8.0]), "1")]
                p.walled = {frozenset(("1", "2"))}
            f = StoreyField(p, 0)
            faces = {name: facing(part) for name, part in mesh.build(f).items()}
            for step, side, hall, met in F.closing_rows(f.place, 0):
                arch = mesh.arch_of(f, side, hall)
                self.assertEqual(arched and len(met) > 0, arch is not None)
                line = J.Side(side, step)
                for along in np.arange(0.1, line.length, 0.2):
                    px, py = line.at(np.array([along]), 0.5)
                    if not len(met) or f(px, py)[0] >= -0.3:
                        continue
                    roof = float(mesh.heights(f, *line.at(np.array([along]), 0.15))[1][0])
                    for height, deep in itertools.product(np.arange(floor + mesh.BUILT_CEILING + 0.2, roof - 0.1, 0.3), (2.0, 4.0)):
                        ex, ey = line.at(along, deep)
                        through = arch is not None and abs(along - line.length / 2.0) <= arch[0] and height <= arch[1]
                        if through or f(np.array([ex]), np.array([ey]))[0] >= -0.1:
                            continue
                        eye = np.array([ex, 1.7, -ey])
                        tx, ty = line.at(along, 0.0)
                        to = np.array([tx, height, -ty]) - eye
                        far = float(np.linalg.norm(to))
                        looks += 1
                        if not seen(faces, eye, to / far, far + 0.5):
                            lost.append(((x, y), floor, round(float(along), 1), round(float(height), 2), deep))
        return looks, lost


class PatchEdges(unittest.TestCase):
    def test_a_patch_has_the_tiles_own_ceiling_at_its_edges(self):
        for x, y in PLACES:
            p = place([room(1, x, y), built(2, x, y + 1, storey=0)])
            p.secrets.append(("1", R.STEP["north"], "north", "2"))
            p.windows = [("1", "north", {"width": 2.8, "height": 10.0, "depth": 0.5, "at": [0.0, 8.0]}, "2")]
            tiles = StoreyField(p, 0)
            patched, box, far, _ = secrets.field_with(p, (("1", "north"),), tiles)
            looked = 0
            for edge in sorted(set(range(4)) - set(far)):
                along = 1 - edge % 2
                run = np.arange(box[along], box[along + 2], 0.25)
                held = np.full(len(run), box[edge])
                px, py = (held, run) if edge % 2 == 0 else (run, held)
                both = (patched(px, py) < 0) & (tiles(px, py) < 0)
                looked += int(both.sum())
                if both.any():
                    step = np.abs(mesh.heights(patched, px[both], py[both])[1] - mesh.heights(tiles, px[both], py[both])[1])
                    self.assertLess(float(step.max()), 0.05, (x, y, edge))
            self.assertGreater(looked, 0)


class SmokeHoles(unittest.TestCase):
    def test_a_smoke_hole_beside_a_built_room_has_its_wall_on_that_side(self):
        for x, y in PLACES:
            for off in (1.7, 1.4):
                p = place([room(1, x, y), built(2, x, y + 1, storey=0)])
                way(p, 1, "north", 2)
                east, side = 16.0 * x, 16.0 * y + 8.0
                p.domes = [space.Dome(0, (east - 5.0, side - off - 5.0, east + 5.0, side - off + 5.0), 8.0, 2.8)]
                parts = S.built_parts(StoreyField(p, 0), p, 0)
                drawn = {name: part for name, part in parts.items() if name != "sky"}
                high = float(parts["lid"][0][:, 1].max()) - 1.5
                for along in np.arange(-1.2, 1.21, 0.3):
                    eye = np.array([east + along, high, -(side - off)])
                    self.assertIsNotNone(first_hit(drawn, eye, eye + np.array([0.0, 0.0, -4.0])), (x, y, off, round(float(along), 1)))


class Sights(unittest.TestCase):
    def water(self, x, y, *more, links=(("1", "2"), ("2", "3"))):
        wet = [water_room(k, x, y + k - 1) for k in (1, 2, 3)]
        for r in wet:
            r.floor = 4.0
        return place([*wet, *more], links)

    def test_a_sheet_of_water_and_the_bridge_over_it_see_each_other(self):
        for x, y in PLACES:
            p = self.water(x, y, built(9, x, y + 1, bridge=True), built(8, x + 3, y), room(7, x + 4, y))
            self.assertEqual(R.sights(p), {"1": ["9"], "2": ["9"], "3": ["9"], "9": ["1", "2", "3"]})

    def test_a_level_bank_of_the_next_storey_and_the_water_see_each_other(self):
        for x, y in PLACES:
            p = self.water(x, y, built(8, x + 1, y, floor=-0.6))
            self.assertEqual(R.sights(p), {})
            p.stubs.append(("1", R.STEP["east"], "open", "8"))
            self.assertEqual(R.sights(p), {"1": ["8"], "2": ["8"], "3": ["8"], "8": ["1", "2", "3"]})

    def test_the_shore_an_open_way_joins_sees_the_bridge_and_no_further_room_does(self):
        for x, y in PLACES:
            shore, inland = room(5, x + 1, y), room(6, x + 2, y)
            p = self.water(x, y, shore, inland, built(9, x, y + 1, bridge=True), links=(("1", "2"), ("2", "3"), ("1", "5"), ("5", "6")))
            seen = R.sights(p)
            self.assertEqual(seen["5"], ["9"])
            self.assertEqual(seen["9"], ["1", "2", "3", "5"])
            self.assertNotIn("6", seen)

    def test_a_door_a_hidden_way_and_a_far_step_keep_rooms_out(self):
        for x, y in PLACES:
            for way in sorted(R.SHUT_WAYS):
                p = self.water(x, y, built(8, x + 1, y, floor=-0.6), built(9, x, y + 1, bridge=True))
                p.stubs.append(("1", R.STEP["east"], way, "8"))
                self.assertNotIn("8", R.sights(p), way)
            p = self.water(x, y, built(8, x + 1, y, floor=-0.6), built(9, x, y + 1, bridge=True))
            p.secrets.append(("1", R.STEP["east"], "east", "8"))
            self.assertNotIn("8", R.sights(p))
            p = self.water(x, y, built(8, x + 1, y, floor=2.3))
            p.stubs.append(("1", R.STEP["east"], "open", "8"))
            self.assertEqual(R.sights(p), {})

    def test_two_sheets_with_no_open_way_between_them_stay_apart(self):
        for x, y in PLACES:
            p = self.water(x, y, built(9, x, y, bridge=True), links=(("2", "3"),))
            self.assertEqual(R.sights(p), {"1": ["9"], "9": ["1"]})

    def test_a_room_filled_with_water_a_dry_cave_and_a_hall_that_is_no_bridge_see_no_other_storey(self):
        for x, y in PLACES:
            p = self.water(x, y, built(9, x, y + 1))
            self.assertEqual(R.sights(p), {})
            p = self.water(x, y, built(9, x, y + 1, bridge=True))
            for k in "123":
                p.rooms[k].terrain = "UNDERWATER"
            self.assertEqual(R.sights(p), {})
            p = place([room(1, x, y), built(9, x, y, bridge=True)])
            self.assertEqual(R.sights(p), {})

class BesideAndUnderTheBuilt(unittest.TestCase):
    def test_a_way_down_reaching_a_side_keeps_the_floor_on_it_and_lines_the_shaft_all_round(self):
        for past in (0.1, 0.3, 0.45):
            X, Y = np.meshgrid(np.linspace(-6.0, 0.0, 13), np.linspace(-4.0, 4.0, 17))
            v, tri = mesh.grid_mesh(X, Y, np.zeros(X.shape), np.ones(X.shape, bool), True)
            whole = {"floor": (v, mesh.normals(v, tri), tri)}
            box = (-2.6, -1.0, -past, 1.0)
            cut = shell_ways.cut_shafts(whole, [box], stops=[shell_ways.plan_box(built(9, 0, 0))])
            side = np.abs(v[:, 0]) < 1e-9
            self.assertTrue(np.allclose(cut["floor"][0][side], v[side]), "%s short of the side" % past)
            parts = shell_ways.lined(cut, cut, whole, [box], "down")
            below = loose_under(parts, built(9, 0, 0))
            wall = below[(below[:, 1] < -0.5) & (below[:, 1] > -4.5)]
            self.assertEqual(len(wall), 0, "%s short of the side" % past)

    def test_the_hole_check_looks_under_a_room_built_over_a_dry_cave(self):
        for x, y in PLACES:
            p = place([room(1, x, y), built(9, x, y)])
            (cx, cy) = p.rooms["9"].centre
            self.assertFalse(mesh.declared(StoreyField(p, 0), np.array([cx]), np.array([cy]))[0])
            p = place([water_room(1, x, y), built(9, x, y, bridge=True)])
            self.assertTrue(mesh.declared(StoreyField(p, 0), np.array([cx]), np.array([cy]))[0])
            p = place([room(1, x, y), built(9, x + 1, y)])
            (cx, cy) = p.rooms["9"].centre
            self.assertTrue(mesh.declared(StoreyField(p, 0), np.array([cx]), np.array([cy]))[0])


if __name__ == "__main__":
    unittest.main()
