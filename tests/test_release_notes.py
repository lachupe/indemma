# guards: tools/release/notes.py, tools/release/packer.py (--notes), tools/release/delta.py (notes), tools/release/build.sh
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tools", "release"))
import delta  # noqa: E402
import notes  # noqa: E402

GOOD = """---
release: "0.2.0"
---
<!-- FIX.12 was the sound -->
## The main changes

- Caves sound alive
- and some small changes and bug fixes

## In more detail

### Caves

Water drips.

## Thank you

Thank you, a player, for the road.
"""


class Notes(unittest.TestCase):
    def test_a_written_file_passes(self):
        self.assertEqual(notes.problems("0.2.0", GOOD), [])

    def test_the_draft_never_passes(self):
        text = notes.draft("0.2.0", ["Caves drip (FIX.1)"], [])
        found = notes.problems("0.2.0", text)
        self.assertTrue(any("DRAFT" in p for p in found))
        self.assertTrue(any("TODO" in p for p in found))

    def test_the_draft_keeps_the_sources_in_comments_only(self):
        text = notes.draft("0.2.0", ["Caves drip (FIX.1)"], [{"id": "MAPEDIT.9", "kind": "mapedit", "title": "A door", "request_id": "r"}])
        self.assertIn("<!-- - MAPEDIT.9: A door (thanks: a player) -->", text)
        self.assertNotIn("FIX.1", notes.shipped(text))

    def test_a_credit_name_is_used_only_when_the_ticket_has_one(self):
        self.assertEqual(notes.credit({"credit_name": "Frodo"}), "Frodo")
        self.assertEqual(notes.credit({}), "a player")

    def test_a_missing_section_or_small_line_is_named(self):
        text = GOOD.replace("## Thank you", "## Thanks").replace("and some small changes and bug fixes", "and more")
        found = notes.problems("0.2.0", text)
        self.assertTrue(any("Thank you" in p for p in found))
        self.assertTrue(any("small changes" in p for p in found))

    def test_a_ticket_number_in_the_text_is_refused_but_not_in_a_comment(self):
        self.assertTrue(any("FIX.7" in p for p in notes.problems("0.2.0", GOOD.replace("Water drips.", "Water drips (FIX.7)."))))
        self.assertEqual(notes.problems("0.2.0", GOOD), [])

    def test_the_wrong_release_in_the_front_matter_is_refused(self):
        self.assertTrue(notes.problems("0.3.0", GOOD))

    def test_baking_cuts_the_front_matter_and_the_comments(self):
        baked = notes.shipped(GOOD)
        self.assertTrue(baked.startswith("## The main changes"))
        self.assertNotIn("FIX.12", baked)
        self.assertNotIn("release:", baked)

    def test_the_delta_carries_the_notes(self):
        engine = {"name": "engine-linux.x86_64", "version": "1", "file": "e", "bytes": 1, "sha256": "s",
                  "chunks": [{"file": "c", "bytes": 1, "sha256": "x", "raw_bytes": 1}]}
        base = {"schema": 1, "release": "0.1.0", "kind": "base", "serial": 1, "packs": [engine]}
        new = {"schema": 1, "release": "0.2.0", "kind": "base", "serial": 2, "notes": "words", "packs": [engine]}
        self.assertEqual(delta.plan(base, new).get("notes"), "words")


if __name__ == "__main__":
    unittest.main()
