"""Every hand space entry of the shipped layers binds rooms (FIX.660), offline, without the map.

A space entry of a layer (the layers of docs/current/overlay-layers.md, MapOverlay.DEFAULTS, merged field by field in
their order) that is not turned down (`"state": "rejected"`) either lists its own rooms (`rooms`, or `rule`, as
SpaceSchema.hand_picks_rooms() reads it) or names a space found.json holds; otherwise the layout reads it as asking for
a rules' space by an id the rules no longer find and ignores it (SpaceRulesLoad.unheld_entries()), and the space the hand
asked for is not drawn. Farthing Lane's instance (2026-11-25) listed its rooms as `members`, the rules' word, and was so
ignored. `members` belongs to a rejection only (the rooms it turns down; OverlaySchema.space_error() refuses it
elsewhere). With the map, tools/place_by_hand.py check and tests/hand_lines_fresh_smoke.gd also fail an entry whose
`rooms` the map lacks (SpaceRulesLoad.unbound_entries()).

    python3 -m unittest tests.test_hand_spaces_bound
"""
import gzip
import json
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LAYERS_PAGE = ROOT / "docs" / "current" / "overlay-layers.md"
FOUND = "data/overlays/found.json"


def layer_paths():
    """The shipped layers, lowest first, as the generated page lists them."""
    return re.findall(r"^\| \d+ \| `([^`]+)` \|$", LAYERS_PAGE.read_text(), re.M)


def read(path):
    full = ROOT / path
    if not full.exists():
        return {}
    if path.endswith(".gz"):
        with gzip.open(full, "rt") as handle:
            return json.load(handle)
    return json.loads(full.read_text())


def merged_spaces(paths):
    """The space entries of `paths` (not found.json) merged field by field, a later layer over an earlier one."""
    spaces = {}
    for path in paths:
        if path == FOUND:
            continue
        section = read(path).get("spaces", {})
        for id, entry in (section.items() if isinstance(section, dict) else ()):
            if isinstance(entry, dict):
                spaces.setdefault(id, {}).update(entry)
    return spaces


def unbound(spaces, found_ids):
    """The ids of `spaces` that bind no rooms by what they say: not turned down, no `rooms` nor `rule`, and no space
    of found.json under their id (SpaceRulesLoad.unheld_entries() without the map)."""
    return sorted(id for id, entry in spaces.items()
                  if entry.get("state") != "rejected" and "rooms" not in entry and "rule" not in entry
                  and id not in found_ids)


def members_outside_rejections(paths):
    """(layer, id) of every entry that says `members` without being turned down in that same entry."""
    found = []
    for path in paths:
        if path == FOUND:
            continue
        section = read(path).get("spaces", {})
        for id, entry in (section.items() if isinstance(section, dict) else ()):
            if isinstance(entry, dict) and "members" in entry and entry.get("state") != "rejected":
                found.append((path, id))
    return found


class HandSpacesBound(unittest.TestCase):
    def test_the_rule_on_made_up_layers(self):
        spaces = {"space:own": {"rooms": ["mume:1"]}, "space:held": {"display": "instance"},
                  "space:gone": {"display": "instance", "members": ["mume:2"]}, "space:no": {"state": "rejected"},
                  "space:ruled": {"rule": "cave"}}
        self.assertEqual(unbound(spaces, {"space:held"}), ["space:gone"])

    def test_shipped_hand_spaces_bind_rooms(self):
        paths = layer_paths()
        self.assertIn("data/overlays/layout_hand.json", paths)
        found_ids = set(read(FOUND).get("spaces", {}))
        self.assertTrue(found_ids, "found.json holds spaces")
        self.assertEqual(unbound(merged_spaces(paths), found_ids), [],
                         "hand space entries that list no rooms and name no space found.json holds (the layout ignores "
                         "them): list their rooms as `rooms`, point them at the space that holds their rooms now, or "
                         "turn them down")

    def test_members_only_on_rejections(self):
        self.assertEqual(members_outside_rejections(layer_paths()), [],
                         "`members` lists the rooms a rejection turns down; a hand's own space lists them as `rooms`")


if __name__ == "__main__":
    unittest.main()
