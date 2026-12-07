"""The city ring (FIX.535; the user, 2026-11-15: "Each building must have walls. City walls are additional, around the whole city.
Higher, different. Not in every room - piers, sea, may be ruined walls ..."): bake/city_ring.py's rules on made towns, and the contract
that the ring has ONE owner: no other file of the bake or the game lays a town's wall, and the old ways stay deleted.

    python3 -m unittest tests.test_city_ring
"""
import os
import re
import unittest

from bake import city_ring as ring

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BACK = {"north": "south", "south": "north", "east": "west", "west": "east"}
STEP = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}


def text(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read()


def town(cells, kind=ring.STONE, names=None, texts=None, others=None):
    """(world, edges) of a town whose rooms stand on `cells` {id: (x, y)}: a closed edge on every side, one edge per pair of neighbours;
    `others` {id: (x, y)}: rooms of the same world that are no town's (a field beside it)."""
    rooms = {rid: {"x": x, "y": y, "z": 0, "terrain": "CITY", "name": (names or {}).get(rid, "A Street"), "text": (texts or {}).get(rid, "")}
             for rid, (x, y) in cells.items()}
    rooms.update({rid: {"x": x, "y": y, "z": 0, "terrain": "FIELD", "name": "A Field", "text": ""} for rid, (x, y) in (others or {}).items()})
    at = {(r["x"], r["y"]): rid for rid, r in rooms.items()}
    edges = []
    for rid, r in sorted(rooms.items()):
        for side, (dx, dy) in STEP.items():
            other = at.get((r["x"] + dx, r["y"] + dy))
            if other and other < rid:
                continue
            key = "%s:%s|%s" % (rid, side, "%s:%s" % (other, BACK[side]) if other else "")
            edges.append(dict({"a": rid, "dir_a": side, "kind": "closed", "key": key}, **({"b": other, "dir_b": BACK[side]} if other else {})))
    world = {"rooms": rooms, "ring": {"kind": {rid: kind for rid in cells}, "town": {rid: "space:town" for rid in cells},
                                      "frame": {rid: "space:town" for rid in rooms}}}
    return world, edges


class Outline(unittest.TestCase):
    def test_the_ring_is_the_towns_outline_never_a_side_between_its_rooms(self):
        world, edges = town({"t1": (0, 0), "t2": (1, 0)})
        rows = ring.plan(world, edges)
        self.assertEqual(sorted(rows), ["t1:north|", "t1:south|", "t1:west|", "t2:east|", "t2:north|", "t2:south|"])
        self.assertTrue(all(r["kind"] == ring.STONE and not r["why"] and not r["gate"] for r in rows.values()))

    def test_a_yard_the_town_encloses_is_not_outside(self):
        cells = {"r%d%d" % (x, y): (x, y) for x in range(3) for y in range(3) if (x, y) != (1, 1)}
        world, edges = town(cells)
        rows = ring.plan(world, edges)
        self.assertEqual(len(rows), 12)                      # the square's twelve outer sides; none of the four that look into the yard
        self.assertNotIn("r01:east|", rows)
        self.assertNotIn("r10:north|", rows)

    def test_a_field_of_the_same_space_is_outside_and_its_way_is_a_gate(self):
        world, edges = town({"t1": (0, 0)}, others={"f1": (1, 0)})
        for e in edges:
            if e["key"] == "f1:west|t1:east":
                e["kind"] = "opening"
        rows = ring.plan(world, edges)
        self.assertEqual(rows["f1:west|t1:east"]["room"], "t1")
        self.assertTrue(rows["f1:west|t1:east"]["gate"])
        self.assertEqual(rows["f1:west|t1:east"]["out"], -1)  # the town's room is face b: the ring stands on the other side of the edge's normal

    def test_a_way_into_a_place_of_the_town_is_a_gap_with_no_gatehouse(self):
        world, edges = town({"t1": (0, 0)})
        world["ring"]["frame"]["h1"] = "space:a-house"
        edges = [dict(e, kind="drawn", across="h1") if e["key"] == "t1:north|" else e for e in edges]
        row = ring.plan(world, edges)["t1:north|"]
        self.assertEqual((row["why"], row["gate"], row["into"]), ("", True, True))     # the ring stands there with the way's gap, no gatehouse (2026-11-16: Fornost's north stood open)
        world["ring"]["frame"]["h1"] = ""                    # a room of the world's land across: the town's way out
        row = ring.plan(world, edges)["t1:north|"]
        self.assertEqual((row["why"], row["gate"]), ("", True))


class Gates(unittest.TestCase):
    """FIX.540 (the user, 2026-11-14, at Outside the North Gate of Tharbad: "The gate is the whole room to the south"; 2026-11-15: "new
    fornost south gate"): the gate room is the gate."""

    def test_the_gatehouse_is_as_deep_as_the_rooms_the_gate_is(self):
        names = {"t1": "Outside the North Gate of Town", "t2": "Inside the North Gate of Town", "t3": "Before the North Gate of Town"}
        world, edges = town({"t1": (0, 2), "t2": (0, 1), "t3": (0, 0)}, names=names)
        across = {}
        for e in edges:
            if e.get("b"):
                across[(e["a"], e["dir_a"])] = e["b"]
                across[(e["b"], e["dir_b"])] = e["a"]
        self.assertEqual(ring.gate_rooms(world, {"room": "t1", "side": "north"}, across), 2)     # Outside and Inside: the whole gate
        world["rooms"]["t2"]["name"] = "A Street"
        self.assertEqual(ring.gate_rooms(world, {"room": "t1", "side": "north"}, across), 1)
        world["rooms"]["t1"]["name"] = "A Street"
        self.assertEqual(ring.gate_rooms(world, {"room": "t1", "side": "north"}, across), 1)

    def test_a_way_out_under_a_room_of_another_storey_is_still_the_gate(self):
        world, edges = town({"t1": (0, 0), "t2": (1, 0)}, others={"f1": (0, -1)})
        for e in edges:
            if e["key"] == "f1:north|t1:south":
                e["kind"] = "opening"
        world["ring"]["stacked"] = {"t1:%s" % s for s in ("north", "south", "east", "west")}     # Above the Gate over the gate room
        rows = ring.plan(world, edges)
        self.assertTrue(rows["f1:north|t1:south"]["gate"])
        self.assertNotIn("t1:west|", rows)                  # a side with no way under the room above keeps side_city's rule


class Exceptions(unittest.TestCase):
    def test_no_ring_on_a_pier_a_stated_open_side_or_where_the_words_state_a_way_out(self):
        world, edges = town({"t1": (0, 0), "t2": (1, 0), "t3": (2, 0), "t4": (3, 0)}, names={"t1": "On the Long Pier"},
                            texts={"t2": "A street. To the north the grey sea stretches away.", "t4": "A lane. To the north there is an opening in the wall."})
        edges = [dict(e, closure_a={"kind": "none", "open_by": "bridge"}) if e["key"] == "t4:east|" else e for e in edges]
        rows = ring.plan(world, edges)
        self.assertEqual({rows[k]["why"] for k in ("t1:north|", "t1:south|", "t1:west|")}, {"waterfront"})
        self.assertEqual((rows["t2:north|"]["why"], rows["t2:south|"]["why"]), ("", ""))      # the sea beside a town is no exception: the wall stands on the shore
        self.assertEqual((rows["t4:north|"]["why"], rows["t4:south|"]["why"]), ("opening", ""))  # the words literally state a way out there
        self.assertEqual(rows["t4:east|"]["why"], "bridge")

    def test_a_hand_lines_natural_kind_is_an_exception_its_built_kind_keeps_the_ring(self):
        world, edges = town({"t1": (0, 0), "t2": (1, 0)})
        world["hand_sides"] = {("t1", "north"): ("boulder_field", "crag"), ("t2", "north"): ("drystone_wall", "garden")}
        rows = ring.plan(world, edges)
        self.assertEqual(rows["t1:north|"]["why"], "hand")       # the hand chose rock: no town wall there (MAPEDIT.914)
        self.assertEqual(rows["t2:north|"]["why"], "")           # a hand's wall: the ring still stands behind it
        self.assertEqual(rows["t1:south|"]["why"], "")

    def test_a_harbour_towns_side_on_the_water_stands_open_unless_its_words_name_the_wall(self):
        # FIX.545 (the user, 2026-11-16, on Harlond and Forlond: "Both have very open harbours"): the ring ends at the shore.
        import types
        import numpy as np

        class Ground:
            def water_at(self, xs, ys):                           # the water lies north of y = 1 (world units)
                return np.where(np.asarray(ys, float) > 1.0, 0.0, np.nan)
        P = types.SimpleNamespace(sm=types.SimpleNamespace(scale_of=lambda world, e: 1.0))
        seg, north = ((0.0, 0.0), (8.0, 0.0)), (0.0, 1.0)

        def shore(names=None, texts=None, gate=False, out=north):
            world, edges = town({"t1": (0, 0), "t2": (1, 0)}, names=names, texts=texts)
            row = {"room": "t2", "side": "north", "gate": gate}
            return ring.open_shore(P, world, edges[0], row, seg, out, Ground())
        pier = {"t1": "On the Long Pier"}
        self.assertTrue(shore(pier))                              # a harbour town: open on the water
        self.assertFalse(shore())                                 # any other town keeps its wall on the shore (FIX.536)
        self.assertFalse(shore(pier, {"t2": "A street. The city wall rises to the north."}))     # the words name the wall there
        self.assertTrue(shore(pier, {"t2": "To the east the north-east corner of the city wall can be seen."}))     # a corner names no side
        self.assertFalse(shore(pier, gate=True))                  # a way out is the gate's
        self.assertFalse(shore(pier, out=(0.0, -1.0)))            # land beyond the line: the ring stands

    def test_a_ruined_wall_in_the_words_ruins_the_ring_there(self):
        world, edges = town({"t1": (0, 0), "t2": (1, 0)}, texts={"t1": "The city wall has crumbled here."})
        rows = ring.plan(world, edges)
        self.assertTrue(rows["t1:north|"]["ruined"])
        self.assertFalse(rows["t2:north|"]["ruined"])


class Kinds(unittest.TestCase):
    def kind(self, texts, stated=None, rings=None, place="space:town", n=6, name="A Street"):
        rows = {"r%d" % i: [float(i), 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "CITY", "", ""] for i in range(n)}
        facts = {rid: {"terrain": "CITY", "name": name, "text": texts.get(rid, "")} for rid in rows}
        table = {"frames": {place: dict({"rooms": rows}, **({"rings": rings} if rings else {}))}, "world": {}}
        got = ring.towns(table, facts, ({rid: "Town" for rid in rows}, stated or {}))
        return got["places"][place]["kind"]

    def test_there_is_always_a_ring_its_kind_stated_or_named_in_the_words_else_the_places_default(self):
        self.assertEqual(self.kind({}), ring.PALISADE)                      # a village or camp whose words name nothing
        self.assertEqual(self.kind({}, n=24), ring.STONE)                   # a city
        self.assertEqual(self.kind({}, name="The Farm Yard"), "fence")      # a farm
        self.assertEqual(self.kind({"r0": "Elven lamps hang here.", "r1": "The elves sing."}), "low_wall")
        self.assertEqual(self.kind({"r0": "A tall hedge runs along the lane."}), "hedge")
        self.assertEqual(self.kind({}, {"Town": "town_wall"}), ring.STONE)
        self.assertEqual(self.kind({}, {"Town": "hedge"}), "hedge")
        walls = {"r%d" % i: "The city wall rises to the north." for i in range(3)}
        self.assertEqual(self.kind(walls), ring.STONE)
        self.assertEqual(self.kind({"r0": "A palisade of logs.", "r1": "The stockade stands here."}), ring.PALISADE)
        self.assertEqual(self.kind(walls, place="space:lorien"), "hedge")   # a hand's word wins (HAND)

    def test_a_camp_on_open_ground_is_a_settlement_by_its_names_and_a_single_yard_with_huts_too(self):
        rows = {"c%d" % i: [float(i), 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "open" if i < 3 else "roofed", "FIELD", "", ""] for i in range(4)}
        facts = {rid: {"terrain": "FIELD" if rows[rid][8] == "open" else "INDOORS", "name": "Middle of a Camp" if rid < "c2" else "A Tent", "text": ""} for rid in rows}
        got = ring.towns({"frames": {"space:camp": {"rooms": rows}}, "world": {}}, facts, ({}, {}))
        self.assertEqual((got["places"]["space:camp"]["kind"], sorted(got["kind"])), (ring.PALISADE, ["c0", "c1", "c2", "c3"]))
        rows = {"y0": [0.0, 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "open", "CITY", "", ""], "y1": [1.0, 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "roofed", "INDOORS", "", ""],
                "y2": [0.0, 1.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "roofed", "INDOORS", "", ""]}
        facts = {"y0": {"terrain": "CITY", "name": "A Small Encampment", "text": ""}, "y1": {"terrain": "INDOORS", "name": "A Hut", "text": ""}, "y2": {"terrain": "INDOORS", "name": "A Shelter", "text": ""}}
        got = ring.towns({"frames": {"space:yard": {"rooms": rows}}, "world": {}}, facts, ({}, {}))
        self.assertEqual(got["places"]["space:yard"]["kind"], ring.PALISADE)

    def test_a_place_with_too_few_rooms_under_the_sky_is_no_town(self):
        rows = {"r%d" % i: [float(i), 0.0, 1.0, 1.0, 0, 0.0, 1.0, "----", "roofed", "CITY", "", ""] for i in range(6)}
        facts = {rid: {"terrain": "CITY", "name": "A Hall", "text": "The city wall."} for rid in rows}
        self.assertEqual(ring.towns({"frames": {"space:hall": {"rooms": rows}}, "world": {}}, facts, ({}, {}))["places"], {})


class Corners(unittest.TestCase):
    def test_runs_meet_where_the_ring_turns_outwards_and_stop_short_where_it_turns_inwards(self):
        # an L of three rooms: (0,0), (1,0), (0,1). (1,0)'s north side and (0,1)'s east side meet at the inner corner (16, 16).
        segs = {"a:south": ((0, 0), (16, 0), (0, -1)), "a:west": ((0, 0), (0, 16), (-1, 0)),
                "b:north": ((16, 16), (32, 16), (0, 1)), "c:east": ((16, 16), (16, 32), (1, 0))}
        ends, corners = ring.ends_of(segs)
        self.assertEqual(ends["a:south"][0], 1.0)             # the town's own corner at (0, 0): outwards
        self.assertEqual(ends["a:west"][0], 1.0)
        self.assertEqual(ends["b:north"][0], -1.0)            # the corner the L turns in at
        self.assertEqual(ends["c:east"][0], -1.0)
        self.assertEqual(sorted(corners[(0, 0)]), ["a:south", "a:west"])
        self.assertNotIn((16, 16), corners)


class OneOwner(unittest.TestCase):
    """The contract: the ring's models and its rules live in bake/city_ring.py (bake/tools/ only reads a bake); the ways FIX.535 deleted stay deleted."""
    MODELS = re.compile(r"Town_Wall_Stone_Module|Town_Wall_Corner_Tower|Tharbad_Gate_Tower|Palisade_Run_Village|Palisade_Ring_Corner")
    OLD = re.compile(r"\bring_pieces\(|\bWALL_EDGES\b|\bbuild_wall_tower\(|\bRING_INSET\b")

    def files(self, folder, ends):
        for base, _dirs, names in os.walk(os.path.join(ROOT, folder)):
            for name in names:
                if name.endswith(ends):
                    yield os.path.join(base, name)

    def test_only_the_ring_lays_a_towns_wall_in_the_bake(self):
        named = [os.path.relpath(p, ROOT) for p in self.files("bake", ".py")
                 if not os.path.relpath(p, ROOT).startswith("bake/tools/") and self.MODELS.search(text(p))]
        self.assertEqual(named, ["bake/city_ring.py"])

    def test_the_old_ways_stay_deleted(self):
        hits = [os.path.relpath(p, ROOT) for folder, ends in (("bake", ".py"), ("src", ".gd")) for p in self.files(folder, ends)
                if self.OLD.search(text(p))]
        self.assertEqual(hits, [])

    def test_the_game_stands_no_town_wall_of_its_own(self):
        hits = [os.path.relpath(p, ROOT) for p in self.files("src", ".gd")
                if re.search(r"Town_Wall_Stone_Module|Town_Wall_Corner_Tower", text(p))]
        self.assertEqual(hits, [])


class Keys(unittest.TestCase):
    def test_building_keys_apart(self):
        # the Dunland camp (2026-11-16): the ring behind each building numbers its own, so two frames never share a key
        self.assertEqual(ring.ring_key("12855"), "ring:town/12855#0")
        self.assertEqual(ring.ring_key("12855", 1, "12854"), "ring:town/12855#12854.1")
        self.assertNotEqual(ring.ring_key("12855", 0, "12858"), ring.ring_key("12855", 0, "12854"))

class Fronts(unittest.TestCase):
    def edge(self, **hand):
        portal = {"look": "model", "piece": "hut", "by": "front", "face": "a", "model": "res://x.glb"}
        if hand:
            portal["hand_front"] = hand
        return {"key": "a:east|b:west", "a": "a", "b": "b", "dir_a": "east", "way_kind": "portal", "kind": "drawn", "portal": portal}

    def test_model_beyond_the_side(self):
        # the Dunland camp's hide hut (the user, 2026-11-16): the ring goes round a building drawn as a model, the side is the model's
        self.assertEqual(ring.front_of(self.edge(), "a"), (0.0, 7.0, 6.0))
        self.assertEqual(ring.front_of(self.edge(along=1.0, width=11.2, depth=11.2, inside=False), "a"), (1.0, 11.2, 11.2))
        from bake import building_fronts
        self.assertTrue(building_fronts.beyond(self.edge(), "a"))

    def test_not_beyond(self):
        self.assertIsNone(ring.front_of(self.edge(), "b"))                                         # the other face's way
        e = self.edge(); e["portal"]["look"] = "icon"
        self.assertIsNone(ring.front_of(e, "a"))


class Gap(unittest.TestCase):
    def test_every_town_stands_its_ring_at_one_line_out_of_its_outline(self):
        """The user, 2026-11-22 (MAPEDIT.602, 611): "I guess bring the wall back closer, likely everywhere": no town has a line of its own."""
        world, edges = town({"t1": (0, 0), "t2": (1, 0)})
        world["ring"]["town"] = {rid: "space:fornost-erain" for rid in world["ring"]["town"]}
        rows = ring.plan(world, edges)
        self.assertTrue(rows)
        self.assertTrue(all("gap" not in r for r in rows.values()))
        self.assertFalse(hasattr(ring, "GAP"))

    def test_the_gatehouse_stands_only_where_it_is_kept(self):
        self.assertEqual(ring.GATEHOUSE_KEPT, frozenset({"11215"}))      # the user, 2026-11-17: Tharbad north only, the others the opening



class SharedRectangle(unittest.TestCase):
    """Decision 10 (batch D4b, decided by Fable 2026-11-26): a ring yields to every door of every room on a shared rectangle, whoever draws it
    (Tharbad: the tower 11491 and its cellar 11492 on one rectangle; the ring of 11491's east stood over 11492's door east)."""

    def test_the_doors_of_the_other_rooms_on_the_rectangle_on_the_rings_side(self):
        rooms = {"tower": {"x": 5, "y": 5}, "cellar": {"x": 5, "y": 5}, "next": {"x": 6, "y": 5}}
        world = {"rooms": rooms, "storey_edges": [
            {"key": "cellar:east|dungeon:west", "a": "cellar", "b": "dungeon", "dir_a": "east", "dir_b": "west", "kind": "drawn"},
            {"key": "cellar:west|", "a": "cellar", "dir_a": "west", "kind": "drawn"},
            {"key": "next:east|far:west", "a": "next", "b": "far", "dir_a": "east", "kind": "opening"},
            {"key": "cellar:north|", "a": "cellar", "dir_a": "north", "kind": "closed"}]}
        row = {"room": "tower", "side": "east"}
        self.assertEqual(ring.shared_ways(world, row, []), ["cellar:east|dungeon:west"])
        self.assertEqual(ring.shared_ways(world, {"room": "next", "side": "east"}, []), [])


if __name__ == "__main__":
    unittest.main()


class Holes(unittest.TestCase):
    def test_a_building_of_the_town_laid_apart_with_no_street_gets_no_ring(self):
        rects = {"s1": (0, 0, 1, 1), "b1": (1, 0, 2, 1), "x1": (5, 5, 6, 6), "x2": (6, 5, 7, 6)}
        self.assertEqual(ring.islands(rects, {"s1"}), ["x1", "x2"])
        self.assertEqual(ring.islands(rects, {"s1", "x1"}), [])


class Ruin(unittest.TestCase):
    def test_a_wall_said_sound_overall_is_not_a_ruin(self):
        """MAPEDIT.485 shots: 11541 \"Some bricks at the top of the wall crumble, but overall it is in good condition\" stands whole."""
        sound = "Some bricks at the top of the wall crumble, but overall it is in good condition."
        self.assertTrue(ring.RUIN_SAID.search(sound) and ring.RUIN_DENIED.search(sound))
        self.assertFalse(ring.RUIN_DENIED.search("The city wall has crumbled into heaps of stone."))


class Between(unittest.TestCase):
    def test_an_open_field_between_two_streets_is_the_towns(self):
        """FIX.532 shots: Bree 117619, an open field met by two of the town's rooms, is inside the ring; one met by one is not."""
        rows = {"s1": [0, 0, 1, 1, 0], "s2": [2, 0, 1, 1, 0], "f": [1, 0, 1, 1, 0], "g": [5, 5, 1, 1, 0], "s3": [4, 5, 1, 1, 0]}
        facts = {r: {"terrain": "FIELD" if r in ("f", "g") else "CITY"} for r in rows}
        got = ring.fill_between(rows, facts, ["s1", "s2", "s3"], lambda r: "open")
        self.assertIn("f", got)
        self.assertNotIn("g", got)


class PlateDoorKeepsTheRingOff(unittest.TestCase):
    """Batch D4 (FIX.597, decision 2): a plate's entrance the bake lays (a frame's room, a way out of a frame on its face alone) is a way like
    any: its corridor is in the index the ring clears by, so a frame's ring never runs across its door (Fornost 3893 north, Tharbad 11492 east)."""

    def test_the_rings_module_in_a_plate_doors_way_goes(self):
        import numpy as np
        from bake import side_pieces as sp
        ring_clear = ring.clear
        g = sp.Geo("3893:north|", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -3.0, 3.0, {"amp": 0.0, "wave": 10.0, "swell": 40.0, "phase": 0.0}, 0.0, 16.0, True)
        rec = {"frame": "plate", "entrance": {"at": [8.0 + sp.PLAN_SHIFT, 0.0 + sp.PLAN_SHIFT], "width": 4.0, "type": "portal", "state": "closed"}}
        way = sp.corridor_of(g, rec)
        self.assertIsNotNone(way)
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
        mods = [sp.Piece(g, "Town_Wall_Stone_Module", "kit_wall", u, 2.2, 1.9, 1.9, 6.0, 0.0, 0x808080, 0.0, 0.0, "town_wall") for u in (3.3, 8.0, 12.7)]
        for p in mods:
            p.z = 10.0
        kept = ring_clear(mods, [way], ground)
        self.assertEqual([round(p.u, 1) for p in kept], [3.3, 12.7])
        apart = ring.way_apart(sp, g, "11492:east|11696:west")      # a way into a place entered apart whose face laid no corridor (the client's kit door)
        self.assertEqual([round(p.u, 1) for p in ring_clear(mods, [apart], ground)], [3.3, 12.7])


class RingKeepsOffABridge(unittest.TestCase):
    """T9 (FIX.922 slice 5 trial, bridge:2434): the ring's clear() reads each way at its own clear height: a bridge's way (BRIDGE_CLEAR_H) keeps
    a course's low tuft off it, as every other pass's clear_ways() does; an exit's way (CLEAR_H) still lets a piece under that height stand."""

    def test_a_low_course_piece_on_a_bridges_way_goes_and_on_an_exits_way_stays(self):
        import numpy as np
        from bake import side_checks as chk
        from bake import side_pieces as sp
        g = sp.Geo("1:north|", (0.0, 0.0), (16.0, 0.0), (0.0, 1.0), -3.0, 3.0, {"amp": 0.0, "wave": 10.0, "swell": 40.0, "phase": 0.0}, 0.0, 16.0, True)
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
        tuft = sp.Piece(g, "tuft", "course", 8.0, 0.3, 0.6, 0.6, 0.3, 0.0, 0x808080, 0.0, 0.0, "hedge")
        tuft.z = 10.0
        self.assertLess(tuft.h, chk.CLEAR_H)
        x, y = tuft.x, tuft.y
        way = {"key": "1:north|2:south", "cx": x, "cy": y, "ax": 0.0, "ay": 1.0, "hw": 1.5, "hl": 3.0}
        bridge = dict(way, key="bridge:2", h=chk.BRIDGE_CLEAR_H, bridge=True)
        self.assertEqual(ring.clear([tuft], [way], ground), [tuft])
        self.assertEqual(ring.clear([tuft], [bridge], ground), [])


class OwnSideBehindTheRing(unittest.TestCase):
    """MAPEDIT.1143: on a palisaded settlement's outline a building's wall or an enclosure's fence is the room's own side (its closure states a
    kind) and the ring stands behind it; open ground's side (closure "none", open by the palisade) is the ring's own."""

    def test_a_stated_closure_keeps_the_side(self):
        self.assertTrue(ring.own_closure({"closure_a": {"kind": "fence"}}))
        self.assertTrue(ring.own_closure({"closure_a": {"kind": "none"}, "closure_b": {"kind": "stone"}}))
        self.assertFalse(ring.own_closure({"closure_a": {"kind": "none", "open_by": "palisade"}}))
        self.assertFalse(ring.own_closure({}))

    def test_only_a_palisaded_settlement(self):
        world = {"ring": {"town": {"a": "v", "b": "t"}, "ringed": ["v"]}}
        self.assertTrue(ring.ringed(world, "a"))
        self.assertFalse(ring.ringed(world, "b"))      # a town's street keeps the ring as its closure (FIX.530's wall replaced)


class GateInAWholeWall(unittest.TestCase):
    """FIX.765 (decided by Fable 2026-12-02 at Fornost's 3902 west: "a DOOR way through a town ring is the ring's gate, never a ruin_breach"):
    in a town whose words name its walls ruined, the ring's sides are ruined, but the side a way goes out through is the gate in a whole wall."""

    def test_the_gate_side_of_a_ruined_ring_is_whole(self):
        world, edges = town({"t1": (0, 0)}, others={"f1": (1, 0)}, texts={"t1": "The crumbling city walls lie in ruins all around."})
        for e in edges:
            if e["key"] == "f1:west|t1:east":
                e["kind"] = "opening"
        rows = ring.plan(world, edges)
        self.assertTrue(rows["f1:west|t1:east"]["gate"])
        self.assertFalse(rows["f1:west|t1:east"]["ruined"], "the gate's side stands whole")
        self.assertTrue(rows["t1:north|"]["ruined"], "the ring's other sides keep the ruin the words name")

class GemRing(unittest.TestCase):
    """FIX.773 (the user, 2026-12-01, of Bree's icon: "Why doesn't east gate of bree have the dike or this brush wall?"): a drawn gem whose
    enclosure is a course (Bree's hedge) has its ring laid by the town's ring, the side pass's hedge body, along the gem's rectangle with a
    gap at each gate and each `open` span; a palisade gem is not this ring's."""

    ROW = {"id": "gem.t", "laid": True, "drawn": True, "carrier": "7", "centre": [1.0, 1.0], "turn": 0.0, "scale": 1.0, "size": [15.0, 15.0],
           "enclosure": {"kind": "hedge", "inset": 1.5, "gate_width": 6.0, "open": [["north", 1.5, 7.5]], "gates": [{"side": "east", "offset": 0.0, "room": "7"}]}}

    def test_spans_leave_the_gates_and_open_stretches(self):
        self.assertEqual(ring.gem_spans(self.ROW, "east"), [(-6.0, -3.0), (3.0, 6.0)])
        self.assertEqual(ring.gem_spans(self.ROW, "north"), [(-6.0, 1.5)])
        self.assertEqual(ring.gem_spans(self.ROW, "west"), [(-6.0, 6.0)])

    def test_only_drawn_course_gems_are_rung(self):
        palisade = dict(self.ROW, enclosure={"kind": "palisade"})
        self.assertEqual([r["id"] for r in ring.gem_rings([self.ROW, palisade, dict(self.ROW, id="gem.u", drawn=False)])], ["gem.t"])

    def lay(self, row):
        import numpy as np
        from collections import Counter
        from bake import side_pieces as sp
        ground = sp.Ground(np.full((64, 64), 10.0, np.float32), -2, 4, 8, 8, 8)
        pieces, geos = {}, {}
        keys = ring.lay_gems(sp, {"gem_rings": [row]}, pieces, geos, ground, {}, Counter())[row["id"]]
        return keys, pieces, geos

    def test_the_hedge_stands_round_the_gem_shown_with_its_carrier_and_open_at_the_gate(self):
        keys, pieces, geos = self.lay(self.ROW)
        self.assertTrue(keys)
        self.assertTrue(all(k.startswith("ring:town/7#gem.t.") for k in keys))
        hedge = [p for k in keys for p in pieces[k] if p.kind == "hedgerow"]
        self.assertTrue(hedge)
        cx, cy = 16.0, 16.0
        for p in hedge:                                   # each on the ring's line, 6 units out of the middle on some side
            self.assertAlmostEqual(max(abs(p.x - cx), abs(p.y - cy)), 6.0, delta=1.0)
        east_gap = [p for p in hedge if p.x - cx > 5.0 and abs(p.y - cy) < 2.0]
        self.assertEqual(east_gap, [], "the east gate's way stands clear")
        self.assertFalse([p for p in hedge if p.y - cy > 5.0 and 2.5 < p.x - cx < 5.0], "the open span north-east stands no hedge on the north side")

    def test_a_turned_gem_turns_its_ring(self):
        keys, pieces, _ = self.lay(dict(self.ROW, turn=90.0))
        hedge = [p for k in keys for p in pieces[k] if p.kind == "hedgerow"]
        self.assertFalse([p for p in hedge if p.y - 16.0 > 5.0 and abs(p.x - 16.0) < 2.0], "the east gate turned to the north")


class CityOwnLeafWay(unittest.TestCase):
    """FIX.933 (Fable, 2026-12-05: "no leaf in nothing; the line's owner lays the seat course"; "the city's own wall lays the course and carries the
    opening"): a way the city keeps (side_city.own_keys(): a gate in a town's outer edge) whose row hangs a leaf, with no ring and no doorway piece
    on it, has the course its closure names laid by the city's pass (city_ring.own_ways()) with the way's gap, and that gap is the way's opening;
    face.wall reads `course:city` there, and only where the city laid something."""

    def setUp(self):
        from bake import side_kits as sk
        from tests import test_side_kits as tk
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        from bake import side_kits as sk
        sk.use({"edges": []})

    def stage(self, row=True, **edge):
        import numpy as np
        from bake import coarse_bodies as cb
        from bake import side_compose as sc
        from bake import side_pieces as sp
        from tests import test_leaf_seat as ls
        from tests import test_side_kits as tk
        rooms = {"a": dict(ls.room(0, 0), terrain="CITY"), "b": ls.room(1, 0)}
        world = cb.make_world(rooms)
        world["plates"] = {}
        way = dict(ls.door_way(), closure_a={"kind": "fence", "door": True}, closure_b={"kind": "fence", "door": True}, **edge)
        world["way_sides"] = {ls.KEY: ls.leaf_row() if row else dict(ls.leaf_row(), leaf={"kind": "none"})}
        composed = sc.compose(world, [way])
        doc = {"sides": composed["sides"], "runs": composed["runs"]}
        ground = tk.ground_of(lambda X, Y: np.full(X.shape, 10.0))
        result = sp.verify(sp.run(world, [way], doc, ground), world, [way], doc, ground)
        return result, way, world["way_sides"]

    def test_the_city_lays_its_gates_course_with_the_gap_and_cuts_the_opening(self):
        from bake import side_pieces as sp
        from tests import test_leaf_seat as ls
        result, way, rows = self.stage()
        self.assertIn(ls.KEY, result["city"], "the gate stays the city's")
        fk = result["ring"]["apart"][ls.KEY]
        self.assertTrue(fk.startswith("ring:town/a#"), fk)
        ps, g = result["pieces"][fk], result["geos"][fk]
        self.assertTrue(ps, "the city laid the fence its closure names")
        self.assertTrue(all(p.kind in ("fence", "tuft", "post") for p in ps), {p.kind for p in ps})
        cut = result["gate_cuts"][ls.KEY]
        self.assertEqual(cut["shape"], "open")
        self.assertGreater(cut["height"], 0.0)
        mid = g.L / 2.0
        self.assertFalse([p for p in ps if abs(p.u - mid) < 0.5 and p.h > 0.4], "the way's gap stays clear")
        self.assertTrue(any(p.u < mid for p in ps) and any(p.u > mid for p in ps), "the course either side of the gap")
        answers, unseated, unlaid = sp.face_walls(result, [], rows, {ls.KEY: way})
        self.assertEqual(answers[ls.KEY]["faces"]["a"]["wall"], "course:city")
        self.assertEqual(answers[ls.KEY]["opening"]["width"], cut["width"])
        self.assertEqual((unseated, unlaid), ([], []))
        self.assertEqual({t: v for t, v in result["failures"].items() if v}, {})

    def test_a_doorway_piece_or_no_leaf_is_not_laid_by_the_city(self):
        from tests import test_leaf_seat as ls
        for kw in ({"row": False}, {"doorway": {"opening": {"width": 2.0, "height": 3.0, "shape": "arch", "depth": 1.4}}}):
            result, _, _ = self.stage(**kw)
            self.assertNotIn(ls.KEY, result["gate_cuts"], kw)
            self.assertFalse([k for k in result["pieces"] if k.startswith("ring:town/a#way")], kw)

    def test_a_city_leaf_way_with_nothing_laid_has_no_seat(self):
        # face_walls(): `course:city` for a leaf only where the city laid something; nothing laid is no seat (T8), never a seat in nothing
        from bake import side_pieces as sp
        from tests import test_leaf_seat as ls
        res = dict(ls.passes(sides={ls.KEY: {"enclosure": {"kind": "fence"}, "entrance": {}}}), city=[ls.KEY])
        answers, unseated, unlaid = sp.face_walls(res, [], {ls.KEY: ls.leaf_row()}, {ls.KEY: ls.door_way()})
        self.assertEqual(answers[ls.KEY]["faces"]["a"]["wall"], "none")
        self.assertEqual(unseated, [(ls.KEY, "a")])
        self.assertEqual(unlaid, [(ls.KEY, "seat unlaid")])
        res["ring"] = {"apart": {ls.KEY: "ring:town/a#way.0"}}
        answers, unseated, _ = sp.face_walls(res, [], {ls.KEY: ls.leaf_row()}, {ls.KEY: ls.door_way()})
        self.assertEqual(answers[ls.KEY]["faces"]["a"]["wall"], "course:city")
        self.assertEqual(unseated, [])
        rows = {ls.KEY: dict(ls.leaf_row(), leaf={"kind": "none"})}
        answers, _, _ = sp.face_walls(dict(res, ring={}), [], rows, {ls.KEY: ls.door_way()})
        self.assertEqual(answers[ls.KEY]["faces"]["a"]["wall"], "course:city", "a city's way with no leaf: the city draws its walls")
