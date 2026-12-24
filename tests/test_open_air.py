"""A window stands only where there is open air before it (FIX.1638): what stands before a wall, and the walls the side stage lays."""
import unittest

from bake.coarse_plan import plan_world as pw
from bake.edges import plots
from bake.inputs import open_air, town_ring
from bake.room_rules import wall_kits
from bake.shared.grid import LEVEL_HEIGHT
from bake.side_pieces import city_ring
from bake.side_pieces import side_frames as sf
from bake.side_pieces import side_kits as sk
from tests.test_plots import FRAME as PLOTS
from tests.test_plots import house
from tools.house_lab import bree_crowns, plan, plot_houses, trade_front

FRAME = "space:test-home"
KIT = {"cause": "building", "family": "worked", "hewn": False, "plain": False, "built": True, "kit": "elven_house", "roofed": True, "look": "",
       "tint": [1.0, 1.0, 1.0], "palette": "", "saturation": -1.0}
UP = open_air.WINDOW_UP


def row(x, y, sky="roofed", storey=0, floor=0.0, wide=1.0, deep=1.0):
    return [x, y, wide, deep, storey, floor, 1.0, "kkkk", sky, "INDOORS", "", ""]


def shut(rows, side, up=UP, **more):
    line = rows["a"][0 if side in ("north", "south") else 1] * 16 + 8
    return open_air.shut(open_air.before(rows, "a", side, **more), line, up)


class Before(unittest.TestCase):
    def test_a_closed_room_a_rock_and_raised_earth_stand_before_a_wall_and_an_open_room_does_not(self):
        self.assertTrue(shut({"a": row(0, 0), "b": row(1, 0)}, "east"))
        self.assertTrue(shut({"a": row(0, 0), "b": row(1, 0, "underground")}, "east"))
        self.assertTrue(shut({"a": row(0, 0), "b": row(1, 0, "open", storey=1)}, "east"))
        self.assertFalse(shut({"a": row(0, 0), "b": row(1, 0, "open")}, "east"))
        self.assertFalse(shut({"a": row(0, 0)}, "east"))

    def test_a_house_across_a_walked_alley_leaves_the_window_and_one_nearer_does_not(self):
        reach = open_air.REACH / 16
        self.assertFalse(shut({"a": row(0, 0), "b": row(1 + reach + 0.02, 0)}, "east"))
        self.assertTrue(shut({"a": row(0, 0), "b": row(1 + reach - 0.02, 0)}, "east"))

    def test_an_upper_window_looks_over_a_low_neighbour_and_not_over_a_tall_one(self):
        rows = {"a": row(0, 0), "b": row(1, 0)}
        self.assertFalse(shut(rows, "east", UP + LEVEL_HEIGHT))
        self.assertTrue(shut(rows, "east", UP + LEVEL_HEIGHT, tops={"b": 2 * LEVEL_HEIGHT}))

    def test_a_room_over_an_open_one_is_no_earth(self):
        rows = {"a": row(0, 0), "b": row(1, 0, "open", storey=1), "under": row(1, 0, "open")}
        self.assertFalse(shut(rows, "east"))

    def test_only_the_stretch_behind_a_neighbour_is_shut(self):
        stands = open_air.before({"a": row(0, 0), "b": row(1, 0, deep=0.25)}, "a", "east")
        self.assertTrue(open_air.shut(stands, 2.0, UP))
        self.assertFalse(open_air.shut(stands, 10.0, UP))

    def test_a_cellar_looks_into_the_earth(self):
        self.assertTrue(shut({"a": row(0, 0, floor=-LEVEL_HEIGHT)}, "east", UP - LEVEL_HEIGHT))

    def test_a_gallery_and_a_window_in_the_rooms_own_words_are_air(self):
        rows = {"a": row(0, 0), "b": row(1, 0)}
        self.assertFalse(shut(rows, "east", facts={"b": {"name": "A Covered Balcony"}}))
        self.assertFalse(shut(rows, "east", facts={"a": {"name": "A Hall", "text": "A small window looks to the east."}}))
        self.assertTrue(shut(rows, "east", facts={"a": {"name": "A Hall", "text": "A small window looks to the north."}}))

    def test_the_height_of_the_towns_wall_is_its_modules(self):
        for kind, tall in open_air.RING_TALL.items():
            self.assertEqual(city_ring.MODULE[kind][2], tall)


class TownWall(unittest.TestCase):
    def test_the_towns_own_wall_stands_before_its_outer_sides_only(self):
        rows = {"r%d" % i: row(i % 3, i // 3, "roofed" if i < 3 else "open") for i in range(9)}
        facts = {rid: {"terrain": "CITY", "name": "A Village Lane", "text": ""} for rid in rows}
        edges = [{"key": "r%d:south|" % i, "a": "r%d" % i, "dir_a": "south", "kind": "closed"} for i in range(3)]
        edges += [{"key": "r%d:north|r%d:south" % (i, i + 3), "a": "r%d" % i, "dir_a": "north", "b": "r%d" % (i + 3), "dir_b": "south", "kind": "closed"} for i in range(3)]
        table = {"frames": {FRAME: {"rooms": rows}}, "edges": edges}
        ring = town_ring.towns(table, facts, None)
        self.assertEqual(ring["places"][FRAME]["kind"], town_ring.PALISADE)
        walls = open_air.walls_of(ring, table, facts, {}, {})
        self.assertEqual({face for face in walls}, {("r%d" % i, "south") for i in range(3)})
        self.assertTrue(open_air.shut(walls[("r1", "south")], 24.0, UP))
        self.assertFalse(open_air.shut(walls[("r1", "south")], 24.0, UP + LEVEL_HEIGHT))
        self.assertEqual(open_air.walls_of(ring, table, facts, {}, {("r1", "south"): ("cliff_face", "line")}).keys(), {("r0", "south"), ("r2", "south")})


class LaidWalls(unittest.TestCase):
    ROOMS = 8

    def setUp(self):
        sk.use({"edges": [], "kit_table": {"elven_house": wall_kits.row("elven_house")}})
        self.addCleanup(sk.use, {"edges": []})

    def windows(self, sky="roofed", name="A Hall"):
        rows = {"h%d" % i: [*row(100 + i - 0.5, 49.5, "roofed" if i % 2 else sky)] for i in range(self.ROOMS)}
        edges = []
        for i in range(self.ROOMS):
            edges += [{"key": "h%d:%s|" % (i, side), "a": "h%d" % i, "dir_a": side, "kind": "closed", "kit_a": dict(KIT, roofed=rows["h%d" % i][8] == "roofed"),
                       "closure_a": {"kind": "stone"}} for side in ("north", "south")]
            if i:
                edges.append({"key": "h%d:east|h%d:west" % (i - 1, i), "a": "h%d" % (i - 1), "dir_a": "east", "b": "h%d" % i, "dir_b": "west", "kind": "closed",
                              "kit_a": dict(KIT, roofed=rows["h%d" % (i - 1)][8] == "roofed"), "kit_b": dict(KIT, roofed=rows["h%d" % i][8] == "roofed"),
                              "closure_a": {"kind": "stone"}, "closure_b": {"kind": "stone"}})
        facts = {rid: {"x": 0, "y": 0, "z": 0, "terrain": "INDOORS", "region": "r", "name": name, "text": ""} for rid in rows}
        glazed = {wall_kits.kit_file(file) for file in wall_kits.windows()}
        found = {"between": 0, "outer": 0}
        for storey in sf.lay_frames(pw.make_world(facts), {"frames": {FRAME: {"kind": "portal", "rooms": rows}}, "edges": edges}):
            for key, pieces in storey["result"]["pieces"].items():
                found["outer" if key.endswith("|") else "between"] += sum(piece.role in (sk.KIT, sk.LINING) and piece.mesh.split(":")[1] in glazed for piece in pieces)
        return found

    def test_a_wall_between_two_closed_rooms_has_no_window_and_their_outer_walls_keep_theirs(self):
        found = self.windows()
        self.assertEqual(found["between"], 0)
        self.assertGreater(found["outer"], 0)

    def test_a_closed_rooms_wall_on_an_open_yard_and_on_a_gallery_keeps_its_windows(self):
        self.assertGreater(self.windows(sky="open")["between"], 0)
        self.assertGreater(self.windows(name="A Covered Gallery")["between"], 0)


class PlannedHouses(unittest.TestCase):
    ROWS = {"1": row(0, 0), "2": row(1, 0, "open")}

    def design(self, tall, side="west", **more):
        wall = open_air.Stand(open_air.WALL, 2.0, -100.0, 100.0, 0.0, tall)
        made = plots.table([house("1", storeys=2, **more)], {PLOTS: {"rooms": self.ROWS}}, [], plots.Sight(walls={("1", side): [wall]}))
        return plots.Plot.read(made[0]["design"])

    def windows(self, plot, side):
        yaw = trade_front.YAW[side]
        crown = plot_houses.built(plot.name)
        return {round(p["origin"][1] / LEVEL_HEIGHT) for p in [*crown["placements"], *crown["miniature_ground"]]
                if p["part"] == "window" and p["shape"] == "anchor" and round(p["yaw"]) % 360 == yaw and p["layer"] != "roof"}

    def test_a_town_wall_blanks_the_storeys_it_stands_before_and_leaves_the_rest(self):
        low, tall = self.design(6.0), self.design(20.0)
        self.assertEqual((low.closed[(0, 0)], low.low), (set(), {(0, 0): {"west"}}))
        self.assertEqual((tall.closed[(0, 0)], tall.low), ({"west"}, {}))
        plain = plots.Plot.read(plots.table([house("1", storeys=2)], {PLOTS: {"rooms": self.ROWS}}, [])[0]["design"])
        both = self.windows(plain, "west")
        self.assertEqual(len(both), 2)
        self.assertEqual(self.windows(low, "west"), {max(both)})
        self.assertEqual(self.windows(tall, "west"), set())
        for plot in (low, tall):
            self.assertEqual(self.windows(plot, "north"), both)

    def test_a_towns_house_loses_the_window_its_neighbour_stands_before(self):
        rows = {"a": row(0, 0), "b": row(1, 0)}
        fixture, anchor = bree_crowns._multi_room_fixture("t", [(0, 0)], 2, "x", "thatch", 45.0, plan.Face())
        for tops, storeys in (({}, {1}), ({"b": 2 * LEVEL_HEIGHT}, set())):
            left = bree_crowns.glazed(fixture, anchor, rows, ["a"], bree_crowns.walled_in(rows, ["a"], plots.Sight(tops=tops)))
            floors = {room.key: room.storey for room in fixture.rooms}
            self.assertEqual({floors[o.room] for o in left.openings if o.side == "east"}, storeys)
            self.assertEqual([o for o in left.openings if o.side != "east"], [o for o in fixture.openings if o.side != "east"])


if __name__ == "__main__":
    unittest.main()
