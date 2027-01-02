"""The cave shell's rules on made-up maps (FEAT.212): what any correct shell holds, whatever the map.

    python3 -m unittest tests/test_cave_shell.py
"""
import os
import re
import sys
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake import play_zones  # noqa: E402
from bake.cave_shell import checks, formations, mesh, outline, packing, rooms as R, secrets, space, tone, zones  # noqa: E402
from bake.cave_shell.field import BUILT_CEILING, STUB_PAST, StoreyField, segment  # noqa: E402
from bake.tiles import pack  # noqa: E402
from bake.cave_shell.query import STAND, WAY_HALF, CaveQuery  # noqa: E402


def room(k, x, y, name="Cavern", owner="natural", chamber=True, **more):
    return R.Room(str(k), name, "CAVERN", x - 0.5, y - 0.5, 1.0, 1.0, 0, 0.0, "", owner, chamber, **more)


def place(rooms, ways=()):
    p = R.Place("test", {r.id: r for r in rooms})
    joined = set()
    for a, b in ways:
        p.links.append((a, b, "open", R.walking_path(p.rooms[a], p.rooms[b])))
        joined.add(frozenset((a, b)))
    shell = list(p.rooms.values())
    for i, a in enumerate(shell):
        for b in shell[i + 1:]:
            side = R.shared_side(a, b)
            if side and frozenset((a.id, b.id)) not in joined:
                p.ribs.append((a.id, b.id, side))
    return p


def frame_row(r):
    """{id: its frame row} (FrameGeometry.of()) of made-up room `r`."""
    return {r.id: [r.west, r.south, r.width, r.height, r.storey, r.floor, 1.0, "kkkk", "underground" if r.shell else (r.sky or "roofed"),
                   r.terrain, "", ""]}


def way_edge(room, side, far):
    """An edge table row of a level way out of `room` across its `side` into room `far`."""
    back = {"north": "south", "south": "north", "east": "west", "west": "east"}[side]
    return {"a": room, "b": far, "dir_a": side, "dir_b": back, "exit_a": True, "exit_b": True, "kind": "drawn", "passage": "into-space"}


def segment_hits(p0, p1, v, tri):
    from bake.tools import cave_shell_census as C
    return C.segment_hits(p0, p1, v, tri)


def water_room(k, x, y):
    wet = room(k, x, y)
    wet.terrain = "WATER"
    return wet


def heights_over(part, x, y):
    v, tri = part[0], part[-1]
    hit = tri[segment_hits((x, 1000.0, -y), (x, -1000.0, -y), v, tri)]
    out = []
    for a, b, c in v[hit]:
        n = np.cross(b - a, c - a)
        if abs(n[1]) > 1e-9:
            out.append(float(a[1] - (n[0] * (x - a[0]) + n[2] * (-y - a[2])) / n[1]))
    return out


ENDS = ("end", "end_high")


def first_hit(parts, start, end):
    """The name of the mesh part the segment start -> end (x, height, -y) meets first, None where it meets none."""
    a, d = np.asarray(start, float), np.subtract(end, start)
    best = (np.inf, None)
    for name, (v, _n, tri) in parts.items():
        tri = tri[segment_hits(start, end, v, tri)]
        for p, q, r in v[tri]:
            normal = np.cross(q - p, r - p)
            best = min(best, (float(np.dot(p - a, normal) / np.dot(d, normal)), name), key=lambda row: row[0])
    return best[1]


def broken(f):
    xs, ys = f.grid()
    X, Y = np.meshgrid(xs, ys)
    loops = [f.soften(outline.resample(l, 1.0)) for l in outline.outline(xs, ys, f(X, Y))]
    bad, _ = checks.check(f, loops)
    return {k: v for k, v in bad.items() if v}


class Rules(unittest.TestCase):
    def test_every_finish_keeps_walks_in_the_hollow_and_ribs_in_rock(self):
        for owner in ("natural", "rough", "finished"):
            p = place([room(1, 10, 10, owner=owner), room(2, 11, 10, owner=owner), room(3, 11, 11, owner=owner), room(4, 10, 11, owner=owner)],
                      [("1", "2"), ("2", "3"), ("3", "4")])
            self.assertEqual(broken(StoreyField(p, 0)), {}, owner)

    def test_a_natural_caves_wall_keeps_its_hollows_away_from_openings_and_tunnels(self):
        for x, y in ((10, 10), (23, 7), (41, 30)):
            f = StoreyField(place([room(1, x, y, ceiling=6.0)]), 0)
            v = mesh.build(f)["walls"][0]
            self.assertGreater(float(f(v[:, 0], -v[:, 2]).max()), 0.2, (x, y))

    def test_a_wall_faces_the_room_and_an_exit_has_none(self):
        q = CaveQuery(StoreyField(place([room(1, 10, 10), room(2, 11, 10)], [("1", "2")]), 0))
        spot = q.wall_spot("1", "w")
        self.assertIsNotNone(spot)
        self.assertLess(spot["x"], q.rooms["1"].centre[0])
        self.assertGreater(spot["facing"][0], 0.5)
        self.assertIsNone(q.wall_spot("1", "e"))

    def test_a_door_sits_on_a_way_and_nowhere_else(self):
        q = CaveQuery(StoreyField(place([room(1, 10, 10), room(2, 11, 10)], [("1", "2")]), 0))
        seat = q.door_seat("1", "e")
        self.assertAlmostEqual(seat["x"], q.rooms["1"].centre[0] + 8.0, places=3)
        self.assertGreater(seat["width"], 2.0)
        self.assertIsNone(q.door_seat("1", "n"))

    def test_a_free_spot_is_clear_of_rock_and_the_walk(self):
        q = CaveQuery(StoreyField(place([room(1, 10, 10), room(2, 11, 10)], [("1", "2")]), 0))
        spots = q.free_spots("1", 0.6)
        self.assertTrue(spots)
        for x, y in spots[:20]:
            self.assertGreaterEqual(q.depth(x, y), 0.6 - 1e-6)
            self.assertFalse(q.walking(x, y))

    def test_a_vast_place_is_seen_past_its_rooms_but_not_walked_and_spares_other_rooms(self):
        p = place([room(1, 10, 10, hall="h", reach={"e": 40.0, "s": 40.0}), room(2, 13, 10)])
        q = CaveQuery(StoreyField(p, 0))
        far = (q.rooms["1"].centre[0] + 22.0, q.rooms["1"].centre[1] - 22.0)
        self.assertTrue(q.inside(*far))
        self.assertFalse(q.walking(*far))
        other = q.rooms["2"]
        self.assertLess(q.depth(other.centre[0] - other.half[0] - 1.0, other.centre[1]), 0.0)

    def test_the_rock_top_stays_low_under_a_huge_ceiling(self):
        p = place([room(1, 10, 10, unseen=True), room(2, 11, 10, unseen=True)], [("1", "2")])
        parts = mesh.build(StoreyField(p, 0))
        self.assertLessEqual(parts["walls"][0][:, 1].max(), p.top + 1e-6)
        self.assertLessEqual(parts["cap"][0][:, 1].max(), p.top + mesh.CAP_OVER + 0.5 + 1e-6)
        self.assertGreater(parts["walls_high"][0][:, 1].max(), 10.0)

    def test_the_ground_is_flat_where_figures_walk_and_rises_away_from_it(self):
        p = place([room(1, 10, 10), room(2, 11, 10)], [("1", "2")])
        f = StoreyField(p, 0)
        xs, ys = f.grid()
        X, Y = np.meshgrid(xs, ys)
        F = f(X, Y)
        H = mesh.floor_field(f, X, Y, F, 7.0)
        on_line = (np.abs(Y - p.rooms["1"].centre[1]) < 0.5) & (X >= p.rooms["1"].centre[0]) & (X <= p.rooms["2"].centre[0])
        self.assertLess(float(np.abs(H[on_line] - mesh.FLOOR_OVER).max()), 1e-6)
        self.assertGreaterEqual(float(H[F < 0].min()), mesh.FLOOR_OVER - 1e-6)
        self.assertGreater(float(H[F < 0].max()), 0.2)

    def test_a_floor_model_stands_on_its_rooms_floor_nowhere_under_the_drawn_ground(self):
        from dataclasses import replace
        for p in (place([room(1, 10, 10)]), place([replace(room(1, 10, 10), floor=1.5), room(2, 11, 10)], [("1", "2")])):
            r = p.rooms["1"]
            (cx, cy), (hx, hy) = r.centre, r.half
            p.floor_models = [("1", (x - 1.2, y - 0.8, x + 1.2, y + 0.8)) for x, y in
                              ((cx - hx + 2.0, cy - hy + 2.0), (cx + hx - 2.5, cy), (cx, cy + hy - 1.5))]
            f = StoreyField(p, 0)
            for _k, (x0, y0, x1, y1) in p.floor_models:
                X, Y = np.meshgrid(np.linspace(x0, x1, 13), np.linspace(y0, y1, 9))
                ground = mesh.floor_field(f, X, Y, f(X, Y), mesh.SEED) - r.floor
                self.assertLessEqual(float(ground.max()), mesh.FLOOR_OVER + 1e-6, (len(p.rooms), x0, y0))

    def test_the_floor_models_are_the_gems_drawn_on_a_shell_rooms_floor_where_their_row_stands_them(self):
        from unittest import mock
        from bake.inputs import hand_layers
        from bake.sockets import socket_bed
        rooms = {"1": room(1, 10, 10), "2": room(2, 11, 10, owner="built")}
        names = {"1": {"server": "11", "exits": [], "hidden": []}, "2": {"server": "12", "exits": [], "hidden": []}}
        gem = {"socket": "floor", "gem": "object_model", "piece": "plate", "cells": [1, 1], "turn": 90, "scale": 1.0}
        gems = [dict(gem, id="on-shell", rooms={"mume:11": "on"}, at=[-3.0, 2.0]), dict(gem, id="on-built", rooms={"mume:12": "on"}, at=[0.0, 0.0])]
        with mock.patch.object(hand_layers, "gems", lambda: gems), \
                mock.patch.object(socket_bed, "gem_pieces", lambda: {"plate": {"size": [4.0, 2.0], "floor": 0.0, "sink": 0.0}}):
            got = R.floor_models(rooms, names)
        self.assertEqual([k for k, _box in got], ["1"])
        (x0, y0, x1, y1), (cx, cy) = got[0][1], rooms["1"].centre
        self.assertAlmostEqual((x0 + x1) / 2.0, cx - 3.0)
        self.assertAlmostEqual((y0 + y1) / 2.0, cy + 2.0)
        self.assertGreater(y1 - y0, x1 - x0)

    def test_a_model_is_no_second_floor_where_the_rock_draws_one(self):
        rooms = {"1": room(1, 10, 10), "2": room(2, 11, 10, owner="built")}
        row = {"id": "gem.test", "drawn": True, "rooms": {"2": "on"}, "floor_of": ["2"]}
        self.assertEqual(R.floor_models(rooms, {}, [row]), [])
        with self.assertRaisesRegex(ValueError, "gem.test: floor_of names 1"):
            R.floor_models(rooms, {}, [dict(row, floor_of=["1", "2"])])
        self.assertEqual(R.floor_models(rooms, {}, [dict(row, floor_of=["1"], drawn=False)]), [])

    def test_a_vast_place_has_its_heart_in_the_hollow_past_its_rooms(self):
        p = place([room(1, 10, 10, hall="h", reach={"e": 80.0, "s": 80.0})])
        f = StoreyField(p, 0)
        heart = mesh.hearts(f)["h"]
        q = CaveQuery(f)
        self.assertTrue(q.inside(heart["x"], heart["y"], 1.0))
        self.assertFalse(q.walking(heart["x"], heart["y"]))
        for run in heart["veils"]:
            for x, y, _ in run:
                self.assertTrue(q.inside(x, y, 1.0))
        self.assertTrue(heart["veils"])
        self.assertGreater(heart["range"], float(np.hypot(heart["x"] - p.rooms["1"].centre[0], heart["y"] - p.rooms["1"].centre[1])))

    def test_the_rocks_top_cut_away_shows_the_bed_under_it_and_never_a_hole(self):
        caves = (place([room(1, 10, 10)]), place([room(1, 10, 10), room(2, 11, 10), room(3, 11, 11)], [("1", "2"), ("2", "3")]),
                 place([room(1, 10, 10, owner="finished"), room(2, 12, 11, owner="rough")]),
                 place([room(1, 10, 10), water_room(2, 11, 10)], [("1", "2")]))
        for n, p in enumerate(caves):
            f = StoreyField(p, 0)
            parts = mesh.build(f)
            xs, ys = f.grid()
            holes, above, seen = [], [], 0
            for x in np.arange(xs[0] + 0.137, xs[-1], 0.9):
                for y in np.arange(ys[0] + 0.291, ys[-1], 0.9):
                    over = heights_over(parts["cap"], x, y) + heights_over(parts["rim"], x, y)
                    if not over or heights_over(parts["floor"], x, y):
                        continue
                    seen += 1
                    bed = heights_over(parts["bed"], x, y)
                    if not bed:
                        holes.append((round(float(x), 1), round(float(y), 1)))
                    elif heights_over(parts["cap"], x, y) and max(bed) > max(over):
                        above.append((round(float(x), 1), round(float(y), 1), round(max(bed) - max(over), 2)))
            self.assertGreater(seen, 50, n)
            self.assertEqual((len(holes), holes[:5]), (0, []), n)
            self.assertEqual((len(above), above[:5]), (0, []), n)

    def test_the_bed_under_the_rock_stays_inside_the_caps_end_and_under_the_floor(self):
        wet, deep = water_room(1, 10, 10), water_room(2, 11, 10)
        caves = (place([room(1, 10, 10)]), place([room(1, 10, 10), room(2, 11, 10), room(3, 11, 11)], [("1", "2"), ("2", "3")]),
                 place([room(1, 10, 10, owner="finished"), room(2, 12, 11, owner="rough")]), place([wet, room(2, 11, 10)]),
                 place([room(1, 10, 10), deep], [("1", "2")]))
        steps = 6
        weights = np.array([(i / steps, j / steps, 1.0 - (i + j) / steps) for i in range(steps + 1) for j in range(steps + 1 - i)])
        for n, p in enumerate(caves):
            f = StoreyField(p, 0)
            parts = mesh.build(f)
            v, tri = parts["bed"][0], parts["bed"][-1]
            points = np.einsum("sc,tcd->tsd", weights, v[tri]).reshape(-1, 3)
            past = mesh.rock_edge(f, points[:, 0], -points[:, 2]) - mesh.EDGE_OUT
            self.assertLess(float(past.max()), 1.0, n)
            through = []
            for x, h, z in points:
                under = heights_over(parts["floor"], x, -z)
                if under and h > min(under):
                    through.append((round(float(x), 1), round(float(-z), 1), round(float(h - min(under)), 3)))
            self.assertEqual((len(through), through[:5]), (0, []), n)

    def test_a_packed_tile_comes_back_and_tiles_meet_on_the_same_points(self):
        p = place([room(1, 10, 10), room(2, 11, 10)])
        parts = mesh.build(StoreyField(p, 0))
        tiles = packing.tiles_of(parts)
        self.assertEqual(sum(len(t) for b in tiles.values() for _, _, t in b.values()), sum(len(t) for _, _, t in parts.values()))
        for batches in tiles.values():
            back = packing.unpack_tile(packing.pack_tile(batches))
            self.assertEqual(sorted(back), sorted(batches))
            for batch, (v, n, tri) in batches.items():
                self.assertLessEqual(np.abs(back[batch][0] - v).max(), 0.5 / pack.QUANTUM + 1e-6)
                self.assertGreater(np.einsum("ij,ij->i", back[batch][1], n / np.linalg.norm(n, axis=1, keepdims=True)).min(), 0.99)
                self.assertTrue((back[batch][2] == tri).all())

    def test_a_ceiling_half_lost_in_darkness_has_no_gap(self):
        # the ceiling and the dark sheet are cells of one grid, cut to one outline (outline.cells()): where they meet they share their
        # points, and with the walls' heads they close the hollow (FIX.796 step 3, tests/test_cave_shell_closed.py)
        p = place([room(1, 10, 10, unseen=True), room(2, 11, 10), room(3, 12, 10, unseen=True)])
        f = StoreyField(p, 0)
        parts = mesh.build(f)
        self.assertTrue(len(parts["ceiling"][2]) and len(parts["dark"][2]))
        self.assertEqual([len(edges) for edges in mesh.loose_edges(f, parts)], [0, 0])

    def test_a_room_tone_needs_its_rock_named(self):
        self.assertEqual(tone.of_text("A fire burns. The walls are blackened with soot."), "soot")
        self.assertEqual(tone.of_text("The air is damp and cold. A lamp hangs here."), "")
        self.assertEqual(tone.of_text("Water runs down the wet walls."), "damp")

    def test_a_rooms_walls_are_ice_only_where_its_words_make_them_ice(self):
        """B9: ice as a thing by the walls or hollow, or icy/frozen walls; never an icy pool, an icy breeze or a likeness."""
        for text in ("A narrow crevasse cuts through icy walls that extend beyond limit.", "A wide cleft in glacial ice broadens southward.",
                     "The walls are cold stone that is encrusted in many places by a thin layer of ice."):
            self.assertEqual(tone.stone_of_text(text), "ice", text)
        for text in ("A light trickling of water reveals an icy pool of water in the back of the cave.", "An icy breeze whirls in the cave.",
                     "The walls of the cavern are smooth yellow rock, resembling a frozen waterfall.", "Ice-cold water trickles through the rock.",
                     "The ground is slick with refrozen meltwater.", ""):
            self.assertEqual(tone.stone_of_text(text), "", text)

    def test_a_frames_stone_is_its_rooms_ice_else_their_hand_cut_finish(self):
        """B9: one stone a frame (its mesh takes one material): ice where half its shell rooms are, else hewn where half were cut by hand."""
        self.assertEqual(tone.stone_of([room(1, 0, 0, stone="ice"), room(2, 1, 0, owner="rough")]), "ice")
        self.assertEqual(tone.stone_of([room(1, 0, 0, stone="ice"), room(2, 1, 0), room(3, 2, 0)]), "")
        self.assertEqual(tone.stone_of([room(1, 0, 0, owner="rough"), room(2, 1, 0, owner="finished"), room(3, 2, 0)]), "hewn")
        self.assertEqual(tone.stone_of([room(1, 0, 0, owner="built", stone="ice"), room(2, 1, 0)]), "")
        self.assertEqual(tone.stone_of([]), "")

    def test_a_rooms_surface_is_its_ice_else_its_hand_cut_finish_point_by_point(self):
        """FEAT.453: each room's walls take its own surface, so one hollow shows two: pure in each room's middle, both at their seam."""
        self.assertEqual([tone.surface_of(room(1, 0, 0, **k)) for k in ({"stone": "ice", "owner": "rough"}, {"owner": "rough"},
                                                                           {"owner": "finished"}, {})], ["ice", "hewn", "hewn", ""])
        g = StoreyField(place([room(1, 10, 10, stone="ice"), room(2, 11, 10, owner="rough")]), 0)
        (ax, ay), (bx, _) = g.members[0].centre, g.members[1].centre
        got = tone.layers_at(g, np.array([ax, (ax + bx) / 2, bx]), np.array([ay, ay, ay]))
        ice, hewn = tone.LAYERS.index("ice"), tone.LAYERS.index("hewn")
        self.assertEqual((got[0, 0], got[2, 0]), (ice, hewn))
        self.assertGreater(got[0, 2], 240)
        self.assertGreater(got[2, 2], 240)
        self.assertEqual(sorted(got[1, :2]), sorted([ice, hewn]))
        self.assertLess(got[1, 2], 200)
        one = tone.layers_at(StoreyField(place([room(1, 10, 10)]), 0), np.array([165.0]), np.array([165.0]))
        self.assertEqual(list(one[0, :3]), [0, 0, 255])

    def test_tool_marks_are_written_only_on_hand_cut_named_stone_walls_and_roofs(self):
        for owner in ("rough", "finished"):
            plain = room("a", 0, 0, owner=owner, rock="granite", desc="A plain chamber of grey stone.")
            self.assertEqual(tone.mark_of(plain), tone.MARK_MIDDLE)
            rough = room("a", 0, 0, owner=owner, rock="granite", desc="The walls are rough and hacked.")
            self.assertEqual(tone.mark_of(rough), 255)
            smooth = room("a", 0, 0, owner=owner, rock="granite", desc="The walls have been worn smooth as glass.")
            self.assertEqual(tone.mark_of(smooth), 0)
            self.assertEqual(tone.mark_of(rough, floor=True), 0)
            self.assertEqual(tone.mark_of(smooth, floor=True), 0)
        self.assertEqual(tone.mark_of(room("a", 0, 0, owner="natural", rock="granite", desc="The walls are rough.")), 0)
        self.assertEqual(tone.mark_of(room("a", 0, 0, owner="built", rock="granite", desc="The walls are rough.")), 0)
        unnamed = room("a", 0, 0, owner="rough", desc="The walls are rough.")
        self.assertEqual((tone.surface_of(unnamed), tone.mark_of(unnamed)), ("hewn", 0))
        for more in ({"ground": ("earth", "earth")}, {"ground": ("mud", "mud")}, {"stone": "ice"}, {"tree": ("wood", "wood")},
                     {"tree": ("web", "bark")}):
            r = room("a", 0, 0, owner="finished", rock="granite", desc="The walls are rough.", **more)
            self.assertEqual(tone.mark_of(r), 0, more)
            self.assertNotEqual(tone.surface_of(r), "granite")
        for stone in tone.ROCKS:
            r = room("a", 0, 0, owner="rough", rock=stone, desc="The walls are hacked.")
            self.assertEqual(tone.mark_of(r), 255, stone)

    def test_tool_mark_words_read_the_walls_and_smooth_wins_over_rough(self):
        cases = (
            ("", "The walls have been worn smooth as glass.", "smooth"),
            ("", "smooth hewn walls", "smooth"),
            ("", "As smooth as worn glass, these grey walls bear you ahead.", "smooth"),
            ("", "The walls are polished to a soft sheen.", "smooth"),
            ("", "The walls are slick with water.", "smooth"),
            ("", "The smooth walls roughly end here.", "smooth"),
            ("", "The walls are wide and smooth, the floor bowed in the middle.", "smooth"),
            ("", "The smooth nature of the floor is plain.", ""),
            ("", "The walls are rough-hewn.", "rough"),
            ("", "The rock is hacked and chiselled.", "rough"),
            ("", "Rough handholds and footholds have been carved into the rock itself.", "rough"),
            ("", "The ceiling is cracked and jagged.", "rough"),
            ("", "The roughly carved tunnel bends east.", "rough"),
            ("", "The floor is worn smooth by feet.", ""),
            ("", "The floor is worn smooth, and the ceiling is cracked and jagged.", "rough"),
            ("", "The walls are smooth, and the floor is rough.", "smooth"),
            ("", "The walls are rough, and the floor is smooth.", "rough"),
            ("", "The smooth nature of the floor in contrast to rough hewn sides.", "rough"),
            ("", "Tool marks are visible on the walls, and the ground has been worn smooth by heavy traffic.", ""),
            ("", "These cavern walls lack the smooth countenance typical of these tunnels.", ""),
            ("Roughly Carved Tunnel", "", "rough"),
        )
        for name, desc, want in cases:
            self.assertEqual(tone.mark_of_text(name, desc), want, (name, desc))

    def test_a_tool_mark_byte_reaches_walls_and_roof_but_not_a_floor(self):
        p = place([room("a", 10, 10, owner="rough", rock="granite", desc="The walls are hacked and chiselled.")])
        g = StoreyField(p, 0)
        cx, cy = p.rooms["a"].centre
        walls = tone.layers_at(g, np.array([cx]), np.array([cy]))
        floors = tone.layers_at(g, np.array([cx]), np.array([cy]), floor=True)
        self.assertEqual(walls.shape[1], packing.LAYER_BYTES)
        self.assertEqual(int(walls[0, 3 + len(tone.OVERLAYS)]), 255)
        self.assertEqual(int(floors[0, 3 + len(tone.OVERLAYS)]), 0)

    def test_earth_and_mud_are_what_the_hollow_is_dug_through_never_a_likeness_or_a_heap(self):
        """FEAT.453 B, the rooms' own sentences (by id): earth beside what holds the room, dug through it, or in its name; mud where it is
        named wet or is mud or clay; a floor alone is the floor's."""
        cases = {
            "6858": ("Lair of the Earth Trolls", "Crude wooden supports hold up a massive ceiling of hard dirt and roots.", ("earth", "earth")),
            "115414": ("Tunnel", "The walls, though hard, seem to be made of densely packed earth rather than rock.", ("earth", "earth")),
            "7264": ("Earth Tunnel", "", ("earth", "earth")),
            "1569": ("Muddy Tunnel", "", ("mud", "mud")),
            "108895": ("Tunnel", "A small tunnel has been dug out through the dark soil, just below the great roots of Mirkwood.", ("earth", "earth")),
            "102012": ("Earthy Den", "Within this den are earthen walls made of natural clay.", ("mud", "mud")),
            "18784": ("Hall", "This massive chamber was carved out of rock as dark as wet earth.", ("", "")),
            "34441": ("Passage", "Every potential passage looks completely choked by huge piles of stone and dirt.", ("", "")),
            "121493": ("Rocky Cavern", "A tear-shaped cavern is here beneath the earth.", ("", "")),
            "6854": ("Tunnel", "Splayed footprints line the dirt floor, with the occasional bone or excrement as well.", ("", "earth")),
            "6860": ("A Stone Stair", "You are on a rough hewn staircase that is cut through the living rock.", ("", "")),
        }
        for key, (name, desc, want) in cases.items():
            self.assertEqual(tone.ground_of_text(name, desc), want, key)
        dug = room(1, 0, 0, owner="rough", ground=("earth", "earth"))
        self.assertEqual((tone.surface_of(dug), tone.floor_surface_of(dug)), ("earth", "earth"))
        floor_only = room(1, 0, 0, owner="rough", ground=("", "mud"))
        self.assertEqual((tone.surface_of(floor_only), tone.floor_surface_of(floor_only)), ("hewn", "mud"))
        self.assertEqual(tone.surface_of(room(1, 0, 0, stone="ice", ground=("earth", "earth"))), "ice")

    def test_granite_marble_and_basalt_are_the_rock_the_hollow_is_made_of_never_a_thing_in_it(self):
        """FEAT.453 step 3, the rooms' own sentences (by id): the rock of the walls, floor or tunnel, or the room's name; never an altar,
        pillars, rubble or a likeness. Its surface stands under earth and ice and over hewn."""
        cases = {
            "34286": ("Granite Hallway", "", "granite"),
            "60188": ("Corridor", "This simple corridor, some four feet long and eight feet high, is carved out of solid granite.", "granite"),
            "34296": ("Tunnel", "This is a wide and arched tunnel, constructed of white marble with bands of grey granite.", "marble"),
            "116208": ("Lair", "This lair has only one way out and that is to the west, where the black basalt walls are covered by webs.", "basalt"),
            "38206": ("Chamber", "The grey granite blocks of the floor and walls are covered with smudges.", "granite"),
            "1532": ("Shrine", "In the middle of the room a marble altar with a shrine is placed.", ""),
            "12086": ("Hall", "Supporting the roof here are some large marble pillars which seem remarkably well-kept.", ""),
            "9262": ("Burrow", "The smooth marble-like walls of the Burrow roughly end here.", ""),
            "34270": ("Hall", "The blocks that form the walls and floor are made of a dark basalt-like substance.", ""),
            "60215": ("Passage", "Falling boulders and crumbling granite now block passage to the north and west.", ""),
            "21370": ("Cave", "Water once used to flow here, between the granite and limestone layers.", ""),
            "113372": ("Small Tomb", "The sarcophagi are covered with heavy lids. All of them are made from marble, with nearly illegible runes "
                       "carved into their surfaces.", ""),
            "9454": ("Limestone Tunnel", "The rock here is basalt, granite, and veins of limestone.", "limestone"),
            "118706": ("Low Cavern", "The walls, now the texture of granite, slide into the floor making the available space to stand scarce.", ""),
            "9417": ("A Cave", "Swirls of sulphur lie in veins along the black skin of these granite rocks.", "granite"),
            "115807": ("Long, Narrow Tunnel", "The walls are narrow, and formed of a jagged, grey basalt stone.", "basalt"),
            "109496": ("Hollowed-out Core", "The solid, coarse-grained granite has been excavated to create a sort of crossroads deep underground.",
                       "granite"),
            "34297": ("Western Gathering Hall", "This is a huge square chamber with smooth, glimmering walls of diamond- patterned basalt and black "
                      "obsidian.", "basalt"),
        }
        for key, (name, desc, want) in cases.items():
            self.assertEqual(tone.rock_of_text(name, desc), want, key)
        self.assertEqual(tone.surface_of(room(1, 0, 0, owner="finished", rock="marble")), "marble")
        self.assertEqual(tone.surface_of(room(1, 0, 0, rock="granite", ground=("earth", "earth"))), "earth")
        self.assertEqual(tone.surface_of(room(1, 0, 0, stone="ice", rock="basalt")), "ice")
        self.assertEqual(tone.floor_surface_of(room(1, 0, 0, rock="basalt")), "basalt")
        self.assertEqual(len(set(tone.LAYERS)), len(tone.LAYERS))

    def test_walls_of_rusted_metal_are_rust_and_rock_stained_by_rust_is_rock(self):
        """MAPEDIT.1837: the hollow is metal only where the words make its walls of it."""
        cases = {
            "11677": ("In the Tube", "The walls of the tube are all rusted.", "rust"),
            "made up": ("A Pipe", "The walls are smooth and made of some metal, long since rusted.", "rust"),
            "9372": ("A Cave", "The walls have turned red with rust.", ""),
            "7928": ("Raised Dais", "The walls here are rusted black, a scabrous lichen-substance covering the stone and fixtures.", ""),
            "a door": ("A Granite Cell", "The granite walls are bare. The door is rusted.", "granite"),
        }
        for key, (name, desc, want) in cases.items():
            self.assertEqual(tone.hollow_of_text(name, desc), want, key)
        self.assertEqual(tone.surface_of(room(1, 0, 0, owner="finished", rock=tone.RUST)), "rust")

    def test_the_game_reads_the_surfaces_the_bake_writes(self):
        """One list of surfaces, by index: the bake's (tone.LAYERS), the client's, the shader's tables and the slices of the picture."""
        count = len(tone.LAYERS)
        with open(os.path.join(ROOT, "src/runtime/rooms/rock_mass.gd")) as source:
            names = re.search(r"CAVE_STONE_LAYERS: Array\[String\] = \[(.*?)\]", source.read(), re.S).group(1)
        self.assertEqual(tuple(re.findall(r'"(\w*)"', names)), tone.LAYERS)
        with open(os.path.join(ROOT, "src/runtime/world/shaders/cave_shell_top.gdshader")) as source:
            shader = source.read()
        tables = re.findall(r"const float (STONE_\w+)\[(\d+)\] = \{(.*?)\}", shader)
        self.assertEqual({name for name, _, _ in tables}, {"STONE_RELIEF", "STONE_GRAIN", "STONE_OWN", "STONE_SMOOTH"})
        self.assertEqual({(int(size), len(row.split(","))) for _, size, row in tables}, {(count, count)})
        self.assertEqual(set(re.findall(r"clamp\(int\(layer\), 0, (\d+)\)", shader)), {str(count - 1)})
        with open(os.path.join(ROOT, "src/runtime/world/shaders/palette.gdshaderinc")) as source:
            self.assertEqual(set(re.findall(r"CUSTOM0\.[rg] \* 255\.0\)\), 0, (\d+)\)", source.read())), {str(count - 1)})

    def test_neighbouring_shell_rooms_keep_one_rock_until_words_change_it(self):
        for text in (
            "The floor of the tunnel is made slippery by a thin pellicle of ice.",
            "The floor, covered by ice which was left when the subterranean river vanished, is very slick along this tunnel.",
            "At the base of the wall, a small crack lined with cracked mud and ice is all that remains of an ancient spring.",
            "You are taken aback by the biting cold that fills this cavern, almost expecting to see ice covering the walls and floor.",
            "The western wall seems to have many crevices in it, the strong stone shattered by ice and wind.",
            "In the shadow to the north lies a glacier.",
        ):
            self.assertEqual(tone.stone_of_text(text), "", text)
        self.assertEqual(tone.stone_of_text("You find yourself at the bottom of a crack in the glacier."), "ice")
        self.assertEqual(
            tone.ground_of_text("Circular Tunnel", "In this section of the tunnel, a slow mass of stinking earth flows westwards."),
            ("", ""),
        )
        self.assertEqual(tone.of_text("A faint rustling sound can be heard below the granite floor."), "")

        cluster = {
            "1": room(1, 0, 0, owner="finished"),
            "2": room(2, 1, 0, owner="natural", rock="granite"),
            "3": room(3, 2, 0, owner="finished"),
            "4": room(4, 1, -1, owner="natural"),
            "5": room(5, 0, -1, owner="natural", rock="basalt"),
            "6": room(6, 2, 1, owner="finished", rock="granite"),
            "7": room(7, 5, 0, owner="natural"),
            "8": room(8, 3, 0, owner="natural", stone="ice"),
            "9": room(9, 4, 0, owner="natural"),
        }
        edges = [
            {"a": "1", "b": "2", "exit_a": True, "exit_b": True, "kind": "open"},
            {"a": "2", "b": "3", "exit_a": True, "exit_b": True, "kind": "open"},
            {"a": "2", "b": "4", "exit_a": True, "exit_b": True, "kind": "open"},
            {"a": "4", "b": "5", "exit_a": True, "exit_b": True, "kind": "open"},
            {"a": "3", "b": "6", "exit_a": True, "exit_b": True, "kind": "open"},
            {"a": "3", "b": "8", "exit_a": True, "exit_b": True, "kind": "open"},
            {"a": "8", "b": "9", "exit_a": True, "exit_b": True, "kind": "open"},
        ]
        resolved = tone.rocks_of_frame(cluster, edges)
        for k, rk in resolved.items():
            cluster[k].rock = rk
        for k in ("1", "2", "3", "4", "6"):
            self.assertEqual(tone.surface_of(cluster[k]), "granite", k)
        self.assertEqual(tone.surface_of(cluster["5"]), "basalt")
        self.assertEqual(tone.surface_of(cluster["8"]), "ice")
        self.assertEqual(tone.surface_of(cluster["7"]), "")
        self.assertEqual(tone.surface_of(cluster["9"]), "")

        g = StoreyField(place([cluster["4"], cluster["5"]]), 0)
        (ax, ay), (bx, _) = cluster["4"].centre, cluster["5"].centre
        got = tone.layers_at(g, np.array([ax, (ax + bx) / 2, bx]), np.array([ay, ay, ay]))
        granite, basalt = tone.LAYERS.index("granite"), tone.LAYERS.index("basalt")
        self.assertEqual((got[0, 0], got[2, 0]), (granite, basalt))
        self.assertEqual(sorted(got[1, :2]), sorted([granite, basalt]))

    def test_basalt_left_natural_stands_in_flat_faced_columns(self):
        """FEAT.453 step 3 (the proposal: "basalt (dark, columnar)"): basalt dug rough or left natural is columnar, cut clean it stays
        finished; its wall runs in flat hexagonal faces, plumb where a plain cave's wanders."""
        self.assertEqual(room(1, 0, 0, rock="basalt").form, "columnar")
        self.assertEqual(room(1, 0, 0, owner="rough", rock="basalt").form, "columnar")
        self.assertEqual(room(1, 0, 0, owner="finished", rock="basalt").form, "finished")
        self.assertEqual(room(1, 0, 0, rock="granite").form, "natural")
        from bake.cave_shell.field import COLUMN_SIZE, column_ribs
        t = np.linspace(-0.25, 0.25, 9) * COLUMN_SIZE
        face = column_ribs(np.full(t.shape, COLUMN_SIZE * 0.5), t)
        self.assertLess(float(np.ptp(face)), 1e-9, "across one face of a column the rib stands at one height")
        self.assertAlmostEqual(float(column_ribs(np.array([0.0]), np.array([0.0]))[0]), 0.5)
        self.assertAlmostEqual(float(column_ribs(np.array([COLUMN_SIZE]), np.array([0.0]))[0]), -0.5)
        import dataclasses
        from bake.cave_shell import field as F
        columnar = F.FINISHES["columnar"]

        def wall(r):
            f = StoreyField(place([r]), 0)
            cx, cy = r.centre
            ys = np.arange(cy - 3.5, cy + 3.5, F.STEP)
            xs = np.arange(cx, cx + 10.0, F.STEP)
            X, Y = np.meshgrid(xs, ys)
            d = f(X, Y)
            k = np.argmax(d > 0, axis=1)
            rows = np.arange(len(ys))
            a, b = d[rows, k - 1], d[rows, k]
            return xs[k - 1] - F.STEP * a / (b - a)

        for x, y in ((10, 10), (3, 7), (20, 4), (-5, 12)):
            r = room(1, x, y, rock="basalt")
            ribbed = wall(r)
            try:
                F.FINISHES["columnar"] = dataclasses.replace(columnar, column=0.0)
                smooth = wall(r)
            finally:
                F.FINISHES["columnar"] = columnar
            self.assertGreater(float(np.std(ribbed - smooth)), 0.1,
                               "the columns move the wall where the mesh samples it (field.STEP), not under it: %s" % ((x, y),))

    def test_limestone_chalk_sandstone_slate_and_obsidian_are_the_rock_the_hollow_is_made_of(self):
        """FEAT.453 step 4, the rooms' own sentences (by id): the rock named in what holds the room or in its name gives its surface; shale
        is drawn as slate; chalk writing, a colour, a likeness or a thing of the rock is none."""
        cases = {
            "9271": ("A Cave", "The natural rock of this cave is made of some type of limestone.", "limestone"),
            "119965": ("Enormous Shale Cavern", "", "shale"),
            "112080": ("Juncture", "A crude passageway cuts through black shale as it runs east-to-west.", "shale"),
            "13415": ("Dank Passageway", "The tunnel ends abruptly here, the obsidian walls glistening gently.", "obsidian"),
            "123012": ("Moist Alcove", "Moisture clings to the sandstone walls, darkening their hue and creating a cool, damp atmosphere.",
                       "sandstone"),
            "122946": ("Slate Tunnel", "", "slate"),
            "96179": ("Cavern", "A strange writing of some kind, done in white chalk, crawls along the northwest wall.", ""),
            "118958": ("Freezing Torrent", "A swiftly flowing torrent carries through a large, water-worn opening in a slate-grey wall.", ""),
            "14205": ("Mountain Throne", "Faint light falls upon a splendid throne made out of dark, slate-blue stone.", ""),
            "34301": ("A Ceremonial Chamber", "Ten rows of obsidian-lined niches ring the walls at even intervals.", ""),
            "96181": ("Cavern", "Further passage is blocked by heavy boulders and natural limestone formations.", ""),
            "115688": ("Abandoned Workshop", "Mounds of sharp obsidian scraps are piled around the table.", ""),
            "119886": ("An Open Cavern", "The surrounding rock is the same pale, sometimes greenish limestone that forms the rest of this cavern network.", "limestone"),
            "9260": ("A Cave", "The rock, a light porous limestone, burns at your skin and urges you to leave.", "limestone"),
            "5129": ("The Vault of Athoin", "The rock seems to be limestone, but the walls are imbedded with mica or quartz.", "limestone"),
            "115690": ("Tiny Nook", "This strange little nook has been cut neatly from the surrounding obsidian.", "obsidian"),
            "115686": ("Variegated Cavern", "Stripes and swirls of multicoloured, iridescent obsidian cover every surface of this huge cavern.", "obsidian"),
            "109703": ("Low Grotto", "The walls of this grotto shift in streaks of white and grey limestone.", "limestone"),
            "119147": ("Subterranean River", "A rough stairway has been cut into the bare slate on the eastern rockwall.", "slate"),
            "109795": ("Slanting Burrow", "The black slate underfoot has been worn down, creating a concave trail leading east and west.", "slate"),
            "109831": ("Tenebrous Cavern", "The air is very damp, and a layer of condensation covers the black slate ground.", "slate"),
            "109781": ("Slanting Burrow", "A ledge of black slate follows the southern wall of the cavern here.", "slate"),
            "116770": ("Karst Doline", "A smooth limestone chute descends downwards, while a break in the ceiling provides an exit up.", "limestone"),
            "116777": ("Sloping Tube", "A natural stair of limestone descends deeper into the cave system while another passage breaks off to the south.", "limestone"),
            "118322": ("Pillared Chamber", "For this reason the miners left eight large pillars of the native sandstone equally spaced through the cavern.", "sandstone"),
            "21936": ("Among the Stalactites", "Year after year, water dripping from the ceiling of the cavern dissolved the limestone, allowing it to form icicle-like stalactites on the ceiling and stalagmites below them on the floor.", "limestone"),
            "18558": ("Collapsed Cavern", "The rocky ceiling of the cavern has collapsed in places, leaving large heaps of broken granite and sandstone.", ""),
            "119193": ("Mosaicked Stairway", "The stairway made of white marble stone descends deeper under the ground toward the east.", ""),
        }
        for key, (name, desc, want) in cases.items():
            self.assertEqual(tone.rock_of_text(name, desc), want, key)
        self.assertEqual(tone.surface_of(room(1, 0, 0, rock="shale")), "slate")
        self.assertEqual(tone.floor_surface_of(room(1, 0, 0, owner="rough", rock="chalk")), "chalk")
        self.assertEqual(tone.surface_of(room(1, 0, 0, rock="limestone", ground=("mud", "mud"))), "mud")
        self.assertTrue(set(tone.ROCKS.values()) <= set(tone.LAYERS))
        g = StoreyField(place([room(1, 10, 10, rock="obsidian"), room(2, 11, 10, rock="sandstone")]), 0)
        (ax, ay), (bx, _by) = g.members[0].centre, g.members[1].centre
        got = tone.layers_at(g, np.array([ax, bx]), np.array([ay, ay]))
        self.assertEqual([int(got[0, 0]), int(got[1, 0])], [tone.LAYERS.index("obsidian"), tone.LAYERS.index("sandstone")])

    def test_crystal_lies_over_the_rock_where_the_words_set_it_in_the_hollow(self):
        """FEAT.453 step 4: crystal is an overlay by the words, over any rock: crystal or quartz in what holds the room, or the room's name;
        never a thing of crystal in it nor a likeness."""
        self.assertTrue(tone.crystal_of_text("Crystalline Alcove", "This bubble-shaped chamber is completely lined by angular quartz crystals."))
        self.assertTrue(tone.crystal_of_text("Crystal Cave", ""))
        self.assertTrue(tone.crystal_of_text("Jagged Tunnel", "Sharp, black glass-like crystals protrude from the walls and ceiling like daggers."))
        self.assertFalse(tone.crystal_of_text("Hall of Ice", "A few large stones, which must have fallen from the walls long ago, now lie on the ground covered in razorlike crystal ice structures."))
        self.assertFalse(tone.crystal_of_text("Gathering Hall", "Crystal lamps, now blackened and broken, hang from the high ceiling."))
        self.assertFalse(tone.crystal_of_text("Eerie Reflections of Light", "The tunnel circles around a large crystal boulder."))
        self.assertFalse(tone.crystal_of_text("Pool", "The water of the pool is as clear as crystal under the cave's roof."))
        self.assertEqual(tone.overlays_of_text("The walls of this cave are covered with crystals.").get("crystal"), 1.0)
        g = StoreyField(place([room(1, 10, 10, overlays={"crystal": 1.0}), room(2, 11, 10)]), 0)
        (ax, ay), (bx, _by) = g.members[0].centre, g.members[1].centre
        got = tone.layers_at(g, np.array([ax, bx]), np.array([ay, ay]))[:, 3 + tone.OVERLAYS.index("crystal")]
        self.assertGreater(int(got[0]), 200)
        self.assertLess(int(got[1]), 30)

    def test_tunnels_wear_water_worn_or_collapsed_by_their_words(self):
        """FEAT.453 step 4 (the user: "Make sure to have different forms of the tunnels"), the rooms' own sentences: water wears a hollow its
        words say water shaped; one whose name or words have it fall in is collapsed; feet, a fall held off, a thing formed by water, or a
        lava flow are neither. A collapse beats water in the words, the name beats both."""
        cases = {
            "18785": ("Waterlogged Cavern", "Rock walls, worn smooth by eons of water erosion, rise into the darkness.", "water-worn"),
            "60830": ("Rounded Tunnel", "Common sense would indicate that this tunnel was formed by an underground river.", "water-worn"),
            "97962": ("A Small Underground Stream", "To the east, the tunnel seems to have caved in years ago.", "water-worn"),
            "112196": ("Dark Tunnel", "Tool marks are visible on the walls, and the ground has been worn smooth by heavy traffic.", ""),
            "115691": ("Lava River Cave", "A spiralling tunnel of black basalt was formed centuries ago by molten rock flowing from a vent.", ""),
            "118913": ("Low-roofed Tunnel", "The eastern side of this tunnel is covered in stalactites and stalagmites that were formed by water "
                       "slowly seeping out of the surrounding rock.", ""),
            "18558": ("Collapsed Cavern", "", "collapsed"),
            "115913": ("Ruined Tunnel", "The walls and ceiling of this tunnel are crumbling, littering the floor with rubble.", "collapsed"),
            "6903": ("A Dark Tunnel", "To the east you see a great pile of rubble where the roof has fallen in.", "collapsed"),
            "98847": ("Dark Tunnel", "Sturdy supports line the tunnel, holding up the wooden beams and preventing it from collapsing.", ""),
            "101840": ("A Hole under the Hill", "The roots seem to keep the soil together; a cave-in does not seem likely.", ""),
            "11696": ("A Dark and Damp Cave", "After that you realise you must have fallen into this cave.", ""),
            "118716": ("Rocky Dome", "The rock here is of a crumbly nature which makes climbing impossible.", ""),
            "118881": ("Damp Tunnel", "The ground is covered in mushrooms and moist, crumbly rocks.", ""),
            "5137": ("Long Tunnel", "Sturdy timbers hold up the low ceiling which is crumbly to the touch.", ""),
            "10346": ("Darkbottom Ravine", "Deeply set sides of the canyon and crumbling earth prevent an easy climb back to the crest of the gully.", ""),
            "115542": ("In a Sturdy Passage", "While to the north several cave-ins indicate instability in the tunnel, this section looks solid and well-maintained.", ""),
        }
        for key, (name, desc, want) in cases.items():
            self.assertEqual(tone.wear_of_text(name, desc), want, key)
        self.assertEqual(room(1, 0, 0, wear="collapsed").form, "collapsed")
        self.assertEqual(room(1, 0, 0, owner="rough", wear="collapsed").form, "collapsed")
        self.assertEqual(room(1, 0, 0, owner="finished", wear="collapsed").form, "finished")
        self.assertEqual(room(1, 0, 0, wear="water-worn").form, "water-worn")
        self.assertEqual(room(1, 0, 0, owner="rough", wear="water-worn").form, "rough")
        self.assertEqual(room(1, 0, 0, wear="collapsed", ground=("earth", "earth")).form, "burrow")
        self.assertEqual(room(1, 0, 0, wear="water-worn", rock="basalt").form, "water-worn")

    def test_a_collapsed_roof_breaks_into_slabs_and_rubble_lies_under_it(self):
        """FEAT.453 step 4: a collapsed hollow's roof stands in fallen-out blocks, never lower than a plain one's and whole at its walls, and
        what lies on its floor is what fell (rubble, broken stalagmites, stones), no growing dripstone."""
        fallen = room(1, 10, 10, wear="collapsed")
        f = StoreyField(place([fallen]), 0)
        cx, cy = fallen.centre
        X, Y = np.meshgrid(np.arange(cx - 6.0, cx + 6.0, 0.25), np.arange(cy - 6.0, cy + 6.0, 0.25))
        F = f(X, Y)
        base = mesh.heights(f, X, Y)[1]
        import dataclasses
        from bake.cave_shell import field as Fd
        collapsed = Fd.FINISHES["collapsed"]
        broken_roof = mesh.plain_roof(f, X, Y, F, base, mesh.SEED)
        try:
            Fd.FINISHES["collapsed"] = dataclasses.replace(collapsed, slab=0.0)
            whole_roof = mesh.plain_roof(StoreyField(place([fallen]), 0), X, Y, F, base, mesh.SEED)
        finally:
            Fd.FINISHES["collapsed"] = collapsed
        out = broken_roof - whole_roof
        self.assertGreaterEqual(float(out.min()), -1e-9)
        self.assertLess(float(np.abs(out[np.abs(F) < 0.05]).max(initial=0.0)), 0.05, "whole where the walls meet it")
        self.assertGreater(float(out[F < -3.0].max()), 0.3)
        steps = np.abs(np.diff(out[F < -3.0].ravel()))
        self.assertGreater(int((steps > 0.2).sum()), 0, "the slabs meet in edges, not in a smooth swell")
        kinds = {p["kind"] for p in formations.plan_room(f, fallen)}
        self.assertIn("rubble", kinds)
        self.assertLessEqual(kinds, {"rubble", "stalagmite_broken", "stones", "rim_stones"})

    def test_a_collapsed_roof_stays_under_a_built_room_above(self):
        for wear in ("", "collapsed"):
            cave = room(1, 10, 10, wear=wear)
            over = R.Room("2", "Hall", "INDOORS", 9.5, 9.5, 1.0, 1.0, 1, 0.0, "", "built", False)
            parts = mesh.build(StoreyField(place([cave, over]), 0))
            v = parts["ceiling"][0]
            (cx, cy), (hx, hy) = over.centre, over.half
            under = (np.abs(v[:, 0] - cx) < hx) & (np.abs(-v[:, 2] - cy) < hy)
            self.assertTrue(under.any(), wear)
            self.assertLessEqual(float(v[under, 1].max()), mesh.UNDER_ROOM + 1e-6, wear)

    def test_a_doorways_height_is_kept_to_its_own_width_and_leaves_another_openings_crown_alone(self):
        window = {"width": 2.8, "height": 3.45, "depth": 0.5, "at": [-8.0, 0.0]}
        for drop in (2.3, 9.0):
            cave, beside = room(1, 10, 10), room(3, 9, 10)
            hall = R.Room("2", "Great Hall", "INDOORS", 9.5, 10.5, 1.0, 1.0, 0, drop, "dwarven", "built", True)
            alone = place([room(1, 10, 10), room(3, 9, 10)], [("1", "3")])
            p = place([cave, beside, hall], [("1", "3")])
            p.stubs.append(("1", R.STEP["north"], "open", "2"))
            for each in (p, alone):
                each.windows = [("1", "west", window, "3")]
            with_hall, without = StoreyField(p, 0), StoreyField(alone, 0)
            self.assertTrue(with_hall.crowns, "the framed opening has a crown")
            for (x0, y0, x1, y1), _height in with_hall.crowns:
                x, y = np.array([(x0 + x1) / 2.0]), np.array([(y0 + y1) / 2.0])
                for name, read in (("smooth", lambda f, x=x, y=y: mesh.heights(f, x, y)[1]),
                                   ("rough", lambda f, x=x, y=y: mesh.roof_field(f, x, y, f(x, y), mesh.heights(f, x, y)[1], mesh.SEED))):
                    self.assertAlmostEqual(float(read(with_hall)[0]), float(read(without)[0]), 6, "%s roof, hall %.1f above" % (name, drop))
        (cx, cy), (hx, hy) = cave.centre, cave.half
        x, y = np.array([cx - hx * 0.9, cx + hx * 0.9]), np.full(2, cy + hy - 0.1)
        p.windows = alone.windows = []
        hall.floor = 2.3
        self.assertTrue(np.allclose(mesh.heights(StoreyField(p, 0), x, y)[1], mesh.heights(StoreyField(alone, 0), x, y)[1]),
                        "a doorway lifts no roof at its side's far corners")

    def test_a_cave_under_a_built_room_reaches_up_to_that_rooms_floor_however_low_or_high_its_own_floor_lies(self):
        for floor in (-4.6, -2.0, 0.0, 2.0):
            for lift in (0.0, 2.3):
                cave = room(1, 10, 10)
                cave.ceiling, cave.floor = 30.0, floor
                over = R.Room("2", "Hall", "INDOORS", 9.5, 9.5, 1.0, 1.0, 1, lift, "", "built", False)
                p = place([cave, over])
                (cx, cy), (hx, hy) = over.centre, over.half
                xs, ys = np.meshgrid(np.linspace(cx - hx * 0.8, cx + hx * 0.8, 5), np.linspace(cy - hy * 0.8, cy + hy * 0.8, 5))
                _floor, ceiling = mesh.heights(StoreyField(p, 0), xs.ravel(), ys.ravel())
                under = mesh.LEVEL + lift - (mesh.LEVEL - mesh.UNDER_ROOM)
                self.assertTrue(np.allclose(ceiling, under), "cave at %.1f under a room lifted %.1f: its ceiling stands at %s, not %.2f"
                                % (floor, lift, np.round(np.unique(ceiling), 2), under))

    def test_a_built_room_shuts_a_blind_way_only_where_it_stands_at_the_ways_height(self):
        for floor, stands in ((-15.3, False), (-6.0, False), (-2.0, True), (0.0, True), (2.0, True), (4.6, False), (6.0, False)):
            cave = room(1, 10, 10)
            house = R.Room("2", "House", "INDOORS", 9.5, 10.5, 1.0, 1.0, 0, floor, "dwarven", "built", False)
            p = place([cave, house])
            p.stubs.append(("1", R.STEP["north"], "open", "9"))
            f = StoreyField(p, 0)
            (bx, by) = R.side_point(cave, R.STEP["north"])
            x, y = np.array([bx]), np.array([by + STUB_PAST / 2])
            self.assertEqual(float(f(x, y)[0]) > 0.0, stands, "a house at %.1f: the field past the side is %.2f" % (floor, float(f(x, y)[0])))
            self.assertEqual(bool(mesh.in_built(f, x, y)[0]), stands, "a house at %.1f keeps the shell's faces out" % floor)
            parts = mesh.build(f)
            hit = first_hit(parts, (bx, 1.1, -(by - 1.5)), (bx, 1.1, -(by + STUB_PAST + mesh.CAP_WANDER)))
            if not stands:
                self.assertIn(hit, ENDS, "a house at %.1f: the way ends in the dark" % floor)

    def test_no_rock_of_a_cave_passing_under_or_over_a_built_room_reaches_into_it(self):
        for cave_floor, told in ((0.0, 3.5), (0.0, 5.0), (0.0, 8.3), (9.2, 3.5), (9.2, 8.3)):
            with self.subTest(floor=cave_floor, ceiling=told):
                cave = room(1, 10, 10)
                cave.floor, cave.ceiling = cave_floor, told
                house = R.Room("2", "House", "INDOORS", 9.5, 10.5, 1.0, 1.0, 0, 4.6, "dwarven", "built", False)
                p = place([cave, house])
                p.stubs.append(("1", R.STEP["north"], "open", "9"))
                parts = mesh.build(StoreyField(p, 0))
                (cx, cy), (hx, hy) = house.centre, house.half
                for name, (v, _n, tri) in parts.items():
                    if not len(tri):
                        continue
                    a, b, c = (v[tri[:, k]] for k in range(3))
                    pts = np.concatenate([u * a + w * b + (1.0 - u - w) * c
                                          for u, w in ((1 / 3, 1 / 3), (0.9, 0.05), (0.05, 0.9), (0.05, 0.05), (0.475, 0.475), (0.475, 0.05), (0.05, 0.475))])
                    inside = (np.abs(pts[:, 0] - cx) < hx - 0.05) & (np.abs(-pts[:, 2] - cy) < hy - 0.05)
                    within = inside & (pts[:, 1] > house.floor) & (pts[:, 1] < house.floor + BUILT_CEILING - 0.05)
                    self.assertFalse(within.any(), "%s at %s" % (name, pts[within][:3].round(2).tolist()))

    def test_a_house_level_with_one_cave_still_lets_a_lower_way_beside_it_pass(self):
        low, level = room(1, 10, 10), room(3, 11, 11)
        low.floor = -6.0
        house = R.Room("2", "House", "INDOORS", 9.5, 10.5, 1.0, 1.0, 0, 0.0, "dwarven", "built", False)
        p = place([low, level, house])
        p.stubs.append(("1", R.STEP["north"], "open", "9"))
        f = StoreyField(p, 0)
        bx, by = R.side_point(low, R.STEP["north"])
        x, y = np.array([bx]), np.array([by + STUB_PAST / 2])
        self.assertLess(float(f(x, y)[0]), 0.0, "the lower way runs on under the house")
        self.assertLess(float(mesh.heights(f, x, y)[1][0]), house.floor)
        (cx, cy), (hx, _hy) = house.centre, house.half
        x, y = np.array([cx + hx - 0.3]), np.array([cy])
        self.assertGreater(float(f(x, y)[0]), 0.0, "the house stays shut to the cave level with it")

    def test_the_room_a_way_leads_into_shuts_it_at_any_height(self):
        cave = room(1, 10, 10)
        house = R.Room("2", "House", "INDOORS", 9.5, 10.5, 1.0, 1.0, 0, -9.0, "dwarven", "built", False)
        p = place([cave, house])
        p.stubs.append(("1", R.STEP["north"], "open", "2"))
        self.assertIn(house, StoreyField(p, 0).built)

    def test_a_water_worn_wall_is_smooth_and_notched_where_the_water_stood(self):
        """FEAT.453 step 4: a water-worn wall carries little of a plain cave's bump and is cut back in grooves at the water's lines."""
        from bake.cave_shell import field as Fd
        self.assertLess(Fd.FINISHES["water-worn"].fine, Fd.FINISHES["natural"].fine / 3)
        lines = mesh.water_lines(np.array(mesh.WATER_LINES))
        self.assertTrue((lines > 0.4).all())
        self.assertLess(float(mesh.water_lines(np.array([0.0]))[0]), 0.05)
        between = (np.array(mesh.WATER_LINES[:-1]) + np.array(mesh.WATER_LINES[1:])) / 2
        self.assertTrue((mesh.water_lines(between) < lines[:-1]).all())

    def test_a_troll_hold_is_dug_for_trolls_three_metres_tall(self):
        """FEAT.453 B (the user: "warrens has to host huge almost 3m big trolls"): a troll hold by its area's or its own name stands taller and
        wider, its ways broader; a plain cave keeps its size."""
        self.assertEqual(R.folk_of("Narrow Tunnel", "the Troll Warrens"), "troll")
        self.assertEqual(R.folk_of("Lair of the Hill Trolls", "Southern Mirkwood"), "troll")
        self.assertEqual(R.folk_of("Ruined Troll-hole", "the Trollshaws"), "troll")
        self.assertEqual(R.folk_of("Narrow Tunnel", "the Trollshaws"), "")
        self.assertEqual(R.folk_of("Mine Shaft", "Moria"), "")
        for chamber in (False, True):
            plain, troll = room(1, 10, 10, chamber=chamber), room(1, 10, 10, chamber=chamber, folk="troll")
            p, t = place([plain]), place([troll])
            self.assertEqual(mesh.own_height(p, plain), mesh.HEIGHT["chamber" if chamber else "passage"])
            self.assertGreaterEqual(mesh.own_height(t, troll), 4.5 if not chamber else 5.6)
            fp, ft = StoreyField(p, 0), StoreyField(t, 0)
            cx, cy = plain.centre
            across = np.linspace(cx - 8, cx + 8, 65)
            wide_plain = float((fp(across, np.full(across.shape, cy)) < 0).sum()) * 0.25
            wide_troll = float((ft(across, np.full(across.shape, cy)) < 0).sum()) * 0.25
            self.assertGreater(wide_troll, wide_plain * 1.12, chamber)
            self.assertGreaterEqual(wide_troll, 4.0, chamber)
        a, b = room(1, 10, 10, chamber=False, folk="troll"), room(2, 11, 10, chamber=False, folk="troll")
        f = StoreyField(place([a, b], ways=[("1", "2")]), 0)
        mid = np.array([(a.centre[0] + b.centre[0]) / 2])
        side = np.linspace(-3.0, 3.0, 25)
        self.assertTrue((f(np.repeat(mid, 25), a.centre[1] + side) < 0)[10:15].all(), "a troll way runs a body's width at least")

    def test_a_big_room_of_a_troll_hold_is_a_hall(self):
        """The rooms' own words (by id): a size word before what holds it, in the name or the first two sentences; a hall only in a hold."""
        for name, desc in (("Lair of the Earth Trolls", "Worming your way down, you end up in a surprisingly large cavern. Crude supports hold it."),
                           ("Troll Arena", "This immense circular arena serves as an important meeting place for the troll race."),
                           ("Expansive, Bouldered Cavern", "Here, the digging activities of the trolls have run into a natural cavern.")):
            self.assertTrue(R.big_of(name, desc), name)
        for name, desc in (("Tunnel of Blood-red Dirt", "This dirt tunnel leads north, while a spacious cavern opens to the south."),
                           ("Crumbling Passage", "A tunnel comes to an end here. A massive cave-in has blocked the southern part of the passageway."),
                           ("Rubble-strewn Grotto", "A large amount of grey, broken rock has been strewn across the floor of this cavern.")):
            self.assertFalse(R.big_of(name, desc), name)
        hall, plain = room(1, 10, 10, big=True, folk="troll"), room(1, 10, 10, big=True)
        self.assertGreater(mesh.own_height(place([hall]), hall), 7.0)
        self.assertEqual(mesh.own_height(place([plain]), plain), mesh.HEIGHT["chamber"])
        self.assertGreater(hall.size.plan, room(1, 10, 10, folk="troll").size.plan)

    def test_earth_walls_dig_a_burrow_round_with_a_low_lumpy_roof(self):
        """FEAT.453 B ("different forms of the tunnels"): earth or mud walls dug rough or left natural are a burrow; dug clean they stay finished."""
        self.assertEqual(room(1, 0, 0, ground=("earth", "earth")).form, "burrow")
        self.assertEqual(room(1, 0, 0, owner="rough", ground=("mud", "mud")).form, "burrow")
        self.assertEqual(room(1, 0, 0, owner="finished", ground=("earth", "earth")).form, "finished")
        self.assertEqual(room(1, 0, 0, ground=("", "earth")).form, "natural")
        rock, earth = room(1, 10, 10), room(1, 10, 10, ground=("earth", "earth"))
        rises = []
        for r in (rock, earth):
            f = StoreyField(place([r]), 0)
            x, y = np.array([r.centre[0]]), np.array([r.centre[1]])
            F = f(x, y)
            base = mesh.heights(f, x, y)[1]
            rises.append(float(mesh.roof_field(f, x, y, F, base, mesh.SEED)[0] - base[0]))
        self.assertLess(rises[1], rises[0], "a burrow's roof rises less over its middle than a cave's")
        self.assertEqual(formations.plan_room(StoreyField(place([earth]), 0), earth), [], "no dripstone in earth")

    def test_the_wall_is_lit_as_one_face_across_its_drawn_cut(self):
        """FIX.778: the wall is drawn in two parts (to the rock's top and above it); where they meet each point has one normal, so the cut
        does not show as a straight band of light along the wall."""
        hall = room(1, 10, 10, folk="troll")
        parts = mesh.build(StoreyField(place([hall]), 0))
        self.assertIn("walls_high", parts)
        (lv, ln, _), (hv, hn, _) = parts["walls"], parts["walls_high"]
        high = {tuple(p): i for i, p in enumerate(np.round(hv, 4))}
        shared = [(i, high[tuple(p)]) for i, p in enumerate(np.round(lv, 4)) if tuple(p) in high]
        self.assertGreater(len(shared), 8)
        worst = max(float(np.degrees(np.arccos(np.clip(ln[i] @ hn[j], -1.0, 1.0)))) for i, j in shared)
        self.assertLess(worst, 1.0)

    def test_a_tree_hollow_is_wood_or_web_not_rock(self):
        """FEAT.453 step 7 (the user: "they are WOOD TRUNK tunnels"): inside a trunk is wood; woven of web among boughs, web walls on a bark
        floor; rock or earth named keeps the land's rock, a likeness does not ("as hard as stone")."""
        self.assertEqual(tone.tree_of_text("Inside a Dark Trunk", "The interior of this tree is partly hollow and partly solid black wood."),
                         ("wood", "wood"))
        self.assertEqual(tone.tree_of_text("Inside a Dark Trunk", "The interior of this gigantic tree is rotten; at other spots the wood is "
                                           "as hard as stone."), ("wood", "wood"))
        self.assertEqual(tone.tree_of_text("Webbed Gangway", "Heavy, sticky cobwebs woven together with boughs form this gangway."),
                         ("web", "bark"))
        self.assertEqual(tone.tree_of_text("Spider Cave", "Webs hang from the rough rock walls of this cavern, thick cobwebs everywhere. A root "
                                           "pokes through."), ("", ""))
        self.assertEqual(tone.tree_of_text("Forest Path", "Tall trees stand here."), ("", ""))

    def test_a_webbed_frame_takes_its_quiet_rooms_with_it(self):
        """107037 "and rooms around it": where most of a frame's hollows are a tree's, a room naming web or boughs once is one too; a frame
        of rock with one webbed room stays rock round it."""
        webbed = {"a": ("Webbed Gangway", "Heavy cobwebs woven together with boughs."), "b": ("Webs among the Trees", "Webs and silk on branches."),
                  "e": ("Web Tunnel", "A tunnel of cobwebs round a trunk."), "c": ("Dark Passage", "A strand hangs here."), "d": ("Cellar", "Rock walls, dry and bare.")}
        trees = tone.trees_of_frame(webbed)
        self.assertEqual(trees["c"], ("web", "bark"))
        self.assertEqual(trees["d"], ("", ""))
        rocky = {"a": webbed["a"], "c": webbed["c"], "d": webbed["d"], "f": ("Cave", "A plain cave of rock.")}
        self.assertEqual(tone.trees_of_frame(rocky)["c"], ("", ""))

    def test_a_tree_hollow_is_a_round_vault_without_dripstone(self):
        """A tree's hollow is round in plan and vaulted high, with its own surfaces (wood, bark, web) and no dripstone."""
        rock, tree = room(1, 10, 10), room(1, 10, 10, tree=("web", "bark"))
        self.assertEqual(tree.form, "tree")
        self.assertEqual(room(1, 0, 0, owner="finished", tree=("wood", "wood")).form, "finished")
        self.assertEqual((tone.surface_of(tree), tone.floor_surface_of(tree)), ("web", "bark"))
        rises = []
        for r in (rock, tree):
            f = StoreyField(place([r]), 0)
            x, y = np.array([r.centre[0]]), np.array([r.centre[1]])
            F = f(x, y)
            base = mesh.heights(f, x, y)[1]
            rises.append(float(mesh.plain_roof(f, x, y, F, base, mesh.SEED)[0] - base[0]))
        self.assertGreater(rises[1], rises[0], "a tree's vault rises more over its middle than a cave's roof")
        self.assertEqual(formations.plan_room(StoreyField(place([tree]), 0), tree), [], "no dripstone in a tree")

    def test_overlays_need_their_rock_named_and_blend_like_tones(self):
        self.assertEqual(tone.overlays_of_text("Water drips down the walls, which are thick with moss."), {"wet": 1.0, "moss": 1.0})
        self.assertEqual(tone.overlays_of_text("The air is damp. Moss grows on a log."), {})
        g = StoreyField(place([room(1, 10, 10, overlays={"wet": 1.0}), room(2, 11, 10)]), 0)
        (ax, ay), (bx, _) = g.members[0].centre, g.members[1].centre
        wet = tone.layers_at(g, np.array([ax, bx]), np.array([ay, ay]))[:, 3 + tone.OVERLAYS.index("wet")]
        self.assertGreater(wet[0], 240)
        self.assertLess(wet[1], 15)

    def test_stain_words_count_in_any_sentence(self):
        """Step 6 (the user, 2026-12-01: "moss, fungus etc, may be some stain and dirt on the floors"): fungus, slime and filth are organic,
        crystal, salt and ore mineral, wherever the words say so; the rock need not be named."""
        self.assertEqual(tone.overlays_of_text("The stench of rotting refuse fills the air."), {"organic": 1.0})
        self.assertEqual(tone.overlays_of_text("Crystals glitter in the light of your torch."), {"mineral": 1.0})
        self.assertEqual(tone.overlays_of_text("A narrow passage leads north."), {})

    def test_floors_are_dirtiest_at_the_walls_feet_and_never_on_ice(self):
        """Dirt on every floor, gathered toward the walls and worn off in the middle where feet go; none on walls or ice; a lair dirtier."""
        def dirt(r, floor=True, at=0.0):
            """The mean dirt over a strip a fraction `at` of the way out to the room's side (0 its middle)."""
            g = StoreyField(place([r]), 0)
            (cx, cy), (hx, hy) = r.centre, r.half
            py = cy + np.linspace(-0.4, 0.4, 61) * hy
            px = np.full(py.shape, cx + at * hx)
            return float(tone.layers_at(g, np.concatenate([px, 2 * cx - px]), np.concatenate([py, py]), floor)[:, 3 + tone.OVERLAYS.index("dirt")].mean())
        plain = room(1, 10, 10)
        self.assertGreater(dirt(plain, at=0.9), dirt(plain) + 20, "more at the walls' feet than in the middle")
        self.assertGreater(dirt(plain), 0, "and some everywhere")
        self.assertEqual(dirt(plain, floor=False, at=0.9), 0.0, "no dirt on the walls")
        self.assertEqual(dirt(room(1, 10, 10, stone="ice"), at=0.9), 0.0, "none on ice")
        self.assertGreater(dirt(room(1, 10, 10, name="Lair of the Wolves"), at=0.9), dirt(plain, at=0.9), "a lair is dirtier")

    def test_stains_lie_in_patches_not_like_paint(self):
        g = StoreyField(place([room(1, 10, 10, overlays={"organic": 1.0, "mineral": 1.0})]), 0)
        (cx, cy), (hx, hy) = g.members[0].centre, g.members[0].half
        px, py = np.meshgrid(cx + np.linspace(-hx, hx, 40), cy + np.linspace(-hy, hy, 40))
        walls = tone.layers_at(g, px.ravel(), py.ravel())
        for name in ("organic", "mineral"):
            amount = walls[:, 3 + tone.OVERLAYS.index(name)]
            self.assertGreater((amount > 200).mean(), 0.05, name)
            self.assertGreater((amount < 30).mean(), 0.15, name + ": bare between")

    def test_a_rooms_tint_turns_the_frames_rock_into_its_own(self):
        """An ice room in a frame of rock is drawn ice-blue, and a rock room in an ice frame the land's rock (FEAT.453)."""
        self.assertEqual(tone.tint_of(room(1, 0, 0), "6a6058"), (1.0, 1.0, 1.0))
        blue = tone.tint_of(room(1, 0, 0, stone="ice"), "6a6058")
        self.assertGreater(blue[2], blue[0])
        back = tone.tint_of(room(1, 0, 0), tone.ICE_ROCK)
        self.assertGreater(back[0], back[2])

    def test_a_packed_tile_keeps_its_points_surfaces_and_the_floor_takes_its_own(self):
        p = place([room(1, 10, 10), room(2, 11, 10)])
        tiles = packing.tiles_of(mesh.build(StoreyField(p, 0)))
        floors = []

        def layers(v, floor):
            floors.append(floor)
            out = np.zeros((len(v), packing.LAYER_BYTES), np.int64)
            out[:, 0] = 2 if floor else 1
            out[:, 2] = np.arange(len(v)) % 256
            out[:, 6] = 77
            out[:, 8] = 201
            out[:, 9] = 128
            return out
        for batches in tiles.values():
            back = packing.unpack_tile(packing.pack_tile(batches, None, layers), with_layers=True)
            for batch, row in back.items():
                self.assertEqual(len(row), 5)
                self.assertTrue((row[4][:, 0] == (2 if batch in packing.FLOOR_BATCHES else 1)).all())
                self.assertTrue((row[4][:, 2] == np.arange(len(row[0])) % 256).all())
                self.assertTrue((row[4][:, 6] == 77).all())
                self.assertTrue((row[4][:, 8] == 201).all())
                self.assertTrue((row[4][:, 9] == 128).all())
        self.assertTrue(any(floors) and not all(floors))

    def test_tones_blend_between_rooms_and_stay_white_without_any(self):
        f = StoreyField(place([room(1, 10, 10), room(2, 11, 10)]), 0)
        self.assertTrue((np.abs(tone.at(f, np.array([165.0]), np.array([165.0])) - 1.0) < 1e-9).all())
        g = StoreyField(place([room(1, 10, 10, tone="soot"), room(2, 11, 10, tone="pale")]), 0)
        (ax, ay), (bx, by) = g.members[0].centre, g.members[1].centre
        a, m, b = [float(tone.at(g, np.array([x]), np.array([ay]))[0, 0]) for x in (ax, (ax + bx) / 2, bx)]
        self.assertLess(a, m)
        self.assertLess(m, b)

    def test_water_lies_over_a_bed_whose_bank_wanders(self):
        wet = room(1, 10, 10)
        wet.terrain = "WATER"
        p = place([wet, room(2, 11, 10)])
        f = StoreyField(p, 0)
        (ax, ay), (hx, hy) = p.rooms["1"].centre, p.rooms["1"].half
        floor = mesh.floor_field(f, np.array([ax]), np.array([ay]), f(np.array([ax]), np.array([ay])), mesh.SEED)
        self.assertLess(float(floor[0]), p.rooms["1"].floor - 0.5)       # the bed is under the water's face
        # where the floor comes up through the face along the room's side: not a straight line
        ys = np.linspace(ay - hy * 0.8, ay + hy * 0.8, 40)
        shore = []
        for y in ys:
            xs = np.linspace(ax, ax + hx + 4.0, 200)
            h = mesh.floor_field(f, xs, np.full(xs.shape, y), f(xs, np.full(xs.shape, y)), mesh.SEED)
            up = np.flatnonzero(h >= p.rooms["1"].floor)
            if len(up):
                shore.append(xs[up[0]])
        self.assertGreater(len(shore), 20)
        self.assertGreater(float(np.std(shore)), 0.2)

    def test_a_way_between_adjacent_rooms_runs_straight_through_the_middle_of_their_shared_side(self):
        # FIX.729: no L with a leg along a room's middle line; rooms laid offset get one straight line each side of the shared side's middle
        big = R.Room("1", "Cavern", "CAVERN", 9.0, 9.0, 2.0, 2.0, 0, 0.0, "", "natural", True)
        small = R.Room("2", "Cavern", "CAVERN", 10.0, 11.0, 1.0, 1.0, 0, 0.0, "", "natural", True)
        side = R.shared_side(big, small)
        mid = ((side[0] + side[2]) / 2, (side[1] + side[3]) / 2)
        path = R.walking_path(big, small)
        self.assertEqual(path, [big.centre, mid, small.centre])
        self.assertEqual(R.walking_path(small, big), [small.centre, mid, big.centre])
        far = R.Room("3", "Cavern", "CAVERN", 14.0, 9.0, 1.0, 1.0, 0, 0.0, "", "natural", True)
        self.assertEqual(R.walking_path(big, far), [big.centre, far.centre])      # no shared side: the straight line, as before

    def test_a_rib_never_closes_a_walking_line(self):
        p = place([room(1, 10, 10), room(2, 11, 10)], ways=[("1", "2")])
        (ax, ay), (bx, by) = p.rooms["1"].centre, p.rooms["2"].centre
        p.ribs.append(("1", "2", ((ax + bx) / 2, ay - 8.0, (ax + bx) / 2, ay + 8.0)))
        f = StoreyField(p, 0)
        x, y = checks.along(ax, ay, bx, by)
        self.assertLess(float(f(x, y).max()), -checks.LINE_CLEAR)

    def test_rim_at_a_bend_unfolds_again_with_the_chosen_neighbours(self):
        from unittest.mock import patch

        f = StoreyField(place([room(1, 0, 0), room(2, 1, 0, owner="built")]), 0)

        def measure(x, y, u, v, width):
            ridge = mesh.rim_to_ridge(f, x, y, u, v, width, f(x, y))
            clear = mesh.rim_off_built(f, x, y, u, v, ridge)
            return mesh.rim_unfolded(x, y, u, v, mesh.rim_in_rock(f, x, y, u, v, clear))

        for bend in (0.5, 0.75):
            x, y = np.array([(0., -4), (7, -4), (7, -bend), (4, -bend), (6, bend), (7, bend), (7, 4), (0, 4)]).T
            width = np.full_like(x, mesh.RIM)
            dx, dy = np.roll(y, -1) - np.roll(y, 1), np.roll(x, 1) - np.roll(x, -1)
            nx, ny = dx / np.hypot(dx, dy), dy / np.hypot(dx, dy)
            sx, sy = outline.smooth(np.column_stack((nx, ny)), mesh.RIM_EVEN).T
            sx, sy = sx / np.hypot(sx, sy), sy / np.hypot(sx, sy)

            smooth, original = measure(x, y, sx, sy, width), measure(x, y, nx, ny, width)
            even = smooth > original + 1e-6
            self.assertTrue((even & ~np.roll(even, 1) & ~np.roll(even, -1)).any())
            u, v = np.where(even, sx, nx), np.where(even, sy, ny)
            wide = measure(x, y, u, v, width)
            self.assertTrue((wide != np.where(even, smooth, original)).any())
            self.assertTrue(mesh.in_built(f, x + u * width, y + v * width).any())
            with patch.object(mesh, "rim_to_ridge", wraps=mesh.rim_to_ridge) as ridge:
                rx, ry = mesh.rim_edge(f, x, y, nx, ny, width)
            self.assertEqual(ridge.call_count, 2)
            self.assertIs(ridge.call_args_list[0].args[-1], ridge.call_args_list[1].args[-1])
            self.assertFalse(mesh.in_built(f, rx, ry).any())
            self.assertEqual(rx.tobytes(), (x + u * wide).tobytes())
            self.assertEqual(ry.tobytes(), (y + v * wide).tobytes())

    def test_the_shell_stays_out_of_built_rooms(self):
        # The Last Bridge Fortress (the user, 2026-11-25): a way into a built room carved the cave through it, the rock's cap and rim ran over
        # its floor, and a tall cave's ceiling and walls two storeys down rose into the built room over it.
        cave, hall = room(1, 10, 10), room(2, 11, 10, name="Storage Room", owner="built")
        deep = R.Room("3", "Underground Cavern", "CAVERN", 10.5, 9.5, 1.0, 1.0, -2, 0.0, "", "natural", True)
        deep.unseen = True
        over = R.Room("4", "Granite Chamber", "INDOORS", 10.5, 9.5, 1.0, 1.0, 0, 0.0, "", "built", False)
        p = place([cave, hall, deep, over])
        p.stubs.append(("1", R.STEP["east"], "open", "2"))      # the way east into the built room, as load() lays it
        for storey, built in ((0, hall), (-2, over)):
            parts = mesh.build(StoreyField(p, storey))
            (cx, cy), (hx, hy) = built.centre, built.half
            base = (built.storey - storey) * mesh.LEVEL
            for name, (v, _n, tri) in parts.items():
                mid = v[tri].mean(axis=1)
                # (a wall's foot splays 0.1 into the rock, under the built room's own kit wall)
                inside = (np.abs(mid[:, 0] - cx) < hx - 0.3) & (np.abs(-mid[:, 2] - cy) < hy - 0.3) & (mid[:, 1] > base - 0.05) & (mid[:, 1] < base + 3.0)
                self.assertFalse(inside.any(), "storey %d's %s stands in built room %s" % (storey, name, built.id))

    def test_a_broken_roof_stays_under_a_built_room_above(self):
        for wear in ("collapsed", "water", ""):
            for x, y in ((10, 10), (23, -7), (41, 18), (5, 33)):
                caves = [room(1 + i, x + i % 3 - 1, y + i // 3 - 1, wear=wear) for i in range(9)]
                over = R.Room("20", "Cellar Room", "INDOORS", x - 0.5, y - 0.5, 1.0, 1.0, 1, 0.0, "", "built", False)
                pairs = [(a.id, b.id) for a in caves for b in caves if a.id < b.id and abs(a.centre[0] - b.centre[0]) + abs(a.centre[1] - b.centre[1]) == 1]
                parts = mesh.build(StoreyField(place(caves + [over], pairs), 0))
                (cx, cy), (hx, hy) = over.centre, over.half
                for name, (v, _n, tri) in parts.items():
                    inside = (np.abs(v[:, 0] - cx) < hx) & (np.abs(-v[:, 2] - cy) < hy) & (v[:, 1] > mesh.LEVEL - 0.05)
                    self.assertFalse(inside.any(), "%s cave at %s: its %s rises into the built room above" % (wear or "plain", (x, y), name))

    def test_no_wall_stands_across_a_way_leaving_the_shell(self):
        # MAPEDIT.1218 (the Hewn Halls 109770): the shell's wall stood along a built room's side across the way into it, its foot leaning
        # into the cave; a way out's flat end leaned over the way's last stretch. Any finish, anywhere on the noise.
        from bake.tools import cave_shell_census as C
        for owner in ("natural", "rough", "finished"):
            for x, y in ((10, 10), (23, 7), (41, 30)):
                cave, hall = room(1, x, y, owner=owner), room(2, x + 1, y, name="Hewn Halls", owner="built")
                p = place([cave, hall])
                p.stubs.append(("1", R.STEP["east"], "open", "2"))       # into the built room beside it
                p.stubs.append(("1", R.STEP["south"], "open", "99"))     # out, to a room of another frame
                parts = mesh.build(StoreyField(p, 0))
                self.assertIn("walls", parts)
                (cx, cy), (hx, hy) = cave.centre, cave.half
                for (ex, ey), what in (((cx + hx - 0.1, cy), "into the built room"), ((cx, cy - hy - STUB_PAST + 0.4), "out")):
                    for eye in (0.4, 1.2, 2.4):
                        for name in ("walls", "walls_high"):
                            if name in parts:
                                v, _n, tri = parts[name]
                                hit = C.segment_hits((cx, eye, -cy), (ex, eye, -ey), v, tri)
                                self.assertFalse(hit.any(), "%s at %s: a wall across the way %s at %.1f up" % (owner, (x, y), what, eye))
                (bx, by), (bhx, bhy) = hall.centre, hall.half
                for name, (v, _n, tri) in parts.items():
                    mid = v[tri].mean(axis=1)
                    inside = (np.abs(mid[:, 0] - bx) < bhx - 0.3) & (np.abs(-mid[:, 2] - by) < bhy - 0.3) & (mid[:, 1] > -0.05) & (mid[:, 1] < 3.0)
                    self.assertFalse(inside.any(), "%s at %s: the shell's %s stands in the built room" % (owner, (x, y), name))

    def test_no_void_shows_from_a_built_room_beside_the_ways_opening(self):
        # MAPEDIT.1218 (the Hewn Halls 109770): the built room draws no side where a way from the shell crosses into it, and the shell's
        # rock beside the way's hollow had no face there: from the room, low or from above, black holes into the void either side of the
        # way, where the cut wall's ends met the side. A hidden way's side is all rock until its patch is shown. Any finish, anywhere.
        from bake.tools import cave_shell_census as C
        for owner in ("natural", "rough", "finished"):
            for x, y in ((10, 10), (23, 7), (41, 30)):
                for word in ("open", "secret"):
                    cave, hall = room(1, x, y, owner=owner), room(2, x, y + 1, name="Hewn Halls", owner="built")
                    p = place([cave, hall])
                    if word == "open":
                        p.stubs.append(("1", R.STEP["north"], "open", "2"))
                    else:
                        p.secrets.append(("1", R.STEP["north"], "north", "2"))
                    view = C.from_parts(mesh.build(StoreyField(p, 0)))
                    self.assertEqual(C.cut_end_gaps(p, 0, view), {}, "%s at %s, %s way: the void shows beside it" % (owner, (x, y), word))

    def test_the_shell_closes_a_side_into_a_built_room_up_to_its_ceiling_whatever_its_kit(self):
        from bake.tools import cave_shell_census as C
        for owner in ("natural", "rough"):
            for x, y, lift in ((10, 10, 0.0), (23, 7, 2.0)):
                cave = room(1, x, y, owner=owner)
                hall = R.Room("2", "Shattered Forge", "INDOORS", x - 0.5, y + 0.5, 1.0, 1.0, 0, lift, "dwarven_ruined", "built", False)
                p = place([cave, hall])
                p.stubs.append(("1", R.STEP["north"], "open", "2"))
                parts = mesh.build(StoreyField(p, 0))
                view = C.from_parts(parts)
                (cx, cy), (hx, hy) = hall.centre, hall.half
                side = cy - hy
                for along in (-6.0, -4.5, 4.5, 6.0):
                    for eye in (0.6, 2.4, 3.4, mesh.BUILT_CEILING - 0.3):
                        h = lift + eye
                        seen = C.sight((cx + along, h, -(side + 1.0)), (cx + along, h, -(side - 4.0)), view, C.SEEN)
                        self.assertTrue(seen, "%s at %s: the void shows beside the way at %.1f, %.1f up" % (owner, (x, y), along, eye))
                way_roof = float(mesh.heights(StoreyField(p, 0), np.array([cx]), np.array([side]))[1][0])
                over = C.sight((cx, lift + mesh.BUILT_CEILING - 0.2, -(side + 1.0)), (cx, lift + mesh.BUILT_CEILING - 0.2, -(side - 4.0)), view, C.SEEN)
                if lift + mesh.BUILT_CEILING - 0.2 > way_roof + 0.5:
                    self.assertTrue(over, "%s at %s: the void shows over the way, under the built room's ceiling" % (owner, (x, y)))
                v, _n, tri = parts["walls"]
                mid = v[tri].mean(axis=1)
                on = np.abs(-mid[:, 2] - side) < 0.1
                self.assertLess(float(mid[on, 1].max()), lift + mesh.BUILT_CEILING - 0.5, "what stands over the cap is seen only from inside")
                hall.kit = "dwarven"
                self.assertGreater(len(mesh.jambs(StoreyField(p, 0))[0][1]), 0, "%s at %s: the face stands whatever the kit" % (owner, (x, y)))

    def test_no_rock_stands_across_a_doorway_of_a_built_room_however_far_below_the_cave_lies(self):
        window = {"width": 2.8, "height": 3.45, "depth": 0.5, "at": [0.0, 8.0]}
        for owner in ("natural", "rough", "finished"):
            for x, y, drop in ((10, 10, 0.0), (23, 7, 2.3), (41, 30, 4.6), (15, 52, 9.0)):
                for framed, tall in ((True, 3.2), (False, 2.3)):
                    cave = room(1, x, y, owner=owner)
                    hall = R.Room("2", "Great Hall", "INDOORS", x - 0.5, y + 0.5, 1.0, 1.0, 0, drop, "dwarven", "built", True)
                    p = place([cave, hall])
                    p.stubs.append(("1", R.STEP["north"], "open", "2"))
                    if framed:
                        p.windows = [("1", "north", window, "2")]
                    parts = mesh.build(StoreyField(p, 0))
                    (cx, _cy), (_hx, hy) = hall.centre, hall.half
                    side = hall.centre[1] - hy
                    for across in (-1.0, 0.0, 1.0):
                        for up in (0.3, 1.2, tall):
                            a, b = (cx + across, drop + up, -(side + 0.6)), (cx + across, drop + up, -(side - 0.6))
                            shut = [name for name, (v, _n, tri) in parts.items() if len(tri) and segment_hits(a, b, v, np.asarray(tri)).any()]
                            self.assertEqual(shut, [], "%s at %s, %.1f below, framed %s: the shell's rock stands in the doorway %.1f across, %.1f up"
                                             % (owner, (x, y), drop, framed, across, up))

    def test_a_shell_room_keeps_its_floor_to_its_side_into_a_room_it_does_not_draw(self):
        for sky, lift in (("open", -0.8), ("open", 2.4), ("roofed", -1.5), ("roofed", 1.0)):
            cave = room(1, 10, 10)
            other = R.Room("2", "Beyond", "SHALLOW" if sky == "open" else "INDOORS", 9.5, 8.5, 1.0, 1.0, 0, lift, "dwarven", "built", False, sky=sky)
            p = place([cave, other])
            p.stubs.append(("1", R.STEP["south"], "open", "2"))
            (cx, cy), (hx, hy) = cave.centre, cave.half
            along = np.linspace(cx - hx * 0.9, cx + hx * 0.9, 9)
            for depth in (0.0, 0.5, 2.0):
                fl, _ce = mesh.heights(StoreyField(p, 0), along, np.full(along.shape, cy - hy + depth))
                self.assertTrue(np.allclose(fl, cave.floor), "%s room %.1f off: the shell's floor %.2f in from its side is its own room's, not %s"
                                % (sky, lift, depth, np.round(fl, 2)))

    def test_two_shell_rooms_still_blend_their_floors_at_their_side(self):
        low, high = room(1, 10, 10), room(2, 10, 9)
        high.floor = 1.0
        p = place([low, high], ways=[("1", "2")])
        (cx, cy), (hx, hy) = low.centre, low.half
        fl, _ce = mesh.heights(StoreyField(p, 0), np.array([cx]), np.array([cy - hy]))
        self.assertTrue(0.2 < float(fl[0]) < 0.8, "two shell rooms meet between their floors: %.2f" % float(fl[0]))

    def test_the_floor_between_two_linked_shell_rooms_is_never_steeper_than_the_walk(self):
        for gap in (0.3, 2.3, 5.0, 11.5):
            for x, y in ((10, 9), (11, 10), (10, 11)):
                low, high = room(1, 10, 10), room(2, x, y)
                high.floor = gap
                p = place([low, high], ways=[("1", "2")])
                f = StoreyField(p, 0)
                pts = mesh.path_points(p.links[0][3])
                fl, ce = mesh.heights(f, pts[:, 0], pts[:, 1])
                run = np.hypot(*np.diff(pts, axis=0).T)
                steepest = float((np.abs(np.diff(fl)) / run).max())
                self.assertLessEqual(steepest, mesh.WALK_GRADE + 1e-6, "gap %.1f toward %s: the walk climbs at %.2f" % (gap, (x, y), steepest))
                old_fl, old_ce = mesh.ramped(f, pts[:, 0], pts[:, 1], *mesh.blended(f, pts[:, 0], pts[:, 1]))
                self.assertTrue(np.allclose(ce - fl, old_ce - old_fl), "gap %.1f: the roof follows the ramp, the headroom kept" % gap)

    def test_a_door_on_a_ramped_side_stands_on_the_ramp(self):
        low, high = room(1, 10, 10), room(2, 10, 9)
        high.floor = 2.3
        p = place([low, high], ways=[("1", "2")])
        p.doors = {"1:south": {"leaf": "kit"}}
        f = StoreyField(p, 0)
        self.assertNotEqual(mesh.grades(f), [])
        x0, y0, x1, y1 = mesh.thresholds(f)[0]
        X, Y = np.meshgrid(np.linspace(x0, x1, 17), np.linspace(y0, y1, 17))
        ground = mesh.floor_field(f, X, Y, f(X, Y), mesh.SEED)
        base, _ce = mesh.heights(f, X, Y)
        self.assertTrue(np.allclose(ground, base + mesh.FLOOR_OVER), "the threshold is the ramp itself, no roll on it")
        (cx, cy), (hx, hy) = low.centre, low.half
        along = np.linspace(cx - mesh.DOOR_HALF, cx + mesh.DOOR_HALF, 17)
        sill = mesh.floor_field(f, along, np.full(along.shape, cy - hy), f(along, np.full(along.shape, cy - hy)), mesh.SEED)
        self.assertLess(float(sill.max() - sill.min()), 0.02, "the leaf's foot along the side stands level on the ramp")

    def test_two_linked_shell_rooms_within_the_walk_keep_their_blend(self):
        low, high = room(1, 10, 10), room(2, 10, 9)
        high.floor = 0.3
        p = place([low, high], ways=[("1", "2")])
        f = StoreyField(p, 0)
        self.assertEqual(mesh.grades(f), [])
        X, Y = np.meshgrid(np.linspace(4.0, 16.0, 49), np.linspace(-2.0, 16.0, 73))
        fl, ce = mesh.heights(f, X, Y)
        old_fl, old_ce = mesh.ramped(f, X, Y, *mesh.blended(f, X, Y))
        self.assertTrue(np.array_equal(fl, old_fl) and np.array_equal(ce, old_ce))

    def test_a_room_under_the_sky_is_no_built_room_and_a_way_into_it_ends_open(self):
        cave = room(1, 10, 10)
        hall = R.Room("2", "Hall", "INDOORS", 10.5, 9.5, 1.0, 1.0, 0, 0.0, "dwarven", "built", False, sky="roofed")
        lake = R.Room("3", "Lake", "SHALLOW", 9.5, 8.5, 1.0, 1.0, 0, 0.0, "numenorean", "built", False, sky="open")
        p = place([cave, hall, lake])
        self.assertEqual(p.built_on(0), [hall])
        self.assertEqual(p.open_on(0), [lake])
        self.assertEqual([R.end_of(p, "1", o, step) for o, step in (("2", (1, 0)), ("3", (0, -1)), ("99", (0, 1)))],
                         [R.ROOM_END, R.OPEN_END, R.OUT_END])
        self.assertEqual(R.end_of(p, "1", "2", (0, 1)), R.OUT_END, "a way that leaves by another side than the one the room lies across")

    def test_the_rock_ends_on_its_own_edge_toward_a_room_under_the_sky_with_the_way_a_mouth(self):
        from bake.tools import cave_shell_census as C
        from bake.cave_shell import field as fields
        for owner in ("natural", "rough", "finished"):
            for x, y, lift in ((10, 10, 0.0), (23, 7, 0.0), (41, 30, -0.8)):
                for way in (True, False):
                    cave = room(1, x, y, owner=owner)
                    lake = R.Room("2", "Lake", "SHALLOW", x - 0.5, y - 1.5, 1.0, 1.0, 0, lift, "numenorean", "built", False, sky="open")
                    p = place([cave, lake])
                    if way:
                        p.stubs.append(("1", R.STEP["south"], "ford", "2"))
                    parts = mesh.build(StoreyField(p, 0))
                    view = C.from_parts(parts)
                    (cx, cy), (hx, hy) = cave.centre, cave.half
                    side = cy - hy
                    what = "%s at %s, %s" % (owner, (x, y, lift), "a way" if way else "no way")
                    for name in ("cap", "rim", "walls"):
                        v, _n, tri = parts[name]
                        e = np.concatenate([tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]]])
                        e.sort(axis=1)
                        u, count = np.unique(e, axis=0, return_counts=True)
                        b = u[count == 1]
                        a, z = v[b[:, 0]], v[b[:, 1]]
                        on = (np.abs(-a[:, 2] - side) < 0.05) & (np.abs(-z[:, 2] - side) < 0.05) & (np.hypot(a[:, 0] - z[:, 0], a[:, 2] - z[:, 2]) > 0.5)
                        self.assertFalse(on.any(), "%s: the %s ends straight on the side's line" % (what, name))
                    for name, (v, _n, tri) in parts.items():
                        corners = v[tri]
                        deep = (-corners[:, :, 2].max(axis=1) < side - fields.MOUTH_REACH - mesh.EDGE_OUT) & (np.abs(corners[:, :, 0].mean(axis=1) - cx) < hx)
                        deep &= corners[:, :, 1].max(axis=1) > lift + 0.15
                        self.assertFalse(deep.any(), "%s: the shell's %s stands over the open room's floor" % (what, name))
                    for along in (-6.0, -4.0, 4.0, 6.0):
                        for eye in (0.6, 1.6):
                            seen = C.sight((cx + along, lift + eye, -(side - 6.0)), (cx + along, lift + eye, -(side + 3.0)), view, C.SEEN)
                            self.assertTrue(seen, "%s: the void shows from the open room at %.1f, %.1f up" % (what, along, eye))
                    if way:
                        for eye in (0.4, 1.2, 2.4):
                            for name in ("walls", "walls_high", "rim", "cap"):
                                v, _n, tri = parts[name]
                                hit = C.segment_hits((cx, eye, -cy), (cx, lift + eye, -(side - 3.0)), v, tri)
                                self.assertFalse(hit.any(), "%s: the %s closes the mouth at %.1f up" % (what, name, eye))

    def test_a_way_into_another_frames_room_opens_onto_its_outside_cell(self):
        from bake.side_pieces import shell_rock
        from bake.cave_shell import field as fields
        for owner in ("natural", "rough", "finished"):
            for side in ("east", "north", "west", "south"):
                cave = room(1, 10, 10, owner=owner)
                p = place([cave])
                p.stubs.append(("1", R.STEP[side], "portal", "99"))
                R.stand_outside(p, frame_row(cave), [way_edge("1", side, "99")])
                what = "%s, out %s" % (owner, side)
                self.assertEqual(R.end_of(p, "1", "99", R.STEP[side]), R.OPEN_END, what)
                parts = mesh.build(StoreyField(p, 0))
                dx, dy = R.STEP[side]
                (cx, cy), (hx, hy) = cave.centre, cave.half
                reach = (hx if dx else hy) + fields.MOUTH_REACH + 0.5
                for eye in (0.4, 1.2, 2.4):
                    for name in ("walls", "walls_high", "rim", "cap"):
                        if name not in parts:
                            continue
                        v, _n, tri = parts[name]
                        hit = segment_hits((cx, eye, -cy), (cx + dx * reach, eye, -(cy + dy * reach)), v, tri)
                        self.assertFalse(hit.any(), "%s: the %s closes the way out at %.1f up" % (what, name, eye))
                x0, y0, x1, y1 = shell_rock.outside_box((cave.west, cave.south, cave.west + 1.0, cave.south + 1.0), side)
                for name, (v, _n, tri) in parts.items():
                    middle = v[tri].mean(axis=1)
                    over = (middle[:, 0] > (x0 + 0.25) * R.CELL) & (middle[:, 0] < (x1 - 0.25) * R.CELL) \
                        & (-middle[:, 2] > (y0 + 0.25) * R.CELL) & (-middle[:, 2] < (y1 - 0.25) * R.CELL) & (middle[:, 1] > 0.15)
                    self.assertFalse(over.any(), "%s: the shell's %s stands over the outside cell" % (what, name))

    def test_a_hidden_way_out_opens_onto_its_outside_cell_when_shown(self):
        from bake.side_pieces import shell_rock
        from bake.cave_shell import step
        from bake.cave_shell.field import MOUTH_REACH
        from bake.tools import cave_shell_census as C

        for side, flag in (("east", "secret"), ("south", "hidden"), ("west", "secret"), ("north", "hidden")):
            with self.subTest(side=side, flag=flag):
                cave = room(1, 10, 10)
                p = place([cave])
                direction = R.STEP[side]
                p.secrets = [(cave.id, direction, side, "99")]
                rows = frame_row(cave)
                edges = [dict(way_edge(cave.id, side, "99"), discovery={flag: True})]
                self.assertEqual(shell_rock.frame_ways_out(rows, edges), [(cave.id, side)])
                R.stand_outside(p, rows, edges)

                main = StoreyField(p, 0)
                tiles = C.from_parts(step.built_parts(main, p, 0))
                [(key, row, raw)] = secrets.patches(p, 0, main=main)
                self.assertEqual(key, f"{cave.id}:{side}")
                rect = row["rect"]
                patch = {batch: (v, t.reshape(-1, 3)) for batch, (v, _, t, _) in packing.unpack_tile(raw).items()}
                rest = C.keep(tiles, C.in_rects([rect]))
                self.assertEqual(C.seam_gaps(rect, patch, rest), [])

                dx, dy = direction
                sx, sy = R.side_point(cave, direction)
                cx, cy = cave.centre
                x, z = sx + dx * MOUTH_REACH, -(sy + dy * MOUTH_REACH)
                self.assertLessEqual(rect[0], x)
                self.assertLessEqual(x, rect[2])
                self.assertLessEqual(rect[1], z)
                self.assertLessEqual(z, rect[3])
                floor, _ = patch[C.FLOOR]
                self.assertGreater(np.max((floor[:, 0] - sx) * dx + (-floor[:, 2] - sy) * dy), 0.0)

                start = (cx, 1.2, -cy)
                end = (x + dx, 1.2, z - dy)
                walls = (C.WALLS, C.HIGH, C.RIM_CAP)
                self.assertTrue(any(segment_hits(start, end, *tiles[name]).any() for name in walls if name in tiles))
                for shown in (rest, patch):
                    for name in walls:
                        if name in shown:
                            self.assertFalse(segment_hits(start, end, *shown[name]).any(), name)

    def test_a_way_with_nothing_across_stays_blind(self):
        cave, kept = room(1, 10, 10), R.Room("2", "Hall", "INDOORS", 10.25, 9.25, 1.0, 1.0, 0, 0.0, "dwarven", "built", False, sky="roofed")
        hidden = dict(way_edge("1", "south", "98"), discovery={"secret": True})
        p = place([cave, kept])
        p.stubs += [("1", R.STEP["east"], "portal", "99"), ("1", R.STEP["west"], "open", "97")]
        R.stand_outside(p, dict(frame_row(cave), **frame_row(kept)), [way_edge("1", "east", "99"), hidden])
        self.assertEqual(p.outside, {})
        for other, side in (("99", "east"), ("97", "west"), ("98", "south")):
            self.assertEqual(R.end_of(p, "1", other, R.STEP[side]), R.OUT_END, side)
        f = StoreyField(p, 0)
        (cx, cy), (hx, hy) = cave.centre, cave.half
        self.assertGreater(float(f(np.array([cx - hx - STUB_PAST - 1.0]), np.array([cy]))[0]), 0.0, "the blind way west ends in rock")

    def test_a_blind_way_ends_in_the_shells_dark_from_its_foot_to_its_head(self):
        for side in ("north", "east", "south", "west"):
            with self.subTest(side=side):
                cave = room(1, 10, 10)
                p = place([cave])
                p.stubs.append(("1", R.STEP[side], "open", "99"))
                f = StoreyField(p, 0)
                parts = mesh.build(f)
                (cx, cy), (dx, dy) = cave.centre, R.STEP[side]
                sx, sy = R.side_point(cave, R.STEP[side])
                for height in (0.6, 1.1, 1.8, 2.4):
                    for off in (-0.8, 0.0, 0.8):
                        start = (cx + dy * off, height, -(cy + dx * off))
                        end = (sx + dx * 3.0 + dy * off, height, -(sy + dy * 3.0 + dx * off))
                        self.assertIn(first_hit(parts, start, end), ENDS, (height, off))
                for name in ENDS:
                    if name in parts:
                        v, _n, tri = parts[name]
                        mid = v[tri].mean(axis=1)
                        past = (mid[:, 0] - sx) * dx + (-mid[:, 2] - sy) * dy
                        self.assertGreater(float(past.min()), STUB_PAST - 0.5, "the dark is the way's end alone")

    def test_a_blind_way_never_opens_into_a_cave_it_does_not_lead_to(self):
        steps = {"north": (0, 1), "east": (1, 0), "south": (0, -1), "west": (-1, 0)}
        for side, (dx, dy) in steps.items():
            for both in (False, True):
                with self.subTest(side=side, both=both):
                    one, two = room(1, 10, 10), room(2, 10 + dx, 10 + dy)
                    p = place([one, two])
                    p.stubs.append(("1", (dx, dy), "open", "98"))
                    if both:
                        p.stubs.append(("2", (-dx, -dy), "open", "99"))
                    f = StoreyField(p, 0)
                    (x, y), past = R.side_point(one, (dx, dy)), np.linspace(-6.0, 6.0, 97)
                    line = f(x + dx * past, y + dy * past)
                    self.assertLess(float(line[past < -2.0].max()), 0.0, "the way is there")
                    self.assertGreater(float(line[np.abs(past) < 0.4].min()), 0.0, "rock stands between the two caves")
                    parts = mesh.build(f)
                    for height in (1.1, 1.8):
                        for a, b in ((one, two), (two, one)) if both else ((one, two),):
                            start, end = ((r.centre[0], height, -r.centre[1]) for r in (a, b))
                            self.assertIn(first_hit(parts, start, end), ENDS)
                    for along in np.arange(-3.0, 3.1, 0.5):
                        for over in (-0.5, -0.3, -0.1, 0.1, 0.3, 0.5):
                            at = (x + dx * over + abs(dy) * along, -(y + dy * over + abs(dx) * along))
                            self.assertIsNotNone(first_hit(parts, (at[0], 9.0, at[1]), (at[0], 0.5, at[1])), "the rock between them has a top")

    def test_the_wall_behind_a_blind_way_is_no_dark_end(self):
        p = place([room(1, 10, 10), room(2, 11, 10)])
        p.stubs.append(("1", (1, 0), "open", "98"))
        (x0, y0), (x1, y1) = p.rooms["1"].centre, p.rooms["2"].centre
        self.assertNotIn(first_hit(mesh.build(StoreyField(p, 0)), (x1, 1.1, -y1), (x0, 1.1, -y0)), ENDS)

    def test_a_way_that_leads_on_has_no_dark_end(self):
        cave = room(1, 10, 10)
        sky = R.Room("2", "Meadow", "FIELD", 10.5, 9.5, 1.0, 1.0, 0, 0.0, "", "built", False, sky="open")
        hall = R.Room("3", "Hall", "INDOORS", 8.5, 9.5, 1.0, 1.0, 0, 0.0, "dwarven", "built", False, sky="roofed")
        for name, other, side in (("the next cave", room(4, 10, 11), "north"), ("open country", sky, "east"), ("a built room", hall, "west")):
            with self.subTest(name):
                p = place([cave, other], [("1", other.id)] if other.shell else ())
                if not other.shell:
                    p.stubs.append(("1", R.STEP[side], "open", other.id))
                self.assertEqual(set(mesh.build(StoreyField(p, 0))) & set(ENDS), set())

    def test_an_unfound_hidden_blind_way_shows_no_dark(self):
        cave = room(1, 10, 10)
        p = place([cave])
        p.secrets = [("1", R.STEP["east"], "east", "99")]
        main = StoreyField(p, 0)
        self.assertEqual(set(mesh.build(main)) & set(ENDS), set(), "the storey's own tiles hold the way as solid rock")
        [(_key, _row, raw)] = secrets.patches(p, 0, main=main)
        self.assertTrue(set(packing.unpack_tile(raw)) & {packing.BATCHES.get(name) for name in ENDS}, "found, its patch ends in the dark")

    def test_a_one_way_exit_out_of_the_frame_is_a_way_out(self):
        """An exit with no way back has no `b`: its edge names the far room in `far` (the well's bottom 17874, the pine forest's cave 20680)."""
        from bake.side_pieces import shell_rock
        cave = room(1, 10, 10)
        edge = dict(way_edge("1", "west", "99"), b=None, dir_b=None, exit_b=False, far="99")
        self.assertEqual(shell_rock.frame_ways_out(frame_row(cave), [edge]), [("1", "west")])
        self.assertEqual(shell_rock.frame_ways_out(frame_row(cave), [dict(edge, kind="closed")]), [])

    def test_a_cave_opens_onto_land_of_its_frame_that_stands_elsewhere(self):
        """A cave's way to open land of its own frame that is not across the side (112397 east, 100838 east) ends in a mouth onto the outside cell."""
        from bake.side_pieces import shell_rock
        for name, far_at, storey, sky, out in (("away", (13, 12), 0, "open", True), ("over the side", (11, 10), 1, "open", True),
                                               ("across", (11, 10), 0, "open", False), ("away under rock", (13, 12), 0, "underground", False)):
            with self.subTest(name):
                cave, land = room(1, 10, 10), room(2, *far_at, owner="built", sky=sky)
                land.storey = storey
                p = place([cave, land])
                p.stubs.append(("1", R.STEP["east"], "open", "2"))
                rows = dict(frame_row(cave), **frame_row(land))
                rows["2"][8] = sky
                edges = [way_edge("1", "east", "2")]
                self.assertEqual(shell_rock.frame_ways_out(rows, edges), [("1", "east")] if out else [])
                R.stand_outside(p, rows, edges)
                beside = name == "across"
                self.assertEqual(R.end_of(p, "1", "2", R.STEP["east"]), R.OPEN_END if out or beside else R.OUT_END)
                met = R.across(p, "1", "2", R.STEP["east"])
                self.assertEqual(met.id, "1:east" if out else "2")
                if not out:
                    continue
                parts = mesh.build(StoreyField(p, 0))
                (cx, cy), reach = cave.centre, cave.half[0] + 2.0
                for part in ("walls", "walls_high", "end", "end_high", "rim", "cap"):
                    if part in parts:
                        v, _n, tri = parts[part]
                        self.assertFalse(segment_hits((cx, 1.2, -cy), (cx + reach, 1.2, -cy), v, tri).any(), part + " closes the way out")

    def test_a_cave_opens_onto_no_water_its_frame_holds_over_it(self):
        from bake.side_pieces import shell_rock
        cave, wet = room(1, 10, 10), room(2, 13, 12, owner="built", sky="open")
        wet.terrain = "UNDERWATER"
        self.assertEqual(shell_rock.frame_ways_out(dict(frame_row(cave), **frame_row(wet)), [way_edge("1", "east", "2")]), [])

    def test_an_open_room_of_a_frame_gains_no_way_out_to_its_own_land(self):
        from bake.side_pieces import shell_rock
        here, there = room(1, 10, 10, owner="built", sky="open"), room(2, 13, 12, owner="built", sky="open")
        self.assertEqual(shell_rock.frame_ways_out(dict(frame_row(here), **frame_row(there)), [way_edge("1", "east", "2")]), [])

    def test_an_outside_cell_never_overlaps_a_frame_room(self):
        from bake.side_pieces import shell_rock
        rng = np.random.default_rng(7)
        for _ in range(40):
            cells = {(int(x), int(y), int(z)) for x, y, z in rng.integers(0, 4, size=(9, 3))}
            rows = {str(n): [x - 0.5, y - 0.5, 1.0, 1.0, z, 0.0, 1.0, "kkkk", "underground", "CAVERN", "", ""]
                    for n, (x, y, z) in enumerate(sorted(cells))}
            edges = [way_edge(k, side, "out%s" % k) for k in rows for side in ("north", "east", "south", "west")]
            for k, side in shell_rock.frame_ways_out(rows, edges):
                r = rows[k]
                box = shell_rock.outside_box(shell_rock.lattice_rect(r), side)
                for o, q in rows.items():
                    if o == k or q[4] != r[4]:
                        continue
                    x0, y0, x1, y1 = shell_rock.lattice_rect(q)
                    self.assertFalse(min(box[2], x1) - max(box[0], x0) > 0.01 and min(box[3], y1) - max(box[1], y0) > 0.01,
                                     "%s %s's outside cell lies on room %s" % (k, side, o))

    def test_a_far_exit_cuts_no_tunnel_through_the_rooms_between(self):
        a, mid, b = room(1, 10, 10), room(2, 12, 10), room(3, 14, 10)
        self.assertTrue(R.runs_through(a, b, [a, mid, b]))
        self.assertFalse(R.runs_through(a, room(4, 11, 10), [a, mid]))

    def test_a_room_field_knows_its_rock_and_its_floor(self):
        p = place([room(1, 10, 10)])
        f = StoreyField(p, 0)
        r = p.rooms["1"]
        west, north, depth, floor = mesh.room_field(f, r)
        self.assertEqual(depth.shape, floor.shape)
        middle = depth[depth.shape[0] // 2, depth.shape[1] // 2]
        self.assertGreater(middle, 1.0)
        self.assertLess(depth[0, 0], 0.0)
        raw = packing.pack_fields([("1", west, north, depth, floor)])
        self.assertEqual(len(raw), 4 + 16 + depth.size * 3 + 2)

    def test_named_formations_take_their_places_before_random_growth(self):
        names = R.growth_of_text("Stalactites hang over a stalagmite. Flowstone covers the wall beneath more stalactites.")
        self.assertEqual(names, ("stalactite", "stalagmite", "flowstone"))
        self.assertFalse(R.growth_of_text("Stalactite-like teeth, a pillar like a stalagmite and no flowstone."))
        for seed in range(12):
            r = room(seed, 10, 10, named_growth=names)
            f = StoreyField(place([r]), 0)
            pieces = formations.plan_room(f, r)
            self.assertEqual(pieces, formations.plan_room(f, r))
            self.assertEqual(tuple(p["kind"].split("_")[0] for p in pieces[:3]), names)
            self.assertNotEqual(pieces[1]["kind"], "stalagmite_broken")

    def test_named_growth_respects_floor_models_and_collapses(self):
        names = R.growth_of_text("Stalactites and stalagmites.")
        r = room(1, 10, 10, named_growth=names)
        p = place([r])
        x, y = r.centre
        p.floor_models = [(r.id, (x - 9, y - 9, x + 9, y + 9))]
        self.assertEqual(formations.plan_room(StoreyField(p, 0), r), [])
        fallen = room(1, 10, 10, wear="collapsed", named_growth=names)
        pieces = formations.plan_room(StoreyField(place([fallen]), 0), fallen)
        self.assertLessEqual({p["kind"] for p in pieces}, {"rubble", "stalagmite_broken", "stones"})

    def test_named_stalactites_hang_in_every_natural_rock(self):
        kinds = {k.name: k for k in formations.KINDS}
        names = R.growth_of_text("Large stalactites hang over a single stalagmite.")
        for shape in ({"rock": "basalt"}, {"wear": "water-worn"}):
            for seed in range(12):
                with self.subTest(shape=shape, seed=seed):
                    named, bare = room(seed, 10, 10, named_growth=names, **shape), room(seed, 10, 10, **shape)
                    self.assertIn(named.form, formations.NAMED_ONLY)
                    f = StoreyField(place([named]), 0)
                    pieces = formations.plan_room(f, named)
                    self.assertGreaterEqual(len(pieces), 3)
                    self.assertEqual({p["kind"].split("_")[0] for p in pieces}, {"stalactite"})
                    cx, cy = named.centre
                    for one in pieces:
                        x, y = np.array([cx + one["x"]]), np.array([cy - one["z"]])
                        tip = one["y"] - kinds[one["kind"]].size * one["scale"]
                        if np.hypot(one["x"], one["z"]) < STAND:
                            self.assertGreaterEqual(tip, formations.HEAD - 0.2)
                        self.assertGreater(-float(f(x, y)[0]), 0.0)
                    self.assertEqual(formations.plan_room(StoreyField(place([bare]), 0), bare), [])
        dug = room(1, 10, 10, named_growth=names, rock="basalt", owner="rough")
        self.assertEqual(dug.form, "columnar")
        self.assertEqual(formations.plan_room(StoreyField(place([dug]), 0), dug), [])
        for shape in ({"rock": "basalt"}, {"wear": "water-worn"}):
            with self.subTest(shape=shape):
                standing = room(1, 10, 10, named_growth=R.growth_of_text("A single stalagmite stands here."), **shape)
                self.assertEqual(formations.plan_room(StoreyField(place([standing]), 0), standing), [])
                drip = room(1, 10, 10, named_growth=R.growth_of_text("Dripstone covers the walls."), **shape)
                grown = {p["kind"].split("_")[0] for p in formations.plan_room(StoreyField(place([drip]), 0), drip)}
                self.assertTrue(grown and grown <= {"stalactite", "flowstone"})
                flooded = room(1, 10, 10, named_growth=names, **shape)
                flooded.terrain = "UNDERWATER"
                self.assertEqual(formations.plan_room(StoreyField(place([flooded]), 0), flooded), [])

    def lake(self, seed, terrain="WATER", words="Stalactites hang over a stalagmite and flowstone.", **shape):
        r = room(seed, 10, 10, named_growth=R.growth_of_text(words), paired=R.pair_of_text(words), **shape)
        r.terrain = terrain
        return r

    def over_water(self, p, r):
        f = StoreyField(p, 0)
        pieces = formations.plan_room(f, r)
        self.assertEqual(pieces, formations.plan_room(f, r))
        kinds = {k.name: k for k in formations.KINDS}
        cx, cy = r.centre
        for one in pieces:
            k = kinds[one["kind"]]
            self.assertEqual(k.place, "ceiling")
            x, y = cx + one["x"], cy - one["z"]
            tip = one["y"] - k.size * one["scale"]
            self.assertGreaterEqual(tip, formations.LEAST_TIP - 1e-3, "measured from the water, not the bed")
            near = min((float(segment(np.array([x]), np.array([y]), *line)[0]) for line in f.lines + f.secret_lines), default=1e9)
            if near - WAY_HALF < k.radius * one["scale"] or np.hypot(x - cx, y - cy) < STAND:
                self.assertGreaterEqual(tip, formations.HEAD * r.size.head - 1e-3)
        return pieces

    def test_named_stalactites_hang_over_water(self):
        for shape in ({}, {"rock": "basalt"}):
            for seed in range(12):
                with self.subTest(shape=shape, seed=seed):
                    r = self.lake(seed, **shape)
                    self.assertGreaterEqual(len(self.over_water(place([r]), r)), 2)
                    for words in ("", "Grey columns rise from the water to the ceiling.", "A single stalagmite stands here."):
                        bare = self.lake(seed, words=words, **shape)
                        self.assertEqual(self.over_water(place([bare]), bare), [])
        for terrain, shape in (("UNDERWATER", {}), ("WATER", {"owner": "rough"}), ("WATER", {"wear": "collapsed", "owner": "rough"})):
            r = self.lake(1, terrain, **shape)
            self.assertEqual(self.over_water(place([r]), r), [])

    def test_a_named_pair_over_water_is_two_alike_side_by_side(self):
        for seed in range(12):
            r = self.lake(seed, words="A pair of large, symmetrical stalactites hang from the ceiling above.", rock="basalt")
            pair = self.over_water(place([r]), r)
            self.assertEqual(len(pair), 2)
            self.assertEqual(*((p["kind"], p["scale"], p["yaw"], p["z"], abs(p["x"])) for p in pair))
            self.assertEqual(pair[0]["x"], -pair[1]["x"])

    def test_nothing_hangs_over_water_under_a_low_roof(self):
        r = self.lake(1)
        p = place([r])
        with mock.patch.object(formations.mesh, "roof_field", lambda f, X, Y, F, base, seed: np.full(X.shape, r.floor + 1.0)), \
                mock.patch.object(formations.carved_volume, "around", return_value=None):
            self.assertEqual(formations.plan_room(StoreyField(p, 0), r), [])

    def test_what_hangs_over_water_keeps_off_a_hidden_way(self):
        for seed in range(6):
            r, other = self.lake(seed), room(99, 11, 10)
            p = place([r, other])
            p.secrets = [(r.id, (1, 0), "east", other.id)]
            self.over_water(p, r)

    def test_nothing_hangs_where_a_bridge_opens_the_roof_over_water(self):
        kinds = {k.name: k for k in formations.KINDS}
        reach = max(k.radius for k in formations.KINDS if k.place == "ceiling")
        under, elsewhere = 0, 0
        for seed in range(12):
            r = self.lake(seed)
            deck = room(99, 10, 10, owner="built", bridge=True)
            deck.storey, deck.width = r.storey + 1, 0.3
            self.assertTrue(R.deck_over_water(deck, r))
            x0, y0, x1, y1 = R.overlap(deck, r)
            for bridged in (False, True):
                for one in self.over_water(place([r, deck] if bridged else [r]), r):
                    x, y = r.centre[0] + one["x"], r.centre[1] - one["z"]
                    within = x0 - reach <= x <= x1 + reach and y0 - reach <= y <= y1 + reach
                    self.assertIn(one["kind"], kinds)
                    if bridged:
                        self.assertFalse(within, one)
                        elsewhere += 1
                    else:
                        under += within
        self.assertGreater(under, 0, "the lake would hang some there")
        self.assertGreater(elsewhere, 0)

    def test_a_dry_rooms_growth_takes_nothing_from_the_water_rule(self):
        words = "A pair of large stalactites hang over a stalagmite."
        named = R.growth_of_text(words)
        plain = room(1, 10, 10, named_growth=named)
        paired = room(1, 10, 10, named_growth=named, paired=R.pair_of_text(words))
        deck = room(99, 10, 10, owner="built", bridge=True)
        deck.storey = 1
        for rooms in ([], [deck]):
            got = formations.plan_room(StoreyField(place([plain, *rooms]), 0), plain)
            self.assertGreater(len(got), 2)
            self.assertEqual(formations.plan_room(StoreyField(place([paired, *rooms]), 0), paired), got)

    def test_formations_leave_the_walked_part_free_and_end_above_a_head(self):
        p = place([room(1, 10, 10)])
        f = StoreyField(p, 0)
        r = p.rooms["1"]
        got = formations.plan_room(f, r)
        self.assertEqual(got, formations.plan_room(f, r))
        kinds = {k.name: k for k in formations.KINDS + [formations.STONE]}
        cx, cy = r.centre
        for one in got:
            k = kinds[one["kind"]]
            x, y = cx + one["x"], cy - one["z"]
            self.assertGreater(-float(f(np.array([x]), np.array([y]))[0]), 0.0)
            if k.place != "ceiling":
                self.assertGreaterEqual(np.hypot(x - cx, y - cy), STAND + k.radius * one["scale"] - 1e-6)

    def test_a_hidden_way_is_rock_until_its_patch_is_shown(self):
        p = place([room(1, 10, 10), room(2, 11, 10)])
        p.secrets = [("1", (1, 0), "east", "2"), ("2", (-1, 0), "west", "1")]
        f = StoreyField(p, 0)
        x, y = 10.5 * R.CELL, 10.0 * R.CELL
        self.assertGreater(float(f(np.array([x]), np.array([y]))[0]), 0.0)
        got = dict((k, row) for k, row, _ in secrets.patches(p, 0))
        self.assertEqual(set(got), {"1:east", "2:west"})
        self.assertEqual(got["1:east"]["back"], "west")
        box, far = secrets.bounds(p.rooms["1"], (1, 0), 0.0)
        opened = StoreyField(p, 0, cut=([("1", (1, 0), "2")], box, far))
        self.assertLess(float(opened(np.array([x - 0.5]), np.array([y]))[0]), 0.0)

    def test_a_hidden_ways_patch_meets_the_rock_round_it(self):
        # FIX.655 (the vine veil at 110035): the patch was baked from a field of its own, worked out from the rooms near it, so its walls
        # stood off the tiles' round its cut (seams the void showed through) and its cap ran flat at full height to its far end, past where
        # the tiles' rock rolls down (saw-toothed flaps, a gap onto the ground outside). The patch is the tiles' field with the way cut: its
        # walls meet theirs, and at its far end its rock stands no higher than theirs. Any finish, anywhere, a way out or into a shell room.
        from bake.cave_shell import step
        from bake.tools import cave_shell_census as C
        for owner in ("natural", "rough", "finished"):
            for x, y in ((10, 10), (23, 7), (41, 30)):
                for other in ("9", "4"):
                    rooms = [room(1, x, y, owner=owner), room(2, x, y + 1, owner=owner), room(3, x - 1, y, owner=owner), room(5, x + 1, y, owner=owner)]
                    if other == "4":
                        rooms.append(room(4, x, y - 1, owner=owner))
                    p = place(rooms, [("1", "2"), ("1", "3"), ("1", "5")])
                    p.secrets = [("1", R.STEP["south"], "south", other)]
                    if other == "4":
                        p.secrets.append(("4", R.STEP["north"], "north", "1"))
                    built = step.built_parts(StoreyField(p, 0), p, 0)
                    tiles = C.from_parts(built)
                    patches = []
                    for key, row, raw in secrets.patches(p, 0):
                        got = {b: (v, np.asarray(t, np.int64).reshape(-1, 3)) for b, (v, _n, t, _s) in packing.unpack_tile(raw).items()}
                        patches.append((key, tuple(row["rect"]), got))
                    where = "%s at %s, the way to %s" % (owner, (x, y), other)
                    rest = C.keep(tiles, C.in_rects([rect for _, rect, _ in patches]))
                    for i, (key, rect, patch) in enumerate(patches):
                        round_it = dict(rest)
                        for j, (_, _, them) in enumerate(patches):
                            for b, (v, t) in them.items():
                                if j != i:
                                    ov, ot = round_it.get(b, (np.zeros((0, 3)), np.zeros((0, 3), np.int64)))
                                    round_it[b] = (np.vstack([ov, v]), np.vstack([ot, t + len(ov)]))
                        self.assertEqual(C.seam_gaps(rect, patch, round_it), [], "%s: %s's walls stand off the rock round it" % (where, key))
                    if other != "9":
                        continue
                    f, box, far, _meets = secrets.field_of(p, "1", R.STEP["south"], other)     # the rock's top: the cap, not the rim of the way's walls
                    v = secrets.crop(mesh.build(f), box, (far,))["cap"][0]
                    end = box[far]
                    mine = v[np.abs(-v[:, 2] - end) < 1.0]
                    w = built["cap"][0]
                    theirs = w[(np.abs(-w[:, 2] - end) < 1.5) & (w[:, 0] > box[0]) & (w[:, 0] < box[2])]
                    self.assertTrue(len(mine) and len(theirs), where)
                    self.assertLessEqual(float(mine[:, 1].max()), float(theirs[:, 1].max()) + 0.3, "%s: the patch's rock stands over the tiles' at its end" % where)

    def test_the_rocks_top_rolls_down_to_its_foot_at_its_edge(self):
        # FIX.655 (110035, the second round): the cap was kept cell by cell, so its outer edge stepped in saw-teeth a unit high against the
        # void, and the walls and their rim stood at full height wherever the rock's top had rolled down (by a way out, at a hidden way's far
        # end), flying over it as flaps. The top is one surface: the census sees no step in it (bake/tools/cave_shell_census.py rim_step), on the
        # tiles nor on a hidden way's patch laid in as the game lays it, whatever the finish, a way out or a hidden way out.
        from bake.cave_shell import step
        from bake.tools import cave_shell_census as C
        for owner in ("natural", "rough", "finished"):
            for x, y in ((10, 10), (23, 7)):
                rooms = [room(1, x, y, owner=owner), room(2, x, y + 1, owner=owner), room(3, x - 1, y, owner=owner)]
                p = place(rooms, [("1", "2"), ("1", "3")])
                p.stubs.append(("3", R.STEP["west"], "open", "99"))
                p.secrets = [("1", R.STEP["south"], "south", "9")]
                f = StoreyField(p, 0)
                tiles = C.from_parts(step.built_parts(f, p, 0) if owner == "natural" else mesh.build(f))
                patches = []
                for key, row, raw in secrets.patches(p, 0):
                    got = {b: (v, np.asarray(t, np.int64).reshape(-1, 3)) for b, (v, _n, t, _s) in packing.unpack_tile(raw).items()}
                    patches.append((key, tuple(row["rect"]), got))
                cuts = [rect for _, rect, _ in patches]
                game = C.clip_out(tiles, cuts)
                for _, _, patch in patches:
                    for b, (v, t) in patch.items():
                        ov, ot = game.get(b, (np.zeros((0, 3)), np.zeros((0, 3), np.int64)))
                        game[b] = (np.vstack([ov, v]), np.vstack([ot, t + len(ov)]))
                C._boxes.clear()
                steps = C.rim_steps(p, 0, game, cuts)
                if owner == "natural":          # its carved top is broken rock: an edge may stand a ledge high
                    steps = [row for row in steps if row[3] > C.STEP_DROP + 1.0]
                self.assertEqual(steps[:3], [], "%s at %s: the rock's top ends in a step (x, z, height, over what lies past)" % (owner, (x, y)))

    def test_nothing_grows_in_a_hidden_way(self):
        p = place([room(1, 10, 10), room(2, 11, 10)])
        p.secrets = [("1", (1, 0), "east", "2")]
        f = StoreyField(p, 0)
        r = p.rooms["1"]
        cx, cy = r.centre
        kinds = {k.name: k for k in formations.KINDS + [formations.STONE]}
        for one in formations.plan_room(f, r):
            if kinds[one["kind"]].place != "ceiling":
                x, y = cx + one["x"], cy - one["z"]
                self.assertFalse(x > cx and abs(y - cy) < 1.0 + kinds[one["kind"]].radius * one["scale"] - 1e-6, one)

    def test_a_dug_room_grows_nothing(self):
        p = place([room(1, 10, 10)])
        p.rooms["1"].owner = "rough"
        self.assertEqual(formations.plan_room(StoreyField(p, 0), p.rooms["1"]), [])

    def test_rooms_that_touch_have_a_side_for_a_rock_door(self):
        a, b, far = room(1, 10, 10), room(2, 11, 10), room(3, 14, 10)
        self.assertTrue(R.shared_side(a, b))
        self.assertFalse(R.shared_side(a, far))

    def test_people_stand_on_the_hollow_not_in_the_rock(self):
        f = StoreyField(place([room(1, 10, 10)]), 0)
        rows = zones.rows_of(f)
        rec = play_zones.record(rows["1"]["scale"], rows["1"]["zone"], rows["1"]["stand"], "cave")
        self.assertEqual(play_zones.fault(rec), "")
        (cx, cy) = f.place.rooms["1"].centre
        x, z = rec["stand"]
        self.assertLess(float(f(np.array(cx + x), np.array(cy - z))), -zones.CLEAR + 1e-6)
        mask = rows["1"]["zone"]["mask"]["rows"]
        self.assertLess(sum(r.count("1") for r in mask), 16 * 16)      # the rock round the hollow is not floor

    def test_orcs_in_a_peoples_halls_keep_the_halls(self):
        def room(k, west, kit, owner):
            return R.Room(k, k, "TUNNEL", west, 0, 1, 1, 0, 0.0, kit, owner, False, "rect")
        hall = {"1": room("1", 0, "dwarven", "built"), "2": room("2", 1, "orcish", "rough"), "3": room("3", 2, "dwarven", "built")}
        R.hold_with_the_hall(hall, {"2"})
        self.assertEqual(hall["2"].owner, "built")       # Moria's Dingy Passage between dwarven rooms: no lone patch of rock
        lair = {"1": room("1", 0, "", "natural"), "2": room("2", 1, "orcish", "rough"), "3": room("3", 2, "dwarven", "built")}
        R.hold_with_the_hall(lair, {"2"})
        self.assertEqual(lair["2"].owner, "rough")        # an orc cave joined to natural caves stays rock

    def test_the_shell_closes_a_fall_rooms_side_toward_the_rock_it_draws(self):
        from bake.tools import cave_shell_census as C
        cave = room(1, 10, 10, owner="natural")
        fall = R.Room("2", "Shaft", "INDOORS", 9.5, 10.5, 1.0, 1.0, 0, 0.0, "", "built", False, fall=True)
        rows = {k: [r.west, r.south, 1.0, 1.0, 0, 0.0, 1.0, "----", "underground", r.terrain, "", ""] for k, r in (("1", cave), ("2", fall))}
        rooms = {"1": cave, "2": fall}
        got = R.closing_sides(rooms, rows, [])
        self.assertEqual([(k, side) for k, side, _s, _d in got], [("2", "south")])
        p = place([cave, fall])
        p.closings = got
        view = C.from_parts(mesh.build(StoreyField(p, 0)))
        (cx, cy) = fall.centre
        for along in (-4.0, 0.0, 4.0):
            for eye in (0.6, 1.6, 2.6):
                self.assertTrue(C.sight((cx + along, eye, -cy), (cx + along, eye, -(cy - 14.0)), view, C.SEEN), "%.1f, %.1f up" % (along, eye))

    def test_the_shell_closes_behind_a_ruined_kit_and_nowhere_else(self):
        # Block B2 rule 2 (MAPEDIT.1264, 118914 Low Roofed Tunnel): behind a ruined kit's gaps the shell's rock faces the built room, so no sight
        # line out of the room looks into the void; a whole kit, a side with a way or a built room across gets no face.
        from bake.tools import cave_shell_census as C
        for owner in ("natural", "rough"):
            for x, y in ((10, 10), (23, 7)):
                cave = room(1, x, y, owner=owner)
                ruin = R.Room("2", "Tunnel", "TUNNEL", x + 0.5, y - 0.5, 1.0, 1.0, 0, 0.0, "dwarven_ruined", "built", False)
                rows = {k: [r.west, r.south, 1.0, 1.0, 0, 0.0, 1.0, "kkkk", "underground", r.terrain, "", ""] for k, r in (("1", cave), ("2", ruin))}
                rooms = {"1": cave, "2": ruin}
                got = R.closing_sides(rooms, rows, [])
                self.assertIn("west", {side for k, side, _s, _d in got if k == "2"})
                way = [{"a": "2", "dir_a": "west", "b": "1", "dir_b": "east", "kind": "opening", "exit_a": True}]
                self.assertNotIn("west", {side for _k, side, _s, _d in R.closing_sides(rooms, rows, way)})
                whole = R.Room("2", "Hall", "TUNNEL", x + 0.5, y - 0.5, 1.0, 1.0, 0, 0.0, "dwarven", "built", False)
                self.assertEqual(R.closing_sides({"1": cave, "2": whole}, rows, []), [])
                p = place([cave, ruin])
                p.closings = got
                view = C.from_parts(mesh.build(StoreyField(p, 0)))
                (cx, cy) = ruin.centre
                for along in (-4.0, 0.0, 4.0):
                    for eye in (0.6, 1.6, 2.6):
                        seen = C.sight((cx - 7.0, eye, -(cy + along)), (cx - 14.0, eye, -(cy + along)), view, C.SEEN)
                        self.assertTrue(seen, "%s at %s: the void shows through the ruin's west gaps at %.1f, %.1f up" % (owner, (x, y), along, eye))

    def test_a_door_takes_the_leaf_of_its_own_face(self):
        edge = {"a": "1", "b": "2", "door": {"leaf": "plank"}}
        table = {"doors": {"2:north": {"leaf": "kit"}}}
        self.assertIn(R.side_leaf(table, edge, "2", "north"), R.ROCK_DOORS)
        self.assertNotIn(R.side_leaf(table, edge, "1", "south"), R.ROCK_DOORS)

    def test_hand_ceiling_wins_and_an_unseen_reading_counts(self):
        a, b = room(1, 10, 10), room(2, 12, 10)
        p = R.Place("test", {"1": a, "2": b})
        names = {"1": {"server": "5"}, "2": {"server": "6"}}
        space.fill(p, names, {"ceiling": {"1": 9.0}}, {"mume:5": {"ceiling_unseen": True}, "mume:6": {"ceiling_unseen": True}}, {})
        self.assertEqual((a.ceiling, a.unseen), (9.0, False))
        self.assertTrue(b.unseen)

    def test_trail_beside_a_void_stays_open_the_whole_side(self):
        a = room(1, 10, 10, owner="finished", chamber=False)
        b = room(2, 11, 10, owner="finished", chamber=False)
        v = R.Room("3", "Falling", "INDOORS", 9.5, 8.5, 2.0, 1.0, 0, 0.0, "", "built", False)
        p = place([a, b], [("1", "2")])
        p.rooms[v.id] = v
        p.voids = [v]
        p.stubs.append(("2", R.STEP["south"], "open", "3"))
        f = StoreyField(p, 0)
        xs = np.linspace(a.centre[0] - 2.0, b.centre[0] + 2.0, 41)
        ys = np.linspace(v.centre[1] + v.half[1], a.centre[1], 17)
        X, Y = np.meshgrid(xs, ys)
        self.assertLess(float(f(X, Y).max()), 0.0)
        north_y = np.full_like(xs, a.centre[1] + a.half[1] - 1.0)
        self.assertGreater(float(f(xs, north_y).min()), 0.0)
        parts = mesh.open_voids(mesh.build(f), f)
        self.assertEqual([len(edges) for edges in mesh.loose_edges(f, parts)], [0, 0])
        rows = zones.rows_of(f)
        for k in ("1", "2"):
            sx, sz = rows[k]["stand"]
            self.assertLess(abs(sx), 6.0)
            self.assertLess(abs(sz), 6.0)

    def test_adjacent_voids_leave_no_rock_curtain_between_them(self):
        trail = room(1, 9, 10, owner="finished", chamber=False)
        v1 = R.Room("2", "Falling", "INDOORS", 9.5, 9.5, 1.0, 1.0, 0, 0.0, "", "built", False)
        v2 = R.Room("3", "Falling", "INDOORS", 9.5, 10.5, 1.0, 1.0, 0, 0.0, "", "built", False)
        p = place([trail])
        p.rooms[v1.id] = v1
        p.rooms[v2.id] = v2
        p.voids = [v1, v2]
        f = StoreyField(p, 0)
        seam_y = v1.centre[1] + v1.half[1]
        xs = np.linspace(v1.centre[0] - v1.half[0] + 1.0, v1.centre[0] + v1.half[0] - 1.0, 15)
        self.assertLess(float(f(xs, np.full_like(xs, seam_y)).max()), 0.0)
        parts = mesh.open_voids(mesh.build(f), f)
        for name in ("floor", "ceiling"):
            if name in parts and len(parts[name][2]):
                mid = parts[name][0][parts[name][2]].mean(axis=1)
                px, py = mid[:, 0], -mid[:, 2]
                on_seam = (px > v1.centre[0] - v1.half[0] + 0.1) & (px < v1.centre[0] + v1.half[0] - 0.1) & (np.abs(py - seam_y) < 1e-4)
                self.assertFalse(on_seam.any())

    def test_unrelated_void_above_does_not_open_a_lower_room(self):
        low = R.Room("1", "Underwater", "UNDERWATER", 9.5, 9.5, 1.0, 1.0, -2, 0.0, "", "natural", False)
        high_void = R.Room("2", "Cliff", "INDOORS", 9.5, 10.5, 1.0, 1.0, 0, 0.0, "", "built", False)
        p = place([low])
        p.rooms[high_void.id] = high_void
        p.voids = [high_void]
        f = StoreyField(p, -2)
        self.assertGreater(float(f(np.array(low.centre[0]), np.array(low.centre[1] + low.half[1] - 1.0))), 0.0)
        p.stubs.append(("1", R.STEP["north"], "open", "2"))
        f_stub = StoreyField(p, -2)
        self.assertLess(float(f_stub(np.array(low.centre[0]), np.array(low.centre[1] + low.half[1] - 1.0))), 0.0)

    def test_parallel_ledges_at_different_rows_still_merge(self):
        a1 = room(1, 10, 10, owner="finished", chamber=False)
        a2 = room(2, 11, 10, owner="finished", chamber=False)
        v1 = R.Room("3", "Falling", "INDOORS", 9.5, 8.5, 2.0, 1.0, 0, 0.0, "", "built", False)
        b1 = room(4, 10, 13, owner="finished", chamber=False)
        b2 = room(5, 11, 13, owner="finished", chamber=False)
        v2 = R.Room("6", "Falling", "INDOORS", 9.5, 11.5, 2.0, 1.0, 0, 0.0, "", "built", False)
        p = place([a1, a2, b1, b2], [("1", "2"), ("4", "5")])
        p.rooms[v1.id] = v1
        p.rooms[v2.id] = v2
        p.voids = [v1, v2]
        f = StoreyField(p, 0)
        self.assertEqual(len(f.void_ledges), 2)
        for r1, r2, v in ((a1, a2, v1), (b1, b2, v2)):
            mid_x = (r1.centre[0] + r2.centre[0]) * 0.5
            ys = np.linspace(v.centre[1] + v.half[1], r1.centre[1], 9)
            self.assertLess(float(f(np.full_like(ys, mid_x), ys).max()), 0.0)

    def test_side_clear_measures_a_framed_way_outs_neck_in_every_direction(self):
        for side, step in R.STEP.items():
            r = room(1, 313, 78, owner="natural", chamber=True)
            p = place([r])
            p.stubs = [("1", step, "portal", "2")]
            p.windows = [("1", side, {"at": [step[0] * 8.0, step[1] * 8.0], "width": 2.0, "height": 3.65, "depth": 0.0}, "2")]
            f = StoreyField(p, 0)
            clear = mesh.side_clear(f, r, step)
            self.assertAlmostEqual(clear[0], 1.0, places=1, msg=side)
            self.assertAlmostEqual(clear[1], 3.65, places=1, msg=side)


class OpenAtTheTop(unittest.TestCase):
    PASSAGE = ("1", "9", (16.0, 16.0, 0.0), (24.0, 16.0, 0.0))

    def built(self, lips=(), hidden=False, storey=0):
        rooms = [room(k, 1, 1) for k in (1, 2)]
        rooms[1].storey = 1
        p = place(rooms[:1])
        p.rooms["2"] = rooms[1]
        if hidden:
            p.hidden_landings.append(self.PASSAGE)
        else:
            p.passages.append(self.PASSAGE)
        p.lips = list(lips)
        f = StoreyField(p, storey)
        return f, mesh.build(f)

    def furthest(self, parts):
        return max(float(v[tri][:, :, 0].max()) for name, (v, _n, tri) in parts.items() if name in mesh.HOLLOW and len(tri))

    def test_a_passage_to_the_top_of_a_face_ends_open_there(self):
        _f, closed = self.built()
        f, parts = self.built([self.PASSAGE])
        self.assertGreater(self.furthest(closed), 24.5)
        self.assertLessEqual(self.furthest(parts), 24.001)
        v, _n, tri = parts["floor"]
        self.assertGreater(float(v[tri][:, :, 0].max()), 23.999)
        self.assertEqual([len(edges) for edges in mesh.loose_edges(f, parts)], [0, 0])
        for h in (0.2, 1.5):
            self.assertIsNone(first_hit(parts, (20.0, h, -16.0), (40.0, h, -16.0)))

    def test_the_cut_rim_meets_the_cut_wall(self):
        f, parts = self.built([self.PASSAGE])

        def on_the_lip(name):
            v, _n, tri = parts[name]
            points = v[np.unique(tri)]
            return points[np.abs(points[:, 0] - 24.0) < 1e-6]

        f.lips = []
        holes, folds = mesh.loose_edges(f, parts)
        self.assertEqual(len(folds), 0)
        np.testing.assert_allclose(holes[:, 0], 24.0)
        walls, rim, high = (on_the_lip(name) for name in ("walls", "rim", "walls_high"))
        for side in (walls[-walls[:, 2] < 16.0], walls[-walls[:, 2] > 16.0]):
            head = side[np.argmax(side[:, 1])]
            for other in (rim, high):
                self.assertLess(float(np.linalg.norm(other - head, axis=1).min()), 1.0 / pack.QUANTUM)

    def test_only_a_hidden_way_ends_open(self):
        from bake.ways import way_records as records
        doc = {"ends": {"1": {"down": {"branch": "ground", "far": "9"}}}}
        way = {"face": [0], "profile": [(8.0, 0.0, -0.0)]}
        for hidden, lips in ((set(), 0), ({("1", "down")}, 1)):
            p = place([room(1, 1, 1)])
            p.open_land = frozenset({"9"})
            with mock.patch.multiple(records, shell_spots=mock.DEFAULT, framed_windows=mock.DEFAULT, framed_faces=mock.DEFAULT,
                                     plain_windows=mock.DEFAULT, shell_passages=mock.DEFAULT, ground_way=mock.DEFAULT) as read:
                for name in read:
                    read[name].return_value = []
                read["ground_way"].return_value = way
                R.spot_ways(p, doc, hidden)
            self.assertEqual(len(p.lips), lips)

    def test_rock_that_holds_no_hollow_there_is_the_same(self):
        for case in ({"hidden": True}, {"storey": 1}):
            _f, before = self.built(**case)
            _f, after = self.built([self.PASSAGE], **case)
            self.assertEqual(set(before), set(after))
            for name in before:
                for a, b in zip(before[name], after[name], strict=True):
                    np.testing.assert_array_equal(a, b)


class ShellFile(unittest.TestCase):
    """FIX.657: the shell file reads whole as the game reads it."""

    @staticmethod
    def shell_file(path, tile, fields):
        import json
        import struct
        from compression import zstd
        a, b = zstd.compress(tile), zstd.compress(fields)
        header = {"tile": 128.0, "overlays": list(tone.OVERLAYS), "layer_bytes": packing.LAYER_BYTES, "formations": [],
                  "frames": {"space:t": {"rock": "6a6058", "rooms": ["1"], "storeys": {"0": {"0,0": [0, len(a), len(tile)]}},
                                         "formations": {}, "secrets": {}, "fields": [len(a), len(b), len(fields)]}}}
        text = json.dumps(header).encode()
        with open(path, "wb") as handle:
            handle.write(pack.MAGIC + struct.pack("<I", len(text)) + text + a + b)

    def test_a_sound_file_reads_whole_and_a_broken_one_says_why(self):
        import tempfile
        p = place([room(1, 10, 10)])
        f = StoreyField(p, 0)
        batches = next(iter(packing.tiles_of(mesh.build(f)).values()))
        tile = packing.pack_tile(batches)
        fields = packing.pack_fields([("1", *mesh.room_field(f, p.rooms["1"]))])
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "shell.bin")
            self.shell_file(path, tile, fields)
            self.assertEqual(checks.file_faults(path), [])
            for cut_tile, cut_fields, why in ((tile[:40], fields, "past its tile's end"), (tile, fields[:30], "past its block's end"),
                                              (tile, fields + b"x", "bytes past its last room")):
                self.shell_file(path, cut_tile, cut_fields)
                faults = checks.file_faults(path)
                self.assertTrue(faults and why in faults[0], (why, faults))
            with open(path, "r+b") as handle:
                handle.truncate(os.path.getsize(path) - 5)
            self.assertTrue(any("past the file's end" in line for line in checks.file_faults(path)))
        import struct
        wild = pack.pack_tile({pack.GEOMETRY: struct.pack("<I", 0) + pack.BATCH_HEAD.pack(pack.NO_ROOM, 1, 0, 0, 3, 3, 0, 0, 0) + bytes(33)
                               + bytes([0, 1, 4]) + bytes(3)})
        self.assertIn("name points it does not have", pack.tile_fault(wild))
        self.assertIn("smaller than 2 by 2", checks.fields_fault(packing.pack_fields([("9", 0.0, 0.0, np.zeros((3, 1)), np.zeros((3, 1)))])))

    def test_a_tile_with_another_layer_count_than_the_header_says_is_a_fault(self):
        import tempfile
        p = place([room(1, 10, 10)])
        f = StoreyField(p, 0)
        fields = packing.pack_fields([("1", *mesh.room_field(f, p.rooms["1"]))])
        tile = pack.pack_tile({pack.GEOMETRY: pack.pack_geometry([
            {"material": 1, "points": np.array([[0.0, 0.0, 0.0], [1.0, 0.0, 0.0], [0.0, 1.0, 0.0]]),
             "normals": np.array([[0.0, 0.0, 1.0]] * 3), "triangles": np.array([[0, 1, 2]]), "layers": np.zeros((3, 9), np.int64)}])})
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "shell.bin")
            self.shell_file(path, tile, fields)
            self.assertEqual(checks.file_faults(path), ["space:t tile 0 0,0: a batch with 9 layer bytes, the header says 10"])


if __name__ == "__main__":
    unittest.main()
