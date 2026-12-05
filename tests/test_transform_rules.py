"""The transformers' rules on the piece store (option A, ADR 0256; FEAT.514): on a made-up map, for each scripted edit the incremental
export (the edit run on the base store) == the cold export (an empty store) == the whole-map run of the rules, both files; a new code key
wakes every call and changes nothing; the facts step's declared reach covers what it reads (a room 12 cells away names the moved one).
And principle 1 (ratchet 0): people.json and reading_facts.json have one writer each, the transformers' exports (ratchet 0).

    python3 -m unittest tests.test_transform_rules
"""
import ast
import filecmp
import glob
import json
import os
import shutil
import sys
import tempfile
import unittest
from xml.sax.saxutils import escape, quoteattr

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
import pieces_proof  # noqa: E402
import transform_facts  # noqa: E402
from bake import transform, transform_people  # noqa: E402
from bake.store import Store  # noqa: E402

QUIET = lambda *a, **k: None    # noqa: E731
FILES = ("people.json", "reading_facts.json")

# id: [server, name, area, terrain, (x, y, z), {dir word: [targets]}]
BASE = {
    1: ["101", "Foot of the Hill", "Bree", "FIELD", (0, 0, 0), {"north": [2], "east": [4]}],
    2: ["102", "Hillside", "Bree", "HILLS", (0, 1, 0), {"south": [1], "north": [3]}],
    3: ["103", "Hilltop", "Bree", "HILLS", (0, 2, 0), {"south": [2]}],
    4: ["104", "Meadow", "Bree", "FIELD", (1, 0, 0), {"west": [1], "east": [5]}],
    5: ["105", "Far Meadow", "Bree", "FIELD", (2, 0, 0), {"west": [4], "north": [9]}],
    6: ["106", "The Stone Ridge", "Bree", "HILLS", (12, 0, 0), {}],
    7: ["107", "A Cliff Edge", "Bree", "MOUNTAINS", (0, -5, 0), {}],
    8: ["108", "Lonely Hut", "the Shire", "INDOORS", (30, 30, 0), {}],
    9: ["", "A Pasture", "Bree", "FIELD", (2, 1, 0), {"south": [5]}],
}
READINGS = {
    "mume:101": {"rises": [["north", "+", "stated", "the hill rises to the north"], ["east", "=", "stated", "flat to the east"]],
                 "features": [["view", "east", "the stone ridge", "stated", "the stone ridge rises far to the east"]]},
    "mume:102": {"rises": [["south", "-", "stated", "down to the south"], ["north", "+", "implied", "you stand below the cliff"]]},
    "mume:103": {"verdicts": {"elevation": ["peak", "stated", "the top of the hill"]}},
    "mume:104": {"rises": [["*", "=", "stated", "the meadow is flat all around"], ["east", "+", "stated", "the land rises east"]]},
    "mume:105": {"rises": [["west", "+", "stated", "the meadow climbs west"]]},
    "mm:9": {"verdicts": {"elevation": ["low", "implied", "a hollow"]}},
}
LAYERS = {
    "data/overlays/regions.json": {"areas": {"the Shire": {"region": "shire"}, "Bree": {"region": "bree"}},
                                   "regions": {"bree": {"culture": "mannish"}}},
    "data/overlays/layout_hand.json": {"rooms": {"mume:103": {"culture": "dwarven"}}},
    "data/overlays/readings_instances.json": {"rows": {"space:made-up-farm": {
        "type": "farm", "conf": 0.7, "culture": "elven", "sites": [{"site": 1, "type": "farm", "rooms": ["mume:104", "mume:105"]}]}}},
}


def write_map(path, rooms):
    out = ['<?xml version="1.0" encoding="UTF-8"?>', '<map type="mmapper2xml" version="1.0.0">']
    for rid, (server, name, area, terrain, (x, y, z), exits) in sorted(rooms.items()):
        out.append('    <room id="%d"%s name=%s>' % (rid, ' server_id="%s"' % server if server else "", quoteattr(name)))
        out.append("        <area>%s</area>\n        <terrain>%s</terrain>" % (escape(area), terrain))
        out.append('        <coord x="%d" y="%d" z="%d"/>' % (x, y, z))
        for d, targets in exits.items():
            out.append('        <exit dir="%s">%s</exit>' % (d, "".join("<to>%d</to>" % t for t in targets)))
        out.append("    </room>")
    out.append("</map>")
    with open(path, "w", encoding="utf-8") as handle:
        handle.write("\n".join(out) + "\n")


def write_inputs(folder, rooms, readings, layers):
    """The map, the readings folder and a project holding the layers: (map, readings, project)."""
    os.makedirs(folder)
    map_path = os.path.join(folder, "map.xml")
    write_map(map_path, rooms)
    rdir = os.path.join(folder, "readings")
    os.makedirs(rdir)
    with open(os.path.join(rdir, "r.jsonl"), "w") as handle:
        for key, r in sorted(readings.items()):
            handle.write(json.dumps(dict({"verdicts": {}, "rises": [], "features": []}, **r, key=key)) + "\n")
    project = os.path.join(folder, "project")
    for rel, doc in layers.items():
        os.makedirs(os.path.dirname(os.path.join(project, rel)), exist_ok=True)
        with open(os.path.join(project, rel), "w") as handle:
            json.dump(doc, handle)
    os.makedirs(project, exist_ok=True)
    return map_path, rdir, project


def run(store_path, inputs, out, people=transform_people, facts=transform_facts):
    store = Store(store_path)
    try:
        return {T.NAME: transform.run(T, store, inputs[0], os.path.join(out, name), inputs[1], inputs[2], say=QUIET)
                for T, name in ((people, FILES[0]), (facts, FILES[1]))}
    finally:
        store.close()


def differ(a, b):
    return [n for n in FILES if not filecmp.cmp(os.path.join(a, n), os.path.join(b, n), shallow=False)]


def deep(d):
    return json.loads(json.dumps(d))


class Rules(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.base = write_inputs(os.path.join(cls.tmp.name, "base"), BASE, READINGS, LAYERS)
        cls.store = os.path.join(cls.tmp.name, "base.sqlite")
        run(cls.store, cls.base, os.path.join(cls.tmp.name, "base-out"))
        pieces_proof.whole(cls.base[0], cls.base[2], os.path.join(cls.tmp.name, "base-whole"), cls.base[1])

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def check(self, name, rooms_fn=None, readings_fn=None, layers_fn=None, changes=()):
        rooms = {k: [v[0], v[1], v[2], v[3], v[4], {d: list(t) for d, t in v[5].items()}] for k, v in BASE.items()}
        readings, layers = deep(READINGS), deep(LAYERS)
        for fn, what in ((rooms_fn, rooms), (readings_fn, readings), (layers_fn, layers)):
            if fn:
                fn(what)
        d = os.path.join(self.tmp.name, name)
        inputs = write_inputs(d, rooms, readings, layers)
        shutil.copyfile(self.store, os.path.join(d, "inc.sqlite"))
        counts = run(os.path.join(d, "inc.sqlite"), inputs, os.path.join(d, "inc"))
        run(os.path.join(d, "cold.sqlite"), inputs, os.path.join(d, "cold"))
        pieces_proof.whole(inputs[0], inputs[2], os.path.join(d, "whole"), inputs[1])
        self.assertEqual(differ(os.path.join(d, "inc"), os.path.join(d, "cold")), [], name + ": incremental == cold")
        self.assertEqual(differ(os.path.join(d, "cold"), os.path.join(d, "whole")), [], name + ": cold == whole-map")
        moved = differ(os.path.join(d, "whole"), os.path.join(self.tmp.name, "base-whole"))
        for f in changes:
            self.assertIn(f, moved, name + ": the edit must change " + f)
        return counts

    def test_cold_equals_the_whole_map_run(self):
        self.assertEqual(differ(os.path.join(self.tmp.name, "base-out"), os.path.join(self.tmp.name, "base-whole")), [])
        with open(os.path.join(self.tmp.name, "base-out", FILES[1])) as handle:
            facts = json.load(handle)["facts"]
        self.assertIn("rl:mume:101>mume:106", {f["id"] for f in facts}, "the made-up map holds a long fact 12 cells off")
        for name in FILES:
            with open(os.path.join(self.tmp.name, "base-out", name)) as handle:
                doc = json.load(handle)
            self.assertFalse({"map", "inputs", "reading_counts", "contradictions"} & set(doc), name + ": no input stamp (D1)")
        self.assertFalse([f["id"] for f in facts if "rev" in f], "no fact carries `rev`")

    def test_a_room_12_cells_away_names_the_moved_one(self):
        def move(r):
            r[6][4] = (11, 0, 0)
        counts = self.check("moved-near", move, changes=(FILES[1],))
        self.assertLess(counts["people"]["woken"], len(BASE), "people wake the moved room only")

    def test_a_named_place_moved_out_of_reach(self):
        def move(r):
            r[6][4] = (14, 0, 0)
        self.check("moved-far", move, changes=(FILES[1],))

    def test_rename_the_place_a_quote_names(self):
        def rename(r):
            r[7][1] = "A Rock Edge"
        self.check("renamed", rename, changes=(FILES[1],))

    def test_change_an_area(self):
        def area(r):
            r[1][2] = "the Shire"
        self.check("area", area, changes=(FILES[0],))

    def test_add_a_room(self):
        def add(r):
            r[10] = ["110", "New Field", "Bree", "FIELD", (3, 0, 0), {"west": [5]}]
            r[5][5]["east"] = [10]
        self.check("added", add, changes=(FILES[0],))

    def test_delete_a_room(self):
        def delete(r):
            del r[9]
            del r[5][5]["north"]
        self.check("deleted", delete, changes=FILES)

    def test_add_and_remove_an_exit(self):
        def ways(r):
            del r[4][5]["east"]
            r[3][5]["east"] = [6]
        self.check("exits", ways, changes=(FILES[1],))

    def test_a_reading_row_added(self):
        def row(rd):
            rd["mume:103"]["rises"] = [["south", "--", "stated", "the slope falls away"]]
        self.check("reading", readings_fn=row, changes=(FILES[1],))

    def test_a_per_room_hand_entry(self):
        def hand(layers):
            layers["data/overlays/layout_hand.json"]["rooms"]["mume:105"] = {"culture": "dwarven"}
        counts = self.check("hand-room", layers_fn=hand, changes=(FILES[0],))
        self.assertEqual(counts["people"]["woken"], 1, "a room's own entry wakes that room")

    def test_a_group_hand_entry(self):
        def group(layers):
            layers["data/overlays/readings_instances.json"]["rows"]["space:made-up-farm"]["culture"] = "dwarven"
        counts = self.check("hand-group", layers_fn=group, changes=(FILES[0],))
        self.assertEqual(counts["people"]["woken"], len(BASE), "a group's entry wakes every room")

    def test_a_new_code_key_wakes_all_and_changes_nothing(self):
        d = os.path.join(self.tmp.name, "code")
        os.makedirs(d)
        shutil.copyfile(self.store, os.path.join(d, "s.sqlite"))

        class Other:
            pass
        moved = []
        for T in (transform_people, transform_facts):
            o = Other()
            for name in ("NAME", "INPUTS", "OUTPUT", "all_calls", "wakes", "compute", "makers", "export"):
                setattr(o, name, getattr(T, name))
            o.code = lambda: "another code key"
            moved.append(o)
        counts = run(os.path.join(d, "s.sqlite"), self.base, os.path.join(d, "out"), *moved)
        for name, c in counts.items():
            self.assertEqual(c["woken"], len(BASE), name)
            self.assertEqual(c["changed"], 0, name)
        self.assertEqual(differ(os.path.join(d, "out"), os.path.join(self.tmp.name, "base-out")), [])



class OneWriter(unittest.TestCase):
    """Principle 1 (ratchet 0): people.json and reading_facts.json are written by the transformers' exports only; the old whole-map
    writers stay deleted. By the syntax tree: a call to write_people or readings_everywhere, or an open() for writing of a path
    naming either file, outside the two transformers."""
    WRITERS = {os.path.join("bake", "transform_people.py"), os.path.join("tools", "transform_facts.py")}
    OLD = ("write_people", "readings_everywhere")

    def offenders(self):
        out = []
        for top in ("bake", "tools"):
            for path in sorted(glob.glob(os.path.join(ROOT, top, "**", "*.py"), recursive=True)):
                rel = os.path.relpath(path, ROOT)
                if rel in self.WRITERS:
                    continue
                tree = ast.parse(open(path, encoding="utf-8").read())
                for node in ast.walk(tree):
                    if isinstance(node, ast.FunctionDef) and node.name in self.OLD:
                        out.append("%s:%d defines %s" % (rel, node.lineno, node.name))
                    if not isinstance(node, ast.Call):
                        continue
                    name = node.func.attr if isinstance(node.func, ast.Attribute) else getattr(node.func, "id", "")
                    if name in self.OLD:
                        out.append("%s:%d calls %s" % (rel, node.lineno, name))
                    if name == "open" and len(node.args) >= 2 and isinstance(node.args[1], ast.Constant) and "w" in str(node.args[1].value):
                        text = ast.unparse(node.args[0])
                        if "people" in text.lower() or "reading_facts" in text:
                            out.append("%s:%d opens %s for writing" % (rel, node.lineno, text))
        return out

    def test_no_other_writer(self):
        self.assertEqual(self.offenders(), [])


if __name__ == "__main__":
    unittest.main()
