"""Ways between two frames (bake/side_pieces/side_portals.py, FEAT.67 S4c C1) over a synthetic house entered from the world: rules any correct map satisfies.
Each face of such a way stands in its own frame, so each is laid there, keyed by that face alone, and nothing is keyed by the pair. So is a way
between two storeys of one frame and a long way through one kit face (S4c C2); an open way through a field wall or across a face's course is
framed as any way (side_compose.open_framed()).

    python3 -m unittest tests.test_side_portals
"""
import json
import os
import tempfile
import unittest

import numpy as np

from bake.coarse_plan import plan_world as pw
from bake.room_rules.side_records import split_way
from bake.shared import code_ran
from bake.shared.grid import CELL_UNITS as CELL
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_frames as sf
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_frame as sfr
from bake.side_pieces import side_portals as portals
from tests import way_windows  # noqa: E402,F401  (FIX.793 S3: the fixtures state their windows)
from tests import test_side_frames as tf
from tests import test_side_kits as tk

PAIR = "w:west|h0r0:east"


def entered(secret=False, models=(), world_terrain="FIELD", scale=1.0, hidden_from=None, leaf="slab"):
    """tf.house_frame()'s one-room house h0r0 (a space of its own) entered from the world's field room `w` through the house's east wall: a Portal's
    way in with a door, the house's face dressed in the dwarven kit, the field's face with no kit facts. `hidden_from` "a" or "b": the door is HIDDEN
    on that face's exit only (the edge bake's `secret_a`/`secret_b` and each face's own door look, FIX.434). `leaf` the door's leaf (a slab: a piece
    of the wall, under which a secret's wall runs whole; FIX.512)."""
    table, facts = tf.house_frame(n=1, scale={"h0r0": scale})
    table["edges"] = [e for e in table["edges"] if e["key"] != "h0r0:east|"]
    discovery = {"secret": secret}
    if hidden_from:
        secret = True
        discovery = {"secret": True, "hidden": True, "secret_a": hidden_from == "a", "secret_b": hidden_from == "b"}
        table["doors"] = {face: {"family": "", "flags": ["HIDDEN"], "secret": hidden_from == k, "size": 1.0, "names": ["", ""], "leaf": leaf,
                                 "material": "stone", "found_leaf": "stonedoor" if hidden_from == k else ""}
                          for k, face in (("a", "w:west"), ("b", "h0r0:east"))}
    table["edges"].append({"a": "w", "b": "h0r0", "dir_a": "west", "dir_b": "east", "kind": "drawn", "key": PAIR, "way_kind": "portal",
                           "kind_by": "a Portal's way in", "exit_a": True, "exit_b": True, "discovery": discovery,
                           "closure_a": {"kind": "hedge", "opening": True, "door": True}, "closure_b": {"kind": "stone", "opening": True, "door": True},
                           "kit_b": tk.stone("building", "dwarven_hall", roofed=True), "side_kit": "dwarven_hall",
                           "door": {"family": "", "flags": [], "secret": secret, "size": 1.0, "names": ["", ""], "leaf": leaf},
                           "doorway": {"family": "worked", "file": "house_parts/dwarven/gate", "kit": "dwarven_hall", "piece": "gate"}})
    table["frames"][tf.HOUSE]["models"] = list(models)
    world = pw.make_world({"w": dict(tf.fact(world_terrain), x=0, y=0, floor=10.0)})
    world["plates"] = {"h0r0": dict(facts["h0r0"])}
    return table, facts, world


def land_pass(world, edges):
    composed = sc.compose(world, edges)
    doc = {"sides": composed["sides"], "runs": composed["runs"]}
    ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
    return sp.verify(sp.run(world, edges, doc, ground), world, edges, doc, ground)


class Split(unittest.TestCase):
    def test_a_way_between_two_frames_is_a_way_of_each_face_with_that_faces_facts(self):
        table, _, world = entered()
        out = {e["key"]: e for e in portals.split(world, table)}
        self.assertNotIn(PAIR, out)
        w, h = out[portals.face_key("w", "west")], out[portals.face_key("h0r0", "east")]
        self.assertEqual((w["a"], w["dir_a"], w["across"], w["edge"]), ("w", "west", "h0r0", PAIR))
        self.assertEqual((h["a"], h["dir_a"], h["across"], h["edge"]), ("h0r0", "east", "w", PAIR))
        self.assertNotIn("kit_a", w)                      # the field's face has no kit facts; the house's face its own
        self.assertEqual(h["kit_a"]["kit"], "dwarven_hall")
        self.assertEqual((w["closure_a"]["kind"], h["closure_a"]["kind"]), ("hedge", "stone"))
        self.assertTrue(all("b" not in e and not any(k.endswith("_b") for k in e) for e in (w, h)))
        self.assertEqual(sf.face_key("w", "west"), portals.face_key("w", "west"))

    def test_a_way_in_one_frame_and_a_way_up_are_kept_whole_a_small_rooms_and_a_citys_split_as_any(self):
        table, _, world = entered()
        table["edges"].append({"a": "w", "b": "v", "dir_a": "up", "dir_b": "down", "kind": "drawn", "key": "w:up|v:down"})
        keys = {e["key"] for e in portals.split(world, table)}
        self.assertTrue({"h0r0:north|", "h0r0:west|", "w:up|v:down"} <= keys)
        small, _, sworld = entered(scale=0.5)
        self.assertNotIn(PAIR, {e["key"] for e in portals.split(sworld, small)})     # FEAT.210 step 2: each face in its frame, a small room's at its scale
        city, _, cworld = entered(world_terrain="CITY")
        self.assertNotIn(PAIR, {e["key"] for e in portals.split(cworld, city)})      # a city's entrance from the land: each face in its frame (the hunt of 2026-12-09)


    def test_an_open_way_a_storey_apart_stands_on_the_part_of_the_side_both_rooms_share(self):
        rows = {"low": [0, 0, 1, 1, 0, 0.0], "up": [-1, 1, 2, 1, 1, 12.0]}
        e = {"a": "low", "b": "up", "dir_a": "north", "dir_b": "south", "kind": "drawn", "key": "low:north|up:south", "way_kind": "open",
             "exit_a": True, "exit_b": True, "kit_a": tk.stone("building", "worked"), "kit_b": tk.stone("building", "worked")}
        world = pw.make_world({})
        out = portals.split(world, {"edges": [e], "frames": {"space:x": {"rooms": rows}}})
        up = next(x for x in out if x["a"] == "up")
        shared_part = pw.stretch_of({r: {"rect": portals.lattice_rect(rows[r])} for r in rows}, e)
        self.assertEqual(up["stretch"], shared_part)
        here = {r: {"rect": portals.lattice_rect(rows[r])} for r in ("up",)}
        rest = [x for x in sf.rests(here, {"up": here["up"]["rect"]}, [up]) if x["dir_a"] == "south"]
        self.assertEqual(len(rest), 1)
        self.assertEqual(sorted(p[0] for p in rest[0]["stretch"]), [-0.5, 0.5])

    def test_a_way_into_a_small_room_drawn_inside_this_rooms_cell_lays_only_the_small_rooms_face(self):
        def split(row):
            world = pw.make_world({"yard": dict(tf.fact("FIELD"), x=0, y=0, floor=10.0), "inn": dict(tf.fact("INDOORS"), x=0, y=0, floor=10.0)})
            pw.drawn_at(world["rooms"]["inn"], row)
            e = {"a": "yard", "b": "inn", "dir_a": "south", "dir_b": "north", "kind": "drawn", "key": "yard:south|inn:north", "way_kind": "portal",
                 "exit_a": True, "exit_b": True, "kit_b": tk.stone("building", "worked", roofed=True)}
            return {x["key"] for x in portals.split(world, {"edges": [e], "world": {"inn": row}})}
        inside = split([-0.25, -0.25, 0.5, 0.5, 0, 0.5])            # FEAT.210: the inn in the yard's own cell: its wall's doorway, open ground between
        self.assertIn(portals.face_key("inn", "north"), inside)
        self.assertNotIn(portals.face_key("yard", "south"), inside)
        beyond = split([-0.25, -1.25, 0.5, 0.5, 0, 0.5])            # the inn in the cell across: the yard's own side is its course with the gap
        self.assertTrue({portals.face_key("inn", "north"), portals.face_key("yard", "south")} <= beyond)


class EachFaceInItsFrame(unittest.TestCase):
    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def laid(self, **kw):
        table, facts, world = entered(**kw)
        edges = portals.split(world, table)
        land = land_pass(world, edges)
        framed = sf.lay_frames(pw.make_world(facts), table, edges=edges)
        return land, framed

    def test_each_face_is_laid_once_in_its_own_frame_and_nothing_by_the_pair(self):
        land, framed = self.laid()
        self.assertEqual((sp.failed(land), sf.failures(framed)), (0, []))
        where = {}
        for name, r in [("land", land)] + [(f["frame"], f["result"]) for f in framed]:
            for k, ps in r["pieces"].items():
                if ps:
                    where.setdefault(k, []).append(name)
        self.assertEqual(where.get(portals.face_key("w", "west")), ["land"])
        self.assertEqual(where.get(portals.face_key("h0r0", "east")), [tf.HOUSE])
        self.assertNotIn(PAIR, where)
        head, _ = tf.decoded(sp.encode(land, framed))
        self.assertNotIn(PAIR, head["edges"])

    def test_the_houses_face_is_its_kit_wall_with_its_doorway_and_the_leafs_entrance(self):
        _, framed = self.laid()
        key = portals.face_key("h0r0", "east")
        r = framed[0]["result"]
        ps = r["pieces"][key]
        self.assertTrue(all(p.role in sk.ROLES for p in ps))
        self.assertEqual(len([p for p in ps if p.role == "kit_door"]), 1)
        self.assertIn(key, r["entrances"])
        line = (200 + 0.5) * CELL
        self.assertTrue(all(abs(p.x - line) < 1.0 for p in ps if p.role == "kit_wall"))     # on the house room's own side line, in its frame

    def test_the_fields_face_is_its_hedge_with_the_doors_gap_on_field_gate_posts(self):
        # S4c C3 (FEAT.144's answer): the door's leaf hangs on two field-gate posts set in the hedge; never a lintel (D5 answers 1, 6)
        land, _ = self.laid()
        key = portals.face_key("w", "west")
        ps = land["pieces"][key]
        self.assertTrue([p for p in ps if p.role == "enclosure"])
        posts = [sfr.over_ground(p) for p in ps if p.role == "frame"]
        course = sfr.top_beside([p for p in ps if sfr.stands_in_course(p)], *sp.entrance_gap(land["geos"][key], land["sides"][key]))
        self.assertEqual([round(top, 6) for top in posts], [round(course, 6)] * 2)
        self.assertFalse([p for p in ps if p.role == "lintel"])
        self.assertEqual(land["entrances"][key][2], "gap")

    def test_a_secret_keeps_its_doorway_and_a_way_in_model_keeps_its_own_frame(self):
        _, framed = self.laid(secret=True)          # FIX.793 S3: no wall runs whole over a secret, a slab's too; the game draws its cover
        ps = framed[0]["result"]["pieces"][portals.face_key("h0r0", "east")]
        self.assertEqual(len([p for p in ps if p.role == "kit_door"]), 1)
        _, framed = self.laid(secret=True, leaf="kit")          # FIX.512: a door leaf hangs in the kit's doorway, secret or not
        ps = framed[0]["result"]["pieces"][portals.face_key("h0r0", "east")]
        self.assertEqual(len([p for p in ps if p.role == "kit_door"]), 1)
        _, framed = self.laid(models=["h0r0:east"])
        key = portals.face_key("h0r0", "east")
        self.assertFalse([p for p in framed[0]["result"]["pieces"][key] if p.role in ("kit_door", "kit_mouth")])
        head, _ = tf.decoded(sp.encode(self.laid()[0], framed))
        self.assertEqual(head["entrances"][key][2], "model")

    def test_a_door_hidden_from_one_face_keeps_its_doorway_on_both_faces(self):
        # FIX.434, D4: a face whose own exit is not HIDDEN is never a secret's whole wall. 11594 (the river) south is DOOR + HIDDEN, 11601
        # (the warehouse inside) north DOOR alone: from inside the iron gates stand in plain view, a doorway with its entrance row.
        key = portals.face_key("h0r0", "east")
        for hidden_from, open_inside in (("a", True), ("b", False)):
            table, _, world = entered(hidden_from=hidden_from)
            faces = {e["key"]: e for e in portals.split(world, table)}
            self.assertEqual(bool(faces[key]["discovery"]["secret"]), not open_inside)
            self.assertEqual(faces[key]["door"], table["doors"]["h0r0:east"])          # the face's own look, not face a's
            _, framed = self.laid(hidden_from=hidden_from)
            r = framed[0]["result"]
            self.assertEqual(len([p for p in r["pieces"][key] if p.role == "kit_door"]), 1, hidden_from)     # FIX.793 S3: a way either way
            self.assertIn(key, r["entrances"], hidden_from)
            _, framed = self.laid(hidden_from=hidden_from, leaf="kit")       # FIX.512: under a door leaf the doorway stands either way
            r = framed[0]["result"]
            self.assertEqual(len([p for p in r["pieces"][key] if p.role == "kit_door"]), 1, hidden_from)
            self.assertIn(key, r["entrances"], hidden_from)

    def test_a_side_laid_by_its_pair_hidden_from_one_face_is_the_seen_faces_doorway_naming_the_hidden_face(self):
        # FIX.434, D4: two rooms of one frame, the door between them HIDDEN from h0r0 only. The side is laid once (the pair's key): the doorway
        # and the entrance row the seen face hangs its leaf in, never a secret's whole wall; the row names each face's secrecy, so the client
        # shows the cover toward h0r0 until found. Hidden from both faces it stays the whole wall with no row under a slab of the wall; under a
        # door leaf it is the doorway with its row (FIX.512: "there is both wall and door").
        key = "h0r0:east|h0r1:west"
        for hidden, leaf in (((True, False), "slab"), ((True, True), "slab"), ((True, True), "kit")):
            table, facts = tf.house_frame(n=2)
            looks = {face: {"family": "", "flags": ["HIDDEN"] if h else [], "secret": h, "size": 1.0, "names": ["", ""], "leaf": leaf,
                            "material": "timber", "cover": "", "found_leaf": "stonedoor" if h else "", "found_material": "stone" if h else ""}
                     for face, h in zip(("h0r0:east", "h0r1:west"), hidden)}
            table["doors"] = looks
            e = next(x for x in table["edges"] if x["key"] == key)
            e.update(discovery={"secret": True, "hidden": True, "secret_a": hidden[0], "secret_b": hidden[1]}, door=dict(looks["h0r0:east"]))
            world = pw.make_world(facts)
            framed = sf.lay_frames(world, table, edges=portals.split(world, table))
            r = framed[0]["result"]
            one = hidden == (True, False)
            framed_way = True           # FIX.793 S3: a way under any leaf, hidden from one face or both (the game draws the cover)
            self.assertEqual(len([p for p in r["pieces"][key] if p.role == "kit_door"]), 1 if framed_way else 0, hidden)
            self.assertEqual(key in r["entrances"], framed_way, hidden)
            if one:
                head, _ = tf.decoded(sp.encode(tf.land_result(), framed))
                faces = head["entrances"][key][4]["secret_faces"]
                self.assertEqual(faces["h0r0:east"], {"room": "h0r0", "secret": True, "cover": "dwarven_hall", "found_leaf": "stonedoor", "found_material": "stone"})
                self.assertFalse(faces["h0r1:west"]["secret"])

    def test_a_door_hidden_from_one_face_whose_seen_face_holds_no_door_is_a_secret_of_both_faces(self):
        # FIX.632 (the user's log: "the door on side 3 of room 17342 has no baked leaf"): 17342 south is a HIDDEN DOOR "river" to no mapped
        # room; 3284 north comes in through an open ford with no door. The seen face has no record for the client to hang, so the way is no
        # door hidden from one face only: no secret_faces, its own discovery kept.
        e = {"key": "a:north|b:south", "a": "a", "b": "b", "dir_a": "north", "dir_b": "south",
             "discovery": {"secret": True, "hidden": True, "secret_a": False, "secret_b": True}}
        self.assertIs(portals.shared(e, {"b:south": {"leaf": "thicket"}}), e)
        seen = portals.shared(e, {"b:south": {"leaf": "thicket"}, "a:north": {"leaf": "plank"}})
        self.assertIn("secret_faces", seen)
        self.assertFalse(seen["discovery"]["secret"])

    def test_an_open_rooms_stone_face_across_a_buildings_wall_is_that_wall_in_a_frame(self):
        """The pair's verdict (side_kits.decide()): in a frame, a stone side between an open room and a building is the building's room-high wall,
        not the low field wall, though the two faces stand in two frames; under a way-in model the model is the front. (On the world's land a
        way in through such a side is the building's front too, FEAT.211: tests/test_side_kits.py WayIn.)"""
        table, facts, world = entered()
        pair = next(e for e in table["edges"] if e["key"] == PAIR)
        pair["kit_a"], pair["kit_b"] = tk.stone("building", "dwarven_hall", roofed=True), tk.stone()     # the house's face now the open room's
        edges = portals.split(world, table)
        ps = sf.lay_frames(pw.make_world(facts), table, edges=edges)[0]["result"]["pieces"][portals.face_key("h0r0", "east")]
        self.assertEqual(len([p for p in ps if p.role == "kit_door"]), 1)
        self.assertTrue(all(p.role in sk.ROLES for p in ps))
        one = {"a": "w", "key": "w:west|", "kit_across": tk.stone("building")}
        framed = dict(world, framed=True)
        self.assertEqual(sk.across_of(framed, one), one["kit_across"])
        self.assertIsNone(sk.across_of(framed, dict(one, b="h0r0")))                       # a pair is judged as a pair
        self.assertIsNone(sk.across_of(dict(framed, models=frozenset({"w:west"})), one))


def storeyed(kind="open", faceless=()):
    """tf.house_frame()'s two storeys of two rooms, the upper row moved one cell east so the ground floor's h0r1 meets the upper floor's h1r0
    side to side: a way between them (a landing beside the hall a storey down), both faces dwarven-walled unless `faceless`."""
    table, facts = tf.house_frame(n=2, storeys=(0, 1), floors={"h1r0": 4.6, "h1r1": 4.6}, door=False, faceless=faceless)
    rooms = table["frames"][tf.HOUSE]["rooms"]
    for rid in ("h1r0", "h1r1"):
        rooms[rid][0] += 2
    table["edges"] = [e for e in table["edges"] if e["key"] not in ("h0r1:east|", "h1r0:west|")]
    e = {"a": "h0r1", "b": "h1r0", "dir_a": "east", "dir_b": "west", "kind": kind, "key": "h0r1:east|h1r0:west", "way_kind": "open",
         "exit_a": True, "exit_b": True, "discovery": {}, "closure_a": {"kind": "stone", "opening": True}, "closure_b": {"kind": "stone", "opening": True},
         "doorway": {"piece": "gate", "file": "house_parts/dwarven/gate", "family": "worked", "kit": "dwarven_hall", "arch": "house_parts/dwarven/gate", "of": "gate"},
         "side_kit": "dwarven_hall"}      # the edge bake's doorway (KitFace.doorway(): an open way through a kit with its own arch is that arch, FIX.793 T2, r8a)
    for k, rid in (("kit_a", "h0r1"), ("kit_b", "h1r0")):
        if rid not in faceless:
            e[k] = tk.stone("building", "dwarven_hall", roofed=True)
    table["edges"].append(e)
    return table, facts, e


class PortalFaceOfOneFace(unittest.TestCase):
    """Batch D4 (FIX.597, a door into a space keeps its course either side): a way split into its two faces (one_face()) names the portal's face
    as the one face does, so the frame room's inside face is never read as the land room's front of the model building that stands outside."""

    def way(self, face):
        return {"a": "land", "b": "inner", "dir_a": "east", "dir_b": "west", "kind": "drawn", "key": "land:east|inner:west", "way_kind": "portal",
                "exit_a": True, "exit_b": True, "portal": {"look": "model", "piece": "house", "by": "front", "face": face, "entrance_model": "cottage"}}

    def test_the_inside_face_is_no_front_and_the_outside_face_is(self):
        from bake.planes import front_rules
        for face, outside, inside in (("a", "a", "b"), ("b", "b", "a")):
            e = self.way(face)
            out_face, in_face = portals.one_face(e, outside), portals.one_face(e, inside)
            self.assertEqual(out_face["portal"]["face"], "a")
            self.assertEqual(in_face["portal"]["face"], portals.ACROSS)
            self.assertIsNone(front_rules.beyond(in_face, in_face["a"]), face)
            self.assertIsNotNone(front_rules.beyond(out_face, out_face["a"]), face)
            self.assertEqual(e["portal"]["face"], face)                        # the table's edge is left as it was

    def test_an_inside_face_lays_its_run_either_side_of_the_gate(self):
        # the plan of the inside face: its enclosure runs to the corners (no `free` arch), the land face's front stands free
        e = self.way("a")
        inner = portals.one_face(e, "b")
        world = pw.make_world({"inner": dict(tf.fact("FIELD"), x=0, y=0, floor=10.0)})
        inner.update(closure_a={"kind": "fence", "opening": True, "door": True}, door={"family": "", "flags": [], "secret": False, "size": 1.0,
                                                                                    "names": ["", ""], "leaf": "field_gate"})
        rec = sc.compose(world, [inner])["sides"][inner["key"]]
        self.assertTrue(rec["enclosure"]["run"]["to_corner"])
        self.assertGreater(rec["enclosure"]["run"]["left"] + rec["enclosure"]["run"]["right"], 0.0)


class ApartInOneFrame(unittest.TestCase):
    """S4c C2: two faces of one frame the bake cannot lay together, each laid on its own side."""

    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def where(self, framed):
        out = {}
        for f in framed:
            for k, ps in f["result"]["pieces"].items():
                if ps:
                    out.setdefault(k, []).append((f["storey"], f["result"]))
        return out

    def test_a_way_between_two_storeys_of_a_frame_is_each_faces_wall_and_doorway_on_its_own_floor(self):
        table, facts, e = storeyed()
        edges = portals.split(pw.make_world({}), table)
        self.assertNotIn(e["key"], {x["key"] for x in edges})
        framed = sf.lay_frames(pw.make_world(facts), table, edges=edges)
        self.assertEqual(sf.failures(framed), [])
        where = self.where(framed)
        self.assertNotIn(e["key"], where)
        for key, storey in ((portals.face_key("h0r1", "east"), 0), (portals.face_key("h1r0", "west"), 1)):
            self.assertEqual([s for s, _ in where[key]], [storey])
            r = where[key][0][1]
            self.assertEqual(len([p for p in r["pieces"][key] if p.role == "kit_door"]), 1)      # the kit's doorway: an open way through its wall
            self.assertIn(key, r["entrances"])

    def test_a_long_way_through_one_kit_face_is_that_faces_wall_and_doorway(self):
        table, facts = tf.house_frame(n=2, faceless=("h0r1",))
        table["frames"][tf.HOUSE]["rooms"]["h0r1"][0] += 1          # the room across a cell further east: the faces meet on no line
        key = "h0r0:east|h0r1:west"
        edges = portals.split(pw.make_world({}), table)
        self.assertNotIn(key, {x["key"] for x in edges})
        framed = sf.lay_frames(pw.make_world(facts), table, edges=edges)
        self.assertEqual(sf.failures(framed), [])
        face = portals.face_key("h0r0", "east")
        ps = tf.kit_pieces(framed)[face]
        self.assertEqual(len([p for p in ps if p.role == "kit_door"]), 1)
        self.assertTrue(all(abs(p.x - (200 + 0.5) * CELL) < 1.0 for p in ps if p.role == "kit_wall"))     # on the house room's own line
        whole, _ = tf.house_frame(n=2, faceless=("h0r1",))
        self.assertIn(key, {x["key"] for x in portals.split(pw.make_world({}), whole)})      # on one line: the pair (side_kits.lone_face())

    def test_a_one_way_far_jump_lands_on_a_closed_side_of_its_own_rooms_line(self):
        """B5 step 5 (113239 south): a Portal's way in that only one face has an exit for, to a room whose side is not the line of the other (a jump three
        cells away): the exit face keeps its way, the landing face is a closed side of its own room, laid on its own line, never keyed on the far line."""
        table, _ = tf.house_frame(n=2)
        table["frames"][tf.HOUSE]["rooms"]["h0r1"][0] += 3          # the room across three cells further east: the faces meet on no line
        for row in table["frames"][tf.HOUSE]["rooms"].values():
            row.append("roofed")
        key = "h0r0:east|h0r1:west"
        e = next(x for x in table["edges"] if x["key"] == key)
        e.update(kind="drawn", one_way=True, one_way_kind="far-jump", exit_a=True, portal={"face": "a", "piece": "door"}, class_pair="indoors>indoors/into-space")
        e.pop("exit_b", None)
        out = {x["key"]: x for x in portals.split(pw.make_world({}), table)}
        self.assertNotIn(key, out)
        way, landing = out[portals.face_key("h0r0", "east")], out[portals.face_key("h0r1", "west")]
        self.assertEqual(way["kind"], "drawn")
        self.assertEqual((landing["kind"], landing["a"], landing["dir_a"]), ("closed", "h0r1", "west"))
        self.assertFalse({"portal", "doorway", "one_way", "exit_a"} & set(landing))
        both = dict(e, exit_b=True)          # a way with an exit each side is no landing: the pair's own rules
        table["edges"] = [both if x["key"] == key else x for x in table["edges"]]
        self.assertTrue(all(x["kind"] != "closed" for x in portals.split(pw.make_world({}), table) if x["key"].startswith("h0r1:west|")))

    def test_a_way_between_two_rooms_apart_is_two_faces_whatever_their_kit_facts_and_on_one_line_one(self):
        # B6 step 2b: both rooms have kit facts (or neither), a cell off each other's line: each face its own wall and doorway on its own room
        for faceless in ((), ("h0r0", "h0r1")):
            table, facts = tf.house_frame(n=2, faceless=faceless)
            table["frames"][tf.HOUSE]["rooms"]["h0r1"][0] += 1
            key = "h0r0:east|h0r1:west"
            edges = portals.split(pw.make_world({}), table)
            self.assertNotIn(key, {x["key"] for x in edges})
            self.assertEqual({portals.face_key("h0r0", "east"), portals.face_key("h0r1", "west")} - {x["key"] for x in edges}, set())
            framed = sf.lay_frames(pw.make_world(facts), table, edges=edges)
            self.assertEqual(sf.failures(framed), [])
            if not faceless:
                kp = tf.kit_pieces(framed)
                for face, x in ((portals.face_key("h0r0", "east"), 200.5), (portals.face_key("h0r1", "west"), 201.5)):
                    ps = kp[face]
                    self.assertEqual(len([p for p in ps if p.role == "kit_door"]), 1)
                    self.assertTrue(all(abs(p.x - x * CELL) < 1.0 for p in ps if p.role == "kit_wall"))
            whole, _ = tf.house_frame(n=2, faceless=faceless)
            self.assertIn(key, {x["key"] for x in portals.split(pw.make_world({}), whole)})      # sharing a line: one face by the pair

    def test_a_long_way_to_a_room_off_the_land_is_split_alike_by_the_plan_and_the_pieces(self):
        """The release bake's T7 "no record" (95761:north|, 115166:south|...): a ruined hall's way north to the river room drawn a storey under it,
        in its own cell. The plan's world (side_compose.land_world()) has no such room; the pieces' world has every room. The plan names it in `off`,
        sides.json records it and side_pieces.plan_of() reads it back, so both split alike: a way from the land to a world room off storey 0 is two faces (world_storeys_apart()), the
        land pass laying one, side_frames.world_storeys() the other."""
        e = {"a": "hall", "b": "river", "dir_a": "north", "dir_b": "south", "kind": "opening", "key": "hall:north|river:south", "exit_a": True,
             "kit_a": tk.stone("building", "dwarven_hall"), "closure_a": {"kind": "stone"}, "closure_b": {"kind": "none", "opening": True}}
        table = {"edges": [e], "frames": {}}
        hall = dict(tf.fact("FIELD"), x=0, y=0, floor=10.0)
        land = pw.make_world({"hall": hall})
        every = pw.make_world({"hall": hall, "river": dict(tf.fact("FIELD"), x=0, y=0, floor=4.0)})
        planned = {x["key"] for x in portals.split(land, table, off={"river"})}
        self.assertEqual(planned, {portals.face_key("hall", "north"), portals.face_key("river", "south")})
        self.assertIn(portals.face_key("hall", "north"), {x["key"] for x in portals.split(every, table)})     # a long way: the faces meet on no line
        self.assertEqual({x["key"] for x in portals.split(every, table, off={"river"})}, planned)
        with tempfile.TemporaryDirectory() as tmp:
            sc.write_sides({"counts": {}, "runs": {}, "sides": {}}, os.path.join(tmp, "sides.json"), {"river"})
            off = set(sp.plan_of(tmp)["off"])
        self.assertEqual({x["key"] for x in portals.split(every, table, off=off)}, planned)

    def test_the_pieces_split_by_the_off_their_plan_recorded_and_refuse_a_plan_without_one(self):
        """FIX.957: off_land() gained the rooms drawn half a storey off their floor; a plan split by the old `off` and pieces split by the new
        one keyed the river's ways apart (bake1218all's T7 "no record" on 5992:east, 5993:west...). The pieces take the plan's `off`, never their own."""
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "sides.json")
            sc.write_sides({"counts": {}, "runs": {}, "sides": {}}, path, {"b", "a"})
            self.assertEqual(sp.plan_of(tmp)["off"], ["a", "b"])
            with open(path, "w", encoding="utf-8") as handle:
                json.dump({"schema": sc.SCHEMA - 1, "sides": {}}, handle)
            with self.assertRaisesRegex(ValueError, "bake the side plan again"):
                sp.plan_of(tmp)

    def test_a_side_two_split_ways_come_in_through_has_one_face_laid(self):
        # FIX.417: rooms of the floor above both come in through h0r1's east side (one way back only): one face there, its wall and doorway
        table, facts, e = storeyed()
        table["edges"] = [x for x in table["edges"] if x["key"] not in ("h1r0:east|h1r1:west", "h1r1:west|")]
        table["edges"].append(dict(e, b="h1r1", key="h0r1:east|h1r1:west", exit_a=False))
        edges = portals.split(pw.make_world({}), table)
        keys = [x["key"] for x in edges]
        self.assertEqual(keys.count(portals.face_key("h0r1", "east")), 1)
        self.assertIn(portals.face_key("h1r1", "west"), keys)
        framed = sf.lay_frames(pw.make_world(facts), table, edges=edges)
        self.assertEqual(sf.failures(framed), [])
        drawn = [k for f in framed for k, ps in f["result"]["pieces"].items() if ps and k.startswith("h0r1:east")]
        self.assertEqual(drawn, [portals.face_key("h0r1", "east")])

    def test_a_split_ways_face_on_a_side_a_pairs_kit_doorway_stands_on_is_not_laid_again(self):
        # FIX.417: the room above comes in through h0r1's west side, where the door from h0r0 already stands: that way's face is its far one only
        table, facts = tf.house_frame(n=2, storeys=(0, 1), floors={"h1r0": 4.6, "h1r1": 4.6})
        table["edges"] = [x for x in table["edges"] if x["key"] != "h1r1:east|"]
        e = {"a": "h1r1", "b": "h0r1", "dir_a": "east", "dir_b": "west", "kind": "open", "key": "h1r1:east|h0r1:west", "way_kind": "open",
             "exit_a": True, "discovery": {}, "kit_a": tk.stone("building", "dwarven_hall", roofed=True), "kit_b": tk.stone("building", "dwarven_hall", roofed=True),
             "doorway": {"piece": "", "file": "", "family": "worked", "kit": "dwarven_hall"}, "side_kit": "dwarven_hall"}
        table["edges"].append(e)
        keys = [x["key"] for x in portals.split(pw.make_world({}), table)]
        self.assertNotIn(e["key"], keys)
        self.assertIn(portals.face_key("h1r1", "east"), keys)
        self.assertNotIn(portals.face_key("h0r1", "west"), keys)
        self.assertIn("h0r0:east|h0r1:west", keys)


class OpenFramed(unittest.TestCase):
    """S4c C2: side_compose.open_framed(): an open way (nothing of its own on the line) is framed where it crosses a wall or a course."""

    def test_a_through_way_across_a_faces_rock_is_its_course_with_the_gap_and_one_across_nothing_stays_open(self):
        world = pw.make_world({"w": dict(tf.fact("FIELD"), x=0, y=0, floor=10.0), "v": dict(tf.fact("FIELD"), x=1, y=0, floor=10.0)})
        world["plates"] = {}
        e = {"a": "w", "b": "v", "dir_a": "east", "dir_b": "west", "kind": "open", "key": "w:east|v:west", "through": True, "way_kind": "cleft",
             "exit_b": True, "discovery": {}, "closure_a": {"kind": "rock", "opening": False}, "closure_b": {"kind": "none", "opening": True}}
        land = land_pass(world, [e])
        self.assertEqual(sp.failed(land), 0)
        self.assertTrue(land["pieces"].get(e["key"]))
        self.assertEqual(land["entrances"][e["key"]][2], "cleft")          # the gap kept open, its width the way's
        bare = dict(e, closure_a={"kind": "none", "opening": True})
        self.assertFalse(land_pass(world, [bare])["pieces"].get(e["key"]))      # nothing on the line: open ground, nothing laid
        self.assertFalse(sc.open_framed(dict(bare, through=False)))
        self.assertTrue(sc.open_framed(dict(bare, through=False), "field"))
        self.assertFalse(sc.open_framed(dict(e, kind="closed")))

    def test_a_named_way_through_a_frames_course_is_framed_and_one_through_open_ground_is_not(self):
        # S4c C3: a door, gap or ford the words name (kind "opening") that is also a through-way, across a face's hedge or rock in a frame, is that
        # course with its gap as on the land; with no course on either face it stays open floor (a ford in the open)
        rows = {r: [0, 0, 1, 1, 0, 0.0, 1.0, sf.COURSE * 4] for r in ("w", "v")}
        e = {"a": "w", "b": "v", "dir_a": "east", "dir_b": "west", "kind": "opening", "key": "w:east|v:west", "through": True, "way_kind": "door",
             "closure_a": {"kind": "hedge"}, "closure_b": {"kind": "hedge"}}
        self.assertTrue(sf.course_way(e, rows, rows))
        bare = dict(e, way_kind="ford", closure_a={"kind": "none"}, closure_b={"kind": "none"})
        self.assertFalse(sf.course_way(bare, rows, rows))
        self.assertTrue(sf.course_way(dict(bare, through=False), rows, rows))


class TheSplitsOwnCode(unittest.TestCase):
    def test_portal_faces_do_not_depend_on_the_static_side_encoder(self):
        edge = dict(a="first", b="second", dir_a="east", dir_b="west", kind="drawn", one_way=True, exit_a=True)
        with code_ran.Run("split", callers=False) as run:
            for x in (1, 3):
                rows = {"first": [0, 0, 1, 1], "second": [x, 0, 1, 1]}
                for check in split_way.long_lone, split_way.far_jump:
                    self.assertEqual(check(edge, {}, rows), x == 3)
        self.assertIn("bake/inputs/rect_points.py", run.code())
        self.assertIn("bake/room_rules/side_records/frame_rect.py", run.code())
        self.assertNotIn("bake/side_pieces/side_frames.py", run.code())


if __name__ == "__main__":
    unittest.main()
