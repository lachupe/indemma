"""Every hand spec of tools/place_by_hand/ applies (FIX.681 follow-up): a package applies the specs it touches with --force
(tools/land_package.sh step 4), and a spec that apply refuses stops the whole package at that step. Offline: each named spec
is applied, in file order, over a scratch copy of the shipped hand layer and of tools/place_by_hand/applied/, with the Godot
probes stubbed (room keys `mume:<id>`, each room's base the line it holds or the spec's `at`, no lost line, clash or dead
line). It catches what apply refuses before and after its probe in the tool's own code: a room line without `room`, a
space with a footprint and no front way, a malformed field, a refused re-apply. It does not see what only the probe knows
(a room missing from the map, a room left lost, a clash, an exit that does not meet): tools/preflight.sh and
tools/place_by_hand.py check do.

    python3 -m unittest tests.test_specs_apply
"""
import contextlib
import copy
import io
import json
import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import place_by_hand as pbh  # noqa: E402

SPECS = os.path.join(ROOT, "tools", "place_by_hand")


def named_specs():
    """[(file, spec)] of the hand specs: a file kept beside them as data (house_waves.json) has no `name`."""
    found = []
    for file in sorted(os.listdir(SPECS)):
        if not file.endswith(".json"):
            continue
        with open(os.path.join(SPECS, file)) as handle:
            spec = json.load(handle)
        if isinstance(spec, dict) and "name" in spec:
            found.append((file, spec))
    return found


def frame_of(spec, move):
    """The frame a room's lines are read in: the spec's own `frame`, as apply writes it."""
    if not move.get("frame"):
        return ""
    return pbh.space_id(move["frame"], pbh.stable_keys(pbh.named(spec, set())))


class EverySpecApplies(unittest.TestCase):
    def test_every_spec_applies_with_force(self):
        saved = (pbh.LAYER, pbh.APPLIED, pbh.stable_keys, pbh.bases, pbh.guard, pbh.probe)
        failures = []
        with tempfile.TemporaryDirectory() as scratch:
            layer = os.path.join(scratch, "layout_hand.json")
            applied = os.path.join(scratch, "applied")
            shutil.copyfile(os.path.join(ROOT, "data", "overlays", "layout_hand.json"), layer)
            shutil.copytree(os.path.join(SPECS, "applied"), applied)
            pbh.LAYER, pbh.APPLIED = layer, applied
            pbh.stable_keys = lambda ids: {id: "mume:" + id for id in ids}
            pbh.guard = lambda spec, *layers: []
            pbh.probe = lambda ids: {"rooms": {id: {"dead": [], "at": [0.0, 0.0, 0.0]} for id in ids}}
            try:
                for file, spec in named_specs():
                    def bases(ids, spec=spec):
                        held = json.load(open(layer)).get("rooms", {})
                        found = {}
                        for move in spec.get("rooms", []):
                            id = str(move.get("room", ""))[4:]
                            if id in ids and "at" in move:
                                line = (held.get("mume:" + id) or {}).get("local") or {}
                                found[id] = {"base": [float(v) for v in line.get("was", move["at"])], "frame": frame_of(spec, move)}
                        return found
                    pbh.bases = bases
                    try:
                        with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                            pbh.apply(copy.deepcopy(spec), "", False, True)
                    except SystemExit as stop:
                        failures.append("%s: %s" % (file, str(stop.code)[:240]))
                        shutil.copyfile(os.path.join(ROOT, "data", "overlays", "layout_hand.json"), layer)
                    except Exception as error:  # a malformed spec: a missing key, a wrong type
                        failures.append("%s: %s: %s" % (file, type(error).__name__, error))
                        shutil.copyfile(os.path.join(ROOT, "data", "overlays", "layout_hand.json"), layer)
            finally:
                pbh.LAYER, pbh.APPLIED, pbh.stable_keys, pbh.bases, pbh.guard, pbh.probe = saved
        self.assertEqual([], failures, "specs that tools/place_by_hand.py apply --force refuses:\n" + "\n".join(failures))


if __name__ == "__main__":
    unittest.main()
