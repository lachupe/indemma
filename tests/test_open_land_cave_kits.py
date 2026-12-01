"""No cave kit wall on the open world's land (FEAT.212 plan step 2; the user, 2026-11-25: "no kit walls in the open world", at 15279 Mountain Trail
by the Redhorn: "walls of kit all twisted on the western side"). No face of a room on the world grid has cave kit facts, whatever its roof
(KitFace.of()): its closed side is the land's own. A cave room the world held is a cave instance the shell draws (tools/world_caves_spec.py).

    python3 -m unittest tests.test_open_land_cave_kits
"""
import gzip
import json
import os
import re
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
EDGES = os.path.join(ROOT, "data", "world", "edges.json.gz")
SHELL = os.path.join(ROOT, "data", "world", "cave_shell.bin")


def falls():
    """The fall deathtraps' rooms of the map (the DEATHTRAP flag, bake/falls.py is_fall() on their words): the rooms one lands and dies in."""
    from bake import falls as falls_rules
    from bake.cave_shell import rooms as shell_rooms
    text = open(shell_rooms.default_map(), encoding="utf-8").read()
    out = set()
    for m in re.finditer(r'<room id="(\d+)"([^>]*)>(.*?)</room>', text, re.S):
        named = re.search(r'name="([^"]*)"', m.group(2))
        desc = re.search(r"<description>(.*?)</description>", m.group(3), re.S)
        if "DEATHTRAP" in m.group(3) and falls_rules.is_fall(named.group(1) if named else "", desc.group(1) if desc else ""):
            out.add(m.group(1))
    return out


class OpenLand(unittest.TestCase):
    def test_no_open_world_face_wears_the_cave_kit(self):
        with gzip.open(EDGES, "rt") as handle:
            table = json.load(handle)
        framed = {r for f in table["frames"].values() for r in f["rooms"]}
        found = []
        for e in table["edges"]:
            for k in ("a", "b"):
                face = e.get("kit_" + k)
                room = e.get(k)
                if isinstance(face, dict) and room and room not in framed and face.get("cause") == "cave":
                    found.append("%s %s" % (room, e.get("dir_" + k)))
        self.assertEqual(found, [], "a room of the world grid wears the cave kit on a side: %s" % ", ".join(found[:20]))


class Falls(unittest.TestCase):
    """The user, 2026-11-25: "I would make all DT bottom rooms undrawn": a fall's bottom room draws nothing, no wall on any side, no cave."""

    def test_a_fall_draws_no_wall_and_no_cave(self):
        fallen = falls()
        self.assertTrue(fallen, "no fall deathtrap found on the map: the rule reads nothing")
        with gzip.open(EDGES, "rt") as handle:
            table = json.load(handle)
        walled = sorted({e[k] for e in table["edges"] for k in ("a", "b") if e.get(k) in fallen and isinstance(e.get("kit_" + k), dict)}, key=int)
        self.assertEqual(walled, [], "a fall's bottom room has a kit wall: %s" % ", ".join(walled[:20]))
        if os.path.exists(SHELL):
            with open(SHELL, "rb") as handle:
                handle.read(4)                                  # packing.MAGIC (bake/cave_shell/step.py)
                size = int.from_bytes(handle.read(4), "little")
                header = json.loads(handle.read(size))
            shelled = sorted({r for f in header.get("frames", {}).values() for r in f.get("rooms", [])} & fallen, key=int)
            self.assertEqual(shelled, [], "the cave shell draws a fall's bottom room: %s" % ", ".join(shelled[:20]))

    def test_a_fall_with_no_deathtrap_flag_is_a_place(self):
        # The user, 2026-11-25: "some places are not DT flags, just high damage and you sometimes can enter the lower room and loot. Like
        # Ost-in-Edhil." The rule is the DEATHTRAP flag AND fall words: Pillared Enclave 13268, where one lands under Ost-in-Edhil's fall, is drawn.
        self.assertNotIn("13268", falls())


if __name__ == "__main__":
    unittest.main()
