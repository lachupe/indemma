"""The sides of local frames (bake/side_pieces/side_frames.py, FEAT.67 P2.2 S3.4 B and C1; plan §7) over synthetic frames: rules any correct map satisfies.

    python3 -m unittest tests.test_side_frames
"""
import itertools
import copy
import json
import math
import struct
import unittest
import unittest.mock
import zlib

import numpy as np

from bake.room_rules import wall_kits  # noqa: E402
from bake.side_pieces import side_census as census
from bake.coarse_plan import plan_world as pw
from bake.shared import relief_height, side_key
from bake.shared.grid import CELL_UNITS as CELL
from bake.side_pieces import side_compose as sc
from bake.side_pieces import frame_land, side_frames as sf, side_open
from bake.side_pieces import side_city
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp, walk_line
from bake.inputs import gate_assembly, hillside_spec, spaces
from bake.side_pieces import support
from bake.side_pieces.support import SLACK
from bake.side_pieces import way_clear
from tests import way_windows  # noqa: E402,F401  (FIX.793 S3: the fixtures state their windows)
from tests import test_side_kits as tk

FRAME = "space:test-wood"


def fact(terrain="FOREST", text=""):
    return {"x": 0, "y": 0, "z": 0, "terrain": terrain, "region": "r", "name": "A Wood", "text": text}


def closed(a, side, b="", dir_b=""):
    return {"a": a, "b": b, "dir_a": side, "dir_b": dir_b, "kind": "closed", "key": "%s:%s|%s" % (a, side, ("%s:%s" % (b, dir_b)) if b else ""),
            "closure_a": {"kind": "none"}}


def frame_table(n=6, storeys=(0, 1), floors=None, walls=None, scale=None):
    """A frame of `n` rooms in a row per storey (ids s<storey>r<i>), each closed north and south onto nothing; on the world's land, one room."""
    rooms, edges, facts = {}, [], {}
    for s in storeys:
        for i in range(n):
            rid = "s%dr%d" % (s, i)
            floor = (floors or {}).get(rid, 0.0)
            size = (scale or {}).get(rid, 1.0)
            rooms[rid] = [100 + i - 0.5, 50 - 0.5, size, size, s, floor, size, (walls or {}).get(rid, "----")]
            facts[rid] = fact()
            edges += [closed(rid, "north"), closed(rid, "south")]
    return {"frames": {FRAME: {"kind": "portal", "rooms": rooms}}, "edges": edges}, facts


def laid(table, facts):
    return sf.lay_frames(pw.make_world(facts), table)


def decoded(data):
    raw = __import__("compression.zstd").zstd.decompress(data[1:]) if data[:1] == b"Z" else zlib.decompress(data[1:])
    n = struct.unpack("<I", raw[4:8])[0]
    head = json.loads(raw[8:8 + n])
    return head, np.frombuffer(raw, sp.RECORD, head["count"], 8 + n)


def land_result():
    """The land's own pass over one world room (a frame-free result to encode the frames beside)."""
    world = pw.make_world({"land": dict(fact("FIELD"), x=0, y=0, floor=10.0)})
    world["plates"] = {}
    edges = [closed("land", "north")]
    composed = sc.compose(world, edges)
    doc = {"sides": composed["sides"], "runs": composed["runs"]}
    ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
    return sp.verify(sp.run(world, edges, doc, ground), world, edges, doc, ground)


class ExitsStayOpen(unittest.TestCase):
    """Rule: no closed side's piece stands on an exit side of a land frame (an open way between two of its rooms): the side's pieces are laid on
    closed sides and on ways through a wall, never on an open exit, with the frame's land under them or without."""

    def test_no_piece_on_an_open_exit_in_a_land_frame(self):
        from bake.side_pieces import frame_land as fl
        table, facts = frame_table(n=4)
        opened = []
        for s in (0, 1):
            for i in range(3):
                a, b = "s%dr%d" % (s, i), "s%dr%d" % (s, i + 1)
                key = "%s:east|%s:west" % (a, b)
                opened.append(key)
                table["edges"].append({"a": a, "b": b, "dir_a": "east", "dir_b": "west", "kind": "open", "key": key, "closure_a": {"kind": "none"},
                                       "closure_b": {"kind": "none"}, "passage": "level", "way_kind": "open"})
        rooms = {rid: list(r) + ["open", "FOREST", "", ""] for rid, r in table["frames"][FRAME]["rooms"].items()}
        for r in rooms.values():
            r[4] = int(r[4])
        lands = {FRAME: fl.make(rooms)}
        self.assertIsNotNone(lands[FRAME])
        framed = sf.lay_frames(pw.make_world(facts), table, lands=lands)
        drawn = {k for f in framed for k, ps in f["result"]["pieces"].items() if ps}
        self.assertEqual(sorted(drawn & set(opened)), [])


class Frames(unittest.TestCase):
    def test_a_hand_line_decides_a_frames_side_as_the_lands(self):
        table, facts = frame_table(n=3, storeys=(0,))
        base = pw.make_world(facts)
        base["hand_sides"] = {("s0r1", "north"): ("ruined_wall", "test-line")}
        composed = {k: rec for r in sf.lay_frames(base, table) for k, rec in r["result"]["composed"].items()}
        self.assertEqual(composed["s0r1:north|"].get("blocker"), "ruined_wall")       # MAPEDIT.750, 914: the frames read no hand line before
        self.assertNotEqual(composed["s0r0:north|"].get("blocker"), "ruined_wall")

    def test_a_side_a_house_fills_and_a_hands_model_count_in_a_frame(self):
        table, facts = frame_table(n=3, storeys=(0,))
        base = pw.make_world(facts)
        base["hand_sides"] = {(r, "north"): ("drystone_wall", "line") for r in facts}
        held, handed = ("s0r0", "north"), ("s0r2", "north")
        seen = []
        real = sp.lay_stone_wall

        def spied(*args, **more):
            seen.append(sp.PLACES)
            return real(*args, **more)

        for housed in (True, False):
            base["places"] = {"desolation": {}, "people": {}, "hand": {handed: "tharbad_low_wall"}, "housed": {held: "line"} if housed else {}}
            with unittest.mock.patch.object(sp, "lay_stone_wall", spied):
                result, = [f["result"] for f in sf.lay_frames(base, table)]
            self.assertEqual(result["failures"]["T0"], [])
            self.assertEqual(result["held"].get("s0r0:north|") == sp.HOUSE_HELD, housed)
            self.assertEqual(bool(result["pieces"].get("s0r0:north|")), not housed)
            self.assertTrue(result["pieces"]["s0r1:north|"])
            self.assertTrue(result["pieces"]["s0r2:north|"])
        self.assertTrue(seen)
        self.assertTrue(all(p["hand"] == {handed: "tharbad_low_wall"} for p in seen))

    def test_a_frame_of_an_elven_town_with_a_low_edge_stands_its_own_low_wall(self):
        table, facts = frame_table(n=4, storeys=(0,))
        for r in facts.values():
            r["terrain"] = "CITY"
        for e in table["edges"]:
            e.update(closure_a={"kind": "stone"}, kit_a={"roofed": False, "cause": "stone", "kit": "elven", "family": "worked", "built": True, "culture": "elven"})
        base = pw.make_world(facts)
        base["town_edge"] = ({r: "Town" for r in facts}, {"Town": "low_wall"})
        wall = "kit:" + sk.wall_kits.kit_file(sk.CRESTS[sk.ELVEN_LOW][0])
        framed = sf.lay_frames(base, table)
        self.assertEqual(sf.failures(framed), [])
        for key in (e["key"] for e in table["edges"]):
            self.assertEqual({p.mesh for f in framed for p in f["result"]["pieces"].get(key, ())}, {wall}, key)

    def test_a_walked_roof_has_no_wall_and_its_neighbour_keeps_its_own(self):
        table, facts = frame_table(n=3, storeys=(0,))
        wall = tk.stone("building", "dwarven_hall")
        for e in table["edges"]:
            e.update(kit_a=wall, side_kit="dwarven_hall", outside_kit="dwarven_hall")
        base = pw.make_world(facts)
        walled = {k for f in sf.lay_frames(dict(base), table) for k, ps in f["result"]["pieces"].items() if ps}
        self.assertEqual(walled, {e["key"] for e in table["edges"]})
        framed = sf.lay_frames(dict(base, roof_walks=["s0r1"]), table)
        self.assertEqual(sf.failures(framed), [])
        self.assertEqual(sf.unproven_holds({}, framed, table["edges"]), {})
        roof = {"s0r1:north|", "s0r1:south|"}
        self.assertEqual({k for f in framed for k, ps in f["result"]["pieces"].items() if ps}, walled - roof)
        self.assertEqual({k: v for f in framed for k, v in f["result"]["held"].items()}, dict.fromkeys(roof, sf.DROP))

    def test_a_side_beside_a_room_of_another_storey_is_laid_as_one_beside_nobody(self):
        """Rivendell's ledge 111189 (12-25): its south side names the river room beside it, which lies a storey higher."""
        key = "s0r0:south|"

        def standing(beside):
            table, facts = frame_table(n=1)
            next(e for e in table["edges"] if e["key"] == key).update({"beside": beside} if beside else {})
            framed = laid(table, facts)
            self.assertEqual(sf.failures(framed), [])
            return [(p.x, p.y) for f in framed for p in f["result"]["pieces"].get(key, ())]
        self.assertTrue(standing(""))
        self.assertEqual(standing("s1r0"), standing(""))

    def test_a_room_a_hair_off_the_line_leaves_the_rests_beside_it(self):
        for gap, rested in ((0.0, True), (0.0002, True), (-0.0002, True), (0.01, False)):
            here = {"a": {"rect": (0, 0, 1, 1), "floor": 0.0}, "b": {"rect": (0.25, -0.5 - gap, 0.75, -gap), "floor": 0.0, "scale": 0.5}}
            edges = [{"key": "a:south|b:north", "a": "a", "dir_a": "south", "b": "b", "dir_b": "north", "kind": "opening", "kit_a": {"kit": "mannish"}}]
            stretch = pw.stretch_of(here, edges[0])
            self.assertEqual([x for x, _ in stretch], [0.25, 0.75], gap)
            rests = {r["key"]: [x for x, _ in r["stretch"]] for r in sf.rests(here, {rid: r["rect"] for rid, r in here.items()}, edges, 0)}
            self.assertEqual(rests, {"rest:south/a#0": [0.0, 0.25], "rest:south/a#1": [0.75, 1.0]} if rested else {}, gap)

    def test_a_rest_against_the_floor_a_tall_stairwell_climbs_to_is_left_to_the_tower(self):
        def left(sky="open", way="opening", storey=1, east=2.0):
            def row(x, y, w, h, up, over):
                return [x - 0.5, y - 0.5, w, h, up, "", "", "", over, "", "", ""]
            rows = {"foot": row(1, 0, 1, 0.5, 0, "roofed"), "head": row(1, 0.5, 1, 0.5, storey, "roofed"), "court": row(1, 1, 1, 1, 0, sky)}
            edges = [{"key": "foot:north|", "a": "foot", "across": "head", "dir_a": "north", "exit_a": way != "closed", "kind": way}]
            return side_open.left_to_tower(rows, [{"key": "rest:south/court#0", "a": "court", "dir_a": "south", "stretch": [[1.0, 1.0], [east, 1.0]], "kind": "closed"}], edges)
        self.assertEqual(left(), [])
        for other in ({"sky": "roofed"}, {"way": "closed"}, {"storey": 0}, {"east": 2.5}):
            self.assertEqual(len(left(**other)), 1, other)

    def test_a_wall_a_hair_off_the_line_is_not_doubled(self):
        for gap, rested in ((0.0, False), (0.0003, False), (0.01, True)):
            here = {rid: {"rect": rect, "floor": 0.0} for rid, rect in (("a", (0, 0, 1, 1)), ("b", (0, -1, 0.5, 0)), ("c", (0.5, -0.5 - gap, 1, -gap)))}
            edges = [{"key": "a:south|b:north", "a": "a", "dir_a": "south", "b": "b", "dir_b": "north", "kind": "opening"},
                     {"key": "c:north|", "a": "c", "dir_a": "north", "kind": "closed"}]
            keys = {r["key"] for r in sf.rests(here, {rid: r["rect"] for rid, r in here.items()}, edges, 0)}
            self.assertEqual("rest:south/a#0" in keys, rested, gap)

    def test_a_side_along_a_lower_rooms_lone_wall_lays_its_own_rest(self):
        """MAPEDIT.985 (Moria 38203): a room's side met by a room squeezed beside it (one edge) and, along the rest, by another room's lone wall 4 units
        lower: that wall tops out under this room's floor, so the side lays its own rest there; at the same floor it would double the wall."""
        rects = {"a": (0.0, 0.0, 1.0, 1.0), "b": (0.0, 1.0, 0.75, 2.0), "c": (0.75, 1.0, 1.25, 2.0)}
        edges = [closed("b", "south"), {"a": "a", "b": "c", "dir_a": "north", "dir_b": "south", "kind": "closed", "key": "a:north|c:south"}]
        for floor_a, rested in ((4.0, True), (0.0, False)):
            here = {"a": {"floor": floor_a, "deck": 0}, "b": {"floor": 0.0, "deck": 0}, "c": {"floor": 0.0, "deck": 0}}
            rests = {r["key"]: r["stretch"] for r in sf.rests(here, rects, edges, 0)}
            self.assertEqual("rest:north/a#0" in rests, rested, floor_a)
            if rested:
                self.assertEqual(rests["rest:north/a#0"], [[0.0, 1.0], [0.75, 1.0]])

    def test_a_frames_pieces_stay_in_its_rect_band(self):
        table, facts = frame_table()
        rooms = table["frames"][FRAME]["rooms"]
        framed = laid(table, facts)
        self.assertGreater(sum(len(ps) for f in framed for ps in f["result"]["pieces"].values()), 100)
        for f in framed:
            for key, ps in f["result"]["pieces"].items():
                rid, side = key.split("|")[0].split(":")
                x0, y0, x1, y1 = (v * 16 - 8 for v in sf.rect_of(rooms[rid])[:4])
                line = y1 if side == "north" else y0
                for p in ps:
                    self.assertLessEqual(abs(p.y - line), sc.DEPTH[1] + p.wr + 0.5, key)
                    self.assertTrue(x0 - p.wr - 1.0 <= p.x <= x1 + p.wr + 1.0, (key, p.x, x0, x1))

    def test_every_closed_course_edge_has_pieces_or_a_listing(self):
        table, facts = frame_table(floors={"s0r2": 1.0, "s0r3": -0.8})
        framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        for f in framed:
            r = f["result"]
            listed = set(r["interface"]) | set(r["held"]) | set(r.get("open_ways") or ())
            for key in r["course"]:
                self.assertTrue(r["pieces"].get(key) or key in listed or (r["composed"].get(key) or {}).get("reason"), key)     # FIX.799 E4: pieces, a hold, or its own reason; never "left to the room"
        self.assertEqual(sum(len(f["result"]["course"]) for f in framed), len(table["edges"]))

    def test_a_twin_in_a_frame_is_held_by_its_twins_pieces(self):
        """S4 B4: two rooms of a frame on one cell line (side_compose's `same_as`) have one course; the twin is listed as its twin's, as on the land."""
        table, facts = frame_table(n=2, storeys=(0,))
        table["frames"][FRAME]["rooms"]["tw"] = list(table["frames"][FRAME]["rooms"]["s0r0"])
        facts["tw"] = fact()
        table["edges"] += [closed("tw", "north"), closed("tw", "south")]
        framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        held = {k: v for f in framed for k, v in f["result"]["held"].items()}
        self.assertEqual(held, {"tw:north|": "twin", "tw:south|": "twin"})
        head, _ = decoded(sp.encode(land_result(), framed))
        self.assertEqual({k: head["held"][k] for k in held}, held)
        listing = sf.listing_of(dict(land_result(), held={}, why={}), framed, table["edges"], {"sides": {}})
        self.assertEqual(listing.get("twin"), 2)
        self.assertFalse(listing.get("unlisted"))

    def test_an_indoors_room_under_the_open_sky_gets_the_course_an_unroofed_unstated_one_is_open(self):
        """S4 B4: a frame's INDOORS room the edge bake says is under the sky (`outdoors_a`: a deathtrap's fall) is no plate: its course is laid.
        Fable E1+E2: a plate room's side no roofed room faces (no `built` kit facts) and nothing states is unstated: held as such, nothing laid,
        no closed side of the listing."""
        table, facts = frame_table(n=2, storeys=(0,))
        facts.update(s0r0=fact("INDOORS"), s0r1=fact("INDOORS"))
        for e in table["edges"]:
            e["outdoors_a"] = e["a"] == "s0r1"
            if e["a"] == "s0r0" and e.get("kind") == "closed":
                e["closure_a"] = dict(e.get("closure_a") or {"kind": "none"}, open_by="bridge")     # FIX.530: held open only where the table says why
        framed = laid(table, facts)
        r = framed[0]["result"]
        self.assertEqual({k for k, v in r["held"].items() if v == sc.UNSTATED}, {"s0r0:north|", "s0r0:south|"})
        self.assertTrue(r["pieces"]["s0r1:north|"] and r["pieces"]["s0r1:south|"])
        listing = sf.listing_of(dict(land_result(), held={}, why={}), framed, table["edges"], {"sides": {}})
        self.assertFalse(listing.get(sc.UNSTATED) or listing.get("unlisted"))

    def test_a_way_to_no_room_and_an_eased_side_are_named(self):
        edges = [dict(closed("x", "north"), kind_by="no destination"), dict(closed("x", "east", "y", "west"), eased=True)]
        listing = sf.listing_of(dict(land_result(), held={}, why={}), [], edges, {"sides": {}})
        self.assertEqual((listing.get("no_destination"), listing.get("eased")), (1, 1))

    def test_a_kit_side_gets_no_course_a_room_smaller_than_its_cell_its_own(self):
        table, facts = frame_table(walls={"s0r1": "-k--"}, scale={"s0r4": 0.5})
        for e in table["edges"]:
            if e["key"] == "s0r1:north|":
                e["kit_a"] = {"cause": "building", "family": "worked", "built": True, "walls": "dungeon", "pack": sk.wall_kits.packs()["worked"]}      # the kit's facts (FIX.793 S2b: a stated dungeon's): a letter k with none is the course (sf.kit_less())
        keys = {k for f in laid(table, facts) for k in f["result"]["course"]}
        self.assertNotIn("s0r1:north|", keys)          # north is the second letter (Grid.SIDES: west, north, east, south)
        self.assertIn("s0r1:south|", keys)
        self.assertTrue({"s0r4:north|", "s0r4:south|"} <= keys)       # FEAT.210 step 2: on its own rectangle, at its scale

    def test_no_piece_of_a_local_room_is_in_the_worlds_frame(self):
        table, facts = frame_table()
        head, rec = decoded(sp.encode(land_result(), laid(table, facts)))
        local = set(table["frames"][FRAME]["rooms"])
        self.assertEqual(head["frames"], ["", FRAME])
        frame_of = np.zeros(len(rec), np.int64)
        for t in head["tiles"]:
            frame_of[t[2]:t[2] + t[3]] = t[4]
        for i, e in enumerate(rec["edge"]):
            rooms = {face.split(":")[0] for face in head["edges"][e].split("|") if face}
            self.assertEqual(frame_of[i] != 0, bool(rooms & local), head["edges"][e])
        self.assertTrue((frame_of == 0).any() and (frame_of == 1).any())

    def test_z_is_off_the_storeys_level(self):
        table, facts = frame_table(storeys=(0, 3), floors={"s3r%d" % i: 1.5 for i in range(6)})
        framed = laid(table, facts)
        self.assertEqual(sorted(f["storey"] for f in framed if any(f["result"]["pieces"].values())), [0, 3])
        for f in framed:
            floor = 1.5 if f["storey"] == 3 else 0.0
            for ps in f["result"]["pieces"].values():
                for p in ps:
                    self.assertLess(abs(p.z - floor), 3.0, (f["storey"], p.z))

    def test_one_run_per_tile_even_when_only_one_coordinate_changes(self):
        rows = np.array([(1, -3, 0, -2), (-2, -3, 0, -2), (1, -3, 0, -2), (1, 0, 0, -2), (1, 0, 0, 1), (1, 0, 1, 1)])
        self.assertEqual(sf.tile_rows([], *rows.T), [])
        self.assertEqual(sf.tile_rows([1, 2, 0, 3, 4, 5], *rows.T),
                         [[-2, -3, 0, 1, 0, -2], [1, -3, 1, 2, 0, -2], [1, 0, 3, 1, 0, -2],
                          [1, 0, 4, 1, 0, 1], [1, 0, 5, 1, 1, 1]])

    def test_tiles_are_sorted_by_frame_storey_and_tile(self):
        table, facts = frame_table(n=12, storeys=(-1, 0, 2))
        head, rec = decoded(sp.encode(land_result(), laid(table, facts)))
        rows = head["tiles"]
        self.assertTrue(all(len(t) == 6 for t in rows))
        self.assertEqual([(t[4], t[5], t[1], t[0]) for t in rows], sorted((t[4], t[5], t[1], t[0]) for t in rows))
        self.assertEqual(len({(t[4], t[5], t[0], t[1]) for t in rows}), len(rows))
        first = 0
        for t in rows:
            self.assertEqual(t[2], first)
            first += t[3]
        self.assertEqual(first, head["count"])
        self.assertEqual(sorted({t[5] for t in rows if t[4] == 1}), [-1, 0, 2])

    def test_a_record_flags_exactly_the_pieces_drawn_at_every_distance(self):
        """FIX.505: the role byte carries CLOSES_BIT for each piece side_census.far() keeps (it closes its side, or its side has no exit), so the
        client never hides it at a distance; the low bits stay the role's index."""
        table, facts = frame_table(n=12)
        land, framed = land_result(), laid(table, facts)
        head, rec = decoded(sp.encode(land, framed))
        every = [p for r in [land] + [f["result"] for f in framed] for ps in r["pieces"].values() for p in ps]
        flagged = int(np.count_nonzero(rec["role"] & sp.CLOSES_BIT))
        self.assertEqual(flagged, sum(sp.closes(p) or p.shut for p in every))
        self.assertGreater(flagged, 0)
        self.assertTrue(all(int(r) & 0x7f < len(head["roles"]) for r in rec["role"]))

    def test_every_piece_of_a_side_with_no_exit_is_kept_far_a_low_one_beside_an_exit_is_not(self):
        """FIX.505 (decided by Fable, 2026-11-14): a closed or void side with no entrance keeps all its pieces at every distance; a side with an
        entrance keeps only what closes."""
        class P:
            def __init__(self, h):
                self.h, self.cap, self.lift, self.role, self.mesh, self.k, self.shut = h, 0.0, 0.0, "core", "stone", 1.0, False
        tall = census.gap_rule.CLOSE_H + 0.2
        pieces = {"a": [P(0.3), P(tall)], "b": [P(0.3), P(tall)], "c": [P(0.3)]}
        by_key = {"a": {"key": "a", "kind": "closed"}, "b": {"key": "b", "kind": "closed"}, "c": {"key": "c", "kind": "opening"}}
        census.mark(sp, {}, by_key, {"b": {"entrance": {}}}, pieces)
        self.assertEqual({k: [census.far(sp, p) for p in ps] for k, ps in pieces.items()}, {"a": [True, True], "b": [False, True], "c": [False]})

    def test_seeded_output_is_stable(self):
        table, facts = frame_table(floors={"s1r2": 0.7})
        a = sp.encode(land_result(), laid(table, facts))
        b = sp.encode(land_result(), laid(table, facts))
        self.assertEqual(a, b)

    def test_a_frames_room_rect_is_its_side(self):
        room = {"x": 3, "y": 4, "rect": (2.75, 3.5, 4.0, 5.25)}
        self.assertEqual(pw.corners_of(room, "north"), ((2.75, 5.25), (4.0, 5.25)))
        self.assertEqual(pw.corners_of(room, "west"), ((2.75, 3.5), (2.75, 5.25)))
        self.assertEqual(pw.corners_of({"x": 3, "y": 4}, "east"), ((4, 4), (4, 5)))


HOUSE = "space:test-house"


class WaterAndDrops(unittest.TestCase):
    """FIX.418: a frame's flat ground knows, from the map's facts, its water rooms (WATER, RAPIDS: the water drawn at the floor) and its undrawn deathtraps
    (a hole), so no piece stands in the water or over the drop, as on the land (T9), and no footing reaches over the drop. An UNDERWATER
    room keeps its bottom (room_floors): its walls stand on it, under the water as the room is (FIX.793 r8b: a sunken wreck's secret door)."""

    def frame(self):
        table, facts = frame_table(n=6, storeys=(0,))        # dry, two deathtraps side by side (the falls' strip), dry, water, dry
        facts.update(s0r1=dict(fact("INDOORS"), undrawn=True), s0r2=dict(fact("INDOORS"), undrawn=True), s0r4=fact("WATER"))
        table["edges"] += [closed("s0r%d" % i, "east", "s0r%d" % (i + 1), "west") for i in range(5)]
        for e in table["edges"]:
            e["outdoors_a"] = e["outdoors_b"] = True          # the deathtrap under the open sky (the edge bake's outdoors(), S4 B4)
        return table, facts

    def test_no_piece_stands_in_a_water_room_or_over_a_deathtraps_hole(self):
        from bake.side_pieces import side_water as sw
        table, facts = self.frame()
        framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        ps = [p for f in framed for k, v in f["result"]["pieces"].items() for p in v]
        self.assertGreater(len(ps), 50)
        x_of = lambda i: (100 + i) * 16.0          # room s0r<i>'s middle: its cell spans 8 units either side
        for p, wet in zip(ps, sw.wets(ps)):
            self.assertFalse(x_of(1) - 8.0 < p.x + p.r and p.x - p.r < x_of(2) + 8.0 and abs(p.y - 50 * 16.0) < 8.0, (p.mesh, p.x, p.y, p.r))
            self.assertFalse(wet and x_of(4) - 8.0 < p.x < x_of(4) + 8.0 and abs(p.y - 50 * 16.0) < 8.0, (p.mesh, p.x, p.y))

    def test_an_underwater_rooms_walls_stand_on_its_bottom(self):
        table, facts = self.frame()
        facts["s0r4"] = fact("UNDERWATER")
        framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        from bake.side_pieces import side_water as sw
        ps = [p for f in framed for v in f["result"]["pieces"].values() for p in v]
        x = (100 + 4) * 16.0
        inside = [p for p, wet in zip(ps, sw.wets(ps)) if wet and x - 8.0 < p.x < x + 8.0 and abs(p.y - 50 * 16.0) < 8.0]
        self.assertTrue(inside, "the underwater room's own walls stand inside its cell")

    def test_a_side_with_no_floor_either_side_is_the_drops_and_the_rim_keeps_its_dry_pieces(self):
        table, facts = self.frame()
        framed = laid(table, facts)
        held = {k: v for f in framed for k, v in f["result"]["held"].items()}
        drops = {"s0r1:east|s0r2:west", "s0r1:north|", "s0r1:south|", "s0r2:north|", "s0r2:south|"}     # deathtrap to deathtrap, or to nobody
        self.assertEqual({k for k, v in held.items() if v == sf.DROP}, drops)
        pieces = {k: v for f in framed for k, v in f["result"]["pieces"].items() if v}
        self.assertTrue(pieces.get("s0r0:east|s0r1:west") and pieces.get("s0r2:east|s0r3:west"))      # the rim keeps its pieces on the dry side
        listing = sf.listing_of(dict(land_result(), held={}, why={}), framed, table["edges"], {"sides": {}})
        self.assertEqual(listing.get(sf.DROP), len(drops))
        self.assertFalse(listing.get("unlisted"))

    def test_a_bridges_edge_over_its_river_is_the_drops_and_only_an_open_airs_one(self):
        river = {"terrain": "WATER", "floor": -3.85, "rect": (9.0, 0.0, 12.0, 1.0), "sky": "open"}
        bridge = {"terrain": "ROAD", "floor": 0.0, "rect": (10.0, 0.0, 11.0, 1.0), "sky": "open"}
        lone, to_bank = closed("bridge", "east"), closed("bridge", "north", "bank", "south")
        here = {"bridge": bridge, "river": river, "bank": dict(bridge, rect=(10.0, 1.0, 11.0, 2.0))}
        self.assertTrue(sf.over_river(here, lone))
        self.assertFalse(sf.over_river(here, to_bank))
        self.assertFalse(sf.over_river(here, closed("river", "east")))
        self.assertFalse(sf.over_river(here, closed("bank", "east")))
        for changed in ({"floor": -3.0}, {"rect": (8.0, 0.0, 11.0, 1.0)}, {"terrain": "CITY"}, {"sky": "roofed"}):
            self.assertFalse(sf.over_river(dict(here, bridge=dict(bridge, **changed)), lone), changed)
        self.assertEqual(sf.drop_keys({lone["key"]}, {lone["key"]: {"blocker": "bramble"}}, {lone["key"]: lone}, here), {lone["key"]})

    def test_a_rest_of_a_room_floored_by_a_model_is_the_drops(self):
        rects = {"arch": (0.0, -0.25, 1.0, 1.25), "road": (-1.0, 0.0, 0.0, 1.0)}
        way = {"key": "arch:west|road:east", "a": "arch", "dir_a": "west", "b": "road", "dir_b": "east", "kind": "opening"}

        def dropped(marked, blocker="field_wall", extra=()):
            here = {rid: dict({"rect": rect, "floor": 0.0}, **({"model_floor": True} if rid in marked else {})) for rid, rect in rects.items()}
            edge_of = {e["key"]: e for e in [way, *sf.rests(here, rects, [way], 0), *extra] if e["kind"] == "closed"}
            self.assertLessEqual({"rest:west/arch#0", "rest:west/arch#1"}, set(edge_of))
            return sf.drop_keys(set(edge_of), {key: {"blocker": blocker} for key in edge_of}, edge_of, here)
        shared = {"key": side_key.shared_rest_key("arch", "north", "road", "south"), "a": "arch", "dir_a": "north", "b": "road", "dir_b": "south", "kind": "closed"}
        self.assertEqual(dropped({"arch"}, extra=(closed("arch", "east"), shared)), {"rest:west/arch#0", "rest:west/arch#1"})
        self.assertEqual(dropped(()), set())
        self.assertEqual(dropped({"road"}), set())
        self.assertEqual(dropped({"arch"}, blocker=sk.KIT), set())

    def test_nothing_hangs_past_the_end_of_an_arch_over_a_shaft(self):
        rests = {"rest:%s/s0r1#%d" % (side, i) for side in ("west", "east") for i in (0, 1)}

        def framed(marked):
            table, facts = frame_table(n=3, storeys=(0,))
            table["frames"][FRAME]["rooms"]["s0r1"][1:4] = [50 - 0.75, 1.0, 1.5]
            table["edges"] += [{"key": "s0r%d:east|s0r%d:west" % (i, i + 1), "a": "s0r%d" % i, "dir_a": "east", "b": "s0r%d" % (i + 1), "dir_b": "west",
                                "kind": "closed"} for i in (0, 1)]
            if marked:
                facts["s0r1"]["model_floor"] = True
            out = laid(table, facts)
            self.assertEqual(sf.failures(out), [])
            return {k for f in out for k, v in f["result"]["pieces"].items() if v}, {k for f in out for k, v in f["result"]["held"].items() if v == sf.DROP}
        plain, none = framed(False)
        self.assertLessEqual(rests, plain)
        self.assertEqual(none, set())
        pieces, held = framed(True)
        self.assertEqual(held, rests)
        self.assertEqual(pieces, plain - rests)

    def test_model_floors_are_the_drawn_floor_sockets(self):
        rows = [{"drawn": True, "floor_of": ["2", "1"]}, {"drawn": False, "floor_of": ["3"]}, {"drawn": True}]
        self.assertEqual(side_city.model_floors(rows), {"1", "2"})
        self.assertEqual(side_city.model_floors(None), set())

    def test_the_frames_rooms_take_their_model_floors_from_the_surface(self):
        from bake.shared import world_io
        from bake.edges import edge_pieces
        table, facts = frame_table(n=3, storeys=(0,))
        table["schema"] = edge_pieces.SCHEMA
        floor = [{"drawn": True, "floor_of": ["s0r1", "elsewhere"]}, {"drawn": False, "floor_of": ["s0r2"]}]
        with unittest.mock.patch.object(world_io, "surface_of", return_value={"sockets": {"floor": floor}}), \
                unittest.mock.patch.object(sf.pw, "load_world", return_value=pw.make_world(facts)), \
                unittest.mock.patch.object(sf.landform_field, "hill_and_dry", return_value=()), \
                unittest.mock.patch.object(sf.city_fillers, "load", return_value=()), \
                unittest.mock.patch.object(sf, "lay_frames", side_effect=lambda base, *_rest: base["rooms"]):
            rooms = sf.lay("data/map", table, "data/overlays", "unread")
        self.assertEqual({rid for rid, room in rooms.items() if room.get("model_floor")}, {"s0r1"})

    def test_a_side_over_the_drop_is_the_drops_with_no_piece_whatever_the_seed(self):
        """FIX.439: the drop is the map's (over_drop()), never the seeded laying's: under two seeds the same sides are DROP, none with a piece."""
        from unittest import mock
        real = sc.seed_of
        outcomes = []
        for salt in ("", "another seed"):
            table, facts = self.frame()
            with mock.patch.object(sc, "seed_of", lambda *parts, _s=salt: real(_s, *parts)):
                framed = laid(table, facts)
            drops = {k for f in framed for k, v in f["result"]["held"].items() if v == sf.DROP}
            pieces = {k for f in framed for k, v in f["result"]["pieces"].items() if v}
            here = {r: dict(undrawn=bool(facts[r].get("undrawn"))) for r in facts}
            over = {e["key"] for e in table["edges"] if sf.over_drop(here, e)}
            self.assertEqual(drops, over)
            self.assertFalse(drops & pieces)
            outcomes.append(drops)
        self.assertEqual(outcomes[0], outcomes[1])


def house_frame(n=3, storeys=(0,), floors=None, scale=None, door=True, faceless=()):
    """A house frame (S3.4 C1): `n` INDOORS rooms in a row per storey (ids h<storey>r<i>), dwarven-walled (KitFace facts on every face, the edge
    bake's `kit_a`/`kit_b`): a wall between each pair, but a way through the wall of r0 and r1 (a door where `door`), and walls onto nobody
    round the row. `faceless`: room ids whose faces carry no facts (the room's kit builders keep them)."""
    rooms, edges, facts = {}, [], {}

    def face(rid):
        return None if rid in faceless else tk.stone("building", "dwarven_hall", roofed=True)

    for s in storeys:
        ids = ["h%dr%d" % (s, i) for i in range(n)]
        for i, rid in enumerate(ids):
            size = (scale or {}).get(rid, 1.0)
            rooms[rid] = [200 + i - 0.5, 80 - 0.5, size, size, s, (floors or {}).get(rid, 0.0), size, "kkkk"]
            facts[rid] = fact("INDOORS")
            for side in ("north", "south") + (("west",) if i == 0 else ()) + (("east",) if i == n - 1 else ()):
                edges.append(dict(closed(rid, side), kit_a=face(rid), side_kit="dwarven_hall", outside_kit="dwarven_hall"))
        for i in range(n - 1):
            a, b = ids[i], ids[i + 1]
            e = dict(closed(a, "east", b, "west"), kit_a=face(a), kit_b=face(b), side_kit="dwarven_hall")
            if i == 0:
                e.update(kind="opening", way_kind="door" if door else "open", exit_a=True, exit_b=True, discovery={},
                         doorway={"piece": "gate" if door else "", "file": "dungeonkit/gate" if door else "", "family": "worked", "kit": "dwarven_hall"})
                if door:
                    e["door"] = {"family": "", "flags": [], "secret": False, "size": 1.0}
            edges.append(e)
    for e in edges:
        for k in ("kit_a", "kit_b"):
            if k in e and e[k] is None:
                del e[k]
    return {"frames": {HOUSE: {"kind": "portal", "rooms": rooms}}, "edges": edges}, facts


def kit_pieces(framed):
    return {k: ps for f in framed for k, ps in f["result"]["pieces"].items() if ps and all(p.role in sk.ROLES for p in ps)}


def level_relief(west=0.0, north=0.0, east=0.0, south=0.0):
    corners = [(west + north) / 2.0, (north + east) / 2.0, (east + south) / 2.0, (south + west) / 2.0]
    return [0.0] * relief_height.LIFT_AT + [0.0, west, north, east, south, *corners, 0.0]


class WayAcrossALine(unittest.TestCase):
    KEY = "h0r0:east|h0r1:west"
    LOW = 4.6

    def pieces(self, floors, reliefs, door=True, scale=None):
        table, facts = house_frame(n=2, floors=floors, door=door, scale=scale)
        framed = sf.lay_frames(pw.make_world(facts), table, reliefs=reliefs)
        return next(f["result"]["pieces"].get(self.KEY) or [] for f in framed)

    def door_and_cover(self, ps):
        way = [p for p in ps if p.role == "kit_door"]
        return way[0], way[1:]

    def open_beside(self, ps):
        door, cover = self.door_and_cover(ps)
        walls = [p for p in ps if p.role == sk.KIT]
        beside = [[p for p in walls if p.u < CELL / 2], [p for p in walls if p.u > CELL / 2]]
        stands = lambda course, z: any(p.z <= z <= p.z + p.h for p in course)
        heights = np.arange(min(p.z for p in walls), max(p.z + p.h for p in walls), 0.05)
        return [round(float(z), 2) for z in heights if all(stands(c, z) for c in beside) and not stands([door, *cover], z)]

    def cases(self):
        low = self.LOW
        yield "level", {}, {"h0r0": level_relief(), "h0r1": level_relief()}, 0.0
        yield "the lower room climbs", {"h0r1": -low}, {"h0r0": level_relief(), "h0r1": level_relief(west=low)}, 0.0
        yield "the higher room falls", {"h0r1": -low}, {"h0r0": level_relief(east=-low), "h0r1": level_relief()}, -low
        yield "they meet halfway", {"h0r1": -low}, {"h0r0": level_relief(east=-low / 2), "h0r1": level_relief(west=low / 2)}, -low / 2

    def test_a_doorway_stands_where_the_walk_crosses_its_line_and_the_wall_is_whole_round_it(self):
        for name, floors, reliefs, walk in self.cases():
            for scale in (None, {"h0r0": 0.6, "h0r1": 0.6}):
                with self.subTest(name, scale=scale):
                    ps = self.pieces(floors, reliefs, scale=scale)
                    self.assertAlmostEqual(self.door_and_cover(ps)[0].z, walk, delta=0.02)
                    self.assertEqual(self.open_beside(ps), [])

    def test_the_cover_never_stands_in_the_doorway(self):
        for name, floors, reliefs, _walk in self.cases():
            with self.subTest(name):
                door, cover = self.door_and_cover(self.pieces(floors, reliefs))
                for p in cover:
                    self.assertTrue(p.z + p.h <= door.z + 1e-3 or p.z >= door.z + door.h - sk.TIER_SINK - 1e-3, (p.z, p.h))

    def test_the_wall_is_whole_round_a_doorway_no_relief_is_known_for(self):
        self.assertEqual(self.open_beside(self.pieces({"h0r1": -self.LOW}, None)), [])

    def test_a_room_that_does_not_climb_to_its_outer_side_leaves_the_wall_as_it_stands(self):
        rec = {"walk": {"height": 0.001, "joined": False}}
        self.assertEqual(sk.with_crossing(rec, [0.0, 5.0, 0.0]), ([0.0, 5.0, 0.0], False))
        self.assertEqual(sk.with_crossing(rec, [-4.6, -4.6, -4.6]), ([0.001, -4.6, -4.6], True))
        self.assertEqual(sk.with_crossing({"walk": {"height": 0.001, "joined": True}}, [-4.6, -4.6, -4.6]), ([-4.6, -4.6, -4.6], False))

    def test_a_doorway_on_a_towns_hillside_stands_on_the_slope_and_not_at_its_rooms_middle_height(self):
        line = {"x": -0.5, "points": [[-20.0, -30.0], [20.0, 30.0]]}
        hill = hillside_spec.Hillside({"storey": 0, "area": [-20, -20, 20, 20], "lines": [line], "rooms": ["lane", "yard"]})
        rect = lambda south, deep: (0.0, south, 1.0, south + deep)
        slope = lambda y: 1.5 * (y - 0.5)
        for name, storey in (("on its own storey", 0), ("a storey up", 1)):
            rooms = {"lane": {"rect": rect(0.0, 6.0), "floor": slope(3.0)}, "yard": {"rect": rect(-1.0, 1.0), "floor": slope(-0.5)}}
            world = {"rooms": rooms, "reliefs": {rid: [0.0] * relief_height.LIFT_AT for rid in rooms}, "slope": (hill, storey)}
            alone, met = {"a": "lane", "dir_a": "south"}, {"a": "lane", "dir_a": "south", "b": "yard", "dir_b": "north"}
            with self.subTest(name):
                for e, joined in ((alone, False), (met, True)):
                    crossed = walk_line.crossing(world, e)
                    self.assertAlmostEqual(crossed["height"], slope(0.0) - storey * 4.6, places=4)
                    self.assertEqual(crossed["joined"], joined)
        self.assertAlmostEqual(walk_line.crossing(dict(world, slope=None), alone)["height"], slope(3.0), places=4)

    def test_a_storey_is_laid_knowing_the_hillside_of_its_land(self):
        seen = []
        stated = {"storey": 0, "area": [199.0, 79.0, 203.0, 82.0], "lines": [{"x": 200.0, "points": [[79.0, 0.0], [82.0, 0.0]]}], "rooms": ["h0r0"]}
        table, facts = house_frame(n=2)
        land = frame_land.make(table["frames"][HOUSE]["rooms"], hill=hillside_spec.Hillside(stated))
        real = walk_line.crossing
        with unittest.mock.patch.object(walk_line, "crossing", side_effect=lambda world, e: seen.append(world["slope"]) or real(world, e)):
            sf.lay_frames(pw.make_world(facts), table, lands={HOUSE: land}, reliefs={"h0r0": level_relief(), "h0r1": level_relief()})
        self.assertTrue(seen)
        self.assertTrue(all(slope and slope[0].holds("h0r0") and slope[1] == 0 for slope in seen), seen)

    def test_two_reliefs_that_do_not_meet_give_no_height(self):
        floors = {"h0r1": -self.LOW}
        apart = self.pieces(floors, {"h0r0": level_relief(), "h0r1": level_relief()})
        self.assertEqual(self.door_and_cover(apart)[0].z, self.door_and_cover(self.pieces(floors, None))[0].z)
        self.assertEqual(self.open_beside(apart), [])

    def test_an_open_way_stays_open(self):
        ps = self.pieces({"h0r1": -self.LOW}, {"h0r0": level_relief(), "h0r1": level_relief(west=self.LOW)}, door=False)
        self.assertTrue(ps)
        self.assertEqual([p for p in ps if abs(p.u - CELL / 2) < sk.WAY_GAP / 4], [])

    def test_a_changed_relief_changes_what_the_frame_is_laid_by(self):
        shared = {"rooms": {HOUSE: {"h0r0": []}}, "models": {HOUSE: ()}, "edges_of": {}, "city": set()}
        job = (HOUSE, 0, 0, ["h0r0"])
        views = [sf.storey_view(dict(shared, reliefs={HOUSE: {"h0r0": level_relief(east=lift)}}), job) for lift in (0.0, 1.0)]
        self.assertNotEqual(*views)


class SideIndex(unittest.TestCase):
    def test_the_concealed_frames_tag_is_written_to_the_header(self):
        land = land_result()
        land["concealed_frames"] = {"1:north|2:south": ["2"]}
        head, _ = decoded(sp.encode(land, []))
        self.assertEqual(head["concealed_frames"], {"1:north|2:south": ["2"]})
        plain, _ = decoded(sp.encode(land_result(), []))
        self.assertEqual(plain["concealed_frames"], {})

    def test_a_gate_piece_beside_its_way_names_the_way_in_the_header(self):
        land = land_result()
        land["frame_ways"] = {"ring:town/1#course.1": "1:north|2:south"}
        head, _ = decoded(sp.encode(land, []))
        self.assertEqual(head["frame_ways"], {"ring:town/1#course.1": "1:north|2:south"})
        plain, _ = decoded(sp.encode(land_result(), []))
        self.assertEqual(plain["frame_ways"], {})

    def test_encoded_kit_keeps_its_gate_and_height_above_the_storey(self):
        head, rec = decoded(sp.encode(land_result(), laid(*house_frame())))
        index = head["side_index"]
        key = "h0r0:east|h0r1:west"
        edge = head["edges"].index(key)
        self.assertEqual(index["flags"][edge], sf.EDGE_CLOSED | sf.EDGE_JOINED | sf.EDGE_KIT)
        shape, levels = index["layouts"][index["walls"][edge]]
        spans = index["shapes"][shape]
        self.assertEqual([s["kind"] for s in spans], ["wall", "gate", "wall"])
        self.assertEqual(spans[1]["to"] - spans[1]["from"], sk.WAY_GAP)
        self.assertEqual(spans[0]["face"], CELL / 2 - sk.FACE_DEPTH)
        self.assertTrue(levels)
        for members, (_, _, start, count, _, _) in zip(index["tile_edges"], head["tiles"], strict=True):
            self.assertEqual(members, sorted(set(rec["edge"][start:start + count])))

    def test_static_index_only_rebuilds_changed_storey_and_rebases_later_edges(self):
        class Cache:
            def __init__(self):
                self.rows = {}

            def by_view(self, step, views, compute, common, part):
                self.todo = [k for k, value in views.items() if self.rows.get(k, (None,))[0] != (value, common)]
                for key, row in compute(self.todo).items():
                    self.rows[key] = ((views[key], common), row)
                return {k: self.rows[k][1] for k in views}

        memo = Cache()
        roles = ["kit_wall", "join"]

        def index(n, cache, height, bank=False):
            rec = np.zeros(n + 1, sp.RECORD)
            rec["role"][:n] = 1
            rec["edge"] = np.arange(n + 1)
            rec["h"][n] = height
            rec["mesh"][n] = sp.MESHES.index("mound") if bank else 0
            return sf.side_index([str(i) for i in range(n + 1)], roles, [[1, 2, 0, n, 0, 0], [3, 4, n, 1, 1, 1]],
                                 rec, {}, {}, [], lambda key, kit, entrance: 0, ["", "cave"], cache)

        self.assertEqual(index(1, memo, 100), index(1, None, 100))
        self.assertEqual(index(2, memo, 100), index(2, None, 100))
        self.assertEqual(memo.todo, ["|0"])
        self.assertEqual(index(2, memo, 120), index(2, None, 120))
        self.assertEqual(memo.todo, ["cave|1"])
        self.assertEqual(index(2, memo, 120), index(2, None, 120))
        self.assertFalse(memo.todo)
        changed = index(2, memo, 120, True)
        self.assertEqual(memo.todo, ["cave|1"])
        self.assertEqual(changed, index(2, None, 120, True))
        self.assertEqual(changed["tile_banks"], [[], [0]])
        self.assertEqual(index(3, memo, 120, True)["tile_banks"], [[], [0]])
        self.assertEqual(memo.todo, ["|0"])

    def test_distinct_bases_and_storeys_keep_their_own_tallest_piece(self):
        rec = np.zeros(6, sp.RECORD)
        rec["edge"] = [0, 0, 0, 1, 0, 2]
        rec["role"] = [sp.CLOSES_BIT, 0, 1, 2, 1, 3]
        rec["z"] = [-10, -10, 200, 0, -10, 0]
        rec["h"] = [400, 420, 400, 320, 410, 20]
        index = sf.side_index(["kit", "plain", "join", "other", "room"], ["kit_wall", "kit_seam", "kit_plain", "join"],
                              [[0, 0, 0, 4, 1, -2], [0, 0, 4, 2, 1, 1]], rec, {"plain": [0, 3, "door"]},
                              {"other": "world", "room": "inside"}, ["inside"], lambda key, kit, entrance: int(kit) + 2 * int(entrance))
        self.assertEqual(index["flags"], [5, 9, 3, 1, 0])
        self.assertEqual(index["shell"], [1, 2, 0, 0, 0])
        self.assertEqual(index["tile_edges"], [[0, 1], [0, 2]])
        self.assertEqual(index["tile_ends"], [[3, 4], [1, 2]])
        self.assertEqual(index["walls"][2:], [-1] * 3)
        shape, profile = index["layouts"][index["walls"][0]]
        self.assertEqual(profile, ((-2, -10, 420), (-2, 200, 400), (1, -10, 410)))
        self.assertEqual(len(index["shapes"][shape]), CELL / sk.SEGMENT)
        plain, _ = index["layouts"][index["walls"][1]]
        gap = index["shapes"][plain][1]
        self.assertEqual((gap["kind"], gap["from"], gap["to"]), ("gap", -1.5, 1.5))

    def test_a_walls_spans_cover_its_own_stretch_end_to_end(self):
        for length in (4.0, 8.0, 12.0, 16.0, 26.0):
            for kit in (False, True):
                for way in (None, [0, 2.4, "door", "kit_gate"], [0, 2.4, "door", "-"]):
                    spans = sf.wall_spans(kit, way, length)
                    self.assertEqual((spans[0]["from"], spans[-1]["to"]), (-length / 2, length / 2))
                    for one, two in itertools.pairwise(spans):
                        self.assertAlmostEqual(one["to"], two["from"], 5)
                    self.assertEqual({s["face"] for s in spans}, {CELL / 2 - sk.FACE_DEPTH})

    def test_the_file_tells_each_walls_stretch_where_two_rooms_meet_in_part(self):
        table, facts = house_frame()
        table["frames"][HOUSE]["rooms"]["h0r2"][1] += 0.25
        head, _ = decoded(sp.encode(land_result(), laid(table, facts)))
        index = head["side_index"]

        def reach(key):
            shape, _ = index["layouts"][index["walls"][head["edges"].index(key)]]
            return index["shapes"][shape][-1]["to"] - index["shapes"][shape][0]["from"]

        self.assertEqual(reach("h0r0:east|h0r1:west"), CELL)
        self.assertEqual(reach("h0r1:east|h0r2:west"), CELL * 0.75)
        rests = head["rests"]
        self.assertEqual(sorted(rests), [k for k in sorted(head["edges"]) if side_key.is_rest(k)])
        self.assertTrue(rests)
        for key, (low, high) in rests.items():
            self.assertEqual(reach(key), (high - low) * CELL)

    def test_model_and_open_ways(self):
        self.assertEqual(sf.wall_spans(False, [0, 8, "model"])[1]["to"], 0)
        self.assertEqual(sf.wall_spans(False, [0, 2.4, "door"])[1]["to"], float(np.float32(1.2)))
        gap = sf.wall_spans(True, [0, 2, "door", "-"])[1]
        self.assertEqual((gap["kind"], gap["to"]), ("gap", sk.WAY_GAP / 2))


class KitWalls(unittest.TestCase):
    """Kit walls in a frame (S3.4 C1): the land's kit code (bake/side_pieces/side_kits.py) laid on the frame's flat ground, in the frame's own coordinates."""

    def test_a_roofed_rooms_way_past_the_border_wears_the_wall_of_its_other_way(self):
        worn = {"cause": "building", "family": "worked", "culture": "elven", "built": True, "roofed": True}
        other = {"key": "a:east|b:west", "a": "a", "b": "b", "kit_a": worn, "doorway": {"opening": "gate_open", "kit": "elven"}}
        way = {"key": "a:north|", "a": "a", "across": "c", "way_kind": "portal"}
        got = sf.roofed_way({"roofs": {"a"}}, way, [way, other])
        self.assertEqual((got["doorway"], got["side_kit"], got["kit_a"]["culture"]), (other["doorway"], "elven", "elven"))
        for world, edge, edges in (({"roofs": set()}, way, [other]), ({"roofs": {"a"}}, dict(way, door={"name": "door"}), [other]),
                                   ({"roofs": {"a"}}, way, [dict(other, door={"name": "door"})]),
                                   ({"roofs": {"a"}}, way, [dict(other, kit_a=dict(worn, roofed=False))])):
            self.assertIs(sf.roofed_way(world, edge, edges), edge)

    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def test_kit_walls_stand_one_a_slot_lined_on_the_other_face_in_their_frame(self):
        table, facts = house_frame()
        framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        key = "h0r1:east|h0r2:west"
        walls = [p for p in kit_pieces(framed)[key] if p.role in (sk.KIT, sk.LINING)]
        by_place = {}
        for p in walls:
            by_place.setdefault((round(p.x, 3), round(p.y, 3)), []).append(p)
        self.assertEqual(len(by_place), 4)
        for pair in by_place.values():
            self.assertEqual(sorted(p.role for p in pair), sorted((sk.KIT, sk.LINING)))
            self.assertAlmostEqual(abs((pair[0].yaw - pair[1].yaw) % (2 * math.pi) - math.pi), 0.0, delta=1e-6)
            self.assertAlmostEqual(pair[0].x, (201 + 0.5) * CELL, delta=sk.SEAM_STEP + 1e-6)
        self.assertTrue(all(p.mesh.startswith("kit:house_parts/dwarven/") for p in walls))
        posts = [p for ps in kit_pieces(framed).values() for p in ps if p.role == "kit_post"]
        corners = {(round(p.x, 1), round(p.y, 1)) for p in posts}
        self.assertEqual(len(corners), len(posts))                                 # one post a corner

    def test_every_kit_side_is_laid_or_an_open_way_and_no_course_on_it(self):
        table, facts = house_frame()
        framed = laid(table, facts)
        r = framed[0]["result"]
        self.assertEqual(len(r["kit"]), len(table["edges"]))
        for key in r["kit"]:
            self.assertTrue(r["pieces"].get(key) or key in (r.get("open_ways") or {}), key)     # FIX.799 E4: a kit side with no piece is a way's open face, never one the room keeps
            self.assertTrue(all(p.role in sk.ROLES for p in r["pieces"].get(key) or ()), key)
        self.assertEqual(r["course"], [])

    def test_a_kit_wall_stands_on_its_own_rooms_floor_beside_a_room_a_wall_higher(self):
        rows = {"low": (201, 4.6), "high": (200, 9.2), "under_low": (201, 0.0), "under_high": (200, 0.0)}
        rooms = {rid: [x - 0.5, 80 - 0.5, 1.0, 1.0, 0, floor, 1.0, "kkkk"] for rid, (x, floor) in rows.items()}
        edges = [dict(closed("low", side), kit_a=tk.face(built=False)) for side in ("north", "south", "west")]
        framed = laid({"frames": {HOUSE: {"kind": "portal", "rooms": rooms}}, "edges": edges}, {rid: fact("FOREST") for rid in rows})
        pieces = kit_pieces(framed)
        for e in edges:
            self.assertTrue(pieces.get(e["key"]), e["key"])
            for p in pieces[e["key"]]:
                self.assertAlmostEqual(p.z, 4.6, delta=0.1, msg=e["key"])

    def test_a_higher_room_that_stands_over_no_room_still_counts_for_the_walls_ground(self):
        """FIX.1754: such a room is a step of the land, so a side below it keeps reading its floor and lays the course under it."""
        rooms = {"low": {"rect": [200.0, 80.0, 201.0, 81.0], "floor": 0.0, "deck": 0},
                 "step": {"rect": [201.0, 80.0, 202.0, 81.0], "floor": 4.6, "deck": 0}}
        ground, _ = sf.side_grounds(rooms)
        x, y = sp.plan_to_world([201.5, 80.5])
        self.assertAlmostEqual(float(ground.of("low:east|").at(x, y)), 4.6, delta=0.01)

    def test_a_room_a_deck_below_reads_its_own_floor_beside_the_higher_rooms_wall(self):
        """FIX.1754: the higher room's floor spreads past its own rectangle to hold its walls up; read as the lower room's floor it hid the drop, and
        no course was laid on the lower room's floor (Moria 96979 east)."""
        table, facts = house_frame(floors={"h0r2": 4.6})
        rooms = table["frames"][HOUSE]["rooms"]
        rooms["under"] = rooms["h0r2"][:5] + [0.0] + rooms["h0r2"][6:]
        facts["under"] = fact("INDOORS")
        for row in rooms.values():
            row.append("underground")
        framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        pieces = kit_pieces(framed)["h0r1:east|h0r2:west"]
        self.assertTrue([p for p in pieces if p.role == "kit_lining" and p.z <= 0.5 and p.z + p.h >= 3.5],
                        sorted({(p.role, round(p.z, 2), round(p.z + p.h, 2)) for p in pieces}))

    def test_a_ways_arch_stands_on_the_floor_it_opens_from_over_the_course_below(self):
        """FIX.1754: the lowered floors are the walls' own. The arch of a way over a drop stays on the higher floor: read on them it stood alone at
        the foot of the lower course, its opening over its head unfilled."""
        table, facts = house_frame(floors={"h0r2": 4.6})
        rooms = table["frames"][HOUSE]["rooms"]
        rooms["under"] = rooms["h0r2"][:5] + [0.0] + rooms["h0r2"][6:]
        facts["under"] = fact("INDOORS")
        for row in rooms.values():
            row.append("underground")
        way = next(e for e in table["edges"] if e["key"] == "h0r1:east|h0r2:west")
        way.update(kind="opening", doorway={"piece": "gate", "file": "dungeonkit/gate"})
        framed = laid(table, facts)
        pieces = kit_pieces(framed)[way["key"]]
        arch = [p for p in pieces if p.role in ("kit_door", "kit_mouth")]
        gates = [p for p in arch if p.mesh == "kit:dungeonkit/gate"]
        self.assertEqual(len(gates), 1, sorted({(p.role, p.mesh) for p in pieces}))
        gate = gates[0]
        self.assertAlmostEqual(gate.z, 4.6, delta=0.1)
        self.assertTrue(all(p is gate or p.z + p.h <= gate.z + 1e-3 or p.z >= gate.z + gate.h - sk.TIER_SINK - 1e-3 for p in arch), "the wall stands in the doorway")
        self.assertTrue([p for p in pieces if p.role == "kit_wall" and p.z <= 0.5])

    def test_a_higher_room_over_a_hall_reads_no_drop_to_the_hall_beside_a_room_on_its_own_floor(self):
        """FIX.1754: a side between two rooms on one floor, each over a hall and on different decks, has no drop: the hall below the lower deck's room
        is not that room's floor (Angmar 102815 east got a course and its door on the hall's floor)."""
        table, facts = house_frame(floors={"h0r1": 4.6, "h0r2": 4.6})
        rooms = table["frames"][HOUSE]["rooms"]
        for rid, under, floor in (("hall", "h0r1", 0.0), ("pit", "h0r2", -4.6), ("cellar", "h0r2", 0.0)):
            rooms[rid] = rooms[under][:5] + [floor] + rooms[under][6:]
            facts[rid] = fact("INDOORS")
        for row in rooms.values():
            row.append("underground")
        framed = laid(table, facts)
        pieces = kit_pieces(framed)["h0r1:east|h0r2:west"]
        self.assertFalse([p for p in pieces if p.z < 4.5], sorted({(p.role, round(p.z, 2), round(p.z + p.h, 2)) for p in pieces}))
        self.assertEqual([f for f in sf.failures(framed) if f[2] != "T12"], [])

    def test_a_door_in_a_kit_wall_is_its_arch_and_the_leafs_entrance(self):
        table, facts = house_frame()
        key = "h0r0:east|h0r1:west"
        framed = laid(table, facts)
        ps = kit_pieces(framed)[key]
        doors = [p for p in ps if p.role == "kit_door"]
        self.assertEqual(len(doors), 1)
        self.assertAlmostEqual(doors[0].y, 80 * CELL, delta=0.01)               # the side's middle
        head, rec = decoded(sp.encode(land_result(), framed))
        self.assertEqual(head["entrances"][key][3], doors[0].mesh)
        self.assertIn(doors[0].mesh, head["kits"]["meshes"])
        open_way = laid(*house_frame(door=False))
        gap = kit_pieces(open_way)[key]
        self.assertFalse([p for p in gap if p.role in ("kit_door", "kit_mouth")])
        g = (200 + 0.5) * CELL
        walls = [p for p in gap if p.role == "kit_wall"]
        self.assertTrue(walls and not [p for p in walls if abs(p.y - 80 * CELL) < p.ar - 1e-6 and abs(p.x - g) < 1.0])   # no wall across the way

    def test_no_local_kit_piece_in_the_worlds_frame(self):
        table, facts = house_frame(storeys=(0, 1))
        head, rec = decoded(sp.encode(land_result(), laid(table, facts)))
        frame_of = np.zeros(len(rec), np.int64)
        for t in head["tiles"]:
            frame_of[t[2]:t[2] + t[3]] = t[4]
        kit = np.isin(rec["role"] & 0x7f, [head["roles"].index(r) for r in sk.ROLES])
        self.assertTrue(kit.any())
        self.assertTrue((frame_of[kit] == head["frames"].index(HOUSE)).all())

    def test_z_is_off_the_storeys_level(self):
        table, facts = house_frame(storeys=(0, 3), floors={"h3r%d" % i: 1.5 for i in range(3)})
        framed = laid(table, facts)
        self.assertEqual(sorted(f["storey"] for f in framed if kit_pieces([f])), [0, 3])
        for f in framed:
            floor = 1.5 if f["storey"] == 3 else 0.0
            for ps in kit_pieces([f]).values():
                for p in ps:
                    self.assertLess(abs(p.z - floor), 1.0, (f["storey"], p.z))

    def test_a_face_without_facts_and_a_citys_side_lay_no_kit(self):
        table, facts = house_frame(n=4, faceless=("h0r3",))
        city = {"h0r0:north|"}
        framed = sf.lay_frames(pw.make_world(facts), table, city)
        pieces = kit_pieces(framed)
        self.assertFalse([k for k in pieces if "h0r3" in k and "h0r2" not in k])
        self.assertIn("h0r2:east|h0r3:west", [k for f in framed for k in f["result"]["kit"]])      # h0r2's wall alone, its outer face plain
        self.assertNotIn("h0r0:north|", pieces)
        self.assertIn("h0r0:south|", pieces)

    def test_a_small_room_of_a_frame_has_its_kit_walls_on_its_own_rectangle_at_its_scale(self):
        # FEAT.210 step 2: a miniature realised into a frame (h0r2 at half its cell) is laid as the world's small rooms are: on its rectangle,
        # every piece, its corner posts too, at its scale
        table, facts = house_frame(n=4, scale={"h0r2": 0.5})
        framed = sf.lay_frames(pw.make_world(facts), table)
        self.assertEqual(sf.failures(framed), [])
        pieces = kit_pieces(framed)
        r = sf.rect_of(table["frames"][HOUSE]["rooms"]["h0r2"])
        (x0, y0), (x1, y1) = sp.plan_to_world(r[:2]), sp.plan_to_world(r[2:])
        full = max(p.h for p in pieces["h0r0:south|"])
        for key in ("h0r2:north|", "h0r2:south|", "h0r1:east|h0r2:west", "h0r2:east|h0r3:west"):
            self.assertIn(key, pieces)
            for p in pieces[key]:
                self.assertLessEqual(p.h, 0.5 * full + 0.2, (key, p.role))
                self.assertTrue(x0 - 1.0 <= p.x <= x1 + 1.0 and y0 - 1.0 <= p.y <= y1 + 1.0, (key, p.role, p.x, p.y))

    def test_an_underground_room_beside_a_higher_floor_keeps_a_wall_on_its_own_floor(self):
        for sky, own_course in (("underground", True), ("open", False)):
            table, facts = house_frame(floors={"h0r2": 4.6})
            rooms = table["frames"][HOUSE]["rooms"]
            rooms["up"] = [199 - 0.5, 80 - 0.5, 1.0, 1.0, 0, 4.6, 1.0, "kkkk"]
            facts["up"] = fact("INDOORS")
            for row in rooms.values():
                row.append(sky)
            west = next(e for e in table["edges"] if e["key"] == "h0r0:west|")
            west["key"] = "rest:west/h0r0#0"
            framed = laid(table, facts)
            self.assertEqual(sf.failures(framed), [])
            for key, due in (("h0r1:east|h0r2:west", own_course), (west["key"], True)):
                feet = sorted({(round(p.z, 2), round(p.z + p.h, 2)) for p in kit_pieces(framed)[key] if p.role == sk.KIT})
                self.assertTrue(any(foot >= 4.0 for foot, _ in feet), (sky, key, feet))
                self.assertEqual(any(foot <= 0.5 and top >= 3.5 for foot, top in feet), due, (sky, key, feet))

    def test_an_underground_room_below_a_higher_rooms_wall_has_a_wall_on_its_own_floor(self):
        table, facts = house_frame(floors={"h0r2": 4.6})
        rooms = table["frames"][HOUSE]["rooms"]
        rooms["up"] = [199 - 0.5, 80 - 0.5, 1.0, 1.0, 0, 4.6, 1.0, "kkkk"]
        facts["up"] = fact("INDOORS")
        for row in rooms.values():
            row.append("underground")
        west = next(e for e in table["edges"] if e["key"] == "h0r0:west|")
        table["edges"].append(dict(west, key="rest:east/up#0", a="up", dir_a="east"))
        west["key"] = "rest:west/h0r0#0"
        framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        walls = [p for ps in kit_pieces(framed).values() for p in ps if p.role == sk.KIT]
        line = sp.plan_to_world(sf.rect_of(rooms["h0r0"])[:2])[0]
        feet = sorted({(round(p.z, 2), round(p.z + p.h, 2)) for p in walls if abs(p.x - line) <= 1.5})
        self.assertTrue(any(foot <= 0.5 and top >= 3.5 for foot, top in feet), feet)

    def below_a_higher_room(self, up=4.6, door=None):
        table, facts = house_frame(floors={"h0r2": up})
        rooms = table["frames"][HOUSE]["rooms"]
        rooms["up"] = [199 - 0.5, 80 - 0.5, 1.0, 1.0, 0, up, 1.0, "kkkk"]
        facts["up"] = fact("INDOORS")
        for row in rooms.values():
            row.append("underground")
        west = next(e for e in table["edges"] if e["key"] == "h0r0:west|")
        if door is None:
            table["edges"].append(dict(west, key="rest:east/up#0", a="up", dir_a="east"))
            west["key"] = "rest:west/h0r0#0"
        else:
            stone = west["kit_a"]
            table["edges"].remove(west)
            table["edges"].append(dict(closed("up", "east", "h0r0", "west"), kind="opening", way_kind="door", exit_a=True,
                                       exit_b=bool(door.get("secret")), discovery={}, door=dict({"family": "", "flags": [], "secret": False, "size": 1.0}, **door), kit_a=stone,
                                       kit_b=stone, side_kit="dwarven_hall",
                                       doorway={"piece": "gate", "file": "dungeonkit/gate", "family": "worked", "kit": "dwarven_hall"}))
        return table, facts

    def west_of_h0r0(self, table, framed):
        line = sp.plan_to_world(sf.rect_of(table["frames"][HOUSE]["rooms"]["h0r0"])[:2])[0]
        return sorted({(round(p.z, 2), round(p.z + p.h, 2)) for ps in kit_pieces(framed).values() for p in ps if abs(p.x - line) <= 1.5})

    def t12(self, framed):
        return [f for f in sf.failures(framed) if f[2] == "T12"]

    def report(self, table, framed):
        return sp.whole_report(dict(land_result(), receipts={}), framed, table)

    def test_a_missing_course_is_reported_by_the_check_without_the_cures_own_reading(self):
        from bake.side_pieces import foot_course
        with unittest.mock.patch.object(foot_course, "lay", return_value={}), unittest.mock.patch.object(foot_course, "gaps", return_value=[]):
            table, facts = self.below_a_higher_room(up=3.6)
            framed = laid(table, facts)
            self.assertTrue(self.t12(framed))
            table, facts = self.below_a_higher_room()
            feet = self.west_of_h0r0(table, laid(table, facts))
        self.assertTrue(any(foot <= 0.5 and top >= 3.5 for foot, top in feet), feet)

    def steps_under(self, left, right, beside=(), together=True):
        from bake.side_pieces import foot_course

        world = {"rooms": {"low": {"rect": [0, 0, 1, 2], "floor": 0.0, "sky": "underground"},
                           "high": {"rect": [-1, 0, 0, 2], "floor": 4.0, "sky": "underground"}}}
        edge = dict(closed("low", "west"), kit_a=tk.stone("stone", "dwarven_hall"))
        g = foot_course._frame("high:east|", pw.stretch_of(world["rooms"], {"key": "", "a": "low", "dir_a": "west"}), "west")
        above = [sk.piece(sp, g, "above", sk.KIT, u, 1.0, g.L / 2.0, 8.0 - foot, g.face_yaw, 0, 1, foot, True, 1.0)
                 for u, foot in ((g.L / 4.0, left), (3.0 * g.L / 4.0, right))]
        pieces = {"high:east|": above, "round:north|": [sk.piece(sp, g, "beside", sk.KIT, g.L / 2.0 + along, v, 4.0, top - foot, g.face_yaw + math.pi / 2.0, 0, 1, foot, False, 1.0)
                                                         for along, v, foot, top in beside]}
        foot_course.lay(pieces, world, [edge], lambda key, other: together)
        return g, [p for p in pieces["high:east|"] if abs(math.cos(p.yaw - g.face_yaw)) < 0.1]

    def test_a_step_between_the_course_and_the_wall_beside_it_is_closed_by_a_return(self):
        g, backs = self.steps_under(1.92, 3.65)
        self.assertEqual([(round(p.z, 2), round(p.z + p.h, 2)) for p in backs], [(1.92 + sk.TIER_SINK, 3.65)])
        self.assertAlmostEqual(g.uv(backs[0].x, backs[0].y)[0], g.L / 2.0, places=2)

    def test_a_step_the_wall_of_the_side_round_the_corner_fills_gets_no_return(self):
        for v in (-1.0, 0.5, 1.5):
            with self.subTest(v=v):
                self.assertEqual(self.steps_under(1.92, 3.65, [(0.0, v, 0.0, 4.0)])[1], [])

    def test_a_return_closes_what_the_wall_round_the_corner_leaves_open(self):
        whole = (1.92 + sk.TIER_SINK, 3.65)
        for name, wall, together, closed_at in (("over it", (0.0, 0.5, 0.0, 3.0), True, (3.0, 3.65)), ("under it", (0.0, 0.5, 0.0, 1.5), True, whole),
                                                ("past its end", (0.0, 3.5, 0.0, 4.0), True, whole), ("off its plane", (0.9, 0.5, 0.0, 4.0), True, whole),
                                                ("of a room drawn apart", (0.0, 0.5, 0.0, 4.0), False, whole)):
            with self.subTest(name):
                backs = self.steps_under(1.92, 3.65, [wall], together)[1]
                self.assertEqual([(round(p.z, 2), round(p.z + p.h, 2)) for p in backs], [tuple(round(z, 2) for z in closed_at)])

    def test_courses_under_one_height_of_wall_get_no_return(self):
        self.assertEqual(self.steps_under(3.65, 3.65)[1], [])

    def test_a_drop_of_two_courses_is_walled_from_the_lower_floor(self):
        table, facts = self.below_a_higher_room(up=9.0)
        framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        feet = self.west_of_h0r0(table, framed)
        reach = 0.5
        for foot, top in feet:
            reach = max(reach, top) if foot <= reach else reach
        self.assertGreaterEqual(reach, 9.0, feet)

    def test_the_wall_is_closed_under_a_one_way_exit_above(self):
        table, facts = self.below_a_higher_room(door={})
        framed = laid(table, facts)
        self.assertEqual(self.t12(framed), [])
        self.assertNotIn("h0r0 west", self.report(table, framed))

    def test_a_side_below_a_secret_door_is_left_whole_and_not_named(self):
        from bake.side_pieces import foot_course
        table, facts = self.below_a_higher_room(door={"secret": True})
        with unittest.mock.patch.object(foot_course, "lay", return_value={}):
            without = self.west_of_h0r0(table, laid(table, facts))
        table, facts = self.below_a_higher_room(door={"secret": True})
        framed = laid(table, facts)
        self.assertEqual(self.t12(framed), [])
        self.assertEqual(self.west_of_h0r0(table, framed), without)
        self.assertNotIn("h0r0 west", self.report(table, framed))

    def test_a_band_over_a_wall_sunk_under_the_floor_is_known_and_over_one_on_the_floor_is_open(self):
        from types import SimpleNamespace

        from bake.side_pieces import foot_course

        rooms = {"low": {"rect": [0, 0, 1, 1], "floor": 0.0, "sky": "underground"},
                 "high": {"rect": [-1, 0, 0, 1], "floor": 9.0, "sky": "underground"}}
        x, y = sp.plan_to_world((0, 0.5))

        def read(foot, tall=4.2):
            walls = [SimpleNamespace(x=x, y=y, z=z, h=h, ar=CELL / 2, yaw=math.atan2(-1, 0), role="kit_wall") for z, h in ((foot, tall), (9.0, 4.2))]
            return foot_course.standing({"low:west|": walls}, {"rooms": rooms}, [])

        found, known = read(-2.0)
        self.assertEqual((found, [row[5] for row in known]), ([], [foot_course.SUNK]))
        found, known = read(0.0, 2.0)
        self.assertEqual(([row[:2] for row in found], known), ([("low", "west")], []))

    def test_an_offset_upper_wall_leaves_the_lower_wall_beside_a_narrow_entry(self):
        table, facts = house_frame(n=2)
        rooms = table["frames"][HOUSE]["rooms"]
        hall, path = rooms["h0r0"], rooms["h0r1"]
        rooms["tower"] = list(hall)
        rooms["tower"][5] = 4.6
        hall[3] = 2.0
        path[1] += 1.0
        facts["tower"] = fact("INDOORS")
        table["edges"].append(dict(closed("tower", "east"), kit_a=tk.stone("building", "dwarven_hall", roofed=True), side_kit="dwarven_hall"))

        framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        pieces = kit_pieces(framed)
        for key, floor in ((side_key.rest_key("h0r0", "east", 0), hall[5]), ("tower:east|", rooms["tower"][5])):
            walls = [p for p in pieces.get(key, ()) if p.role == "kit_wall"]
            self.assertTrue(walls, key)
            self.assertTrue(all(p.z <= floor + 0.05 and p.z + p.h >= floor + 3.5 for p in walls), key)
        doors = [p for p in pieces["h0r0:east|h0r1:west"] if p.role == "kit_door"]
        self.assertEqual(len(doors), 1)
        self.assertAlmostEqual(doors[0].y, (path[1] + path[3] / 2) * CELL, delta=0.01)

    def test_a_corner_post_over_the_floor_closes_nothing_under_the_higher_wall(self):
        from types import SimpleNamespace

        from bake.side_pieces import foot_course

        rooms = {"low": {"rect": [0, 0, 1, 1], "floor": 0.0, "sky": "underground"},
                 "high": {"rect": [-1, 0, 0, 1], "floor": 4.6, "sky": "underground"}}
        x, _ = sp.plan_to_world((0, 0.5))
        corners = sorted(sp.plan_to_world((0, end))[1] for end in (0, 1))
        edge = {"key": "low:west|", "a": "low", "dir_a": "west", "kind": "closed", "kit_a": {"kit": "cave"}}

        def spans(post_foot):
            wall = SimpleNamespace(x=x, y=sum(corners) / 2, z=4.6, h=4.2, ar=CELL / 2, yaw=math.atan2(-1, 0), role="kit_wall")
            post = SimpleNamespace(x=x, y=corners[0], z=post_foot, h=5.0, ar=0.6, yaw=math.atan2(-1, 0), role="kit_post")
            found = foot_course.gaps({"high:east|": [wall], "low:west|": [post]}, {"rooms": rooms}, [edge])
            return round(sum(b - a for _, _, _, _, _, _, a, b, _ in found), 2)

        self.assertEqual(spans(0.8), CELL)
        self.assertEqual(spans(0.0), CELL - 0.6)

    def test_a_way_to_no_room_on_the_line_leaves_only_its_window_unwalled(self):
        from types import SimpleNamespace

        from bake.side_pieces import foot_course

        rooms = {"low": {"rect": [0, 0, 1, 1], "floor": 0.0, "sky": "underground"},
                 "high": {"rect": [-1, 0, 0, 1], "floor": 4.6, "sky": "underground"}}
        x, _ = sp.plan_to_world((0, 0.5))
        ends = sorted(sp.plan_to_world((0, end))[1] for end in (0, 1))
        edge = {"key": "low:west|", "a": "low", "dir_a": "west", "kind": "closed", "exit_a": True, "kit_a": {"kit": "cave"}}
        wall = SimpleNamespace(x=x, y=sum(ends) / 2, z=4.6, h=4.2, ar=CELL / 2, yaw=math.atan2(-1, 0), role="kit_wall")
        pieces = {"high:east|": [wall]}
        beside = CELL - way_clear.CLEAR_WAY

        found = foot_course.gaps(pieces, {"rooms": rooms}, [edge])
        self.assertAlmostEqual(sum(b - a for _, _, _, _, _, _, a, b, _ in found), beside, places=2)
        open_, _ = foot_course.standing(pieces, {"rooms": rooms}, [edge])
        self.assertAlmostEqual(sum(b - a for _, _, a, b, _, _ in open_), beside, places=2)
        rock = SimpleNamespace(x=x, y=wall.y, z=0.0, h=2.0, ar=CELL / 2, yaw=wall.yaw, role="core")
        found = foot_course.gaps(dict(pieces, **{"rest:east/low#0": [rock]}), {"rooms": rooms}, [edge])
        self.assertAlmostEqual(sum(b - a for _, _, _, _, _, _, a, b, _ in found), beside, places=2)   # scattered rock is no wall

    def test_a_room_stacked_over_another_has_its_walls_on_its_own_floor(self):
        # FEAT.67 S3.4 C1b: two rooms drawn in one cell and storey a wall's height apart (Rivendell's 110120 over 119851) each get their sides,
        # each on its own floor: the upper's walls stood on the lower floor, under the upper's, and the platform was open on three sides.
        table, facts = house_frame()
        rooms = table["frames"][HOUSE]["rooms"]
        rooms["top"] = list(rooms["h0r2"][:5]) + [4.6] + list(rooms["h0r2"][6:])
        facts["top"] = fact("INDOORS")
        table["edges"] += [dict(closed("top", side), kit_a=tk.stone("building", "dwarven_hall", roofed=True), side_kit="dwarven_hall", outside_kit="dwarven_hall")
                           for side in ("north", "east", "south")]
        framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        pieces = kit_pieces(framed)
        for side in ("north", "east", "south"):
            for key, floor in (("top:%s|" % side, 4.6), ("h0r2:%s|" % side, 0.0)):
                walls = [p for p in pieces.get(key, ()) if p.role == "kit_wall"]
                self.assertTrue(walls, key)
                # each wall stands from its room's floor (or below it, stretched over a drop) to a wall's height over it
                self.assertTrue(all(p.z <= floor + 0.5 and p.z + p.h >= floor + 3.5 for p in walls), (key, sorted({(round(p.z, 2), round(p.h, 2)) for p in walls})))

    def test_a_small_room_a_storey_of_its_scale_over_another_keeps_its_walls_on_its_own_floor(self):
        self.storey_over_keeps_its_walls(2.3)

    def test_a_small_room_whose_floor_is_at_the_top_of_the_walls_under_it_keeps_its_walls_on_its_own_floor(self):
        self.storey_over_keeps_its_walls(2.0)

    def storey_over_keeps_its_walls(self, rise):
        table, facts = house_frame(scale={"h0r2": 0.5})
        rooms = table["frames"][HOUSE]["rooms"]
        rooms["top"] = list(rooms["h0r2"][:5]) + [rise] + list(rooms["h0r2"][6:])
        facts["top"] = fact("INDOORS")
        table["edges"] += [dict(closed("top", side), kit_a=tk.stone("building", "dwarven_hall", roofed=True), side_kit="dwarven_hall", outside_kit="dwarven_hall")
                           for side in ("north", "east", "south")]
        table["edges"].append(dict(closed("top", "west", "h0r1", "east"), kit_a=tk.stone("building", "dwarven_hall", roofed=True),
                                   kit_b=tk.stone("building", "dwarven_hall", roofed=True), side_kit="dwarven_hall"))
        framed = sf.lay_frames(pw.make_world(facts), table)
        self.assertEqual(sf.failures(framed), [])
        pieces = kit_pieces(framed)
        for side in ("north", "east", "south"):
            walls = [p for p in pieces.get("top:%s|" % side, ()) if p.role == "kit_wall"]
            self.assertTrue(walls, side)
            self.assertTrue(all(p.z >= rise - 0.05 for p in walls), (side, sorted({(round(p.z, 2), round(p.h, 2)) for p in walls})))
        upper = [p for p in pieces.get("top:west|h0r1:east", ()) if p.role == "kit_wall"]
        lower = [p for p in pieces.get("h0r1:east|h0r2:west", ()) if p.role == "kit_wall"]
        self.assertTrue(upper and min(p.z for p in upper) >= rise - 0.05, sorted({(round(p.z, 2), round(p.h, 2)) for p in upper}))
        self.assertTrue(lower and min(p.z for p in lower) <= 0.05 and max(p.z + p.h for p in lower) >= 2.0, sorted({(round(p.z, 2), round(p.h, 2)) for p in lower}))

    def test_rooms_side_by_side_or_a_half_storey_apart_at_full_scale_share_a_deck(self):
        # the deck rule's other half: rooms of one cell not on one rectangle, or nearer than a wall of their scale, keep one plan (FIX.411)
        rooms = {"low": {"x": 0, "y": 0, "z": 0, "floor": 0.0, "rect": (0.0, 0.0, 0.5, 1.0), "scale": 0.5},
                 "side": {"x": 0, "y": 0, "z": 0, "floor": 2.3, "rect": (0.5, 0.0, 1.0, 1.0), "scale": 0.5},
                 "full": {"x": 1, "y": 0, "z": 0, "floor": 0.0}, "half_up": {"x": 1, "y": 0, "z": 0, "floor": 2.3}}
        pw.decks_of(rooms)
        self.assertEqual({r["deck"] for r in rooms.values()}, {0})

    def test_a_way_through_open_ground_in_a_kit_wall_is_laid_as_any_doorway(self):
        # S4b B11: a way EdgeWays calls through (R2: a road, water) still crosses the kit's wall: its arch and entrance, as on the land
        table, facts = house_frame()
        key = "h0r0:east|h0r1:west"
        next(e for e in table["edges"] if e["key"] == key)["through"] = True
        framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        self.assertEqual(len([p for p in kit_pieces(framed)[key] if p.role == "kit_door"]), 1)
        self.assertIn(key, framed[0]["result"]["entrances"])

    def test_a_door_onto_a_room_with_no_facts_is_the_faced_rooms_wall_and_arch(self):
        # S4b B11: a house's door onto an open room of the frame (its face has no facts): the house's wall alone with its doorway, the leaf's entrance
        table, facts = house_frame(faceless=("h0r1",))
        key = "h0r0:east|h0r1:west"
        framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        ps = kit_pieces(framed)[key]
        self.assertEqual(len([p for p in ps if p.role == "kit_door"]), 1)
        self.assertIn(key, framed[0]["result"]["entrances"])
        self.assertTrue(all(abs(p.x - (200 + 0.5) * CELL) < 1.0 for p in ps if p.role == "kit_wall"))     # on the shared line

    def test_a_buildings_wall_and_way_beside_a_city_room_are_laid(self):
        # S4b B11: the city's margin (nothing drawn beside its walls) never takes a building's kit wall (Angmar's Ceremonial Hall stood with no
        # south wall). S4b B6: a way through a CITY room's kit wall is laid as any other (every side of a city is the bake's)
        table, facts = house_frame()
        facts["h0r1"] = fact("CITY")
        key = "h0r0:east|h0r1:west"
        next(e for e in table["edges"] if e["key"] == key)["kind"] = "drawn"
        framed = laid(table, facts)
        r = framed[0]["result"]
        self.assertEqual(sf.failures(framed), [])
        self.assertNotIn(key, r["interface"])
        self.assertEqual(len([p for p in kit_pieces(framed)[key] if p.role == "kit_door"]), 1)
        for near in ("h0r0:north|", "h0r2:east|"):
            self.assertIn(near, kit_pieces(framed))
            self.assertNotIn(near, r["interface"])
        self.assertNotIn(key, kit_pieces(sf.lay_frames(pw.make_world(facts), table, {key})))

    def test_a_gate_in_a_field_wall_of_a_frame_is_framed_as_the_lands(self):
        # S4b B11: a stone side between two open rooms is the low field wall (side_kits.decide() 'field'); a door through it is framed by the
        # land's code (an entrance row), not left to the rooms
        table, facts = house_frame()
        for rid in facts:
            facts[rid] = fact("FIELD")
        for e in table["edges"]:
            for k in ("kit_a", "kit_b"):
                if k in e:
                    e[k] = tk.stone()
        key = "h0r0:east|h0r1:west"
        framed = laid(table, facts)
        r = framed[0]["result"]
        self.assertEqual(sf.failures(framed), [])
        self.assertIn(key, r["ways"])
        self.assertTrue(r["pieces"].get(key))
        self.assertIn(key, r["entrances"])

    def test_an_open_way_through_a_field_wall_of_a_frame_is_its_gap_in_the_course(self):
        # S4c C2: an open way (nothing of its own on the line) through a stone side between two open rooms is the low field wall's gap, framed as
        # an opening through it (side_compose.open_framed() 'field'), not left to the rooms' kit walls
        table, facts = house_frame(door=False)
        for rid in facts:
            facts[rid] = fact("FIELD")
        for e in table["edges"]:
            for k in ("kit_a", "kit_b"):
                if k in e:
                    e[k] = tk.stone()
        key = "h0r0:east|h0r1:west"
        way = next(e for e in table["edges"] if e["key"] == key)
        way.update(kind="open", closure_a={"kind": "stone", "opening": True}, closure_b={"kind": "stone", "opening": True})
        framed = laid(table, facts)
        r = framed[0]["result"]
        self.assertEqual(sf.failures(framed), [])
        self.assertIn(key, r["ways"])
        self.assertTrue(r["pieces"].get(key))
        self.assertFalse([p for p in r["pieces"][key] if p.role in sk.ROLES])
        self.assertIn(key, r["entrances"])

    def test_seeded_output_is_stable(self):
        table, facts = house_frame(storeys=(0, 1), floors={"h1r1": 0.6})
        self.assertEqual(sp.encode(land_result(), laid(table, facts)), sp.encode(land_result(), laid(table, facts)))


class LandOrFrame(unittest.TestCase):
    """FIX.411: one rule says which rooms the land's side passes lay, the client's (MapLayout.frame_of() is the world's): a room no frame of the
    edge bake's `frames` holds is on the land, where the game draws it (the edge bake's `world`); a frame's room is its frame's, never both."""

    def table(self):
        table, facts = frame_table(n=3, storeys=(0,))
        # "tree": a room of a miniature realised into the world (a space holds it, the world's frame draws it) two cells east of its MMapper cell
        facts.update(land=dict(fact("FIELD"), x=0, y=0), tree=dict(fact("FOREST"), x=3, y=0, z=1))
        table["world"] = {"tree": [4.5, -0.5, 1.0, 1.0, 0]}
        table["edges"] += [closed("land", "north"), closed("tree", "north"), closed("tree", "south")]
        return table, facts

    def land(self, table, facts):
        floors = spaces.land_floors({rid: 10.0 for rid in facts}, table["frames"])
        rooms = {rid: dict(facts[rid], floor=floors[rid]) for rid in floors}
        for rid, row in table["world"].items():
            pw.drawn_at(rooms[rid], row)
        world = pw.make_world(rooms)
        world["plates"] = {}
        return world

    def test_a_room_of_a_space_drawn_in_the_worlds_frame_is_on_the_land_and_a_frames_room_is_not(self):
        table, facts = self.table()
        floors = spaces.land_floors({rid: 10.0 for rid in facts}, table["frames"])
        self.assertIn("tree", floors)
        self.assertIn("land", floors)
        self.assertFalse({rid for rid in floors if rid.startswith("s0r")})

    def test_a_room_a_storey_over_or_under_the_land_is_not_on_it(self):
        table, facts = self.table()
        rows = {"land": {"floor": 10.0, "core": [0, 1, 0, 1]}, "cave": {"floor": 5.4, "storey": -1}, "flet": {"floor": 14.6, "storey": 1}}
        off = spaces.off_land(rows)
        self.assertEqual(off, {"cave", "flet"})
        floors = spaces.land_floors(spaces.drawn_floors(rows), table["frames"], off)
        self.assertEqual(set(floors), {"land"})

    def test_a_storey_0_room_drawn_a_storey_off_its_floor_is_not_on_the_land_but_a_land_room_or_a_small_lift_is(self):
        table, facts = self.table()
        rows = {"land": {"floor": 10.0}, "cellar": {"floor": 10.0, "stand": 5.4}, "loft": {"floor": 10.0, "stand": 14.6},
                "step": {"floor": 10.0, "stand": 11.0}, "own": {"floor": 10.0, "stand": 14.6, "land": True},
                "upper": {"floor": 10.0, "realised_storey": 1}}
        off = spaces.off_land(rows)
        self.assertEqual(off, {"cellar", "loft", "upper"})
        self.assertEqual(spaces.off_storeys(rows), {"cellar": 0, "loft": 0, "upper": 1})
        floors = spaces.land_floors(spaces.drawn_floors(rows), table["frames"], off)
        self.assertEqual(set(floors), {"land", "step", "own"})

    def test_the_plan_before_the_stands_names_the_rooms_off_the_land_from_their_lifts_as_the_stands_do(self):
        levels = {"cellar": {"space": "s", "lift": -4.6, "storey": -1}, "loft": {"space": "s", "lift": 4.6},
                  "step": {"space": "s", "lift": 1.0}, "own": {"space": "s", "lift": 4.6}}
        plan = {"land": {"floor": 10.0}, "cellar": {"floor": 10.0}, "loft": {"floor": 10.0}, "step": {"floor": 10.0},
                "own": {"floor": 10.0, "land": True}}
        stood = {rid: dict(row, stand=spaces.drawn_floors(plan, levels)[rid]) for rid, row in plan.items()}
        self.assertEqual(spaces.off_land(plan, levels), {"cellar", "loft"})
        self.assertEqual(spaces.off_land(plan, levels), spaces.off_land(stood))

    def test_a_room_drawn_off_its_cell_has_its_sides_where_it_is_drawn(self):
        table, facts = self.table()
        world = self.land(table, facts)
        tree = world["rooms"]["tree"]
        self.assertEqual((tree["x"], tree["y"], tree["z"]), (5, 0, 0))
        self.assertEqual(pw.corners_of(tree, "north"), ((5.0, 1.0), (6.0, 1.0)))
        small = pw.drawn_at(dict(fact(), x=3, y=0, z=1), [4.75, -0.25, 0.5, 0.5, 0])
        self.assertEqual((small["x"], small["y"], small["z"]), (5, 0, 0))        # smaller than its cell: its own rectangle too (FEAT.210)
        self.assertEqual(pw.corners_of(small, "north"), ((5.25, 0.75), (5.75, 0.75)))
        self.assertAlmostEqual(small["scale"], 0.5)

    def test_no_edge_is_laid_both_on_the_land_and_in_a_frame(self):
        table, facts = self.table()
        world = self.land(table, facts)
        composed = sc.compose(world, table["edges"])
        on_land = {k for k, r in composed["sides"].items() if "blocker" in r or "entrance" in r or "kit" in r}
        framed = sf.lay_frames(pw.make_world(facts), table)
        in_frames = {k for f in framed for k, ps in f["result"]["pieces"].items() if ps}
        self.assertTrue(on_land and in_frames)
        self.assertFalse(on_land & in_frames)
        self.assertTrue({"tree:north|", "land:north|"} <= on_land)


def level_support(height):
    return sp.Ground(np.full((200, 200), height, np.float32), -50, 50, 100, 100, 2)


class WorldStoreys(unittest.TestCase):
    """FEAT.67 S4 B2: the world's rooms off storey 0 (a cellar, a cave under the land, an attic) have their kit walls laid as a frame's storey,
    in the world's frame at their storey."""

    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def world(self):
        rooms = {"cel": dict(fact("INDOORS"), x=10, y=5, z=-1, floor=3.0), "cel2": dict(fact("INDOORS"), x=11, y=5, z=-1, floor=3.0),
                 "att": dict(fact("INDOORS"), x=20, y=5, z=1, floor=14.0), "land": dict(fact("FIELD"), x=0, y=0, floor=10.0)}
        world = pw.make_world(rooms)
        world.update(aloft=set(), small=set())
        wall = tk.stone("building", "dwarven_hall", roofed=True)
        edges = [dict(closed(r, s), kit_a=wall, side_kit="dwarven_hall", outside_kit="dwarven_hall") for r in ("cel", "cel2", "att")
                 for s in ("north", "south")] + [dict(closed("cel", "east", "cel2", "west"), kit_a=wall, kit_b=wall, side_kit="dwarven_hall")]
        return world, edges, {"cel": -1, "cel2": -1, "att": 1}

    def test_a_room_off_storey_0_has_its_kit_walls_at_its_storey_off_its_level(self):
        world, edges, storeys = self.world()
        framed = sf.world_storeys(world, storeys, edges, level_support(10.0))
        self.assertEqual(sf.failures(framed), [])
        self.assertEqual(sorted((f["frame"], f["storey"]) for f in framed), [("", -1), ("", 1)])
        for f in framed:
            r = f["result"]
            self.assertEqual(sorted(r["kit"]), sorted(e["key"] for e in edges if world["rooms"][e["a"]]["z"] == f["storey"]))
            floor = {-1: 3.0 + sf.LEVEL_HEIGHT, 1: 14.0 - sf.LEVEL_HEIGHT}[f["storey"]]
            for key in r["kit"]:
                self.assertTrue(r["pieces"][key] and all(p.role in sk.ROLES and abs(p.z - floor) < 1.0 for p in r["pieces"][key]), key)
        head, rec = decoded(sp.encode(land_result(), framed))
        self.assertEqual(head["frames"], [""])                  # the world, one frame: its land's tiles at storey 0, its storeys' at theirs
        kit = [head["roles"].index(r) for r in sk.ROLES]
        for t in head["tiles"]:
            roles = rec["role"][t[2]:t[2] + t[3]] & 0x7f        # the role index (FIX.505: CLOSES_BIT above it)
            self.assertEqual(t[4], 0)
            self.assertEqual(t[5] != 0, bool(np.isin(roles, kit).all()))

    def test_a_storey_0_room_drawn_a_storey_off_its_land_has_its_kit_on_its_own_floor_at_storey_0(self):
        world, edges, _ = self.world()
        world["rooms"]["cel"].update(z=0, floor=5.4)
        world["rooms"]["cel2"].update(z=0, floor=5.4)
        heights = {"land": {"floor": 10.0}, "cel": {"floor": 10.0, "stand": 5.4}, "cel2": {"floor": 10.0, "stand": 5.4}}
        framed = sf.world_storeys(world, spaces.off_storeys(heights), [e for e in edges if e["a"] != "att"], level_support(10.0))
        self.assertEqual(sf.failures(framed), [])
        self.assertEqual([(f["frame"], f["storey"]) for f in framed], [("", 0)])
        r = framed[0]["result"]
        self.assertTrue(r["kit"])
        for key in r["kit"]:
            self.assertTrue(r["pieces"][key] and all(p.role in sk.ROLES and abs(p.z - 5.4) < 1.0 and abs(p.z - 10.0) > 2.3
                                                     for p in r["pieces"][key]), key)

    def test_a_storey_0_room_drawn_a_storey_over_its_land_stands_on_the_support_its_walls_up_to_its_floor(self):
        world, edges, _ = self.world()
        world["rooms"]["cel"].update(z=0, floor=14.6)
        world["rooms"]["cel2"].update(z=0, floor=14.6)
        heights = {"land": {"floor": 10.0}, "cel": {"floor": 10.0, "stand": 14.6}, "cel2": {"floor": 10.0, "stand": 14.6}}
        storeys = spaces.off_storeys(heights)
        mine = [e for e in edges if e["a"] != "att"]
        aloft = sf.world_storeys(world, storeys, mine, level_support(100.0))
        framed = sf.world_storeys(world, storeys, mine, level_support(10.0))
        self.assertEqual(sf.failures(framed), [])
        self.assertEqual([(f["frame"], f["storey"]) for f in framed], [("", 0)])
        r, before = framed[0]["result"], aloft[0]["result"]
        self.assertTrue(r["kit"])
        self.assertTrue(any(p.z > 10.0 + SLACK for ps in before["pieces"].values() for p in ps))
        for key, ps in r["pieces"].items():
            self.assertTrue(all(p.z <= 10.0 + SLACK for p in ps), key)
        for key in r["kit"]:
            self.assertEqual(max(round(p.z + p.h, 3) for p in r["pieces"][key]), max(round(p.z + p.h, 3) for p in before["pieces"][key]), key)

    def test_a_storey_0_room_over_a_land_room_stands_on_the_wall_below_and_on_the_support_where_there_is_none(self):
        world, edges, _ = self.world()
        world["rooms"]["cel"].update(z=0, floor=14.6)
        world["rooms"]["low"] = dict(fact("FIELD"), x=10, y=5, z=0, floor=10.0)
        storeys = {"cel": 0}
        mine = [e for e in edges if e["key"] in ("cel:north|", "cel:south|")]
        level = sf.world_storeys(world, storeys, mine, level_support(100.0))[0]["result"]["pieces"]["cel:north|"]
        for height, carried in ((5.0, True), (2.0, False)):
            wall = [copy.copy(p) for p in level]
            for p in wall:
                p.z, p.h = 10.0, height
            framed = sf.world_storeys(world, storeys, mine + [closed("low", "north")], level_support(10.0), laid={"low:north|": wall})
            self.assertEqual(sf.failures(framed), [])
            pieces = framed[0]["result"]["pieces"]
            self.assertTrue(pieces["cel:north|"] and pieces["cel:south|"])
            self.assertEqual(min(p.z for p in pieces["cel:north|"]) > 14.0, carried)
            self.assertTrue(all(p.z <= 10.0 + SLACK for p in pieces["cel:south|"]))

    def test_a_wall_below_carries_only_the_stretch_it_stands_on(self):
        world, edges, _ = self.world()
        rooms = world["rooms"]
        rooms["cel"].update(z=0, floor=14.6)
        rooms["low"] = dict(fact("FIELD"), x=10, y=5, z=0, floor=10.0)
        mine = [e for e in edges if e["key"] == "cel:north|"]
        level = sf.world_storeys(world, {"cel": 0}, mine, level_support(100.0))[0]["result"]["pieces"]["cel:north|"]
        wall = [copy.copy(p) for p in level]
        for p in wall:
            p.z, p.h = 10.0, 5.0
        sides = mine + [closed("low", "north")]
        whole = sf.borne_sides(rooms, {"cel": 0}, sides, {"low:north|": wall})["cel:north|"]
        first = min((p for p in wall if p.role in sk.ROLES), key=lambda p: p.x)
        part = sf.borne_sides(rooms, {"cel": 0}, sides, {"low:north|": [first]})["cel:north|"]
        self.assertLess(sum(b - a for _, a, b in part), sum(b - a for _, a, b in whole))
        for p in wall:
            p.role = "crown"
        self.assertEqual(sf.borne_sides(rooms, {"cel": 0}, sides, {"low:north|": wall}), {})
        floor, land = level_support(14.6), level_support(10.0)
        ground = support.carried(land, floor, part)
        self.assertTrue(np.isin(ground.fine, [land.fine[0, 0], floor.fine[0, 0]]).all())
        self.assertTrue(0.0 < float((ground.fine > 12.0).mean()) < 1.0)

    def test_a_side_two_passes_lay_is_a_doubled_wall(self):
        world, edges, storeys = self.world()
        framed = sf.world_storeys(world, storeys, edges, level_support(10.0))
        land = land_result()
        self.assertEqual(sf.laid_by_two(land, framed), [])
        twice = framed[0]["result"]["kit"][0]
        land["pieces"][twice] = framed[0]["result"]["pieces"][twice]
        self.assertEqual([key for key, _ in sf.laid_by_two(land, framed)], [twice])

    def test_a_small_storey_0_room_drawn_a_storey_over_its_land_stands_on_the_support(self):
        world, edges, _ = self.world()
        world["rooms"]["cel"].update(z=0, floor=14.6)
        world["rooms"]["cel2"] = dict(fact("FIELD"), x=11, y=5, z=0, floor=14.6)
        pw.drawn_at(world["rooms"]["cel2"], [10.75, 4.75, 0.5, 0.5, 0, 0.5])
        heights = {"land": {"floor": 10.0}, "cel": {"floor": 10.0, "stand": 14.6}, "cel2": {"floor": 10.0, "stand": 14.6}}
        storeys = spaces.off_storeys(heights)
        small = ["cel2:north|", "cel2:south|"]
        mine = [e for e in edges if e["a"] == "cel"] + [closed("cel2", s) for s in ("north", "south")]
        aloft = sf.world_storeys(world, storeys, mine, level_support(100.0))
        framed = sf.world_storeys(world, storeys, mine, level_support(10.0))
        self.assertEqual(sf.failures(framed), [])
        self.assertTrue(any(p.z > 10.0 + SLACK for k in small for p in aloft[0]["result"]["pieces"][k]))
        for k in small:
            ps = framed[0]["result"]["pieces"][k]
            self.assertTrue(ps and all(p.z <= 10.0 + SLACK for p in ps), k)

    def test_a_storey_0_room_off_its_land_clears_or_lets_the_land_s_corridors_on_its_layer_and_the_file_holds_one_row(self):
        from bake.side_pieces import way_clear
        world, edges, _ = self.world()
        world["rooms"]["cel"].update(z=0, floor=5.4)
        world["rooms"]["cel2"].update(z=0, floor=5.4)
        heights = {"land": {"floor": 10.0}, "cel": {"floor": 10.0, "stand": 5.4}, "cel2": {"floor": 10.0, "stand": 5.4}}
        storeys, mine = spaces.off_storeys(heights), [e for e in edges if e["a"] != "att"]
        wall = sf.world_storeys(world, storeys, mine, level_support(10.0))[0]["result"]["pieces"]["cel:north|"]
        way = {"key": "land:south|", "cx": sum(p.x for p in wall) / len(wall), "cy": wall[0].y, "ax": 0.0, "ay": 1.0, "hw": 1.0,
               "hl": sp.WAY_HALF_LEN, "u": 0.0, "w": 2.0, "to": "", "h": way_clear.CLEAR_H}
        land = land_result()
        land["way_checks"] = {way["key"]: sp.way_row(way, set())}
        for beside, held in (((), False), ((way,), True)):
            framed = sf.world_storeys(world, storeys, mine, level_support(10.0), beside=beside)
            self.assertEqual(sf.failures(framed), [])
            keys, ps, c = sp.flat(framed[0]["result"])
            hits = way_clear.corridor_hits(c["x"], c["y"], c["wr"], c["h"], c["z"], way_clear.ANY_GROUND, way["cx"], way["cy"], way["ax"], way["ay"],
                                           way["hw"], way["hl"], way["h"])
            standing = {keys[c["edge"][i]] for i in hits if ps[i].role not in sp.NONBLOCK_ROLES}
            rows = [r for r in sf.ways_doc(land, framed)["ways"] if r[0] == way["key"]]
            self.assertEqual(len(rows), 1)
            self.assertEqual(rows[0][1:4], [0, 0, 0])
            self.assertEqual(standing <= set(rows[0][-1]), held, (standing, rows))
            self.assertTrue(standing or held)

    def test_a_tree_room_lays_its_canopy_at_its_storey_and_a_side_taken_lays_none_a_small_room_at_its_scale(self):
        world, edges, storeys = self.world()
        world["rooms"]["att"] = dict(fact("FOREST"), x=20, y=5, z=1, floor=14.0)
        world.update(aloft={"att"})
        edges = [e for e in edges if e["a"] != "att"] + [closed("att", s) for s in ("north", "south")]
        pw.drawn_at(world["rooms"]["cel2"], [10.75, 4.75, 0.5, 0.5, -1, 0.5])
        framed = sf.world_storeys(world, storeys, edges, level_support(10.0), taken={"cel:north|"})
        laid = {k: ps for f in framed for k, ps in f["result"]["pieces"].items() if ps}
        self.assertEqual(set(laid), {"cel:south|", "cel:east|cel2:west", "cel2:north|", "cel2:south|", "att:north|", "att:south|"})
        st1 = next(f["result"] for f in framed if f["storey"] == 1)
        self.assertEqual(sorted(st1["course"]), ["att:north|", "att:south|"])
        self.assertTrue(all(p.mesh in ("crown", "limb") for k in ("att:north|", "att:south|") for p in st1["pieces"][k]))
        full = max(p.h for p in laid["cel:south|"])
        self.assertTrue(all(p.h <= 0.5 * full + 0.2 for k in ("cel2:north|", "cel2:south|") for p in laid[k]))
        self.assertEqual(sf.failures(framed), [])

    def test_a_side_without_kit_facts_off_storey_0_is_laid_as_the_land_s_course(self):
        """S4 B3: a world room off storey 0 whose side has no kit facts (a dip in the valley, a pool below the land) gets the land's course at its
        storey, under its own face key; one room, one drawer."""
        world, edges, storeys = self.world()
        plain = [closed("dip", s) for s in ("north", "east")]
        world["rooms"]["dip"] = dict(fact("FIELD"), x=30, y=5, z=-1, floor=3.0)
        framed = sf.world_storeys(world, dict(storeys, dip=-1), edges + plain, level_support(10.0))
        self.assertEqual(sf.failures(framed), [])
        result = next(f["result"] for f in framed if f["storey"] == -1)
        self.assertEqual(sorted(result["course"]), ["dip:east|", "dip:north|"])
        for key in result["course"]:
            self.assertTrue(result["pieces"].get(key), key)
        listing = sf.listing_of(dict(land_result(), held={}, why={}), framed, plain, {"sides": {}})
        self.assertFalse(listing.get("local_space") or listing.get("unlisted"))

    def test_a_side_a_palisade_ring_stands_on_is_listed_as_the_ring(self):
        table, _ = frame_table(n=2, storeys=(0,), walls={"s0r0": "r---"})
        table["edges"].append(closed("s0r0", "west"))
        self.assertEqual(sf.ringed_sides(table), {"s0r0:west|"})


if __name__ == "__main__":
    unittest.main()


def way_frame(models=()):
    """A frame of three forest rooms in a row (`frame_table()`) with a way through the hedge between s0r0 and s0r1 (S3.4 D1); `models` the faces a
    way-in model of the frame stands on (FrameGeometry.models_of())."""
    table, facts = frame_table(n=3, storeys=(0,))
    hedge = {"kind": "hedge", "opening": True, "door": False}
    table["edges"].append({"a": "s0r0", "b": "s0r1", "dir_a": "east", "dir_b": "west", "kind": "opening", "key": "s0r0:east|s0r1:west",
                           "way_kind": "gap", "passage": "level", "exit_a": True, "exit_b": True, "closure_a": hedge, "closure_b": hedge})
    table["frames"][FRAME]["models"] = list(models)
    return table, facts


def plank_frame(secret=False):
    """A house frame of one room (h0r0) entered from the world's room `w` through its east side, a hand's plank door (`door_leaves`, the edge
    bake's door `leaf`, FIX.133) in the house's dressed wall."""
    table, facts = house_frame(n=1)
    table["edges"].append({"a": "w", "b": "h0r0", "dir_a": "west", "dir_b": "east", "kind": "drawn", "key": "w:west|h0r0:east", "way_kind": "portal",
                           "exit_a": True, "exit_b": True, "kit_b": tk.stone("building", roofed=True), "discovery": {"secret": secret},
                           "door": {"family": "wall", "flags": [], "secret": secret, "size": 1.0, "leaf_said": "plank"},
                           "doorway": {"family": "worked", "file": "", "kit": "", "piece": ""}})
    table["edges"] = [e for e in table["edges"] if e["key"] != "h0r0:east|"]
    return table, facts


class Ways(unittest.TestCase):
    """Ways in a frame (S3.4 D1): framed by the land's code with an `entrances` row in the room's own units, none under the frame's way-in models,
    and a plank door's plain wall on the frame room's own face."""

    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def test_a_way_through_a_frames_course_is_framed_and_its_entrance_lies_on_the_rooms_side(self):
        table, facts = way_frame()
        framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        key = "s0r0:east|s0r1:west"
        r = framed[0]["result"]
        self.assertIn(key, r["ways"])
        self.assertTrue(r["pieces"].get(key))
        head, rec = decoded(sp.encode(land_result(), framed))
        for k, (along, width, kind, mesh, _look) in head["entrances"].items():
            room, side = k.split("|")[0].split(":")
            row = table["frames"][FRAME]["rooms"].get(room)
            if row is None:
                continue
            length = (row[3] if side in ("east", "west") else row[2]) * CELL
            self.assertLessEqual(abs(along) + width / 2.0, length / 2.0 + 1e-6, k)      # in the room's own units: the gap on its side
        frame = head["frames"].index(FRAME)
        index = head["edges"].index(key)
        tiles = [t for t in head["tiles"] if t[4] == frame]
        self.assertTrue(any(index in set(rec["edge"][t[2]:t[2] + t[3]].tolist()) for t in tiles))

    def test_no_frame_or_doorway_of_the_bakes_under_a_way_in_model_of_the_frame(self):
        key = "s0r0:east|s0r1:west"
        head, _ = decoded(sp.encode(land_result(), laid(*way_frame(models=["s0r0:east"]))))
        self.assertEqual(head["entrances"][key][2], "model")
        table, facts = house_frame()
        table["frames"][HOUSE]["models"] = ["h0r1:west"]
        framed = laid(table, facts)
        door = "h0r0:east|h0r1:west"
        self.assertFalse([p for p in kit_pieces(framed).get(door, ()) if p.role in ("kit_door", "kit_mouth")])
        head, _ = decoded(sp.encode(land_result(), framed))
        self.assertEqual(head["entrances"][door][2:4], ["model", ""])

    def test_a_plank_door_out_of_the_frame_is_a_plain_wall_of_the_kits_stone_round_its_gap(self):
        table, facts = plank_frame()
        framed = laid(table, facts)
        key = sf.face_key("h0r0", "east")
        ps = framed[0]["result"]["pieces"][key]
        self.assertTrue(ps and all(p.role == sk.PLAIN and p.mesh.endswith(":" + sk.BOX) for p in ps))
        line = (200 + 0.5) * CELL
        middle = 80 * CELL
        for p in ps:
            self.assertAlmostEqual(p.x, line, delta=0.01)                       # on the room's own side line
            self.assertLessEqual(p.z + p.h, sf.PLANK_WALL[1] + 1e-6)
            if p.z < sf.PLANK_OVER - 1e-6:                                       # nothing stands in the gap under its head
                self.assertGreaterEqual(abs(p.y - middle) - p.ar, sf.PLANK_GAP - 1e-6)
        head, _ = decoded(sp.encode(land_result(), framed))
        self.assertIn(key, head["edges"])
        self.assertNotIn("w:west|h0r0:east", head["edges"])                     # the world's face is not this frame's
        self.assertEqual(head["entrances"][key][2:4], ["door", ""])
        look = head["entrances"][key][4]                                         # FEAT.217: set flush, the leaf filling the plain wall's gap
        self.assertEqual((look["frame"], look["opening"]), ("flush", [round(2.0 * sf.PLANK_GAP, 3), round(sf.PLANK_OVER, 3)]))
        facts_of = head["kits"]["meshes"][ps[0].mesh]
        self.assertTrue(facts_of[sk.BOX] and facts_of["depth"] == sf.PLANK_WALL[0])
        self.assertNotIn(key, laid(*plank_frame(secret=True))[0]["result"]["pieces"])     # a secret is never framed (D4)

    def test_a_plank_doors_wall_wears_its_faces_kit_and_a_face_with_none_stops_the_bake(self):
        """FIX.793 T2: the plain wall round a plank door is the face's kit's wall file (side_kits.file_of(), the one resolver), never a default
        pack; a worked face with no kit, no look and no stated dungeon stops the bake with its edge named, as file_of() does."""
        table, facts = plank_frame()
        kit = next(k for k, row in tk.KIT_TABLE.items() if row.get("base") == "worked" and (row.get("files") or {}).get("wall"))
        table["edges"][-1]["kit_b"] = tk.stone("building", kit=kit, roofed=True)
        ps = laid(table, facts)[0]["result"]["pieces"][sf.face_key("h0r0", "east")]
        self.assertEqual({p.mesh for p in ps}, {sk.mesh_name(wall_kits.kit_file(tk.KIT_TABLE[kit]["files"]["wall"])) + ":" + sk.BOX})
        table, facts = plank_frame()
        bare = tk.stone("building", roofed=True)
        bare.pop("walls")
        bare.pop("pack")        # no stated dungeon: no pack either (KitFace.face_pack())
        table["edges"][-1]["kit_b"] = bare
        with self.assertRaises(sk.NoKit):
            laid(table, facts)


def ring_frame():
    """A palisaded settlement's frame of three forest rooms in a row (`frame_table()`): every side that looks out of it lettered the ring's
    (FrameGeometry.rings_of()), its front way coming in on the middle room's north side; its ring row names the gate's side and model."""
    table, facts = frame_table(n=3, storeys=(0,), walls={"s0r0": "rr-r", "s0r1": "---r", "s0r2": "-rrr"})
    table["edges"] = [e for e in table["edges"] if e["key"] != "s0r1:north|"] + [closed("s0r0", "west"), closed("s0r2", "east"),
                      {"key": "s0r1:north|", "a": "s0r1", "dir_a": "north", "kind": "opening", "exit_a": True}]
    key = "ring:%s/s0r1#0" % FRAME
    table["frames"][FRAME]["rings"] = [{"storey": 0, "rect": [99.0, 49.0, 4.0, 2.0], "gate": "north", "at": [101.0, 50.0], "key": key, "floor": 0.0,
                                         "gate_model": {"path": "props/meshy-next/Dunland_Palisade_Gate", "width": 5.9, "height": 3.2, "depth": 1.36}}]
    return table, facts, key


class LongWays(unittest.TestCase):
    def test_a_long_ways_void_face_is_a_way_with_its_kits_doorway(self):
        # the sides block (2026-11-11): a void side whose exit leads to a room not across it, its kit wall in the exit's own way, is laid as a way
        # through that wall: kit_edge() lays a kit way only with a doorway, which the edge bake decides for a void way as for any (w7a:
        # KitFace.annotate(), its arch KitFace.way_piece()'s); void_way() makes none up
        face = {"built": True, "cause": "cave", "family": "natural", "kit": ""}
        doorway = {"piece": "gate", "file": "wallkits/t/gate", "family": "worked", "kit": "t", "arch": "wallkits/t/gate"}
        e = {"key": "v:north|", "a": "v", "dir_a": "north", "kind": "void", "exit_a": True, "kit_a": face, "side_kit": "", "doorway": doorway}
        way = sc.void_way(e)
        self.assertEqual(way["kind"], "opening")
        self.assertEqual(way["doorway"], doorway)
        self.assertNotIn("doorway", sc.void_way({k: v for k, v in e.items() if k != "doorway"}))
        self.assertEqual(sc.void_way(dict(e, exit_a=False))["kind"], "void")          # a void with no exit stays the face's closure


class RailsOnACourseWall(unittest.TestCase):
    def test_only_an_upper_storeys_rail_below_the_top_of_a_walkless_wall_is_not_laid(self):
        table, facts = frame_table(n=2, storeys=(0, 1, 2))
        for e in table["edges"]:
            e["kit_a"] = dict(tk.stone("building", "dwarven_hall"), low=1.6)
        world = pw.make_world(facts)
        world["ring_courses"] = {FRAME: [{"open": True, "parts": [{"kind": "stone", "points": [[99.5, 50.5], [101.5, 50.5]], "reason": "the city wall",
                                                                    "assembly": "harlond"}]}]}
        world["gate_assemblies"] = gate_assembly.read(sk.box)
        framed = sf.lay_frames(world, table)
        self.assertEqual(sf.failures(framed), [])
        pieces, held = kit_pieces(framed), {k: v for f in framed for k, v in f["result"]["held"].items()}
        for key in ("s1r0:north|", "s1r1:north|"):
            self.assertNotIn(key, pieces)
            self.assertEqual(held[key], sf.COURSE_WALL)
        for key in ("s1r0:south|", "s1r1:south|", "s0r0:north|", "s0r0:south|", "s2r0:north|", "s2r1:north|"):
            self.assertIn(key, pieces)


class RingsAndTrees(unittest.TestCase):
    """A palisaded settlement's ring and a tree room's canopy in a frame (S3.4 D2b): the bake lays them, so SideDraw is their one drawer."""

    def test_a_ring_is_a_palisade_along_the_settlements_outline_with_its_gate_where_the_way_comes_in(self):
        # FIX.535 (the user, 2026-11-15: "replace with new solution everywhere. This should be a system"): the ring is the town's one ring
        # (bake/side_pieces/city_ring.py), along the outline's lettered sides, no rectangle round the rooms
        from bake.side_pieces import city_ring
        table, facts, _ = ring_frame()
        framed = laid(table, facts)
        pieces = framed[0]["result"]["pieces"]
        run = sk.mesh_name(city_ring.MODULE[city_ring.PALISADE][0])
        lettered = ["s0r0:west|", "s0r0:north|", "s0r0:south|", "s0r1:south|", "s0r2:north|", "s0r2:east|", "s0r2:south|"]
        for side in lettered:                                                   # the palisade is each lettered side's own pieces, and nothing else stands there
            self.assertTrue(pieces.get(side), side)
            self.assertEqual({p.mesh for p in pieces[side]}, {run}, side)
        gate_key = city_ring.ring_key("s0r1")
        gates = [p for p in pieces[gate_key] if p.role == "kit_door"]
        self.assertEqual([p.mesh for p in gates], [sk.mesh_name("props/meshy-next/Dunland_Palisade_Gate")])     # the settlement's own gate, once
        gate = gates[0]
        south = [p for p in pieces["s0r1:south|"]]
        self.assertAlmostEqual(gate.x, sum(p.x for p in south) / len(south), delta=2.5)        # at the room the front way comes into (the model's origin lies off its box's middle)
        north = pieces["s0r0:north|"]
        self.assertAlmostEqual(gate.y, north[0].y, delta=0.8)                                  # on the ring's line north of the rooms
        self.assertAlmostEqual(north[0].y - max(p.y for p in south), CELL + 2.0 * city_ring.OUT, delta=0.5)     # OUT out of the outline either side
        for p in [q for q in pieces[gate_key] if q.role != "kit_door"] + north + pieces["s0r2:north|"]:        # none in the gate's way
            self.assertGreaterEqual(abs(p.x - gate.x) + 1e-6, 5.9 / 2.0 + p.wr - 0.3, (p.x, p.wr))
        head, _ = decoded(sp.encode(land_result(), framed))
        self.assertIn(gate_key, head["edges"])
        self.assertEqual(head["ring"]["s0r1:north|"][:5], ["palisade", "", 1, 1, FRAME])
        self.assertEqual(head["kits"]["meshes"][gate.mesh]["own"], [1.0, 1.0, 1.0])

    def test_a_side_that_faces_a_crowns_cell_stays_held_in_a_frame(self):
        table, facts = frame_table(n=3, storeys=(0,), walls={"s0r1": "aaaa"}, floors={"s0r1": 6.0})
        with unittest.mock.patch.object(sf.crown_cells, "faced", return_value={"s0r1:north|"}):
            framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        r = framed[0]["result"]
        self.assertEqual(r["held"]["s0r1:north|"], "crown")
        self.assertFalse(r["pieces"].get("s0r1:north|"))
        self.assertTrue(r["pieces"].get("s0r1:south|"))

    def test_a_flet_the_citys_kit_draws_is_held_and_only_that_one(self):
        table, facts = frame_table(n=3, storeys=(0,), walls={"s0r1": "aaaa"}, floors={"s0r1": 6.0})
        with unittest.mock.patch.object(sf.aloft_tree, "kit_flets", return_value=frozenset({"s0r1"})):
            framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        r = framed[0]["result"]
        for side in ("north", "south"):
            self.assertFalse(r["pieces"].get("s0r1:%s|" % side), side)
            self.assertEqual(r["held"]["s0r1:%s|" % side], "flet")
        self.assertNotIn("flet", {why for key, why in r["held"].items() if "s0r1" not in key})
        with unittest.mock.patch.object(sf.side_canopy, "lay", return_value=[]):
            bare = laid(table, facts)
        self.assertIn("s0r1:north|", {row[3] for row in sf.failures(bare)})

    def test_a_frames_tree_room_has_its_canopy_at_its_platform(self):
        table, facts = frame_table(n=3, storeys=(0,), walls={"s0r1": "aaaa"}, floors={"s0r1": 6.0})
        framed = laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        r = framed[0]["result"]
        for side in ("north", "south"):
            ps = r["pieces"].get("s0r1:%s|" % side)
            self.assertTrue(ps, side)
            self.assertEqual({p.kind for p in ps}, {"canopy"})
            self.assertEqual({p.mesh for p in ps}, {"crown", "limb"})
            self.assertTrue(all(p.z >= 6.0 for p in ps))                       # up at the platform, not on the ground under it
        self.assertFalse({p.kind for p in r["pieces"].get("s0r0:north|", ())} & {"canopy"})
