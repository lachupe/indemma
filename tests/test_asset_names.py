"""tools/asset_names.py resolves the three spellings of a model name (piece key, res:// path, thing id), on temporary fixtures only.

    python3 -m unittest tests.test_asset_names
"""
import io
import json
import os
import shutil
import sys
import tempfile
import unittest
from contextlib import redirect_stdout

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import asset_names as a  # noqa: E402


GEM = {"socket": "land", "gem": "room_model", "rooms": {"mume:1": "on"}, "cells": [1, 1], "turn": 0, "base": "sunk", "share": "auto", "reason": "r", "author": "t", "made": "2026-01-01"}


def put(root, rel, body):
    path = os.path.join(root, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as handle:
        handle.write(body if isinstance(body, str) else json.dumps(body))


class Resolve(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp()
        put(self.root, "data/props/imported_pieces.json", {"pieces": {"icons_hut": {"path": "res://assets/props/p/Icons_Hut.glb"}, "lone_piece": {"path": "res://assets/props/p/Lone_Piece.glb"}}})
        put(self.root, "data/things/building/real.json", {"id": "building:real", "status": "installed"})
        put(self.root, "data/things/module/done.json", {"id": "module:done", "status": "installed"})
        put(self.root, "data/overlays/layout_hand.json", {"spaces": {"s": {"model": "res://assets/props/p/Icons_Hut.glb", "portals": {"k": {"model": "res://assets/town/x/Big.glb"}}}}})
        put(self.root, "data/overlays/gems_hand.json", {"gems": [dict(GEM, id="gem.a", model="building:real", piece="icons_hut", parts=[{"piece": "ghost_piece"}]),
                                                                dict(GEM, id="gem.b", model="building:ghost", piece="icons_hut")]})
        put(self.root, "data/props/rules.json", {"kinds": {"k": {"pieces": [{"piece": "icons_hut", "any": ["icons_hut", "nowhere_key"]}]}}})
        put(self.root, "docs/current/room-kinds.md", "a `icons_hut` and `icons_missing` and `side_kinds`\n")
        put(self.root, "docs/model-requests.md", "| Thing id | For | T | I | Status |\n|---|---|---|---|---|\n"
            "| `module:done` | x | t | P1 | requested |\n| `module:done` | x | t | P1 | installed |\n| `prop:wish` | x | t | P1 | requested |\n")
        self.names = a.hand_names(self.root, a.load(os.path.join(self.root, "data/props/imported_pieces.json"))["pieces"], set())

    def tearDown(self):
        shutil.rmtree(self.root)

    def test_paths_resolve_to_pieces_or_are_no_piece(self):
        info = self.names["layout_hand.json res:// paths"]
        self.assertEqual(info["unresolved"], ["res://assets/town/x/Big.glb"])

    def test_piece_keys_and_thing_ids(self):
        self.assertEqual(self.names["gems_hand.json piece keys"]["unresolved"], ["ghost_piece"])
        self.assertEqual(self.names["gems_hand.json building: ids"]["unresolved"], ["building:ghost"])
        self.assertEqual(self.names["rules.json piece names"]["unresolved"], ["nowhere_key"])

    def test_room_kinds_only_piece_like_tokens(self):
        self.assertEqual(self.names["room-kinds.md piece-like keys"]["unresolved"], ["icons_missing"])

    def test_requests(self):
        self.assertEqual(a.request_findings(self.root), (["module:done"], ["module:done"], 3))

    def test_named_nowhere_ignores_the_piece_lists(self):
        pieces = a.load(os.path.join(self.root, "data/props/imported_pieces.json"))["pieces"]
        self.assertEqual(a.named_nowhere(self.root, pieces), ["lone_piece"])

    def test_the_report_exits_zero(self):
        with redirect_stdout(io.StringIO()):
            self.assertEqual(a.main([], root=self.root), 0)


if __name__ == "__main__":
    unittest.main()
