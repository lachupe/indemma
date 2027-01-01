"""The cave shell's members as pieces (release step 6c, bake/cave_shell/shell_members.py): shell_room by room, shell_frame by frame, one writer,
read-on-write, one reader record_of(); every reader takes them from the store, no step hands another a shell_rooms.json.

    python3 -m unittest tests.test_shell_members
"""
import gzip
import json
import os
import re
import sys
import tempfile
import types
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
from bake.cave_shell import shell_members  # noqa: E402
from bake.shared import store as piece_store  # noqa: E402
from bake.shared.store import Store  # noqa: E402

ROOMS = {"12": {"frame": "space:deep", "way": 2.6}, "7": {"frame": "space:deep", "way": 2.3}, "130": {"frame": "space:hall", "way": 2.6}}
FRAMES = ["space:hall", "space:deep", "space:empty"]


class ShellPieces(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.path = os.path.join(self.tmp.name, "pieces.sqlite")
        self.store = Store(self.path)

    def tearDown(self):
        self.store.close()
        self.tmp.cleanup()

    def put(self, rooms, frames):
        with self.store.tx() as tx:
            before = dict(tx.puts)
            after = shell_members.put(tx, rooms, frames)
        return {k: after[k] - before.get(k, 0) for k in after}

    def test_the_record_read_back_keeps_the_waves_order_and_every_room(self):
        self.put(ROOMS, FRAMES)
        self.assertEqual(shell_members.record_of(self.store.reader()), {"rooms": ["7", "12", "130"], "frames": FRAMES})
        self.assertEqual(shell_members.read(self.path), shell_members.record(ROOMS, FRAMES))

    def test_the_rooms_are_none_before_the_step_and_their_ways_widths_after_it_with_or_without_a_room(self):
        self.assertIsNone(shell_members.rooms_of(self.store.reader()))
        self.put({}, FRAMES)
        self.assertEqual(shell_members.rooms_of(self.store.reader()), {})
        self.put(ROOMS, FRAMES)
        self.assertEqual(shell_members.rooms_of(self.store.reader()), {"7": 2.3, "12": 2.6, "130": 2.6})

    def test_a_piece_a_room_and_a_frame(self):
        self.put(ROOMS, FRAMES)
        reader = self.store.reader()
        self.assertEqual(reader.all(shell_members.ROOM), ROOMS)
        self.assertEqual(sorted(reader.keys(shell_members.FRAME)), sorted(FRAMES))

    def test_an_unchanged_record_rewrites_nothing_and_a_room_leaving_moves_only_its_piece(self):
        self.put(ROOMS, FRAMES)
        self.assertEqual(self.put(ROOMS, FRAMES)["changed"], 0)
        moved = self.put({k: v for k, v in ROOMS.items() if k != "12"}, FRAMES)
        self.assertEqual((moved["changed"], moved["removed"]), (0, 1))
        self.assertEqual(shell_members.record_of(self.store.reader())["rooms"], ["7", "130"])

    def test_one_writer_owns_the_kinds(self):
        self.put(ROOMS, FRAMES)
        for kind in shell_members.KINDS:
            with self.assertRaises(piece_store.WrongOwner):
                with self.store.tx() as tx:
                    tx.put(kind, "x", {}, "someone_else")


class ChangeQueue(unittest.TestCase):
    def test_only_edges_outside_all_member_frames_can_be_ignored(self):
        pieces = {("edge_kept", "mm:1"): {"frame": "court"}, ("edge_kept", "mm:2"): {"frame": "hall"},
                  ("shell_frame", "hall"): {"order": 0}, ("land_asked", "faces"): ["question"]}
        reader = mock.Mock()
        reader.get.side_effect = lambda kind, key: pieces.get((kind, key))
        self.assertFalse(shell_members.reads_change(reader, "edge_kept", "mm:1", 0))
        for kind in ("edge", "edge_land"):
            self.assertFalse(shell_members.reads_change(reader, kind, "mm:1:east|", 0))
            self.assertTrue(shell_members.reads_change(reader, kind, "mm:1:east|mm:2:west", 0))
            self.assertTrue(shell_members.reads_change(reader, kind, "mm:3:east|", 0))
        self.assertFalse(shell_members.reads_change(reader, "land_asked", "faces", 0))
        self.assertTrue(shell_members.reads_change(reader, "land_answer", "question", 0))
        self.assertTrue(shell_members.reads_change(reader, "edge_table", "order", 0))

    def test_frame_entering_leaving_or_disappearing_wakes_membership(self):
        row = [0] * 8 + ["open", "FIELD"]
        pieces = {("frame", "court"): {"rooms": {"1": row}}}
        reader = mock.Mock()
        reader.get.side_effect = lambda kind, key: pieces.get((kind, key))
        self.assertFalse(shell_members.reads_change(reader, "frame", "court", 0))
        row[8:] = ["underground", "TUNNEL"]
        self.assertTrue(shell_members.reads_change(reader, "frame", "court", 0))
        row[8:] = ["open", "FIELD"]
        pieces["shell_frame", "court"] = {"order": 0}
        self.assertTrue(shell_members.reads_change(reader, "frame", "court", 0))
        self.assertTrue(shell_members.reads_change(reader, "frame", "gone", 0))


class OpenFaces(unittest.TestCase):
    def test_the_faces_the_shell_stands_open_into_are_read_back(self):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "pieces.sqlite")
            store = Store(path)
            opened = {"space:hall": ["9:north", "10:north"]}
            with store.tx() as tx:
                shell_members.put(tx, ROOMS, FRAMES, None, opened)
            store.close()
            read = shell_members.read(path)
        self.assertEqual(read["open"], ["10:north", "9:north"])
        self.assertEqual(read, shell_members.record(ROOMS, FRAMES, None, opened))
        self.assertNotIn("open", shell_members.record(ROOMS, FRAMES))


class KeptHewnStone(unittest.TestCase):
    def test_the_frames_told_to_keep_their_hewn_stone_are_read_back(self):
        with tempfile.TemporaryDirectory() as folder:
            pilot, path = os.path.join(folder, "pilot.json"), os.path.join(folder, "pieces.sqlite")
            with open(pilot, "w", encoding="utf-8") as handle:
                json.dump({"hewn_kept": {"space:deep": "its own stage", "space:elsewhere": "its own stage"}}, handle)
            with mock.patch("bake.cave_shell.step.PILOT", pilot):
                kept = shell_members.hewn_kept(FRAMES)
            store = Store(path)
            with store.tx() as tx:
                shell_members.put(tx, ROOMS, FRAMES, None, None, kept)
            store.close()
            read = shell_members.read(path)
        self.assertEqual(read["hewn_kept"], ["space:deep"])
        self.assertEqual(read, shell_members.record(ROOMS, FRAMES, None, None, kept))
        self.assertNotIn("hewn_kept", shell_members.record(ROOMS, FRAMES))


class Readers(unittest.TestCase):
    def test_a_kept_world_and_the_release_use_the_same_edge_table(self):
        table = {"frames": {"space:deep": {"rooms": {"7": []}}}, "edges": []}
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "edges.json.gz")
            with gzip.open(path, "wt", encoding="utf-8") as handle:
                json.dump(table, handle)
            with mock.patch.object(shell_members, "members", return_value=(ROOMS, FRAMES)) as made:
                self.assertEqual(shell_members.shell_record(path, "map"), shell_members.record(ROOMS, FRAMES))
            made.assert_called_once_with(table, "map", {})

    def test_the_frames_land_takes_the_record_not_a_folder(self):
        from bake.side_pieces import frame_land
        self.assertFalse(hasattr(frame_land, "shell_of"))
        shell = frame_land.shell_of_record(shell_members.record(ROOMS, FRAMES))
        self.assertEqual(frame_land.shelled("space:deep", {"7": 0, "12": 0, "99": 0}, shell), {"7", "12"})

    def test_a_world_bake_off_the_release_puts_the_record_in_its_scratch_store(self):
        from bake import world_bake
        table = {"edges": [], "frames": {}}
        ctx = types.SimpleNamespace(args=types.SimpleNamespace(map="map"), _edges_table=table)
        with mock.patch.object(shell_members, "members", return_value=(ROOMS, FRAMES)) as made:
            path, scratch = world_bake.ways_store(ctx)
        try:
            made.assert_called_once_with(table, "map", {})
            self.assertEqual(shell_members.read(path), shell_members.record(ROOMS, FRAMES))
        finally:
            import shutil
            shutil.rmtree(scratch, ignore_errors=True)

    def test_shell_members_main_reads_store_and_refuses_before_6e(self):
        import tempfile
        from bake.shared.store import Store
        with tempfile.TemporaryDirectory(prefix="sm_store_") as tmp:
            store_path = os.path.join(tmp, "pieces.sqlite")
            Store(store_path).close()
            with self.assertRaises(LookupError):
                shell_members.main(["--map=map", "--store=" + store_path])
            table = {"edges": [], "frames": {}}
            with mock.patch("bake.edge_land.answered_edges.load_answered", return_value=table) as loader, \
                    mock.patch.object(shell_members, "members", return_value=(ROOMS, FRAMES)) as made:
                self.assertEqual(shell_members.main(["--map=map", "--store=" + store_path]), 0)
            loader.assert_called_once_with(store_file=store_path)
            made.assert_called_once_with(table, "map", {})
            self.assertEqual(shell_members.read(store_path), shell_members.record(ROOMS, FRAMES))

    def test_no_step_hands_another_a_shell_file(self):
        old = re.compile(r"shell_rooms\.json|SHELL_ROOMS|--shell-rooms|--shell=|\bshell_of\(")
        found = []
        for top in ("bake", "tools"):
            for base, dirs, files in os.walk(os.path.join(ROOT, top)):
                dirs[:] = [d for d in dirs if d not in ("__pycache__",)]
                for name in files:
                    if name.endswith((".py", ".sh", ".gd")):
                        path = os.path.join(base, name)
                        with open(path, encoding="utf-8", errors="replace") as handle:
                            if old.search(handle.read()):
                                found.append(os.path.relpath(path, ROOT))
        self.assertEqual(found, [])

    def test_the_seat_and_the_layout_wake_for_a_shells_rooms_and_not_for_its_rock(self):
        from bake import recipe, step_folders
        for tag in ("8s", "8"):
            self.assertEqual(set(recipe.TAIL_FILES["7k"]) & set(step_folders.links(tag)), set(), tag)
            for kind in shell_members.KINDS:
                self.assertIn(("store", kind), recipe.RELEASE_STEPS[tag].reads, tag)

    def test_cave_shell_step_requires_edges_and_never_falls_back_to_data_world(self):
        from bake.cave_shell import step
        with tempfile.TemporaryDirectory() as folder:
            with self.assertRaises(ValueError):
                step.run(folder)


if __name__ == "__main__":
    unittest.main()
