"""T4, T5, T7, T8 of the borders design (§10) at the plan level, on synthetic maps: rules any correct map satisfies; no room, id or count of the real map.

    python3 -m unittest tests.test_side_compose
"""
import random
import types
import unittest
from unittest import mock
from collections import Counter

from bake.coarse_plan import coarse_bodies as cb
from bake.coarse_plan import plan_world as pw
from bake.edges.kit_face import PARAPET_LOW
from bake.side_pieces.battlements import KERB_LOW
from bake.inputs import side_words
from bake.inputs import town_ring
from bake.water import fall_cliff as fc
from bake.side_pieces import side_compose as sc
from bake.side_pieces import side_houses
from bake.side_pieces import side_wall_openings
from bake.inputs import spaces
from tests import way_windows  # noqa: E402,F401  (FIX.793 S3: the fixtures state their windows)


def room(x, y, terrain="FIELD", floor=10.0, z=0, text=""):
    return {"x": x, "y": y, "z": z, "terrain": terrain, "region": "r", "floor": floor, "text": text}


def grid(w, h, **kw):
    return {"g%d_%d" % (x, y): room(x, y, **kw) for x in range(w) for y in range(h)}


def closed(rid, side, b="", dir_b="", **more):
    key = "%s:%s|%s" % (rid, side, ("%s:%s" % (b, dir_b)) if b else "")
    return dict({"a": rid, "b": b, "dir_a": side, "dir_b": dir_b, "kind": "closed", "key": key, "closure_a": {"kind": "none"}}, **more)


def opening(a, side, b, dir_b, way="gap", **more):
    return dict({"a": a, "b": b, "dir_a": side, "dir_b": dir_b, "kind": "opening", "key": "%s:%s|%s:%s" % (a, side, b, dir_b), "way_kind": way,
                 "passage": "level", "exit_a": True, "exit_b": True, "closure_a": {"kind": "none"}, "closure_b": {"kind": "none"}}, **more)


def field_with_border(terrain="FIELD", text="", n=8):
    """A row of n rooms, closed on the north and south, with the row's rooms side by side."""
    rooms = {"g%d" % x: room(x, 0, terrain, text=text) for x in range(n)}
    edges = [closed(r, "north") for r in rooms] + [closed(r, "south") for r in rooms]
    return rooms, edges


def run(rooms, edges, plates=None):
    world = pw.make_world(rooms)
    world["plates"] = plates or {}
    return world, sc.compose(world, edges)


class Compose(unittest.TestCase):
    def test_t4_one_composition_per_key(self):
        rooms, edges = field_with_border()
        world, result = run(rooms, edges)
        keys = [e["key"] for e in edges]
        self.assertEqual(len(set(keys)), len(keys))
        self.assertEqual(set(result["sides"]), set(keys))
        # the same edge listed twice, or in another order, is the same composition
        shuffled = list(edges) + list(edges)
        random.Random(3).shuffle(shuffled)
        _, again = run(rooms, shuffled)
        self.assertEqual(again["sides"], result["sides"])

    def test_t4_both_faces_one_record(self):
        rooms = {"a": room(0, 0), "b": room(1, 0)}
        edges = [closed("a", "east", "b", "west")]
        world, result = run(rooms, edges)
        self.assertEqual(len(result["sides"]), 1)
        self.assertIn("blocker", result["sides"]["a:east|b:west"])
        flipped = [dict(closed("a", "east", "b", "west"))]
        _, other = run({"a": rooms["a"], "b": rooms["b"]}, flipped)
        self.assertEqual(other["sides"], result["sides"])

    def test_t5_every_closed_edge_has_a_composition_or_a_reason(self):
        rooms, edges = field_with_border()
        edges.append(closed("far", "north"))                              # a room the world does not know
        edges.append(closed("g0", "northeast"))                           # a diagonal
        edges.append(closed("g1", "east", through=True))                  # a through-way the table wrongly calls closed
        world, result = run(rooms, edges)
        for e in edges:
            rec = result["sides"][e["key"]]
            self.assertTrue(set(rec) & {"blocker", "coarse", "kit", "reason"}, rec)
        self.assertEqual(result["sides"]["far:north|"]["reason"], "local_space")
        self.assertEqual(result["sides"]["g0:northeast|"]["reason"], "diagonal")

    def test_t5_no_composition_on_a_through_way(self):
        rooms = grid(3, 1)
        edges = [closed("g1_0", "east", through=True), dict(opening("g0_0", "east", "g1_0", "west"), kind="open", through=True)]
        world, result = run(rooms, edges)
        self.assertEqual(result["sides"]["g1_0:east|"], {"reason": "through_way"})
        self.assertNotIn(edges[1]["key"], result["sides"])               # an OPEN edge is no business of the fine pass

    def test_a_coarse_edge_is_marked_and_not_composed(self):
        rooms, edges = field_with_border()
        edges[0]["coarse"] = "ridge:x"
        world, result = run(rooms, edges)
        rec = result["sides"][edges[0]["key"]]
        self.assertEqual(rec["coarse"], "ridge:x")
        self.assertNotIn("blocker", rec)
        self.assertEqual(result["counts"]["coarse"], 1)

    def test_a_sea_cliff_side_gets_no_course(self):
        """FIX.597 (sea cliff 256 west): a cliff top's side onto the sea is the client's SeaCliffs face; a course laid there hid it."""
        rooms, edges = field_with_border()
        world = pw.make_world(rooms)
        world["plates"] = {}
        world["sea_cliffs"] = {("g0", "north")}
        result = sc.compose(world, edges)
        self.assertEqual(result["sides"][edges[0]["key"]], {"reason": "sea_cliff"})
        self.assertIn("blocker", result["sides"][edges[1]["key"]])

    def test_a_fall_is_air_no_side_of_it_gets_a_course(self):
        rooms = {"top": room(0, 0, "MOUNTAINS"), "air": dict(room(1, 0, "INDOORS", text="You plummet towards the distant earth, the lands that surround you."), deathtrap=True)}
        edges = [closed("air", s) for s in ("north", "east", "south")] + [closed("top", "north")]
        sides = run(rooms, edges)[1]["sides"]
        for s in ("north", "east", "south"):
            self.assertEqual(sides["air:%s|" % s], {"reason": "fall_air", "open_by": "fall"})      # FIX.799 E4: its decider states why
        self.assertNotEqual(sides["top:north|"].get("reason"), "fall_air")      # a room one stands in keeps its side

    def test_a_deathtrap_that_is_no_fall_keeps_its_sides(self):
        rooms = {"trap": dict(room(0, 0, "INDOORS", text="Scalding flames sear you."), deathtrap=True)}
        self.assertNotEqual(run(rooms, [closed("trap", "north")])[1]["sides"]["trap:north|"].get("reason"), "fall_air")

    def test_a_way_between_two_drops_runs_no_course(self):
        drops = {("top", "east"), ("top", "west")}
        self.assertTrue(fc.between_drops("top", "south", drops))
        self.assertFalse(fc.between_drops("top", "south", {("top", "east")}))
        self.assertFalse(fc.between_drops("top", "east", drops))

    def test_a_hand_line_decides_over_a_land_body(self):
        """MAPEDIT.641: a hand line on a ridge's side is the side's kind (the hand's thorns), not the body's earth face with rocks at its foot."""
        rooms, edges = field_with_border()
        edges[0]["coarse"] = "ridge:x"
        world = pw.make_world(rooms)
        world["plates"] = {}
        world["hand_sides"] = {("g0", "north"): ("bramble", "t")}
        result = sc.compose(world, edges)
        rec = result["sides"][edges[0]["key"]]
        self.assertEqual((rec.get("blocker"), rec.get("by")), ("bramble", "hand"))
        self.assertNotIn("coarse", rec)

    def test_a_land_bodys_side_takes_at_most_rocks_at_its_foot_never_a_course(self):
        """The user, 2026-11-11 (5343): the ridge IS the border; no hedge, bank or wall before it, the words' and the closure's included."""
        rooms, edges = field_with_border(text="Dried bushes and a thick hedge grow to the north.")
        for k, body in ((0, "ridge:x"), (1, "escarpment:z"), (2, "forest:y")):
            edges[k]["coarse"] = body
        world, result = run(rooms, edges)
        self.assertIn(result["sides"][edges[0]["key"]]["fine"], sc.FOOT_KINDS["ridge"])
        self.assertIn(result["sides"][edges[1]["key"]]["fine"], sc.FOOT_KINDS["escarpment"])
        for body, kinds in sc.FOOT_KINDS.items():
            self.assertTrue(all(sc.CATALOGUE[k][0] == "rock" for k in kinds), body)
        self.assertIn(result["sides"][edges[2]["key"]]["fine"], sc.CATALOGUE)       # a forest body is drawn by its own band; its own kind is kept for a band the water empties (S4b B7)

    def test_a_court_its_words_say_a_wall_encloses_is_walled_on_every_side_with_no_other_kind(self):
        text = "This square court is surrounded with a long house and a barn. A six feet high stone wall completes the enclosure."
        rooms, edges = field_with_border(text=text, n=3)
        world, result = run(rooms, edges)
        for e in edges:
            rec = result["sides"][e["key"]]
            self.assertEqual((rec["blocker"], rec["by"], rec["secondary"]), ("drystone_wall", "words", []), e["key"])

    def test_a_handed_edge_with_empty_coarse_is_composed(self):
        rooms, edges = field_with_border()
        edges[0]["coarse"] = ""
        edges[0]["coarse_why"] = "short chain"
        world, result = run(rooms, edges)
        self.assertIn("blocker", result["sides"][edges[0]["key"]])

    def test_plate_sides_get_a_kit_wall_and_no_land(self):
        plates = {"p1": {"x": 0, "y": 0, "z": 0, "terrain": "INDOORS", "text": ""}, "p2": {"x": 1, "y": 0, "z": 0, "terrain": "TUNNEL", "text": ""}}
        edges = [closed("p1", "north"), closed("p2", "south")]
        world, result = run({}, edges, plates)
        self.assertEqual(result["sides"]["p1:north|"]["kit"], "building_wall")
        self.assertEqual(result["sides"]["p2:south|"]["kit"], "rock_wall")

    def test_an_indoors_room_under_the_open_sky_is_no_plate(self):
        # S4 B4: the edge bake says a face's INDOORS room is drawn under the sky (a deathtrap's fall): its side is the land's course, not refused as a plate's
        rooms = {"d": room(0, 0, "INDOORS"), "e": room(1, 0, "INDOORS")}
        roofed, open_sky = closed("d", "north", kit_a={"built": True}), closed("e", "north", outdoors_a=True)      # E2: a roofed room's side has `built` kit facts
        self.assertTrue(sc.plate_pair(pw.make_world(rooms), roofed))
        self.assertFalse(sc.plate_pair(pw.make_world(rooms), open_sky))
        world, result = run(rooms, [open_sky])          # (a roofed room's side is the kit's: side_kits.decide() on its full facts)
        self.assertFalse(result["sides"][open_sky["key"]]["plate"])
        self.assertIn("blocker", result["sides"][open_sky["key"]])

    def test_a_street_side_nothing_states_is_unstated_a_stated_one_is_laid(self):
        """Fable E1+E2: a CITY room's side with no way out and no roofed room facing it (no `built` kit facts) is no plate: closed by nothing
        stated (closure "none", no words) it is unstated, nothing laid; a closure something states (a town's natural rock) is its course."""
        rooms = {"s": room(0, 0, "CITY"), "r": room(2, 0, "CITY"), "t": room(4, 0, "CITY")}
        bare, rock = closed("s", "north", closure_a={"kind": "none", "open_by": "waterfront"}), closed("r", "north", closure_a={"kind": "rock"})
        nobody = closed("t", "north")
        world, result = run(rooms, [bare, rock, nobody])
        self.assertEqual(result["sides"][bare["key"]], {"reason": sc.UNSTATED})
        self.assertFalse(result["sides"][rock["key"]]["plate"])
        self.assertIn("blocker", result["sides"][rock["key"]])
        # FIX.530: a side the edge bake leaves bare with no reason (`open_by`) is never held open: exits decide passage, it gets a course
        self.assertFalse(sc.unstated(world, nobody))
        self.assertNotEqual(result["sides"][nobody["key"]].get("reason"), sc.UNSTATED)

    def test_an_edge_is_a_plates_only_where_every_face_is(self):
        world = pw.make_world({"d": room(0, 0, "INDOORS"), "f": room(1, 0, "FIELD"), "t": room(0, 1, "TUNNEL")})
        self.assertFalse(sc.plate_pair(world, closed("d", "east", "f", "west")))
        self.assertTrue(sc.plate_pair(world, closed("d", "north", "t", "south", kit_a={"built": True}, kit_b={"built": True})))
        self.assertFalse(sc.plate_pair(world, closed("d", "north", "t", "south", outdoors_a=True, kit_a={"built": True}, kit_b={"built": True})))
        self.assertFalse(sc.plate_pair(world, closed("d", "north", "t", "south")))       # Fable E2: no roofed room faces it (no `built` facts): open sky

    def test_a_fence_closure_on_a_city_room_lays_a_fence_course(self):
        # FIX.440: a timber village's yard (a CITY plate) closed by a fence or a hedge is that course, laid (no plate); a stone closure stays the kit's front
        rooms = {"c": room(0, 0, "CITY"), "d": room(1, 0, "CITY"), "e": room(0, 1, "BUILDING"), "i": room(1, 1, "INDOORS")}
        fence = closed("c", "east", "d", "west", closure_a={"kind": "fence"}, closure_b={"kind": "fence"})
        hedge = closed("c", "north", closure_a={"kind": "hedge"})
        stone = closed("e", "east", "i", "west", closure_a={"kind": "stone"}, closure_b={"kind": "fence"})
        mixed = closed("d", "north", "c", "south", closure_a={"kind": "fence"}, closure_b={"kind": "stone"})
        world, result = run(rooms, [fence, hedge, stone, mixed])
        for e, kind in ((fence, "fence"), (hedge, "hedgerow")):
            rec = result["sides"][e["key"]]
            self.assertEqual((rec["blocker"], rec["plate"], rec["by"]), (kind, False, "plate_course"))
        self.assertIsNone(sc.plate_course(world, stone))         # a room indoors keeps its walls
        self.assertIsNone(sc.plate_course(world, mixed))         # a stone closure is the kit's front (side_kits, where a roofed room faces it: E2)

    def test_words_choose_the_kind(self):
        text = "A rotten fence runs along the north. Boulders lie everywhere."
        rooms, edges = field_with_border("FIELD", text)
        world, result = run(rooms, edges)
        self.assertEqual({result["sides"][e["key"]]["blocker"] for e in edges if e["dir_a"] == "north"}, {"fence"})
        self.assertNotEqual(result["sides"]["g0:south|"]["blocker"], "fence")           # the south sentence names nothing

    def test_a_hedge_or_briar_the_words_name_beats_a_landform_they_name_too(self):
        # FIX.490 (5001 north): "narrow gully ... impenetrable briars of the hedge ... barring the way north": the hedge is the blocker, whatever the seed
        for n in range(12):
            text = "Even here with the narrow gully, the cultivators of the hedge keep the impenetrable briars of the hedge barring the way north."
            rooms = {"r%d_%d" % (n, x): room(x, n, "FIELD", text=text) for x in range(3)}
            edges = [closed(r, "north") for r in rooms]
            world, result = run(rooms, edges)
            self.assertLessEqual({result["sides"][e["key"]]["blocker"] for e in edges}, {"hedgerow", "bramble"})      # a barrier, never the gully
        text = "A narrow gully runs along the north."                      # a gully that bars nothing else stays a gully
        rooms, edges = field_with_border("FIELD", text)
        world, result = run(rooms, edges)
        self.assertEqual({result["sides"][e["key"]]["blocker"] for e in edges if e["dir_a"] == "north"}, {"gully"})

    def test_a_sentence_naming_two_sides_gives_each_its_own_clause(self):
        # FIX.403 (Grazing Land 110579): the fence is the south's, the thorns the north's; one sentence named both
        text = "A sturdy wooden fence stands to the south, while dense thorny bushes grow in abundance to the north."
        rooms, edges = field_with_border("FIELD", text)
        world, result = run(rooms, edges)
        self.assertEqual({result["sides"][e["key"]]["blocker"] for e in edges if e["dir_a"] == "south"}, {"fence"})
        self.assertNotIn("fence", {result["sides"][e["key"]]["blocker"] for e in edges if e["dir_a"] == "north"})
        rooms = {"a": room(0, 0, text=text), "b": room(0, -1)}
        world, result = run(rooms, [opening("a", "south", "b", "north", way="door")])
        self.assertEqual(result["sides"]["a:south|b:north"]["enclosure"]["family"], "fence")     # a gate's enclosure reads the same words
        self.assertEqual(side_words.side_sentences("Fields lie to the east; a hedge runs north.", "east"), "fields lie to the east")

    def test_built_kinds_need_words(self):
        for terrain in ("FIELD", "HILLS", "FOREST", "ROAD", "MOUNTAINS"):
            rooms, edges = field_with_border(terrain)
            world, result = run(rooms, edges)
            for e in edges:
                own = sc.FIELD_BUILT if terrain == "FIELD" else ()                  # the fields' own stone walls (the user, 2026-11-05)
                self.assertNotIn(result["sides"][e["key"]]["blocker"], [k for k in sc.BUILT if k not in own], terrain)

    def test_a_drop_is_closed_by_a_face(self):
        rooms = {"hi": room(0, 0, "HILLS", floor=20.0), "lo": room(1, 0, "HILLS", floor=2.0)}
        world, result = run(rooms, [closed("hi", "east", "lo", "west")])
        self.assertEqual(result["sides"]["hi:east|lo:west"]["blocker"], "cliff_face")

    def test_never_nothing_where_the_kind_does_not_fit(self):
        # two city plates leave a 2-unit gap: a crevice or a ridge cannot fit; the fallback still names a kind that does
        rooms = {"a": room(0, 0, "MOUNTAINS"), "b": room(1, 0, "MOUNTAINS")}
        rooms["a"]["text"] = rooms["b"]["text"] = "A deep crevice splits the land to the east. A deep crevice splits the land to the west."
        world, result = run(rooms, [closed("a", "east", "b", "west")])
        rec = result["sides"]["a:east|b:west"]
        self.assertTrue(sc.fits(rec["blocker"], sc.room_for(world, closed("a", "east", "b", "west")), 0.0, False))

    def test_a_course_one_edge_names_is_not_laid_as_a_stretch_on_the_runs_other_edges(self):
        """FIX.1371: a built kind only one edge's words name was a stretch of the whole run, so the natural edges beside it laid a wall."""
        spread = 0
        for x0 in range(0, 60, 3):
            rooms = {"g%d" % x: room(x0 + x, 0, "HILLS") for x in range(8)}
            rooms["g3"]["text"] = "A stone wall runs along the north side."
            edges = [closed(r, "north") for r in rooms]
            world, result = run(rooms, edges)
            spread += sum(1 for r in result["runs"].values() for st in r["stretches"] if st["kind"] in sc.COURSES)
            for e in edges:
                weights, _ = sc.candidates(world, e, drop=0.0)
                laid = {st["kind"] for st in result["sides"][e["key"]]["secondary"]}
                self.assertEqual({k for k in laid if k in sc.COURSES and k not in weights}, set(), (x0, e["key"]))
        self.assertGreater(spread, 0)

    def test_courses_main_kind_and_secondaries(self):
        rooms, edges = field_with_border(n=30)
        world, result = run(rooms, [e for e in edges if e["dir_a"] == "north"])
        self.assertEqual(len(result["runs"]), 1)
        run_ = next(iter(result["runs"].values()))
        self.assertEqual(len(run_["edges"]), 30)
        main_len = sum(sc.CELL for k in run_["edges"] if result["sides"][k]["blocker"] == run_["main"])
        self.assertGreaterEqual(main_len / run_["length"], 0.6)
        for st in run_["stretches"]:
            self.assertGreaterEqual(st["to"] - st["from"], sc.STRETCH[0] - 1e-6)
            self.assertLessEqual(st["to"] - st["from"], sc.STRETCH[1] + 1e-6)
        self.assertLessEqual(sum(s["to"] - s["from"] for s in run_["stretches"]), 0.4 * run_["length"] + 1e-6)
        for k in run_["edges"]:
            d = result["sides"][k]["depth"]
            self.assertTrue(sc.DEPTH[0] - 1e-6 <= d["total"] <= sc.DEPTH[1] + 1e-6)
            self.assertLessEqual(d["a"], sc.DEPTH_MOST_IN)


class ModelBehindASide(unittest.TestCase):
    MODEL = "res://assets/props/made_up.glb"

    def lay(self, model=MODEL, lawn_space="space:house", step=0, ground="WATER"):
        rooms = {"river": room(0, 0, ground), "lawn": room(1, 0)}
        front = opening("river", "east", "inside", "west", way="portal", kind="drawn", closure_a={"kind": "stone"},
                        portal={"face": "a", "space": "space:house", "piece": "house", "look": "model", "by": "front", "model": model})
        back = opening("lawn", "west", "inside", "east", way="portal", kind="drawn", closure_a={"kind": "stone"}, door={"flags": []},
                       portal={"face": "a", "space": lawn_space, "piece": "waymark", "look": "model", "by": "rule"})
        rooms["lawn"]["z"] = step
        _, result = run(rooms, [front, back])
        return result["sides"][back["key"]]

    def test_a_model_standing_from_the_water_across_the_line_is_the_side_no_course_and_no_gate(self):
        rec = self.lay()
        self.assertNotIn("entrance", rec)
        self.assertNotIn("blocker", rec)

    def test_a_side_keeps_its_way_where_no_modelled_house_of_its_space_stands_on_the_line(self):
        for case in ({"model": ""}, {"lawn_space": "space:other"}, {"step": 1}, {"ground": "FIELD"}):
            with self.subTest(case=case):
                self.assertIn("entrance", self.lay(**case))


class GatedHouse(unittest.TestCase):
    def side(self, gated):
        rooms = {"yard": room(0, 0), "in": room(0, -1, "INDOORS")}
        portal = {"face": "a", "space": "space:h", "piece": "house", "look": "model", "by": "hand", "model": "res://x.glb"}
        if gated:
            portal["gated"] = True
        edge = opening("yard", "south", "in", "north", way="portal", kind="drawn", closure_a={"kind": "fence"}, portal=portal)
        return run(rooms, [edge])[1]["sides"][edge["key"]]

    def test_a_gated_portals_fence_runs_both_ways_from_the_gate_to_the_corners(self):
        run_ = self.side(True)["enclosure"]["run"]
        self.assertGreater(run_["left"], 0.0)
        self.assertGreater(run_["right"], 0.0)
        self.assertTrue(run_["to_corner"])

    def test_a_portal_with_a_model_and_no_gate_leaves_its_side_to_the_model(self):
        run_ = self.side(False)["enclosure"]["run"]
        self.assertEqual((run_["left"], run_["right"]), (0.0, 0.0))


class OnFlat(unittest.TestCase):
    """S4 B1: a side re-composed where the final land shows no face (side_compose.on_flat()): no kind whose closing element is the land's step."""
    def test_a_face_kind_takes_a_kind_the_flat_closes_and_keeps_its_course(self):
        rooms, edges = field_with_border(text="A sheer cliff rises to the north.")
        world, out = run(rooms, edges)
        e = edges[0]
        rec = dict(out["sides"][e["key"]], secondary=[{"kind": "ledge", "from": 2.0, "to": 6.0}, {"kind": "bank", "from": 8.0, "to": 12.0}])
        self.assertIn(rec["blocker"], sc.FACE_KINDS)
        flat = sc.on_flat(world, e, rec)
        self.assertNotIn(flat["blocker"], sc.FACE_KINDS)
        self.assertIn(flat["blocker"], sc.CATALOGUE)
        self.assertEqual([st["kind"] for st in flat["secondary"] if st["kind"] != flat["blocker"]], [k for k in ["bank"] if k != flat["blocker"]])
        self.assertEqual((flat["run"], flat["at"], flat["depth"]), (rec["run"], rec["at"], rec["depth"]))
        self.assertEqual(flat, sc.on_flat(world, e, rec), "seeded, stable")

    def test_a_kind_with_no_face_stays(self):
        rooms, edges = field_with_border(text="Thick brambles block the way north.")
        world, out = run(rooms, edges)
        e = edges[0]
        rec = out["sides"][e["key"]]
        self.assertEqual(sc.on_flat(world, e, rec)["blocker"], rec["blocker"])

    def test_a_bodys_fine_kind_and_an_enclosure_lose_their_face(self):
        rooms, edges = field_with_border()
        world, _ = run(rooms, edges)
        e = edges[0]
        self.assertNotIn(sc.on_flat(world, e, {"coarse": "ridge:t", "fine": "cliff_face"})["fine"], sc.FACE_KINDS)
        self.assertEqual(sc.on_flat(world, e, {"enclosure": {"kind": "cliff_face", "family": "rock"}, "entrance": {}})["enclosure"]["kind"],
                         sc.FLAT_OF["cliff_face"])


class InstanceRooms(unittest.TestCase):
    """A room of a local space is not on the world's land: its edges get no pieces and are not listed as the bake's (the client's builders keep them)."""

    def test_land_floors_leave_out_the_rooms_of_local_frames(self):
        height = {"land": 5.0, "inside": 7.0, "small": 6.0, "word": "not a floor"}
        floors = spaces.land_floors(height, {"space:x": {"kind": "portal", "rooms": {"inside": [0, 0, 1, 1, 0, 0.0, 1.0, "----"]}}})
        self.assertEqual(floors, {"land": 5.0, "small": 6.0})

    def test_edge_with_a_face_off_the_land_has_no_pieces_and_no_land_mark(self):
        rooms = {"a": room(0, 0, "FIELD"), "b": room(1, 0, "FIELD"), "in": room(5, 0, "FIELD"), "in2": room(6, 0, "FIELD")}
        edges = [closed("in", "west"), closed("in", "east", "in2", "west"), closed("a", "east", "in", "west", coarse="ridge:1")]
        floors = spaces.land_floors({k: 5.0 for k in rooms}, {"space:in": {"rooms": {"in": [], "in2": []}}})
        world = pw.make_world({k: v for k, v in rooms.items() if k in floors})
        world["plates"] = {}
        result = sc.compose(world, edges)
        for e in edges:
            self.assertEqual(result["sides"][e["key"]], {"reason": "local_space"}, e["key"])
        self.assertEqual(result["counts"]["coarse"], 0)
        self.assertEqual(result["counts"]["blockers"], {})

    def test_a_wall_between_two_storeys_is_each_storeys_own_face(self):
        wall = {"cause": "building", "family": "worked", "plain": False, "built": True, "kit": "rivendell_wall", "look": ""}
        across = {"low": room(0, 0, "FIELD"), "high": room(0, 1, "FIELD")}
        edge = closed("high", "south", "low", "north", kit_a=wall, kit_b=dict(wall, kit="", look="canvas"))
        for rid in across:
            world = pw.make_world({rid: across[rid]})
            world["plates"] = {}
            self.assertEqual(sc.compose(world, [edge])["sides"][edge["key"]], {"reason": "kit_client"}, rid)

    def test_coarse_marks_dropped_off_the_land_but_the_land_bodies_kept(self):
        """The coarse pass plans on every floor (an instance room still holds the land at its cell: the pits verify), but an edge with a
        face off the land keeps no mark."""
        edges = [closed("a", "east", "b", "west", coarse="ridge:1"), closed("a", "east", "in", "west", coarse="ridge:1"),
                 closed("in", "north", coarse="", coarse_why="short")]
        self.assertEqual(cb.unmark_off_land(edges, {"a", "b"}), 2)
        self.assertEqual(edges[0]["coarse"], "ridge:1")
        self.assertNotIn("coarse", edges[1])
        self.assertFalse({"coarse", "coarse_why"} & set(edges[2]))


class Landforms(unittest.TestCase):
    """The rooms' landforms (P1.8, from their words) close their sides with the land's own shape (the user, 2026-11-07, Greenway)."""

    def compose(self, rooms, edges, forms):
        world = pw.make_world(rooms)
        world["plates"], world["landforms"] = {}, forms
        return sc.compose(world, edges)["sides"]

    def test_a_hill_closes_with_land_not_rocks_or_walls(self):
        for terrain in ("HILLS", "FIELD"):
            rooms, edges = field_with_border(terrain, n=12)
            for form in ("crown", "flank", "foot", "hollow"):
                sides = self.compose(rooms, edges, {r: form for r in rooms})
                kinds = Counter(rec.get("blocker") for rec in sides.values())
                self.assertFalse(set(kinds) & {"boulder_field", "crag", "scree", "ledge", "field_fence", "drystone_wall", "ruined_wall"}, (terrain, form, kinds))

    def test_a_closing_drop_between_landforms_is_a_cliff(self):
        rooms = {"a": room(0, 0, "HILLS", floor=10.0), "b": room(1, 0, "HILLS", floor=10.0 + pw.DROP_CLOSES + 1)}
        sides = self.compose(rooms, [closed("a", "east", "b", "west")], {"a": "flank", "b": "crown"})
        self.assertEqual(sides["a:east|b:west"]["blocker"], "cliff_face")

    def test_hill_land_closes_with_land_without_a_landform(self):
        rooms, edges = field_with_border("FIELD", n=12)
        for r in rooms:
            rooms[r]["name"] = "Rolling Hills"                               # named for hills: hill land, no landform of its own
        sides = self.compose(rooms, edges, {})
        kinds = Counter(rec.get("blocker") for rec in sides.values())
        self.assertFalse(set(kinds) & set(sc.GIVE_WAY), kinds)
        rooms, edges = field_with_border("HILLS", n=12)
        world = pw.make_world(rooms)
        world["plates"], world["landforms"], world["hill"] = {}, {}, set(rooms)    # hill country by the area
        kinds = Counter(rec.get("blocker") for rec in sc.compose(world, edges)["sides"].values())
        self.assertFalse(set(kinds) & set(sc.GIVE_WAY), kinds)

    def test_a_hills_closing_drop_is_an_earth_bank_rock_only_where_the_land_is_rock(self):
        for terrain, text, want in (("HILLS", "", "earth_bank"), ("MOUNTAINS", "", "cliff_face"), ("HILLS", "Grey rocks jut from the slope.", "cliff_face")):
            rooms = {"a": dict(room(0, 0, terrain, floor=10.0 + pw.DROP_CLOSES + 1, text=text), name="On the Small Hill"),
                     "b": dict(room(1, 0, "FIELD", floor=10.0), name="Grassland")}
            sides = self.compose(rooms, [closed("a", "east", "b", "west")], {})
            self.assertEqual(sides["a:east|b:west"]["blocker"], want, (terrain, text))

    def test_words_still_name_a_fence_on_a_hill(self):
        rooms, edges = field_with_border("HILLS", text="A fence runs along the north.", n=4)
        sides = self.compose(rooms, edges, {r: "crown" for r in rooms})
        self.assertTrue(all(sides[e["key"]]["blocker"] == "fence" for e in edges if e["dir_a"] == "north"))


class Canopy(unittest.TestCase):
    """FEAT.67 P2.2 S3.1: a room up a tree (found.json bake.aloft) is closed by its canopy at the platform, whatever the words or terrain."""

    def test_an_aloft_rooms_sides_are_its_canopy_at_its_floor(self):
        rooms = {"t": room(0, 0, floor=10.4, text="A hedge runs along the north."), "g": room(1, 0, floor=6.7)}
        edges = [closed("t", "north"), closed("t", "east", "g", "west"), closed("g", "north")]
        world = pw.make_world(rooms)
        world["plates"], world["aloft"] = {}, {"t"}
        sides = sc.compose(world, edges)["sides"]
        for key in ("t:north|", "t:east|g:west"):
            rec = sides[key]
            self.assertEqual((rec["blocker"], rec["by"], rec["secondary"], rec["platform"]), ("canopy", "aloft", [], 10.4), key)
        self.assertEqual(sides["t:east|g:west"]["into"], -1.0)       # into face a, the tree's room
        self.assertNotEqual(sides["g:north|"]["blocker"], "canopy")

    def test_an_aloft_rooms_side_under_a_woods_body_is_its_canopy(self):
        rooms = {"t": room(0, 0, terrain="FOREST", floor=10.4), "g": room(1, 0, terrain="FOREST", floor=6.7)}
        edges = [closed("t", "north", coarse="forest:0.0.0"), closed("g", "north", coarse="forest:0.0.0")]
        world = pw.make_world(rooms)
        world["plates"], world["aloft"] = {}, {"t"}
        sides = sc.compose(world, edges)["sides"]
        self.assertEqual((sides["t:north|"]["blocker"], sides["t:north|"]["platform"]), ("canopy", 10.4))
        self.assertEqual(sides["g:north|"]["coarse"], "forest:0.0.0")

    def test_a_way_out_of_a_tree_room_is_the_canopy_with_a_gap(self):
        rooms = {"t": room(0, 0, floor=10.4), "g": room(1, 0, floor=6.7)}
        world = pw.make_world(rooms)
        world["plates"], world["aloft"] = {}, {"t"}
        for kind in ("opening", "open"):
            way = opening("t", "east", "g", "west", kind=kind)
            rec = sc.compose(world, [way])["sides"][way["key"]]
            self.assertEqual((rec["blocker"], rec["platform"], rec["entrance"]["type"], rec["entrance"]["along"]), ("canopy", 10.4, "gap", 0.0), kind)

    def test_a_way_out_of_a_room_with_no_exit_there_or_a_secret_keeps_the_canopy_whole_or_unplanned(self):
        rooms = {"t": room(0, 0, floor=10.4), "g": room(1, 0, floor=6.7)}
        world = pw.make_world(rooms)
        world["plates"], world["aloft"] = {}, {"t"}
        shut = opening("t", "east", "g", "west", kind="open", exit_a=False)
        self.assertNotIn(shut["key"], sc.compose(world, [shut])["sides"])      # a one-way floor from the room across: nothing to build
        secret = opening("t", "east", "g", "west", discovery={"secret": True})
        ent = sc.compose(world, [secret])["sides"][secret["key"]]["entrance"]
        self.assertEqual(ent["state"], "secret")

    def test_no_aloft_list_no_canopy(self):
        rooms, edges = field_with_border()
        world = pw.make_world(rooms)
        world["plates"], world["aloft"] = {}, set()
        self.assertFalse(any(r.get("blocker") == "canopy" for r in sc.compose(world, edges)["sides"].values()))


class Stacked(unittest.TestCase):
    """FIX.411: rooms drawn in one cell and storey whose floors stand a wall's height or more apart (a tree-top over the wood under it) each have
    their own sides, planned at their own floor; nearer than that they are one room's sides (one plan per side)."""

    def stack(self, apart):
        rooms = {"low": room(0, 0, terrain="FOREST", floor=10.0), "top": room(0, 0, terrain="FOREST", floor=10.0 + apart), "w": room(-1, 0, floor=9.0)}
        edges = [closed("low", "north"), closed("low", "south"), closed("low", "west", "w", "east"), closed("w", "north"), closed("w", "south")]
        edges += [closed("top", s) for s in ("north", "south", "west", "east")]
        world = pw.make_world(rooms)
        world["plates"], world["aloft"] = {}, {"top"}
        return sc.compose(world, edges)["sides"]

    def test_both_rooms_of_a_stacked_cell_get_their_own_sides(self):
        sides = self.stack(pw.DECK_APART + 0.5)
        for s in ("north", "south", "west", "east"):
            rec = sides["top:%s|" % s]
            self.assertEqual((rec["blocker"], rec["platform"], rec.get("same_as")), ("canopy", 10.0 + pw.DECK_APART + 0.5, None), s)
        for key in ("low:north|", "low:south|", "low:west|w:east"):
            self.assertNotEqual(sides[key]["blocker"], "canopy", key)
            self.assertIsNone(sides[key].get("same_as"), key)
        runs = {sides["top:north|"]["run"], sides["low:north|"]["run"]}
        self.assertEqual(len(runs), 2)                     # the upper room's sides are no run of the land's under it

    def test_rooms_nearer_than_a_wall_share_the_sides_but_a_tree_rooms_canopy_is_its_own(self):
        sides = self.stack(pw.DECK_APART - 0.5)
        shared = [k for k in ("top:north|", "low:north|") if sides[k].get("same_as")]
        self.assertTrue(all(sides[k]["blocker"] != "canopy" for k in shared))     # whichever twin is shared, it is not the tree room's leaves
        self.assertEqual(sides["top:north|"]["blocker"], "canopy")                   # the tree room's side is its canopy at the platform, never its twin's course
        self.assertIsNone(sides["top:north|"].get("same_as"))

    def test_a_tree_rooms_side_whose_twin_is_a_kit_wall_is_its_own_canopy(self):
        world = pw.make_world({"low": room(0, 0, floor=10.0), "top": room(0, 0, floor=10.0 + pw.DECK_APART - 0.5)})
        world["plates"], world["aloft"] = {}, {"top"}
        kit = {"blocker": "kit_wall", "by": "kit", "run": None, "i": 0, "at": [0.0, 16.0], "forward": True, "seed": 1}
        rec = sc.canopy_twin(world, closed("top", "west"), kit)          # the kit wall stands at the room below's floor; the leaves at the platform
        self.assertEqual((rec["blocker"], rec["platform"], rec.get("same_as")), ("canopy", 10.0 + pw.DECK_APART - 0.5, None))
        self.assertIsNone(sc.canopy_twin(world, closed("top", "west"), {"reason": "local_space"}))

    def test_drawn_floor_is_the_stand(self):
        rows = {"a": {"floor": 5.0, "stand": 9.6, "level": 5.0}, "b": {"floor": 5.0, "level": 5.0}, "c": {"floor": 5.0}, "d": {"floor": 5.0}}
        levels = {"b": {"lift": 4.6}, "c": {"lift": 4.6}, "d": {"lift": 0.1}}
        self.assertEqual(spaces.drawn_floors(rows, levels), {"a": 9.6, "b": 5.0, "c": 9.6, "d": 5.0})   # c: before the planes stage, lifted by its offset
        self.assertEqual(spaces.drawn_floors({"a": {"floor": 5.0}}, fixed={"br": {"floor": 3.0, "kind": "bridge"}}), {"a": 5.0, "br": 3.0})   # a deck
        dug = {"e": {"lift": -1.9, "storey": -1}, "f": {"lift": -1.9}}
        self.assertEqual(spaces.drawn_floors({"e": {"floor": 5.0}, "f": {"floor": 5.0}}, dug), {"e": 3.1, "f": 5.0})   # e: a cellar, dug under its land (FIX.716)


class RoofRooms(unittest.TestCase):

    def upper(self, built=True, text="", terrain="INDOORS", under=True, name=""):
        rooms = {"low": room(0, 0, "INDOORS", floor=10.0), "top": room(0, 0, terrain, floor=10.0 + pw.DECK_APART + 0.5, text=text)}
        if not under:
            rooms["low"]["x"] = 5
        rooms["top"].update(built=built, name=name)
        edges = [closed("top", s) for s in ("north", "south", "west", "east")]
        _, result = run(rooms, edges)
        return [result["sides"][e["key"]] for e in edges]

    def test_a_built_room_over_another_gets_the_buildings_low_edge(self):
        for name, low in (("A Room", KERB_LOW), ("A Tower", PARAPET_LOW)):
            for rec in self.upper(name=name):
                self.assertEqual((rec["blocker"], rec["low"], rec["secondary"]), ("kit_wall", low, []), name)

    def test_a_natural_room_over_another_keeps_its_banks(self):
        self.assertTrue(all("blocker" in rec for rec in self.upper(built=False, terrain="UNDERWATER")))

    def test_a_built_room_on_the_ground_is_closed_as_before(self):
        self.assertTrue(all("blocker" in rec for rec in self.upper(under=False)))

    def test_what_the_words_name_still_stands_on_a_roof(self):
        recs = self.upper(text="A neat hedge grows to the north.")
        self.assertEqual(recs[0].get("blocker"), "hedgerow")
        self.assertEqual([rec.get("blocker") for rec in recs[1:]], ["kit_wall"] * 3)

    def test_a_built_place_keeps_its_course_on_a_roof(self):
        self.assertTrue(all(rec.get("blocker") in sc.BUILT for rec in self.upper(text="You are standing in a walled garden.")))

    def test_a_course_dressed_with_grass_does_not_stand_on_an_upper_floor(self):
        with mock.patch.object(sc, "PLACE_KINDS", {"fence": 1.0}):
            upper = self.upper(text="You are standing in a muddy farmyard.")
            ground = self.upper(text="You are standing in a muddy farmyard.", under=False)
        self.assertEqual({rec.get("blocker") for rec in upper}, {"kit_wall"})
        self.assertEqual({rec.get("blocker") for rec in ground}, {"fence"})

    def test_what_is_seen_elsewhere_is_not_this_rooms_edge(self):
        for text in ("Below you, the city lies quietly, with the ruined western part and the rebuilt eastern part.",
                     "To the far south small fences surrounding cultivated fields can be spotted."):
            self.assertEqual({rec.get("blocker") for rec in self.upper(text=text)}, {"kit_wall"}, text)

    def test_a_view_below_leaves_the_rooms_own_railing_on_every_side(self):
        here = {"text": "A small table stands here. A railing of brightly polished steel surrounds the patio, and below you can see the courtyard."}
        for side in ("north", "east", "south", "west"):
            self.assertIn("railing", sc.sentences_for(here, side, sc.words.ELSEWHERE), side)

    def test_a_far_clause_leaves_the_rooms_own_railing_on_every_side(self):
        here = {"text": "A railing surrounds the patio, and in the distance a tower stands."}
        for side in ("north", "east", "south", "west"):
            said = sc.sentences_for(here, side, sc.words.ELSEWHERE)
            self.assertIn("railing", said, side)
            self.assertNotIn("tower", said, side)

    def test_a_thing_seen_from_afar_is_no_course_of_this_room(self):
        for side, text in (("south", "A ruined village of some kind can be seen just to the south of here, bordering the river."),
                           ("south", "Looking south you see a ruined shack that seems to have been the home of a farmer once."),
                           ("north", "North of here you see an old and partly ruined shack."),
                           ("west", "However, beyond this slope, to the west, a high hedge can be seen, beyond which a garden has been laid out."),
                           ("north", "The road bends to avoid an outcrop to the north atop which can be seen the crumbling walls of an ancient castle.")):
            said = sc.sentences_for({"text": text}, side, sc.words.ELSEWHERE)
            self.assertEqual([kind for kind, rx in sc.WORD_RES if kind in sc.BUILT and rx.search(said)], [], text)

    def test_words_about_elsewhere_are_known_across_a_line_break(self):
        here = {"text": "To the north a ruined wall can be seen in the\ndistance."}
        said = sc.sentences_for(here, "north", sc.words.ELSEWHERE)
        self.assertNotIn("ruined", said)

    def test_a_way_whose_side_the_hand_leaves_open_gets_no_course_by_its_terrain(self):
        rooms = {"w": room(0, 0, "FOREST"), "c": room(1, 0, "CITY")}
        way = opening("w", "east", "c", "west")
        for stated, runs in ((frozenset(), True), (frozenset({("c", "west")}), False)):
            world = pw.make_world(rooms)
            world.update(plates={}, hand_open=stated)
            run_of = sc.compose(world, [way])["sides"][way["key"]]["enclosure"]["run"]
            self.assertEqual(run_of["left"] > 0.0 and run_of["to_corner"], runs)

    def test_a_way_the_bake_keeps_covered_keeps_its_course_where_the_hand_leaves_the_side_open(self):
        rooms = {"w": room(0, 0, "FOREST"), "c": room(1, 0, "CITY")}
        way = opening("w", "east", "c", "west", discovery={"secret": True})
        runs = []
        for stated in (frozenset(), frozenset({("c", "west")})):
            world = pw.make_world(rooms)
            world.update(plates={}, hand_open=stated)
            runs.append(sc.compose(world, [way])["sides"][way["key"]]["enclosure"]["run"])
        self.assertTrue(runs[0]["to_corner"] and runs[0]["left"] > 0.0)
        self.assertEqual(runs[1], runs[0])

    def test_a_side_left_open_keeps_its_course_at_a_door_and_where_the_words_name_it(self):
        for text, more in (("", {"door": {"names": ["", ""], "flags": []}}), ("A thick hedge stands to the west.", {})):
            rooms = {"w": room(0, 0, "FOREST"), "c": room(1, 0, "CITY", text=text)}
            way = opening("w", "east", "c", "west", **more)
            runs = []
            for stated in (frozenset(), frozenset({("c", "west")})):
                world = pw.make_world(rooms)
                world.update(plates={}, hand_open=stated)
                runs.append(sc.compose(world, [way])["sides"][way["key"]]["enclosure"])
            self.assertTrue(runs[0]["run"]["to_corner"] and runs[0]["run"]["left"] > 0.0, text)
            self.assertEqual(runs[1], runs[0], text)

    def test_a_wood_seen_far_off_does_not_make_a_bare_field_an_enclosure(self):
        text = ("At low points in the landscape the horizon is limited to the surrounding grasses; on the high points one could see little\n"
                "to break the unchanging plains other than the hazy shadow of a large forest far\nto the northwest.")
        self.assertFalse(sc.is_place({"text": text}))

    def test_the_crumbling_wood_of_a_stump_is_no_ruined_wall(self):
        said = "others have little left besides a ring of crumbling wood\nrising from the edges of a small depression."
        self.assertEqual([kind for kind, rx in sc.WORD_RES if kind in sc.BUILT and rx.search(said)], [])

    def test_crumbling_rock_is_no_ruined_wall(self):
        for text in ("Its flanks are made of dark crumbling rock.", "A crumbling limestone bluff rises here.",
                     "The sandy banks have mostly crumbled.", "Ledges of crumbling stone make travel hard."):
            said = sc.sentences_for({"text": "To the east, " + text[0].lower() + text[1:]}, "east")
            self.assertEqual([kind for kind, rx in sc.WORD_RES if kind == "ruined_wall" and rx.search(said)], [], text)

    def test_a_crumbling_wall_is_still_a_ruined_wall(self):
        for text in ("a crumbling stone wall blocks the way.", "a crumbling rock wall seems to stand there.",
                     "the walls have crumbled long ago.", "old crumbling battlements look down on the rocky ground.",
                     "a crumbling stone\nwall cuts across the plains.", "piles of crumbling granite bricks are all that stands."):
            said = sc.sentences_for({"text": "To the east, " + text}, "east")
            self.assertIn("ruined_wall", [kind for kind, rx in sc.WORD_RES if rx and rx.search(said)], text)

    def test_a_wall_seen_here_is_still_this_rooms(self):
        for side, kind, text in (("north", "ruined_wall", "To the north you see a crumbling stone wall."),
                                 ("north", "ruined_wall", "A crumbling stone wall can be seen to the north, on top of the bank."),
                                 ("north", "ruined_wall", "A ruined cottage stands to the north."),
                                 ("west", "hedgerow", "To the west a tall hedge can be seen.")):
            said = sc.sentences_for({"text": text}, side, sc.words.ELSEWHERE)
            self.assertIn(kind, [name for name, rx in sc.WORD_RES if rx and rx.search(said)], text)

    def test_what_runs_far_from_here_still_stands_here(self):
        recs = self.upper(text="A hedge stretches far to the north.")
        self.assertEqual(recs[0].get("blocker"), "hedgerow")

    def test_a_place_takes_no_course_from_what_is_seen_elsewhere(self):
        rooms = {"yard": room(0, 0, text="You are standing in a muddy farmyard. A ruined wall can be seen in the distance.")}
        self.assertEqual(sc.place_courses(rooms)["yard"][1], "place")

    def test_a_place_is_not_made_by_words_about_elsewhere(self):
        self.assertFalse(sc.is_place({"text": "To the far south small fences surrounding cultivated fields can be spotted."}))
        self.assertTrue(sc.is_place({"text": "A heap of bones lies in the far southwest corner and a fence surrounds you."}))


class FarHedgesAndWalls(unittest.TestCase):
    def test_eastward_and_the_like_name_a_side(self):
        for side, word in (("north", "northward"), ("south", "southwards"), ("east", "eastward"), ("west", "westwards")):
            said = side_words.side_sentences("%s a tall hedgerow runs." % word.capitalize(), side)
            self.assertIn("hedgerow", said, word)

    def test_a_far_clause_after_whilst_leaves_the_near_side_its_hedge(self):
        text = ("Eastward, beyond a tall hedgerow, a barren plain opens out before you, "
                "whilst to the south, in the far distance, the road meets a river.")
        self.assertIn("hedgerow", side_words.near_sentences(text, "east"))
        self.assertNotIn("hedgerow", side_words.near_sentences(text, "south"))

    def test_what_is_not_far_is_here(self):
        for side, text in (("north", "Not far to the north are the walls."),
                           ("north", "A stair in the north wall leads up not too far\naway."),
                           ("west", "Not too far west of here, the wall ends."),
                           ("south", "High on the broad southern wall, you can see far away.")):
            self.assertIn("wall", side_words.near_sentences(text, side), text)

    def test_a_hedge_seen_far_off_is_no_hedge_between_two_rooms(self):
        rooms = {"a": {"text": "You can see the hedge far north."}, "b": {"text": "The hedge lies far to the south."}}
        self.assertFalse(pw.both_say_hedge(rooms, "a", "b", "north"))
        rooms = {"a": {"text": "A hedge runs to the north."}, "b": {"text": "A hedge runs to the south."}}
        self.assertTrue(pw.both_say_hedge(rooms, "a", "b", "north"))

    def test_a_town_side_takes_no_wall_from_a_wall_seen_far_off(self):
        edge = {"a": "a", "dir_a": "north"}
        for text, walled in (("Far to the north a city wall can be seen.", False), ("A city wall rises to the north.", True)):
            got = side_houses.what({"rooms": {"a": {"text": text, "terrain": "CITY"}}}, edge)
            self.assertEqual(got == side_houses.WALL_COURSE, walled, text)
            self.assertEqual(town_ring.named_below({"text": text}) == ("north",), walled, text)


class NoBuiltWall(unittest.TestCase):
    def test_a_wall_made_of_water_fire_mist_trees_or_thorn_is_no_wall(self):
        for text in ("A wall made of water blocks passage northward.", "To the north rises a wall of fire.",
                     "A wall of solid mist stands to the north.", "North of here is a wall of trees.", "A wall of thorns grows to the north."):
            self.assertNotIn("wall", side_words.near_sentences(text, "north"), text)
        for text in ("To the north is a wall of small thorny bushes.", "A wall of tree trunks stands to the north.",
                     "A wall of grey stone stands to the north."):
            self.assertIn("wall", side_words.near_sentences(text, "north"), text)


class BuiltPlaces(unittest.TestCase):
    """A built place (a yard, court, garden its words put you in, or one they say something encloses) is closed by ONE built course on every side."""

    def kinds(self, text, terrain="FIELD", n=6):
        rooms, edges = field_with_border(terrain, text=text, n=n)
        _, result = run(rooms, edges)
        return [result["sides"][e["key"]] for e in edges]

    def test_a_farmyard_has_one_built_course(self):
        recs = self.kinds("You are standing in a muddy farmyard. Chickens peck at the ground.")
        self.assertEqual(len({r["blocker"] for r in recs}), 1, recs)
        self.assertIn(recs[0]["blocker"], sc.BUILT)
        self.assertTrue(all(r["by"] == "place" and r["secondary"] == [] for r in recs))

    def test_two_places_apart_may_differ_but_each_is_one(self):
        rooms, edges = field_with_border(text="You are standing in a muddy farmyard.", n=3)
        far = {"h%d" % x: room(x + 10, 0, text="You stand in a walled garden.") for x in range(3)}
        rooms.update(far)
        edges += [closed(r, "north") for r in far]
        _, result = run(rooms, edges)
        for group in ("g", "h"):
            self.assertEqual(len({rec["blocker"] for k, rec in result["sides"].items() if k.startswith(group)}), 1, group)

    def test_the_words_name_the_course(self):
        recs = self.kinds("You stand in a small garden. A neat hedge keeps the sheep out.")
        self.assertEqual({r["blocker"] for r in recs}, {"hedgerow"})

    def test_a_seeded_course_gives_way_where_the_words_name_the_land(self):
        recs = self.kinds("You are standing in a muddy farmyard. The north side is a steep grassy bank.")
        north = [r for r in recs if r["run"].endswith(",n")]
        self.assertFalse(any(r["by"] == "place" for r in north), north)

    def test_land_that_surrounds_is_no_built_place(self):
        """Nan Duin 297: "the great forests that surround it" is the land, not a yard: no seeded hedge or wall by place."""
        recs = self.kinds("The river meanders through the great forests that surround it. Hills encircle the vale.")
        self.assertFalse(any(r.get("by") == "place" for r in recs))
        self.assertTrue(sc.is_place({"text": "A tall stone wall surrounds the yard."}))
        self.assertTrue(sc.is_place({"text": "A six feet high stone wall completes the enclosure."}))

    def test_the_land_about_a_room_is_no_enclosure(self):
        for text in ("A small dirt road cuts through the surrounding fields.",
                     "Poor soil is evident in the surroundings.",
                     "The surrounding lands are quiet.",
                     "You are surrounded by plains to your east and your west.",
                     "Tall grasses surround you."):
            self.assertFalse(sc.is_place({"text": text}), text)
        for text in ("Lush hedgerows separate these plots from the surrounding countryside.",
                     "A surrounding stonefence stands here.",
                     "You are surrounded on all sides by tall tents."):
            self.assertTrue(sc.is_place({"text": text}), text)

    def test_open_country_is_no_place(self):
        recs = self.kinds("The grass waves in the wind. A farm lies far to the north.")
        self.assertFalse(any(r.get("by") == "place" for r in recs))


class Entrances(unittest.TestCase):
    def setup(self, **kw):
        rooms = {"a": room(0, 0, "FIELD"), "b": room(1, 0, "FIELD"), "c": room(0, 1, "FIELD"), "d": room(0, -1, "FIELD")}
        edges = [opening("a", "east", "b", "west", **kw), closed("a", "north", "c", "south"), closed("a", "south", "d", "north"),
                 closed("b", "north"), closed("b", "south")]
        return run(rooms, edges)

    def test_t7_one_entrance_one_plan_point_from_both_faces(self):
        for way in ("gap", "door", "gate", "arch", "ford", "stile", "hidden", "cleft"):
            world, result = self.setup(way=way)
            rec = result["sides"]["a:east|b:west"]
            self.assertEqual(rec["enclosure"]["gaps"], 1)
            ent = rec["entrance"]
            fa, fb = ent["faces"]["a"], ent["faces"]["b"]
            ra, rb = world["rooms"][fa["room"]], world["rooms"][fb["room"]]
            wa = (fa["local"][0] + (ra["x"] + 0.5) * sc.CELL, fa["local"][1] + (ra["y"] + 0.5) * sc.CELL)
            wb = (fb["local"][0] + (rb["x"] + 0.5) * sc.CELL, fb["local"][1] + (rb["y"] + 0.5) * sc.CELL)
            self.assertAlmostEqual(wa[0], wb[0], 2)
            self.assertAlmostEqual(wa[1], wb[1], 2)
            self.assertAlmostEqual(wa[0], ent["at"][0], 2)
            self.assertGreater(ent["width"], 0.0)
            self.assertLessEqual(ent["width"], 3.2)

    def test_t7_every_opening_and_drawn_edge_has_an_entrance(self):
        rooms = {"a": room(0, 0), "b": room(1, 0)}
        edges = [opening("a", "east", "b", "west"), dict(opening("a", "north", "sp1", "south", way="portal"), kind="drawn", passage="into-space")]
        world, result = run(rooms, edges)
        for e in edges:
            rec = result["sides"][e["key"]]
            self.assertIn("entrance", rec)
            self.assertEqual(rec["kind"], e["kind"])
        self.assertNotIn("b", result["sides"][edges[1]["key"]]["entrance"]["faces"])       # the space's face is its own frame
        self.assertEqual(result["counts"]["openings"], 2)

    def test_t8_enclosure_runs_to_the_corner_and_at_least_three_units(self):
        for way in ("gap", "gate", "door", "arch"):
            world, result = self.setup(way=way)
            run_ = result["sides"]["a:east|b:west"]["enclosure"]["run"]
            self.assertTrue(run_["to_corner"])
            self.assertGreaterEqual(min(run_["left"], run_["right"]), sc.ENTRANCE_RUN_LEAST)
            self.assertAlmostEqual(run_["left"] + run_["right"] + result["sides"]["a:east|b:west"]["entrance"]["width"], sc.CELL, 2)

    def test_t8_the_enclosure_joins_the_closed_course_beside_it(self):
        rooms = {"a": room(0, 0, "FIELD"), "b": room(1, 0, "FIELD"), "c": room(0, 1, "FIELD", text="A hedge runs along the south.")}
        edges = [dict(opening("a", "east", "b", "west", way="gate"), closure_a={"kind": "fence", "named": True}),
                 closed("a", "north", "c", "south"), closed("b", "north")]
        world, result = run(rooms, edges)
        rec = result["sides"]["a:east|b:west"]
        self.assertEqual(rec["enclosure"]["family"], "fence")
        neighbour = result["sides"]["b:north|"]
        joined = [j for j in neighbour.get("joins", []) if j["opening"] == "a:east|b:west"]
        if neighbour["family"] != "fence":
            self.assertTrue(joined)
            self.assertGreater(joined[0]["units"], 0.0)

    def test_a_rock_side_takes_no_built_join_but_a_green_or_flat_side_keeps_it(self):
        """FIX.1371: a fence hung on a rock side at an opening's corner stands in the air; a bramble or shore side keeps the corner course so no gap opens."""
        rooms = {"a": room(0, 0, "HILLS"), "b": room(1, 0, "HILLS"), "c": room(0, 1, "HILLS")}
        edges = [dict(opening("a", "east", "b", "west", way="gate"), closure_a={"kind": "fence", "named": True}),
                 closed("a", "north", "c", "south"), closed("b", "north")]
        world, result = run(rooms, edges)
        neighbour = result["sides"]["b:north|"]
        for blocker, kept in (("cliff_face", False), ("boulder_field", False), ("ridge", False), ("steep_hillside", False), ("bramble", True), ("shore", True), ("forest_edge", True)):
            self.assertEqual(sc.closes_corner(blocker), not kept, blocker)
        taken = sc.small.join_kind(neighbour["blocker"], "fence", sc.JOIN_COURSES)
        joined = [j for j in neighbour.get("joins", []) if j["opening"] == "a:east|b:west"]
        self.assertEqual(bool(joined), not sc.closes_corner(neighbour["blocker"]) or taken not in sc.JOIN_COURSES or taken == "hedgerow")

    def test_a_buildings_back_does_not_run_on_round_the_corner(self):
        rooms = {"a": room(0, 0, "CITY"), "b": room(1, 0, "FIELD"), "c": room(0, 1, "CITY")}
        way = dict(opening("a", "east", "b", "west", way="gate"), closure_a={"kind": "stone"}, door={"name": "door"})
        with unittest.mock.patch.object(sc.small, "join_kind", return_value="building_back"):
            _, result = run(rooms, [way, closed("a", "north", "c", "south"), closed("b", "north")])
        self.assertFalse([j for s in result["sides"].values() for j in s.get("joins", []) if j["kind"] == "building_back"])

    def test_a_secret_is_drawn_as_its_enclosure_with_a_leaf_secret(self):
        world, result = self.setup(way="door", discovery={"secret": True, "hidden": True})
        rec = result["sides"]["a:east|b:west"]
        self.assertTrue(rec["secret"])
        self.assertEqual(rec["entrance"]["state"], "secret")

    def test_water_passage_is_a_bank_enclosure(self):
        world, result = self.setup(way="ford", passage="water")
        self.assertEqual(result["sides"]["a:east|b:west"]["enclosure"]["family"], "water")

    def test_a_plate_opening_is_in_the_plate_frame(self):
        plates = {"p1": {"x": 0, "y": 0, "z": 0, "terrain": "INDOORS", "text": ""}, "p2": {"x": 1, "y": 0, "z": 0, "terrain": "INDOORS", "text": ""}}
        world, result = run({}, [opening("p1", "east", "p2", "west", way="door")], plates)
        rec = result["sides"]["p1:east|p2:west"]
        self.assertEqual(rec["frame"], "plate")
        self.assertEqual(rec["enclosure"]["family"], "front")
        self.assertIn("entrance", rec)

    def test_a_void_edge_is_composed_like_a_closed_one(self):
        rooms = {"a": room(0, 0)}
        edges = [{"a": "a", "b": "", "dir_a": "south", "kind": "void", "key": "a:south|"}]
        world, result = run(rooms, edges)
        rec = result["sides"]["a:south|"]
        self.assertIn("blocker", rec)
        self.assertTrue(rec["void"])
        self.assertEqual(result["counts"]["void_composed"], 1)

    def test_lone_tree_is_never_a_main_kind(self):
        rooms, edges = field_with_border("FOREST")
        world, result = run(rooms, edges)
        self.assertNotIn("lone_tree", result["counts"]["blockers"])
        self.assertIn("secondaries", result["counts"])


if __name__ == "__main__":
    unittest.main()


class EntranceRules(unittest.TestCase):
    """sc.entrance_rule(), the user's R1, R2 and R7 (2026-11-08) on an entrance's type, leaf and family; the pieces are tests/test_side_pieces.py's."""

    def test_r1_a_door_through_a_hedge_or_into_a_wood_is_a_gap_that_keeps_its_leaf_unless_the_words_name_a_gate(self):
        for family in sc.FIELD_FAMILIES:
            self.assertEqual(sc.entrance_rule("doorway", "closed", family, "", {})[:3], ("gap", "closed", family))
            self.assertEqual(sc.entrance_rule("gate", "closed", family, "", {})[:3], ("gap", "none", family))     # no door, no gate words: nothing to hang
            self.assertEqual(sc.entrance_rule("doorway", "closed", family, "a wooden gate", {})[0], "gate")
            self.assertEqual(sc.entrance_rule("gap", "none", family, "a stile crosses the hedge", {})[0], "stile")

    def test_r1_a_locked_door_keeps_its_leaf_and_a_secret_is_never_judged(self):
        self.assertEqual(sc.entrance_rule("doorway", "locked", "hedge", "", {})[:3], ("gap", "locked", "hedge"))

    def test_c3_a_door_in_a_built_wall_or_rock_is_not_judged(self):
        for family in ("front", "rock"):
            self.assertEqual(sc.entrance_rule("doorway", "closed", family, "", {})[0], "doorway")

    def test_c3_a_door_or_gate_in_a_low_wall_is_its_gap_with_the_leaf(self):
        for family in sc.LOW_WALLS:
            for etype in ("doorway", "gate"):
                self.assertEqual(sc.entrance_rule(etype, "locked", family, "", {})[:2], ("gap", "locked"), (family, etype))
            self.assertEqual(sc.entrance_rule("doorway", "closed", family, "a gate", {})[0], "gate", family)     # a gate the words name stands in the wall
            self.assertEqual(sc.entrance_rule("gap", "none", family, "", {})[:2], ("gap", "none"), family)

    def test_c3_a_portal_door_in_a_field_course_hangs_in_a_gap(self):
        door = {"door": {"names": ["", ""], "flags": []}}
        for family in sc.GATE_FAMILIES:
            self.assertEqual(sc.door_leaf(door, "portal", "closed", family), ("gap", "closed"), family)
        self.assertEqual(sc.door_leaf(door, "portal", "closed", "wall", "lay"), ("portal", "closed"))      # a kit wall's doorway is the kit's
        self.assertEqual(sc.door_leaf(door, "portal", "closed", "rock"), ("portal", "closed"))             # a rock face: the place's front
        self.assertEqual(sc.door_leaf({"door": None}, "portal", "closed", "hedge"), ("portal", "closed"))  # no door: nothing hangs
        self.assertEqual(sc.door_leaf(door, "portal", "secret", "hedge"), ("portal", "secret"))            # D4

    def test_r7_a_named_gate_with_no_course_gets_a_hedge_or_its_words_fence(self):
        self.assertEqual(sc.entrance_rule("gate", "closed", "rock", "a gate", {})[2], "hedge")
        self.assertEqual(sc.entrance_rule("gate", "closed", "wood", "a gate", {"fence": 8.0})[2], "fence")
        self.assertEqual(sc.entrance_rule("doorway", "closed", "bank", "a gate", {}, ("fence", "none"))[2], "fence")

    def test_r2_a_named_arch_gets_walls_of_its_words_material_unless_it_stands_free_or_in_a_course(self):
        flank = lambda said, family="wood", by="terrain": sc.entrance_rule("archway", "none", family, said, {}, (), by)[3]
        self.assertEqual(flank("an archway leads south")["kind"], sc.FIELD_WALL)
        self.assertEqual(flank("a great archway formed from stooped trees")["kind"], "forest_edge")
        self.assertEqual(flank("a carved, wooden arch")["kind"], "palisade")
        self.assertEqual(flank("a crumbling archway")["kind"], "ruined_wall")
        self.assertIsNone(flank("a free-standing archway"))
        self.assertIsNone(flank("an archway", "wall", "neighbours"))
        self.assertIsNone(flank("an archway", "hedge", "words"))
        self.assertIsNotNone(flank("an archway", "fence", "terrain"))
        self.assertIsNone(flank("", "fence", "terrain"), "an arch no words name (a prop's, a kit's) stands in its course: no town wall stubs")
        self.assertIsNone(flank("a cute little fence blocks your way north", "fence", "terrain"))


def door_look(leaf="plank", material="timber", **more):
    """An edge bake door with its baked look (DoorLook, edges.json.gz `door`)."""
    return dict({"names": ["", ""], "flags": [], "size": 1.0, "leaf": leaf, "material": material}, **more)


class EntranceLook(unittest.TestCase):
    """FEAT.217: the plan's entrance carries the frame of its door and the edge step's leaf it frames; the leaf in its course is the way record's (way_records.set_walls())."""
    KEY = "a:east|b:west"

    def plan(self, **kw):
        return Entrances.setup(None, **kw)[1]["sides"][self.KEY]["entrance"]

    def test_a_door_in_a_hedge_or_a_low_wall_stands_under_a_field_gates_posts_with_the_edge_steps_leaf(self):
        for words in ("A thick hedge runs here.", "A low dry-stone wall runs here."):
            rooms = {"a": room(0, 0, "FIELD", text=words), "b": room(1, 0, "FIELD", text=words)}
            way = opening("a", "east", "b", "west", way="door", door=door_look())
            ent = run(rooms, [way])[1]["sides"][self.KEY]["entrance"]
            self.assertEqual((ent["type"], ent["frame"], ent["leaf"]), ("gap", "posts", "plank"), words)
            self.assertNotIn("material", ent, "the way record's leaf is the one (way_records.yard_gate())")
            self.assertLessEqual(ent["opening"][1], sc.fr.FIELD_GATE_H + 1e-9)
            self.assertLessEqual(ent["opening"][0], ent["width"])

    def test_a_secret_lays_no_frame_and_keeps_its_found_leaf(self):
        ent = self.plan(way="door", discovery={"secret": True}, door=door_look("thicket", "growth", secret=True, found_leaf="branches", found_material="growth"))
        self.assertEqual((ent["state"], ent["frame"], ent["found_leaf"], ent.get("opening")), ("secret", "none", "branches", None))

    def test_a_portal_has_no_frame(self):
        plates = {"p1": {"x": 0, "y": 0, "z": 0, "terrain": "INDOORS", "text": ""}, "p2": {"x": 1, "y": 0, "z": 0, "terrain": "INDOORS", "text": ""}}
        for door in (door_look("pair"), None):
            way = opening("p1", "east", "p2", "west", way="portal", **({"door": door} if door else {}))
            ent = run({}, [way], plates)[1]["sides"]["p1:east|p2:west"]["entrance"]
            self.assertEqual((ent["type"], ent["frame"]), ("portal", "none"))
        way = opening("a", "east", "b", "west", way="portal")                 # no door in a fence: the portal's gap, nothing built
        ent = run({"a": room(0, 0, "FIELD"), "b": room(1, 0, "INDOORS")}, [way])[1]["sides"][self.KEY]["entrance"]
        self.assertEqual((ent["type"], ent["frame"], ent["leaf"]), ("portal", "none", "none"))

    def test_an_arch_with_a_flank_is_framed_arch(self):
        rooms = {"a": room(0, 0, "FOREST", text="An old stone arch leads east."), "b": room(1, 0, "FOREST")}
        rec = run(rooms, [opening("a", "east", "b", "west", way="arch")])[1]["sides"][self.KEY]
        self.assertTrue(rec["enclosure"].get("flank"))
        self.assertEqual((rec["entrance"]["frame"], rec["entrance"]["leaf"]), ("arch", "none"))


KIT_ARCH = {"kind": "kit", "kit": "", "bars": False}


class UnnamedArches(unittest.TestCase):
    """FIX.1600 (3028 east): an archway in a fence, a hedge or a wood that no words and no door name is a plain gap in its course."""
    KEY = "a:east|b:west"

    def way(self, text_a="", text_b="", terrain="FIELD", name_b="", **more):
        rooms = {"a": room(0, 0, terrain, text=text_a), "b": dict(room(1, 0, terrain, text=text_b), name=name_b)}
        way = opening("a", "east", "b", "west", way="arch", arch=KIT_ARCH, **more)
        return way, run(rooms, [way])[1]["sides"][self.KEY]

    def stands(self, way, rec):
        course = [types.SimpleNamespace(role="core", mesh="wall", u=u) for u in (1.0, 4.0)]
        return sc.fr.arch_stands(way, course, 2.5, rec)

    def test_an_arch_nobody_names_is_a_bare_gap_in_a_grown_or_fenced_course(self):
        for terrain in ("FIELD", "FOREST", "BRUSH"):
            way, rec = self.way("A cute little fence blocks your way north.", "To the west is a garden.", terrain)
            with self.subTest(terrain=terrain):
                self.assertIn(rec["enclosure"]["family"], sc.FIELD_FAMILIES)
                self.assertEqual((rec["entrance"]["type"], rec["entrance"]["frame"]), ("gap", "none"))
                self.assertFalse(self.stands(way, rec))

    def test_an_arch_the_words_or_a_name_of_either_room_tell_keeps_its_frame(self):
        for said in ({"text_a": "A tall arch rises here."}, {"text_b": "A tall arch rises here."}, {"name_b": "Before the Stone Arch"}):
            way, rec = self.way(**said)
            with self.subTest(said=said):
                self.assertEqual((rec["entrance"]["type"], rec["entrance"]["frame"]), ("archway", "arch_open"))
                self.assertTrue(self.stands(way, rec))

    def test_a_doorway_the_words_put_on_the_side_keeps_its_frame(self):
        way, rec = self.way("The only way out is the hole remaining from a door to the east.")
        self.assertEqual(rec["entrance"]["type"], "archway")
        self.assertTrue(self.stands(way, rec))

    def test_a_door_either_room_speaks_of_keeps_its_frame(self):
        way, rec = self.way("A cute little fence blocks your way north.", "The windows of the hut are broken and so is the door.")
        self.assertEqual(rec["entrance"]["type"], "archway")
        self.assertTrue(self.stands(way, rec))

    def test_a_way_a_wall_kit_carries_keeps_its_doorway_whatever_the_course(self):
        way = opening("a", "east", "b", "west", way="arch", arch=KIT_ARCH, doorway={"kit": "", "piece": "gate", "family": "worked"})
        world = {"rooms": {"a": room(0, 0, "FIELD"), "b": room(1, 0, "FIELD")}}
        for family in sc.FIELD_FAMILIES:
            with self.subTest(family=family):
                self.assertFalse(sc.unnamed_arch(world, way, "archway", family, ""))
                self.assertTrue(sc.unnamed_arch(world, dict(way, doorway=None), "archway", family, ""))

    def test_an_arch_in_a_wall_or_rock_is_not_judged(self):
        way, rec = self.way(terrain="HILLS")
        self.assertEqual((rec["entrance"]["type"], rec["entrance"]["frame"]), ("archway", "arch"))
        self.assertTrue(self.stands(way, rec))


class WallOpenings(unittest.TestCase):
    """MAPEDIT.1398 (Stone Passage 117618, the user: "it says opening in a stone wall. I see the opening, but not the wall"): a room on the open
    land whose words put its way through an opening in a built wall gets that wall on the way's side, the way an arch or a gap through it."""

    def through(self, terrain, text, sides=("north", "south")):
        rooms = {"a": room(0, 0, terrain, text=text)}
        edges = []
        for side in sides:
            dx, dy = sc.SIDES[side]
            rid = "n_" + side
            rooms[rid] = room(dx, dy, terrain)
            edges.append(dict(opening("a", side, rid, sc.opposite(side), way="open"), kind="open"))
        world = pw.make_world(rooms)
        world["plates"] = {}
        return {k: v for k, v in sc.compose(world, side_wall_openings.mark(world, edges))["sides"].items() if "entrance" in v}

    def test_an_opening_in_a_stone_wall_is_an_arch_in_a_wall_across_one_way(self):
        got = self.through("CITY", "The road passes through an opening in a stone wall.")
        self.assertEqual(len(got), 1)
        rec = next(iter(got.values()))
        self.assertEqual((rec["entrance"]["type"], rec["enclosure"]["kind"], rec["enclosure"]["by"]), ("archway", "town_wall", "words"))
        self.assertTrue(rec["enclosure"]["run"]["to_corner"])

    def test_a_named_side_takes_the_wall_and_a_breach_is_a_gap(self):
        got = self.through("FIELD", "A path leads through a breach in the western wall.", ("west", "east"))
        self.assertEqual(list(got), ["a:west|n_west:east"])
        self.assertEqual(got["a:west|n_west:east"]["entrance"]["type"], "gap")

    def test_no_wall_for_a_rock_wall_a_room_indoors_or_no_such_words(self):
        for terrain, text in (("FIELD", "A path leads through an opening in the rock wall."), ("INDOORS", "An opening in the north wall leads on."),
                              ("FIELD", "A path leads north and south.")):
            self.assertEqual(self.through(terrain, text), {}, text)

    def test_a_room_with_ways_on_two_lines_names_no_side(self):
        self.assertEqual(self.through("FIELD", "A gap in the wall.", ("north", "south", "east")), {})


class FieldRules(unittest.TestCase):
    """The user's remarks at P1.6 (2026-11-05): fields close with stone and ruined walls, rock is rare, a forest touching a field is a forest edge."""

    def test_a_field_prefers_stone_and_ruined_walls_and_rarely_rock(self):
        rooms, edges = field_with_border("FIELD", "", 60)
        world, result = run(rooms, edges)
        kinds = Counter(r["blocker"] for r in result["sides"].values() if "blocker" in r)
        total = sum(kinds.values())
        walls = kinds["drystone_wall"] + kinds["ruined_wall"]
        self.assertGreater(walls / total, 0.3)     # two runs are two seeded picks; the preference itself is the weights' (below)
        self.assertLess((kinds["boulder_field"] + kinds["scree"] + kinds["crag"]) / total, 0.1)
        weights, why = sc.candidates(world, edges[0])
        self.assertGreater(weights["drystone_wall"] + weights["ruined_wall"], weights["field_fence"] + weights["bramble"])
        self.assertLess(weights["boulder_field"], min(weights["drystone_wall"], weights["ruined_wall"]))

    def test_no_bank_between_open_rooms_from_terrain_alone(self):
        """FIX.546 (the user, 2026-11-16: "green shit as room separator"): a field's or a road's side gets no bank or ditch from the terrain
        alone; the words, the landform, the drop or hill land call for one."""
        for terrain in ("FIELD", "ROAD", "SHALLOW", "BRUSH", "FOREST"):
            rooms, edges = field_with_border(terrain, "", 4)
            world, result = run(rooms, edges)
            weights, why = sc.candidates(world, edges[0], drop=0.0)
            mounds = {k for k in weights if sc.CATALOGUE[k][0] == "bank" and why.get(k) == "terrain"} if not sc.hill_edge(world, edges[0]) else set()
            self.assertEqual(mounds, set(), terrain)

    def test_a_hollow_tree_asks_for_no_gully(self):
        """FIX.546 (the user: "green shit as room separator"): "an enormous, hollow tree" is no hollow in the ground, so it lays no mound."""
        for text in ("An enormous, hollow tree has fallen here.", "A dark hole opens up inside the hollow trunk.", "A rotting hollow-log lies here.",
                     "Amid the debris lies a hollow, ebony log.", "The trunk is hollow.", "Nor has any trunk become hollow or disfigured.",
                     "A fallen tree lies here, rotten and hollow inside.", "Weeds with hollow stems grow here.", "Thickets of long, hollow thorns cover the ground.",
                     "A large trunk has rotted into hollow sections.", "A hollow oaken trunk rests here."):
            rooms, edges = field_with_border("FIELD", text, 4)
            world, _ = run(rooms, edges)
            self.assertNotIn("gully", sc.candidates(world, edges[0], drop=0.0)[0], text)
        for text in ("The trail has found its way into a small grassy hollow.", "Little hollows pockmark the moor to the north.", "A gully runs beside the tree.",
                     "The old hollow road runs through the grass.", "A deep, hollow way has been carved here.", "The ground descends into a hollow, where some trees grow.",
                     "The bottom of the hollow are brown forest soil.", "A strange hollow covered with bushes lies west.", "The trees surround a natural hollow.",
                     "At the bottom of the hollow the air is moist."):
            rooms, edges = field_with_border("FIELD", text, 4)
            world, _ = run(rooms, edges)
            self.assertIn("gully", sc.candidates(world, edges[0], drop=0.0)[0], text)

    def test_a_room_in_the_middle_of_a_hollow_gets_no_gully_at_its_sides(self):
        for text in ("In the centre of the low green hollow stands a single white basin.", "The centre of this small hollow is free of growth.",
                     "To the north, a rock rises in the middle of a wide hollow."):
            rooms, edges = field_with_border("FIELD", text, 4)
            world, _ = run(rooms, edges)
            self.assertNotIn("gully", sc.candidates(world, edges[0], drop=0.0)[0], text)
        rooms, edges = field_with_border("FIELD", "A pillar stands in the centre of the hollow. A gully runs along the north side.", 4)
        world, _ = run(rooms, edges)
        self.assertIn("gully", sc.candidates(world, edges[0], drop=0.0)[0])

    def test_no_mound_without_words_hand_or_step(self):
        """FIX.546 (the user, 2026-11-17, MAPEDIT.902: "The green crap on the ground ... REAL RED FLAG"; decided by Fable, 2026-11-17): no bank,
        ditch or gully (the green mound) from a terrain table, a landform, hill land or a run's pool; only the words, a hand line or the floors
        stepping BANK_STEP or more across the side call for one."""
        for terrain in ("FIELD", "ROAD", "HILLS", "BRUSH", "FOREST", "MOUNTAINS", "SHALLOW"):
            for form in (None, "crown", "flank", "foot", "hollow"):
                rooms, edges = field_with_border(terrain, "", 4)
                world, _ = run(rooms, edges)
                world["hill"] = set(rooms)
                world["landforms"] = {rid: form for rid in rooms} if form else {}
                for drop in (0.0, 0.4, 0.9, sc.BANK_STEP - 0.01):
                    weights, why = sc.candidates(world, edges[0], drop=drop)
                    self.assertEqual({k for k in weights if k in sc.MOUND_KINDS}, set(), (terrain, form, drop))
                world, result = run(rooms, edges)
                world["landforms"] = {rid: form for rid in rooms} if form else {}
                laid = [r for r in result["sides"].values() if "blocker" in r]
                self.assertEqual([r["blocker"] for r in laid if r["blocker"] in sc.MOUND_KINDS], [], (terrain, form))
                self.assertEqual([st["kind"] for r in laid for st in r.get("secondary", ()) if st["kind"] in sc.MOUND_KINDS], [], (terrain, form))
        for fb in (sc.FALLBACKS, sc.HILL_FALLBACKS):
            self.assertEqual(set(fb) & set(sc.MOUND_KINDS), set())
        for table in list(sc.TERRAIN_KINDS.values()) + list(sc.LANDFORM_KINDS.values()) + [sc.OTHER_TERRAIN]:
            self.assertEqual(set(table) & set(sc.MOUND_KINDS), set())
        rooms, edges = field_with_border("FIELD", "A muddy ditch runs along the north side.", 4)
        world, _ = run(rooms, edges)
        self.assertIn("ditch", sc.candidates(world, edges[0], drop=0.0)[0])

    def test_a_way_into_a_hobbit_hole_from_a_street_lays_no_wall_course(self):
        def street(hole, face="a", text="", **more):
            portal = {"hole": hole, "face": face, "space": "space:made-up", "look": "door"}
            way = dict(opening("a", "north", "b", "south", way="portal", **more), kind="drawn", passage="into-space", portal=portal,
                       closure_a={"kind": "stone"}, closure_b={"kind": "stone"})
            _, result = run({"a": room(0, 0, "CITY", text=text)}, [way])
            return result["sides"][way["key"]]

        for door in ({}, {"door": {"leaf": "plank", "flags": []}}):
            self.assertTrue(sc.fr.free_arch(street(True, **door)), door)
            self.assertEqual(street(True, **door)["enclosure"]["joins"], [])
            self.assertFalse(sc.fr.free_arch(street(False, **door)), door)
        self.assertFalse(sc.fr.free_arch(street(True, face=sc.portals.ACROSS)))
        self.assertFalse(sc.fr.free_arch(street(True, text="A high stone wall runs along the north side.")))

    def test_opening_never_inherits_mound_from_neighbours_or_non_mound_words(self):
        for terrain in ("HILLS", "FOREST", "FIELD", "ROAD"):
            rooms = {
                "a": room(0, 0, terrain, floor=60.0),
                "b": room(1, 0, terrain, floor=60.0),
                "n": room(0, 1, terrain, floor=68.0),
                "s": room(0, -1, terrain, floor=68.0),
            }
            way = dict(opening("a", "east", "b", "west", way="portal"), kind="drawn", passage="into-space")
            edges = [way, closed("a", "north", "n", "south"), closed("a", "south", "s", "north")]
            world = pw.make_world(rooms)
            world["plates"], world["hill"] = {}, set(rooms)
            sides = sc.compose(world, edges)["sides"]
            rec = sides[way["key"]]
            self.assertNotIn(rec["enclosure"]["kind"], sc.MOUND_KINDS, (terrain, rec))
            for join in rec["enclosure"].get("joins", ()):
                self.assertNotIn(join["kind"], sc.MOUND_KINDS, (terrain, join))
        rooms = {"a": room(0, 0, "HILLS", text="Deep snow drifts to the east."), "b": room(1, 0, "HILLS", text="Deep snow drifts to the west.")}
        way = opening("a", "east", "b", "west", way="gap")
        world = pw.make_world(rooms)
        world["plates"] = {}
        fam, _ = sc.enclosure_family(world, way, [{"blocker": "earth_bank"}, {"blocker": "ridge"}])
        self.assertNotEqual(fam, "bank")
        ditch_rooms = {"a": room(0, 0, "FIELD", text="A muddy ditch runs along the east side."), "b": room(1, 0, "FIELD")}
        ditch_world = pw.make_world(ditch_rooms)
        ditch_world["plates"] = {}
        self.assertEqual(sc.enclosure_family(ditch_world, way, []), ("bank", "words"))
        self.assertEqual(set(sc.FLAT_OF.values()) & set(sc.MOUND_KINDS), set())

    def test_bare_street_way_takes_the_stated_town_edge(self):
        stone = {"kind": "stone", "opening": True}
        rooms = {"a": room(0, 0, "CITY"), "b": room(1, 0, "CITY")}
        way = dict(opening("a", "south", "", ""), key="a:south|", kind="void", closure_a=stone, closure_b=None)
        model = dict(way, portal={"look": "model"}, kit_across={"roofed": True})
        plate = dict(way, a="p", key="p:south|")

        def family(e, edge="fence", **more):
            world = dict(pw.make_world(rooms), plates={"p": room(9, 9, "CITY")}, open_world=True, town_edge=({"a": "town", "p": "town"}, {"town": edge}))
            return sc.enclosure_family(dict(world, **more), e, [])

        self.assertEqual(family(way), ("fence", "town_edge"))
        self.assertEqual(family(dict(way, closure_a={"kind": "none"})), ("fence", "town_edge"))
        self.assertEqual(family(model), ("front", "closure"))
        self.assertEqual(family(dict(way, home={"face": "b"}, portal={"look": "door"})), ("front", "closure"))
        self.assertEqual(family(plate), ("fence", "town_edge"))
        self.assertEqual(family(dict(plate, kit_a={"built": True, "roofed": True})), ("front", "closure"))
        self.assertEqual(family(dict(plate, kit_a={"built": True})), ("fence", "town_edge"))
        self.assertEqual(family(way, over={"a": "house"}), ("front", "closure"))
        self.assertEqual(family(way, open_world=False), ("fence", "town_edge"))
        self.assertEqual(family(dict(way, kit_a={"roofed": True}), open_world=False), ("front", "closure"))
        self.assertEqual(family(way, edge="town_wall"), (sc.CATALOGUE[sc.FIELD_WALL][0], "town_edge"))

    def test_bare_closed_street_side_takes_the_stated_town_edge(self):
        rooms = {"a": room(0, 0, "CITY")}
        side = closed("a", "north")
        kinds = {}
        for edge in ("fence", "town_wall"):
            world = dict(pw.make_world(rooms), plates={}, open_world=True, town_edge=({"a": "town"}, {"town": edge}))
            with mock.patch.object(sc, "compose_closed", return_value=({"building_back": 5.0}, {"building_back": "terrain"}, 4.0, 0.0, False)), \
                    mock.patch.object(sc, "town_courses", return_value={}), mock.patch.object(sc, "unstated", return_value=False):
                rec = sc.compose(world, [side])["sides"][side["key"]]
            kinds[edge] = rec["blocker"], rec["by"]
        self.assertEqual(kinds["fence"], ("fence", "town_edge"))
        self.assertEqual(kinds["town_wall"], (sc.FIELD_WALL, "town_edge"))

    def bare_street(self, edge="", names=("Street", "Street"), **facts):
        rooms = {rid: dict(room(x, 0, "CITY"), name=name) for x, (rid, name) in enumerate(zip("ab", names, strict=True))}
        side = dict(closed("a", "north"), **facts)
        world = dict(pw.make_world(rooms), plates={}, town_edge=({"a": "town", "b": "town"}, {"town": edge} if edge else {}))
        rec = sc.compose(world, [side])["sides"][side["key"]]
        return rec.get("blocker"), rec.get("by")

    def test_a_street_side_with_nothing_built_behind_it_is_no_buildings_back(self):
        shared = {"b": "b", "dir_b": "south", "key": "rest:a:north|b:south"}
        self.assertEqual(self.bare_street(), (sc.FIELD_WALL, "town_edge"))
        self.assertEqual(self.bare_street("hedge"), ("hedgerow", "town_edge"))
        self.assertEqual(self.bare_street("low_wall"), ("drystone_wall", "town_edge"))
        self.assertEqual(self.bare_street(**shared), ("fence", "town_edge"))
        self.assertEqual(self.bare_street("hedge", **shared), ("hedgerow", "town_edge"))

    def test_a_park_or_a_palisade_closes_its_side_as_its_name_says(self):
        shared = {"b": "b", "dir_b": "south", "key": "rest:a:north|b:south"}
        for name, kind in (("Green Park", "hedgerow"), ("Along the Palisade", "palisade")):
            for names in (("Street", name), (name, "Street")):
                self.assertEqual(self.bare_street("low_wall", names, **shared), (kind, "town_edge"))
        self.assertEqual(self.bare_street(names=("Parkway", "Street"), **shared), ("fence", "town_edge"))

    def test_the_back_of_a_real_building_stays(self):
        for facts in ({"door": {"name": "door"}}, {"way_kind": "arch"}, {"kit_across": {"roofed": True}}):
            for edge in ("", "hedge"):
                self.assertEqual(self.bare_street(edge, ("Green Park", "Street"), **facts)[0], "building_back", (facts, edge))

    def test_a_seam_a_yard_or_a_bare_kit_wall_is_no_building(self):
        shared = {"b": "b", "dir_b": "south", "key": "a:north|b:south"}
        for facts in ({"way_kind": "portal"}, {"way_kind": "portal", **shared}, {"way_kind": "portal", "across": "b"}, {"kit_across": {"built": True}}):
            for edge, kind in (("", sc.FIELD_WALL), ("hedge", "hedgerow")):
                self.assertEqual(self.bare_street(edge, **facts), (kind, "town_edge"), (facts, edge))

    def test_an_indoors_yard_needs_a_roof_to_be_a_building(self):
        rooms = {"a": dict(room(0, 0, "INDOORS"), name="Yard")}
        world = dict(pw.make_world(rooms), plates={}, town_edge=({}, {}))
        for roofs, want in ((set(), False), ({"a"}, True)):
            self.assertEqual(sc.building_behind(dict(world, roofs=roofs), closed("a", "north")), want)

    def test_a_home_drawn_as_open_land_is_no_house(self):
        side = dict(closed("a", "north"), home={"face": "b"})
        self.assertTrue(sc.house_ahead(dict(side, class_pair="city>indoors/into-space")))
        self.assertFalse(sc.house_ahead(dict(side, class_pair="city>land/into-space")))
        self.assertTrue(sc.house_ahead(dict(side, home={"face": "b", "house": "model"}, class_pair="city>land/into-space")))

    def test_a_door_to_a_mapped_room_past_a_seam_is_not_an_unmapped_house(self):
        world = dict(pw.make_world({"a": room(0, 0, "CITY")}), plates={})
        door = dict(closed("a", "north"), door={"name": "door"})
        self.assertTrue(sc.building_behind(world, door))
        self.assertFalse(sc.building_behind(world, dict(door, across="b")))

    def test_a_hand_fence_on_a_town_edge_stands_there_and_not_the_plate_wall(self):
        rooms = {"a": room(0, 0, "CITY")}
        side = closed("a", "north")
        plates = {}
        for name, course in (("edge", {side["key"]: "hedgerow"}), ("inside", {})):
            world = dict(pw.make_world(rooms), plates={}, hand_sides={("a", "north"): ("fence", "line")})
            with mock.patch.object(sc, "compose_closed", return_value=({"fence": 9.0}, {"fence": sc.HAND_BY}, 4.0, 0.0, True)), \
                    mock.patch.object(sc, "town_courses", return_value=course):
                rec = sc.compose(world, [side])["sides"][side["key"]]
            self.assertEqual((rec["blocker"], rec["by"]), ("fence", sc.HAND_BY))
            plates[name] = rec["plate"]
        self.assertEqual(plates, {"edge": False, "inside": True})

    def test_every_side_without_an_exit_carries_a_blocker(self):
        """FIX.546 (the user, 2026-11-17 22:45: "The mounds were used in places where there should be an exit blocked"): a closed side that
        loses its mound gets another blocker, never nothing, whatever the terrain, landform, hill land or step across it."""
        for terrain in ("FIELD", "ROAD", "HILLS", "BRUSH", "FOREST", "MOUNTAINS", "SHALLOW", "CITY"):
            for form in (None, "crown", "flank", "foot", "hollow"):
                for step in (0.0, 0.4, 0.9, 1.5, pw.DROP_CLOSES + 1):
                    rooms = {"a": room(0, 0, terrain, floor=10.0), "b": room(1, 0, terrain, floor=10.0 + step), "c": room(2, 0, terrain, floor=10.0)}
                    edges = [closed("a", "east", "b", "west"), closed("b", "east", "c", "west")] + [closed(r, d) for r in rooms for d in ("north", "south")]
                    world = pw.make_world(rooms)
                    world["plates"], world["hill"] = {}, set(rooms) if form else set()
                    world["landforms"] = {r: form for r in rooms} if form else {}
                    sides = sc.compose(world, edges)["sides"]
                    for e in edges:
                        rec = sides[e["key"]]
                        self.assertTrue("blocker" in rec or "coarse" in rec or "kit" in rec, (terrain, form, step, e["key"], rec))
                        if "blocker" in rec:
                            self.assertIn(rec["blocker"], sc.CATALOGUE)

    def test_a_town_setback_keeps_its_stated_enclosure(self):
        world = pw.make_world({"r": room(10, 10, "CITY")})
        world["plates"] = {}
        world["ring"] = {"town": {"r": "space:town"}, "frame": {"r": "space:town"}}
        wall = {"kind": "stone", "points": [[8, 8], [8, 12], [12, 12], [12, 8], [8, 8]], "reason": "town wall"}
        world["ring_courses"] = {"space:town": [{"parts": [wall]}]}
        edges = [closed("r", "west", kit_a={"built": True, "roofed": False}), closed("r", "east")]
        for kind in sc.BUILT:
            with self.subTest(kind=kind):
                world["hand_sides"] = {("r", "west"): (kind, "yard")}
                sides = sc.compose(world, edges)["sides"]
                self.assertEqual(sides["r:west|"].get("blocker"), kind)
                self.assertFalse(sides["r:west|"]["plate"])
                self.assertEqual(sides["r:east|"]["reason"], sc.sh.OPEN)

    def test_a_hand_line_decides_the_side(self):
        """MAPEDIT.902 (the user, 2026-11-17: "Exit not blocked!"): a hand line of data/overlays/sides_hand.json decides the side in the fine pass,
        above words and terrain, and runs whole (no secondary stretch)."""
        import json, os, tempfile
        with tempfile.TemporaryDirectory() as folder:
            with open(os.path.join(folder, "sides_hand.json"), "w", encoding="utf-8") as handle:
                json.dump({"lines": {"dock-north": {"kind": "fence", "sides": ["g0 north"], "origin": "hand", "evidence": "test"}}}, handle)
            hand = sc.hand_sides(folder)
        self.assertEqual(hand, {("g0", "north"): ("fence", "dock-north")})
        self.assertEqual(set(sc.HAND_KINDS.values()) - set(sc.CATALOGUE), set())
        rooms, edges = field_with_border("FIELD", "A low grassy bank runs along the north side.", 4)
        world = pw.make_world(rooms)
        world["plates"], world["hand_sides"] = {}, hand
        weights, why = sc.candidates(world, edges[0], drop=0.0)
        self.assertEqual((dict(weights), why), ({"fence": 20.0}, {"fence": "hand"}))
        rec = sc.compose(world, edges)["sides"][edges[0]["key"]]
        self.assertEqual((rec["blocker"], rec["by"], rec["secondary"]), ("fence", "hand", []))

    def test_a_marsh_side_is_reeds_and_pools_not_rock(self):
        """FIX.547 (the user, 2026-11-16: "rocks in the marshes"): a marsh's side (world["marsh"]) is reeds and pools; no rock or stone wall
        unless a marsh room's own words say rock."""
        rooms, edges = field_with_border("FIELD", "", 4)
        world, result = run(rooms, edges)
        world["marsh"] = set(world["rooms"])
        weights, why = sc.candidates(world, edges[0], drop=0.0)
        self.assertTrue({"reed_bed", "marsh_pool"} <= set(weights))
        from bake.side_pieces import side_marsh as sm
        faces = sc.faces_of(world, edges[0])
        self.assertEqual({k for k in weights if k in sm.GIVE_WAY}, set())
        self.assertEqual(sm.fallbacks(world, faces, False, sc.HILL_FALLBACKS, sc.FALLBACKS), sm.FALLBACKS)
        self.assertEqual(sm.kind(world, faces, "water", sc.FAMILY_KIND), "reed_bed")     # a marsh's opening is reeds, not the shore's stones
        self.assertEqual(sm.enclosure(world, faces, "rock", "neighbours", sc.ROCK_WORDS), ("water", "marsh"))
        world["marsh"] = set()
        self.assertEqual(sm.kind(world, faces, "water", sc.FAMILY_KIND), "shore")
        world["marsh"] = set(world["rooms"])
        for rid in world["rooms"]:
            world["rooms"][rid]["text"] = "Great boulders lie half sunk in the bog."
        weights, why = sc.candidates(world, edges[0], drop=0.0)
        self.assertIn("boulder_field", weights)

    def test_both_faces_saying_hedge_make_a_hedge_not_the_terrain_kind(self):
        """The user, 2026-11-11 (Tharbad 11214 west): both faces say hedge (words or closure) -> hedgerow wins; one face -> no rule."""
        def weights(text_a, text_b, kinds=("none", "none")):
            rooms = {"a": room(1, 0, "ROAD", text=text_a), "b": room(0, 0, "WATER", text=text_b)}
            e = closed("a", "west", "b", "east", closure_a={"kind": kinds[0]}, closure_b={"kind": kinds[1]})
            return sc.candidates(pw.make_world(rooms), e)[0]
        both = weights("Hedges to the west.", "A hedgerow stands to the east.")
        self.assertEqual(max(both, key=both.get), "hedgerow")
        by_closure = weights("Plain.", "A hedgerow stands to the east.", ("hedge", "none"))
        self.assertEqual(max(by_closure, key=by_closure.get), "hedgerow")
        one = weights("Plain.", "Plain.", ("hedge", "hedge"))
        self.assertNotEqual(max(one, key=one.get), "hedgerow")

    def test_a_forest_across_a_field_side_is_a_forest_edge_not_a_wall(self):
        rooms = {"f%d" % x: room(x, 0, "FIELD") for x in range(8)}
        rooms.update({"t%d" % x: room(x, 1, "FOREST") for x in range(8)})
        edges = [closed("f%d" % x, "north", "t%d" % x, "south") for x in range(8)]
        world, result = run(rooms, edges)
        for key, rec in result["sides"].items():
            self.assertIn(rec["blocker"], ("forest_edge", "deadfall"), key)
            self.assertEqual(rec["by"], "contact")

    def test_a_field_side_at_a_coarse_forest_gets_a_forest_edge(self):
        rooms = {"f%d" % x: room(x, 0, "FIELD") for x in range(4)}
        rooms["w"] = room(4, 0, "FIELD")
        edges = [closed("f%d" % x, "north") for x in range(4)] + [closed("w", "north", coarse="forest:4.0.0")]
        world, result = run(rooms, edges)
        near = result["sides"]["f3:north|"]
        self.assertEqual(near["blocker"] in ("forest_edge", "deadfall"), True)
        self.assertEqual(near["by"], "contact")

