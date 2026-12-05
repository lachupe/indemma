"""The bake decides, the game draws (the user, 2026-12-05: "it is NOT HAPPENING IN TWO PLACES"; "keep decision making in bake,
completelly separated from the runtime code. And keep the pretty drawin code in runtime"). Five rules over the word graph the bake's
code keys use (bake/manifest.py gd_files()): no script of src/runtime reaches a script under bake/; no Godot step of the bake reaches a
script of src/runtime; no script of src/shared names a class defined under bake/; the layout pass (LayoutPipeline
and its rules) is defined under bake/ and no script of src/runtime reaches it, the game reads the baked layout (decision 4). Ratchet 0,
no allowlist."""
from __future__ import annotations

import json
import os
import re
import unittest

from bake import manifest

ROOT = manifest.PROJECT
DECIDERS = ("MapPresentation", "RoomSky", "SkyRule", "Settlements", "MaterialRule", "MapBuildings", "WaterRooms", "RoomWays", "KitFace")
RATCHET = os.path.join(ROOT, "tests", "room_facts_ratchet.json")
LAYOUT_PASS = ("LayoutPipeline", "LayoutSpaces", "SpaceRules", "SpaceRulesLoad", "SpaceRulesMap", "SpaceRulesFrames", "SpaceRulesFinds",
               "SpaceElevation", "RulesHash")


def _scripts(folder):
    out = []
    for base, dirs, files in os.walk(os.path.join(ROOT, folder)):
        dirs.sort()
        out += [os.path.relpath(os.path.join(base, name), ROOT).replace(os.sep, "/") for name in sorted(files) if name.endswith(".gd")]
    return out


def _named(rel, classes):
    with open(os.path.join(ROOT, rel), encoding="utf-8", errors="replace") as handle:
        text = handle.read()
    code = manifest._gd_strip(text, False)
    found = {classes[word] for word in set(re.findall(r"\b[A-Za-z_]\w+\b", code)) if word in classes}
    found |= set(manifest._GD_LOAD.findall(manifest._gd_strip(text, True)))
    found |= set(manifest._GD_EXTENDS.findall(manifest._gd_strip(text, True)))
    return {path for path in found if path.endswith(".gd") and path != rel}


def reach(entries, classes, stop=()):
    """{script: the script that named it first} from `entries`, not going past a script under `stop`."""
    parent = {rel: None for rel in entries}
    stack = list(entries)
    while stack:
        rel = stack.pop()
        if rel.startswith(stop) or not os.path.isfile(os.path.join(ROOT, rel)):
            continue
        for named in sorted(_named(rel, classes)):
            if named not in parent:
                parent[named] = rel
                stack.append(named)
    return parent


def chain(parent, rel):
    out = [rel]
    while parent.get(out[-1]) is not None:
        out.append(parent[out[-1]])
    return " <- ".join(out)


def decider_calls():
    """{"Class.member": count} of the runtime's references to the deciders' members, comments left out."""
    found = {}
    pattern = re.compile(r"\b(%s)\.([A-Za-z_]\w*)" % "|".join(DECIDERS))
    for rel in _scripts("src/runtime"):
        with open(os.path.join(ROOT, rel), encoding="utf-8", errors="replace") as handle:
            code = manifest._gd_strip(handle.read(), False)
        for match in pattern.finditer(code):
            name = "%s.%s" % match.groups()
            found[name] = found.get(name, 0) + 1
    return found


class BakeRuntimeSeparate(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.classes = manifest._gd_classes(ROOT)

    def test_the_game_reaches_no_bake_script(self):
        parent = reach(_scripts("src/runtime"), self.classes, stop=("bake/",))
        crossing = sorted(rel for rel in parent if rel.startswith("bake/"))
        self.assertEqual([], [chain(parent, rel) for rel in crossing])

    def test_the_bake_reaches_no_runtime_script(self):
        entries = sorted({rel for scripts in manifest.GODOT_CODE.values() for rel in scripts if rel.endswith(".gd")})
        entries += [rel for rel in _scripts("bake") if rel not in entries]
        parent = reach(entries, self.classes, stop=("src/runtime/",))
        crossing = sorted(rel for rel in parent if rel.startswith("src/runtime/"))
        self.assertEqual([], [chain(parent, rel) for rel in crossing])

    def test_the_layout_pass_is_the_bakes(self):
        self.assertEqual([], ["%s: %s" % (name, self.classes.get(name)) for name in LAYOUT_PASS
                              if not str(self.classes.get(name, "")).startswith("bake/")])

    def test_the_game_lays_nothing_out(self):
        parent = reach(_scripts("src/runtime"), self.classes)
        passes = {self.classes[name] for name in LAYOUT_PASS if name in self.classes}
        self.assertEqual([], [chain(parent, rel) for rel in sorted(passes & set(parent))])

    def test_shared_names_no_bake_class(self):
        bake = {name for name, rel in self.classes.items() if rel.startswith("bake/")}
        found = []
        for rel in _scripts("src/shared"):
            with open(os.path.join(ROOT, rel), encoding="utf-8", errors="replace") as handle:
                code = manifest._gd_strip(handle.read(), False)
            words = sorted(set(re.findall(r"\b[A-Za-z_]\w+\b", code)) & bake)
            found += ["%s names %s" % (rel, word) for word in words]
        self.assertEqual([], found)

    def test_the_game_asks_no_decider_more_than_the_ratchet(self):
        with open(RATCHET, encoding="utf-8") as handle:
            ceiling = json.load(handle)
        over = ["%s: %d calls, ratchet %d" % (name, count, ceiling.get(name, 0))
                for name, count in sorted(decider_calls().items()) if count > ceiling.get(name, 0)]
        self.assertEqual([], over)


if __name__ == "__main__":
    unittest.main()
