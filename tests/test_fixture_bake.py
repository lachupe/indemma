"""bake/tools/room_facts_fixture.py bake_fixture: it hands the front stair records unwrapped to the ways, and it leaves out the plot houses
whose design is not made, which the real bake refuses."""
import contextlib
import gzip
import io
import json
import os
import struct
import sys
import tempfile
import unittest
from unittest import mock

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
sys.path[:0] = [ROOT, TESTS]

from test_layout_land_input import made_land  # noqa: E402
from test_room_facts import write_map  # noqa: E402

from bake.edges import per_room, plots  # noqa: E402
from bake.layout_py import overlay_load, space_rules_load  # noqa: E402
from bake.layout_py import world_surface as ws  # noqa: E402
from bake.shared import godot_variant, overlay_defaults  # noqa: E402
from bake.tools import room_facts_fixture  # noqa: E402
from bake.ways import placed_ways  # noqa: E402


def write_project(folder):
    data = os.path.join(folder, "data")
    os.makedirs(os.path.join(data, "overlays"))
    for name in os.listdir(os.path.join(ROOT, "data")):
        if name not in ("overlays", "map"):
            os.symlink(os.path.join(ROOT, "data", name), os.path.join(data, name))
    for rel in overlay_defaults.DEFAULTS:
        doc = {"schema": 4, "world": "mume"}
        if rel == overlay_defaults.FOUND:
            doc.update(found={"layers": {"rule_inputs": space_rules_load.fingerprint_of({})}}, spaces={}, rooms={}, facts={})
        path = os.path.join(folder, rel)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as handle:
            json.dump(doc, handle)
    with open(os.path.join(folder, overlay_load.SPACE_IDS), "w", encoding="utf-8") as handle:
        json.dump({}, handle)


def front_land(folder, record):
    land = made_land(folder, land={(0, 0): 0.0}, heights={"rooms": {"1": {"floor": 0.0}}, "fixed": {}, "spaces": {}})
    with open(os.path.join(land, "people.json"), "w", encoding="utf-8") as handle:
        json.dump({}, handle)
    with open(os.path.join(land, "front_stairs.json"), "w", encoding="utf-8") as handle:
        json.dump({"schema": 1, "rooms": record}, handle)
    text = json.dumps({"frames": {}}).encode()
    with open(os.path.join(land, "cave_shell.bin"), "wb") as handle:
        handle.write(b"TIL1" + struct.pack("<I", len(text)) + text)
    godot_variant.twin_all(land, skip=("side_banks.json",))
    ws.pack_cached.cache_clear()
    return land


class FixtureFrontStairs(unittest.TestCase):
    def test_the_fixture_hands_the_front_stair_records_unwrapped_to_the_ways(self):
        entry = {"down": {"room_name": "Room One", "at": [0.0, 0.0], "facing": 180.0, "way": "stairs", "placed_by": "default"}}
        with tempfile.TemporaryDirectory() as tmp:
            project = os.path.join(tmp, "project")
            write_project(project)
            map_path = os.path.join(tmp, "map")
            write_map(map_path, {1: ["101", "Room One", "Bree", "FIELD", (0, 0, 0), {}, {}, "A field."]})
            land = front_land(os.path.join(tmp, "land"), {"1": entry})
            seen = []
            real = placed_ways.check_records

            def check(records, catalogue, label, allow_empty=False):
                if label == "front stair records":
                    seen.append(records)
                return real(records, catalogue, label, allow_empty)

            with mock.patch.object(placed_ways, "check_records", side_effect=check):
                out = room_facts_fixture.bake_fixture(map_path, os.path.join(tmp, "bake"), land_dir=land,
                                                     explicit_land=True, project=project)
            self.assertTrue(os.path.isfile(os.path.join(out, "rooms.json.gz")))
            self.assertEqual(seen[0], {"1": entry})


class FixtureMissingPlotDesigns(unittest.TestCase):
    def test_the_fixture_goes_on_and_names_the_missing_design_where_the_bake_refuses(self):
        made = sorted(os.listdir(os.path.join(ROOT, plots.FOLDER)))[0][:-len(".json")]
        row = {"rooms": ["1"], "design": "no_such_design_1144"}
        kept = {"rooms": ["2"], "design": made}
        entry = {"down": {"room_name": "Room One", "at": [0.0, 0.0], "facing": 180.0, "way": "stairs", "placed_by": "default"}}
        steps = []
        real = per_room.run

        def run(step, *args, **kwargs):
            steps.append(step)
            return real(step, *args, **kwargs)

        with tempfile.TemporaryDirectory() as tmp:
            project = os.path.join(tmp, "project")
            write_project(project)
            map_path = os.path.join(tmp, "map")
            write_map(map_path, {1: ["101", "Room One", "Bree", "FIELD", (0, 0, 0), {}, {}, "A field."]})
            land = front_land(os.path.join(tmp, "land"), {"1": entry})
            said = io.StringIO()
            with mock.patch.object(plots, "table", return_value=[row, kept]), mock.patch.object(per_room, "run", side_effect=run), \
                    contextlib.redirect_stdout(said):
                out = room_facts_fixture.bake_fixture(map_path, os.path.join(tmp, "bake"), land_dir=land, explicit_land=True, project=project)
            self.assertTrue(os.path.isfile(os.path.join(out, "rooms.json.gz")))
            with gzip.open(os.path.join(out, "edges.json.gz"), "rt", encoding="utf-8") as handle:
                self.assertEqual(json.load(handle)["plots"], [kept])
            with open(os.path.join(out, room_facts_fixture.LEFT_OUT), encoding="utf-8") as handle:
                self.assertIn("no_such_design_1144", handle.read())
            self.assertIn("1 plot house designs missing", said.getvalue())
            self.assertIn("no_such_design_1144", said.getvalue())
            with mock.patch.object(plots, "every_look_worn"), mock.patch.object(plots, "table", return_value=[row, kept]), self.assertRaises(plots.NoPlot) as raised:
                real(steps[0])
            self.assertIn("no_such_design_1144", str(raised.exception))


if __name__ == "__main__":
    unittest.main()
