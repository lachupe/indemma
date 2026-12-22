"""A smoke's tier is declared on its first line (`# tier: fast`); tests/tiers.txt is generated from those lines
(tools/tiers.py, AGT.8). The repository's declarations agree with tiers.txt; the checker catches a missing header, a
disagreement and a stale file; --write repairs the last."""
# guards: tests/tiers.txt tests/*_smoke.gd
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import tiers  # noqa: E402


class RepositoryDeclarations(unittest.TestCase):
    def test_every_smoke_declares_its_tier_and_tiers_txt_agrees(self):
        self.assertEqual(tiers.check(), [], "run tools/tiers.py --write (or add the `# tier:` line)")

class Checker(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.tests = Path(self._tmp.name)
        (self.tests / "a_smoke.gd").write_text("# tier: fast own\nextends X\n")
        (self.tests / "b_smoke.gd").write_text("# tier: map serial timeout=900\nextends X\nvar map := load_real_map()\n")
        (self.tests / "tiers.txt").write_text(
            "# prelude\n# why a is own\na_smoke fast own\nb_smoke map serial timeout=900\n"
            "b_smoke@v capture xvfb -- --x\npython_unittests fast\n")

    def test_agreement_passes(self):
        self.assertEqual(tiers.check(self.tests), [])

    def test_duplicates_and_orphan_variants_do_not_survive_generation(self):
        path = self.tests / "tiers.txt"
        original = path.read_text()
        path.write_text(original + "a_smoke fast own\nb_smoke@v capture xvfb -- --x\ngone_smoke@v nightly\n")
        problems = tiers.check(self.tests)
        self.assertTrue(any("duplicate" in p for p in problems))
        self.assertTrue(any("without a smoke" in p for p in problems))
        self.assertEqual(tiers.generate(path.read_text(), tiers.declarations(self.tests)[0]), original)

    def test_missing_header_fails_naming_the_file(self):
        (self.tests / "c_smoke.gd").write_text("extends X\n")
        self.assertTrue(any("c_smoke.gd has no" in p for p in tiers.check(self.tests)))

    def test_header_must_be_the_first_line(self):
        (self.tests / "c_smoke.gd").write_text("extends X\n# tier: fast\n")
        self.assertTrue(any("c_smoke.gd has no" in p for p in tiers.check(self.tests)))

    def test_world_header_is_readonly_on_the_second_line(self):
        (self.tests / "a_smoke.gd").write_text("# tier: fast own\n# world: readonly\nextends X\n")
        self.assertEqual(tiers.check(self.tests), [])
        (self.tests / "a_smoke.gd").write_text("# tier: fast own\n# world: shared\nextends X\n")
        self.assertTrue(any("is not `# world: readonly`" in p for p in tiers.check(self.tests)))
        (self.tests / "a_smoke.gd").write_text("# tier: fast own\nextends X\n# world: readonly\n")
        self.assertTrue(any("not the second line" in p for p in tiers.check(self.tests)))

    def test_a_map_smoke_opens_the_real_map_itself_or_through_a_helper(self):
        (self.tests / "b_smoke.gd").write_text("# tier: map serial timeout=900\nconst Kit = preload(\"res://tests/kit.gd\")\n")
        (self.tests / "kit.gd").write_text("extends RefCounted\n")
        self.assertTrue(any("b_smoke.gd: tier `map`, but it opens no real map" in p for p in tiers.check(self.tests)))
        (self.tests / "kit.gd").write_text("extends RefCounted\nstatic func folder() -> String: return BakeFolder.folder()\n")
        self.assertEqual(tiers.check(self.tests), [])

    def test_disagreement_fails(self):
        (self.tests / "a_smoke.gd").write_text("# tier: fast\nextends X\n")
        self.assertTrue(any(p.startswith("a_smoke: header says") for p in tiers.check(self.tests)))

    def test_write_keeps_comments_variants_and_appends_new(self):
        (self.tests / "a_smoke.gd").write_text("# tier: nightly\nextends X\n")
        (self.tests / "c_smoke.gd").write_text("# tier: fast\nextends X\n")
        declared, _ = tiers.declarations(self.tests)
        text = tiers.generate((self.tests / "tiers.txt").read_text(), declared)
        self.assertIn("# why a is own\na_smoke nightly\n", text)
        self.assertIn("b_smoke@v capture xvfb -- --x\n", text)
        self.assertIn("python_unittests fast\n", text)
        self.assertTrue(text.endswith("c_smoke fast\n"))
        (self.tests / "tiers.txt").write_text(text)
        self.assertEqual(tiers.check(self.tests), [])

    def test_write_drops_the_line_of_a_smoke_that_is_gone(self):
        (self.tests / "a_smoke.gd").unlink()
        self.assertTrue(any("differs from its generation" in p for p in tiers.check(self.tests)))
        declared, _ = tiers.declarations(self.tests)
        text = tiers.generate((self.tests / "tiers.txt").read_text(), declared)
        self.assertNotIn("a_smoke", text.replace("# why a is own", ""))
        self.assertIn("b_smoke map serial timeout=900\nb_smoke@v capture xvfb -- --x\npython_unittests fast\n", text)
        (self.tests / "tiers.txt").write_text(text)
        self.assertEqual(tiers.check(self.tests), [])



class TrackedWrite(unittest.TestCase):
    """--write --tracked lists what the index holds (a landing), plain --write what lies in the folder."""

    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.repo = Path(self._tmp.name)
        (self.repo / "tools").mkdir()
        shutil.copy(ROOT / "tools/tiers.py", self.repo / "tools/tiers.py")
        (self.repo / "tests").mkdir()
        for name in ("kept", "gone", "unseen"):
            (self.repo / f"tests/{name}_smoke.gd").write_text("# tier: fast\nextends X\n")
        (self.repo / "tests/tiers.txt").write_text("kept_smoke fast\ngone_smoke fast\nunseen_smoke fast\n")
        self.git("init", "-q", "-b", "main")
        self.git("add", "-A")
        self.git("-c", "user.email=t@t", "-c", "user.name=t", "commit", "-qm", "base")

    def git(self, *args):
        return subprocess.run(["git", *args], cwd=self.repo, capture_output=True, text=True, check=True).stdout

    def write(self, *flags):
        done = subprocess.run([sys.executable, "tools/tiers.py", "--write", *flags], cwd=self.repo, capture_output=True, text=True)
        self.assertEqual(done.returncode, 0, done.stderr)
        return (self.repo / "tests/tiers.txt").read_text()

    def test_a_smoke_that_only_lies_in_the_folder_is_listed_by_plain_write_and_not_by_tracked(self):
        (self.repo / "tests/new_smoke.gd").write_text("# tier: map\nextends X\n")
        stat = os.stat(self.repo / "tests/new_smoke.gd")
        self.assertNotIn("new_smoke", self.write("--tracked"))
        after = os.stat(self.repo / "tests/new_smoke.gd")
        self.assertEqual((stat.st_ino, stat.st_mtime_ns), (after.st_ino, after.st_mtime_ns))
        self.assertIn("new_smoke map", self.write())

    def test_a_smoke_deleted_in_the_index_but_still_in_the_folder_is_dropped_by_tracked(self):
        self.git("rm", "-q", "--cached", "tests/gone_smoke.gd")
        self.assertNotIn("gone_smoke", self.write("--tracked"))
        self.assertTrue((self.repo / "tests/gone_smoke.gd").exists())

    def test_a_tracked_smoke_missing_from_the_folder_keeps_its_line_from_the_indexed_header(self):
        (self.repo / "tests/kept_smoke.gd").unlink()
        self.assertIn("kept_smoke fast", self.write("--tracked"))

    def test_the_tracked_header_is_the_indexed_one(self):
        (self.repo / "tests/kept_smoke.gd").write_text("# tier: nightly\nextends X\n")
        self.assertIn("kept_smoke fast", self.write("--tracked"))
        self.assertIn("kept_smoke nightly", self.write())

    def test_tracked_without_write_is_refused(self):
        done = subprocess.run([sys.executable, "tools/tiers.py", "--tracked"], cwd=self.repo, capture_output=True, text=True)
        self.assertEqual(done.returncode, 2)


if __name__ == "__main__":
    unittest.main()
