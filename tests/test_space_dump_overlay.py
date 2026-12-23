# runs: godot
"""space_dump.gd --all --overlay runs over a layer copy without the fixture bake refusing its front-stair records, and
--against names the rooms a hand line moved; the fixture's front-stair records fit the map in Python alone."""
import json
import os
import shutil
import struct
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.dirname(os.path.abspath(__file__))]

from test_layout_land_input import made_land  # noqa: E402
from test_room_facts import write_map  # noqa: E402

from bake.layout_py import overlay_load, space_rules_load  # noqa: E402
from bake.layout_py import world_surface as ws
from bake.shared import godot_variant, overlay_defaults, paths  # noqa: E402
from bake.tools import room_facts_fixture  # noqa: E402
from bake.ways import placed_ways  # noqa: E402
from tools.python_test_timeout import run_godot  # noqa: E402

MAP = os.path.join(ROOT, "data", "map")
HAND = os.path.join(ROOT, "data", "overlays", "layout_hand.json")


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


class SpaceDumpOverlay(unittest.TestCase):
    def godot(self):
        engine = paths.machine("GODOT_BIN") or shutil.which("godot") or shutil.which("godot4")
        if not engine or not os.path.isfile(engine):
            self.skipTest("no Godot binary configured")
        if not os.path.isdir(MAP):
            self.skipTest("no map at %s" % MAP)

    def run_dump(self, arguments):
        command = [os.path.join(ROOT, "tools", "godot_slot.sh"), os.path.join(ROOT, "run.sh"), "--headless",
                   "--script", "tools/space_dump.gd", "--", "--map=" + MAP] + arguments
        return run_godot(command, cwd=ROOT, capture_output=True, text=True)

    def test_all_over_a_layer_copy_completes_and_against_names_the_moved_room(self):
        self.godot()
        with open(HAND, encoding="utf-8") as handle:
            layer = json.load(handle)
        key, at = next((key, entry["position"]["at"]) for key, entry in sorted(layer.get("rooms", {}).items())
                       if key.startswith("mm:") and isinstance(entry.get("position"), dict)
                       and isinstance(entry["position"].get("at"), list) and len(entry["position"]["at"]) >= 2)
        at[0] = float(at[0]) + 1.0
        room_id = key.split(":", 1)[1]
        with tempfile.TemporaryDirectory() as tmp:
            copy = os.path.join(tmp, "layout_hand.json")
            with open(copy, "w", encoding="utf-8") as handle:
                json.dump(layer, handle)
            before, after, second = (os.path.join(tmp, name) for name in ("before.json", "after.json", "after2.json"))
            base = self.run_dump(["--all", "--out=" + before])
            self.assertEqual(base.returncode, 0, base.stdout + base.stderr)
            done = self.run_dump(["--all", "--overlay=" + copy, "--out=" + after])
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            compared = self.run_dump(["--all", "--overlay=" + copy, "--out=" + second, "--against=" + before])
            said = compared.stdout + compared.stderr
            self.assertEqual(compared.returncode, 1, said)
            self.assertIn("rooms %s:" % room_id, said)


if __name__ == "__main__":
    unittest.main()
