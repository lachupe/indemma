"""The cover map's rules (FEAT.290, bake/surface/cover_stage.py) on made-up rooms: a room's ground from its words, the fill for rooms without, crops as
one field and never on roads, no snow, the elf lands' bloom bit, the spread to cells with no room.

    python3 -m unittest tests.test_cover_stage
"""
import collections
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.surface import cover_stage as cs
from bake.shared import cover_codecs as cc  # noqa: E402


def reading(base=(), accents=(), state="growing"):
    return {"cover": {"base": [list(r) for r in base], "accents": [list(a) for a in accents], "state": state}}


def rooms(*spec):
    """{id: {"terrain", "area", "exits"}} from (id, terrain, area, exits)."""
    return {rid: {"terrain": t, "area": a, "exits": list(x)} for rid, t, a, x in spec}


class OwnCover(unittest.TestCase):
    def test_growth_uses_description_before_name_and_only_on_dry_land(self):
        row = {"name_facts": {"trees": ["thick", 0.95, "Forested"]}}
        self.assertEqual(cs.growth_of(row, "HILLS", None)["basis"], "name")
        self.assertIsNone(cs.growth_of(row, "HILLS", {"base": [("grass", 1.0)]}))
        for density, stand in (("none", "none"), ("scattered", "scattered"), ("open", "light"),
                               ("thick", "ordinary"), ("impenetrable", "deep")):
            row["trees"] = [density, [], "old", "unknown", {}, 0.9, "trees"]
            self.assertEqual(cs.growth_of(row, "MOUNTAINS", None),
                             {"density": density, "age": "old", "canopy": "unknown", "stand": stand, "basis": "reading"})
        row["trees"] = ["thick", [], "mature", "closed", {}, 0.7, "the trees provide shade"]
        self.assertEqual(cs.growth_of(row, "FOREST", None)["stand"], "deep")
        for terrain in ("SHALLOW", "CITY", "TUNNEL"):
            self.assertIsNone(cs.growth_of(row, terrain, None))
        self.assertIsNone(cs.growth_of({}, "FOREST", None))
        self.assertIsNone(cs.growth_of({"trees": ["open", [], "old", "open", {}, 0.2, None]}, "ROAD", None))

    def test_standing_growth_is_local_and_independent_of_trees(self):
        row = reading(accents=[("thicket", None, "whole", 0.9, "dense shrubs"),
                               ("bushes", None, "few", 0.7, "a bush")])
        self.assertEqual(cs.growth_of(row, "FIELD", None), {"under": "whole", "under_basis": "reading"})
        self.assertIsNone(cs.growth_of(row, "SHALLOW", None))
        row["cover"]["accents"][0][3] = 0.1
        self.assertEqual(cs.growth_of(row, "FIELD", None)["under"], "few")
        self.assertIsNone(cs.growth_of(reading(accents=[("hedge", None, "patches", 0.9, "hedge")]), "FIELD", None))

    def test_local_outdoor_rooms_get_growth_without_a_height_cell(self):
        mm = {1: {"terrain": "FIELD"}, 2: {"terrain": "INDOORS"}}
        keys = {1: "mume:101", 2: "mume:102"}
        row = {"trees": ["scattered", [], "old", "open", {}, 0.9, "a few trees still living"]}
        profiles = cs.room_growth(mm, keys, {key: row for key in keys.values()}, {})
        self.assertEqual(list(profiles), ["1"])
        self.assertEqual(profiles["1"]["stand"], "scattered")

    def test_a_refused_accent_kind_leaves_the_rooms_cover_record(self):
        records = cs.fill(rooms((1, "FIELD", "a", [])),
                          {1: {"base": [("grass", 1.0)], "accents": [("ruined_barn", "few"), ("bushes", "few")],
                                 "state": "unknown", "variant": cc.VARIANT_PLAIN, "conf": 1.0}})
        cs.refuse_accents(records[1], {"without": ["ruined_barn"]})
        self.assertEqual([kind for kind, _size in records[1]["accents"]], ["bushes"])
        cs.refuse_accents(records[1], None)
        self.assertEqual([kind for kind, _size in records[1]["accents"]], ["bushes"])

    def test_growth_request_controls_only_the_named_layer_unless_bare(self):
        row = reading(accents=[("thicket", None, "whole", 0.9, "thicket")])
        row["trees"] = ["thick", [], "old", "closed", {}, 0.9, "trees"]
        land = {"1": {"terrain": "FIELD"}, "2": {"terrain": "SHALLOW"}}
        def hand(rid="1", **changes):
            entry = {"request": "MAPEDIT.1", "reason": "a clearing", **changes}
            return cs.growth_hands({"mume:" + rid: entry}, land, {"mume:1": 1, "mume:2": 2})[rid]
        trees = cs.growth_of(row, "FIELD", None, hand(trees="none"))
        self.assertEqual((trees["stand"], trees["under"], trees["basis"]), ("none", "whole", "hand"))
        young = cs.growth_of(row, "FIELD", None, hand(saplings=True))
        self.assertEqual((young["stand"], young["saplings"]), ("deep", True))
        shrubs = cs.growth_of(row, "FIELD", None, hand(under="patches"))
        self.assertEqual((shrubs["stand"], shrubs["under"], shrubs["under_basis"]), ("deep", "patches", "hand"))
        bare = cs.growth_of(None, "FIELD", None, hand(bare=True))
        self.assertEqual((bare["stand"], bare["under"], bare["bare"]), ("none", "none", True))
        self.assertTrue(hand(ground="heath", lush=True)["lush"])
        self.assertEqual(hand(without=["ruined_barn"])["without"], ["ruined_barn"])
        rows = {"1": hand(without=["ruined_barn"])}
        self.assertEqual(cs.room_growth({1: land["1"]}, {1: "mume:1"}, {"mume:1": row}, rows),
                         cs.room_growth({1: land["1"]}, {1: "mume:1"}, {"mume:1": row}, {}))
        for bad in ({"lush": True}, {"ground": "gravel", "lush": True}, {"ground": "heath", "lush": 1}, {}, {"trees": "lots"}, {"under": "high"}, {"bare": True, "trees": "open"},
                    {"bare": True, "request": ""}, {"under": "whole", "rid": "2"}, {"trees": "none", "rid": "99"},
                    {"without": []}, {"without": "ruined_barn"}, {"without": ["none"]}, {"without": ["shed"]}):
            with self.assertRaises(ValueError):
                hand(**bad)

    def test_every_shipped_growth_request_is_taken_by_the_map(self):
        from bake.inputs import hand_layers
        from bake.inputs import room_reading as rr
        from bake.shared import paths
        if not os.path.exists(paths.map_path()):
            self.skipTest("no map")
        mm = rr.load(paths.map_path())
        shipped = hand_layers.read("growth")["rooms"]
        taken = cs.growth_hands(shipped, {str(i): m for i, m in mm.items()}, rr.by_key(mm)[1])
        self.assertEqual(len(taken), len(shipped))

    def test_green_rooms_in_a_heath_green_the_land_round_them_and_ease_out(self):
        size, middle = 21, 10
        owner = {(x, y): "%d_%d" % (x, y) for x in range(size) for y in range(size)}
        records = {rid: {"base": [("tall_grass" if max(abs(x - middle), abs(y - middle)) <= 2 else "heath", 1.0)], "basis": "reading", "conf": 0.9}
                   for (x, y), rid in owner.items()}
        region = cs.regional(owner, records, (size, size))
        green = [dict(region[(x, middle)]).get("tall_grass", 0.0) for x in range(middle, size)]
        self.assertEqual(region[(middle, middle)][0][0], "tall_grass")
        self.assertEqual(green, sorted(green, reverse=True))
        self.assertTrue(any(0.0 < share < 1.0 for share in green))
        self.assertEqual(region[(size - 1, middle)], [("heath", 1.0)])

    def test_base_shares_and_accents_as_read(self):
        c = cs.own_cover(reading([("grass", 0.5, 0.9, "grass"), ("heath", 0.5, 0.9, "heather")], [("gorse", None, "patches", 0.7, "gorse")]),
                         "HILLS")
        self.assertEqual(sorted(c["base"]), [("grass", 0.5), ("heath", 0.5)])
        self.assertEqual(c["accents"], [("gorse", "patches")])

    def test_a_guess_is_no_ground_words(self):
        self.assertIsNone(cs.own_cover(reading([("grass", 1.0, 0.2, "grass")]), "FIELD"))
        self.assertIsNone(cs.own_cover(reading([("unknown", 1.0, 0.9, None)]), "FIELD"))

    def test_snow_is_never_cover(self):
        census = collections.Counter()
        c = cs.own_cover(reading([("snow", 0.6, 0.9, "snow"), ("bare_rock", 0.4, 0.9, "rock")], state="frozen"), "MOUNTAINS", census)
        self.assertEqual(c["base"], [("bare_rock", 1.0)])
        self.assertNotEqual(c["state"], "frozen")
        self.assertIsNone(cs.own_cover(reading([("snow", 1.0, 0.9, "snow")]), "MOUNTAINS"))

    def test_a_crop_room_is_one_whole_field(self):
        c = cs.own_cover(reading([("crop_grain", 0.6, 0.9, "wheat"), ("grass", 0.4, 0.9, "grass")], state="harvested"), "FIELD")
        self.assertEqual(c["base"], [("crop_grain", 1.0)])
        self.assertEqual(c["variant"], cc.VARIANT_STUBBLE)

    def test_wild_grain_is_a_natural_ground(self):
        wild = cs.own_cover(reading([("crop_grain", 1.0, 0.9, "wild barley grows here")]), "FIELD")
        self.assertEqual(wild["variant"], cc.VARIANT_WILD)
        tilled = cs.own_cover(reading([("crop_grain", 1.0, 0.9, "fields of wheat")]), "FIELD")
        self.assertNotEqual(tilled["variant"], cc.VARIANT_WILD)

    def test_no_crop_on_a_road_or_from_an_unsure_row(self):
        for terrain, conf in (("ROAD", 0.9), ("CITY", 0.9), ("FIELD", 0.4)):
            c = cs.own_cover(reading([("crop_grain", 0.7, conf, "wheat"), ("grass", 0.3, 0.9, "grass")]), terrain)
            self.assertTrue(all(k not in cs.CROPS for k, _s in c["base"]), terrain)

    def test_cracked_earth_variant_from_its_words(self):
        c = cs.own_cover(reading([("bare_earth", 1.0, 0.9, "the parched, cracked earth")]), "FIELD")
        self.assertEqual(c["variant"], cc.VARIANT_CRACKED)

    def test_accents_at_most_the_slots_largest_first(self):
        acc = [(k, None, s, 0.9, k) for k, s in (("weeds", "few"), ("thistles", "whole"), ("stones", "patches"), ("clover", "few"),
                                                   ("bushes", "patches"), ("thistles", "few"))]
        c = cs.own_cover(reading([("grass", 1.0, 0.9, "grass")], acc), "FIELD")
        self.assertEqual(len(c["accents"]), cc.ACCENT_SLOTS)
        self.assertEqual(c["accents"][0], ("thistles", "whole"))


class Fill(unittest.TestCase):
    def test_neighbours_then_area_then_terrain(self):
        rs = rooms(("1", "FIELD", "A", ["2"]), ("2", "FIELD", "A", ["1", "3"]), ("3", "FIELD", "A", ["2"]),
                   ("4", "FIELD", "A", []), ("5", "FOREST", "B", []))
        own = {"1": cs.own_cover(reading([("heath", 1.0, 0.9, "heath")]), "FIELD"), "2": None, "3": None, "4": None, "5": None}
        out = cs.fill(rs, own)
        self.assertEqual(out["1"]["basis"], "reading")
        self.assertEqual((out["2"]["basis"], out["2"]["base"]), ("neighbours", [("heath", 1.0)]))
        self.assertEqual(out["3"]["basis"], "neighbours")          # two exits away
        self.assertEqual((out["4"]["basis"], out["4"]["base"]), ("area", [("heath", 1.0)]))
        self.assertEqual((out["5"]["basis"], out["5"]["base"]), ("terrain", [("leaf_litter", 1.0)]))

    def test_a_wood_borrows_no_bare_stone(self):
        stone = cs.own_cover(reading([("scree", 0.7, 0.9, "scree"), ("grass", 0.3, 0.9, "grass")]), "FOREST")
        for terrain in ("FOREST", "HILLS"):
            out = cs.fill(rooms(("1", terrain, "a", ["2"]), ("2", "FOREST", "a", ["1"])), {"1": None, "2": stone})
            kinds = [kind for kind, _share in out["1"]["base"]]
            self.assertEqual("scree" in kinds, terrain == "HILLS")

    def test_accents_and_crops_are_never_filled(self):
        rs = rooms(("1", "FIELD", "A", ["2"]), ("2", "FIELD", "A", ["1"]))
        own = {"1": cs.own_cover(reading([("crop_grain", 1.0, 0.9, "wheat")], [("thistles", None, "whole", 0.9, "thistles")]), "FIELD"),
               "2": None}
        out = cs.fill(rs, own)
        self.assertEqual(out["2"]["accents"], [])
        self.assertTrue(all(k not in cs.CROPS for k, _s in out["2"]["base"]))

    def test_a_rooms_own_accents_stay_on_a_filled_base(self):
        rs = rooms(("1", "FOREST", "A", ["2"]), ("2", "FOREST", "A", ["1"]))
        own = {"1": cs.own_cover(reading([("moss", 1.0, 0.9, "moss")]), "FOREST"),
               "2": cs.own_cover(reading([("unknown", 1.0, 0.2, None)], [("thicket", None, "patches", 0.9, "undergrowth")]), "FOREST")}
        out = cs.fill(rs, own)
        self.assertEqual((out["2"]["basis"], out["2"]["base"]), ("neighbours", [("moss", 1.0)]))
        self.assertEqual(out["2"]["accents"], [("thicket", "patches")])
        self.assertEqual(out["2"]["state"], "unknown")
        self.assertEqual(out["1"]["accents"], [])

    def test_another_area_is_no_neighbour(self):
        rs = rooms(("1", "FIELD", "A", ["2"]), ("2", "FIELD", "B", ["1"]))
        out = cs.fill(rs, {"1": cs.own_cover(reading([("sand", 1.0, 0.9, "sand")]), "FIELD"), "2": None})
        self.assertNotEqual(out["2"]["basis"], "neighbours")


class Cells(unittest.TestCase):
    def setUp(self):
        self.records = {"f": {"base": [("crop_grain", 1.0)], "accents": [("weeds", "few")], "state": "growing", "variant": 0, "basis": "reading"},
                        "g": {"base": [("grass", 0.7), ("heath", 0.3)], "accents": [], "state": "withered", "variant": 0, "basis": "reading"}}

    def test_every_room_has_its_kind_in_its_own_cell(self):
        tex, owner = cs.cells([("f", (2, 2), 0), ("g", (5, 2), 0)], self.records, (6, 9), bloom_rooms=["g"])
        T = cc.TEXELS_PER_CELL
        a, b, share, state, bloom, _v = cc.split_base(tex[2, 2 * T])
        self.assertEqual((cc.BASE_KINDS[a], bool(bloom)), ("crop_grain", False))
        kind, size, seeded = cc.split_accent(tex[2, 2 * T + 1, 0])
        self.assertEqual((cc.ACCENT_KINDS[kind], cc.SIZES[size], bool(seeded)), ("weeds", "few", True))
        a, b, share, state, bloom, _v = cc.split_base(tex[2, 5 * T])
        self.assertEqual((cc.BASE_KINDS[a], cc.BASE_KINDS[b], cc.STATES[state], bool(bloom)), ("grass", "heath", "withered", True))
        self.assertAlmostEqual(float(share), 0.7, delta=0.01)

    def test_no_crop_spreads_beyond_its_room(self):
        tex, owner = cs.cells([("f", (2, 2), 0)], self.records, (6, 9))
        T = cc.TEXELS_PER_CELL
        kinds = tex[:, 0::T, :2]
        crop = {cc.B[k] for k in cs.CROPS}
        for (cy, cx) in zip(*(kinds[..., 0] > 0).nonzero()):
            if (cx, cy) != (2, 2):
                self.assertNotIn(int(kinds[cy, cx, 0]), crop)
                self.assertNotIn(int(kinds[cy, cx, 1]), crop)
        self.assertEqual(int(tex[2, 3 * T, 0]), cc.B["grass"])              # the headland one cell east
        self.assertTrue((tex[:, 1::T] == 0).sum() >= tex[:, 1::T].size - 4)   # accents only in the room's own cell

    def test_spread_stops_and_far_cells_are_unknown(self):
        tex, _owner = cs.cells([("g", (0, 0), 0)], self.records, (8, 8), spread=2)
        T = cc.TEXELS_PER_CELL
        self.assertNotEqual(int(tex[2, 2 * T, 0]), 0)
        self.assertEqual(int(tex[3, 3 * T, 0]), 0)

    def test_the_larger_room_wins_a_shared_cell(self):
        _tex, owner = cs.cells([("f", (1, 1), -4), ("g", (1, 1), -9)], self.records, (3, 3))
        self.assertEqual(owner[(1, 1)], "g")

    def test_ash_is_never_spread_to_neighbours_or_the_cells_round(self):
        records = {"b": {"base": [("ash", 1.0)], "accents": [], "state": "burnt", "variant": 0, "basis": "reading"}}
        tex, _owner = cs.cells([("b", (2, 2), 0)], records, (6, 6))
        T = cc.TEXELS_PER_CELL
        self.assertEqual(int(tex[2, 2 * T, 0]), cc.B["ash"])
        self.assertEqual(int(tex[:, 0::T, 0].astype(bool).sum()), 1)          # only the room's own cell
        self.assertFalse((tex[:, cc.REGION_TEXEL::T, :2] == cc.B["ash"]).any())   # nor its region
        own = {"b": cs.own_cover(reading([("ash", 1.0, 0.9, "x")], state="burnt"), "FIELD"), "n": None}
        filled = cs.fill(rooms(("b", "FIELD", "a", ["n"]), ("n", "FIELD", "a", ["b"])), own)
        self.assertNotEqual(filled["n"]["base"][0][0], "ash")

    def test_sharp_edges_of_faces_between_neighbouring_cells(self):
        cell_of = {"a": (1, 1), "b": (2, 1), "c": (2, 2), "d": (5, 5)}
        edges, apart = cs.sharp_edges(["a-b", "c-b", "a-d"], cell_of)
        self.assertEqual(edges, {((1, 1), "E"), ((2, 1), "S")})
        self.assertEqual(apart, 1)
        records = {"a": {"base": [("grass", 1.0)], "accents": [], "state": "growing", "variant": 0, "basis": "reading"}}
        tex, _o = cs.cells([("a", (1, 1), 0)], records, (3, 3), sharp=edges)
        self.assertEqual(int(tex[1, cc.TEXELS_PER_CELL, 3]) & (cc.SHARP_EAST | cc.SHARP_SOUTH), cc.SHARP_EAST)

    def test_a_field_cell_carries_its_row_step_and_no_other_cell_does(self):
        records = dict(self.records)
        records["f"] = dict(records["f"], row=21)
        tex, _owner = cs.cells([("f", (2, 2), 0), ("g", (5, 2), 0)], records, (6, 9))
        T = cc.TEXELS_PER_CELL
        rows = cc.split_row(tex[:, 0::T])
        self.assertEqual(int(rows[2, 2]), 21)
        self.assertEqual(int(rows.sum()), 21)
        a, _b, _s, _st, _bl, _v = cc.split_base(tex[2, 2 * T])
        self.assertEqual(cc.BASE_KINDS[a], "crop_grain")

    def test_no_snow_kind_ever_written(self):
        tex, _owner = cs.cells([("f", (2, 2), 0), ("g", (5, 2), 0)], self.records, (6, 9))
        T = cc.TEXELS_PER_CELL
        self.assertFalse((tex[:, 0::T, :2] == cc.B["snow"]).any())
        self.assertFalse((tex[:, cc.REGION_TEXEL::T, :2] == cc.B["snow"]).any())


def rec(kind, conf=0.9, share=1.0, basis="reading", second=None):
    base = [(kind, share)] + ([(second, round(1.0 - share, 3))] if second else [])
    return {"base": base, "accents": [], "state": "growing", "variant": 0, "basis": basis, "conf": conf}


class Regional(unittest.TestCase):
    """Rule 3b: a regional ground runs through the land (a vote of the rooms round each cell); a room's own ground shows as a patch within it."""

    def field_of(self, kind, size=7, **odd):
        """A size x size block of rooms of `kind`, cell (x, y) -> room id "x,y"; `odd` {"x,y": record} replaces some."""
        owner, records = {}, {}
        for x in range(size):
            for y in range(size):
                rid = "%d,%d" % (x, y)
                owner[(x, y)] = rid
                records[rid] = odd.get(rid, rec(kind))
        return owner, records

    def test_lush_ground_overrides_a_weak_fill_but_stops_at_the_area_line(self):
        owner = {(0, 0): "a", (1, 0): "b", (2, 0): "c"}
        records = {"a": rec("tall_grass", basis="neighbours"), "b": rec("gravel"), "c": rec("gravel")}
        meta = {r: {"area": "moor" if r != "c" else "quarry"} for r in records}
        before = cs.regional(owner, records, (1, 3), meta)
        records["a"]["lush"] = True
        after = cs.regional(owner, records, (1, 3), meta)
        self.assertEqual(before[0, 0][0][0], "gravel")
        self.assertEqual(after[0, 0][0][0], "tall_grass")
        self.assertEqual(before[2, 0], after[2, 0])

    def test_a_lone_room_lies_in_its_neighbours_region(self):
        owner, records = self.field_of("heath", **{"3,3": rec("sand")})
        region = cs.regional(owner, records, (7, 7))
        self.assertEqual(region[(3, 3)][0][0], "heath")
        self.assertTrue(all(r[0][0] == "heath" for r in region.values()))
        self.assertEqual(cs.patch_class(records["3,3"], region[(3, 3)]), cc.PATCH_WHOLE)
        self.assertEqual(cs.patch_class(records["2,3"], region[(2, 3)]), cc.PATCH_NONE)        # its own ground is the region's

    def test_the_patch_by_how_sure_and_how_wide_the_reading_is(self):
        heath = [("heath", 1.0)]
        self.assertEqual(cs.patch_class(rec("sand", conf=0.9, share=1.0), heath), cc.PATCH_WHOLE)
        self.assertEqual(cs.patch_class(rec("sand", conf=0.9, share=0.6, second="gravel"), heath), cc.PATCH_PLAIN)
        self.assertEqual(cs.patch_class(rec("sand", conf=0.7), heath), cc.PATCH_PLAIN)
        self.assertEqual(cs.patch_class(rec("sand", conf=0.4), heath), cc.PATCH_LOW)
        self.assertEqual(cs.patch_class(rec("sand", basis="terrain"), heath), cc.PATCH_LOW)
        self.assertEqual(cs.patch_class(rec("sand", basis="neighbours"), heath), cc.PATCH_FILLED)       # a faint patch of its filled ground
        self.assertEqual(cs.patch_class(rec("heath", basis="neighbours"), heath), cc.PATCH_NONE)        # none where it is the region's
        self.assertEqual(cs.patch_class(rec("crop_grain"), heath), cc.PATCH_NONE)              # a field is its own plot
        # the grass family is one ground: a meadow room in a grass region draws no patch, nor a grass room where no region is
        self.assertEqual(cs.patch_class(rec("meadow"), [("grass", 1.0)]), cc.PATCH_NONE)
        self.assertEqual(cs.patch_class(rec("grass"), []), cc.PATCH_NONE)
        self.assertEqual(cs.patch_class(rec("grass"), heath), cc.PATCH_WHOLE)                 # the land's grass shows through the heath

    def test_the_grass_family_votes_as_the_lands_grass(self):
        owner, records = self.field_of("meadow", size=5, **{"0,0": rec("pasture"), "4,4": rec("turf")})
        region = cs.regional(owner, records, (5, 5))
        self.assertEqual({r[0][0] for r in region.values()}, {"grass"})

    def test_a_real_minority_ground_beats_the_grass(self):
        # every third room heath among grass: the grass votes at REGION_GRASS_WEIGHT, so the heath leads the region (round 5: too plain green)
        heathy = {"%d,%d" % (x, y): rec("heath") for x in range(7) for y in range(7) if (x + 2 * y) % 3 == 0}
        owner, records = self.field_of("grass", **heathy)
        region = cs.regional(owner, records, (7, 7))
        self.assertGreater(sum(1 for r in region.values() if r[0][0] == "heath"), len(region) // 2)
        self.assertLess(cc.REGION_GRASS_WEIGHT, 1.0)

    def test_crops_roads_and_water_never_vote(self):
        owner = {(2, 2): "f", (5, 2): "r", (8, 2): "w", (11, 2): "g"}
        records = {"f": rec("crop_grain"), "r": rec("gravel"), "w": rec("marsh_grass"), "g": rec("gravel")}
        meta = {"f": {"terrain": "FIELD", "area": "a"}, "r": {"terrain": "ROAD", "area": "a"}, "w": {"terrain": "SHALLOW", "area": "a"},
                "g": {"terrain": "HILLS", "area": "a"}}
        region = cs.regional(owner, records, (5, 14), meta)
        self.assertNotIn((2, 2), region)
        self.assertNotIn((7, 2), region)          # beyond the hills room's reach: no vote reached it
        kinds = {k for r in region.values() for k, _s in r}
        self.assertEqual(kinds, {"gravel"})
        self.assertIn((9, 2), region)             # the hills room's own vote reaches out
        self.assertNotIn((5, 0), region)

    def test_a_rooms_cell_hears_only_its_own_area(self):
        owner, records = self.field_of("heath", size=5)
        meta = {rid: {"terrain": "HILLS", "area": "moor"} for rid in records}
        for x in range(5):
            records["%d,4" % x] = rec("sand")
            meta["%d,4" % x] = {"terrain": "HILLS", "area": "coast"}
        region = cs.regional(owner, records, (5, 5), meta)
        for x in range(5):
            self.assertEqual(region[(x, 3)], [("heath", 1.0)])
            self.assertEqual(region[(x, 4)], [("sand", 1.0)])

    def test_the_vote_weighs_nearer_and_surer_rooms_more(self):
        owner = {(0, 0): "a", (2, 0): "b"}
        sure = cs.regional(owner, {"a": rec("heath", conf=0.9), "b": rec("sand", conf=0.4)}, (1, 3))
        self.assertEqual(sure[(1, 0)][0][0], "heath")
        filled = cs.regional(owner, {"a": rec("heath", basis="terrain"), "b": rec("sand", conf=0.4)}, (1, 3))
        self.assertEqual(filled[(1, 0)][0][0], "sand")
        self.assertEqual(cs.regional({(0, 0): "a", (3, 0): "b"}, {"a": rec("heath"), "b": rec("sand")}, (1, 4))[(1, 0)][0][0], "heath")

    def test_a_small_second_kind_is_dropped(self):
        owner, records = self.field_of("heath", size=7, **{"3,3": rec("heath", share=0.9, second="sand")})
        region = cs.regional(owner, records, (7, 7))
        self.assertEqual(region[(3, 3)], [("heath", 1.0)])

    def test_the_region_texel_in_cover_bin(self):
        owner, records = self.field_of("heath", size=5, **{"2,2": rec("sand", conf=0.7)})
        placed = [(rid, cell, 0) for cell, rid in owner.items()]
        out = {}
        tex, _owner = cs.cells(placed, records, (5, 5), regions_out=out)
        T = cc.TEXELS_PER_CELL
        self.assertEqual(tex.shape, (5, 5 * T, 4))
        a, b, share, patch = cc.split_region(tex[2, 2 * T + cc.REGION_TEXEL])
        self.assertEqual((cc.BASE_KINDS[a], cc.PATCHES[patch]), ("heath", "plain"))
        a, _b, _s, patch = cc.split_region(tex[0, cc.REGION_TEXEL])
        self.assertEqual((cc.BASE_KINDS[a], cc.PATCHES[patch]), ("heath", "none"))
        self.assertEqual(out[(2, 2)], ([("heath", 1.0)], cc.PATCH_PLAIN))
        ka, _kb, _s, _st, _bl, _v = cc.split_base(tex[2, 2 * T])
        self.assertEqual(cc.BASE_KINDS[ka], "sand")                 # the room's own ground stays its reading


class Littered(unittest.TestCase):
    """FEAT.298: an accent the words say lies littered or strewn carries the region texel's littered bit for its slot, which the near
    pieces' placer reads as the amount "littered" (far more pieces); the region's kinds, patch class and road beside it are unchanged."""

    def test_the_words_say_littered(self):
        c = cs.own_cover(reading([("grass", 1.0, 0.9, "grass")], [("stones", "littered", "whole", 0.8, "stones litter the ground"),
                                                                  ("bushes", "a few", "few", 0.8, "a few bushes"),
                                                                  ("boulders", None, "patches", 0.8, "boulders are strewn about")]), "FIELD")
        self.assertEqual(c["littered"], ["boulders", "stones"])
        self.assertEqual(cs.littered_of({"accents": [["bushes", "some", "patches", 0.8, "some bushes"]]}), [])

    def test_the_littered_bit_rides_beside_the_region_and_road(self):
        records = {"g": {"base": [("grass", 1.0)], "accents": [("bushes", "few"), ("stones", "whole")], "littered": ["stones"],
                         "state": "growing", "variant": 0, "basis": "reading", "conf": 0.9}}
        tex, _owner = cs.cells([("g", (1, 1), 0)], records, (3, 3))
        T = cc.TEXELS_PER_CELL
        region = tex[1, T + cc.REGION_TEXEL]
        flags = [(int(region[ch]) >> bit) & 1 for ch, bit in (cc.littered_bit(s) for s in range(cc.ACCENT_SLOTS))]
        self.assertEqual(flags, [0, 1, 0, 0])                                # slot 1 (stones), not slot 0 (bushes)
        before = region.copy()
        region = cc.set_road(region, 3, 2)                                    # a road's bits beside them change nothing of it
        self.assertEqual(cc.split_region(region), cc.split_region(before))
        self.assertEqual([(int(region[ch]) >> bit) & 1 for ch, bit in (cc.littered_bit(s) for s in range(cc.ACCENT_SLOTS))], flags)
        self.assertEqual(tuple(int(x) for x in cc.split_road(region)), (3, 2))


class Rows(unittest.TestCase):
    """Rule 5: a field's rows follow the road or the river beside it, else the room's longer axis, else its own hash."""

    def test_a_road_through_sets_the_rows_along_it(self):
        self.assertEqual(cs.row_step((5, 5), [(4, 5), (6, 5)], None, "1"), cc.row_step(1, 0))
        self.assertEqual(cs.row_step((5, 5), [(5, 4), (5, 6)], None, "1"), cc.row_step(0, 1))
        self.assertEqual(cs.row_step((5, 5), [(4, 4), (6, 6)], None, "1"), cc.row_step(1, 1))

    def test_one_road_beside_sets_the_rows_along_that_side(self):
        self.assertEqual(cs.row_step((5, 5), [(6, 5)], None, "1"), cc.row_step(0, 1))      # road to the east: rows run north-south
        self.assertEqual(cs.row_step((5, 5), [(5, 4)], None, "1"), cc.row_step(1, 0))      # river to the north: rows run east-west

    def test_else_the_longer_axis_else_the_hash(self):
        self.assertEqual(cs.row_step((5, 5), [], [0, 20, 0, 8], "1"), cc.row_step(1, 0))
        self.assertEqual(cs.row_step((5, 5), [], [0, 8, 0, 20], "1"), cc.row_step(0, 1))
        square = cs.row_step((5, 5), [], [0, 10, 0, 10], "77")
        self.assertEqual(square, cs.row_step((5, 5), [], [0, 10, 0, 10], "77"))        # stable
        self.assertEqual(square % (cc.ROW_STEPS // 4), 0)
        self.assertEqual(len({cs.row_step((0, 0), [], None, str(n)) for n in range(40)}), 4)

    def test_its_own_cell_is_no_line(self):
        self.assertEqual(cs.row_step((5, 5), [(5, 5), (6, 5)], None, "1"), cc.row_step(0, 1))


class SoftEdges(unittest.TestCase):
    """Rule 3c (FEAT.306 step A and step 5's pairs): a room thins toward a neighbour of a kind its pair names (a wood toward open ground, a
    road, water and brush; a field toward water) through a way between neighbouring cells; a closed side, a pair not named, a planted field or
    a sharp face never; the across cell carries its edge kind. Made-up rooms, no room ids of the map."""

    def edges(self, terrain, exits_from_wood=True, other_exits=(), cells=None, sharp=(), own="FOREST", records=None):
        spec = [("w", own, "", ["o"] if exits_from_wood else []), ("o", terrain, "", list(other_exits))]
        cells = cells or {"w": (3, 3), "o": (4, 3)}
        if terrain in cs.SHORES:     # a water room is no cover room: it comes as a shore
            shore = {"o": {"terrain": terrain, "exits": list(other_exits), "cell": cells.pop("o")}}
            masks, kinds, _pairs = cs.soft_edges(rooms(spec[0]), records or {}, cells, sharp, shore)
        else:
            masks, kinds, _pairs = cs.soft_edges(rooms(*spec), records or {}, cells, sharp)
        return masks, kinds

    def test_a_wood_with_a_way_to_open_ground_is_soft_on_that_side(self):
        for terrain in ("FIELD", "HILLS"):
            self.assertEqual(self.edges(terrain), ({(3, 3): 1 << 2}, {}))      # open is kind 0: nothing written across
        self.assertEqual(self.edges("FIELD", cells={"w": (3, 3), "o": (3, 4)})[0], {(3, 3): 1 << 3})
        self.assertEqual(self.edges("FIELD", cells={"w": (3, 3), "o": (2, 3)})[0], {(3, 3): 1 << 0})

    def test_each_pair_is_soft_and_the_across_cell_carries_its_kind(self):
        for terrain, kind in (("ROAD", "road"), ("BRUSH", "brush"), ("WATER", "water"), ("SHALLOW", "water"), ("RAPIDS", "water")):
            self.assertEqual(self.edges(terrain), ({(3, 3): 1 << 2}, {(4, 3): cc.EDGE_KINDS.index(kind)}), terrain)
        for terrain in ("WATER", "SHALLOW", "RAPIDS"):
            self.assertEqual(self.edges(terrain, own="FIELD"), ({(3, 3): 1 << 2}, {(4, 3): cc.EDGE_KINDS.index("water")}), terrain)

    def test_a_pair_not_named_is_not_soft(self):
        for terrain in ("FOREST", "MOUNTAINS", "CITY"):
            self.assertEqual(self.edges(terrain), ({}, {}), terrain)
        for terrain in ("FIELD", "HILLS", "ROAD", "BRUSH"):     # a field thins only toward water
            self.assertEqual(self.edges(terrain, own="FIELD"), ({}, {}), terrain)
        for own in ("ROAD", "BRUSH", "HILLS", "MOUNTAINS"):
            self.assertEqual(self.edges("WATER", own=own), ({}, {}), own)

    def test_a_planted_field_takes_no_side(self):
        crop = {"w": {"base": [("crop_grain", 1.0)], "variant": cc.VARIANT_PLAIN}}
        self.assertEqual(self.edges("WATER", own="FIELD", records=crop), ({}, {}))

    def test_a_road_through_a_wood_has_a_verge_both_sides(self):
        spec = [("w1", "FOREST", "", ["r"]), ("r", "ROAD", "", ["w1", "w2"]), ("w2", "FOREST", "", [])]
        masks, kinds, pairs = cs.soft_edges(rooms(*spec), {}, {"w1": (2, 3), "r": (3, 3), "w2": (4, 3)})
        self.assertEqual(masks, {(2, 3): 1 << 2, (4, 3): 1 << 0})
        self.assertEqual(kinds, {(3, 3): cc.EDGE_KINDS.index("road")})
        self.assertEqual(pairs, collections.Counter({"FOREST-road": 2}))

    def test_a_way_either_way_makes_it_open(self):
        self.assertEqual(self.edges("FIELD", exits_from_wood=False, other_exits=["w"])[0], {(3, 3): 1 << 2})
        self.assertEqual(self.edges("WATER", exits_from_wood=False, other_exits=["w"])[0], {(3, 3): 1 << 2})

    def test_a_closed_side_is_not_soft(self):
        for terrain in ("FIELD", "ROAD", "WATER", "BRUSH"):
            self.assertEqual(self.edges(terrain, exits_from_wood=False), ({}, {}), terrain)

    def test_a_sharp_face_or_a_far_cell_is_never_soft(self):
        for terrain in ("FIELD", "ROAD", "WATER", "BRUSH"):
            self.assertEqual(self.edges(terrain, sharp={((3, 3), "E")}), ({}, {}), terrain)
            self.assertEqual(self.edges(terrain, cells={"w": (3, 3), "o": (6, 3)}), ({}, {}), terrain)
        self.assertEqual(self.edges("WATER", own="FIELD", sharp={((3, 3), "E")}), ({}, {}))

    def test_a_water_room_on_a_cell_a_room_owns_is_not_looked_into(self):
        shore = {"o": {"terrain": "WATER", "exits": [], "cell": (4, 3)}}
        spec = [("w", "FOREST", "", ["o", "f"]), ("f", "FIELD", "", [])]
        masks, kinds, _p = cs.soft_edges(rooms(*spec), {}, {"w": (3, 3), "f": (4, 3)}, (), shore)
        self.assertEqual((masks, kinds), ({(3, 3): 1 << 2}, {}))      # the field's cell: open

    def test_the_cells_carry_sides_and_kinds_off_a_crop(self):
        records = {"w": {"base": [("leaf_litter", 1.0)], "accents": [], "state": "growing", "variant": cc.VARIANT_PLAIN},
                   "c": {"base": [("crop_grain", 1.0)], "accents": [], "state": "growing", "variant": cc.VARIANT_PLAIN, "row": 37}}
        tex, _o = cs.cells([("w", (1, 1), 0), ("c", (2, 1), 0)], records, (3, 4), edges={(1, 1): 4, (2, 1): 1},
                           edge_kinds={(2, 1): 3, (3, 1): 3})
        T = cc.TEXELS_PER_CELL
        self.assertEqual(int(cc.split_edges(tex[1, T * 1])), 4)
        self.assertEqual(int(cc.split_edge_kind(tex[1, T * 1])), 0)
        self.assertEqual(int(cc.split_row(tex[1, T * 2])), 37)          # a planted field keeps its row step: no side, no kind
        self.assertEqual(int(cc.split_edge_kind(tex[1, T * 3])), 3)     # a water cell with no ground of its own takes its kind

    def test_the_sides_and_the_kind_ride_the_base_texel_and_leave_its_kinds(self):
        tex = cc.pack_base(cc.B["leaf_litter"], cc.B["grass"], 0.5, 0, False, 0, 0)
        for mask in range(16):
            for kind in range(len(cc.EDGE_KINDS)):
                packed = cc.pack_edge_kind(cc.pack_edges(tex, mask), kind)
                again = cc.pack_edges(cc.pack_edge_kind(tex, kind), mask)
                for p in (packed, again):
                    self.assertEqual(int(cc.split_edges(p)), mask)
                    self.assertEqual(int(cc.split_edge_kind(p)), kind)
                    self.assertEqual(int(p[0]) & cc.KIND_MASK, int(tex[0]) & cc.KIND_MASK)
                    self.assertEqual(int(p[1]) & cc.KIND_MASK, int(tex[1]) & cc.KIND_MASK)
                    self.assertEqual(list(p[2:]), list(tex[2:]))

    def test_the_falloff_rows_hold_and_reach_the_game_and_the_shader(self):
        sys.path.insert(0, os.path.join(ROOT, "tools"))
        import gen_cover_codecs as gen
        self.assertEqual(gen.tables()["EDGE"], cc.edge_rows())
        self.assertEqual(dict(gen.float_consts())["EDGE_OUT"], cc.EDGE_OUT)
        consts = dict(gen.consts())
        self.assertEqual((consts["EDGE_SHIFT"], consts["EDGE_KIND_SHIFT"]), (cc.EDGE_SHIFT, cc.EDGE_KIND_SHIFT))
        self.assertEqual(len(cc.EDGE_KINDS), cc.EDGE_KIND_MASK + 1)
        self.assertEqual(cc.EDGE_KINDS[0], "open")      # a cell with no kind bits (a planted field's row step aside) shows open
        for kind, row in zip(cc.EDGE_KINDS, cc.edge_rows()):
            band, thin, thin_under = row[:3]
            self.assertTrue(cc.EDGE_OUT < band < 0.5 and 0.0 < thin <= 1.0 and 0.0 <= thin_under <= 1.0, kind)
            self.assertTrue(row[3] == -1 or (0 < row[3] < len(cc.BASE_KINDS) and 0 < row[4] < len(cc.BASE_KINDS) and 0.0 <= row[5] <= 1.0), kind)
            self.assertTrue(0 <= row[6] < len(cc.ACCENT_KINDS) and 0.0 <= row[7] <= 1.0, kind)
        self.assertEqual(set(cs.EDGE_ACROSS.values()), set(cc.EDGE_KINDS))
        self.assertTrue(all(set(kinds) <= set(cc.EDGE_KINDS) for kinds in cs.EDGE_PAIRS.values()))


if __name__ == "__main__":
    unittest.main()
