"""The faces' families and the hills' earth cliffs (FEAT.91 packages 6, 7 and 8), rules on made-up rooms and land:
  - face_kinds.edge_kind(): ice words; MOUNTAINS / TUNNEL / CAVERN, a fall or a massif on either side are rock; a side kind the
    hand, words or a reading decided rules next (rock kinds rock, others soft); chalk by its words or a sea cliff (the sea beside
    and a big drop, or a cliff top's words); then hard words; else sandstone by its words, a cut bank by running water and a low
    drop (a river cliff of sandstone when high), sandstone in dry hills, else clay; the side table's seeded pick never makes rock;
    the variant is seeded by the edge, the same each bake, and every one of them is used;
  - face_kinds.point_kinds(): every cut point has a kind (TAGGED); steep land beside a room is tagged with the edge's kind; a
    face in open land (no room either side) is left to the shader's slope rule unless it is a cut;
  - face_kinds.point_kinds(): an edge's drop and water read across its points' fall; the rooms' face sides (heights.json `faces`);
  - face_kinds.faces_map(): the coarse map's soft share, family and variant per texel; a texel with no tagged point takes its
    neighbours' (SPREAD texels), so a family runs on into the open land beside, and fades to none past that;
  - planes_region.side_kinds_step(): no unwalked side whose higher room is hills with a drop of FACE_DROP_OF["hills"] or more is a
    slope; with no word, fact or stony land it is an earth cliff at ANGLE_EARTH (a cut: letter C at 75 and more).

    python3 -m unittest tests.test_face_kinds
"""
import json
import os
import sys
import types
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import numpy as np  # noqa: E402
from bake.planes import face_kinds as fk  # noqa: E402
from bake.planes.face_kinds import BANK, CHALK, CLAY, EARTH, ICE, ROCK, RUNNING, SANDSTONE, SEA, STILL, Room  # noqa: E402
from bake.planes import planes_faces as pf  # noqa: E402
from bake.planes import planes_region  # noqa: E402
from bake.planes import abrupt_face  # noqa: E402
from bake.shared.grid import east_cells, north_cells  # noqa: E402


def side(kind, *reason):
    return {"kind": kind, "reason": list(reason) or ["table hills/hills"]}


class OneOwnerEach(unittest.TestCase):
    """BAKE.5 reconcile: FACE_DROP has one owner, bake.json heights.step_max (grid.STEP_MAX), which the face threshold, the straight
    faces' SHEER and the surface recipe's STEEP_CUT only read; and the relief's AREA_OF is written in mountain.py alone."""

    def test_the_face_threshold_is_the_recipe_step_max(self):
        from bake import straight_faces
        from bake.shared import grid, surface_recipe
        with open(grid.RECIPE) as handle:
            step_max = float(json.load(handle)["heights"]["step_max"])
        for name, value in (("grid.STEP_MAX", grid.STEP_MAX), ("planes_faces.FACE_DROP", pf.FACE_DROP),
                            ("straight_faces.SHEER", straight_faces.SHEER), ("surface_recipe.STEEP_CUT", surface_recipe.STEEP_CUT)):
            self.assertEqual(value, step_max, name)

    def test_the_mountain_area_table_is_written_once(self):
        root = os.path.join(os.path.dirname(__file__), "..")
        for folder, _dirs, names in (w for top in ("tools", "bake") for w in os.walk(os.path.join(root, top))):
            for name in names:
                if name.endswith(".py") and os.path.relpath(os.path.join(folder, name), root) != os.path.join("bake", "mountain", "field.py"):
                    with open(os.path.join(folder, name)) as handle:
                        self.assertNotIn("AREA_OF =", handle.read(), name)


class EdgeKind(unittest.TestCase):
    def test_hills_are_earth(self):
        a, b = Room("1", "HILLS", "Grassy hills roll on."), Room("2", "HILLS", "A gentle slope.")
        self.assertEqual(fk.edge_kind(a, b, "e")[0], EARTH)

    def test_mountains_caves_falls_massifs_are_rock(self):
        for other in (Room("2", "MOUNTAINS"), Room("2", "CAVERN"), Room("2", "TUNNEL"), Room("2", "FIELD", fall=True),
                      Room("2", "HILLS", massif=True)):
            self.assertEqual(fk.edge_kind(Room("1", "HILLS"), other, "n")[0], ROCK, other.terrain)

    def test_shared_material_is_independent_of_room_order(self):
        for bank_source, cliff_source, expected in (("words", "hand", ROCK), ("hand", "reading", EARTH), ("words", "words", ROCK)):
            bank = Room("1", "HILLS", "", sides={"e": side("bank", bank_source)})
            cliff = Room("2", "HILLS", "", sides={"w": side("cliff", cliff_source)})
            self.assertEqual(fk.edge_kind(bank, cliff, "e")[0], expected)
            self.assertEqual(fk.edge_kind(cliff, bank, "w"), fk.edge_kind(bank, cliff, "e"))

    def test_narrow_ridge_and_crossing_cuts_keep_the_steep_axis_and_drop(self):
        fine = np.zeros((7, 7), np.float32)
        fine[3, :] = 10.0
        for bits, expected in ((0, 1), (3, 1), (1, 0), (2, 1)):
            cuts = np.zeros_like(fine, dtype=np.uint8)
            cuts[3, 3] = bits
            j, i, axis = fk.tag_points(fine, cuts)
            centre = (j == 3) & (i == 3)
            self.assertEqual(axis[centre].tolist(), [expected])
            self.assertEqual(fk.point_drops(fine, j, i, axis)[centre].tolist(), [10.0 if expected else 0.0])

    def test_hard_words_are_rock(self):
        self.assertEqual(fk.edge_kind(Room("1", "FOREST", "A sheer cliff rises here."), None, "s")[0], ROCK)

    def test_decided_side_kind_rules_over_words(self):
        bank = Room("1", "HILLS", "A cliff in the distance.", sides={"e": side("bank", "table water/hills", "words mume:1")})
        self.assertEqual(fk.edge_kind(bank, Room("2", "WATER"), "e")[0], EARTH)
        rock = Room("1", "FIELD", "", sides={"w": side("rock", "table open/open", "words mume:2")})
        self.assertEqual(fk.edge_kind(rock, Room("2", "FIELD"), "w")[0], ROCK)
        # the room across names it on its own side
        across = Room("2", "HILLS", "", sides={"s": side("cliff", "table hills/hills", "hand line 1")})
        self.assertEqual(fk.edge_kind(Room("1", "HILLS"), across, "n")[0], ROCK)

    def test_seeded_pick_is_not_rock(self):
        a = Room("1", "HILLS", "", sides={"s": side("cliff", "table hills/hills", "drop 15.9")})
        self.assertEqual(fk.edge_kind(a, Room("2", "HILLS"), "s")[0], EARTH)

    def test_sandstone_and_ice(self):
        self.assertEqual(fk.edge_kind(Room("1", "HILLS", rock="sandstone"), None, "e")[0], SANDSTONE)
        self.assertEqual(fk.edge_kind(Room("1", "HILLS", rock="ice"), Room("2", "FIELD"), "e")[0], ICE)
        self.assertEqual(fk.edge_kind(Room("1", "HILLS", "A glacier hangs above."), Room("2", "MOUNTAINS"), "e")[0], ICE)


class Families(unittest.TestCase):
    """Package 8: the family by where the face stands (water beside and its kind, drop, region, words)."""

    def test_running_water_low_is_a_cut_bank_high_a_river_cliff(self):
        land, river = Room("1", "FOREST", "The steep bank."), Room("2", "WATER")
        self.assertEqual(fk.edge_kind(land, river, "s", 2.5, RUNNING)[0], BANK)
        self.assertEqual(fk.edge_kind(land, river, "s", fk.BANK_DROP, RUNNING)[0], BANK)
        self.assertEqual(fk.edge_kind(land, river, "s", fk.BANK_DROP + 0.5, RUNNING)[0], SANDSTONE)
        # a lake's bank is clay, a river's in the mountains rock
        self.assertEqual(fk.edge_kind(land, river, "s", 2.5, STILL)[0], CLAY)
        self.assertEqual(fk.edge_kind(Room("1", "MOUNTAINS"), river, "s", 2.5, RUNNING)[0], ROCK)

    def test_sea_cliffs_and_chalk_words_are_chalk(self):
        shore = Room("1", "FIELD", "Waves crash into solid cliffs below you.", name="Tall Cliff")
        self.assertEqual(fk.edge_kind(shore, Room("2", "WATER"), "w", 3.0, SEA)[0], CHALK)       # a cliff top's words, low land
        self.assertEqual(fk.edge_kind(Room("1", "FIELD"), Room("2", "WATER"), "w", fk.CHALK_DROP, SEA)[0], CHALK)
        self.assertEqual(fk.edge_kind(Room("1", "FIELD"), Room("2", "WATER"), "w", 2.0, SEA)[0], CLAY)   # a low shore, no words
        self.assertEqual(fk.edge_kind(Room("1", "HILLS", rock="chalk"), None, "e")[0], CHALK)
        # the mountains stay rock whatever the sea
        self.assertEqual(fk.edge_kind(Room("1", "MOUNTAINS"), Room("2", "WATER"), "w", 20.0, SEA)[0], ROCK)
        # "cliff" without the sea is rock (hard words)
        self.assertEqual(fk.edge_kind(Room("1", "FIELD", "A sheer cliff."), Room("2", "FIELD"), "w", 9.0)[0], ROCK)

    def test_dry_hills_sandstone_else_clay(self):
        self.assertEqual(fk.edge_kind(Room("1", "HILLS", region="dunland"), Room("2", "FIELD"), "e", 6.0)[0], SANDSTONE)
        self.assertEqual(fk.edge_kind(Room("1", "HILLS", region="misty_mountains"), Room("2", "FIELD"), "e", 6.0)[0], CLAY)
        self.assertEqual(fk.edge_kind(Room("1", "FIELD", region="dunland"), Room("2", "FIELD"), "e", 6.0)[0], CLAY)

    def test_variants_seeded_and_all_used(self):
        seen = {fk.variant_of(c) for c in range(400)}
        self.assertEqual(seen, set(range(fk.VARIANTS)))
        self.assertEqual([fk.variant_of(c) for c in (7, 99, 12345)], [fk.variant_of(c) for c in (7, 99, 12345)])

    def test_faces_word(self):
        self.assertEqual(fk.faces_word({"w": ["sandstone", 0, 9.0], "n": ["bank", 2, 2.0]}), "nB2wS0")


class FacesByte(unittest.TestCase):
    def land(self):
        """3 x 2 cells: room A (hills) at cell (0, 0), room B (mountains) at (1, 0), open land elsewhere; a cut down the middle of
        cell (0, 0)'s east half, steep land in open cell (2, 1)."""
        fine = np.zeros((16, 24), np.float32)
        bits = np.zeros((16, 24), np.uint8)
        fine[0:8, 0:6] = 10.0
        bits[0:8, 5] = 1                       # a cut to the east of column 5, inside A's cell
        fine[8:16, 20:24] = 6.0                # a step in open land, cells (2, 1)
        fine[0:8, 8:16] = 0.0
        rooms = {"A": Room("A", "HILLS"), "B": Room("B", "MOUNTAINS")}
        cells = {(0, 0): "A", (1, 0): "B"}
        return fine, bits, rooms, cells

    def test_every_cut_has_a_kind(self):
        fine, bits, rooms, cells = self.land()
        faces, sides, census = fk.point_kinds(fine, bits, rooms, cells, say=lambda *a: None)
        self.assertEqual(census["untagged_cuts"], 0)
        cut = (bits & 3) != 0
        self.assertTrue(np.all(faces[cut] & fk.TAGGED))
        # A's east edge meets the mountains: rock
        self.assertTrue(np.all((faces[cut] & fk.KIND_MASK) == ROCK))

    def test_open_land_left_to_the_slope_rule(self):
        fine, bits, rooms, cells = self.land()
        faces, _, _ = fk.point_kinds(fine, bits, rooms, cells, say=lambda *a: None)
        self.assertFalse(np.any(faces[8:16, 18:24] & fk.TAGGED))

    def test_earth_beside_a_hill(self):
        fine, bits, rooms, cells = self.land()
        rooms["B"] = Room("B", "FIELD")
        faces, sides, census = fk.point_kinds(fine, bits, rooms, cells, say=lambda *a: None)
        cut = (bits & 3) != 0
        self.assertTrue(np.all((faces[cut] & fk.KIND_MASK) == EARTH))
        self.assertGreater(census["steep_points"]["clay"], 0)
        # the rooms' face sides: A's east, B's west, one family and variant
        self.assertEqual(sides["A"]["e"][0], "clay")
        self.assertEqual(sides["B"]["w"][:2], sides["A"]["e"][:2])

    def test_a_hand_summit_is_mountain_rock(self):
        """A face between a hill room and a hand's summit (land_hand.json: mountain land with no room) is the mountains' rock, never the
        hill's earth (MAPEDIT.162/330: one rock tone over the whole mountain); the summit has no face sides of its own."""
        fine, bits, rooms, cells = self.land()
        del cells[(1, 0)]
        cut = (bits & 3) != 0
        faces, sides, _ = fk.point_kinds(fine, bits, rooms, cells, say=lambda *a: None)
        self.assertTrue(np.all((faces[cut] & fk.KIND_MASK) == EARTH))
        faces, sides, _ = fk.point_kinds(fine, bits, rooms, cells, say=lambda *a: None, summits={(1, 0)})
        self.assertTrue(np.all((faces[cut] & fk.KIND_MASK) == ROCK))
        self.assertEqual(sides["A"]["e"][0], "rock")
        self.assertNotIn("", sides)

    def test_summit_cells_are_the_cells_within_the_radius(self):
        cells = fk.summit_cells([{"at": (10.0, -5.0), "radius": 1.0}], (8, -3))
        self.assertEqual(cells, {(2, 2), (1, 2), (3, 2), (2, 1), (2, 3)})

    def test_drop_and_water_read_across_the_fall(self):
        fine, bits, rooms, cells = self.land()
        rooms["B"] = Room("B", "WATER")
        water = np.zeros(fine.shape, np.uint8)
        water[0:8, 8:16] = RUNNING                                        # B's cell is a river
        faces, sides, census = fk.point_kinds(fine, bits, rooms, cells, say=lambda *a: None, water=water)
        cut = (bits & 3) != 0
        # a 10-unit drop by running water: a river cliff of sandstone
        self.assertTrue(np.all((faces[cut] & fk.KIND_MASK) == SANDSTONE))
        self.assertEqual(sides["A"]["e"][2], 10.0)
        fine[0:8, 0:6] = 3.0                                              # a low bank: a cut bank
        faces, sides, _ = fk.point_kinds(fine, bits, rooms, cells, say=lambda *a: None, water=water)
        self.assertTrue(np.all((faces[cut] & fk.KIND_MASK) == BANK))


class MouthFaces(unittest.TestCase):
    """FIX.548 (the user on 118877 E: "bad colour pick for the entrance!"): a laid cave mouth's face takes the family of the faces beside
    it in its room and the room beyond, else its room's own ground (earth, the mountains' rock), never a contrasting default."""

    def test_the_faces_beside_it_decide(self):
        faces = {"1": {"n": ["rock", 0, 5.0, ""], "e": ["sandstone", 1, 6.0, ""], "w": ["rock", 2, 4.0, ""]}, "2": {"s": ["clay", 0, 3.0, ""]}}
        rooms = {"1": Room("1", "HILLS"), "2": Room("2", "FIELD")}
        self.assertEqual(fk.mouth_family(faces, "1", "e", "2", {("1", "e")}, rooms)[0], ROCK)        # its room's: rock twice; its own not
        self.assertEqual(fk.mouth_family({"1": {"e": ["sandstone", 0, 6.0, ""]}, "2": {"s": ["clay", 0, 3.0, ""], "w": ["rock", 0, 3.0, ""]}},
                                         "1", "e", "2", {("1", "e")}, rooms)[0], CLAY, "none in its room: the room beyond's (its edge not)")

    def test_with_no_faces_beside_it_the_rooms_own_ground(self):
        only = {"1": {"e": ["sandstone", 0, 6.0, ""]}}
        self.assertEqual(fk.mouth_family(only, "1", "e", None, {("1", "e")}, {"1": Room("1", "HILLS", region="dunland")})[0], CLAY)
        self.assertEqual(fk.mouth_family(only, "1", "e", None, {("1", "e")}, {"1": Room("1", "MOUNTAINS")})[0], ROCK)

    def test_the_points_and_the_rooms_sides_follow_it(self):
        fine, bits, rooms, cells = FacesByte().land()
        rooms["A"], rooms["B"] = Room("A", "HILLS", region="dunland"), Room("B", "FIELD")
        fine[8:16, 0:6] = 10.0                 # A's land runs on south: its east side is its only face
        cut = (bits & 3) != 0
        faces, sides, _ = fk.point_kinds(fine, bits, rooms, cells, say=lambda *a: None)
        self.assertTrue(np.all((faces[cut] & fk.KIND_MASK) == SANDSTONE), "dry hills: the orange sandstone")
        faces, sides, _ = fk.point_kinds(fine, bits, rooms, cells, say=lambda *a: None, mouths={("A", "e")})
        self.assertTrue(np.all((faces[cut] & fk.KIND_MASK) == CLAY), "a mouth's face: its room's earth")
        self.assertEqual((sides["A"]["e"][0], sides["B"]["w"][0]), ("clay", "clay"))
        cells[(0, 1)] = "C"
        rooms["C"] = Room("C", "MOUNTAINS")
        fine[8:16, 0:8] = 0.0                  # a rock face on A's south, onto the mountains
        faces, sides, _ = fk.point_kinds(fine, bits, rooms, cells, say=lambda *a: None, mouths={("A", "e")})
        self.assertEqual((sides["A"]["s"][0], sides["A"]["e"][0]), ("rock", "rock"), "the face beside it")


class FacesMap(unittest.TestCase):
    def test_shares_spread_and_fade(self):
        per = fk.PER // fk.TEXELS_PER_CELL
        faces = np.zeros((per * 8, per * 8), np.uint8)
        faces[0:per, 0:per] = fk.TAGGED | fk.EARTH                       # texel (0, 0): all clay
        faces[0:per, per * 4:per * 5] = fk.TAGGED | fk.ROCK               # texel (0, 4): rock
        faces[per * 4, per * 4] = fk.TAGGED | (2 << fk.VARIANT_SHIFT) | fk.SANDSTONE   # texel (4, 4): one sandstone point, variant 2
        faces[per * 7:per * 8, per * 7:per * 8] = fk.TAGGED | (3 << fk.VARIANT_SHIFT) | fk.CHALK  # texel (7, 7): chalk, variant 3
        faces[per * 7, per * 7] = fk.TAGGED | fk.BANK                     # ... and one cut bank point among it
        m = fk.faces_map(faces)
        self.assertEqual(m.shape, (8, 8, 2))
        self.assertEqual(int(m[0, 0, 0]), 255)
        self.assertEqual(int(m[0, 0, 1]), 4)                              # family 0 (clay), variant 0
        self.assertEqual(int(m[0, 4, 0]), 0)
        self.assertEqual(int(m[4, 4, 0]), 255)
        self.assertEqual(int(m[4, 4, 1]), fk.FAMILY_STEP * fk.SOFT_ORDER.index(SANDSTONE) + fk.VARIANT_STEP * 2 + 4)
        self.assertEqual(int(m[7, 7, 1]), fk.FAMILY_STEP * fk.SOFT_ORDER.index(CHALK) + fk.VARIANT_STEP * 3 + 4)   # the most common
        self.assertEqual(int(m[1, 1, 0]), 255)                            # the earth runs on a texel ...
        self.assertEqual(int(m[2, 0, 0]), 255)                            # ... and two
        self.assertEqual(int(m[7, 0, 0]), 0)                              # and no further


class HillsEarthCliffs(unittest.TestCase):
    """side_kinds_step() on a made-up pair of rooms (package 7)."""

    def kinds(self, hi_cls, lo_cls, drop, stony=False, lo_terrain="FIELD", hi_klass="natural", hill=False, facts=None, excluded="", walked=False, slopes=None):
        rooms = {"1": {"cls": hi_cls, "terrain": "HILLS"}, "2": {"cls": lo_cls, "terrain": lo_terrain}}
        floors = {"1": drop, "2": 0.0}
        ctx = types.SimpleNamespace(
            klass={"1": hi_klass, "2": "water" if lo_terrain in pf.WATER_TERRAINS else "natural"}, rooms=rooms, timing={}, win_ids=["1", "2"],
            pairs={("1", "2"): {"mid": (0.5, 0.0), "letter": "e", "walked": walked, "climb": False}},
            pv=lambda i, x, y: floors[i],
            words={i: ({}, None, None, None, {"stony": stony}) for i in ("1", "2")})
        ctx.pc = types.SimpleNamespace(side_facts=facts or {}, rock_edges={}, abrupt_faces={frozenset(("1", "2")): "hill"} if hill else {})
        ctx.pc.hill_exclusions = {frozenset(("1", "2")): excluded} if excluded else {}
        ctx.pc.hand_slopes = slopes or {}
        planes_region.side_kinds_step(ctx)
        return ctx.side_kinds[0]

    def test_a_barrier_stops_the_terrain_class_from_recreating_a_hill_cliff(self):
        for hi, lo in (("hills", "field"), ("field", "hills")):
            rec = self.kinds(hi, lo, 6.0, excluded="thorns")
            self.assertEqual((rec["kind"], rec["why"]), ("slope", "thorns"))
        self.assertEqual(self.kinds("hills", "field", 6.0, excluded="thorns", walked=True)["kind"], "walk")

    def test_a_hand_slope_is_a_slope_whatever_the_words_or_the_hill(self):
        facts = {"1": {"e": {"angle": 84.0}}}
        for slopes in ({"1": {"e": "line"}}, {"2": {"w": "line"}}):
            rec = self.kinds("hills", "field", 6.0, facts=facts, slopes=slopes)
            self.assertEqual((rec["kind"], rec["angle"]), ("face", pf.ANGLE_SLOPE), slopes)
        for slopes in ({"1": {"w": "line"}}, {"2": {"e": "line"}}):
            self.assertEqual(self.kinds("hills", "field", 6.0, slopes=slopes)["angle"], pf.ANGLE_EARTH, slopes)

    def test_a_hill_face_is_a_cliff_whatever_gentler_fact_or_land(self):
        """FEAT.226: a hill face (landform_field.face_pairs()) is at least the earth cliff over the hills' face drop, a gentle side fact
        or the plain standing higher notwithstanding."""
        for hi, lo, facts in (("hills", "field", {"1": {"e": {"angle": 45.0}}}), ("field", "hills", None)):
            rec = self.kinds(hi, lo, pf.FACE_DROP_OF["hills"] + 0.5, hill=True, facts=facts)
            self.assertEqual(rec["kind"], "face", (hi, lo))
            self.assertGreaterEqual(rec["angle"], pf.ANGLE_EARTH, (hi, lo))

    def test_no_hill_side_over_the_threshold_is_a_slope(self):
        for drop in (pf.FACE_DROP_OF["hills"] + 0.01, 2.0, 4.0, 7.9, 12.0):
            for lo in ("hills", "field", "forest", "water"):
                rec = self.kinds("hills", lo, drop)
                self.assertEqual(rec["kind"], "face", (drop, lo))
                self.assertEqual(rec["angle"], pf.ANGLE_EARTH, (drop, lo))
                self.assertGreaterEqual(rec["angle"], 75.0)          # letter C: a cut
                self.assertEqual(rec["face_drop"], pf.FACE_DROP_OF["hills"])   # face_bands_step() tapers its band from it

    def test_under_the_threshold_a_slope(self):
        self.assertEqual(self.kinds("hills", "hills", 1.4)["kind"], "slope")

    def test_stony_hills_stay_stony(self):
        self.assertEqual(self.kinds("hills", "hills", 3.0, stony=True)["angle"], pf.ANGLE_STONY)

    def test_land_over_water_is_a_cut_bank(self):
        # package 8: natural land over a room of water, unwalked, is a steep earth face from BANK_FACE_DROP
        for hi in ("forest", "field", "hills"):
            for terrain in ("WATER", "RAPIDS", "SHALLOW"):
                rec = self.kinds(hi, "water", pf.BANK_FACE_DROP + 0.1, lo_terrain=terrain)
                self.assertEqual(rec["kind"], "face", (hi, terrain))
                self.assertEqual(rec["angle"], pf.ANGLE_EARTH, (hi, terrain))
                self.assertEqual(rec["face_drop"], pf.BANK_FACE_DROP)
        self.assertEqual(self.kinds("forest", "water", pf.BANK_FACE_DROP - 0.1, lo_terrain="WATER")["kind"], "slope")
        # a town's quay or a road over the water is not a bank; a field over a field keeps its slope
        self.assertEqual(self.kinds("field", "water", 2.0, lo_terrain="WATER", hi_klass="built")["kind"], "slope")
        self.assertEqual(self.kinds("field", "water", 3.0, lo_terrain="WATER", hi_klass="built")["angle"], pf.ANGLE_SLOPE)

    def test_fields_keep_the_old_slope(self):
        self.assertEqual(self.kinds("field", "field", 2.0)["kind"], "slope")
        self.assertEqual(self.kinds("field", "field", 3.0)["angle"], pf.ANGLE_SLOPE)


class CornerOnlyAtTheSideEnds(unittest.TestCase):
    """abrupt_face.side_strip(): a face pair's shared side takes its band whatever third stand area is near, along the side less
    CORNER_END at each end (where three cells meet), within half a cell of the side line; no shared side, no strip."""

    def test_the_strip_is_the_side_less_its_ends(self):
        box = {"west": 0, "north": 10}
        pair = {"letter": "s", "mid": (3.0, 4.5), "len": 1.0}      # the side between cells (3, 5) and (3, 4)
        win = (0, 12 * pf.FINE, 0, 8 * pf.FINE)
        W = win[3] - win[2]
        flat = abrupt_face.side_strip(pair, box, win, lambda r, c: np.ones(r.shape, bool))
        rows, cols = flat // W, flat % W
        ex = east_cells(box, cols.astype(float))
        ny = north_cells(box, rows.astype(float))
        self.assertTrue(len(flat))
        self.assertTrue(((0.5 - np.abs(ex - 3.0)) * 16.0 > abrupt_face.CORNER_END).all())
        self.assertTrue((np.abs(ny - 4.5) <= 0.5).all())
        self.assertEqual(sorted(set(cols)), [c for c in range(3 * pf.FINE, 4 * pf.FINE)
                                             if (0.5 - abs(east_cells(box, float(c)) - 3.0)) * 16.0 > abrupt_face.CORNER_END])
        self.assertEqual(len(abrupt_face.side_strip(None, box, win, lambda r, c: np.ones(r.shape, bool))), 0)
        none = abrupt_face.side_strip(pair, box, win, lambda r, c: np.zeros(r.shape, bool))
        self.assertEqual(len(none), 0)


class ReadRock(unittest.TestCase):
    """FEAT.289: the land reading's rock family (the compiled room_land row's `rock`) names the face's family."""

    def test_a_read_stone_wins_over_every_rule_but_ice_words(self):
        self.assertEqual(fk.edge_kind(Room("1", "MOUNTAINS", rock="limestone"), Room("2", "FIELD"), "e", 9.0)[0], CHALK)
        self.assertEqual(fk.edge_kind(Room("1", "FIELD", "A sheer cliff.", rock="sandstone"), None, "e", 9.0)[0], SANDSTONE)
        self.assertEqual(fk.edge_kind(Room("1", "FIELD", rock="granite"), Room("2", "WATER"), "w", 2.0, RUNNING)[0], ROCK)
        self.assertEqual(fk.edge_kind(Room("1", "FIELD", "A glacier.", rock="granite"), None, "e")[0], ICE)

    def test_a_read_earth_yields_to_the_mountains_hard_ground_only(self):
        self.assertEqual(fk.edge_kind(Room("1", "FIELD", "A sheer cliff.", rock="clay"), Room("2", "FIELD"), "e", 9.0)[0], CLAY)
        self.assertEqual(fk.edge_kind(Room("1", "FIELD", rock="earth_bank"), Room("2", "FIELD"), "e", 9.0)[0], BANK)
        self.assertEqual(fk.edge_kind(Room("1", "FIELD", rock="peat"), Room("2", "MOUNTAINS"), "e", 9.0)[0], ROCK)
        self.assertEqual(fk.edge_kind(Room("1", "HILLS", rock="clay"), Room("2", "FIELD"), "e", 9.0, abrupt="hill")[0], CLAY)

    def test_words_name_no_rock_on_a_face(self):
        """Chalk and sandstone words are read into the room's rock by the land reading (land_world.rock_row()); the face reads only that."""
        self.assertEqual(fk.edge_kind(Room("1", "HILLS", "Chalky downs."), Room("2", "FIELD"), "e", 6.0)[0], CLAY)
        self.assertEqual(fk.edge_kind(Room("1", "HILLS", "Red sandstone bluffs."), Room("2", "FIELD"), "e", 6.0)[0], CLAY)


class NamedRange(unittest.TestCase):
    """A face on a named range's mass is the range's rock, whatever a room beside it reads the stone as; ice stays ice."""

    def test_a_ranges_cells_are_its_summits_only(self):
        summits = [{"id": "LH.a", "at": (2.0, -2.0), "radius": 1.0}, {"id": "LH.b", "at": (9.0, -9.0), "radius": 1.0}]
        cells = fk.range_cells(summits, [{"summits": ["LH.a"]}], (0, 0))
        self.assertIn((2, 2), cells)
        self.assertNotIn((9, 9), cells)

    def faces(self, words, ranges):
        fine = np.zeros((16, 32), np.float32)
        fine[:, 8:] = 8.0
        rooms = {"1": Room("1", "HILLS", words), "2": Room("2", "FIELD")}
        cells = {(0, 0): "1", (1, 0): "2"}
        faces, _, _ = fk.point_kinds(fine, np.zeros(fine.shape, np.uint8), rooms, cells, say=lambda *_: None, ranges=ranges)
        return set((faces[(faces & fk.TAGGED) != 0] & fk.KIND_MASK).tolist())

    def test_a_soft_face_on_the_range_is_rock_and_ice_stays(self):
        self.assertNotEqual(self.faces("Grassy hills.", set()), {fk.ROCK})
        self.assertEqual(self.faces("Grassy hills.", {(0, 0)}), {fk.ROCK})
        self.assertIn(fk.ICE, self.faces("A glacier of blue ice.", {(0, 0)}))


if __name__ == "__main__":
    unittest.main()
