"""Every hall told in data/cave_shell_pilot.json `isles`, built from the rooms as data/overlays/layout_hand.json lays them: the guard takes it, its
hollow is closed, no line of sight at one of its sides goes through the rock beside an opening, and a round stair in an opening's recess has room for
its treads, its rail and a walker's head.

    python3 -m unittest tests.test_cave_hall_as_laid
"""
import json
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.cave_shell import isles, mesh, openings, space  # noqa: E402
from bake.cave_shell import rooms as R  # noqa: E402
from bake.cave_shell.field import StoreyField  # noqa: E402
from bake.inputs import hillside_spec  # noqa: E402
from bake.shared import mapxml, way_shape  # noqa: E402
from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402
from bake.shared.grid import LEVEL_HEIGHT  # noqa: E402
from bake.shared.keys import room_key  # noqa: E402
from tests.test_cave_shell import place, segment_hits  # noqa: E402

MAP = os.path.join(ROOT, "data", "map")
EVERY = 1.0
OFF_GRID = 0.37
STEP = 0.5
DEEPEST = 20.0
OPEN_AIR = 9.0
PAST_SIDE = 30.0
LOW, TOP_OFF = 0.7, 2.0
CLEAR = 0.6
HOLE_WIDE, HOLE_HIGH = 2.4, 3.0
STAIR_FOOT, STAIR_HEAD = 0.3, 2.2
STAIR_EVERY, STAIR_BEARINGS = 0.25, 72


def read(*path):
    with open(os.path.join(ROOT, *path), encoding="utf-8") as handle:
        return json.load(handle)


def laid(pilot):
    """{hall: its Place}: the frame's rooms a storey under, on and over the hall as the hand lays them, joined by the map's level ways."""
    layout, seeds = read("data", "overlays", "layout_hand.json")["rooms"], list(mapxml.rooms_of(MAP))
    hills = hillside_spec.on_map(MAP)
    names = {str(r.id): {"server": r.server, "exits": [(e.dir, [str(t) for t in e.to], e.flags) for e in r.exits]} for r in seeds}
    stood = {}
    for key, said in names.items():
        entry = layout.get(room_key(key, said["server"]), {})
        local = entry.get("local", {})
        if "at" in local and "space" in local:
            stood[key] = (local["space"], local["at"], entry.get("size", {}).get("cells", (1.0, 1.0)))
    out = {}
    finish = {str(k): form for form in R.FINISHES for k in pilot["finish"].get(form, ())}
    for name, row in pilot["isles"].items():
        cave = {str(k) for k in row["rooms"]}
        frame, (_x, _y, level), _cells = stood[row["rooms"][0]]
        hill, rooms = hills.get(frame), {}
        for key, (at_frame, (x, y, z), (wide, deep)) in stood.items():
            if at_frame != frame or abs(z - level) > 1:
                continue
            shell = key in cave
            floor = float(hill.floor(key, x, y)) if hill is not None and hill.holds(key) else 0.0
            rooms[key] = R.Room(key, "Cavern", "CAVERN", x - wide / 2.0, y - deep / 2.0, wide, deep, int(z), floor, "", finish.get(key, "natural") if shell else "built", shell)
        ways = {(a, b, d) for a in cave for d, far, _flags in names[a]["exits"] if d in R.STEP for b in far if b in rooms}
        p = place(list(rooms.values()), sorted({tuple(sorted((a, b))) for a, b, _d in ways if b in cave}))
        p.stubs.extend((a, R.STEP[d], "open", b) for a, b, d in sorted(ways) if b not in cave)
        space.fill(p, names, pilot)
        p.isles = isles.isles_of(p.rooms, names, p.links, {name: row}, hill)
        out[name] = p
    return out


def round_stairs(p, pilot):
    """[(room, (x, y) of its middle, the radius of its rail's outside, the floor it climbs to)] of the round stairs up out of the rooms in a recess open above."""
    layout = read("data", "overlays", "layout_hand.json")["rooms"]
    out, beside = [], isles.under_open(p.rooms, pilot)
    for r in mapxml.rooms_of(MAP):
        key = str(r.id)
        if key not in beside:
            continue
        end, room = layout[room_key(key, r.server)]["place"]["exit:up"], p.rooms[key]
        far = p.rooms[next(str(t) for e in r.exits if e.dir == "up" for t in e.to)]
        x0, y0, x1, y1 = isles.rect(room)
        middle = ((x0 + x1) / 2.0 + end["at"][0] * (x1 - x0) / CELL, (y0 + y1) / 2.0 + end["at"][1] * (y1 - y0) / CELL)
        rail = way_shape.size("winding")[0] * end["scale"] / 2.0 + way_shape.opening_margin() + way_shape.number("grand_post")
        out.append((key, middle, rail, (far.storey - room.storey) * LEVEL_HEIGHT + far.floor))
    return out


def rock_near(parts, middle, reach, low, high):
    """[(bearing, height)] of the level lines from the axis at `middle` out to `reach` that meet a face of `parts`."""
    axis = np.array((middle[0], -middle[1]))
    corners = np.concatenate([part[0][np.asarray(part[-1], int).reshape(-1, 3)] for part in parts.values() if len(part[-1])])
    flat = corners[:, :, [0, 2]]
    corners = corners[((flat.min(axis=1) <= axis + reach) & (flat.max(axis=1) >= axis - reach)).all(axis=1)]
    points, tri = corners.reshape(-1, 3), np.arange(3 * len(corners)).reshape(-1, 3)
    out = []
    for height in np.arange(low, high, STAIR_EVERY):
        for bearing in np.arange(STAIR_BEARINGS) * 360.0 / STAIR_BEARINGS:
            east, south = np.cos(np.radians(bearing)) * reach, -np.sin(np.radians(bearing)) * reach
            if segment_hits((axis[0], height, axis[1]), (axis[0] + east, height, axis[1] + south), points, tri).any():
                out.append((float(bearing), round(float(height), 2)))
    return out


def side_rays(f, hall, floor, dark):
    """[(name of the side, along it, height over the floor, start, end)] of level sight lines square to the sides of `hall`, from OPEN_AIR inside its hollow
    to past the side; none through or beside an opening."""
    x0, y0, x1, y1 = hall.boxes[0]
    off = np.arange(OFF_GRID, DEEPEST + OPEN_AIR, STEP)
    out = []
    for name, (corner, along, way) in openings.SIDES.items():
        start = (x1 if corner[0] else x0, y1 if corner[1] else y0)
        for s in np.arange(OFF_GRID, (x1 - x0 if along[0] else y1 - y0), EVERY):
            hollow = f(start[0] + along[0] * s - way[0] * off, start[1] + along[1] * s - way[1] * off) < 0.0
            clear = [i for i in range(1, len(off) - int(OPEN_AIR / STEP)) if hollow[i:i + int(OPEN_AIR / STEP) + 1].all()]
            if hollow[0] or not clear:
                continue
            for rise in np.arange(LOW, dark - TOP_OFF, EVERY):
                if any(o.out == way and openings.within(o, np.array([s]), np.array([rise]))[0] > -CLEAR for o in hall.openings):
                    continue
                ends = [(start[0] + along[0] * s + way[0] * d, floor + rise, -(start[1] + along[1] * s + way[1] * d)) for d in (-off[clear[0]] - OPEN_AIR, PAST_SIDE)]
                out.append((name, float(s), float(rise), *ends))
    return out


def faces_met(lines, parts):
    """For each (start, end) of `lines`, all of them square to the axes: the faces of `parts` {name: (points, .., triangles)} it meets, nearest first,
    1 for a front and -1 for a back."""
    corners = np.concatenate([part[0][np.asarray(part[-1], int).reshape(-1, 3)] for part in parts.values() if len(part[-1])])
    low, high = corners.min(axis=1), corners.max(axis=1)
    out, rows = [], {}
    for start, end in lines:
        a, b = np.array(start, float), np.array(end, float)
        still = np.flatnonzero(np.isclose(a, b))
        key = (*still, *a[still].round(6))
        if key not in rows:
            rows[key] = np.flatnonzero(((low[:, still] <= a[still]) & (high[:, still] >= a[still])).all(axis=1))
        tri = corners[rows[key]]
        tri = tri[segment_hits(a, b, tri.reshape(-1, 3), np.arange(3 * len(tri)).reshape(-1, 3))]
        normal = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
        past = (normal * (tri[:, 0] - a)).sum(axis=1) / (normal @ (b - a))
        out.append(np.sign(normal @ (b - a)).astype(int)[np.argsort(past)].tolist())
    return out


def from_the_air(rays, parts, floor):
    """The `rays` that do not start inside the rock of a wall leaning in: straight down from there, every back has its front and the floor is left over."""
    ground = {part: parts[part] for part in parts if part not in ("bed", "cap", "rim")}
    down = faces_met([(ray[3], (ray[3][0], floor - PAST_SIDE, ray[3][2])) for ray in rays], ground)
    return [ray for ray, faces in zip(rays, down, strict=True) if sum(faces) > 0]


def seen_through(rays, parts):
    """The `rays` that meet no front of a face of `parts`: the back of one is not drawn, so the eye looks out of the rock there."""
    return [ray for ray, faces in zip(rays, faces_met([ray[3:] for ray in rays], parts), strict=True) if 1 not in faces]


def holed(parts, ray):
    """`parts` without the faces round `ray`, HOLE_WIDE by HOLE_HIGH, from its start to its end."""
    start, end = np.array(ray[3], float), np.array(ray[4], float)
    flat = 0 if start[0] == end[0] else 2
    out = {}
    for part, (points, *more, tri) in parts.items():
        tri = np.asarray(tri, int).reshape(-1, 3)
        middle = points[tri].mean(axis=1)
        way = 2 - flat
        low, high = sorted((start[way], end[way]))
        gone = (np.abs(middle[:, flat] - start[flat]) < HOLE_WIDE / 2.0) & (np.abs(middle[:, 1] - start[1]) < HOLE_HIGH / 2.0)
        out[part] = (points, *more, tri[~(gone & (middle[:, way] > low) & (middle[:, way] < high))])
    return out


class HallAsLaid(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.built, cls.stairs, pilot = {}, {}, read("data", "cave_shell_pilot.json")
        for name, p in laid(pilot).items():
            cls.stairs[name] = round_stairs(p, pilot)
            hall = p.isles[0]
            f = StoreyField(p, hall.storey)
            floor = isles.floor_of(f)
            dark = min(isles.overhead(p.rooms[k]) for k in hall.rooms)
            parts = mesh.build(f)
            cls.built[name] = (f, hall, floor, parts, from_the_air(side_rays(f, hall, floor, dark), parts, floor))

    def test_the_hollow_is_closed(self):
        for name, (f, _hall, _floor, parts, _rays) in self.built.items():
            with self.subTest(hall=name):
                self.assertEqual([len(part) for part in mesh.loose_edges(f, parts)], [0, 0])

    def test_every_parapet_asked_for_has_its_lip(self):
        for name, (_f, hall, floor, parts, _rays) in self.built.items():
            with self.subTest(hall=name):
                self.assertEqual(len(openings.lips([hall], floor, parts["floor"])), sum(o.parapet for o in hall.openings))

    def test_a_round_stair_in_a_recess_stands_clear_of_the_rock(self):
        self.assertTrue(any(self.stairs.values()))
        for name, (_f, _hall, floor, parts, _rays) in self.built.items():
            for room, middle, rail, top in self.stairs[name]:
                with self.subTest(hall=name, room=room):
                    self.assertEqual(rock_near(parts, middle, rail + CLEAR, floor + STAIR_FOOT, top + STAIR_HEAD), [])

    def test_no_line_of_sight_goes_through_a_side(self):
        for name, (_f, _hall, _floor, parts, rays) in self.built.items():
            with self.subTest(hall=name):
                self.assertTrue(rays)
                self.assertEqual([ray[:3] for ray in seen_through(rays, parts)], [])

    def test_a_hole_cut_beside_an_opening_is_seen(self):
        for name, (_f, hall, _floor, parts, rays) in self.built.items():
            cut = 0
            for o in hall.openings:
                middle = o.height / 2.0 + max((rise for _at, rise in o.sill), default=0.0)
                own = [ray for ray in rays if openings.SIDES[ray[0]][2] == o.out]
                beside = {side: [ray for ray in own if 0.0 < side * (ray[1] - o.at) - o.width / 2.0 - HOLE_WIDE / 2.0 < HOLE_WIDE] for side in (-1, 1)}
                for side, near in beside.items():
                    if not near:
                        continue
                    ray = min(near, key=lambda r, middle=middle: abs(r[2] - middle))
                    cut += 1
                    with self.subTest(hall=name, opening=o.name, side=side, at=ray[1], rise=ray[2]):
                        self.assertIn(ray[:3], [seen[:3] for seen in seen_through([ray], holed(parts, ray))])
            self.assertTrue(cut)


if __name__ == "__main__":
    unittest.main()
