"""FIX.417: a room wider than a cell met by fewer rooms across than its side is long. Each edge stands on the stretch its two rooms share
(coarse_bodies.stretch_of()), its wall and doorway there; the rest of the side is the room's own wall (side_frames.rests()); one drawer a
stretch, never none, never two; the entrance row places the leaf from each room's own side middle. Rules over a synthetic frame.

    python3 -m unittest tests.test_side_stretch
"""
import unittest

from bake.coarse_plan import plan_world as pw
from bake.room_rules import wall_kits
from bake.shared import side_key
from bake.shared.grid import CELL_UNITS as CELL
from bake.side_pieces import entrance_stretch
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_frames as sf
from bake.side_pieces import side_kits as sk
from bake.side_pieces import side_pieces as sp
from tests import test_side_frames as tf
from tests import test_side_kits as tk

HALL = "space:test-hall"


def hall_frame():
    """A hall `w` three cells wide (cells 300-302), a door south into the one-cell room `n` under its west cell, a room `m` under its east cell
    with no way into the hall (its own closed side), nothing under its middle cell; dwarven-walled rooms (KitFace facts on every face)."""
    rows = {"w": [299.5, 89.5, 3.0, 1.0, 0, 0.0, 1.0, "kkkk"], "n": [299.5, 88.5, 1.0, 1.0, 0, 0.0, 1.0, "kkkk"],
            "m": [301.5, 88.5, 1.0, 1.0, 0, 0.0, 1.0, "kkkk"]}
    face = tk.stone("building", "dwarven_hall", roofed=True)
    edges = []
    for rid, sides in (("w", ("west", "north", "east")), ("n", ("west", "south", "east")), ("m", ("west", "south", "east", "north"))):
        for side in sides:
            edges.append(dict(tf.closed(rid, side), kit_a=face, side_kit="dwarven_hall", outside_kit="dwarven_hall"))
    door = dict(tf.closed("w", "south", "n", "north"), kit_a=face, kit_b=face, side_kit="dwarven_hall", kind="opening", way_kind="door", exit_a=True,
                exit_b=True, discovery={}, doorway={"piece": "gate", "file": "dungeonkit/gate", "family": "worked", "kit": "dwarven_hall"},
                door={"family": "", "flags": [], "secret": False, "size": 1.0})
    edges.append(door)
    return {"frames": {HALL: {"kind": "portal", "rooms": rows}}, "edges": edges}, {r: tf.fact("INDOORS") for r in rows}, door


def line_of(g):
    """(lo, hi) of a side's geo along a west-east line, in units."""
    x1, _ = g.xy(g.L, 0.0)
    return min(g.px, x1), max(g.px, x1)


class Stretches(unittest.TestCase):
    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def test_an_edge_stands_on_the_stretch_its_rooms_share(self):
        rooms = {"w": {"rect": (300, 90, 303, 91)}, "n": {"rect": (300, 89, 301, 90)}}
        e = {"a": "w", "dir_a": "south", "b": "n", "dir_b": "north"}
        self.assertEqual(pw.stretch_of(rooms, e), ((300, 90), (301, 90)))
        self.assertEqual(pw.stretch_of(rooms, dict(e, a="n", dir_a="north", b="w", dir_b="south")), ((300, 90), (301, 90)))
        self.assertEqual(pw.stretch_of(rooms, dict(e, b="")), ((300, 90), (303, 90)))                    # no room across: the whole side
        far = dict(rooms, n={"rect": (304, 89, 305, 90)})
        self.assertEqual(pw.stretch_of(far, e), ((300, 90), (303, 90)))                                  # a long way: no stretch shared
        self.assertEqual(pw.stretch_of({"n": rooms["n"]}, e), ((300, 90), (301, 90)))                     # face a elsewhere: b's side

    def test_a_room_drawn_inside_another_stands_its_way_on_its_own_side(self):
        """FIX.663: two rooms drawn smaller than their cells whose sides stand apart (a miniature inside a miniature: Rushey 3176's way south into
        the River Inn's model drawn inside its rectangle): the edge stands on the smaller room's own side, never across the larger room's whole
        side at the smaller one's scale; a larger room's side stays where the smaller is a's."""
        square, inn = {"rect": (179.0, -88.5, 179.5, -88.17), "scale": 0.333}, {"rect": (179.25, -88.5, 179.36, -88.35), "scale": 0.073}
        e = {"a": "s", "dir_a": "south", "b": "i", "dir_b": "north"}
        self.assertEqual(pw.stretch_of({"s": square, "i": inn}, e), ((179.25, -88.35), (179.36, -88.35)))
        self.assertEqual(pw.stretch_of({"s": dict(square, scale=0.05), "i": inn}, e), ((179.0, -88.5), (179.5, -88.5)))
        self.assertEqual(pw.stretch_of({"s": {"rect": square["rect"]}, "i": inn}, e), ((179.25, -88.35), (179.36, -88.35)))   # a full room: b's, as before

    def test_a_wide_rooms_side_is_one_edge_a_stretch_never_none_never_two(self):
        table, facts, door = hall_frame()
        framed = tf.laid(table, facts)
        self.assertEqual(sf.failures(framed), [])
        r = framed[0]["result"]
        rest = side_key.rest_key("w", "south", 0)
        self.assertEqual(sorted(k for k in r["pieces"] if side_key.is_rest(k) and r["pieces"][k]), [rest])
        spans = sorted(line_of(r["geos"][k]) for k in (door["key"], rest, "m:north|"))
        side = line_of(sp.Geo("w", sp.plan_to_world((300, 90)), sp.plan_to_world((303, 90)), (0, -1), -0.5, 0.5, sc.run_course("w", 1, 1.0)))
        self.assertAlmostEqual(spans[0][0], side[0], delta=1e-6)
        self.assertAlmostEqual(spans[-1][1], side[1], delta=1e-6)
        for (_, hi), (lo, _) in zip(spans, spans[1:]):
            self.assertAlmostEqual(hi, lo, delta=1e-6)                       # end to end: no stretch bare, none laid twice
        self.assertTrue(all(abs(b - a - CELL) < 1e-6 for a, b in spans))

    def test_the_doorway_stands_on_the_shared_stretch_and_each_room_hangs_the_leaf_from_its_own_side(self):
        table, facts, door = hall_frame()
        framed = tf.laid(table, facts)
        ps = tf.kit_pieces(framed)[door["key"]]
        doors = [p for p in ps if p.role == "kit_door"]
        self.assertEqual(len(doors), 1)
        lo, hi = line_of(framed[0]["result"]["geos"][door["key"]])
        self.assertTrue(lo < doors[0].x < hi and abs(doors[0].x - (lo + hi) / 2.0) < 1e-6)
        self.assertTrue(all(lo - 1e-6 <= p.x <= hi + 1e-6 for p in ps if p.role == "kit_wall"))
        head, _ = tf.decoded(sp.encode(tf.land_result(), framed))
        row = head["entrances"][door["key"]]
        self.assertAlmostEqual(row[0], -CELL, delta=1e-3)                # the hall's west cell, a cell west of its side's middle
        self.assertAlmostEqual(row[5], 0.0, delta=1e-3)                     # the room under it: its own side's middle

    def test_t7_fails_an_entrance_off_its_stretch_or_measured_from_another_rooms_side(self):
        rooms = {"w": {"rect": (300, 90, 303, 91)}, "n": {"rect": (300, 89, 301, 90)}}
        at = [300.5 * CELL, 90 * CELL]
        ent = {"at": at, "faces": {"a": {"room": "w", "side": "south", "along": -CELL}, "b": {"room": "n", "side": "north", "along": 0.0}}}
        self.assertEqual(entrance_stretch.entrance_off(CELL / 2, 2.0, CELL, ent, rooms, CELL), [])
        self.assertEqual(entrance_stretch.entrance_off(1.5 * CELL, 2.0, CELL, ent, rooms, CELL), ["entrance off the stretch"])
        whole = {"at": at, "faces": dict(ent["faces"], a={"room": "w", "side": "south", "along": 0.0})}
        self.assertEqual(entrance_stretch.entrance_off(CELL / 2, 2.0, CELL, whole, rooms, CELL), ["along off its room's side"])


def crossing(house="s", grown=0.25):
    """Four rooms round one crossing, each a quarter cell off the next: `w` west of `e` and `s` south of `n`, so that `s` (south-west) and `n`
    (north-east) meet along `grown` of a side no edge names. The rooms of `house` have a house's walls, the others are open ground."""
    rows = {"s": [299.5, 89.5, 1.0, 1.0, 0, 0.0, 1.0], "e": [300.5, 89.5, 1.0, 1.0 - grown, 0, 0.0, 1.0],
            "n": [300.5, 90.5 - grown, 1.0, 1.0 + grown, 0, 0.0, 1.0], "w": [299.5, 90.5, 1.0, 1.0, 0, 0.0, 1.0]}
    face = tk.stone("building", "mannish", roofed=True)
    edges = []
    for a, side, b in (("s", "east", "e"), ("n", "west", "w"), ("s", "north", "w"), ("e", "north", "n"), ("s", "west", ""), ("s", "south", ""),
                       ("e", "south", ""), ("e", "east", ""), ("n", "east", ""), ("n", "north", ""), ("w", "north", ""), ("w", "west", "")):
        kits = {k: face for k, room in (("kit_a", a), ("kit_b", b)) if room in house and room}
        edges.append(dict(tf.closed(a, side, b, sc.opposite(side) if b else ""), side_kit="mannish" if kits else "", outside_kit="mannish", **kits))
    for rid, row in rows.items():
        row.append("kkkk" if rid in house else "----")
    return {"frames": {HALL: {"kind": "portal", "rooms": rows}}, "edges": edges}, {r: tf.fact("INDOORS" if r in house else "CITY") for r in rows}


class Facing(unittest.TestCase):
    def setUp(self):
        sk.use({"edges": [], "kit_table": tk.KIT_TABLE})

    def tearDown(self):
        sk.use({"edges": []})

    def left(self, table):
        rows = table["frames"][HALL]["rooms"]
        rects = {rid: sf.rect_of(row) for rid, row in rows.items()}
        return sf.rests({rid: {"rect": rect, "floor": 0.0} for rid, rect in rects.items()}, rects, table["edges"])

    def test_a_stretch_two_rooms_leave_over_face_to_face_is_one_edge_of_both(self):
        for house in ("s", "n", "sn", ""):
            table, _ = crossing(house)
            left = self.left(table)
            self.assertEqual([e["key"] for e in left], [side_key.shared_rest_key("n", "west", "s", "east")], house)
            self.assertEqual(left[0]["stretch"], [[301, 90.75], [301, 91.0]])
            self.assertEqual(sorted(e["dir_" + k] for e in left for k in "ab" if e.get("kit_" + k)),
                             sorted({"s": "east", "n": "west"}[rid] for rid in house))

    def test_the_house_walls_a_stretch_it_shares_with_a_street(self):
        for house in ("s", "n", "sn"):
            table, facts = crossing(house)
            framed = tf.laid(table, facts)
            laid = {k: ps for k, ps in framed[0]["result"]["pieces"].items() if side_key.is_rest(k) and ps}
            self.assertEqual(list(laid), [side_key.shared_rest_key("n", "west", "s", "east")], house)
            self.assertTrue(all(p.role.startswith("kit_") for ps in laid.values() for p in ps), house)

    def test_a_hall_that_shares_the_stretch_with_a_cave_keeps_its_own_wall_there(self):
        for house, inner in (("s", "s"), ("n", "n"), ("", None), ("sn", None)):
            table, _ = crossing("sn")
            for edge in table["edges"]:
                for end in "ab":
                    if edge.get("kit_" + end) and edge[end] not in house:
                        edge["kit_" + end] = dict(edge["kit_" + end], family="natural", kit="")
            rest = self.left(table)[0]
            self.assertEqual([rest[end] for end in "ab" if rest["kit_" + end].get("inner")], [inner] if inner else [], house)
            self.assertFalse([e["key"] for e in table["edges"] for end in "ab" if (e.get("kit_" + end) or {}).get("inner")], house)

    def beside_a_house(self, roofed):
        rows = {"park": [299.5, 88.5, 1.5, 1.0, 0, 0.0, 1.0, "-k--"], "house": [299.5, 89.5, 1.0, 1.0, 0, 0.0, 1.0, "kkkk"],
                "road": [300.5, 89.5, 0.75, 1.0, 0, 0.0, 1.0, "k---"], "lane": [301.0, 88.5, 0.25, 1.0, 0, 0.0, 1.0, "----"]}
        inside = tk.stone("building", "mannish", roofed=True)
        front = dict(tk.stone("building", "mannish", roofed=roofed), of="house")
        shared = dict(tf.closed("park", "north", "house", "south"), kit_a=front, kit_b=inside, side_kit="mannish", outside_kit="mannish",
                      closure_a={"kind": "stone"}, closure_b={"kind": "stone"})
        edges = [shared, dict(tf.closed("lane", "west", "park", "east"), kind="open"), dict(tf.closed("lane", "north", "road", "south"), kind="open")]
        table = {"frames": {HALL: {"kind": "portal", "rooms": rows}}, "edges": edges}
        return table, {"park": tf.fact("HILLS"), "house": tf.fact("INDOORS"), "road": tf.fact("CITY"), "lane": tf.fact("CITY")}, shared["key"]

    def test_a_house_front_ends_with_its_house(self):
        for roofed in (False, True):
            table, facts, shared = self.beside_a_house(roofed)
            rest, = [e for e in self.left(table) if ("park", "north") in ((e["a"], e["dir_a"]), (e.get("b"), e.get("dir_b")))]
            self.assertEqual(rest["stretch"], [[301.0, 90.0], [301.5, 90.0]])
            self.assertEqual([rest[k] for k in "ab" if rest.get("kit_" + k)], ["park"] if roofed else [])
            pieces = tf.laid(table, facts)[0]["result"]["pieces"]
            self.assertTrue(any(p.role == "kit_wall" for p in pieces[shared]))
            self.assertTrue(pieces.get(rest["key"]))
            if not roofed:
                self.assertFalse([p.role for p in pieces[rest["key"]] if p.role.startswith("kit_")])

    def test_an_elven_front_that_ends_with_its_house_keeps_its_peoples_low_wall(self):
        low = wall_kits.kit_file(sk.CRESTS[sk.ELVEN_LOW][0])
        for culture in ("elven", "mannish"):
            table, facts, shared = self.beside_a_house(False)
            for rid in ("road", "lane"):
                del table["frames"][HALL]["rooms"][rid], facts[rid]
            table["edges"] = [dict(table["edges"][0], kit_a=dict(table["edges"][0]["kit_a"], culture=culture))]
            facts["park"] = tf.fact("CITY")
            base = pw.make_world(facts)
            base["town_edge"] = ({rid: "Town" for rid in facts}, {"Town": "low_wall"})
            framed = sf.lay_frames(base, table)
            rest, = [k for k in framed[0]["result"]["pieces"] if side_key.is_rest(k) and "park" in side_key.rooms_of(k)]
            pieces = framed[0]["result"]["pieces"][rest]
            self.assertTrue(pieces, culture)
            self.assertEqual({low in p.mesh for p in pieces}, {culture == "elven"}, culture)
            self.assertFalse([p.mesh for p in pieces if p.role.startswith("kit_") and low not in p.mesh], culture)
            self.assertTrue(any(p.role == "kit_wall" for p in framed[0]["result"]["pieces"][shared]), culture)

    def test_a_hands_railing_stands_past_the_ways_where_a_house_front_ends(self):
        rail = wall_kits.kit_file(sk.CRESTS["rivendell_trellis"][0])
        for held in ({"low": 1.0, "crest": "rivendell_trellis"}, None):
            table, facts, shared = self.beside_a_house(False)
            if held:
                table["edges"][0] = dict(table["edges"][0], kit_a=dict(table["edges"][0]["kit_a"], hand_rail=held))
            for rid in ("road", "lane"):
                del table["frames"][HALL]["rooms"][rid], facts[rid]
            table["edges"] = table["edges"][:1]
            facts["park"] = tf.fact("CITY")
            pieces = tf.laid(table, facts)[0]["result"]["pieces"]
            rest, = [e for e in self.left(table) if ("park", "north") in ((e["a"], e["dir_a"]), (e.get("b"), e.get("dir_b")))]
            self.assertEqual({rail in p.mesh for p in pieces[rest["key"]]}, {bool(held)}, held)
            self.assertFalse([p for p in pieces[shared] if rail in p.mesh], held)

    def test_what_faces_nobody_stays_the_rooms_own(self):
        table, _ = crossing("s")
        table["frames"][HALL]["rooms"]["n"][1:4] = [90.375, 1.0, 1.125]
        left = {e["key"]: e["stretch"] for e in self.left(table)}
        self.assertEqual(left, {side_key.shared_rest_key("n", "west", "s", "east"): [[301, 90.875], [301, 91.0]],
                                side_key.rest_key("s", "east", 0): [[301, 90.75], [301, 90.875]]})


if __name__ == "__main__":
    unittest.main()
