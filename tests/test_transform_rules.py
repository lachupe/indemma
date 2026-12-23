"""The transformers' rules on the piece store (option A, ADR 0256; FEAT.514): on a made-up map, for each scripted edit the incremental
export (the edit run on the base store) == the cold export (an empty store) == the whole-map run of the rules, both files, in every order
of runs (the bake's: facts, then people; people first; people alone, then both: Fable's review F1);
a move that makes a neighbour's phrase name a second place of the same word; a changed data table the facts rules read (terrain kinds,
bake.json's step_max) changes the facts with no piece changed (F2), and every data file the facts step opens is a bake input; a new code
key wakes every call and changes nothing. And principle 1 (ratchet 0): people.json and reading_facts.json have one writer each, the
transformers' exports.

    python3 -m unittest tests.test_transform_rules
"""
# reads: world
import ast
import contextlib
import filecmp
import glob
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from xml.sax.saxutils import escape, quoteattr

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]
from bake.tools import pieces_proof  # noqa: E402
from bake.facts import terrain_facts  # noqa: E402
from bake.facts import transform_facts  # noqa: E402
from unittest import mock  # noqa: E402
from bake.people import transform_people
from bake.inputs import landform_facts
from bake.inputs import transform
from bake import bake_inputs  # noqa: E402
from bake.shared import found_layer
from bake.shared.store import Store  # noqa: E402
from tests.step_codes import codes  # noqa: E402

QUIET = lambda *a, **k: None    # noqa: E731
FILES = ("people.json", "reading_facts.json")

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
    11: ["111", "The Stone Ridge", "Bree", "HILLS", (11, 1, 0), {}],
}
READINGS = {
    "mume:101": {"rises": [["north", "+", "stated", "the hill rises to the north"], ["east", "=", "stated", "flat to the east"]],
                 "features": [["view", "east", "the stone ridge", "stated", "the stone ridge rises far to the east"]]},
    "mume:102": {"rises": [["south", "-", "stated", "down to the south"], ["north", "+", "implied", "you stand below the cliff"]]},
    "mume:103": {"verdicts": {"elevation": ["peak", "stated", "the top of the hill"]}},
    "mume:104": {"rises": [["*", "=", "stated", "the meadow is flat all around"], ["east", "+", "stated", "the land rises east"]]},
    "mume:105": {"rises": [["west", "+", "stated", "the meadow climbs west"]]},
    "mm:9": {"verdicts": {"elevation": ["pit", "implied", "a pit"]}},
}
LAYERS = {
    "data/overlays/found.json": {"spaces": {}, "facts": {}},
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
    with open(path + ".xml", "w", encoding="utf-8") as handle:
        handle.write("\n".join(out) + "\n")
    import map_import
    map_import.fresh_seed(path + ".xml", path)


def write_inputs(folder, rooms, readings, layers):
    """The map, the readings folder and a project holding the layers: (map, readings, project)."""
    os.makedirs(folder)
    map_path = os.path.join(folder, "map")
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


def put_map(tx, map_path):
    """The map's own pieces (rooms, exits, cells), as the bake's begin puts them."""
    from bake.inputs import ingest, input_view
    ingest._map(tx, input_view.current(tx, map_path, None, os.path.dirname(map_path)))


BAKE_ORDER = ("facts", "people")
ORDERS = (BAKE_ORDER, ("people", "facts"), ("people", "facts", "people"))


def run(store_path, inputs, out, people=transform_people, facts=transform_facts, order=BAKE_ORDER):
    """The steps in `order` on one store; people writes its file and facts' store pieces are dumped into `out` for comparison. Returns {step: the counts of its last run}."""
    from bake.shared import step_pieces
    steps = {people.NAME: (people, FILES[0]), facts.NAME: (facts, FILES[1])}
    saved_out = people.RUN["out"]
    store = Store(store_path)
    try:
        counts = {}
        for name in order:
            T, file = steps[name]
            if T is people:
                people.RUN["out"] = os.path.join(out, file)
            counts[T.NAME] = transform.run(T, store, inputs[0], inputs[1], inputs[2], say=QUIET)
        os.makedirs(out, exist_ok=True)
        with open(os.path.join(out, FILES[1]), "w", encoding="utf-8") as handle:
            json.dump(transform_facts.document(step_pieces.reading_facts(store_path)), handle, sort_keys=True)
        return counts
    finally:
        people.RUN["out"] = saved_out
        store.close()


def differ(a, b):
    return [n for n in FILES if not filecmp.cmp(os.path.join(a, n), os.path.join(b, n), shallow=False)]


def summed_once():
    """found_layer.sum_of() held by the file's stat: each run asks it several times for the shipped found.json, which no edit here touches."""
    real, held = found_layer.sum_of, {}

    def sum_of(path=None):
        at = os.stat(path or found_layer.PATH)
        key = (path, at.st_mtime_ns, at.st_size, at.st_ino)
        if key not in held:
            held[key] = real(path)
        return held[key]
    return mock.patch.object(found_layer, "sum_of", sum_of)


def deep(d):
    return json.loads(json.dumps(d))


class Rules(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.enterClassContext(summed_once())
        cls.tmp = tempfile.TemporaryDirectory()
        cls.base = write_inputs(os.path.join(cls.tmp.name, "base"), BASE, READINGS, LAYERS)
        cls.store = os.path.join(cls.tmp.name, "base.sqlite")
        run(cls.store, cls.base, os.path.join(cls.tmp.name, "base-out"))
        pieces_proof.whole(cls.base[0], cls.base[2], os.path.join(cls.tmp.name, "base-whole"), cls.base[1])

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def check(self, name, rooms_fn=None, readings_fn=None, layers_fn=None, changes=(), data=()):
        """The edit in every order of ORDERS (each from a copy of the base store) == cold == whole-map; `data`: patches of the rules'
        data tables held over the runs. Returns the bake order's counts."""
        rooms = {k: [v[0], v[1], v[2], v[3], v[4], {d: list(t) for d, t in v[5].items()}] for k, v in BASE.items()}
        readings, layers = deep(READINGS), deep(LAYERS)
        for fn, what in ((rooms_fn, rooms), (readings_fn, readings), (layers_fn, layers)):
            if fn:
                fn(what)
        d = os.path.join(self.tmp.name, name)
        inputs = write_inputs(d, rooms, readings, layers)
        with contextlib.ExitStack() as stack:
            for patch in data:
                stack.enter_context(patch)
            if data:
                stack.enter_context(codes({"facts": "a data table changed"}, real=True))
            counts = None
            for n, order in enumerate(ORDERS):
                shutil.copyfile(self.store, os.path.join(d, "inc%d.sqlite" % n))
                got = run(os.path.join(d, "inc%d.sqlite" % n), inputs, os.path.join(d, "inc%d" % n), order=order)
                counts = counts or got
            run(os.path.join(d, "cold.sqlite"), inputs, os.path.join(d, "cold"))
            pieces_proof.whole(inputs[0], inputs[2], os.path.join(d, "whole"), inputs[1])
        for n, order in enumerate(ORDERS):
            self.assertEqual(differ(os.path.join(d, "inc%d" % n), os.path.join(d, "cold")), [],
                             "%s: incremental (%s) == cold" % (name, ", then ".join(order)))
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

    def test_a_move_makes_a_neighbours_phrase_name_a_second_place(self):
        """F1's form: 101's "the stone ridge" names 106; 106 moves out of reach, the phrase names 111. Neither room of the new fact
        is the moved room."""
        def move(r):
            r[6][4] = (40, 0, 0)
        self.check("second-place", move, changes=(FILES[1],))
        with open(os.path.join(self.tmp.name, "second-place", "cold", FILES[1])) as handle:
            ids = {f["id"] for f in json.load(handle)["facts"]}
        self.assertIn("rl:mume:101>mume:111", ids)
        self.assertNotIn("rl:mume:101>mume:106", ids)

    def test_a_changed_terrain_kind_changes_the_facts(self):
        """data/vocab/terrain_kinds.json's enclosed terrains (terrain_facts.ENCLOSED), no piece changed (F2)."""
        self.check("terrain-kinds", data=(mock.patch.object(terrain_facts, "ENCLOSED", terrain_facts.ENCLOSED | {"FIELD", "HILLS"}),),
                   changes=(FILES[1],))

    def test_a_changed_step_max_changes_the_facts(self):
        """data/world/bake.json's heights.step_max (bake.shared.grid.STEP_MAX, as landform_facts took it at import), no piece changed (F2)."""
        v = 3.0
        self.check("step-max", data=(
            mock.patch.object(landform_facts, "STEP_MAX", v),
            mock.patch.dict(landform_facts.CLIFF_HEIGHT, {"low": v}),
            mock.patch.dict(landform_facts.ELEVATION_RING, {"pit": (v, "low")}),
            mock.patch.dict(landform_facts.LANDFORM_RING, dict({k: (v, "low") for k in ("ravine", "gorge", "chasm", "canyon")},
                                                               summit=(-v, "high")))), changes=(FILES[1],))

    def test_every_data_file_the_facts_step_opens_is_a_bake_input(self):
        """The facts step computes the whole map every run, so a data table it reads is covered when the bake reruns it: the bake's
        stale check (bake/shared/manifest.py INPUTS) must name every file under data/ it opens (an open() audit of one run)."""
        d = os.path.join(self.tmp.name, "audit")
        os.makedirs(d)
        script = ("import os, sys\nopened = []\n"
                  "sys.addaudithook(lambda ev, a: opened.append(a[0]) if ev == 'open' and isinstance(a[0], str) else None)\n"
                  "sys.path[:0] = [%r]\nfrom bake.facts import transform_facts\nfrom bake.inputs import transform\nfrom bake.shared.store import Store\n"
                  "s = Store(%r)\ntransform.run(transform_facts, s, %r, %r, %r, say=lambda *a: None)\ns.close()\n"
                  "print('\\n'.join(sorted(set(os.path.abspath(p) for p in opened))))\n") % (
            ROOT, os.path.join(d, "s.sqlite"), self.base[0],
            self.base[1], self.base[2])
        out = subprocess.run([sys.executable, "-c", script], cwd=d, capture_output=True, text=True, check=True).stdout.split()
        data = [os.path.relpath(p, ROOT).replace(os.sep, "/") for p in out if p.startswith(os.path.join(ROOT, "data") + os.sep)]
        self.assertTrue(data, "the audit saw the step open its data tables")
        dirs = tuple(k for k in bake_inputs.INPUTS if k.endswith("/"))
        self.assertEqual([rel for rel in data if rel not in bake_inputs.INPUTS and not rel.startswith(dirs)], [])

    def test_rename_the_place_a_quote_names(self):
        def rename(r):
            r[7][1] = "A Rock Edge"
        self.check("renamed", rename, changes=(FILES[1],))

    def test_change_an_area(self):
        def area(r):
            r[1][2] = "the Shire"
        self.check("area", area, changes=(FILES[0],))

    def test_people_refuses_unset_run_out(self):
        store = Store(os.path.join(self.tmp.name, "unset.sqlite"))
        try:
            with mock.patch.dict(transform_people.RUN, {"out": None}):
                with self.assertRaises(ValueError):
                    transform.run(transform_people, store, self.base[0], self.base[1], self.base[2], say=QUIET)
        finally:
            store.close()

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
        counts = self.check("reading", readings_fn=row, changes=(FILES[1],))
        self.assertEqual(counts["facts"]["woken"], 1)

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

        with codes({"people": "another code key", "facts": "another code key"}):
            counts = run(os.path.join(d, "s.sqlite"), self.base, os.path.join(d, "out"))
        for name, c in counts.items():
            self.assertEqual(c["woken"], len(BASE), name)
            self.assertEqual(c["changed"], 0, name)
        self.assertEqual(differ(os.path.join(d, "out"), os.path.join(self.tmp.name, "base-out")), [])



class OneWriter(unittest.TestCase):
    """Principle 1 (ratchet 0): people.json and reading_facts.json are written by the transformers' exports only; the old whole-map
    writers stay deleted. By the syntax tree: a call to write_people or readings_everywhere, or an open() for writing of a path
    naming either file, outside the two transformers."""
    WRITERS = {os.path.join("bake", "people", "transform_people.py")}
    OLD = ("write_people", "readings_everywhere")

    def offenders(self):
        out = []
        for top in ("bake", "tools"):
            for path in sorted(glob.glob(os.path.join(ROOT, top, "**", "*.py"), recursive=True)):
                rel = os.path.relpath(path, ROOT)
                if rel in self.WRITERS:
                    continue
                with open(path, encoding="utf-8") as handle:
                    text = handle.read()
                if not any(name in text for name in (*self.OLD, "open")):
                    continue
                for node in ast.walk(ast.parse(text)):
                    if isinstance(node, ast.FunctionDef) and node.name in self.OLD:
                        out.append("%s:%d defines %s" % (rel, node.lineno, node.name))
                    if not isinstance(node, ast.Call):
                        continue
                    name = node.func.attr if isinstance(node.func, ast.Attribute) else getattr(node.func, "id", "")
                    if name in self.OLD:
                        out.append("%s:%d calls %s" % (rel, node.lineno, name))
                    if name == "open" and len(node.args) >= 2 and isinstance(node.args[1], ast.Constant) and "w" in str(node.args[1].value):
                        target = ast.unparse(node.args[0])
                        if "people" in target.lower() or "reading_facts" in target:
                            out.append("%s:%d opens %s for writing" % (rel, node.lineno, target))
        return out

    def test_no_other_writer(self):
        self.assertEqual(self.offenders(), [])


if __name__ == "__main__":
    unittest.main()
