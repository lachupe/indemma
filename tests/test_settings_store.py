"""One settings store (facts row settings.store; Fable's UI plan 2026-12-03, owner 4 and step 0). The user: "Make sure
whatever we come up with is centralized, configurable and easy to change later."

Settings (src/runtime/app/settings.gd) alone knows where a setting is kept and when it is written. The forbid ratchet,
whose ceilings only fall (a rise needs the user's word):

  - the user file's name, `map-loader.json`, outside the store, in bake/, tools/, src/ and tests/ alike (18 files named
    it before the store; 0 since);
  - `IoQueue.replace(` of a settings file (the user file, a profile.json) outside the store and ProfileStore (1 before; 0);
  - a profile's `prefs` written by hand (set_field/set_field_now/put_field of "prefs", or `["prefs"] =`) outside the store
    and ProfileStore: the copies standing are listed as the row's `known`, never more than CEILING.

What each section keeps, its defaults and an old file's loading are tests/settings_sections_smoke.gd's.

    python3 -m unittest tests.test_settings_store
"""
import json
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STORE = "src/runtime/app/settings.gd"
FACTS = "docs/contracts/facts.json"
# The ceiling of each forbid (by its index in the row): known copies may only fall below it.
CEILING = {0: 0, 1: 0, 2: 2}
# Where each forbid looks: the file's name nowhere, tests included; the writes in what runs (a test builds prefs as data).
SCANNED = {0: ("bake", "tools", "src", "tests"), 1: ("bake", "tools", "src"), 2: ("bake", "tools", "src")}


def row():
    with open(os.path.join(ROOT, FACTS), encoding="utf-8") as handle:
        rows = json.load(handle)["rows"]
    found = [r for r in rows if r["id"] == "settings.store"]
    return found[0] if found else None


def sources(tops):
    for top in tops:
        for base, _dirs, files in os.walk(os.path.join(ROOT, top)):
            for name in files:
                if name.endswith((".gd", ".py", ".sh")):
                    yield os.path.relpath(os.path.join(base, name), ROOT).replace(os.sep, "/")


def files_matching(pattern, allow, tops):
    regex = re.compile(pattern)
    out = set()
    for rel in sources(tops):
        if rel in allow or rel == "tests/test_settings_store.py":
            continue
        with open(os.path.join(ROOT, rel), encoding="utf-8", errors="replace") as handle:
            if any(regex.search(line) for line in handle):
                out.add(rel)
    return out


class OneSettingsStore(unittest.TestCase):
    def test_the_row_names_the_store(self):
        fact = row()
        self.assertIsNotNone(fact, "docs/contracts/facts.json has the row settings.store")
        self.assertEqual(fact["owner"].split(":")[0], STORE)
        self.assertTrue(fact["drawn_check"], "the row carries its drawn_check")
        self.assertEqual(len(fact["forbid"]), len(CEILING), "one ceiling per forbid")

    def test_ratchet_only_falls(self):
        for index, forbid in enumerate(row()["forbid"]):
            known = set(forbid.get("known", []))
            self.assertLessEqual(len(known), CEILING[index],
                                 "/%s/: the known copies rose above the ceiling %d (only the user's word raises it)"
                                 % (forbid["pattern"], CEILING[index]))
            found = files_matching(forbid["pattern"], set(forbid.get("allow", [])), SCANNED[index])
            self.assertEqual(sorted(found - known), [],
                             "/%s/ outside the store: use Settings (a section, Settings.USER_FILE, read_user_file())"
                             % forbid["pattern"])
            self.assertEqual(sorted(known - found), [],
                             "/%s/: listed as known but gone: take it off `known` and lower CEILING" % forbid["pattern"])

    def test_the_store_names_the_file_once(self):
        with open(os.path.join(ROOT, STORE), encoding="utf-8") as handle:
            text = handle.read()
        self.assertEqual(len(re.findall(r'"user://map-loader\.json"', text)), 1, "one constant, USER_FILE")


if __name__ == "__main__":
    unittest.main()
