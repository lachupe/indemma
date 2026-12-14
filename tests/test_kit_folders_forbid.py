"""No new reference into the Kenney and Quaternius kit folders (FEAT.399 step A; principle 1, ratchet to 0): the kits are
being retired (the user, 2026-11-28: "They do NOT look good in current game style ... We can likely retire the kits"), so
no code or data may start reading them again. tests/kit_folders_allowlist.json names every file that reads them now and
how many of its lines do; a file not on it fails, a file over its count fails. A lower count passes, and
`python3 tests/test_kit_folders_forbid.py --lower` writes the lower counts in (refused if one rose): the list only shrinks,
never grows (a rise only by the user's word).

  A kit folder   every folder data/asset-provenance.json imports from Kenney or Quaternius (a row's `imported`, a `*` in
                 it a wildcard), and the Quaternius animals kept as clip sources (EXTRA).
  A reference    a line holding `assets/<folder>` (res:// or plain), or a kit's own name in quotes where the code names
                 the kit by it (CaveRule's families, NatureKit's packs: NAMED).
  Looked at      the tracked files under src/, bake/, tools/, tests/, scenes/, data/ and project.godot; not the records
                 that only describe the files (provenance, the store record, the release set, the things database, the
                 generated animation inventory, the bake's outputs) and not this test and its list.

    python3 -m unittest tests.test_kit_folders_forbid
"""
# reads: world
import fnmatch
import json
import os
import re
import subprocess
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ALLOW = os.path.join(ROOT, "tests", "kit_folders_allowlist.json")
PROVENANCE = os.path.join(ROOT, "data", "asset-provenance.json")
AUTHORS = ("Kenney", "Quaternius")
# The seven Quaternius animals, clip sources of tools/blender/tripo_quadruped_retarget.py (FEAT.399): no provenance row
# imports this folder (the animals' row names the bodies' folder), so it is named here.
EXTRA = ("assets/animations/quaternius-animals",)
# Kit names the code uses bare, as quoted strings (tools/found_gd/rooms/cave_rule.gd FAMILIES, nature_kit.gd's "pack"); the
# kits named by an ordinary word (forest, castle, survival...) count only by their path.
NAMED = ("cavekit", "dungeonkit", "naturekit", "fantasytown", "megakit-rocks", "megakit-bushes", "quaternius-items",
         "quaternius-village", "quaternius-pirate-kit", "quaternius-animals")
SCANNED = ("src/", "bake/", "tools/", "tests/", "scenes/", "data/", "project.godot")
NOT_SCANNED = ("data/asset-provenance.json", "data/store.json", "data/render/model_stand_ins.json", "data/release/", "data/things/", "data/animations/",
               "data/world/", "tests/test_kit_folders_forbid.py", "tests/kit_folders_allowlist.json")
TEXT = (".gd", ".py", ".sh", ".json", ".txt", ".tscn", ".tres", ".gdshader", ".gdshaderinc", ".cfg", ".godot", ".md",
        ".csv", ".toml", ".yaml", ".yml")


def kit_folders():
    with open(PROVENANCE, encoding="utf-8") as handle:
        rows = json.load(handle)["packs"]
    folders = set(EXTRA)
    for row in rows:
        if row.get("author") in AUTHORS and row.get("imported"):
            folders.update(f.strip().rstrip("/") for f in str(row["imported"]).split(","))
    return sorted(folders)


def pattern(folders):
    paths = [re.escape(f).replace(r"\*", r"[\w.-]*") for f in folders]
    names = [re.escape(n) for n in NAMED]
    return re.compile(r"(?:%s)(?![\w.-])|[\"'](?:%s)[\"']" % ("|".join(paths), "|".join(names)))


def tracked():
    out = subprocess.run(["git", "-C", ROOT, "ls-files", "-z", "--", *SCANNED], capture_output=True, text=True, check=True).stdout
    return [p for p in out.split("\0") if p and p.endswith(TEXT) and not p.startswith(NOT_SCANNED)
            and os.path.isfile(os.path.join(ROOT, p))]


def counts():
    found = {}
    rx = pattern(kit_folders())
    for path in tracked():
        with open(os.path.join(ROOT, path), encoding="utf-8", errors="replace") as handle:
            n = sum(1 for line in handle if rx.search(line))
        if n:
            found[path] = n
    return found


def load():
    with open(ALLOW, encoding="utf-8") as handle:
        return json.load(handle)["files"]


def over(now, allowed):
    return [(p, n, allowed.get(p, 0)) for p, n in sorted(now.items()) if n > allowed.get(p, 0)]


class NoNewKitReference(unittest.TestCase):
    def test_the_kit_folders_are_folders_still(self):
        self.assertTrue(any(fnmatch.fnmatch("assets/cavekit", f) for f in kit_folders()), kit_folders())

    def test_no_file_reads_a_kit_folder_beyond_the_allow_list(self):
        rose = over(counts(), load())
        self.assertEqual(rose, [], "new references into the Kenney/Quaternius kit folders (file, lines, allowed): the kits "
                                   "are being retired (FEAT.399); draw our own model instead. Never raise the list.")


def lower():
    now = counts()
    allowed = load()
    rose = over(now, allowed)
    if rose:
        print("refused: a count rose:", rose)
        return 1
    new = {"_what": "tests/test_kit_folders_forbid.py (FEAT.399): per file, the lines that read a Kenney or Quaternius kit "
                    "folder; only shrinks (python3 tests/test_kit_folders_forbid.py --lower)",
           "files": {p: min(n, allowed.get(p, n)) for p, n in sorted(now.items())}}
    with open(ALLOW, "w", encoding="utf-8") as handle:
        json.dump(new, handle, indent=1)
        handle.write("\n")
    print("allow list: %d files, %d lines" % (len(new["files"]), sum(new["files"].values())))
    return 0


if __name__ == "__main__":
    if "--lower" in sys.argv:
        sys.exit(lower())
    unittest.main()
