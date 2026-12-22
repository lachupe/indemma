"""Every hand spec of tools/place_by_hand/ applies (FIX.681 follow-up): a package applies the specs it touches with --force
(tools/land_package.sh step 4), and a spec that apply refuses stops the whole package at that step. Offline: each named spec
is applied, in file order, over the entries of the shipped hand layer it can touch (Layer.part()) and a scratch copy of
tools/place_by_hand/applied/, with the Godot probes stubbed (room keys `mume:<id>`, each room's base the line it holds or the
spec's `at`, no lost line, clash or dead line). It catches what apply refuses before and after its probe in the tool's own code: a room line without `room`, a
space with a footprint and no front way, a malformed field, a refused re-apply. It does not see what only the probe knows
(a room missing from the map, a room left lost, a clash, an exit that does not meet): tools/preflight.sh and
tools/place_by_hand.py check do.

    python3 -m unittest tests.test_specs_apply
"""
import contextlib
import copy
import functools
import io
import json
import os
import shutil
import sys
import tempfile
import unittest
from unittest import mock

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


class Layer:
    """The hand layer over all specs. A spec's apply reads and writes a file of only the entries it can touch: those it names those
    that carry its tag, and the space with the highest number."""

    def __init__(self, path):
        self.path = path
        with open(pbh.LAYER) as handle:
            self.rest = json.load(handle)
        self.held = {section: self.rest.pop(section) for section in ("rooms", "spaces")}
        self.texts = {section: {id: json.dumps(entry) for id, entry in entries.items()} for section, entries in self.held.items()}

    def part(self, spec):
        ids = pbh.named(spec, set())
        keys = pbh.stable_keys(ids)
        spaces = self.held["spaces"]
        named = {"rooms": set(keys.values()), "spaces": {pbh.space_id(id, keys) for id in spec.get("spaces", {})}}
        named["spaces"].add(max(spaces, key=lambda id: spaces[id].get("number", 0)))
        tag = pbh.tag_of(spec)
        return {section: {id for id, text in self.texts[section].items() if tag in text} | named[section] for section in self.held}

    def write(self, part):
        entries = {section: {id: self.held[section][id] for id in sorted(ids) if id in self.held[section]} for section, ids in part.items()}
        with open(self.path, "w") as handle:
            json.dump(dict(self.rest, **entries), handle)

    def take(self, part):
        with open(self.path) as handle:
            written = json.load(handle)
        for section, ids in part.items():
            for id in ids:
                self.held[section].pop(id, None)
                self.texts[section].pop(id, None)
            for id, entry in written[section].items():
                self.held[section][id] = entry
                self.texts[section][id] = json.dumps(entry)


def bases_of(spec, path):
    """The stub of place_by_hand.bases() for one spec: each room's base is the one the line it holds states, else the spec's `at`."""
    def bases(ids):
        with open(path) as handle:
            held = json.load(handle).get("rooms", {})
        found = {}
        for move in spec.get("rooms", []):
            id = str(move.get("room", ""))[4:]
            if id in ids and "at" in move:
                line = (held.get("mume:" + id) or {}).get("local") or {}
                found[id] = {"base": [float(v) for v in line.get("was", move["at"])], "frame": frame_of(spec, move)}
        return found
    return bases


def refused(specs):
    """["FILE: why"] of the `specs` that apply --force refuses, each applied over what the ones before it left."""
    failures = []
    with tempfile.TemporaryDirectory() as scratch, contextlib.ExitStack() as patches:
        path, applied = os.path.join(scratch, "layout_hand.json"), os.path.join(scratch, "applied")
        shutil.copytree(os.path.join(SPECS, "applied"), applied)
        load_found = functools.cache(pbh.space_numbers.found_layer.load)
        patches.enter_context(mock.patch.object(pbh, "stable_keys", lambda ids: {id: "mume:" + id for id in ids}))
        patches.enter_context(mock.patch.object(pbh, "guard", return_value=[]))
        patches.enter_context(mock.patch.object(pbh, "probe", lambda ids: {"rooms": {id: {"dead": [], "at": [0.0, 0.0, 0.0]} for id in ids}}))
        patches.enter_context(mock.patch.object(pbh.space_numbers.found_layer, "load", load_found))
        layer = Layer(path)
        patches.enter_context(mock.patch.multiple(pbh, LAYER=path, APPLIED=applied))
        for file, spec in specs:
            patches.enter_context(mock.patch.object(pbh, "bases", bases_of(spec, path)))
            try:
                part = layer.part(spec)
                layer.write(part)
                with contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
                    pbh.apply(copy.deepcopy(spec), "", False, True)
                layer.take(part)
            except SystemExit as stop:
                failures.append("%s: %s" % (file, str(stop.code)[:240]))
            except Exception as error:
                failures.append("%s: %s: %s" % (file, type(error).__name__, error))
    return failures


class EverySpecApplies(unittest.TestCase):
    def test_every_spec_applies_with_force(self):
        failures = refused(named_specs())
        self.assertEqual([], failures, "specs that tools/place_by_hand.py apply --force refuses:\n" + "\n".join(failures))

    def test_a_spec_that_apply_refuses_is_named_and_the_next_still_applies(self):
        def spec(name, **lines):
            return name + ".json", dict({"name": name, "who": "the user, 2026-12-21"}, **lines)
        said = refused([
            spec("no-room", rooms=[{"at": [0, 0, 0], "frame": "", "evidence": "a line without its room"}]),
            spec("no-front", spaces={"a-hut": {"display": "portal", "footprint": {"size": [16, 16]}, "evidence": "a hut"}}),
            spec("good", rooms=[{"room": "map:1", "at": [0, 0, 0], "frame": "", "evidence": "a room moved"}]),
            spec("rules-model", rooms=[{"room": "map:2", "at": [0, 0, 0], "frame": "", "evidence": "x", "fields": {"house_model": "hut.glb", "note": "by rule"}}]),
        ])
        self.assertEqual([line.split(":")[0] for line in said], ["no-room.json", "no-front.json", "rules-model.json"])
        self.assertIn("KeyError", said[0])
        self.assertIn("states no front way", said[1])

if __name__ == "__main__":
    unittest.main()
