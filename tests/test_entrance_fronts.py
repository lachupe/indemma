"""bake/planes/entrance_fronts.py (B3 step 2b-2): the bake picks the model of a way into a place by the rule the game used (the hash of the
space's seed over the installed pieces of its look), sizes it by the model's own bounds and seats it as a building front.

    python3 -m unittest tests/test_entrance_fronts.py
"""
# reads: world
import functools
import gzip
import json
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.planes import building_fronts as bf  # noqa: E402
from bake.planes import entrance_fronts as ef  # noqa: E402
from bake.planes import front_rules
from bake.room_rules import model_pool  # noqa: E402

RECS = {"a_house": {"path": "res://x/a.glb", "width": 2.0, "depth": 1.0, "height": 1.0, "entrance": {"looks": ["cottage"], "tallest": 8.0}},
        "b_house": {"path": "res://x/b.glb", "width": 1.0, "depth": 1.0, "height": 3.0, "entrance": {"looks": ["cottage", "ruin"], "tallest": 6.0}},
        "c_house": {"path": "res://x/c.glb", "width": 1.0, "depth": 1.0, "height": 1.0, "entrance": {"looks": ["cottage"], "tallest": 8.0}},
        "gone": {"path": "res://x/none.glb", "entrance": {"looks": ["cottage"]}},
        "tow": {"path": "res://x/t.glb", "width": 1.0, "depth": 1.0, "height": 2.0, "entrance": {"looks": ["tower"], "tallest": 8.0}}}


PARITY = os.path.join(ROOT, "tests", "fixtures", "pool_pick.json")     # the mirror's rows, read by both sides (facts.json building.pool_pick)
FITTING = os.path.join(ROOT, "tests", "fixtures", "pool_fitting.json")  # the storeys filter's rows, read by both sides (the same fact)


class Pick(unittest.TestCase):
    ROOT_OF = None

    @classmethod
    def setUpClass(cls):
        import tempfile
        cls.tmp = tempfile.TemporaryDirectory()
        for p in ("a", "b", "c", "t"):
            os.makedirs(os.path.join(cls.tmp.name, "x"), exist_ok=True)
            open(os.path.join(cls.tmp.name, "x", p + ".glb"), "wb").close()

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def test_the_hash_is_godots_djb2(self):
        # the vectors the GDScript smoke (tests/entrance_models_smoke.gd choice_checks()) holds for String.hash()
        self.assertEqual(model_pool.godot_hash("space:test:1"), 4283141494)
        self.assertEqual(model_pool.godot_hash("space:a-small-stall"), 217860255)
        self.assertEqual(model_pool.godot_hash("238"), 193433186)
        self.assertEqual(model_pool.godot_hash(""), 5381)

    def test_pool_is_the_installed_pieces_of_the_look_sorted(self):
        self.assertEqual(ef.pieces_of("cottage", RECS, self.tmp.name), ["a_house", "b_house", "c_house"])     # `gone` is not installed
        self.assertEqual(ef.pieces_of("ruin", RECS, self.tmp.name), ["b_house"])
        self.assertEqual(ef.pieces_of("nothing", RECS, self.tmp.name), [])

    def test_the_pool_pick_gives_the_mirrors_rows(self):
        # bake/room_rules/model_pool.py pool_pick() mirrors DoorLook.pool_pick() (FIX.797 H1): both read tests/fixtures/pool_pick.json, the game's side in
        # tests/entrance_models_smoke.gd
        with open(PARITY, encoding="utf-8") as handle:
            rows = json.load(handle)["rows"]
        self.assertTrue(rows)
        for row in rows:
            self.assertEqual(model_pool.pool_pick(row["pool"], row["key"]), row["pick"], row["key"])

    def test_the_places_of_a_look_vary_among_its_models(self):
        pool = ef.pieces_of("cottage", RECS, self.tmp.name)
        seen = {model_pool.pick("cottage", "space:a-house-%d" % n, RECS, self.tmp.name) for n in range(200)}
        self.assertEqual(seen, set(pool))

    def test_a_way_takes_the_edge_bakes_piece_only_where_it_is_an_installed_piece_of_its_look(self):
        self.assertEqual(ef.piece_of_way({"entrance_model": "cottage", "entrance_piece": "b_house"}, RECS, self.tmp.name), "b_house")
        self.assertEqual(ef.piece_of_way({"entrance_model": "cottage", "entrance_piece": "gone"}, RECS, self.tmp.name), "")
        self.assertEqual(ef.piece_of_way({"entrance_model": "ruin", "entrance_piece": "a_house"}, RECS, self.tmp.name), "")
        self.assertEqual(ef.piece_of_way({"entrance_model": "cottage"}, RECS, self.tmp.name), "", "no pick of the edge bake: none of ours")

    def test_a_model_is_sized_by_its_own_bounds_inside_its_kinds_box_and_height(self):
        w, d, t = ef.fit_of("a_house", "house", RECS)          # 2 x 1 x 1: the box 10 x 8 holds it at 5x, the height 8 at 8x
        self.assertEqual((w, d, t), (10.0, 5.0, 8.0))
        w, d, t = ef.fit_of("b_house", "house", RECS)          # 1 x 1 x 3: its tallest 6 holds it at 2x
        self.assertEqual((w, d, t), (2.0, 2.0, 6.0))

    def test_a_tower_is_sized_as_portal_icons_tower_size_for_1_to_5_levels(self):
        def game(across, deep, levels, inside):
            """PortalIcon.tower_size() as portal_icon.gd reads it (TOWER_STOREY 1.8, LOWEST 7, TALLEST 11, SHARE 0.86, WIDEST 7, SLENDER 1.2, LEVEL_HEIGHT 4.6)."""
            clamp = lambda v, lo, hi: max(lo, min(hi, v))
            width = min(min(across, deep) * 0.86, 7.0)
            height = clamp(levels * 1.8, 7.0, 11.0)
            if inside:
                return width, height
            tall = max(levels * 4.6, 7.0)
            wide = max(width, min(min(across, deep) * 0.86, tall / 1.2))
            return wide, max(min(tall, wide * 3.0), height)
        for levels in range(1, 6):
            for across, deep in ((16.0, 16.0), (8.0, 8.0), (10.0, 6.0), (3.0, 20.0)):
                for inside in (False, True):
                    self.assertEqual(ef.tower_size(across, deep, levels, inside), game(across, deep, levels, inside), (levels, across, deep, inside))
        self.assertEqual([round(ef.tower_height(n), 6) for n in range(1, 6)], [7.0, 9.2, 13.8, 18.4, 23.0])
        w, d, t = ef.fit_of("tow", "tower", RECS)
        self.assertEqual((w, d, t), (3.5, 3.5, 7.0))              # 1 x 1 x 2 at 7 tall
        self.assertAlmostEqual(ef.fit_of("tow", "tower", RECS, levels=3)[2], 13.8)

    def test_storeys_are_the_span_of_the_spaces_room_levels(self):
        frames = {"space:a": {"rooms": {"1": [0, 0, 1, 1, 0], "2": [0, 0, 1, 1, 2]}}, "space:b": {"rooms": {"3": [0, 0, 1, 1, -1]}}, "space:c": {"rooms": {}}}
        self.assertEqual(ef.levels(frames), {"space:a": 3, "space:b": 1})


def way(key, a, direction, **portal):
    return {"key": key, "a": a, "b": a + "9", "dir_a": direction, "dir_b": "west", "way_kind": "portal",
            "portal": dict({"face": "a", "look": "window", "piece": "window", "by": "front"}, **portal)}


class Extra(unittest.TestCase):
    def setUp(self):
        import tempfile
        self.tmp = tempfile.TemporaryDirectory()
        os.makedirs(os.path.join(self.tmp.name, "x"))
        for p in ("a", "b", "c", "t"):
            open(os.path.join(self.tmp.name, "x", p + ".glb"), "wb").close()

    def tearDown(self):
        self.tmp.cleanup()

    def edges(self):
        return [way("1:east", "1", "east", entrance_model="cottage", entrance_piece="b_house", space="space:a", icon="house"),
                way("2:east", "2", "east", model="res://m.glb", icon="village", piece="village"),
                way("3:east", "3", "east", entrance_model="fort_gate", space="space:b"),
                way("4:east", "4", "east", entrance_model="cottage", entrance_piece="a_house", model="res://m.glb", space="space:c", icon="house"),
                way("5:east", "5", "east", space="space:d"),
                way("6:north", "6", "north", entrance_model="tower", entrance_piece="tow", space="space:t")]

    def test_a_look_way_takes_its_piece_and_a_hand_model_way_nothing(self):
        got = {f["room"]: f for f in ef.extra_fronts(self.edges(), set(), RECS, self.tmp.name, {"space:t": 2})}
        self.assertEqual(sorted(got), ["1", "6"], "no piece of fort_gate, a hand's model, no look: no row")
        self.assertEqual(got["1"]["piece"], "house")
        self.assertTrue(got["1"]["only"] and not got["1"].get("space"))
        self.assertEqual(got["6"]["size"], ef.seat_size(ef.fit_of("tow", "tower", RECS, 2)))

    def test_the_table_names_every_look_way_rows_or_none_and_no_hand_model_way(self):
        got = ef.table(self.edges(), RECS, self.tmp.name)
        self.assertEqual(sorted(got), ["1:east", "6:north"])
        self.assertEqual(got["1:east"], "b_house", "the edge bake's pick")
        taken = ef.extra_fronts(self.edges(), {("1", "e"), ("6", "n")}, RECS, self.tmp.name)
        self.assertEqual(taken, [], "a taken way (a cave mouth's, a front's) gets no second row, but stays in the table")
        self.assertEqual(sorted(ef.table(self.edges(), RECS, self.tmp.name)), ["1:east", "6:north"])

    def test_a_way_with_no_look_gets_no_piece_and_no_row(self):
        # a hobbit's house: the edge bake gives it no look (DoorLook.entrance_model_of(), Settlements.hobbit_house(), FIX.872)
        edges = self.edges()
        bare = [dict(e, portal=dict(e["portal"], entrance_model="", entrance_piece="")) if e["portal"].get("space") == "space:a" else e for e in edges]
        self.assertNotIn("1:east", ef.table(bare, RECS, self.tmp.name))
        self.assertEqual([f["room"] for f in ef.extra_fronts(bare, set(), RECS, self.tmp.name, {"space:t": 2})], ["6"])
        self.assertIn("1:east", ef.table(edges, RECS, self.tmp.name))

    def test_a_house_front_is_seated_at_its_models_own_fit(self):
        recs = {"x/a": {"width": 4.0, "depth": 1.0, "height": 2.0, "entrance": {"looks": ["cottage"], "tallest": 8.0}}}
        front = {"key": "1 east", "room": "1", "side": "e", "dir": "east", "piece": "house", "look": "cottage", "hand": {"along": 1.0, "width": 8.8, "depth": 6.59}}
        tower = dict(front, key="2 east", room="2", piece="tower", look="tower")
        got = ef.fit_fronts([front, tower], {"1:east": "x/a", "2:east": "x/a"}, front_rules.size_of, recs)
        self.assertEqual((got[0]["hand"]["width"], got[0]["hand"]["depth"], got[0]["hand"]["along"]), (8.8, 2.2, 1.0))
        self.assertEqual(got[1], tower, "a tower keeps its size")
        self.assertEqual(front["hand"]["width"], 8.8, "pure")
        self.assertEqual(ef.fit_fronts([front], {}, front_rules.size_of, recs), [front])

    def test_an_extra_fronts_people_are_the_people_of_the_room_it_leads_into(self):
        people = {"1": "mannish", "19": "dunland"}
        asked = []
        culture = functools.partial(bf.people_of_front, people)
        fronts = ef.extra_fronts(self.edges(), set(), RECS, self.tmp.name, culture_of=lambda f: asked.append(f) or culture(f))
        front = next(f for f in fronts if f["room"] == "1")
        self.assertEqual(front["into"], "19")
        self.assertEqual(bf.people_of_front(people, front), "dunland")
        self.assertIn(front, asked)

    def test_an_extra_front_is_sized_by_size_and_a_hand_keeps_its_own(self):
        edges = [way("1:east", "1", "east", entrance_model="cottage", entrance_piece="a_house", space="space:a",
                     hand_front={"along": 1.0, "width": 4.0, "depth": 3.0})]
        m = ef.extra_fronts(edges, set(), RECS, self.tmp.name)[0]
        self.assertEqual(front_rules.size_of(m), (4.0, 3.0))
        m.pop("hand")
        self.assertEqual(front_rules.size_of(m), tuple(m["size"]))

    def test_an_unlaid_row_says_why_and_no_row_carries_a_piece(self):
        fronts = ef.extra_fronts(self.edges(), set(), RECS, self.tmp.name)
        rows = bf.lay_all(fronts, {}, None, None, None, [], [], None)       # no plate: unlaid, with its reason
        self.assertEqual(len(rows), 2)
        doc = bf.write({}, rows)
        for name, row in doc["buildings"].items():
            self.assertFalse(row["laid"], name)
            self.assertTrue(row["why"], name)
            self.assertNotIn("entrance", row, "the piece is in `entrances` only")


    def test_an_unseatable_look_way_yields_no_row_but_keeps_its_table_entry(self):
        edges = self.edges()
        fronts = ef.extra_fronts(edges, set(), RECS, self.tmp.name)
        rows = bf.lay_all(fronts, {}, None, None, None, [], [], None)       # no plate: every look way unlaid
        kept, unseated = ef.split_unseated(rows + [{"key": "9:east", "room": "9", "side": "e", "piece": "house", "unlaid": "x"}])
        self.assertEqual([r["key"] for r in kept], ["9:east"], "a front that is no look way keeps its unlaid row")
        self.assertEqual(sorted(unseated), ["1:east", "6:north"])
        self.assertTrue(all(unseated.values()))
        kept2, unseated2 = ef.split_unseated([{"key": "7:west", "room": "7", "side": "w", "piece": "house", "only": True, "laid": False,
                                               "no_ground": "no spot outside its doorway along the side"}])
        self.assertEqual((kept2, list(unseated2)), ([], ["7:west"]), "a look way whose row holds no ground keeps the old path too")
        doc = bf.write({}, kept)
        self.assertNotIn("1:east", doc["buildings"])
        self.assertEqual(sorted(ef.table(edges, RECS, self.tmp.name)), ["1:east", "6:north"], "the piece stays the bake's pick")

    def test_a_shallow_model_is_seated_at_least_as_deep_as_a_footprint_needs(self):
        recs = {"door": {"path": "res://x/a.glb", "width": 1.9, "depth": 0.5, "height": 2.0, "entrance": {"looks": ["cottage"], "tallest": 4.0}}}
        w, d = ef.seat_size(ef.fit_of("door", "house", recs))
        self.assertGreater(d + bf.BACK_PAD, bf.LEAST - 1e-9, "seat() lays no footprint under LEAST deep, pad included")


class AGemIsItsOwnFront(unittest.TestCase):
    def setUp(self):
        import tempfile
        self.tmp = tempfile.TemporaryDirectory()
        os.makedirs(os.path.join(self.tmp.name, "x"))
        for p in ("a", "b", "c", "t"):
            open(os.path.join(self.tmp.name, "x", p + ".glb"), "wb").close()

    def tearDown(self):
        self.tmp.cleanup()

    def edges(self):
        return [way("1:east", "1", "east", entrance_model="cottage", entrance_piece="b_house", space="space:a", icon="house", piece="", gem="gem.x")]

    def test_a_way_behind_a_gem_is_seated_and_drawn_by_nothing_else(self):
        self.assertEqual(ef.ways_of(self.edges()), [])
        self.assertEqual(ef.table(self.edges(), RECS, self.tmp.name), {})
        self.assertEqual(ef.extra_fronts(self.edges(), set(), RECS, self.tmp.name, {}), [])

    def test_a_gem_the_fit_check_gave_back_leaves_the_way_its_look(self):
        from bake.sockets import gem_fronts
        edges = self.edges()
        edges[0]["portal"]["gem_old_piece"] = "window"
        gem_fronts.restore(edges)
        self.assertEqual(ef.table(edges, RECS, self.tmp.name), {"1:east": "b_house"})


class RealWorld(unittest.TestCase):
    """Any correct map: every way the game drew an entrance model at has its piece in the table, or no installed piece of its look."""

    def edges(self):
        path = os.path.join(ROOT, "data", "world", "edges.json.gz")
        if not os.path.exists(path):
            self.skipTest("no edges")
        with gzip.open(path, "rt", encoding="utf-8") as f:
            return json.load(f)["edges"]

    def test_every_look_way_has_its_piece_or_no_piece_of_its_look(self):
        edges = self.edges()
        got = ef.table(edges)
        for room, name, p, _ in ef.ways_of(edges):
            if "%s:%s" % (room, name) not in got:
                self.assertEqual(ef.pieces_of(p["entrance_model"]), [], "%s:%s: a %s way left to the game" % (room, name, p["entrance_model"]))

    def test_a_hand_model_way_is_never_in_the_table_or_the_extra_rows(self):
        edges = self.edges()
        got, hand = ef.table(edges), set()
        for e in edges:
            p = e.get("portal") or {}
            if e.get("way_kind") == "portal" and p.get("model") and p.get("face") in ("a", "b"):
                hand.add("%s:%s" % (e[p["face"]], str(e["dir_" + p["face"]]).lower()))
        self.assertTrue(hand)
        self.assertFalse(hand & set(got))
        self.assertFalse(hand & {f["key"] for f in ef.extra_fronts(edges, set())})

    def test_the_tables_pieces_are_installed_pieces_of_the_ways_look(self):
        edges = self.edges()
        got = ef.table(edges)
        for room, name, p, _ in ef.ways_of(edges):
            piece = got.get("%s:%s" % (room, name))
            if piece:
                self.assertIn(piece, ef.pieces_of(p["entrance_model"]))
                self.assertEqual(piece, p.get("entrance_piece"), "the edge bake's pick, read and never picked again")



# The looks DoorLook.house_look() and entrance_model() give a house or a hut (a building a place's storeys must fit; towers, gates, arches,
# ruins and trees stand by their own rules).
HOUSE_LOOKS = ("cottage", "named_house", "inn", "cabin", "elven_house", "hobbit_house", "smial", "farm", "barn", "boathouse", "mill", "tent",
               "shelter", "dunland_house", "ruined_house")


class Storeys(unittest.TestCase):
    """FIX.797 step 3: "A one-room, one-level place cannot take a piece of more than one storey" (REQ-51's five-storey house on the
    one-storey Bee-keeper's Abode). DoorLook.fitting() and its mirror model_pool.fitting(): a place takes pieces of no more storeys than
    it has, else the lowest of its look (named on the portal as `entrance_fallback`, never nothing)."""

    RECS = {"low": {"entrance": {"looks": ["cottage"], "storeys": 1}}, "mid": {"entrance": {"looks": ["cottage"], "storeys": 2}},
            "tall": {"entrance": {"looks": ["cottage"], "storeys": 3}}, "bare": {"entrance": {"looks": ["cottage"]}},
            "two": {"entrance": {"looks": ["inn"], "storeys": 2}}, "two_b": {"entrance": {"looks": ["inn"], "storeys": 2}},
            "three": {"entrance": {"looks": ["inn"], "storeys": 3}}}

    def test_the_storeys_filter_gives_the_mirrors_rows(self):
        # model_pool.fitting() (every bake pick's filter) mirrors DoorLook.fit_by() (the game's way-in pick's): both read
        # tests/fixtures/pool_fitting.json, the game's side in tests/entrance_models_smoke.gd
        with open(FITTING, encoding="utf-8") as handle:
            rows = json.load(handle)["rows"]
        self.assertTrue(rows)
        for row in rows:
            recs = {p: {"entrance": {"storeys": n}} for p, n in row["heights"].items()}
            self.assertEqual(model_pool.fitting(row["pool"], row["storeys"], recs), row["fit"], row)

    def test_the_bakes_picks_filter_by_the_places_storeys(self):
        # model_pool.pick(), the one bake pick (building_fronts' towers, gates, ruined and burned houses), takes fitting()'s pieces
        import tempfile
        recs = {name: dict(rec, path="res://m/%s.glb" % name) for name, rec in self.RECS.items()}
        with tempfile.TemporaryDirectory() as root:
            os.makedirs(os.path.join(root, "m"))
            for name in recs:
                open(os.path.join(root, "m", name + ".glb"), "w").close()
            for key in ("a", "b", "c", "d", "e", "f"):
                self.assertIn(model_pool.pick("cottage", key, recs, root, storeys=1), ("bare", "low"), key)
                self.assertIn(model_pool.pick("inn", key, recs, root, storeys=1), ("two", "two_b"), key)
                self.assertEqual(model_pool.pick("cottage", key, recs, root),
                                 model_pool.pool_pick(model_pool.pieces_of("cottage", recs, root), key))

    def test_every_chosen_piece_fits_or_is_the_lowest(self):
        pool = ["bare", "low", "mid", "tall", "two", "three"]
        for storeys in range(1, 5):
            for key in ("a", "b", "c", "d", "e"):
                piece = model_pool.pool_pick(model_pool.fitting(pool, storeys, self.RECS), key)
                least = min(model_pool.piece_storeys(p, self.RECS) for p in pool)
                self.assertLessEqual(model_pool.piece_storeys(piece, self.RECS), max(storeys, least), (storeys, key, piece))

    def test_every_house_looks_piece_says_its_storeys(self):
        recs = model_pool.records()
        missing = sorted(name for name, rec in recs.items() if set((rec.get("entrance") or {}).get("looks") or ()) & set(HOUSE_LOOKS)
                         and not isinstance((rec.get("entrance") or {}).get("storeys"), int))
        self.assertEqual(missing, [], "a building piece is matched on its storeys (data/props/imported_pieces.json entrance.storeys)")

    def test_a_pieces_storeys_are_its_boxs(self):
        # entrance.storeys is stored by hand (FIX.797 step 3); where the catalogue measures the piece's door (gem.doors), the near rule
        # counts its storeys from its height over that door (building_size.storeys_over_door()): the two must agree, or the place's pick and
        # the piece's drawn height count different storeys. Pieces with no measured door (the entrance_* icons, sized to `tallest`) are not
        # checked here. HAND_READ: a piece whose stored count a person read off the model against the door ratio (each a reason; only falls).
        from bake.planes import building_size
        hand_read = {"houses_elven_cottage": "one floor under a tall elven roof (FIX.797 slice 4: the elven house's one-storey piece); "
                                             "door ratio 4.08 reads two"}
        recs = model_pool.records()
        wrong = []
        for name, rec in sorted(recs.items()):
            said = (rec.get("entrance") or {}).get("storeys")
            facts = building_size.facts_of(name, recs=recs) if said is not None else {}
            if facts.get("door") and int(said) != facts["storeys"] and name not in hand_read:
                wrong.append("%s says %s, its box %s (height %.2f over door %.2f)" % (name, said, facts["storeys"], facts["made"][1], facts["door"]))
        self.assertEqual(wrong, [], "data/props/imported_pieces.json entrance.storeys against the box")
        stale = sorted(n for n in hand_read if (recs.get(n) or {}).get("entrance", {}).get("storeys") is None
                       or building_size.facts_of(n, recs=recs).get("storeys") == recs[n]["entrance"]["storeys"])
        self.assertEqual(stale, [], "a hand-read piece that agrees with its box (or is gone) leaves HAND_READ")

    def test_a_one_storey_place_of_a_house_look_has_a_one_storey_piece_or_names_the_fallback(self):
        # the looks a one-level house can take: each holds a one-storey piece, or its fallback is one of a known few (a mill, an inn,
        # a ruined tall house: model requests, not silent swaps)
        recs = model_pool.records()
        none_low = sorted(look for look in HOUSE_LOOKS
                          if model_pool.pieces_of(look) and min(model_pool.piece_storeys(p, recs) for p in model_pool.pieces_of(look)) > 1)
        self.assertLessEqual(set(none_low), {"inn", "mill"}, "looks with no one-storey piece (a model request each): %s" % none_low)


if __name__ == "__main__":
    unittest.main()
