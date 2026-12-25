"""What runs step 5h (the heights) again, and what does not (BAKE.153): the step itself (bake/land/heights_step.py, its own row of the recipe) runs once through
the release's runner in a checkout of its own, on the made-up map of tools/rehearsal_world.py, and then the runner is asked after one edit at a time
(step_folders.why_not()). No other step runs: the pieces it reads of the steps before it are put into the store by hand. So the row, the record of the code and the
files the step really used and the pieces it really read decide. data/props/murals.json counts by the parts a step reads (bake/shared/keyed_table.py), so its
edit takes every row out: whoever reads any part of it runs. data/items/room_objects.json counts whole where a row's `sources` names it.

    python3 -m unittest tests.test_heights_wakes"""
# preflight: change-only
import json
import os
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

from tools import rehearsal  # noqa: E402
from tools import rehearsal_world as made_up

INSIDE = """\
import json
import os
import shutil
import sys

sys.path.insert(0, os.getcwd())
from bake import recipe, step_folders
from bake.inputs import area_masks
from bake.shared import paths, step_pieces
from bake.shared.store import Store
from bake.room_rules import settle_input
from tools import rehearsal_world as made_up

TAG, asked = recipe.HEIGHTS_STEP, json.load(sys.stdin)
work = os.path.join(os.environ["MUME_BAKE_RUNS"], "work")
pieces, kept = paths.bake_store(), os.environ["MUME_BAKE_STORE"] + ".kept"


def put(rows, writers=()):
    store = Store(pieces)
    try:
        with store.tx() as tx:
            for kind, key, value, by in rows:
                tx.put(kind, key, value, by)
            for name in writers:
                tx.set_step(name, "ran")
    finally:
        store.close()


def earlier():
    world, rows = made_up.World(), []
    for room, (_name, _area, terrain, cell, _words) in world.rooms.items():
        frame = made_up.INSIDE.get(room, "")
        rows.append(("layout_room", made_up.key(room), {"frame": frame, "cell": list(cell), "centre": [float(cell[0]), float(-cell[1])], "size": [1.0, 1.0]}, "layout_rooms"))
        rows.append(("room_fact", made_up.key(room), {"deathtrap": False, "waded": False, "natural_terrain": terrain}, "rooms"))
    rows.append(("layout_room", "meta", {"paths_drawn": True, "has_elevation": False}, "layout_rooms"))
    rows += [("layout_storey", name, {} if name in ("storeys", "dropped") else [], "layout_rooms") for name in settle_input.STOREY_SECTIONS]
    land = {"way_down_reach": 1.7, "way_hole_margin": 0.5, "decks": {}, "frames": {}, "spaces": {}, "land": {}}
    rows += [("layout_land", name, land.get(name, []), "layout_rooms") for name in settle_input.LAND_SECTIONS]
    rows.append((step_pieces.RELIEF, made_up.HEIGHTS, made_up.relief(world), "relief"))
    rows.append((step_pieces.TERRAIN_FACT_AREA, made_up.HEIGHTS, {"draft": False, "rooms": 2, "step": 2.3, "facts": 0}, "terrain_facts"))
    return rows


def why():
    return step_folders.why_not(work, TAG, command)


def with_file(name, text):
    with open(name, encoding="utf-8") as handle:
        old = handle.read()
    try:
        with open(name, "w", encoding="utf-8") as handle:
            handle.write(text.replace("{old}", old))
        return why()
    finally:
        with open(name, "w", encoding="utf-8") as handle:
            handle.write(old)


def with_piece(kind, by):
    shutil.copy2(pieces, kept)
    try:
        put([(kind, "one more", {"moved": True}, by)])
        return why()
    finally:
        shutil.copy2(kept, pieces)


step_folders._begin(work, paths.map_path())
area_masks.main([])
put(earlier(), ("relief", "facts", "terrain_facts", "layout_rooms", "rooms"))
command = recipe.heights_command(paths.map_path(), os.path.join(work, TAG, "out"), paths.arda())
status = step_folders.run(TAG, work, command)
log = os.path.join(work, TAG, step_folders.LOG)
if status:
    sys.exit(open(log, encoding="utf-8").read() if os.path.isfile(log) else "step %s did not start" % TAG)
store = Store(pieces, create=False)
said = {"nothing": why(), "made": store.reader().live_counts(step_folders.kind_writes(TAG))}
store.close()
said.update({name: with_file(name, text) for name, text in asked["files"]})
said.update({kind: with_piece(kind, by) for kind, by in asked["pieces"]})
said["at the end"] = why()
with open(asked["answer"], "w", encoding="utf-8") as handle:
    json.dump(said, handle)
"""
CODE, BYTE, EMPTY = "{old}\n_UNUSED = 1\n", "{old}\n", "{}\n"
DRY_LINE = json.dumps({"rooms": {"mume:1": {"water_dry": {"ground": "land", "words": "dry"}}}})
UNUSED = (("data/props/murals.json", EMPTY), ("data/items/room_objects.json", BYTE), ("bake/sockets/socket_fit.py", CODE))
USED = (("data/overlays/layout_hand.json", BYTE), ("data/overlays/gems_hand.json", BYTE), ("data/world/bake.json", BYTE), ("bake/sockets/gem_nodes.py", CODE),
        ("bake/land/room_heights.py", CODE), ("data/overlays/readings_water.json", DRY_LINE))
UNREAD_KINDS = (("people", "people"), ("layout_stair", "layout_rooms"), ("room", "ingest"))
READ_KINDS = (("area_mask", "area_masks"), ("relief", "relief"), ("terrain_fact", "terrain_facts"), ("terrain_fact_area", "terrain_facts"), ("fact", "facts"),
              ("layout_land", "layout_rooms"), ("room_fact", "rooms"))


class HeightsWakes(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        folder = tempfile.mkdtemp(prefix="heights-wakes-")
        cls.addClassCleanup(made_up.remove, folder)
        rehearsal.lay(folder)
        side = os.path.join(folder, rehearsal.HERE)
        os.rename(os.path.join(folder, rehearsal.NEW), side)
        answer = os.path.join(folder, "answer.json")
        asked = {"files": UNUSED + USED, "pieces": UNREAD_KINDS + READ_KINDS, "answer": answer}
        ran = subprocess.run([sys.executable, "-B", "-c", INSIDE], input=json.dumps(asked), cwd=os.path.join(side, "checkout"), env=rehearsal.environment(folder, 1),
                             stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        if ran.returncode:
            raise AssertionError("step 5h on the made-up map: exit %d\n%s" % (ran.returncode, ran.stdout[-4000:]))
        with open(answer, encoding="utf-8") as handle:
            cls.said = json.load(handle)

    def test_the_step_made_heights_and_nothing_edited_keeps_it_done(self):
        self.assertGreaterEqual(self.said["made"]["heights_room"], 10)
        self.assertGreater(self.said["made"]["solve_regions.heights.real.window"], 0)
        self.assertEqual((self.said["nothing"], self.said["at the end"]), ("", ""))

    def test_a_file_no_height_uses_does_not_run_it(self):
        for name, _text in UNUSED:
            with self.subTest(name):
                self.assertEqual(self.said[name], "")

    def test_a_file_the_heights_use_runs_it_and_is_named(self):
        for name, _text in USED:
            with self.subTest(name):
                self.assertIn(name, self.said[name])

    def test_a_piece_no_height_reads_does_not_run_it(self):
        for kind, _by in UNREAD_KINDS:
            with self.subTest(kind):
                self.assertEqual(self.said[kind], "")

    def test_a_piece_the_heights_read_runs_it_and_its_kind_is_named(self):
        for kind, _by in READ_KINDS:
            with self.subTest(kind):
                self.assertEqual(self.said[kind], "piece kinds it read changed: " + kind)


if __name__ == "__main__":
    unittest.main()
