"""The land codecs named once (BAKE.20, bake/land_codecs.py): the generated client files are what the module makes, a cuts byte
packs and splits back, the cut rule of see_through.py gives the fixture's heights (tests/land_codecs_smoke.gd holds GroundHeight to the
same fixture), and no source but the codec modules writes the literals out.

    PYTHONHASHSEED=0 python3 -m unittest tests.test_land_codecs
    PYTHONHASHSEED=0 python3 tests/test_land_codecs.py --write-fixture      # after a deliberate change of the rule
"""
import json
import os
import random
import re
import subprocess
import sys
import unittest

os.environ.setdefault("PYTHONHASHSEED", "0")
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tools"))
sys.path.insert(0, ROOT)  # the project, for the package bake
import numpy as np  # noqa: E402
from bake import face_kinds, land_codecs as lc, sea  # noqa: E402
import gen_land_codecs  # noqa: E402
import see_through  # noqa: E402

FIXTURE = os.path.join(ROOT, "tests", "fixtures", "land_codecs_split.json")
CORNERS = [0.0, 3.0, 1.0, 5.0]
POINTS = [(0.2, 0.3), (0.5, 0.5), (0.8, 0.1), (0.1, 0.9), (0.9, 0.8), (0.35, 0.65)]


def cases():
    """400 seeded (b00, b10, b01) triples, the sixteen cut flag sets among them, each at POINTS."""
    rng = random.Random(20)
    out = []
    for n in range(400):
        out.append([rng.randrange(256) for _ in range(3)])
        if n < 16:
            flags = [(n & 1) | ((n >> 1 & 1) << 1), n >> 2 & 1, n >> 3 & 1]
            out[-1] = [(out[-1][0] & ~3) | flags[0], (out[-1][1] & ~3) | (flags[1] << 1), (out[-1][2] & ~3) | flags[2]]
    return out


def split_table():
    """For every case and point, see_through.split_heights() where a cut splits the quad (`tri` NaN marks where none does)."""
    rows = []
    for b00, b10, b01 in cases():
        fx = np.array([p[0] for p in POINTS]); fy = np.array([p[1] for p in POINTS])
        got = see_through.split_heights(np.full(len(fx), np.nan), CORNERS, np.full(len(fx), b00, np.int64),
                                        np.full(len(fx), b10, np.int64), np.full(len(fx), b01, np.int64), fx, fy)
        rows.append({"b": [b00, b10, b01], "h": [None if np.isnan(v) else round(float(v), 6) for v in got]})
    return {"corners": CORNERS, "points": POINTS, "cases": rows}


class Codecs(unittest.TestCase):
    def test_generated_files_are_current(self):
        for path, text in gen_land_codecs.files():
            with open(path, encoding="utf-8") as handle:
                self.assertEqual(handle.read(), text, "%s is stale: run tools/gen_land_codecs.py" % os.path.relpath(path, ROOT))

    def test_cuts_pack_and_split(self):
        every = np.arange(256, dtype=np.uint8)
        east, south, east_q, south_q = lc.split_cuts(every)
        self.assertTrue((lc.pack_cuts(east, south, east_q, south_q) == every).all())
        for b in (0, 1, 2, 3, 0b00010101, 0b11111111):
            self.assertEqual(float(lc.east_crossing(b)), ((b >> 2 & 7) + 0.5) / 8.0)
            self.assertEqual(float(lc.south_crossing(b)), ((b >> 5 & 7) + 0.5) / 8.0)
        bits = np.zeros(4, np.uint8) | lc.CUT_EAST
        out = lc.set_crossing(bits, lc.EAST_Q_SHIFT, np.array([0, 3, 7, 5]))
        self.assertEqual(list(lc.split_cuts(out)[2]), [0, 3, 7, 5])
        self.assertTrue(lc.split_cuts(out)[0].all())

    def test_fields_do_not_overlap(self):
        self.assertEqual(lc.CUT_EAST | lc.CUT_SOUTH | (lc.Q_MASK << lc.EAST_Q_SHIFT) | (lc.Q_MASK << lc.SOUTH_Q_SHIFT), 255)
        self.assertEqual(lc.Q_STEPS, lc.Q_MASK + 1)

    def test_faces_byte_round_trips(self):
        self.assertEqual(face_kinds.FAMILY_STEP, lc.FAMILY_STEP)
        for family in range(len(lc.SOFT_ORDER_NAMES)):
            for variant in range(face_kinds.VARIANTS):
                g = lc.face_byte(family, variant)
                self.assertEqual((g // lc.FAMILY_STEP, g % lc.FAMILY_STEP // lc.VARIANT_STEP), (family, variant))
        self.assertEqual(lc.SOFT_ORDER_NAMES, tuple(face_kinds.KINDS[k] for k in face_kinds.SOFT_ORDER))

    def test_water_levels_and_cuts(self):
        sea_f, lake_f, river_f = lc.WATER_SEA / 255.0, lc.WATER_LAKE / 255.0, lc.WATER_RIVER / 255.0
        self.assertEqual(lc.WATER_SEA, 255)
        self.assertLess(river_f, lc.READ_SEA)
        self.assertLessEqual(lc.READ_SEA, lc.READ_SEA_FULL)
        self.assertLessEqual(lc.READ_SEA_FULL, sea_f)
        self.assertLessEqual(lc.READ_SEA_FULL, lake_f)
        self.assertLess(lc.READ_BAND, lc.READ_RIVER)
        self.assertLess(lc.READ_RIVER, lc.READ_RIVER_FULL)
        self.assertLessEqual(lc.READ_RIVER_FULL, river_f)
        self.assertLess(lc.READ_BOAT, river_f)
        self.assertLess(lc.WATER_RIVER, lc.WATER_SEA_READ)
        self.assertLessEqual(lc.WATER_SEA_READ, lc.WATER_LAKE)
        self.assertEqual(sea.WATER, lc.WATER_SEA_READ)

    def test_world_json_specs_are_structured(self):
        for name, spec in (("classes", lc.classes_spec()), ("ground", lc.ground_spec()), ("cuts", lc.cuts_spec()), ("faces", lc.faces_spec())):
            self.assertIn(spec["format"], ("R8", "RG8", "RGB8", "RGBA8"), name)
            self.assertEqual(spec["codec"], "deflate", name)
            self.assertTrue(spec["readers"] and set(spec["readers"]) <= {"client", "preview", "checks"}, name)
        self.assertEqual(lc.ground_spec()["readers"], ["preview"])
        self.assertEqual(lc.classes_spec()["water"], {"sea": lc.WATER_SEA, "lake": lc.WATER_LAKE, "river": lc.WATER_RIVER})
        self.assertEqual(lc.cuts_spec()["bits"]["east_crossing_shift"], lc.EAST_Q_SHIFT)
        self.assertEqual(lc.faces_spec()["families"], list(lc.SOFT_ORDER_NAMES))

    def test_water_sheet_file_is_the_codecs_layout(self):
        from bake import water_verdict
        runs = np.array([[3, 4, 2, 7], [3, 9, 1, -7]], np.int32)
        heights = np.array([5.5, 5.25, 5.0], np.float16)
        raw = water_verdict.encode_sheet(runs, heights)
        self.assertEqual(len(raw), len(runs) * lc.SHEET_RUN_BYTES + len(heights) * lc.SHEET_POINT_BYTES)
        self.assertEqual(lc.SHEET_RUN_BYTES, 4 * lc.SHEET_RUN_INTS)
        back_runs, back_heights = water_verdict.decode_sheet(raw, 2, 3)
        self.assertTrue((back_runs == runs).all() and (back_heights == heights).all())
        spec = lc.water_sheet_spec()
        self.assertEqual(spec["codec"], "deflate")
        self.assertEqual((spec["run_ints"], spec["point_bytes"]), (lc.SHEET_RUN_INTS, lc.SHEET_POINT_BYTES))

    def test_split_rule_matches_the_fixture(self):
        with open(FIXTURE, encoding="utf-8") as handle:
            fixture = json.load(handle)
        self.assertEqual(json.loads(json.dumps(split_table())), fixture)
        self.assertGreater(sum(1 for c in fixture["cases"] for v in c["h"] if v is not None), 300)

    def test_literals_are_written_once(self):
        owners = {"bake/land_codecs.py", "tools/gen_land_codecs.py", "src/shared/map/land_codecs.gd", "src/runtime/world/shaders/land_codecs.gdshaderinc",
                  "src/shared/map/baked_file.gd"}
        pattern = re.compile(r"200\.0 / 255|>> 2\) & 7|>> 5\) & 7|FAMILY_STEP\s*=\s*\d|VARIANT_STEP\s*=\s*\d")
        found = []
        for base in ("src", "bake", "tools"):
            for folder, _dirs, names in os.walk(os.path.join(ROOT, base)):
                for name in names:
                    if not name.endswith((".gd", ".py", ".gdshader", ".gdshaderinc")):
                        continue
                    path = os.path.join(folder, name)
                    rel = os.path.relpath(path, ROOT).replace(os.sep, "/")
                    if rel in owners:
                        continue
                    with open(path, encoding="utf-8", errors="replace") as handle:
                        for n, line in enumerate(handle, 1):
                            if pattern.search(line):
                                found.append("%s:%d" % (rel, n))
        self.assertEqual(found, [], "a codec written out again")


if __name__ == "__main__":
    if "--write-fixture" in sys.argv:
        with open(FIXTURE, "w", encoding="utf-8") as handle:
            json.dump(split_table(), handle, separators=(",", ":"))
            handle.write("\n")
        print("wrote", FIXTURE)
    else:
        unittest.main()
