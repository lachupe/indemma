"""ARCH.22b: tools/move_paths.py on a throwaway git repo (never the real tree)."""
# reads: world
import io
import json
import os
import subprocess
import sys
import tempfile
import unittest
from contextlib import redirect_stdout
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import move_paths  # noqa: E402

OLD, NEW = "src/map/thing.gd", "src/shared/map/thing.gd"
FILES = {
    OLD: "class_name Thing\n", OLD + ".uid": "uid://abc\n",
    "src/map/thing.gdx": "keep\n", "src/map/other_thing.gd": "keep\n",
    "src/world/user.gd": f'const T = preload("res://{OLD}")\nvar s = "{OLD}::build"\n',
    "tests/architecture_layers.txt": f"{OLD} map\nsrc/map/* map\n",
    "data/art/procedural_standins.json": f'["{OLD}::make", "x{OLD}"]\n',
    "CHANGELOG.md": f"{OLD}\n", "docs/history/old.md": f"{OLD}\n", "data/world/manifest.json": f'"{OLD}"\n',
    "notes/current/a.txt": f"see `{OLD}` and ./{OLD}\n", "blob.bin": "x",
}


def git(root, *args):
    return subprocess.run(["git", "-C", root, *args], check=True, capture_output=True, text=True).stdout


class Mover(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = self.tmp.name
        git(self.root, "init", "-q")
        for rel, text in FILES.items():
            full = Path(self.root, rel)
            full.parent.mkdir(parents=True, exist_ok=True)
            full.write_bytes(b"\xff\xfe" if rel == "blob.bin" else text.encode())
        git(self.root, "add", ".")

    def tearDown(self):
        self.tmp.cleanup()

    def test_dry_run_counts_and_changes_nothing(self):
        counts, moves = move_paths.plan(self.root, {OLD: NEW})
        self.assertEqual(counts, {"src/world/user.gd": 2, "tests/architecture_layers.txt": 1,
                                  "data/art/procedural_standins.json": 1, "notes/current/a.txt": 2})
        self.assertEqual(moves, [(OLD, NEW), (OLD + ".uid", NEW + ".uid")])
        self.assertTrue(Path(self.root, OLD).is_file())
        self.assertEqual(git(self.root, "status", "--short").count("\n"), len(FILES))  # all still just added

    def test_apply_moves_the_pair_and_rewrites_the_mentions(self):
        move_paths.apply(self.root, {OLD: NEW})
        self.assertFalse(Path(self.root, OLD).exists())
        self.assertEqual(Path(self.root, NEW + ".uid").read_text(), "uid://abc\n")
        self.assertIn(f'preload("res://{NEW}")', Path(self.root, "src/world/user.gd").read_text())
        self.assertIn(f'"{NEW}::build"', Path(self.root, "src/world/user.gd").read_text())
        self.assertIn(f"{NEW} map\nsrc/map/* map", Path(self.root, "tests/architecture_layers.txt").read_text())
        self.assertIn(f'"x{OLD}"', Path(self.root, "data/art/procedural_standins.json").read_text())
        for kept in ("CHANGELOG.md", "docs/history/old.md", "data/world/manifest.json"):
            self.assertIn(OLD, Path(self.root, kept).read_text())
        self.assertEqual(Path(self.root, "src/map/thing.gdx").read_text(), "keep\n")
        self.assertEqual(Path(self.root, "src/map/other_thing.gd").read_text(), "keep\n")

    def test_a_second_run_finds_nothing(self):
        move_paths.apply(self.root, {OLD: NEW})
        self.assertEqual(move_paths.plan(self.root, {})[0], {})
        self.assertEqual(move_paths.rewrite_text(Path(self.root, "src/world/user.gd").read_text(), {OLD: NEW})[1], 0)

    def test_only_the_branch_files_are_rewritten(self):
        counts, _ = move_paths.plan(self.root, {OLD: NEW}, only={"src/world/user.gd"})
        self.assertEqual(set(counts), {"src/world/user.gd"})

    def test_branch_files_are_those_changed_since_main(self):
        git(self.root, "-c", "user.email=t@t", "-c", "user.name=t", "commit", "-qm", "main")
        git(self.root, "update-ref", "refs/remotes/origin/main", "HEAD")
        Path(self.root, "src/world/user.gd").write_text("changed\n")
        text = f'preload("res://{OLD}")\n'
        Path(self.root, "src/world/new.gd").write_text(text)
        self.assertEqual(move_paths.branch_files(self.root), {"src/world/user.gd", "src/world/new.gd"})

    def test_a_new_move_repoints_older_entries_to_its_final_path(self):
        mid, final = NEW, "src/runtime/map/thing.gd"
        self.assertEqual(move_paths.flatten({OLD: mid, mid: final}), {OLD: final, mid: final})
        self.assertEqual(move_paths.flatten({OLD: mid}), {OLD: mid})
        move_paths.apply(self.root, {OLD: mid, mid: final})
        self.assertTrue(Path(self.root, final).is_file())
        self.assertIn(f'preload("res://{final}")', Path(self.root, "src/world/user.gd").read_text())

    def test_main_writes_the_repointed_map(self):
        mid, final = NEW, "src/runtime/map/thing.gd"
        Path(self.root, mid).parent.mkdir(parents=True, exist_ok=True)
        os.replace(Path(self.root, OLD), Path(self.root, mid))
        os.replace(Path(self.root, OLD + ".uid"), Path(self.root, mid + ".uid"))
        git(self.root, "add", "-A")
        mapping = Path(self.root, "tools/moved_paths.json")
        mapping.parent.mkdir(parents=True)
        mapping.write_text(json.dumps({OLD: mid, mid: final}) + "\n")
        move_paths.main(["--map", str(mapping), "--root", self.root, "--all"])
        self.assertEqual(json.loads(mapping.read_text()), {OLD: final, mid: final})
        self.assertTrue(Path(self.root, final).is_file())

    def test_no_value_in_the_real_map_is_also_a_key(self):
        mapping = json.loads((ROOT / "tools" / "moved_paths.json").read_text())
        self.assertEqual(sorted(value for value in mapping.values() if value in mapping), [])

    def mapping_with_gone(self):
        mapping = Path(self.root, "tools/moved_paths.json")
        mapping.parent.mkdir(parents=True, exist_ok=True)
        gone = "src/map/gone.gd"
        mapping.write_text(json.dumps({OLD: NEW, gone: "src/shared/map/gone.gd"}) + "\n")
        return mapping, gone

    def test_dry_run_reports_entries_whose_files_are_gone_and_goes_on(self):
        mapping, gone = self.mapping_with_gone()
        said = io.StringIO()
        with redirect_stdout(said):
            move_paths.main(["--map", str(mapping), "--root", self.root, "--dry-run", "--all"])
        self.assertIn("skip %s: neither it nor src/shared/map/gone.gd exists" % gone, said.getvalue())
        self.assertIn("would move 2 files", said.getvalue())

    def test_a_real_move_refuses_a_missing_source(self):
        mapping, gone = self.mapping_with_gone()
        with self.assertRaises(SystemExit) as refused:
            move_paths.main(["--map", str(mapping), "--root", self.root, "--all"])
        self.assertEqual(str(refused.exception), "%s: neither it nor src/shared/map/gone.gd exists" % gone)
        self.assertTrue(Path(self.root, OLD).is_file())
        self.assertFalse(Path(self.root, NEW).exists())

    def test_the_dry_run_on_the_committed_map_reports_its_gone_entries(self):
        mapping = json.loads((ROOT / "tools" / "moved_paths.json").read_text())
        gone = sorted((old, new) for old, new in mapping.items()
                      if not (ROOT / old).exists() and not (ROOT / new).exists())
        said = io.StringIO()
        with mock.patch.object(move_paths, "branch_files", return_value=set()), \
                mock.patch.object(move_paths, "tracked", return_value=[]), redirect_stdout(said):
            move_paths.main(["--dry-run"])
        for old, new in gone:
            self.assertIn("skip %s: neither it nor %s exists" % (old, new), said.getvalue())


if __name__ == "__main__":
    unittest.main()
