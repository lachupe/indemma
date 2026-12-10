"""A smoke's tier is declared on its first line (`# tier: fast`); tests/tiers.txt is generated from those lines
(tools/tiers.py, AGT.8). The repository's declarations agree with tiers.txt; the checker catches a missing header, a
disagreement and a stale file; --write repairs the last."""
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

    def test_every_tiers_line_names_a_smoke(self):
        smokes = {p.stem for p in (ROOT / "tests").glob("*_smoke.gd")}
        listed = set()
        for line in (ROOT / "tests" / "tiers.txt").read_text().splitlines():
            words = line.split("#", 1)[0].split()
            if words and "@" not in words[0] and words[0] != "python_unittests":
                listed.add(words[0])
        self.assertEqual(sorted(listed - smokes), [], "tests/tiers.txt lists tests with no file")


class Checker(unittest.TestCase):
    def setUp(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.tests = Path(self._tmp.name)
        (self.tests / "a_smoke.gd").write_text("# tier: fast own\nextends X\n")
        (self.tests / "b_smoke.gd").write_text("# tier: map serial timeout=900\nextends X\n")
        (self.tests / "tiers.txt").write_text(
            "# prelude\n# why a is own\na_smoke fast own\nb_smoke map serial timeout=900\n"
            "b_smoke@v capture xvfb -- --x\npython_unittests fast\n")

    def test_agreement_passes(self):
        self.assertEqual(tiers.check(self.tests), [])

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


if __name__ == "__main__":
    unittest.main()
