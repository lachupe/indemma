"""Step 7k per frame (bake/cave_shell/step.py frame_prep(), bake/cave_shell/rooms.py frame_inputs()): a frame's prep is kept by its own inputs.
Two frames baked with the task store from a copy of the edge table: unchanged, nothing is baked again and the bytes are a cold bake's; one
room of one frame moved, only that frame's tasks are baked again and the bytes are those of a bake without the store on the edited table.
The prep asks nothing past its slice (frame_slice.Strict raises), and opens no data file but LOAD_FILES, whose sums its inputs hold.

    python3 -m pytest tests/test_cave_shell_per_room.py
"""
# reads: world
import gzip
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from tests.test_cave_shell_identity import EDGES, SMALL  # noqa: E402
from tests.test_cave_shell_store import bake  # noqa: E402

OTHER = "space:a-dry-cave"


def table_copy(folder, moved=None):
    """The edge table written to `folder` (and the way records beside it): `moved` a room of SMALL whose floor rises a quarter unit."""
    from bake.shared import world_io
    from bake.ways import way_records
    table = world_io.edge_table(EDGES)
    if moved is not None:
        table["frames"][SMALL]["rooms"][moved][5] = float(table["frames"][SMALL]["rooms"][moved][5]) + 0.25
    path = os.path.join(folder, "edges.json.gz")
    with gzip.open(path, "wt") as handle:
        json.dump(table, handle)
    ways = os.path.join(os.path.dirname(EDGES), way_records.NAME)
    if os.path.exists(ways):
        shutil.copyfile(ways, os.path.join(folder, way_records.NAME))
    return path


@unittest.skipUnless(os.path.exists(EDGES), "no baked edge table (data/world/edges.json.gz)")
class PerFrame(unittest.TestCase):
    def test_a_moved_room_bakes_its_own_frame_again_and_nothing_else(self):
        from bake.shared import world_io
        moved = sorted(world_io.edge_table(EDGES)["frames"][SMALL]["rooms"])[0]
        with tempfile.TemporaryDirectory() as d:
            frames, alone, other = os.path.join(d, "frames.json"), os.path.join(d, "alone.json"), os.path.join(d, "other.json")
            for path, listed in ((frames, [SMALL, OTHER]), (alone, [SMALL]), (other, [OTHER])):
                with open(path, "w") as handle:
                    json.dump(listed, handle)
            tables = os.path.join(d, "tables")
            os.makedirs(tables)
            cache = os.path.join(d, "cache")
            edges = table_copy(tables)
            cold, first = bake(d, "cold", frames, edges=edges, MUME_CACHE=cache)
            warm, second = bake(d, "warm", frames, edges=edges, MUME_CACHE=cache)
            edited = table_copy(tables, moved)
            plain, _ = bake(d, "plain", frames, edges=edited, MUME_CACHE=cache, MUME_BAKE_CALL_CACHE="off")
            _, own = bake(d, "own", alone, edges=edited, MUME_CACHE=os.path.join(d, "fresh"))
            _, rest = bake(d, "rest", other, edges=edited, MUME_CACHE=os.path.join(d, "fresh-other"))
            again, third = bake(d, "again", frames, edges=edited, MUME_CACHE=cache)
        self.assertEqual(first[0], 0)
        self.assertEqual(second, (first[1], 0))
        self.assertEqual(cold, warm)
        self.assertNotEqual(cold, plain)
        self.assertEqual(plain, again)
        self.assertEqual(third, (rest[1], own[1]))

    def test_a_prep_opens_no_data_file_but_the_ones_its_inputs_sum(self):
        with tempfile.TemporaryDirectory() as d:
            held = os.path.join(d, "inputs.pkl")
            subprocess.run([sys.executable, "-c", "import pickle, sys\n"
                            "from bake.cave_shell import rooms, step\n"
                            "pickle.dump(rooms.frame_inputs(sys.argv[1], sys.argv[2], None, step.PILOT), open(sys.argv[3], 'wb'))\n",
                            SMALL, EDGES, held], cwd=ROOT, check=True, env=dict(os.environ, PYTHONHASHSEED="0", OMP_NUM_THREADS="1"))
            done = subprocess.run([sys.executable, "-c", "import builtins, os, pickle, sys\n"
                                   "from bake.cave_shell import step\n"
                                   "inputs = pickle.load(open(sys.argv[1], 'rb'))\n"
                                   "seen, opened = set(), builtins.open\n"
                                   "def watch(file, mode='r', *rest, **more):\n"
                                   "    if isinstance(file, (str, bytes, os.PathLike)) and not any(c in str(mode) for c in 'wax+'):\n"
                                   "        seen.add(os.path.relpath(os.path.abspath(os.fsdecode(file))))\n"
                                   "    return opened(file, mode, *rest, **more)\n"
                                   "builtins.open = watch\n"
                                   "step.frame_prep(inputs)\n"
                                   "builtins.open = opened\n"
                                   "print('\\n'.join(sorted(p for p in seen if not p.endswith(('.py', '.pyc', '.so')))))\n"
                                   "print('KEY ' + ' '.join(sorted(inputs['files'])))\n", held],
                                  cwd=ROOT, check=True, capture_output=True, text=True, env=dict(os.environ, PYTHONHASHSEED="0", OMP_NUM_THREADS="1"))
        lines = done.stdout.strip().splitlines()
        keyed = set(lines[-1].split()[1:])
        outside = [p for p in lines[:-1] if not p.startswith("..") and p not in keyed]
        self.assertEqual(outside, [], "a data file the prep opens is no part of its inputs (rooms.LOAD_FILES)")


class Slice(unittest.TestCase):
    def test_a_slice_raises_on_a_key_past_it_and_on_a_walk(self):
        import pickle
        from bake.cave_shell.frame_slice import OutsideSlice, Strict
        held = Strict("names", {"1": {"name": "a"}, "2": {"name": "b"}, "3": {}}, ["1", "4"])
        self.assertEqual(held["1"], {"name": "a"})
        self.assertIsNone(held.get("4"))
        self.assertNotIn("4", held)
        for ask in (lambda: held["2"], lambda: held.get("3"), lambda: "2" in held, lambda: list(held), lambda: len(held), lambda: dict(held)):
            with self.assertRaises(OutsideSlice):
                ask()
        again = pickle.loads(pickle.dumps(held, protocol=4))
        self.assertEqual(again, held)
        self.assertEqual(pickle.dumps(again, protocol=4), pickle.dumps(Strict("names", {"2": 0, "1": {"name": "a"}}, ["4", "1"]), protocol=4))


if __name__ == "__main__":
    unittest.main()
