"""Every data file the game names by a res:// constant is packed by every export preset.

A preset packs a non-resource file only where its include_filter names it, so a new kind of file (a gzipped layer,
2026-11-07: the release started with "Decompression failed" and no baked props) went missing from every release while
the editor runs found it. A bake output the game reads from its binary twin (bake/shared/godot_variant.py TWINNED) counts as its twin.
This reads the res://data/... string constants in src/ and holds each against each preset's
include_filter and exclude_filter, matched as Godot does (`*` crosses folders).

    python3 -m unittest tests.test_export_filters
"""
# reads: world
import configparser
import fnmatch
import json
import re
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(ROOT)]
from bake.shared import godot_variant  # noqa: E402

CONSTANT = re.compile(r'^\s*const\s+\w+\s*:\s*String\s*=\s*"res://(data/[^"*]+\.[a-z0-9.]+)"', re.M)
# Written at run time or read from the data root, never shipped in the package.
NOT_SHIPPED = ("data/mapedit_requests/", "data/captures/", "data/finds/")
# Presets that export no game: the launcher (FEAT.424) lists its few files and reads no game data
# (tests/test_launcher_export.py holds its list).
NOT_THE_GAME = ("Launcher",)


def presets():
    config = configparser.ConfigParser(interpolation=None, strict=False)
    config.read(ROOT / "export_presets.cfg")
    for section in config.sections():
        if re.fullmatch(r"preset\.\d+", section):
            def split(key):
                return [p for p in config[section].get(key, "").strip('"').split(",") if p]
            name = config[section].get("name", section).strip('"')
            if name not in NOT_THE_GAME:
                yield name, split("include_filter"), split("exclude_filter")


def shipped_data_files():
    found = set()
    for script in (ROOT / "src").rglob("*.gd"):
        for path in CONSTANT.findall(script.read_text(encoding="utf-8")):
            if not path.startswith(NOT_SHIPPED) and (ROOT / path).is_file() and not path.endswith((".tres", ".tscn", ".res")):
                twinned = path.startswith("data/world/") and path.rsplit("/", 1)[1] in godot_variant.TWINNED
                found.add(godot_variant.twin_path(path) if twinned else path)
    return sorted(found)


class ExportFilters(unittest.TestCase):
    def test_gzipped_layers_are_found(self):
        source = 'const LAYER: String = "res://data/overlays/some_layer.json.gz"\n'
        self.assertEqual(CONSTANT.findall(source), ["data/overlays/some_layer.json.gz"])

    def test_every_preset_packs_every_named_data_file(self):
        missing = []
        for name, include, exclude in presets():
            for path in shipped_data_files():
                if not any(fnmatch.fnmatchcase(path, p) for p in include) or any(fnmatch.fnmatchcase(path, p) for p in exclude):
                    missing.append(f"{name}: {path}")
        self.assertEqual(missing, [], "add a pattern to the preset's include_filter in export_presets.cfg")

    def test_no_named_data_file_sits_where_the_export_never_looks(self):
        hidden = [path for path in shipped_data_files()
                  if any((folder / ".gdignore").is_file() for folder in (ROOT / path).parents if folder.is_relative_to(ROOT))]
        self.assertEqual(hidden, [], "a folder with a .gdignore is skipped by every export, whatever its filters say")

    def test_every_twinned_json_is_left_out_of_the_release_and_of_every_game_preset(self):
        never = json.loads((ROOT / "tools/release/packs.json").read_text(encoding="utf-8"))["never"]
        self.assertGreaterEqual(sum("data/world/world.json" in exclude for _, _, exclude in presets()), 3)
        for name in godot_variant.TWINNED:
            path = "data/world/" + name
            self.assertIn(path, never, "tools/release/packs.json never")
            for preset, _, exclude in presets():
                if "data/world/world.json" in exclude:
                    self.assertTrue(any(fnmatch.fnmatchcase(path, p) for p in exclude), "%s: %s" % (preset, path))

    def test_nothing_of_the_native_library_folder_is_packed(self):
        packed = [f"{name}: {path}" for name, _, exclude in presets()
                  for path in ("native/bin/libmumecore_godot.so.key", "native/bin/libband_body.so.key", "native/bin/libband_body.so")
                  if not any(fnmatch.fnmatchcase(path, p) for p in exclude)]
        self.assertEqual(packed, [], "Godot takes a .key file for a crypto key and fails to parse a stamp; the libraries "
                         "ship through native/*.gdextension, not through the filters")

    def test_the_extensions_themselves_stay_in_the_desktop_presets(self):
        lost = [f"{name}: {path}" for name, _, exclude in presets() if name != "Web"
                for path in ("native/mumecore_godot.gdextension", "native/band_body.gdextension")
                if any(fnmatch.fnmatchcase(path, p) for p in exclude)]
        self.assertEqual(lost, [])


if __name__ == "__main__":
    unittest.main()
