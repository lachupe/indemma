# guards: tools/release/credits.py
"""The credits a release ships name every attribution the provenance records ask for, the source and the licences."""
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools/release"))
import credits  # noqa: E402


class CreditsTest(unittest.TestCase):
    def test_every_required_attribution_and_the_source_and_licences_are_in_the_credits(self):
        with tempfile.TemporaryDirectory() as root:
            os.makedirs(os.path.join(root, "data"))
            with open(os.path.join(root, "NOTICE.md"), "w") as handle:
                handle.write("# Notice\n")
            rows = [{"name": "A", "license": "CC-BY-4.0", "attribution_required": True, "attribution_offered": "Art: A"},
                    {"name": "A again", "attribution_required": True, "attribution_offered": "Art: A"},
                    {"name": "B", "license": "CC0", "attribution_required": False, "attribution_offered": "Art: B"}]
            with open(os.path.join(root, "data/asset-provenance.json"), "w") as handle:
                json.dump({"packs": rows}, handle)
            made = credits.text(root)
        self.assertTrue(made.startswith("# Notice\n"))
        self.assertEqual(made.count("Art: A"), 1)
        self.assertNotIn("Art: B", made)
        self.assertIn(credits.REPOSITORY, made)
        self.assertIn(credits.LIBS, made)
        self.assertIn("LICENSE.txt", made)
        self.assertIn(credits.GODOT_MIT, made)

    def test_the_repository_records_give_credits(self):
        made = credits.text()
        with open(os.path.join(ROOT, "data/asset-provenance.json")) as handle:
            rows = json.load(handle)["packs"]
        for row in rows:
            if row.get("attribution_required") and row.get("attribution_offered"):
                self.assertIn(row["attribution_offered"].strip(), made)

    def test_a_licence_that_asks_for_its_text_ships_whole(self):
        """The OFL fonts (ADR 0209's logo screen): their licence text goes with them; a CC0 pack's file does not."""
        with tempfile.TemporaryDirectory() as root:
            os.makedirs(os.path.join(root, "data"))
            with open(os.path.join(root, "NOTICE.md"), "w") as handle:
                handle.write("# Notice\n")
            for name, body in (("ofl.txt", "SIL OPEN FONT LICENSE text\n"), ("cc0.txt", "CC0 text\n")):
                with open(os.path.join(root, name), "w") as handle:
                    handle.write(body)
            rows = [{"name": "F", "license": "OFL-1.1", "attribution_required": True, "attribution_offered": "Font F",
                     "license_file": "ofl.txt"},
                    {"name": "K", "license": "CC0", "attribution_required": False, "license_file": "cc0.txt"}]
            with open(os.path.join(root, "data/asset-provenance.json"), "w") as handle:
                json.dump({"packs": rows}, handle)
            made = credits.text(root)
        self.assertIn("SIL OPEN FONT LICENSE text", made)
        self.assertNotIn("CC0 text", made)


if __name__ == "__main__":
    unittest.main()
