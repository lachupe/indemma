"""Step 7k per frame (bake/cave_shell/step.py frame_prep(), bake/cave_shell/rooms.py frame_inputs()): a frame's prep is kept by its own inputs.
Two frames (chosen(): the smallest under rock, by a rule, never by name) baked with the task store from a copy of the edge table: unchanged,
nothing is baked again and the bytes are a cold bake's; one room of one frame moved, only that frame's tasks are baked again and the bytes are
those of a bake without the store on the edited table. An entry of any part of a frame's slice changed for one of its rooms changes that
frame's key and no other frame's.
The prep asks nothing past its slice (frame_slice.Strict raises). Its arguments and task entry cover every data file it opens.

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
from tests.test_cave_shell_identity import EDGES  # noqa: E402
from tests.test_cave_shell_store import bake  # noqa: E402


def chosen():
    """(frame, other frame, its moved room): of the shell's frames under rock (step.under_rock()), fewest rooms first then by name, the first
    of two rooms or more, the first other, and the frame's first room with a server id."""
    from bake.cave_shell import step
    from bake.shared import world_io
    from bake.shared.mapxml import default_map, read_map
    table, names = world_io.edge_table(EDGES), read_map(default_map())
    frames = sorted((len(table["frames"][f]["rooms"]), f) for f in step.wave_frames(table=table)
                    if f in table["frames"] and step.under_rock(table["frames"][f]))
    frame = next(f for n, f in frames if n >= 2)
    other = next(f for _n, f in frames if f != frame)
    room = next(k for k in sorted(table["frames"][frame]["rooms"]) if (names.get(k) or {}).get("server"))
    return frame, other, room


def table_copy(folder, frame=None, moved=None):
    """The edge table written to `folder` (and the way records beside it): `moved` a room of `frame` whose floor rises a quarter unit."""
    from bake.shared import world_io
    from bake.ways import way_records
    table = world_io.edge_table(EDGES)
    if moved is not None:
        table["frames"][frame]["rooms"][moved][5] = float(table["frames"][frame]["rooms"][moved][5]) + 0.25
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
        frame, other_frame, moved = chosen()
        with tempfile.TemporaryDirectory() as d:
            frames, alone, other = os.path.join(d, "frames.json"), os.path.join(d, "alone.json"), os.path.join(d, "other.json")
            for path, listed in ((frames, [frame, other_frame]), (alone, [frame]), (other, [other_frame])):
                with open(path, "w") as handle:
                    json.dump(listed, handle)
            tables = os.path.join(d, "tables")
            os.makedirs(tables)
            cache = os.path.join(d, "cache")
            edges = table_copy(tables)
            cold, first = bake(d, "cold", frames, edges=edges, MUME_CACHE=cache)
            warm, second = bake(d, "warm", frames, edges=edges, MUME_CACHE=cache)
            edited = table_copy(tables, frame, moved)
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

    def test_a_preps_inputs_and_task_entry_cover_every_data_read(self):
        with tempfile.TemporaryDirectory() as d:
            held = os.path.join(d, "inputs.pkl")
            subprocess.run([sys.executable, "-c", "import pickle, sys\n"
                            "from bake.cave_shell import rooms, step\n"
                            "pickle.dump(rooms.frame_inputs(sys.argv[1], sys.argv[2], None, step.PILOT), open(sys.argv[3], 'wb'))\n",
                            chosen()[0], EDGES, held], cwd=ROOT, check=True, env=dict(os.environ, PYTHONHASHSEED="0", OMP_NUM_THREADS="1"))
            done = subprocess.run([sys.executable, "-c", "import builtins, json, os, pickle, sys\n"
                                   "from bake.cave_shell import step\n"
                                   "from bake.shared import call_cache\n"
                                   "inputs = pickle.load(open(sys.argv[1], 'rb'))\n"
                                   "seen, opened = set(), builtins.open\n"
                                   "def watch(file, mode='r', *rest, **more):\n"
                                   "    if isinstance(file, (str, bytes, os.PathLike)) and not any(c in str(mode) for c in 'wax+'):\n"
                                   "        seen.add(os.path.relpath(os.path.abspath(os.fsdecode(file))))\n"
                                   "    return opened(file, mode, *rest, **more)\n"
                                   "builtins.open = watch\n"
                                   "step.frame_prep(inputs)\n"
                                   "builtins.open = opened\n"
                                   "_, _, files, _ = step._call((step.frame_prep, (inputs,)))\n"
                                   "sums = list(inputs['files'].items()) + files\n"
                                   "keyed = {os.path.relpath(p) for p, sha in sums if call_cache.holds(p, sha)}\n"
                                   "data = {p for p in seen if not p.startswith('..') and not p.endswith(('.py', '.pyc', '.so'))}\n"
                                   "print(json.dumps(sorted(data - keyed)))\n", held],
                                  cwd=ROOT, check=True, capture_output=True, text=True, env=dict(os.environ, PYTHONHASHSEED="0", OMP_NUM_THREADS="1"))
        self.assertEqual(json.loads(done.stdout.splitlines()[-1]), [], "prep data missing from the task key or entry")

    def test_a_changed_entry_of_any_part_of_a_frames_slice_changes_its_key_and_no_other(self):
        from unittest import mock
        from bake.cave_shell import rooms, step
        frame, other, room = chosen()
        real = rooms.run_sources(EDGES, rooms.default_map(), step.PILOT, None)
        server = "mume:" + real["names"][room]["server"]

        def keys(run):
            with mock.patch.object(rooms, "run_sources", lambda *_args: run):
                return [b"".join(step.task_chunks((rooms.frame_inputs(f, EDGES, None, step.PILOT),))) for f in (frame, other)]

        def entry(part, key, value):
            run = dict(real, **{part: dict(real[part])})
            run[part][key] = value
            return run

        def said(part, value):
            return dict(real, **{part: lambda k: value if k == room else real[part](k)})

        def ends():
            run = dict(real, records=dict(real["records"]))
            run["records"]["ends"] = dict(real["records"]["ends"], **{room: {"up": {"far": "0", "keep_spot": True}}})
            return run

        changed = {"names": entry("names", room, dict(real["names"][room], desc="a changed word")),
                   "wall art": entry("art", room, ("north",)), "ceilings": entry("ceilings", server, {"ceiling_rise": 1.5}),
                   "envelopes": entry("envelopes", server, {"envelope": {"place": "changed"}}),
                   "doors": dict(real, table=dict(real["table"], doors=dict(real["table"].get("doors") or {}, **{room + ":north": {"leaf": "changed"}}))),
                   "forms": said("forms", "changed"), "chambers": said("chambers", "changed"),
                   "shafts": dict(real, shafts=set(real["shafts"]) | {frame}),
                   "floor rows": dict(real, floor_rows=list(real["floor_rows"]) + [{"rooms": {room: "on"}, "id": "changed"}])}
        if real["records"] is not None:
            changed["way ends"] = ends()
        before = keys(real)
        for part, run in changed.items():
            after = keys(run)
            self.assertNotEqual(after[0], before[0], "%s: an entry of %s changed, its key did not" % (part, frame))
            self.assertEqual(after[1], before[1], "%s: an entry of %s changed the key of %s" % (part, frame, other))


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
