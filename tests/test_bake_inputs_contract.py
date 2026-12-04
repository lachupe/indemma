"""BAKE.16 / BAKE.12: no committed bake input is derived from a bake output (data/overlays, data/sides).

A bake output is a file the manifest's OUTPUTS names (bake/manifest.py). A committed input that holds a path, a sha or an md5
of one, or that a hand-run tool makes from the shipped land, makes bake N+1 depend on bake N. The offenders of today are listed
below with the ticket that removes each; the test fails on a NEW offender and on an exception that no longer applies, so the list
only shrinks."""
import hashlib
import json
import os
import re
import sys
import unittest

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path.insert(0, ROOT)

from bake import manifest  # noqa: E402

FOLDERS = ("data/overlays", "data/sides")

# file -> the ticket that removes it. Prose: a comment that names an output's path (no bake reads it; reword when touched).
PROSE_PATHS = {
    "data/overlays/heights_hand.json": "BAKE.16 (a comment names data/world/heights.json)",
    "data/overlays/layout_hand.json": "BAKE.16 (a comment names data/world/height.bin)",
}
# file -> (the ticket that removes it, a probe that is true while it is still derived from the shipped land)
def _source(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as handle:
        return handle.read()


# generated files the bake WRITES after a release and does not read (BAKE.12: its side-kinds stage builds the same kinds in memory on its
# own land): committed for the client's overlay, never a bake input
GENERATED_NOT_READ = ("data/overlays/readings_sides.json",)


# BAKE.16 step 1: found.json holds no `placed` answer and no `layers.land` stamp any more (they are found_land.json, a bake output),
# so nothing of it is derived from the land: a test below holds it so.
DERIVED = {}


def files():
    for folder in FOLDERS:
        for base, dirs, names in os.walk(os.path.join(ROOT, folder)):
            dirs.sort()
            for name in sorted(names):
                full = os.path.join(base, name)
                yield os.path.relpath(full, ROOT).replace(os.sep, "/"), full


def text_of(full):
    with open(full, encoding="utf-8", errors="replace") as handle:
        return handle.read()


class InputsAreNotOutputs(unittest.TestCase):
    def test_no_input_is_also_an_output(self):
        names = set(manifest.OUTPUTS)
        for rel in manifest.INPUTS:
            self.assertNotIn(os.path.basename(rel.rstrip("/")), names if rel.startswith("data/world/") else (), rel)

    def test_no_file_names_an_output_by_path(self):
        pattern = re.compile(r"data/world/(%s)(?![\w.])" % "|".join(re.escape(n) for n in sorted(manifest.OUTPUTS)))
        found = {rel for rel, full in files() if pattern.search(text_of(full))}
        self.assertEqual(found, set(PROSE_PATHS), "an overlay or side file names a bake output's path: a new one is a bake input derived "
                         "from an output (BAKE.16); a listed one that no longer does is to be taken off PROSE_PATHS")

    def test_no_file_holds_the_sha_or_md5_of_an_output(self):
        world = os.path.join(ROOT, "data", "world")
        digests = {}
        for name in manifest.OUTPUTS:
            path = os.path.join(world, name)
            if os.path.isfile(path):
                with open(path, "rb") as handle:
                    data = handle.read()
                digests[hashlib.sha256(data).hexdigest()] = name
                digests[hashlib.md5(data).hexdigest()] = name
        if not digests:
            self.skipTest("data/world is not pulled (no output to take a sum of)")
        hex_run = re.compile(r"(?<![0-9a-f])(?:[0-9a-f]{64}|[0-9a-f]{32})(?![0-9a-f])")
        hits = {rel: sorted({digests[m] for m in hex_run.findall(text_of(full)) if m in digests}) for rel, full in files()}
        hits = {rel: names for rel, names in hits.items() if names}
        self.assertEqual(hits, {}, "a committed input holds the sum of a bake output")

    def test_the_known_derived_inputs_are_listed_and_still_derived(self):
        for rel, (ticket, probe) in sorted(DERIVED.items()):
            self.assertTrue(os.path.isfile(os.path.join(ROOT, rel)), rel + " is gone: take it off DERIVED")
            self.assertTrue(probe(), "%s is no longer derived from a bake output: take it off DERIVED (%s)" % (rel, ticket))

    def test_found_json_holds_nothing_of_the_land(self):
        """BAKE.16 step 1: no `placed` answer, no `layers.land` stamp; the answers are the bake output found_land.json."""
        with open(os.path.join(ROOT, "data/overlays/found.json")) as handle:
            found = json.load(handle)
        self.assertNotIn("land", (found.get("found") or {}).get("layers") or {})
        self.assertEqual([k for k, v in found["spaces"].items() if "placed" in v], [])
        self.assertIn("found_land.json", manifest.OUTPUTS)

    def test_every_committed_input_of_the_bake_under_these_folders_is_derived_or_hand(self):
        """Each declared INPUT under data/overlays or data/sides that a tool generates from the land must be in DERIVED; the rest are
        the hand's or the analysis's (a generated file says so in its comment: GENERATED from data/world/<output>)."""
        generated = re.compile(r"GENERATED[^\"]{0,200}data/world/(%s)(?![\w.])" % "|".join(re.escape(n) for n in sorted(manifest.OUTPUTS)))
        for rel in sorted(manifest.INPUTS):
            if rel.startswith(("data/overlays/", "data/sides/")) and not rel.endswith("/"):
                full = os.path.join(ROOT, rel)
                if os.path.isfile(full) and generated.search(text_of(full)):
                    self.assertIn(rel, DERIVED, rel)

    def test_the_side_kinds_table_is_a_recorded_output_not_an_input(self):
        """BAKE.12: the table is made by the planes stage on the bake's land; its sha is a record of the manifest's `outputs`
        (manifest.write), and nothing committed under data/sides is a table of the land."""
        self.assertNotIn("data/sides/side_kinds.json", manifest.INPUTS)
        self.assertIn("side_kinds.json", manifest.OUTPUTS)
        self.assertFalse(os.path.exists(os.path.join(ROOT, "data", "sides", "side_kinds.json")))
        for rel in ("data/sides/barrier_words.json", "data/overlays/sides_hand.json"):    # what the stage reads, declared
            self.assertIn(rel, manifest.INPUTS)

    def test_a_generated_file_the_bake_does_not_read_is_no_input(self):
        for rel in GENERATED_NOT_READ:
            self.assertNotIn(rel, manifest.INPUTS)


class SettleHoldsNoBakedLand(unittest.TestCase):
    """settle_input.json (bake/steps/bake_facts.gd) is a stage-`read` input summed whole (bake/manifest.py ARGUMENT_INPUTS). A field
    taken from the land the previous bake shipped (layout.ground, GroundHeight; a space's level `land`, laid on it) made every bake
    after a land change start over from `read` (the `land` of 20,595 rooms no bake code read; 2026-12-04). Forbidden (ratchet 0)."""
    FACTS = "bake/steps/bake_facts.gd"
    FORBIDDEN = {
        "the shipped land's height (layout.ground)": re.compile(r"\.ground\b"),
        "a land height field": re.compile(r"\"land\""),
    }

    def test_the_settle_input_reads_no_baked_land(self):
        found = []
        for number, line in enumerate(_source(self.FACTS).splitlines(), 1):
            code = line.split("#", 1)[0]
            for why, pattern in self.FORBIDDEN.items():
                if pattern.search(code):
                    found.append("%s:%d %s" % (self.FACTS, number, why))
        self.assertEqual(found, [], "settle_input.json must hold nothing derived from a previous bake's output: bake/settle.py "
                         "computes the land itself (Settling.land_of_cell)")


if __name__ == "__main__":
    unittest.main()
