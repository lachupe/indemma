"""FIX.1682: the wall that closes a hidden gem leaf's opening is measured into the cut data (tools/gem_panel.py) and carried by the bake's leaves:
  - every swinging leaf a gem row hangs on an exit the baked ways hide (secret and covered) has a `panel` and its patch in data/props/gem_panels.json;
  - no panel stands where no gem row hides the exit (the gate the user asked for, a sliding block);
  - the patch lies in its cover and the data is what the measure gives now (stale data goes red);
  - the bake carries the panel with the leaf (socket_bed.leaves_of() and part_leaves()).

    python3 -m unittest tests.test_gem_panel
"""
import base64
import json
import os
import sys
import unittest

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))

import gem_panel  # noqa: E402

from bake.sockets import socket_bed  # noqa: E402

PANEL = {"axis": "z", "sign": 1, "plane": 1.0, "rect": [0.0, 1.0, 0.0, 2.0], "from": [1.0, 2.0], "ramp": 0.0, "front": 0.0, "key": "k"}
OPENING = {"kind": "from_wall", "nodes": [{"node": "leaf_x", "opening": "leaf_x", "hinge": [0, 0, 0], "turn": -80.0}], "panel": PANEL}


def registry():
    with open(os.path.join(ROOT, "data", "props", "imported_pieces.json"), encoding="utf-8") as handle:
        return json.load(handle)["pieces"]


def decode(entry, name, width):
    return np.frombuffer(base64.b64decode(entry[name]), dtype="<f4").reshape(-1, width)


class PanelData(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.pieces = registry()
        cls.leaves = gem_panel.gem_leaves_of_rows(cls.pieces)
        cls.hidden = gem_panel.concealed()
        with open(gem_panel.SIDECAR, encoding="utf-8") as handle:
            cls.sidecar = json.load(handle)

    def test_every_covered_secret_gem_leaf_has_its_panel(self):
        seen = 0
        for leaf, name, key in self.leaves:
            if (leaf["room"], leaf["direction"]) not in self.hidden or not gem_panel.swinging(self.pieces[name]["gem"]["leaves"]["openings"][key]):
                continue
            self.assertIsInstance(leaf.get("panel"), dict, "%s %s on %s %s has no panel" % (name, key, leaf["room"], leaf["direction"]))
            self.assertIn(leaf["panel"]["key"], self.sidecar)
            seen += 1
        self.assertGreaterEqual(seen, 2)

    def test_no_panel_where_no_gem_row_hides_the_exit(self):
        used = gem_panel.hidden_openings(self.pieces)
        for name, piece in self.pieces.items():
            for key, opening in ((piece.get("gem") or {}).get("leaves") or {}).get("openings", {}).items():
                if (name, key) not in used:
                    self.assertNotIn("panel", opening, "%s %s has panel data nothing uses" % (name, key))
        for key in self.sidecar:
            name, _sep, exit_key = key.partition(" ")
            self.assertIn((name, exit_key), used)

    def test_the_patch_lies_in_its_cover_and_has_faces(self):
        for key, entry in self.sidecar.items():
            name, _sep, exit_key = key.partition(" ")
            panel = self.pieces[name]["gem"]["leaves"]["openings"][exit_key]["panel"]
            pos = decode(entry, "pos", 3)
            self.assertEqual(len(pos), entry["n"])
            self.assertEqual(len(decode(entry, "nrm", 3)), entry["n"])
            self.assertEqual(len(decode(entry, "uv", 2)), entry["n"])
            shift = panel["shift"]
            lateral = pos[:, 0 if panel["axis"] == "z" else 2] - shift[0 if panel["axis"] == "z" else 2]
            lo, hi, bottom, top = panel["rect"]
            ramp = panel["ramp"]
            self.assertGreaterEqual(float(lateral.min()), lo - ramp - 1e-3, key)
            self.assertLessEqual(float(lateral.max()), hi + ramp + 1e-3, key)
            self.assertGreaterEqual(float(pos[:, 1].min()) - shift[1], bottom - 1e-3, key)
            self.assertLessEqual(float(pos[:, 1].max()) - shift[1], top + ramp + 1e-3, key)
            self.assertGreater(float(lateral.max() - lateral.min()), (hi - lo) * 0.98, "%s: the patch spans the cover" % key)

    def test_every_triangle_faces_the_way_its_normals_do_in_godots_winding(self):
        for key, entry in self.sidecar.items():
            pos = decode(entry, "pos", 3).reshape(-1, 3, 3)
            nrm = decode(entry, "nrm", 3).reshape(-1, 3, 3).sum(axis=1)
            face = np.cross(pos[:, 2] - pos[:, 0], pos[:, 1] - pos[:, 0])
            facing = (face * nrm).sum(axis=1)
            self.assertGreater(float((facing > 0).mean()), 0.9, "%s: clockwise triangles face along their normals" % key)

    def test_the_data_is_what_the_measure_gives_now(self):
        for key, entry in self.sidecar.items():
            name, _sep, exit_key = key.partition(" ")
            piece = self.pieces[name]
            opening = piece["gem"]["leaves"]["openings"][exit_key]
            path = os.path.join(ROOT, piece["path"].replace("res://", ""))
            got, arrays, why = gem_panel.measure(path, [n["node"] for n in opening["nodes"]], bool(piece.get("centre")))
            self.assertIsNotNone(got, why)
            got["key"] = key
            self.assertEqual(opening["panel"], got, "%s: measured data is stale" % key)
            self.assertEqual(entry, gem_panel.encode(arrays), "%s: the sidecar is stale" % key)

    def test_a_sliding_block_and_the_gate_have_none(self):
        castle = self.pieces["icons_castle_ruined_broken_road"]["gem"]["leaves"]["openings"]
        self.assertNotIn("panel", castle["15757 west"])
        self.assertNotIn("panel", castle["15759 north"])


class PanelCarried(unittest.TestCase):
    def test_leaves_of_carries_it(self):
        table = [{"room": "7", "direction": "west", "side": "E", "key": "a east"}]
        out = socket_bed.leaves_of(table, {"leaves": {"openings": {"a east": OPENING}}})
        self.assertEqual(out[0]["panel"], PANEL)
        out[0]["panel"]["plane"] = 9.0
        self.assertEqual(OPENING["panel"]["plane"], 1.0)

    def test_part_leaves_carries_it(self):
        pieces = {"hut": {"doors": [{"bearing": 90, "width": 1.0, "height": 2.0}], "leaves": {"openings": {"a east": OPENING}}}}
        table = [{"room": "7", "direction": "west", "side": "E"}]
        out = socket_bed.part_leaves(table, [{"piece": "hut", "turn": 270}], pieces, 0.0)
        self.assertEqual(out[0]["panel"], PANEL)

    def test_a_leaf_with_no_panel_gets_none(self):
        bare = {"kind": "from_wall", "nodes": OPENING["nodes"]}
        table = [{"room": "7", "direction": "west", "side": "E", "key": "a east"}]
        self.assertNotIn("panel", socket_bed.leaves_of(table, {"leaves": {"openings": {"a east": bare}}})[0])


if __name__ == "__main__":
    unittest.main()
