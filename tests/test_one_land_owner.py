"""One land owner (FEAT.226; Fable terrain rules 2026-11-12, section 2): the bake decides what land a room is in one place and every
stage only reads it. This lint forbids the old ways coming back across bake/ and the land compiler (tools/land_*.py):

  - GONE: the names of the deleted deciders and vetoes (the hill-country window, the name-regex landforms, the flat-land rock veto,
    the switched-off hill holds) appear nowhere, a comment included;
  - one STEP_MAX: no module but bake/shared/grid.py writes a walked-step threshold as a number (import grid.STEP_MAX);
  - one lexicon: no new module keeps a regex alternation of hill words (read bake/shared/lexicon.py, data/vocab/landform_words.json);
    the modules that still do are KNOWN and the list may only shrink;
  - bake.json carries no hill decider of its own (name_lift, landforms, landform_beside, landform_hold, a HILLS terrain lift).

    python3 -m unittest tests.test_one_land_owner
"""
# reads: world
import ast
import glob
import json
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
GONE = ("rock_stands", "read_land", "hill_country", "hill_rooms_window", "hill_holds", "hold_up", "check_holds", "hold_capped",
        "landform_hold", "name_lift", "name_lexicon", "form_of", "landform_lift")
STEP_NAMES = ("STEP_MAX", "LAND_STEP", "FACE_DROP", "FACE_LEAST", "SHEER", "CLOSED_BANK", "CLIFF_STEP")
STEP_HOME = "bake/shared/grid.py"
HILL_ALTERNATION = re.compile(r"(?:^|[|(:])\s*(?:hills?|hillside|hilltop|hillocks?|knolls?|downs|ridges?)(?:\?|s\?)?\s*(?:[|)]|$)")
# modules that keep a private hill-word regex today (FEAT.226 step 1 left them): each moves to the lexicon and leaves this list
KNOWN = {"bake/planes/instance_rules.py", "bake/planes/planes_faces.py", "bake/side_pieces/side_compose.py", "bake/side_plan/side_facts.py"}
RECIPE_GONE = ("name_lift", "landforms", "landform_beside", "landform_hold")


def sources():
    paths = glob.glob(os.path.join(ROOT, "bake", "**", "*.py"), recursive=True) + glob.glob(os.path.join(ROOT, "tools", "land_*.py"))
    for path in sorted(paths):
        with open(path, encoding="utf-8") as handle:
            yield os.path.relpath(path, ROOT).replace(os.sep, "/"), handle.read()


def step_copies(path, text):
    out = []
    for node in ast.walk(ast.parse(text)):
        if isinstance(node, ast.Assign) and isinstance(node.value, ast.Constant) and isinstance(node.value.value, (int, float)):
            out += ["%s:%d %s" % (path, node.lineno, t.id) for t in node.targets if isinstance(t, ast.Name) and t.id in STEP_NAMES]
    return out


def hill_lists(text):
    return [n.lineno for n in ast.walk(ast.parse(text))
            if isinstance(n, ast.Constant) and isinstance(n.value, str) and "|" in n.value and HILL_ALTERNATION.search(n.value)]


class OneLandOwner(unittest.TestCase):
    def test_deleted_deciders_stay_deleted(self):
        found = ["%s: %s" % (path, name) for path, text in sources() for name in GONE if re.search(r"\b%s\b" % name, text)]
        self.assertEqual(found, [])

    def test_one_step_max(self):
        found = [hit for path, text in sources() if path != STEP_HOME for hit in step_copies(path, text)]
        self.assertEqual(found, [])

    def test_no_new_hill_word_list(self):
        found = {path for path, text in sources() if hill_lists(text)}
        self.assertEqual(sorted(found - KNOWN), [], "read bake/shared/lexicon.py instead")

    def test_recipe_has_no_hill_decider(self):
        with open(os.path.join(ROOT, "data", "world", "bake.json"), encoding="utf-8") as handle:
            heights = json.load(handle)["heights"]
        self.assertEqual([k for k in RECIPE_GONE if k in heights], [])
        self.assertNotIn("HILLS", heights.get("terrain_lift") or {})

    def test_the_lint_sees_a_copy(self):
        self.assertEqual(step_copies("x.py", "LAND_STEP = 2.4\nOK = 2.4\n"), ["x.py:1 LAND_STEP"])
        self.assertEqual(hill_lists('X = r"\\b(hills?|downs)\\b"\nY = "a hill"\n'), [1])


if __name__ == "__main__":
    unittest.main()
