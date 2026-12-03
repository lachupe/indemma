"""tools/trailers.py: a `Fixes:` or `Changelog:` trailer counts in every trailing trailer paragraph, not only the last one
(2026-12-03: w7's FIX.828 and FIX.826 trailers sat above an attribution paragraph, so git's own parser read none of them and
the tickets never reached pictures). A key named in the subject or in prose is never a trailer."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import trailers  # noqa: E402


class Trailers(unittest.TestCase):
    def test_a_trailer_above_an_attribution_paragraph_counts(self):
        message = "Subject\n\nWhy.\n\nFixes: FIX.828\nChangelog: Prompts open\n\nCo-Authored-By: A <a@b>\nClaude-Session: x\n"
        self.assertEqual(trailers.values(message, "Fixes"), ["FIX.828"])
        self.assertEqual(trailers.values(message, "Changelog"), ["Prompts open"])

    def test_a_key_in_prose_or_the_subject_is_no_trailer(self):
        message = "Fixes: FIX.1 in the subject\n\nThe body says Fixes: FIX.2 in a sentence.\nAnd more prose.\n\nCo-Authored-By: A\n"
        self.assertEqual(trailers.values(message, "Fixes"), [])

    def test_a_prose_paragraph_ends_the_block(self):
        message = "Subject\n\nFixes: FIX.3\n\nA prose paragraph between.\n\nChangelog: Entry\n"
        self.assertEqual(trailers.values(message, "Fixes"), [])
        self.assertEqual(trailers.values(message, "Changelog"), ["Entry"])

    def test_continuation_lines_fold_or_stay(self):
        message = "Subject\n\nChangelog: First line\n  second line\nFixes: FIX.4, FIX.5\n"
        self.assertEqual(trailers.values(message, "Changelog"), ["First line second line"])
        self.assertEqual(trailers.values(message, "Changelog", unfold=False), ["First line\n  second line"])
        self.assertEqual(trailers.values(message, "fixes"), ["FIX.4, FIX.5"])


if __name__ == "__main__":
    unittest.main()
