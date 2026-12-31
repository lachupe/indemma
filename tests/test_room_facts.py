"""Room facts in Python (bake/room_rules/room_facts/, bake/rooms/transform_rooms.py) on a made-up map: the rules (one sky, one maze, the water bodies, a
room's reads), and the step on the piece store: an edit run on the base store == the cold run of the edited map, byte for byte, and one
worker == twelve.

    python3 -m unittest tests.test_room_facts
"""
import json
import os
import shutil
import sys
import tempfile
import unittest
from types import SimpleNamespace
from unittest import mock
from xml.sax.saxutils import escape, quoteattr

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
from bake.rooms import transform_rooms
from bake.inputs import transform  # noqa: E402
from bake.room_rules.room_facts import overlay as overlay_mod, reads  # noqa: E402
from bake.room_rules.room_facts import presentation  # noqa: E402
from bake.room_rules.room_facts.catalogue import Catalogue  # noqa: E402
from bake.room_rules.room_facts.layout import Layout  # noqa: E402
from bake.room_rules.room_facts.overlay import Overlay  # noqa: E402
from bake.room_rules.room_facts.people import People  # noqa: E402
from bake.room_rules.room_facts.sky import WATER_ROOMS  # noqa: E402
from bake.room_rules.room_facts.world import World  # noqa: E402
from bake.shared.store import Store  # noqa: E402
from tests import way_kinds  # noqa: E402

QUIET = lambda *a, **k: None    # noqa: E731
OFFSETS = ((-1, 0, 0), (0, 1, 0), (1, 0, 0), (0, -1, 0))
AROUND = [(x, y) for y in (-1, 0, 1) for x in (-1, 0, 1) if (x, y) != (0, 0)]

# id: [server, name, area, terrain, (x, y, z), {dir: [targets]}, {dir: [flags]}, description]
BASE = {
    1: ["101", "A Dark Tunnel", "Moria", "TUNNEL", (0, 0, 0), {"east": [2]}, {}, "Rough rock walls close in."],
    2: ["102", "A Cold Pool", "Moria", "WATER", (1, 0, 0), {"west": [1], "east": [3]}, {}, "Black water fills the cave."],
    3: ["103", "Another Tunnel", "Moria", "TUNNEL", (2, 0, 0), {"west": [2]}, {}, "The tunnel goes on."],
    4: ["104", "Twisty Passages", "Moria", "CITY", (0, 5, 0), {"north": [5], "up": [6]}, {"up": ["RANDOM"]}, "All alike."],
    5: ["105", "Twisty Passages", "Moria", "CITY", (0, 6, 0), {"south": [4]}, {}, "All alike."],
    6: ["106", "A Ledge", "Moria", "MOUNTAINS", (0, 5, 1), {"down": [4]}, {}, "A narrow ledge."],
    7: ["107", "Under the Old Oak", "Bree", "FOREST", (40, 0, 0), {"up": [8]}, {}, "A huge oak stands here."],
    8: ["108", "In the Branches", "Bree", "FOREST", (40, 0, 1), {"down": [7]}, {}, "High in the branches of the oak."],
    9: ["109", "A Small Shop", "Bree", "INDOORS", (41, 0, 0), {"west": [7]}, {}, "A cosy shop."],
}


WRITTEN_WORLD = ""


def edited():
    rooms = {k: list(v) for k, v in BASE.items()}
    rooms[9][5] = {"west": [7], "north": [10]}
    rooms[10] = ["110", "A Back Room", "Bree", "INDOORS", (41, 1, 0), {"south": [9]}, {}, "Dusty shelves."]
    return rooms


def write_map(folder, rooms):
    out = ['<?xml version="1.0" encoding="UTF-8"?>', '<map type="mmapper2xml" version="1.0.0">']
    for rid, (server, name, area, terrain, (x, y, z), exits, flags, said) in sorted(rooms.items()):
        out.append('    <room id="%d" server_id="%s" name=%s>' % (rid, server, quoteattr(name)))
        out.append("        <area>%s</area>\n        <terrain>%s</terrain>" % (escape(area), terrain))
        out.append("        <description>%s</description>" % escape(said))
        out.append('        <coord x="%d" y="%d" z="%d"/>' % (x, y, z))
        for d, targets in exits.items():
            flagged = "".join("<exitflag>%s</exitflag>" % f for f in flags.get(d, ()))
            out.append('        <exit dir="%s">%s%s</exit>' % (d, flagged, "".join("<to>%d</to>" % t for t in targets)))
        out.append("    </room>")
    out.append("</map>")
    with open(folder + ".xml", "w", encoding="utf-8") as handle:
        handle.write("\n".join(out) + "\n")
    import map_import
    map_import.fresh_seed(folder + ".xml", folder)


def write_project(folder):
    for rel in overlay_mod.DEFAULTS:
        path = os.path.join(folder, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        doc = {"schema": 4, "world": "mume"}
        if rel == overlay_mod.FOUND:
            doc.update(found={}, spaces={}, rooms={}, facts={})
        if rel.endswith(".gz"):
            import gzip
            with gzip.open(path, "wt", encoding="utf-8") as handle:
                json.dump(doc, handle)
        else:
            with open(path, "w", encoding="utf-8") as handle:
                json.dump(doc, handle)
    readings = os.path.join(folder, "data/world/readings")
    os.makedirs(readings, exist_ok=True)
    open(os.path.join(readings, "r.jsonl"), "w").close()
    regions = os.path.join(folder, "data/overlays/regions.json")
    with open(regions, "w", encoding="utf-8") as handle:
        json.dump({"schema": 4, "world": "mume", "areas": {"Bree": {"region": "bree"}, "Moria": {"region": "moria"}}}, handle)


def layout_views(catalogue):
    views = {}
    for rid, room in catalogue.rooms.items():
        x, y, z = room["coord"]
        beside = [list(catalogue.cells.get((x + dx, y + dy, z), ())) for dx, dy, _ in OFFSETS]
        steps = {}
        for direction in room["exits"]:
            for target in catalogue.targets(rid, direction):
                tx, ty, tz = catalogue.rooms[target]["coord"]
                side = ("west", "north", "east", "south").index(direction) if direction in ("west", "north", "east", "south") else -1
                adjacent = target in beside[side] if side >= 0 else (tx, ty) == (x, y) and tz - z == (1 if direction == "up" else -1)
                steps.setdefault(direction, {})[target] = {"adjacent": adjacent, "rise": 3.0 * (tz - z)}
        views[catalogue.keys[rid]] = {"frame": WRITTEN_WORLD, "space": WRITTEN_WORLD, "family": "", "walls": "", "parents": [], "group": WRITTEN_WORLD,
                                      "cell": [x, y, z], "centre": [x, y], "size": [1, 1], "scale": 1.0, "realised": False, "floor": 0.0,
                                      "beside": beside, "around": [list(catalogue.cells.get((x + a, y + b, z), ())) for a, b in AROUND],
                                      "side_door": [False] * 4, "door_only": [""] * 4, "outer_portal": [""] * 4,
                                      "inner_footprint": [False] * 4, "side_models": [], "incoming": [], "steps": steps, "paths": [],
                                      "under": [], "level": [], "deck_over": "", "under_bridge": "", "river_under": "", "deck_banks": [],
                                      "flow": [0.0, 0.0], "by_cell": True, "edge_rooms": [[list(b)] for b in beside],
                                      "cell_rooms": [rid if (a, b) == (0, 0) else next(iter(catalogue.cells.get((x + a, y - b, z), [""])))
                                                     for b in (-1, 0, 1) for a in (-1, 0, 1)], "ways": way_kinds.of_exits(room["exits"])}
    views["meta"] = {"paths_drawn": True}
    return views


def world(folder):
    catalogue = Catalogue.read(os.path.join(folder, "map"))
    views = layout_views(catalogue)
    views.pop("meta")
    layout = Layout({catalogue.ids[k]: v for k, v in views.items()})
    w = World(catalogue, Overlay.load(catalogue, os.path.join(folder, "project")), People({}), layout)
    w.prepare()
    return w


def put_layout(store, map_path):
    catalogue = Catalogue.read(map_path)
    with store.tx() as tx:
        views = layout_views(catalogue)
        for key in list(tx.keys("layout_room")):
            if key not in views:
                tx.remove("layout_room", key, "layout_rooms")
        for key, view in views.items():
            tx.put("layout_room", key, view, "layout_rooms")
        for key in catalogue.keys.values():
            tx.put("props_room", key, {}, "props")


def run_rooms(store_path, map_path, project, out):
    saved = dict(transform_rooms.RUN)
    transform_rooms.RUN.update(map=map_path, out=out)
    store = Store(store_path)
    try:
        put_layout(store, map_path)
        return transform.run(transform_rooms.STEP, store, map_path, os.path.join(project, "data/world/readings"), project, say=QUIET)
    finally:
        transform_rooms.RUN.clear()
        transform_rooms.RUN.update(saved)
        store.close()


class Rules(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.mkdtemp(prefix="room_facts_")
        write_map(os.path.join(cls.tmp, "map"), BASE)
        write_project(os.path.join(cls.tmp, "project"))
        cls.w = world(cls.tmp)

    @classmethod
    def tearDownClass(cls):
        shutil.rmtree(cls.tmp, ignore_errors=True)

    def test_a_room_of_the_world_is_at_no_edge_of_a_space(self):
        from bake.room_rules.side_records import boundary
        for rid in self.w.catalogue.rooms:
            for side in range(4):
                self.assertFalse(boundary.edge_of_space(self.w, rid, side), "%s side %d" % (rid, side))

    def test_caves_are_underground(self):
        self.assertEqual(self.w.sky.sky("1"), "underground")
        self.assertTrue(self.w.sky.indoor("1"))

    def test_roofed_cavern_and_tunnel_are_not_caves(self):
        from bake.room_rules.room_facts import facts, presentation
        rooms = {
            31: ["131", "Living Room", "Bree", "INDOORS", (0, 0, 0), {"north": [32], "south": [33]}, {}, "Wooden hut."],
            32: ["132", "Kitchen", "Bree", "CAVERN", (0, 1, 0), {"south": [31]}, {}, "A stove with a chimney."],
            33: ["133", "Sleeping Quarters", "Bree", "TUNNEL", (0, -1, 0), {"north": [31]}, {}, "Bare floorboards."],
        }
        tmp = tempfile.mkdtemp(prefix="room_facts_roofed_cave_")
        try:
            write_map(os.path.join(tmp, "map"), rooms)
            write_project(os.path.join(tmp, "project"))
            catalogue = Catalogue.read(os.path.join(tmp, "map"))
            views = layout_views(catalogue)
            views.pop("meta")
            overlay = Overlay.load(catalogue, os.path.join(tmp, "project"))
            overlay.data["rooms"]["32"] = {"sky": "roofed"}
            overlay.data["rooms"]["33"] = {"sky": "roofed"}
            w = World(catalogue, overlay, People({}), Layout({catalogue.ids[k]: v for k, v in views.items()}))
            w.prepare()
            for rid in ("32", "33"):
                row = facts.room_of(w, rid)
                self.assertEqual(row["sky"], "roofed")
                self.assertFalse(row["cave"])
                self.assertEqual(row["masonry"], "worked")
                self.assertFalse(presentation.in_rock(w, rid))
                self.assertEqual(presentation.stated_kind(w, rid), "stone")
                self.assertEqual(presentation.cave_masonry(w, rid, 0, []), "")
            self.assertEqual(presentation.cave_masonry(w, "31", 1, ["32"]), "")
            self.assertEqual(presentation.cave_masonry(w, "31", 3, ["33"]), "")
        finally:
            shutil.rmtree(tmp, ignore_errors=True)

    def test_an_underground_room_below_a_house_is_its_cellar_and_a_cave_stays_a_cave(self):
        from bake.room_rules.room_facts import facts, presentation
        rooms = {
            61: ["161", "Ruined Farmhouse", "Bree", "FIELD", (0, 0, 0), {"down": [62]}, {}, "Only a few walls remain."],
            62: ["162", "A Musty Room", "Bree", "TUNNEL", (0, 0, -1), {"up": [61]}, {}, "Broken barrels lie here."],
            63: ["163", "A Green Hill", "Bree", "HILLS", (5, 0, 0), {"down": [64]}, {}, "Grass."],
            64: ["164", "A Musty Room", "Bree", "TUNNEL", (5, 0, -1), {"up": [63]}, {}, "Broken barrels lie here."],
            65: ["165", "A Hut", "Bree", "INDOORS", (10, 0, 0), {"down": [66]}, {}, "A small hut."],
            66: ["166", "Sleeping Room", "Bree", "TUNNEL", (10, 0, -1), {"up": [65]}, {}, "Under the floor a natural cave has been widened."],
            67: ["167", "A Cottage", "Bree", "INDOORS", (15, 0, 0), {"down": [68]}, {}, "A small cottage."],
            68: ["168", "Black Hole", "Bree", "CAVERN", (15, 0, -1), {"up": [67]}, {}, "It is dark."],
            69: ["169", "A Tower", "Bree", "INDOORS", (20, 0, 0), {"down": [70]}, {}, "A tall tower."],
            70: ["170", "Dank Room", "Bree", "CAVERN", (20, 0, -1), {"up": [69]}, {}, "It was hacked and hewed until the old walls barely show."],
            71: ["171", "A Barn", "Bree", "INDOORS", (25, 0, 0), {"down": [72]}, {}, "A dusty barn."],
            72: ["172", "Under the Barn", "Bree", "TUNNEL", (25, 0, -1), {"up": [71]}, {}, "Soil keeps falling from the ceiling."],
            73: ["173", "A Watch Post", "Bree", "INDOORS", (30, 0, 0), {"down": [74]}, {}, "Carved from the living rock of the peak."],
            74: ["174", "Stair Head", "Bree", "TUNNEL", (30, 0, -1), {"up": [73]}, {}, "The stair ends here."],
            75: ["175", "An Old House", "Bree", "INDOORS", (35, 0, 0), {"down": [76]}, {}, "A small house."],
            76: ["176", "Crude Cellar", "Bree", "TUNNEL", (35, 0, -1), {"up": [75]}, {}, "Level, as opposed to the roughly-carved walls."],
            77: ["177", "A Ruined Building", "Bree", "INDOORS", (40, 0, 0), {"down": [78]}, {}, "A room full of bricks."],
            78: ["178", "Under the Altar", "Bree", "CAVERN", (40, 0, -1), {"up": [77]}, {}, "Someone has dug out a rather large room."],
        }
        tmp = tempfile.mkdtemp(prefix="room_facts_cellar_")
        try:
            write_map(os.path.join(tmp, "map"), rooms)
            write_project(os.path.join(tmp, "project"))
            catalogue = Catalogue.read(os.path.join(tmp, "map"))
            views = layout_views(catalogue)
            views.pop("meta")
            overlay = Overlay.load(catalogue, os.path.join(tmp, "project"))
            people = People({"61": ["mannish", "room"]})
            w = World(catalogue, overlay, people, Layout({catalogue.ids[k]: v for k, v in views.items()}))
            w.prepare()
            cellar = facts.room_of(w, "62")
            self.assertFalse(cellar["cave"])
            self.assertEqual((cellar["masonry"], cellar["closed"]), ("worked", "stone"))
            self.assertTrue(cellar["kit"])
            self.assertEqual(cellar["culture"], w.people.kit_culture("61"))
            self.assertFalse(presentation.in_rock(w, "62"))
            for rid in ("64", "66", "68", "70", "72", "74", "76", "78"):
                row = facts.room_of(w, rid)
                self.assertTrue(row["cave"], rid)
                self.assertEqual((row["masonry"], row["kit"]), ("natural", ""), rid)
                self.assertTrue(presentation.in_rock(w, rid), rid)
        finally:
            shutil.rmtree(tmp, ignore_errors=True)

    def test_hollow_or_built_as_the_found_tool_answers_it(self):
        from bake.room_rules.room_facts import look
        with open(os.path.join(ROOT, "tests", "fixtures", "parity", "room_hollow.json"), encoding="utf-8") as handle:
            cases = json.load(handle)["cases"]
        self.assertTrue(cases)
        for case in cases:
            asked = (case["terrain"], case["sky"], case["up_a_tree"], case["building"])
            self.assertEqual(look.hollow(*asked), case["hollow"], case)
            self.assertEqual(look.default_family(*asked), "natural" if case["hollow"] else "worked", case)

    def test_a_room_says_its_stone_by_its_own_sky(self):
        from bake.room_rules.room_facts import look
        self.assertEqual(look.family_of({"look_sky": "roofed"}, "CAVERN", False), "worked")
        self.assertEqual(look.family_of({"sky": "roofed"}, "TUNNEL", False), "worked")
        self.assertEqual(look.family_of({"look_sky": "roofed"}, "TUNNEL", True), "natural")
        self.assertEqual(look.family_of({"look_sky": "open"}, "CAVERN", False), "natural")
        self.assertEqual(look.family_of({"look_sky": "roofed", "masonry": "natural"}, "CAVERN", False), "natural")
        self.assertEqual(look.family_of({"look_sky": "underground"}, "FIELD", False), "worked")
        self.assertEqual(look.family_of({"look_sky": "roofed", "building": True}, "TUNNEL", True), "worked")
        with self.assertRaises(TypeError):
            look.default_family("CAVERN")

    def test_a_roofed_cave_room_has_a_built_floor_round_its_ways(self):
        from bake.shared import way_shape
        from bake.ways import room_finish

        def finish(sky, tree=False):
            world = SimpleNamespace(resolve=lambda rid: {"look_sky": sky}, floors=SimpleNamespace(terrain_of=lambda rid: "CAVERN"),
                                    sky=SimpleNamespace(look_sky=lambda rid: sky), up_a_tree=lambda rid: tree,
                                    layout=SimpleNamespace(space_of=lambda rid: "", family_of=lambda space: ""))
            return room_finish.finish_of_room(world, 1)
        self.assertEqual(finish("roofed"), way_shape.FINISHED)
        self.assertEqual(finish("underground"), way_shape.FINISH_NATURAL)
        self.assertEqual(finish("roofed", tree=True), way_shape.FINISH_NATURAL)

    def test_a_tunnel_up_a_tree_is_hollow_under_any_look(self):
        from bake.room_rules.room_facts import facts, presentation
        rooms = {
            51: ["151", "Confusion of Webs", "Mirkwood", "TUNNEL", (0, 0, 0), {"east": [52]}, {}, "Webs close in."],
            52: ["152", "Webbed Platform", "Mirkwood", "CAVERN", (1, 0, 0), {"west": [51], "east": [53]}, {}, "Webs overhead."],
            53: ["153", "Highest Tree", "Mirkwood", "FOREST", (2, 0, 0), {"west": [52]}, {}, "The top of the tree."],
        }
        said = {"51": {"sky": "open", "look_sky": "roofed", "up_a_tree": True}, "52": {"sky": "roofed", "up_a_tree": True},
                "53": {"sky": "open", "up_a_tree": True}}
        with tempfile.TemporaryDirectory(prefix="room_facts_web_") as tmp:
            write_map(os.path.join(tmp, "map"), rooms)
            write_project(os.path.join(tmp, "project"))
            catalogue = Catalogue.read(os.path.join(tmp, "map"))
            views = layout_views(catalogue)
            views.pop("meta")
            overlay = Overlay.load(catalogue, os.path.join(tmp, "project"))
            overlay.data["rooms"].update(said)
            w = World(catalogue, overlay, People({}), Layout({catalogue.ids[k]: v for k, v in views.items()}))
            w.prepare()
            for rid in ("51", "52"):
                row = facts.room_of(w, rid)
                self.assertTrue(row["cave"], rid)
                self.assertEqual((row["masonry"], row["kit"], row["look_sky"]), ("natural", "", "roofed"), rid)
                self.assertNotIn("wall_kit", row["look"], rid)
                self.assertTrue(presentation.in_rock(w, rid), rid)
                self.assertEqual(presentation.stated_kind(w, rid), "rock", rid)
            top = facts.room_of(w, "53")
            self.assertFalse(top["cave"])
            self.assertEqual((top["sky"], top["look_sky"]), ("open", "open"))
            self.assertFalse(presentation.in_rock(w, "53"))

    def test_the_rooms_of_one_lying_trunk_carry_one_log_and_other_rooms_none(self):
        from bake.room_rules.room_facts import facts
        rooms = {
            41: ["141", "Inside a Fallen Tree", "Bree", "FOREST", (0, 0, 0), {"east": [42], "west": [43]}, {}, "Inside this tree, fallen long ago."],
            42: ["142", "Inside a Fallen Tree", "Bree", "FOREST", (1, 0, 0), {"west": [41]}, {}, "Inside this tree, the wood is soft."],
            43: ["143", "A Glade", "Bree", "FOREST", (-1, 0, 0), {"east": [41]}, {}, "Grass and ferns."],
        }
        tmp = tempfile.mkdtemp(prefix="room_facts_trunk_")
        try:
            write_map(os.path.join(tmp, "map"), rooms)
            write_project(os.path.join(tmp, "project"))
            w = world(tmp)
            logs = [facts.room_of(w, rid)["trunk_outside"] for rid in ("41", "42")]
            self.assertTrue(logs[0])
            self.assertEqual(logs[0], logs[1])
            self.assertEqual(logs[0]["rooms"], ["41", "42"])
            self.assertAlmostEqual(logs[0]["size"][0], 32.0)
            self.assertEqual(facts.room_of(w, "43")["trunk_outside"], {})
        finally:
            shutil.rmtree(tmp, ignore_errors=True)

    def test_water_walled_by_rock_is_sunless(self):
        self.assertEqual(self.w.sky.sky("2"), "underground")

    def test_a_body_of_water_is_one_whichever_way_its_exits_lead(self):
        with open(os.path.join(ROOT, "tests", "fixtures", "parity", "water_bodies.json"), encoding="utf-8") as handle:
            rows = json.load(handle)
        rooms = {int(rid): ["9" + rid, "A Room", "Moria", terrain, (int(rid) % 10, int(rid) // 10, 0),
                            {way: [int(to) for to in into] for way, into in exits.items()}, {}, "A plain room."]
                 for rid, (terrain, exits) in rows["rooms"].items()}
        with tempfile.TemporaryDirectory(prefix="room_facts_bodies_") as tmp:
            write_map(os.path.join(tmp, "map"), rooms)
            write_project(os.path.join(tmp, "project"))
            catalogue = Catalogue.read(os.path.join(tmp, "map"))
            views = layout_views(catalogue)
            views.pop("meta")
            w = World(catalogue, Overlay.load(catalogue, os.path.join(tmp, "project")), People({}), Layout({catalogue.ids[k]: v for k, v in views.items()}))
            w.prepare()
            self.assertEqual({rid: w.sky.sunless_water(rid) for rid in rows["sunless"]}, rows["sunless"])
            for first in rows["sunless"]:
                w.sky._water = {}
                for rid in w.sky._fill_water(first):
                    self.assertEqual(w.sky._water[rid], rows["sunless"][rid], (first, rid))

    def test_a_body_of_water_is_walked_to_its_end(self):
        last = 40 + WATER_ROOMS + 20
        rooms = {rid: [str(9000 + rid), "An Underground Lake", "Moria", "WATER", (rid, 0, 0), {"east": [rid + 1]} if rid < last else {}, {},
                       "The dark water of an underground lake."] for rid in range(40, last + 1)}
        rooms[39] = ["9039", "A Tunnel", "Moria", "TUNNEL", (39, 0, 0), {"east": [40]}, {}, "A plain tunnel."]
        with tempfile.TemporaryDirectory(prefix="room_facts_long_water_") as tmp:
            write_map(os.path.join(tmp, "map"), rooms)
            write_project(os.path.join(tmp, "project"))
            catalogue = Catalogue.read(os.path.join(tmp, "map"))
            views = layout_views(catalogue)
            views.pop("meta")
            w = World(catalogue, Overlay.load(catalogue, os.path.join(tmp, "project")), People({}), Layout({catalogue.ids[k]: v for k, v in views.items()}))
            self.assertGreater(w.sky.water_says(str(last)), 0)
            for first in ("40", str(last)):
                w.sky._water = {}
                self.assertEqual(len(w.sky._fill_water(first)), last - 39, first)
                self.assertEqual({rid for rid in map(str, range(40, last + 1)) if not w.sky._water[rid]}, set(), first)

    def test_a_water_room_whose_sky_is_stated_or_sunlit_starts_no_water_body(self):
        rooms = {
            21: ["121", "A Fast River", "Moria", "WATER", (0, 0, 0), {"east": [22], "north": [23]}, {}, "The river runs fast."],
            22: ["122", "A Wild River", "Moria", "WATER", (1, 0, 0), {"west": [21]}, {}, "The river runs wild."],
            23: ["123", "A Rocky Passage", "Moria", "WATER", (0, 1, 0), {"south": [21], "west": [24]}, {}, "Water fills the passage."],
            24: ["124", "A Ford", "Moria", "WATER", (-1, 1, 0), {"west": [25]}, {}, "A ford."],
            25: ["125", "A Meadow", "Moria", "FIELD", (-2, 1, 0), {"east": [24]}, {}, "Grass."],
        }
        for stated, sundeath in (({"sky": "underground"}, ""), ({}, "SUNDEATH")):
            tmp = tempfile.mkdtemp(prefix="room_facts_water_")
            try:
                write_map(os.path.join(tmp, "map"), rooms)
                write_project(os.path.join(tmp, "project"))
                catalogue = Catalogue.read(os.path.join(tmp, "map"))
                views = layout_views(catalogue)
                views.pop("meta")
                overlay = Overlay.load(catalogue, os.path.join(tmp, "project"))
                if stated:
                    overlay.data["rooms"]["23"] = dict(stated)
                if sundeath:
                    catalogue.rooms["23"]["fields"]["sundeath"] = [sundeath]
                w = World(catalogue, overlay, People({}), Layout({catalogue.ids[k]: v for k, v in views.items()}))
                w.prepare()
                lone = World(catalogue, overlay, People({}), Layout({catalogue.ids[k]: v for k, v in views.items()}))
                lone.sky._water = {}
                lone.sky._fill_water("21")
                for rid in ("21", "22"):
                    self.assertEqual(w.sky.sunless_water(rid), lone.sky._water[rid], (rid, stated, sundeath))
                self.assertFalse(w.sky.sunless_water("23"))
                self.assertFalse(w.sky.sunless_water("24"))
                self.assertTrue(w.sky.asks_water("21"))
                self.assertFalse(w.sky.asks_water("23"))
                self.assertFalse(w.sky.asks_water("25"))
            finally:
                shutil.rmtree(tmp, ignore_errors=True)

    def test_a_random_exit_up_seeds_a_maze_and_spreads_to_namesakes(self):
        self.assertTrue(self.w.maze.is_maze("4"))
        self.assertFalse(self.w.maze.is_maze("7"))

    def test_a_forest_room_climbed_into_from_the_forest_floor_stands_aloft(self):
        from bake.room_rules.room_facts import presentation
        self.assertTrue(presentation.stands_aloft(self.w, "8"))
        self.assertFalse(presentation.stands_aloft(self.w, "7"))

    def test_an_indoor_room_up_a_tree_stands_aloft_when_its_look_sky_is_open(self):
        from bake.room_rules.room_facts import presentation
        rooms = {
            81: ["181", "Cobwebbed Tube", "Mirkwood", "TUNNEL", (0, 0, 1), {}, {}, "A tunnel in the trees."],
            82: ["182", "Closed Canopy Tunnel", "Mirkwood", "TUNNEL", (1, 0, 1), {}, {}, "A covered tunnel in the trees."],
            83: ["183", "Within an Oak", "Mirkwood", "INDOORS", (2, 0, 1), {}, {}, "Inside the hollow trunk."],
            84: ["184", "Open Tunnel Not in Trees", "Mirkwood", "TUNNEL", (3, 0, 0), {}, {}, "A ground tunnel."],
        }
        tmp = tempfile.mkdtemp(prefix="room_facts_aloft_open_")
        try:
            write_map(os.path.join(tmp, "map"), rooms)
            write_project(os.path.join(tmp, "project"))
            catalogue = Catalogue.read(os.path.join(tmp, "map"))
            for rid in ("81", "82", "84"):
                catalogue.rooms[rid]["sundeath"] = "NO_SUNDEATH"
            views = layout_views(catalogue)
            views.pop("meta")
            overlay = Overlay.load(catalogue, os.path.join(tmp, "project"))
            overlay.data["rooms"]["81"] = {"sky": "open", "up_a_tree": True}
            overlay.data["rooms"]["82"] = {"sky": "open", "look_sky": "roofed", "up_a_tree": True}
            overlay.data["rooms"]["83"] = {"sky": "roofed", "up_a_tree": True}
            overlay.data["rooms"]["84"] = {"sky": "open", "up_a_tree": False}
            w = World(catalogue, overlay, People({}), Layout({catalogue.ids[k]: v for k, v in views.items()}))
            w.prepare()
            self.assertTrue(presentation.is_indoor(w, "81"))
            self.assertEqual(w.sky.look_sky("81"), "open")
            self.assertTrue(presentation.stands_aloft(w, "81"))
            self.assertEqual(w.sky.look_sky("82"), "roofed")
            self.assertFalse(presentation.stands_aloft(w, "82"))
            self.assertFalse(presentation.stands_aloft(w, "83"))
            self.assertFalse(presentation.stands_aloft(w, "84"))
        finally:
            shutil.rmtree(tmp, ignore_errors=True)

    def test_a_tree_tunnel_drops_from_stands_aloft_when_its_lid_lands(self):
        from bake.room_rules.room_facts import presentation
        from tools import readings_skies
        rooms = {
            85: ["185", "Webbed Tube", "Mirkwood", "TUNNEL", (0, 0, 1), {}, {}, "A webbed tube in the trees."],
        }
        tmp = tempfile.mkdtemp(prefix="room_facts_lid_waits_")
        try:
            write_map(os.path.join(tmp, "map"), rooms)
            write_project(os.path.join(tmp, "project"))
            catalogue = Catalogue.read(os.path.join(tmp, "map"))
            catalogue.rooms["85"]["sundeath"] = "NO_SUNDEATH"
            views = layout_views(catalogue)
            views.pop("meta")
            overlay = Overlay.load(catalogue, os.path.join(tmp, "project"))
            write = {"sky": "open", "up_a_tree": True}
            self.assertTrue(readings_skies.closed_over({"terrain": "TUNNEL", "flags": {"sundeath": "NO_SUNDEATH"}}, write))
            self.assertTrue(readings_skies.LID_WAITS)
            overlay.data["rooms"]["85"] = dict(write)
            w = World(catalogue, overlay, People({}), Layout({catalogue.ids[k]: v for k, v in views.items()}))
            w.prepare()
            self.assertTrue(presentation.stands_aloft(w, "85"))
            overlay.data["rooms"]["85"] = dict(write, look_sky="roofed")
            w_lidded = World(catalogue, overlay, People({}), Layout({catalogue.ids[k]: v for k, v in views.items()}))
            w_lidded.prepare()
            self.assertEqual(w_lidded.sky.look_sky("85"), "roofed")
            self.assertFalse(presentation.stands_aloft(w_lidded, "85"))
        finally:
            shutil.rmtree(tmp, ignore_errors=True)

    def test_an_overlay_tree_edit_without_a_found_refresh_is_one_answer_for_every_layout_reader(self):
        import types
        from bake.layout_py import rule_views
        from bake.room_rules.room_facts import presentation
        tmp = tempfile.mkdtemp(prefix="room_facts_tree_")
        try:
            write_map(os.path.join(tmp, "map"), BASE)
            write_project(os.path.join(tmp, "project"))
            mapped = Catalogue.read(os.path.join(tmp, "map"))
            found = os.path.join(tmp, "project", overlay_mod.FOUND)
            with open(found, "w", encoding="utf-8") as handle:
                json.dump({"schema": 4, "world": "mume", "found": {}, "spaces": {}, "rooms": {}, "facts": {"aloft": [mapped.keys["8"]]}}, handle)
            hand = os.path.join(tmp, "project", overlay_mod.HAND)
            with open(hand, "w", encoding="utf-8") as handle:
                json.dump({"schema": 4, "world": "mume", "rooms": {mapped.keys["8"]: {"up_a_tree": False}, mapped.keys["6"]: {"up_a_tree": True}}}, handle)
            w = world(tmp)
            state = types.SimpleNamespace(rooms={rid: dict(entry, map_position_enu=entry["coord"]) for rid, entry in w.catalogue.rooms.items()},
                                          cells=w.catalogue.cells)
            layout_reads = rule_views.Reads(state, types.SimpleNamespace(data=w.overlay.data, found=w.overlay.found), None)
            for rid in w.catalogue.rooms:
                self.assertEqual(w.up_a_tree(rid), layout_reads.up_a_tree(rid), rid)
            self.assertFalse(presentation.stands_aloft(w, "8"))
            self.assertTrue(presentation.stands_aloft(w, "6"))
        finally:
            shutil.rmtree(tmp, ignore_errors=True)

    def test_a_rooms_reads_hold_what_its_rules_looked_at(self):
        from bake.room_rules.room_facts import facts
        reads.begin()
        facts.room_of(self.w, "2")
        found = reads.end()
        self.assertTrue({"1", "2", "3"} <= found)

    def test_a_secret_door_is_hidden_until_found_and_its_way_crosses_inside_the_side(self):
        from bake.room_rules.side_records import side_records
        w = world(self.tmp)
        west = w.catalogue.rooms["9"]["exits"]["west"]
        west["flags"] = list(west["flags"]) + ["DOOR"]
        west["door_flags"] = ["HIDDEN"]
        held = side_records.side_records(w, "9")
        self.assertEqual(held["found"][0]["targets"], ["7"])
        self.assertEqual(held["found"][0]["partner"], "7")
        self.assertEqual(held["hidden"][0]["targets"], [])
        self.assertEqual(held["secrets"][0], [["9", "west"]])
        for side, record in list(enumerate(held["found"])) + list(enumerate(held["hidden"])):
            middle = 0.0 if side % 2 == 0 else 41.0
            self.assertTrue(middle - 0.5 <= record["along"] <= middle + 0.5)

    def test_every_room_knows_the_water_under_its_cell_and_a_bridge_is_baked_once(self):
        from bake.room_rules.room_facts import facts
        rooms = {
            31: ["131", "On the Bridge", "Tharbad", "CITY", (0, 0, 0), {"down": [32]}, {}, "A stone bridge."],
            32: ["132", "Under the Bridge", "Tharbad", "WATER", (0, 0, -1), {"up": [31]}, {}, "The river runs under the bridge."],
            33: ["133", "The Stable", "Tharbad", "CITY", (1, 0, 0), {}, {}, "A big stable."],
            34: ["134", "The Greyflood", "Tharbad", "WATER", (1, 0, -1), {}, {}, "The river."],
            35: ["135", "Main Street", "Tharbad", "CITY", (2, 0, 0), {}, {}, "A street."],
        }
        tmp = tempfile.mkdtemp(prefix="room_facts_bridge_")
        try:
            write_map(os.path.join(tmp, "map"), rooms)
            write_project(os.path.join(tmp, "project"))
            catalogue = Catalogue.read(os.path.join(tmp, "map"))
            views = layout_views(catalogue)
            views.pop("meta")
            for over, under in (("31", "32"), ("33", "34")):
                views[catalogue.keys[over]]["under"] = [under]
            overlay = Overlay.load(catalogue, os.path.join(tmp, "project"))
            overlay.data["rooms"]["31"] = {"add": ["bridge:stone@north"]}
            w = World(catalogue, overlay, People({}), Layout({catalogue.ids[k]: v for k, v in views.items()}))
            w.prepare()
            held = {rid: facts.room_of(w, rid) for rid in ("31", "33", "35")}
            self.assertTrue(held["31"]["bridge"])
            self.assertEqual(held["31"]["water_under"], "32")
            self.assertFalse(held["33"]["bridge"])
            self.assertEqual(held["33"]["water_under"], "34")
            self.assertEqual(held["35"]["water_under"], "")
        finally:
            shutil.rmtree(tmp, ignore_errors=True)

    def test_memo_gives_its_reads_again(self):
        from bake.room_rules.room_facts import facts
        reads.begin()
        facts.room_of(self.w, "1")
        first = reads.end()
        reads.begin()
        facts.room_of(self.w, "1")
        again = reads.end()
        self.assertEqual(first, again)


class WaterByWords(unittest.TestCase):
    def over(self, text, bridge=True):
        world = SimpleNamespace(catalogue=None, floors=SimpleNamespace(water_terrain=lambda rid: "FIELD"), layout=SimpleNamespace(beside=lambda rid, side: []))
        with mock.patch.object(presentation, "is_bridge", return_value=bridge), \
                mock.patch.object(presentation.words, "room_words", return_value={"name": "Plank", "description": text}):
            return presentation.over_water(world, "1")

    def test_a_bridge_whose_words_cross_water_has_it_below_whatever_its_name(self):
        self.assertTrue(self.over("You can hear water running through below the plank."))
        self.assertFalse(self.over("The plank lies over a dry ditch."))

    def test_a_room_that_is_no_bridge_takes_no_water_from_its_words(self):
        self.assertFalse(self.over("A stream runs below the window.", bridge=False))


class SpaceRooms(unittest.TestCase):
    def test_a_space_lists_every_room_in_godots_string_order_whatever_its_ids(self):
        rooms = {rid: {"space": "hall", "family": "house"} for rid in ("10", "C", "9", "B2", "100")}
        rooms["7"] = {"space": Layout.WORLD}
        layout = Layout(rooms)
        self.assertEqual(layout.space_rooms("hall"), sorted(r for r in rooms if r != "7"))
        self.assertEqual(layout.space_rooms(Layout.WORLD), ["7"])
        self.assertEqual(layout.family_of("hall"), "house")


class Step(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp(prefix="room_facts_step_")
        write_project(os.path.join(self.tmp, "project"))

    def tearDown(self):
        shutil.rmtree(self.tmp, ignore_errors=True)

    def bytes_of(self, path):
        with open(path, "rb") as handle:
            return handle.read()

    def test_only_woken_room_rows_encode_and_assembly_matches_the_full_writer(self):
        base, edit = os.path.join(self.tmp, "base"), os.path.join(self.tmp, "edit")
        write_map(base, BASE)
        write_map(edit, edited())
        project = os.path.join(self.tmp, "project")
        path = os.path.join(self.tmp, "store.sqlite")
        out = os.path.join(self.tmp, "out", "rooms.json.gz")
        run_rooms(path, base, project, out)
        store = Store(path)
        self.addCleanup(store.close)
        seen = store.reader().seq_now()
        with mock.patch.object(transform_rooms, "encode_room", wraps=transform_rooms.encode_room) as encode:
            counts = run_rooms(path, edit, project, out)
            changed_facts = store.reader().changed([transform_rooms.OUTPUT], seen)
            changed_rows = store.reader().changed([transform_rooms.ROW], seen)
            self.assertEqual(encode.call_count, counts["woken"])
            self.assertEqual(len(changed_rows), len(changed_facts))
            self.assertLess(encode.call_count, len(BASE))
            encode.reset_mock()
            run_rooms(path, edit, project, out)
            encode.assert_not_called()
        doc = transform_rooms.document(store.reader().all(transform_rooms.OUTPUT))
        transform_rooms.write(doc, os.path.join(self.tmp, "full", "rooms.json.gz"))
        for name in ("rooms.json.gz", "rooms.var"):
            self.assertEqual(self.bytes_of(os.path.join(self.tmp, "out", name)), self.bytes_of(os.path.join(self.tmp, "full", name)))

    def test_an_edit_on_the_base_store_is_the_cold_run(self):
        base, edit = os.path.join(self.tmp, "base"), os.path.join(self.tmp, "edit")
        write_map(base, BASE)
        write_map(edit, edited())
        project = os.path.join(self.tmp, "project")
        store = os.path.join(self.tmp, "store.sqlite")
        run_rooms(store, base, project, os.path.join(self.tmp, "a", "rooms.json.gz"))
        counts = run_rooms(store, edit, project, os.path.join(self.tmp, "b", "rooms.json.gz"))
        cold = os.path.join(self.tmp, "cold.sqlite")
        run_rooms(cold, edit, project, os.path.join(self.tmp, "c", "rooms.json.gz"))
        self.assertLessEqual(counts["woken"], 4)
        self.assertEqual(self.bytes_of(os.path.join(self.tmp, "b", "rooms.json.gz")), self.bytes_of(os.path.join(self.tmp, "c", "rooms.json.gz")))

    def test_an_edit_of_one_room_of_the_world_does_not_wake_the_world(self):
        rooms = {k: list(v) for k, v in BASE.items()}
        rooms[9][7] = "A cosy shop with a new sign."
        base, edit = os.path.join(self.tmp, "base"), os.path.join(self.tmp, "edit")
        write_map(base, BASE)
        write_map(edit, rooms)
        project = os.path.join(self.tmp, "project")
        store = os.path.join(self.tmp, "store.sqlite")
        run_rooms(store, base, project, os.path.join(self.tmp, "a", "rooms.json.gz"))
        counts = run_rooms(store, edit, project, os.path.join(self.tmp, "b", "rooms.json.gz"))
        self.assertLess(counts["woken"], len(BASE) // 2)

    def test_a_found_fact_wakes_no_room_and_makes_the_cold_run(self):
        base = os.path.join(self.tmp, "base")
        write_map(base, BASE)
        project = os.path.join(self.tmp, "project")
        store = os.path.join(self.tmp, "store.sqlite")
        run_rooms(store, base, project, os.path.join(self.tmp, "a", "rooms.json.gz"))
        found = os.path.join(project, overlay_mod.FOUND)
        with open(found, encoding="utf-8") as handle:
            doc = json.load(handle)
        doc["facts"] = {"sky": {"mume:109": "roofed"}, "chamber": ["mume:109"]}
        with open(found, "w", encoding="utf-8") as handle:
            json.dump(doc, handle)
        counts = run_rooms(store, base, project, os.path.join(self.tmp, "b", "rooms.json.gz"))
        run_rooms(os.path.join(self.tmp, "cold.sqlite"), base, project, os.path.join(self.tmp, "c", "rooms.json.gz"))
        self.assertEqual(counts["woken"], 0, "an unread found fact woke rooms")
        self.assertEqual(self.bytes_of(os.path.join(self.tmp, "b", "rooms.json.gz")), self.bytes_of(os.path.join(self.tmp, "c", "rooms.json.gz")))

    def test_a_room_leaving_a_space_wakes_only_the_space_and_equals_the_cold_run(self):
        base = os.path.join(self.tmp, "base")
        write_map(base, BASE)
        project = os.path.join(self.tmp, "project")
        hand = os.path.join(project, overlay_mod.HAND)
        with open(hand, encoding="utf-8") as handle:
            doc = json.load(handle)
        doc["spaces"] = {"space:bree-inn": {"rooms": ["mume:108", "mume:109"], "display": "instance"}}
        with open(hand, "w", encoding="utf-8") as handle:
            json.dump(doc, handle)
        catalogue = Catalogue.read(base)
        def run_with_space(store_path, out_path, members):
            saved = dict(transform_rooms.RUN)
            transform_rooms.RUN.update(map=base, out=out_path)
            store = Store(store_path)
            try:
                views = layout_views(catalogue)
                for key in members:
                    views[key] = dict(views[key], space="space:bree-inn", frame="space:bree-inn")
                with store.tx() as tx:
                    for key, view in views.items():
                        tx.put("layout_room", key, view, "layout_rooms")
                    for key in catalogue.keys.values():
                        tx.put("props_room", key, {}, "props")
                return transform.run(transform_rooms, store, base, os.path.join(project, "data/world/readings"), project, say=QUIET)
            finally:
                store.close()
                transform_rooms.RUN.clear()
                transform_rooms.RUN.update(saved)
        store_path = os.path.join(self.tmp, "space.sqlite")
        run_with_space(store_path, os.path.join(self.tmp, "a", "rooms.json.gz"), ["mume:108", "mume:109"])
        doc["spaces"]["space:bree-inn"]["rooms"] = ["mume:108"]
        with open(hand, "w", encoding="utf-8") as handle:
            json.dump(doc, handle)
        counts = run_with_space(store_path, os.path.join(self.tmp, "b", "rooms.json.gz"), ["mume:108"])
        run_with_space(os.path.join(self.tmp, "cold.sqlite"), os.path.join(self.tmp, "c", "rooms.json.gz"), ["mume:108"])
        self.assertGreater(counts["woken"], 0)
        self.assertLess(counts["woken"], len(BASE) // 2, "a room leaving a space woke the world")
        self.assertEqual(self.bytes_of(os.path.join(self.tmp, "b", "rooms.json.gz")), self.bytes_of(os.path.join(self.tmp, "c", "rooms.json.gz")))

    def test_an_edit_reaching_far_is_the_cold_run(self):
        rooms = edited()
        rooms[3][3] = "CITY"
        rooms[6][1] = "Twisty Passages"
        base, edit = os.path.join(self.tmp, "base"), os.path.join(self.tmp, "edit")
        write_map(base, BASE)
        write_map(edit, rooms)
        project = os.path.join(self.tmp, "project")
        store = os.path.join(self.tmp, "store.sqlite")
        run_rooms(store, base, project, os.path.join(self.tmp, "a", "rooms.json.gz"))
        run_rooms(store, edit, project, os.path.join(self.tmp, "b", "rooms.json.gz"))
        run_rooms(os.path.join(self.tmp, "cold.sqlite"), edit, project, os.path.join(self.tmp, "c", "rooms.json.gz"))
        self.assertEqual(self.bytes_of(os.path.join(self.tmp, "b", "rooms.json.gz")), self.bytes_of(os.path.join(self.tmp, "c", "rooms.json.gz")))

    def test_a_room_off_the_map_leaves_when_every_room_is_asked(self):
        more, less, project, plain = os.path.join(self.tmp, "more"), os.path.join(self.tmp, "less"), os.path.join(self.tmp, "project"), layout_views
        write_map(more, edited())
        write_map(less, BASE)
        for cause in ("a changed area", "a changed head of the layout"):
            with self.subTest(cause):
                store = os.path.join(self.tmp, cause + ".sqlite")
                run_rooms(store, more, project, os.path.join(self.tmp, cause, "a", "rooms.json.gz"))
                views = plain
                if cause == "a changed area":
                    with open(os.path.join(project, "data/overlays/regions.json"), "w", encoding="utf-8") as handle:
                        json.dump({"schema": 4, "world": "mume", "areas": {"Bree": {"region": "bree"}, "Moria": {"region": "eregion"}}}, handle)
                else:
                    views = lambda catalogue: dict(plain(catalogue), meta={"paths_drawn": False})  # noqa: E731
                with mock.patch.dict(globals(), layout_views=views):
                    counts = run_rooms(store, less, project, os.path.join(self.tmp, cause, "b", "rooms.json.gz"))
                    run_rooms(os.path.join(self.tmp, cause + " cold.sqlite"), less, project, os.path.join(self.tmp, cause, "c", "rooms.json.gz"))
                self.assertGreaterEqual(counts["woken"], len(BASE))
                held = Store(store)
                self.addCleanup(held.close)
                for kind in (transform_rooms.OUTPUT, transform_rooms.READS, transform_rooms.ROW):
                    self.assertNotIn("mume:110", held.reader().keys(kind))
                for name in ("rooms.json.gz", "rooms.var"):
                    self.assertEqual(self.bytes_of(os.path.join(self.tmp, cause, "b", name)), self.bytes_of(os.path.join(self.tmp, cause, "c", name)))

    def test_one_worker_and_four_make_the_same_bytes_full_and_incremental(self):
        base, edit = os.path.join(self.tmp, "base"), os.path.join(self.tmp, "edit")
        write_map(base, BASE)
        write_map(edit, edited())
        project = os.path.join(self.tmp, "project")
        full_out, full_rows, inc_out, inc_rows = [], [], [], []
        for n in ("1", "4"):
            with mock.patch.dict(os.environ, {"BAKE_PIECE_WORKERS": n}), mock.patch("bake.shared.piece_runner.MIN_KEYS", 1):
                sp = os.path.join(self.tmp, n + ".sqlite")
                out_a = os.path.join(self.tmp, n + "_a", "rooms.json.gz")
                run_rooms(sp, base, project, out_a)
                st = Store(sp)
                self.addCleanup(st.close)
                full_out.append((self.bytes_of(out_a), self.bytes_of(os.path.join(self.tmp, n + "_a", "rooms.var"))))
                full_rows.append(st.reader().all_bytes(transform_rooms.ROW))
                out_b = os.path.join(self.tmp, n + "_b", "rooms.json.gz")
                run_rooms(sp, edit, project, out_b)
                inc_out.append((self.bytes_of(out_b), self.bytes_of(os.path.join(self.tmp, n + "_b", "rooms.var"))))
                inc_rows.append(st.reader().all_bytes(transform_rooms.ROW))
        self.assertEqual(full_out[0], full_out[1])
        self.assertEqual(full_rows[0], full_rows[1])
        self.assertEqual(inc_out[0], inc_out[1])
        self.assertEqual(inc_rows[0], inc_rows[1])

    def test_removing_a_room_on_an_incremental_edit_removes_its_encoded_row(self):
        more, less = os.path.join(self.tmp, "more"), os.path.join(self.tmp, "less")
        write_map(more, edited())
        write_map(less, BASE)
        project = os.path.join(self.tmp, "project")
        sp = os.path.join(self.tmp, "rem.sqlite")
        run_rooms(sp, more, project, os.path.join(self.tmp, "a", "rooms.json.gz"))
        counts = run_rooms(sp, less, project, os.path.join(self.tmp, "b", "rooms.json.gz"))
        self.assertLess(counts["woken"], len(BASE))
        run_rooms(os.path.join(self.tmp, "cold.sqlite"), less, project, os.path.join(self.tmp, "c", "rooms.json.gz"))
        st = Store(sp)
        self.addCleanup(st.close)
        for kind in (transform_rooms.OUTPUT, transform_rooms.READS, transform_rooms.ROW):
            self.assertNotIn("mume:110", st.reader().keys(kind))
        for name in ("rooms.json.gz", "rooms.var"):
            self.assertEqual(self.bytes_of(os.path.join(self.tmp, "b", name)), self.bytes_of(os.path.join(self.tmp, "c", name)))

    def test_upgrading_a_store_without_row_made_lines_drops_removed_room_rows(self):
        more, less = os.path.join(self.tmp, "more"), os.path.join(self.tmp, "less")
        write_map(more, edited())
        write_map(less, BASE)
        project = os.path.join(self.tmp, "project")
        sp = os.path.join(self.tmp, "upgrade.sqlite")
        run_rooms(sp, more, project, os.path.join(self.tmp, "a", "rooms.json.gz"))
        st = Store(sp)
        self.addCleanup(st.close)
        with st.tx() as tx:
            tx.db.execute("DELETE FROM made WHERE step=? AND kind=?", (transform_rooms.NAME, transform_rooms.ROW))
            tx.db.execute("DELETE FROM step WHERE name=?", (transform_rooms.NAME,))
        run_rooms(sp, less, project, os.path.join(self.tmp, "b", "rooms.json.gz"))
        cold = os.path.join(self.tmp, "cold.sqlite")
        run_rooms(cold, less, project, os.path.join(self.tmp, "c", "rooms.json.gz"))
        cold_st = Store(cold)
        self.addCleanup(cold_st.close)
        for kind in (transform_rooms.OUTPUT, transform_rooms.READS, transform_rooms.ROW):
            self.assertNotIn("mume:110", st.reader().keys(kind))
        self.assertEqual(st.reader().all_bytes(transform_rooms.ROW), cold_st.reader().all_bytes(transform_rooms.ROW))
        for name in ("rooms.json.gz", "rooms.var"):
            self.assertEqual(self.bytes_of(os.path.join(self.tmp, "b", name)), self.bytes_of(os.path.join(self.tmp, "c", name)))

    def test_encode_room_matches_json_round_trip_regardless_of_key_order(self):
        defaults, table = transform_rooms._row_spec()
        unsorted = {"z_flag": True, "a_num": 3, "exits": {"south": {"to": 2, "door": True}, "east": {"to": 1}}}
        round_tripped = json.loads(json.dumps(unsorted, sort_keys=True))
        self.assertEqual(
            transform_rooms.encode_room("7", unsorted, defaults, table),
            transform_rooms.encode_room("7", round_tripped, defaults, table),
        )


if __name__ == "__main__":
    unittest.main()
