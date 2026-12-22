"""One fact, one writer (FIX.800, ADR 0212): the registry docs/contracts/facts.json holds the tree (tools/facts.py).

A new copy of an owned fact, a stale `known` line, a mirror without its parity test, an owner that no longer exists or
a file that says it copies a rule and is no registered mirror is red. Rules any tree satisfies; no map state."""
import json
import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import facts  # noqa: E402


class TheTree(unittest.TestCase):
    def test_the_registry_holds_the_tree(self):
        self.assertEqual(facts.problems(ROOT), [])

    def test_terrain_classes_and_sky_have_no_outstanding_copies(self):
        registry = {row["id"]: row for row in facts.load(ROOT)["rows"]}
        for name in ("room.sky", "terrain.class"):
            self.assertTrue(registry[name]["forbid"])
            for rule in registry[name]["forbid"]:
                self.assertEqual(rule.get("known", []), [], name)

    def test_the_architecture_page_shows_the_registry(self):
        with open(os.path.join(ROOT, facts.MAP_PAGE), encoding="utf-8") as handle:
            text = handle.read()
        self.assertEqual(text, facts.page_with_table(text, facts.load(ROOT)),
                         "run tools/facts.py table --write")


def row(**fields):
    base = {"id": "grid.numbers", "sees": "a storey's height", "stage": "shared numbers", "owner": "src/grid.gd:LEVEL",
            "state": "settled", "ticket": "FIX.800", "readers": [], "mirrors": [], "forbid": [], "guards": [],
            "drawn_check": ""}
    base.update(fields)
    return base


class FactRegistry:
    def setUp(self):
        self.root = tempfile.mkdtemp(prefix="fact_owners_")
        self.addCleanup(shutil.rmtree, self.root)
        self.put("src/grid.gd", "const LEVEL: float = 4.6\n")
        self.put("bake/frame.py", "STOREY = 4.6  # Grid.LEVEL\n")
        self.put("bake/shared/keys.py", "def key_of(room):\n    return room\n")
        self.put("src/room_key.gd", "static func of(room):\n\treturn room\n")
        self.put("tests/test_keys.py", "")
        self.storey = {"pattern": r"^\s*(const\s+)?[A-Z_]*(STOREY|LEVEL)\b[^=\n]*=\s*4\.6\b", "allow": ["src/grid.gd"],
                       "known": ["bake/frame.py"], "removed_by": "FIX.800 step 4"}

    def put(self, rel, text):
        path = os.path.join(self.root, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w") as handle:
            handle.write(text)

    def registry(self, *rows, phrases=None):
        data = {"rows": list(rows), "unchecked_ceiling": len(rows)}
        if phrases:
            data["mirror_phrases"] = phrases
        return data


class Fixture(FactRegistry, unittest.TestCase):
    def test_the_copies_standing_today_are_green(self):
        self.assertEqual(facts.problems(self.root, self.registry(row(forbid=[self.storey]))), [])

    def test_a_new_copy_is_red_naming_the_owner(self):
        self.put("tools/census.py", "STOREY = 4.6\n")
        found = facts.problems(self.root, self.registry(row(forbid=[self.storey])))
        self.assertEqual(len(found), 1)
        self.assertIn("tools/census.py copies it", found[0])
        self.assertIn("src/grid.gd:LEVEL", found[0])

    def test_a_copy_in_the_native_sources_is_red_and_a_fetched_library_is_not_read(self):
        rule = dict(self.storey, pattern=r"\bLEVEL\w* = 4\.6\b", allow=[], known=[])
        registry = self.registry(row(forbid=[rule]))
        for fetched in ("native/godot-cpp/src/a.cpp", "native/build-core/a.h", "native/tracy/tracy-src/a.cpp"):
            self.put(fetched, "constexpr double LEVEL = 4.6;\n")
        self.assertEqual(facts.problems(self.root, registry), [])
        self.put("native/band_body/src/body.cpp", "constexpr double LEVEL = 4.6;\n")
        found = facts.problems(self.root, registry)
        self.assertEqual(len(found), 1)
        self.assertIn("native/band_body/src/body.cpp copies it", found[0])

    def test_a_known_copy_deleted_must_leave_the_list(self):
        self.put("bake/frame.py", "from bake.shared.grid import LEVEL_HEIGHT\n")
        found = facts.problems(self.root, self.registry(row(forbid=[self.storey])))
        self.assertEqual(found, ["grid.numbers: bake/frame.py is listed as a known copy but holds none any more: "
                                 "take it off `known`"])

    def test_a_mirror_needs_its_parity_test(self):
        mirror = {"file": "bake/shared/keys.py", "of": "src/room_key.gd", "parity": ""}
        found = facts.problems(self.root, self.registry(row(id="room.key", mirrors=[mirror])))
        self.assertTrue(any("has no parity test" in line for line in found))
        mirror["parity"] = "tests/test_keys.py"
        self.assertEqual(facts.problems(self.root, self.registry(row(id="room.key", mirrors=[mirror]))), [])

    def test_an_owner_renamed_away_is_red(self):
        found = facts.problems(self.root, self.registry(row(owner="src/room_key.gd:key_for")))
        self.assertEqual(len(found), 1)
        self.assertIn("names key_for, which the file no longer has", found[0])

    def test_a_planned_owner_only_on_an_open_row(self):
        self.assertEqual(len(facts.problems(self.root, self.registry(row(owner="planned: bake/side_pieces/support.py")))), 1)
        self.assertEqual(facts.problems(self.root, self.registry(row(owner="planned: bake/side_pieces/support.py", state="open"))), [])

    def test_a_file_that_says_it_copies_a_rule_is_registered_or_red(self):
        self.put("bake/street.py", "# the same rule as MaterialRule.street_floor()\n")
        phrases = {"pattern": r"same rule as [A-Z][A-Za-z]+\.", "known": []}
        found = facts.problems(self.root, self.registry(row(), phrases=phrases))
        self.assertEqual(len(found), 1)
        self.assertIn("bake/street.py says it copies a rule", found[0])

    def test_a_record_naming_a_committed_layer_that_is_gone_is_red(self):
        found = facts.problems(self.root, self.registry(row(record="data/overlays/gone.json.gz (a field)")))
        self.assertEqual(len(found), 1)
        self.assertIn("data/overlays/gone.json.gz does not exist", found[0])
        self.put("data/overlays/here.json", "{}")
        self.assertEqual(facts.problems(self.root, self.registry(row(record="data/overlays/here.json#rooms (a field)"))), [])

    def test_a_forbid_pattern_that_matches_no_line_counts_under_its_ceiling_and_its_sample_must_match(self):
        dead = dict(self.storey, pattern='int(row.get("storey") or 0) != 0', allow=[], known=[])
        data = self.registry(row(forbid=[dead]))
        data["unmatched_ceiling"] = 0
        self.assertTrue(any("over the ceiling 0" in line for line in facts.problems(self.root, data)))
        removed = 'if int(row.get("storey") or 0) != 0'
        data = self.registry(row(forbid=[dict(dead, sample=[removed])]))
        data["unmatched_ceiling"] = 0
        self.assertTrue(any("does not match its sample" in line for line in facts.problems(self.root, data)))
        data = self.registry(row(forbid=[dict(dead, pattern=r'get\("storey"\) or 0\) != 0', sample=[removed])]))
        data["unmatched_ceiling"] = 0
        self.assertEqual(facts.problems(self.root, data), [])

    def test_the_unchecked_ceiling_only_falls(self):
        data = self.registry(row(), row(id="room.key"))
        data["unchecked_ceiling"] = 1
        self.assertTrue(any("over the ceiling" in line for line in facts.problems(self.root, data)))


SEARCHED = {"bake/door.py": "if storey == 0:\n    draw(Door)\n", "bake/gate.py": "GATE = DOOR  # x\n", "src/lamp.gd": "\tvar lamp := 46\n",
            "tools/two.py": "alpha\nbeta\n"}
FOUND = {
    "Door|lamp": {"bake/door.py", "src/lamp.gd"},
    "(?:Door|GATE|absent)": {"bake/door.py", "bake/gate.py"},
    "(?i)door": {"bake/door.py", "bake/gate.py"},
    "(?i:door)": {"bake/door.py", "bake/gate.py"},
    "(?i:door)  # x": {"bake/gate.py"},
    r"(?<!\()\bDoor|DOOR(?!\))": {"bake/gate.py"},
    "(?=.*Door)draw|(?<=lamp )": {"bake/door.py", "src/lamp.gd"},
    "(?!.*DOOR)GATE|^if": {"bake/door.py"},
    r"alpha\s+beta|alpha\nbeta": set(),
    "(?m)^beta$": {"tools/two.py"},
    r"alpha$|\A\tvar": {"tools/two.py", "src/lamp.gd"},
    "(?:storey)?lamp": {"src/lamp.gd"},
    "(?:Door)*(lamp|)46": {"src/lamp.gd"},
    "(?:al){1,2}pha": {"tools/two.py"},
    "(?>GATE)|(Door)?draw": {"bake/door.py", "bake/gate.py"},
    "(?x) st or ey": {"bake/door.py"},
    "[Dd]oor": {"bake/door.py"},
    r"\d\d": {"src/lamp.gd"},
    r"[^\W\d_]{6}\b": {"bake/door.py"},
    "": set(SEARCHED),
}


class Search(FactRegistry, unittest.TestCase):
    """Tree.matches() skips a file that lacks a pattern's needed literals: never one with a matching line, whatever the pattern's form."""

    def setUp(self):
        super().setUp()
        shutil.rmtree(self.root)
        for rel, text in SEARCHED.items():
            self.put(rel, text)

    def test_every_form_of_pattern_finds_its_files(self):
        tree = facts.Tree(self.root)
        self.assertEqual({pattern: tree.matches(pattern) for pattern in FOUND}, FOUND)

    def test_paths_narrow_the_files(self):
        self.assertEqual(facts.Tree(self.root).matches("Door|lamp", ["src/*.gd"]), {"src/lamp.gd"})

    def test_a_pattern_without_a_certain_literal_is_searched_everywhere(self):
        for pattern in ("(?i)door", "(?i:door)", r"\d\d", "", "(?:storey)?", "Door|", "(?!Door)", "(?<!Door)x*"):
            self.assertEqual(facts.needed_literals(pattern), (), pattern)


DIFF_ONE_SIDE = """diff --git a/bake/shared/keys.py b/bake/shared/keys.py
--- a/bake/shared/keys.py
+++ b/bake/shared/keys.py
@@ -2 +2 @@
-    return room
+    return room.strip()
"""

DIFF_COPY_PATCHED = """diff --git a/bake/frame.py b/bake/frame.py
--- a/bake/frame.py
+++ b/bake/frame.py
@@ -1 +1 @@
-STOREY = 4.5  # Grid.LEVEL
+STOREY = 4.6  # Grid.LEVEL
"""


class Handover(FactRegistry, unittest.TestCase):
    def setUp(self):
        super().setUp()
        self.data = self.registry(
            row(id="room.key", mirrors=[{"file": "bake/shared/keys.py", "of": "src/room_key.gd", "parity": "tests/test_keys.py"}]),
            row(forbid=[self.storey]))

    def test_one_side_of_a_mirror_changed_alone_is_refused(self):
        found = facts.refusals(self.data, DIFF_ONE_SIDE, "Keys: strip\n", self.root)
        self.assertEqual(len(found), 1)
        self.assertIn("bake/shared/keys.py changed and src/room_key.gd did not", found[0])

    def test_a_mirror_checked_line_lets_it_through(self):
        self.assertEqual(facts.refusals(self.data, DIFF_ONE_SIDE,
                                        "Keys: strip\n\nMirror-checked: room.key: a log line only\n", self.root), [])

    def test_a_known_copy_patched_is_refused_naming_the_owner(self):
        found = facts.refusals(self.data, DIFF_COPY_PATCHED, "frame: storey\n", self.root)
        self.assertEqual(len(found), 1)
        self.assertIn("the owner is src/grid.gd:LEVEL", found[0])

    def test_a_duplicate_touched_line_lets_it_through(self):
        self.assertEqual(facts.refusals(self.data, DIFF_COPY_PATCHED,
                                        "x\n\nDuplicate-touched: grid.numbers: step 4 deletes it next\n", self.root), [])

    def test_a_known_copy_deleted_is_no_refusal(self):
        self.put("bake/frame.py", "from bake.shared.grid import LEVEL_HEIGHT\n")
        deleted = DIFF_COPY_PATCHED.replace("+STOREY = 4.6  # Grid.LEVEL", "+from bake.shared.grid import LEVEL_HEIGHT")
        self.assertEqual(facts.refusals(self.data, deleted, "frame: import the storey\n", self.root), [])

    def test_a_known_file_changed_elsewhere_is_no_refusal(self):
        other = DIFF_COPY_PATCHED.replace("-STOREY = 4.5  # Grid.LEVEL\n+STOREY = 4.6  # Grid.LEVEL", "+def unrelated():")
        self.assertEqual(facts.refusals(self.data, other, "x\n", self.root), [])


class Registry(unittest.TestCase):
    def test_the_registry_is_json_with_rows(self):
        with open(os.path.join(ROOT, facts.REGISTRY), encoding="utf-8") as handle:
            self.assertTrue(json.load(handle)["rows"])


if __name__ == "__main__":
    unittest.main()


class HandModels(unittest.TestCase):
    """FIX.797 step 3b and H1 (ADR 0232): the hand layer holds the user's choices only. A model line a rule wrote beat the one chooser as "hand"
    (farm 648 S, lodge 580 S, shelter 2840 N): every line that names a model says who chose it from a closed list (place_by_hand.who_chose():
    `by`, a MAPEDIT or FIX id, the user's words; a rule's words never), only the hand tools write the layer (others through
    place_by_hand.write_layer(), the one path), and only tools/house_waves.py writes the house census, where a rule's model lives."""
    WRITERS = {"tools/place_by_hand.py", "tools/hand_move.py", "tools/geo_tool.gd", "tools/mapedit_batch.py"}
    CENSUS_WRITERS = {"tools/house_waves.py"}

    def test_every_model_line_says_who_chose_it(self):
        sys.path.insert(0, os.path.join(ROOT, "tools"))
        import place_by_hand
        with open(os.path.join(ROOT, "data", "overlays", "layout_hand.json"), encoding="utf-8") as handle:
            layer = json.load(handle)
        self.assertEqual(place_by_hand.unsaid_models(layer), [],
                         "a hand line names a model and not who chose it from the closed list (a MAPEDIT or FIX id, the user's words, `by`); "
                         "a rule's model goes in data/overlays/house_census.json (tools/house_waves.py write_census())")

    def test_no_hand_line_holds_a_rules_field(self):
        sys.path.insert(0, os.path.join(ROOT, "tools"))
        import place_by_hand
        with open(os.path.join(ROOT, "data", "overlays", "layout_hand.json"), encoding="utf-8") as handle:
            layer = json.load(handle)
        self.assertEqual(place_by_hand.rule_fields(layer), [],
                         "a hand line holds a field only a rule writes (a building's house_in_place); it goes in data/overlays/house_census.json "
                         "(tools/house_waves.py write_census(), ADR 0416)")

    def scan(self, names, writers):
        import re
        writes = re.compile(r"""\bopen\(.*["'](?:w|a|r\+|x)b?["']|FileAccess\.open\(.*WRITE|write_text\(""")
        found = []
        for base, _dirs, files in os.walk(os.path.join(ROOT, "tools")):
            for name in files:
                if not name.endswith((".py", ".gd")):
                    continue
                path = os.path.join(base, name)
                rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
                if rel in writers:
                    continue
                with open(path, encoding="utf-8", errors="replace") as handle:
                    for number, line in enumerate(handle, 1):
                        if names.search(line) and writes.search(line):
                            found.append("%s:%d: %s" % (rel, number, line.strip()[:90]))
        return found

    def test_only_house_waves_writes_the_census(self):
        import re
        found = self.scan(re.compile(r"house_census|\bCENSUS\b"), self.CENSUS_WRITERS)
        self.assertEqual(found, [], "only tools/house_waves.py writes data/overlays/house_census.json; call house_waves.write_census()")

    def test_only_the_hand_tools_write_the_layer(self):
        import re
        found = self.scan(re.compile(r"layout_hand|\bhand\.LAYER\b"), self.WRITERS)
        self.assertEqual(found, [], "only %s write data/overlays/layout_hand.json; call place_by_hand.write_layer()" % sorted(self.WRITERS))
