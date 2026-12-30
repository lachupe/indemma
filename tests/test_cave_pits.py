import itertools
import json
import os
import sys
import unittest

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.cave_shell import formations, mesh, pits, rooms, space, step, zones  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.shared.cave_way_size import WAY_NARROW  # noqa: E402
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402
from tests.test_cave_shell import heights_over, place, room  # noqa: E402

AT, RADIUS, DEPTH = (0.0, -3.9), 2.4, 3.0
TOLD = {"1": {"at": AT, "radius": RADIUS, "depth": DEPTH}}
OVAL = {"1": {"at": (0.0, -4.45), "radius": (6.3, 1.85), "depth": DEPTH}}
TURNED = {"1": {"at": (-3.2, -3.4), "radius": (3.2, 1.7), "turn": 30.0, "depth": DEPTH}}
KINDS = {"round": TOLD, "oval": OVAL, "turned": TURNED}
BANK = {"wide": 3.0, "fall": 0.3, "rough": 0.05, "flat": {"toward": 180.0, "radius": 1.0}}
BANKED = {"1": TOLD["1"] | {"bank": BANK}}


def dug(told=TOLD, climbs=(), chamber=False):
    p = place([room(1, 10, 10, chamber=chamber), room(2, 11, 10), room(3, 10, 11)], [("1", "2"), ("1", "3")])
    p.pits = pits.pits_of(p.rooms, rooms.lines_by_room(p), climbs, told)
    return p


def ring(pit, radius):
    turn = np.linspace(0.0, 2.0 * np.pi, 96, endpoint=False)
    return pit.x + radius * np.cos(turn), pit.y + radius * np.sin(turn)


def round_it(pit, out, points=96):
    """Plan points `out` units off a pit's rim, all round it."""
    at = np.linspace(0.0, 2.0 * np.pi, points, endpoint=False)
    (a, b), east, north = pit.radii, np.cos(pit.turn), np.sin(pit.turn)
    away = np.hypot(np.cos(at) / a, np.sin(at) / b)
    along, across = np.cos(at) * (a + out / a / away), np.sin(at) * (b + out / b / away)
    return pit.x + along * east - across * north, pit.y + along * north + across * east


def ground(f, x, y):
    return mesh.floor_field(f, x, y, f(x, y), mesh.SEED)


def beneath(parts, x, y):
    return [h for name in ("floor", "end") if name in parts for h in heights_over(parts[name], x, y)]


def holes_under_the_rock(f, parts):
    xs, ys = f.grid()
    out = []
    for x in np.arange(xs[0] + 0.137, xs[-1], 0.7):
        for y in np.arange(ys[0] + 0.291, ys[-1], 0.7):
            rock = heights_over(parts["cap"], x, y) + heights_over(parts["rim"], x, y)
            if rock and not beneath(parts, x, y) and not heights_over(parts["bed"], x, y):
                out.append((round(float(x), 1), round(float(y), 1)))
    return out


def bed_over_the_floor(parts, steps=4):
    weights = np.array([(i / steps, j / steps, 1.0 - (i + j) / steps) for i in range(steps + 1) for j in range(steps + 1 - i)])
    v, tri = parts["bed"][0], parts["bed"][-1]
    out = []
    for x, h, z in np.einsum("sc,tcd->tsd", weights, v[tri]).reshape(-1, 3):
        ground = beneath(parts, x, -z)
        if ground and h > min(ground):
            out.append((round(float(x), 1), round(float(-z), 1), round(float(h - min(ground)), 3)))
    return out


def open_edges(part):
    tri = part[-1]
    edges, count = np.unique(np.sort(np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]]), axis=1), axis=0, return_counts=True)
    return edges[count == 1]


def turned_faces(part):
    v, tri = part[0], part[-1]
    return int((np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])[:, 1] >= 0.0).sum())


def lowest_open_edge(part):
    return float(part[0][open_edges(part), 1].min())


class Pits(unittest.TestCase):
    def test_the_floor_falls_to_the_pits_own_inside_a_steep_side(self):
        p = dug()
        f, pit = StoreyField(p, 0), p.pits[0]
        for radius in (0.0, RADIUS - pit.rough - pit.run - 0.01):
            low = ground(f, *ring(pit, radius))
            self.assertLess(float(np.abs(low + DEPTH).max()), pit.rough)

    def test_a_bank_falls_gently_to_the_rim_with_one_flat_place_and_leaves_the_walk(self):
        p, plain = dug(BANKED), dug({})
        f, before, pit = StoreyField(p, 0), StoreyField(plain, 0), p.pits[0]
        at = pit.flat_middle
        flat = ground(f, *(at[k] + 0.6 * (BANK["flat"]["radius"]) * turn for k, turn in enumerate(np.array(ring(pits.Sunk(0, 0.0, 0.0, 0.0, 0.0), 1.0)))))
        self.assertLess(float(np.ptp(flat)), 1e-6)
        self.assertLess(float(flat.max()), float(ground(before, *at)) - BANK["fall"] / 2.0)
        for line in f.lines:
            x, y = np.linspace(line[0], line[2], 40), np.linspace(line[1], line[3], 40)
            np.testing.assert_allclose(ground(f, x, y), ground(before, x, y), atol=0.1)
        rim, out = (ground(f, *ring(pit, RADIUS + off)) for off in (0.1, BANK["wide"] - 0.1))
        self.assertLess(float(rim.mean()), float(out.mean()) - BANK["fall"] / 3.0)

    def test_a_bank_nobody_could_walk_is_refused(self):
        for change in ({"fall": 1.0}, {"rough": 0.5}, {"flat": {"toward": 0.0, "radius": 2.0}}, {"flat": {}}):
            with self.assertRaisesRegex(ValueError, "pit in 1"):
                dug({"1": TOLD["1"] | {"bank": BANK | change}})

    def test_the_walk_round_a_pit_is_hollow_and_keeps_its_floor(self):
        p, plain = dug(), dug({})
        f, before, pit = StoreyField(p, 0), StoreyField(plain, 0), p.pits[0]
        for radius in np.linspace(RADIUS, RADIUS + space.WALK_CLEAR - 0.05, 6):
            x, y = ring(pit, radius)
            self.assertTrue((f(x, y) < 0.0).all())
            self.assertGreater(float(ground(f, x, y).min()), -0.05)
        for line in f.lines:
            x, y = np.linspace(line[0], line[2], 40), np.linspace(line[1], line[3], 40)
            np.testing.assert_allclose(ground(f, x, y), ground(before, x, y), atol=0.1)

    def test_nobody_stands_over_a_pit_or_on_its_rim(self):
        p, plain = dug(), dug({})
        f, pit, r = StoreyField(p, 0), p.pits[0], p.rooms["1"]
        rows, stand = zones.floor_mask(f, r)
        cells = [(r.centre[0] - r.half[0] + i + 0.5, r.centre[1] + r.half[1] - j - 0.5)
                 for j, row in enumerate(rows) for i, cell in enumerate(row) if cell == "1"]
        self.assertGreater(len(cells), zones.LEAST)
        self.assertGreaterEqual(min(float(pit.off(x, y)) for x, y in cells), zones.CLEAR)
        self.assertGreaterEqual(float(pit.off(r.centre[0] + stand[0], r.centre[1] - stand[1])), zones.CLEAR)
        before, _stand = zones.floor_mask(StoreyField(plain, 0), r)
        self.assertGreater("".join(before).count("1"), "".join(rows).count("1"))

    def test_an_ovals_rim_lies_as_far_off_as_it_is(self):
        for name, told in KINDS.items():
            pit = dug(told).pits[0]
            for out in (-0.4, 0.0, 0.7, space.WALK_CLEAR, 9.0):
                with self.subTest(name, out=out):
                    np.testing.assert_allclose(pit.off(*round_it(pit, out)), out, atol=1e-5)
            rim = round_it(pit, 0.0, 20000)
            for east, north in ((0.0, 0.0), (1.1, 0.0), (0.0, 0.9), (-2.3, 0.4), (3.0, -2.0), (7.0, 0.0)):
                with self.subTest(name, at=(east, north)):
                    nearest = float(np.hypot(rim[0] - pit.x - east, rim[1] - pit.y - north).min())
                    self.assertAlmostEqual(abs(float(pit.off(pit.x + east, pit.y + north))), nearest, 4)
            self.assertLess(float(pit.off(pit.x, pit.y)), 0.0)

    def test_equal_axes_are_the_round_pit_whatever_the_turn(self):
        x, y = np.meshgrid(np.arange(150.0, 170.0, 0.37), np.arange(150.0, 170.0, 0.41))
        plain, equal = dug(), dug({"1": {**TOLD["1"], "radius": (RADIUS, RADIUS), "turn": 30.0}})
        np.testing.assert_array_equal(plain.pits[0].off(x, y), np.hypot(x - plain.pits[0].x, y - plain.pits[0].y) - RADIUS)
        np.testing.assert_array_equal(plain.pits[0].off(x, y), equal.pits[0].off(x, y))
        np.testing.assert_array_equal(StoreyField(plain, 0)(x, y), StoreyField(equal, 0)(x, y))

    def test_a_pit_of_every_shape_is_whole_and_leaves_the_walk(self):
        for name, told in KINDS.items():
            with self.subTest(name):
                p = dug(told)
                f, pit, r = StoreyField(p, 0), p.pits[0], p.rooms["1"]
                self.assertLess(abs(float(ground(f, np.array([pit.x]), np.array([pit.y]))[0]) + DEPTH), pit.rough)
                for out in (0.0, 0.6, space.WALK_CLEAR - 0.05):
                    x, y = round_it(pit, out)
                    self.assertTrue((f(x, y) < 0.0).all(), out)
                    self.assertGreater(float(ground(f, x, y).min()), -0.05)
                self.assertGreaterEqual(min(pit.line_off(line) for line in rooms.lines_by_room(p)["1"]), space.WALK_CLEAR - pits.SLACK)
                rows, stand = zones.floor_mask(f, r)
                cells = [(r.centre[0] - r.half[0] + i + 0.5, r.centre[1] + r.half[1] - j - 0.5)
                         for j, row in enumerate(rows) for i, cell in enumerate(row) if cell == "1"]
                self.assertGreaterEqual(min(float(pit.off(x, y)) for x, y in [*cells, (r.centre[0] + stand[0], r.centre[1] - stand[1])]), zones.CLEAR)
                parts = step.storey_parts(f, p, 0)
                self.assertEqual([len(edges) for edges in mesh.loose_edges(f, parts)], [0, 0])
                self.assertLess(float(parts["floor"][0][:, 1].min()), pit.rough - DEPTH)
                self.assertEqual(bed_over_the_floor(parts), [])
                self.assertEqual(holes_under_the_rock(f, parts), [])
                self.assertGreater(lowest_open_edge(parts["bed"]), -DEPTH / 2.0)

    def test_the_slave_pit_leaves_its_ways_whole_and_holds_its_mats(self):
        root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
        with open(os.path.join(root, "data", "cave_shell_pilot.json"), encoding="utf-8") as told, \
                open(os.path.join(root, "data", "overlays", "readings.json"), encoding="utf-8") as read:
            row, props = json.load(told)["pits"]["9427"], json.load(read)["rooms"]["mume:12069394"]["hand"]
        r = room(9427, 10, 10)
        (x, y), pit = r.centre, pits.pits_of({r.id: r}, {}, (), {r.id: row})[0]
        for line in (((x - r.half[0], y), (x + r.half[0], y)), ((x, y), (x, y + r.half[1]))):
            self.assertGreaterEqual(pit.line_off(line), WAY_NARROW - pits.SLACK)
        offs = {kind: [float(pit.off(x + p["at"][0], y + p["at"][1])) for p in props if p["prop"] == kind] for kind in ("bedroll:orcish", "barricade")}
        self.assertEqual([len(found) for found in offs.values()], [4, 2])
        self.assertLess(max(offs["bedroll:orcish"]), -pit.run - pit.rough)
        self.assertGreater(min(offs["barricade"]), 0.0)

    def test_a_pits_water_lies_under_its_rim_and_fills_its_hollow(self):
        p = dug({"1": BANKED["1"] | {"water": 0.45}})
        f, pit = StoreyField(p, 0), p.pits[0]
        face = np.array(pits.waters(f, mesh.FLOOR_OVER)[0])
        level = pit.floor + mesh.FLOOR_OVER - 0.45
        np.testing.assert_allclose(face[:, 1], level, atol=1e-3)
        np.testing.assert_allclose(pit.off(face[:, 0], -face[:, 2]), 0.0, atol=2e-3)
        self.assertGreater(float(ground(f, *round_it(pit, 0.05)).min()), level)
        self.assertLess(float(ground(f, *ring(pit, 0.5 * RADIUS)).max()), level)
        self.assertEqual(pits.waters(StoreyField(dug(BANKED), 0), mesh.FLOOR_OVER), [])
        for water in (0.3, DEPTH):
            self.assertRaisesRegex(ValueError, "its water", dug, {"1": BANKED["1"] | {"water": water}})

    def test_the_rim_is_broken(self):
        p = dug()
        f, pit = StoreyField(p, 0), p.pits[0]
        self.assertGreater(float(np.ptp(ground(f, *ring(pit, RADIUS - 0.5)))), DEPTH * 0.2)

    def test_the_rock_stays_whole_and_no_bed_lies_over_the_pit(self):
        p = dug()
        f, pit = StoreyField(p, 0), p.pits[0]
        parts = step.storey_parts(f, p, 0)
        self.assertEqual([len(edges) for edges in mesh.loose_edges(f, parts)], [0, 0])
        v, _n, _tri = parts["floor"]
        self.assertLess(float(v[:, 1].min()), pit.rough - DEPTH)
        self.assertEqual(bed_over_the_floor(parts), [])

    def test_the_rock_cut_away_beside_a_pit_shows_its_bed_and_never_a_hole(self):
        f = StoreyField(dug(), 0)
        parts = mesh.build(f)
        self.assertEqual(holes_under_the_rock(f, parts), [])
        self.assertGreater(lowest_open_edge(parts["bed"]), -DEPTH / 2.0)

    def test_no_face_of_the_floor_is_turned_by_drawing_it_onto_the_lines(self):
        for name, told in KINDS.items():
            with self.subTest(name):
                p = dug(told)
                self.assertEqual(turned_faces(step.storey_parts(StoreyField(p, 0), p, 0)["floor"]), 0)

    def test_the_built_floor_is_cut_along_the_rim(self):
        p = dug()
        f, pit = StoreyField(p, 0), p.pits[0]
        v, _n, _tri = step.storey_parts(f, p, 0)["floor"]
        into = pit.into(v[:, 0], -v[:, 2])
        on_rim, beside = np.abs(into) < 0.03, (np.abs(into) >= 0.03) & (np.abs(into) < 0.1)
        self.assertGreater(int(on_rim.sum()), 30)
        self.assertLess(int(beside.sum()), int(on_rim.sum()) // 10)

    def test_a_room_away_from_the_pit_is_drawn_as_it_was(self):
        x, y = np.meshgrid(np.arange(168.0, 184.0, 0.5), np.arange(180.0, 184.0, 0.5))
        new, old = StoreyField(dug(), 0), StoreyField(dug({}), 0)
        np.testing.assert_array_equal(new(x, y), old(x, y))
        np.testing.assert_array_equal(ground(new, x, y), ground(old, x, y))

    def test_nothing_grows_on_a_pits_rim(self):
        p = dug(chamber=True)
        f, pit = StoreyField(p, 0), p.pits[0]
        r = p.rooms["1"]
        for piece in formations.room_pieces(f, r):
            kind = (formations.KINDS + [formations.STONE, formations.RIM])[formations.INDEX[piece["kind"]]]
            if kind.place != "ceiling":
                self.assertGreater(float(pit.off(r.centre[0] + piece["x"], r.centre[1] - piece["z"])), 0.0)

    def test_a_pit_that_breaks_its_room_or_the_walk_is_refused(self):
        for changed in ({"at": (0.0, 0.0)}, {"at": (3.0, 0.0)}, {"at": (0.0, -5.0)}, {"radius": 1.0}, {"depth": 0.0}):
            self.assertRaises(ValueError, dug, {"1": {**TOLD["1"], **changed}})
        for changed in ({"at": (0.0, -3.0)}, {"radius": (6.3, 2.5)}, {"radius": (6.3, 1.2)}, {"turn": 90.0}):
            self.assertRaises(ValueError, dug, {"1": {**OVAL["1"], **changed}})
        self.assertRaises(ValueError, dug, TOLD, {"1"})
        self.assertEqual(dug({"77": TOLD["1"]}).pits, [])

    def test_a_pit_over_another_room_is_refused(self):
        for (name, pit), (east, storeys, refused) in itertools.product(KINDS.items(), ((10, 1, True), (10, 2, False), (12, 1, False))):
            p = dug(pit)
            low = room(4, east, 10)
            low.storey, low.floor = -storeys, -storeys * LEVEL_HEIGHT
            told = {**p.rooms, "4": low}, rooms.lines_by_room(p), (), pit
            with self.subTest(name, east=east, storeys=storeys):
                if refused:
                    self.assertRaisesRegex(ValueError, "room 4 lies under it", pits.pits_of, *told)
                else:
                    self.assertEqual(pits.pits_of(*told), p.pits)


if __name__ == "__main__":
    unittest.main()
