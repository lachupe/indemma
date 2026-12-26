"""tools/gem_shots.py plans the standard pictures of a gem from its sockets row (made-up row, no Godot).

    python3 -m unittest tests.test_gem_shots
"""
import math
import json
import tempfile
import subprocess
from pathlib import Path
from unittest import mock
import os
import sys
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
sys.path.insert(0, os.path.join(ROOT, "tools"))
import gem_shots  # noqa: E402


def row(approaches, carrier):
    return {"id": "gem.fixture", "centre": [10.0, 20.0], "half": [6.0, 6.0], "carrier": carrier, "approaches": approaches}


def approach(room, out, gap=0.375):
    return {"room": room, "direction": "x", "side": "x", "out": out,
            "at": [10.0 + out[0] * gap, 20.0 + out[1] * gap]}


PLATES = {"1": {"middle": [9.0, 20.0]}, "2": {"middle": [11.0, 20.0]}, "3": {"middle": [10.0, 19.0]},
          "4": {"middle": [10.0, 21.0]}}


class Plan(unittest.TestCase):
    def test_remote_and_local_checkout_words_are_literal(self):
        with tempfile.TemporaryDirectory() as home:
            folder = Path(home, "a b; echo bad", "data", "world")
            folder.mkdir(parents=True)
            data = {"sockets": {"list": []}}
            (folder / "surface.json").write_text(json.dumps(data))
            self.assertEqual(gem_shots.load_world(None, "", str(folder.parents[1])), (data["sockets"], {}))

            def local_shell(host, command):
                return subprocess.run(["bash", "-c", command], env={**os.environ, "HOME": home}, text=True, capture_output=True)

            with mock.patch.object(gem_shots, "ssh_out", local_shell):
                self.assertEqual(gem_shots.load_world(None, "fixture", "~/a b; echo bad"), (data["sockets"], {}))

    def test_legacy_checkout_is_used_for_each_remote_command(self):
        socket = row([approach("1", [-1, 0])], "1")
        result = subprocess.CompletedProcess([], 0, stdout="old")
        with tempfile.TemporaryDirectory() as out, mock.patch.object(gem_shots, "machine", return_value="fixture"), \
                mock.patch.object(gem_shots, "load_world", return_value=({"list": [socket]}, PLATES)), \
                mock.patch.object(subprocess, "run", return_value=result) as invoke:
            gem_shots.run(["fixture", "--out", out, "--checkout", "a; b"])
            commands = [c.args[0][2] for c in invoke.call_args_list if c.args[0][0] == "ssh"]
            self.assertIn("'a; b'", commands[-2])
            for command in commands[-2:]:
                self.assertIn("mume/mume3d &&", command)

    def test_one_view_per_approach_plus_top_and_gate(self):
        lines = gem_shots.plan(row([approach("1", [-1, 0]), approach("2", [1, 0]), approach("3", [0, -1])], "1"), PLATES)
        names = [line.split(":")[0] for line in lines]
        self.assertEqual(names, ["top", "in-1", "gate-1", "gate-1-far", "in-2", "gate-2", "gate-2-far", "in-3", "gate-3", "gate-3-far"])

    def test_in_view_faces_the_gem(self):
        lines = gem_shots.plan(row([approach("1", [-1, 0]), approach("3", [0, -1])], "1"), PLATES)
        self.assertIn("in-1:1:side:east", lines)   # the gem lies east of room 1
        self.assertIn("in-3:3:side:north", lines)

    def test_gate_view_stands_outside_the_gate_looking_in(self):
        lines = gem_shots.plan(row([approach("1", [-1, 0])], "1"), PLATES)
        gate = next(line for line in lines if line.startswith("gate-1:"))
        parts = gate.split(":")
        self.assertEqual(parts[2:4], ["outside", "west"])
        # room centre 16 units off the bed, gate 6 in: the eyes stand GATE_STANDOFF outside the gate, toward the gem
        self.assertAlmostEqual(float(parts[4]), -(16.0 - 6.0 - gem_shots.GATE_STANDOFF), delta=0.2)

    def test_top_view_aims_at_the_bed(self):
        lines = gem_shots.plan(row([approach("4", [0, 1])], "4"), PLATES)   # room north, bed to its south
        top = lines[0].split(":")
        self.assertEqual(top[:3], ["top", "4", "orbit"])
        self.assertAlmostEqual(float(top[3]), 180.0)

    def test_opposite_rooms_centre_the_top_view_on_the_bed(self):
        lines = gem_shots.plan(row([approach("1", [-1, 0]), approach("2", [1, 0])], "1"), PLATES)
        top = lines[0].split(":")
        self.assertEqual(top[-1], "2@0.5")
        self.assertAlmostEqual(float(top[3]), 90.0)

    def test_diagonal_way_uses_a_bearing(self):
        d = math.sqrt(0.5)
        lines = gem_shots.plan(row([approach("1", [-d, d])], "1"), {"1": {"middle": [9.3, 20.7]}})
        self.assertEqual(lines[1], "in-1:1:eyes:135.0")
        self.assertEqual(len(lines), 2)   # no compass side for the outside view

    def test_perimeter_needs_both_openings_and_crossings(self):
        west, east = approach("1", [-1, 0]), approach("2", [1, 0])
        west["side"], east["side"] = "west", "east"
        gem = row([east], "2")
        gem.update(laid=True, drawn=True, enclosure={"gates": [
            {"side": "west", "room": "1", "offset": 0}, {"side": "east", "room": "2", "offset": 0}]},
            ditch={"side": ["west", "east"], "gaps": [["east", -2, 2]]})
        with self.assertRaisesRegex(ValueError, "approach"):
            gem_shots.perimeter(gem, PLATES, ("1", "2"))
        gem["approaches"].append(west)
        with self.assertRaisesRegex(ValueError, "crossing"):
            gem_shots.perimeter(gem, PLATES, ("1", "2"))
        gem["ditch"]["gaps"].append(["west", -2, 2])
        views = gem_shots.perimeter(gem, PLATES, ("1", "2"))
        self.assertEqual(len(views), 4)
        self.assertTrue(all(v.endswith(":2@0.5") for v in views))

    def test_bearing(self):
        self.assertEqual(gem_shots.bearing(0, 1), 0.0)
        self.assertEqual(gem_shots.bearing(1, 0), 90.0)
        self.assertEqual(gem_shots.bearing(0, -1), 180.0)
        self.assertEqual(gem_shots.bearing(-1, 0), 270.0)


if __name__ == "__main__":
    unittest.main()
