"""The overlay's room keys in Python, held to the fixture the client and MMapper share (ARCH.12).

tests/fixtures/room_keys.json is made-up rooms with every exit shape the fingerprint reads and the keys and own fingerprints
expected of them. This checks bake/keys.py (what the bake keys rooms by) against it; tests/overlay_keys_smoke.gd checks
RoomKey and MapCatalogue, and MMapper's TestMapStorage RoomFingerprint.cpp.

    python3 -m unittest tests.test_room_keys
"""
from __future__ import annotations

import hashlib
import json
import os
import sys
import unittest

TOOLS = os.path.join(os.path.dirname(__file__), "..", "tools")
sys.path.insert(0, os.path.dirname(TOOLS))

from bake import keys

FIXTURE = os.path.join(os.path.dirname(__file__), "fixtures", "room_keys.json")


def read_fixture():
    with open(FIXTURE, encoding="utf-8") as handle:
        return json.load(handle)


def as_map(rooms):
    """The fixture's rooms as tools/pandora_survey.load_mmapper() makes them: exits by one letter, flags as a set."""
    mm = {}
    for room in rooms:
        mm[room["id"]] = dict(
            name=room["name"], desc=room["description"], terrain=room["terrain"], server=room["server"],
            exs={d[0]: e["to"] for d, e in room["exits"].items()},
            xf={d[0]: set(e["flags"]) for d, e in room["exits"].items()})
    return mm


class RoomKeys(unittest.TestCase):
    def setUp(self):
        self.fixture = read_fixture()
        self.mm = as_map(self.fixture["rooms"])

    def test_keys_are_the_fixtures(self):
        got = keys.overlay_keys(self.mm, self.fixture["source_hash"])
        self.assertEqual({room["id"]: room["key"] for room in self.fixture["rooms"]}, got)
        self.assertEqual(keys.overlay_keys(self.mm), got, "the file's hash keys nothing (FIX.915)")

    def test_the_fallback_matcher_is_the_fixtures(self):
        # FIX.915: `fp:` is no key a file is written with, only the matcher that reads one an older file holds.
        self.assertEqual({room["id"]: room["match"] for room in self.fixture["rooms"] if room["match"]}, keys.fingerprint_keys(self.mm))
        resolve = keys.resolver(self.mm, {})
        for room in self.fixture["rooms"]:
            self.assertEqual(resolve(room["key"]), room["id"], room["key"])
            if room["match"]:
                self.assertEqual(resolve(room["match"]), room["id"], room["match"])

    def test_own_fingerprints_are_the_fixtures(self):
        for room in self.fixture["rooms"]:
            digest = hashlib.sha256(keys.fingerprint_text(self.mm, room["id"]).encode("utf-8")).hexdigest()[:12]
            self.assertEqual(room["fingerprint"], digest, room["name"])

    def test_the_fixture_holds_each_kind_of_key(self):
        kinds = {room["key"].split(":")[0] for room in self.fixture["rooms"]}
        self.assertEqual({"mume", "mm"}, kinds)

    def test_an_exit_the_fingerprint_does_not_see(self):
        # NO_EXIT, and an exit to no room, stay out of the letters or leave the target's name empty.
        text = keys.fingerprint_text(self.mm, 3)
        self.assertEqual("East End\nThe street ends in a field.\n\nROAD\nW\nOld Oak", text)
        # An exit to several rooms names the lowest; one to none has an empty name; NO_EXIT (south) is no letter.
        self.assertEqual("The Fork\nSmoke & ash, <b>soot</b> and \"quotes\" hang here.\n\nFOREST\nE,N,W\nFork Arm\nFork Arm\n",
                         keys.fingerprint_text(self.mm, 5))

    def test_pandora_match_still_names_them(self):
        from bake import pandora_match
        self.assertIs(keys.overlay_keys, pandora_match.overlay_keys)
        self.assertIs(keys.fingerprint_text, pandora_match.fingerprint_text)
        self.assertIs(keys.file_hash, pandora_match.file_hash)


if __name__ == "__main__":
    unittest.main()
