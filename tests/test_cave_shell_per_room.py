"""Step 7k per frame (bake/cave_shell/step.py frame_prep(), bake/cave_shell/rooms.py frame_inputs()): a frame's prep is kept by its own inputs.
Two made-up frames baked with the task store: one room of one frame moved, only that frame's tasks are baked again, the others read back,
and the bytes are those of a bake without the store on the edited table. An entry of any part of a frame's slice changed for one of its
rooms changes that frame's key and no other frame's.
The prep asks nothing past its slice (frame_slice.Strict raises). Its arguments and task entry cover every data file it opens.

    python3 -m unittest tests.test_cave_shell_per_room
"""
import json
import os
import pickle
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from tests import cave_shell_table  # noqa: E402
from tests.cave_shell_table import BURROW, CHAMBER, FRAMES, HOLLOW  # noqa: E402

PREP_READS = """import builtins, json, os, pickle, sys
from bake.cave_shell import step
from bake.shared import call_cache
inputs = pickle.load(open(sys.argv[1], 'rb'))
seen, opened = set(), builtins.open
def watch(file, mode='r', *rest, **more):
    if isinstance(file, (str, bytes, os.PathLike)) and not any(c in str(mode) for c in 'wax+'):
        seen.add(os.path.relpath(os.path.abspath(os.fsdecode(file))))
    return opened(file, mode, *rest, **more)
builtins.open = watch
step.frame_prep(inputs)
builtins.open = opened
_, _, files, _ = step._call((step.frame_prep, (inputs,)))
sums = list(inputs['files'].items()) + files
keyed = {os.path.relpath(p) for p, sha in sums if call_cache.holds(p, sha)}
data = {p for p in seen if not p.startswith('..') and not p.endswith(('.py', '.pyc', '.so'))}
print(json.dumps([sorted(data), sorted(data - keyed)]))
"""


class PerFrame(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.folder, self.table = folder.name, cave_shell_table.Table(folder.name)

    def test_a_moved_room_bakes_its_own_frame_again_and_nothing_else(self):
        cache = os.path.join(self.folder, "cache")
        cold, first = self.table.bake("cold", MUME_CACHE=cache)
        moved = cave_shell_table.edges()
        moved["frames"][HOLLOW]["rooms"][CHAMBER][5] += 0.25
        self.table.write_edges(moved)
        plain, _ = self.table.bake("plain", MUME_CACHE=cache, MUME_BAKE_CALL_CACHE="off")
        _, own = self.table.bake("own", (HOLLOW,), MUME_CACHE=os.path.join(self.folder, "fresh"))
        again, third = self.table.bake("again", MUME_CACHE=cache)
        self.assertEqual((first[0], own[0]), (0, 0))
        self.assertGreater(first[1], own[1])
        self.assertNotEqual(cold, plain)
        self.assertEqual(plain, again)
        self.assertEqual(third, (first[1] - own[1], own[1]))

    def test_a_preps_inputs_and_task_entry_cover_every_data_read(self):
        for frame in FRAMES:
            held = os.path.join(self.folder, "inputs.pkl")
            with open(held, "wb") as handle:
                pickle.dump(self.table.inputs(frame), handle)
            read, missing = json.loads(self.table.python(PREP_READS, held).splitlines()[-1])
            self.assertTrue(read, frame)
            self.assertEqual(missing, [], "prep data missing from the task key or entry")

    def test_a_changed_entry_of_any_part_of_a_frames_slice_changes_its_key_and_no_other(self):
        from bake.cave_shell import rooms, step
        frame, other, room = HOLLOW, BURROW, CHAMBER
        with self.table.reading():
            real = rooms.run_sources(self.table.edges, rooms.default_map(), step.PILOT, None)
        server = "mume:" + real["names"][room]["server"]

        def keys(run):
            with mock.patch.object(rooms, "run_sources", return_value=run):
                return [b"".join(step.task_chunks((rooms.frame_inputs(f, self.table.edges, None, step.PILOT),))) for f in (frame, other)]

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
                   "envelopes": entry("envelopes", server, {"envelope": {"place": "changed"}}), "wide halls": entry("halls", server, ("changed", True)),
                   "doors": dict(real, table=dict(real["table"], doors=dict(real["table"].get("doors") or {}, **{room + ":north": {"leaf": "changed"}}))),
                   "forms": said("forms", "changed"), "chambers": said("chambers", "changed"),
                   "tight ways": dict(real, tight={k: False for k in set(real["tight"]) ^ {room}}),
                   "spans": dict(real, spans={k: "small" for k in set(real["spans"]) ^ {room}}),
                   "shafts": dict(real, shafts=set(real["shafts"]) | {frame}),
                   "floor rows": dict(real, floor_rows=list(real["floor_rows"]) + [{"rooms": {room: "on"}, "id": "changed"}]),
                   "way ends": ends()}
        before = keys(real)
        for part, run in changed.items():
            after = keys(run)
            self.assertNotEqual(after[0], before[0], "%s: an entry of %s changed, its key did not" % (part, frame))
            self.assertEqual(after[1], before[1], "%s: an entry of %s changed the key of %s" % (part, frame, other))


class Slice(unittest.TestCase):
    def test_a_slice_raises_on_a_key_past_it_and_on_a_walk(self):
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
