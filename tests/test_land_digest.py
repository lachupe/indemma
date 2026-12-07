"""bake/land_digest.py: the land stage's input digest moves with every value the stage is handed and with nothing else: not with the
process, the hash seed, a set's history or the folder a file lies in."""
import dataclasses
import json
import math
import os
import pickle
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

import numpy
import PIL
from PIL import Image

from bake import land_digest, land_lay, snapshots
from tests import test_land_lay

PROJECT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FILES = {"data/world/bake.json": b'{"heights": {"climb_max": 1.5}}', "data/vocab/terrain_kinds.json": b'{"water": ["WATER"]}'}
CODE, KNOBS = "the land's code", {"PYTHONHASHSEED": "0"}
LIBRARIES = {"python": "3.0", "numpy": "1.0", "pillow": "2.0"}
RUNNING = {"python": (sys, "version_info", (sys.version_info[0], sys.version_info[1] + 1, 0, "final", 0)),
           "numpy": (numpy, "__version__", numpy.__version__ + "1"), "pillow": (PIL, "__version__", PIL.__version__ + "1")}


def made_up(seed):
    inputs, height = test_land_lay.made_up(seed)
    ids = sorted(inputs.rooms)
    arda = {"key": "arda %d" % seed, "grid": test_land_lay.Grid(), "small": Image.new("F", (4, 4)), "ground_mume": Image.new("RGB", (4, 4)),
            "masks": [Image.new("L", (4, 4)) for _ in range(4)]}
    inputs = dataclasses.replace(inputs, grid=arda["grid"], small=snapshots.Pixels(arda["small"]))
    beside = land_digest.LandBeside(
        arda=arda,
        recipe={"heights": {"river_below": 0.4, "seats": [{"room": ids[0], "level_of": ids[1]}]}, "palette": {"river": [40, 80, 120]},
                "coast": {"carve": [{"room": ids[2], "radius": 1.5}]}},
        areas=[{"name": "hills", "mask": set(ids[:5]), "settings": {"prior": "relief", "relief_land": True, "relief_reach": 2.5},
                "relief": {"frame": {ids[0]: [1.0, 2.0]}, "cues": [{"at": [1.0, 2.0], "height": 3.0, "kind": "top", "room_id": ids[3]}]}}],
        height=height, area_reports={"hills": {"rooms": 5}}, first={ids[0]: 1.5, ids[4]: 2.25}, owner={ids[0]: "hills"},
        flows=[[ids[0], ids[1]], [ids[1], ids[2]]], flagged=[[ids[1], ids[2]]], step="land.land.real", falls=[[3, 4]],
        hand_courses=[{"id": "course", "points": [(0.0, 1.0), (2.0, 3.5)], "width": 0.5}],
        hand_summits=[{"id": "summit", "at": (1.0, 2.0), "height": 30.0, "radius": 1.5, "steep": None}],
        hand_horns=[{"id": "horn", "at": [5.0, 6.0], "height": 44.0}])
    return inputs, beside


def files_in(folder, content=None):
    out = {}
    for name, data in (FILES if content is None else content).items():
        path = os.path.join(folder, name.replace("/", "_"))
        with open(path, "wb") as handle:
            handle.write(data)
        out[name] = path
    return out


def parts_of(seed, folder):
    inputs, beside = made_up(seed)
    return land_digest.parts(inputs, beside, code=CODE, knobs=KNOBS, files=files_in(folder))


def moved(value):
    if isinstance(value, bool):
        return not value
    if isinstance(value, float):
        return math.nextafter(value, math.inf)
    if isinstance(value, int):
        return value + 1
    if isinstance(value, str):
        return value + "x"
    if value is None:
        return 0
    if isinstance(value, (set, frozenset)):
        return type(value)(value) | {"another"}
    if isinstance(value, dict):
        if not value:
            return {"another": 1}
        first = next(iter(value))
        return dict(value, **{first: moved(value[first])}) if isinstance(first, str) else {k: (moved(v) if k == first else v) for k, v in value.items()}
    if isinstance(value, (list, tuple)):
        return type(value)([moved(value[0])] + list(value[1:])) if value else type(value)([0])
    raise TypeError("no other value of a %s" % type(value).__name__)


def last_moved(value):
    if isinstance(value, dict) and value:
        last = list(value)[-1]
        return {k: (last_moved(v) if k == last else v) for k, v in value.items()}
    if isinstance(value, (list, tuple)) and value:
        return type(value)(list(value[:-1]) + [last_moved(value[-1])])
    return moved(value)


def grown(value):
    if isinstance(value, dict):
        return dict(value, another=1)
    if isinstance(value, (list, tuple)):
        return type(value)(list(value) + [0])
    return moved(value)


def differing(one, other):
    return sorted(name for name in set(one) | set(other) if one.get(name) != other.get(name))


class EveryValueIsInTheDigest(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.addCleanup(self.folder.cleanup)
        self.files = files_in(self.folder.name)

    def parts(self, inputs, beside, **given):
        return land_digest.parts(inputs, beside, **dict({"code": CODE, "knobs": KNOBS, "files": self.files, "libraries": LIBRARIES}, **given))

    def test_every_field_of_the_record_moves_its_part(self):
        inputs, beside = made_up(1)
        base = self.parts(inputs, beside)
        for field in dataclasses.fields(land_lay.LandInputs):
            part, value = "record " + field.name, getattr(inputs, field.name)
            if part not in base:
                with self.assertRaises(land_digest.NotArdas, msg=field.name):
                    self.parts(dataclasses.replace(inputs, **{field.name: pickle.loads(pickle.dumps(value))}), beside)
                continue
            for change in (moved, last_moved, grown):
                other = self.parts(dataclasses.replace(inputs, **{field.name: change(value)}), beside)
                self.assertEqual(differing(base, other), [part], "%s %s" % (field.name, change.__name__))
                self.assertNotEqual(land_digest.key(base), land_digest.key(other))

    def test_every_field_beside_the_record_moves_its_part(self):
        inputs, beside = made_up(2)
        base = self.parts(inputs, beside)
        for field in dataclasses.fields(land_digest.LandBeside):
            part, value = "stage " + field.name, getattr(beside, field.name)
            self.assertIn(part, base)
            changes = [dict(value, key=value["key"] + "x")] if field.name == land_digest.ARDA else [change(value) for change in (moved, last_moved, grown)]
            for changed in changes:
                other = self.parts(inputs, dataclasses.replace(beside, **{field.name: changed}))
                self.assertEqual(differing(base, other), [part], field.name)
                self.assertNotEqual(land_digest.key(base), land_digest.key(other))

    def test_another_arda_than_the_records_is_refused(self):
        inputs, beside = made_up(3)
        _, other = made_up(3)
        with self.assertRaises(land_digest.NotArdas):
            self.parts(inputs, dataclasses.replace(beside, arda=other.arda))

    def test_the_digest_reads_every_field(self):
        inputs, beside = made_up(0)
        seen, seen_beside = test_land_lay.Reads(inputs), test_land_lay.Reads(beside)
        self.parts(seen, seen_beside)
        self.assertEqual(seen.names, {field.name for field in dataclasses.fields(land_lay.LandInputs)})
        self.assertEqual(seen_beside.names, {field.name for field in dataclasses.fields(land_digest.LandBeside)})

    def test_the_code_the_knobs_and_the_files_move_it(self):
        inputs, beside = made_up(1)
        base = self.parts(inputs, beside)
        self.assertEqual(differing(base, self.parts(inputs, beside, code=CODE + "x")), ["code"])
        self.assertEqual(differing(base, self.parts(inputs, beside, knobs=dict(KNOBS, PF_STEPS="1"))), ["knobs"])
        for name in LIBRARIES:
            other = self.parts(inputs, beside, libraries=dict(LIBRARIES, **{name: LIBRARIES[name] + "1"}))
            self.assertEqual(differing(base, other), ["libraries"], name)
        for name, (owner, attribute, value) in RUNNING.items():
            with mock.patch.object(owner, attribute, value):
                other = self.parts(inputs, beside, libraries=None)
            self.assertEqual(differing(self.parts(inputs, beside, libraries=None), other), ["libraries"], name)
        with mock.patch.object(sys, "version_info", tuple(sys.version_info[:2]) + (sys.version_info[2] + 1, "final", 0)):
            patched = self.parts(inputs, beside, libraries=None)
        self.assertEqual(patched, self.parts(inputs, beside, libraries=None))
        for name in FILES:
            with tempfile.TemporaryDirectory() as folder:
                other = self.parts(inputs, beside, files=files_in(folder, dict(FILES, **{name: FILES[name] + b" "})))
            self.assertEqual(differing(base, other), ["file " + name])
        with tempfile.TemporaryDirectory() as folder:
            other = self.parts(inputs, beside, files=files_in(folder, dict(FILES, **{"data/vocab/new.json": b"{}"})))
        self.assertEqual(differing(base, other), ["file data/vocab/new.json"])

    def test_a_missing_file_is_an_error(self):
        inputs, beside = made_up(1)
        with self.assertRaises(OSError):
            self.parts(inputs, beside, files=dict(self.files, gone=os.path.join(self.folder.name, "gone")))


class EqualInputsEqualDigest(unittest.TestCase):
    def test_built_apart(self):
        with tempfile.TemporaryDirectory() as one, tempfile.TemporaryDirectory() as other:
            self.assertEqual(parts_of(4, one), parts_of(4, other))
            self.assertNotEqual(parts_of(4, one), parts_of(5, one))

    def test_in_another_process_under_another_hash_seed(self):
        with tempfile.TemporaryDirectory() as here:
            mine = parts_of(6, here)
        for hash_seed in ("1", "4242"):
            with tempfile.TemporaryDirectory() as there:
                env = dict(os.environ, PYTHONHASHSEED=hash_seed)
                out = subprocess.run(
                    [sys.executable, "-c", "import json, sys; from tests import test_land_digest as t; print(json.dumps(t.parts_of(6, sys.argv[1])))", there],
                    cwd=PROJECT, env=env, capture_output=True, text=True, check=True).stdout
            self.assertEqual(json.loads(out), mine, hash_seed)

    def test_a_set_counts_by_its_members(self):
        inputs, beside = made_up(7)
        with tempfile.TemporaryDirectory() as folder:
            files = files_in(folder)
            base = land_digest.parts(inputs, beside, code=CODE, knobs=KNOBS, files=files)
            turned = dataclasses.replace(inputs, body=set(sorted(inputs.body, reverse=True)), left_out=frozenset(inputs.left_out),
                                         shaping=set(sorted(inputs.shaping)))
            self.assertEqual(land_digest.parts(turned, beside, code=CODE, knobs=KNOBS, files=files)["record shaping"], base["record shaping"])
            self.assertEqual(land_digest.parts(turned, beside, code=CODE, knobs=KNOBS, files=files)["record body"], base["record body"])

    def test_a_dict_counts_with_its_order(self):
        inputs, beside = made_up(7)
        with tempfile.TemporaryDirectory() as folder:
            files = files_in(folder)
            base = land_digest.parts(inputs, beside, code=CODE, knobs=KNOBS, files=files)
            turned = dataclasses.replace(beside, height=dict(reversed(list(beside.height.items()))))
            self.assertEqual(differing(base, land_digest.parts(inputs, turned, code=CODE, knobs=KNOBS, files=files)), ["stage height"])

    def test_kept_and_read_back_together(self):
        inputs, beside = made_up(8)
        kept_inputs, kept_beside = pickle.loads(pickle.dumps((inputs, beside), protocol=5))
        with tempfile.TemporaryDirectory() as folder:
            files = files_in(folder)
            self.assertEqual(land_digest.parts(kept_inputs, kept_beside, code=CODE, knobs=KNOBS, files=files),
                             land_digest.parts(inputs, beside, code=CODE, knobs=KNOBS, files=files))

    def test_the_line_names_every_part(self):
        with tempfile.TemporaryDirectory() as folder:
            parts = parts_of(1, folder)
        self.assertEqual(len(land_digest.line(parts).split()), len(parts))


class TheShippedFiles(unittest.TestCase):
    def test_named_from_the_project_not_the_machine(self):
        files = land_digest.data_files()
        self.assertTrue(files)
        for name, path in files.items():
            self.assertFalse(os.path.isabs(name), name)
            self.assertTrue(os.path.samefile(os.path.join(PROJECT, name), path), name)


if __name__ == "__main__":
    unittest.main()
