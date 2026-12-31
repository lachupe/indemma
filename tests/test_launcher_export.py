"""FEAT.424: the launcher's own export (preset Launcher in export_presets.cfg, launcher.pck) carries every script its
scripts name. The preset lists its files by hand (export_filter "resources"), and Godot follows a scene's scripts and
preloads but not a class named by its class_name, so a launcher script that starts using another class must list that
class's script too, or launcher.pck fails at its start. Also its main scene (application/run/main_scene.launcher) is
in the list. And the launcher and the release's game share one user folder (FEAT.510: LauncherWipe wipes the
launcher's OS.get_user_data_dir() as the game's): the release's override.cfg (tools/release/build.sh) and project.godot's
.launcher override name the same folder.

    python3 -m unittest tests.test_launcher_export        (or tests/run_all.sh python_unittests)
"""
# guards: export_presets.cfg tools/release/build.sh src/
import configparser
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRESET = "Launcher"
CLASS_NAME = re.compile(r"^class_name\s+(\w+)", re.M)
WORD = re.compile(r"\b[A-Z]\w*\b")
RES_PATH = re.compile(r'"res://([^"]+)"')
EXT_SCRIPT = re.compile(r'\[ext_resource[^\]]*path="res://([^"]+\.gd)"')
STRING = re.compile(r'"(?:\\.|[^"\\])*"')


def presets():
    parser = configparser.ConfigParser(interpolation=None, strict=False)
    parser.read(os.path.join(ROOT, "export_presets.cfg"))
    return parser


def launcher_files():
    parser = presets()
    for section in parser.sections():
        if parser.get(section, "name", fallback="").strip('"') == PRESET:
            return re.findall(r'"res://([^"]+)"', parser.get(section, "export_files")), parser.get(section, "custom_features")
    raise AssertionError(f"no export preset {PRESET}")


def classes():
    """class_name to script path, over src/."""
    out = {}
    for folder, _, names in os.walk(os.path.join(ROOT, "src")):
        for name in names:
            if name.endswith(".gd"):
                path = os.path.join(folder, name)
                with open(path, errors="replace") as handle:
                    found = CLASS_NAME.search(handle.read())
                if found:
                    out[found.group(1)] = os.path.relpath(path, ROOT)
    return out


def code_of(path):
    with open(os.path.join(ROOT, path), errors="replace") as handle:
        lines = [line.split("#", 1)[0] for line in handle.read().splitlines()]
    return STRING.sub('""', "\n".join(lines))


def named_scripts(path, known):
    if path.endswith(".tscn"):
        with open(os.path.join(ROOT, path)) as handle:
            return set(EXT_SCRIPT.findall(handle.read()))
    if not path.endswith(".gd"):
        return set()
    return {known[w] for w in WORD.findall(code_of(path)) if w in known} - {path}


class LauncherExport(unittest.TestCase):
    def test_every_named_script_is_listed(self):
        files, features = launcher_files()
        self.assertIn("launcher", features)
        known = classes()
        listed = set(files)
        missing = {}
        for path in files:
            self.assertTrue(os.path.exists(os.path.join(ROOT, path)), f"{path} is listed but not there")
            for script in named_scripts(path, known):
                if script not in listed:
                    missing.setdefault(script, path)
        self.assertEqual(missing, {}, "scripts the launcher names but its export does not list (script: named in)")

    def test_every_resource_a_listed_file_names_is_listed(self):
        """A font, picture or scene a launcher script preloads or loads (the logo screen's, ADR 0209), or a scene names,
        is listed too: the "resources" filter ships only what the list names."""
        files, _ = launcher_files()
        listed = set(files)
        missing = {}
        for path in files:
            if not path.endswith((".gd", ".tscn")):
                continue
            with open(os.path.join(ROOT, path), errors="replace") as handle:
                lines = handle.read().splitlines()
            code = "\n".join(line for line in lines if not line.lstrip().startswith("#"))
            for named in RES_PATH.findall(code):
                if named != path and os.path.splitext(named)[1] and named not in listed:
                    missing.setdefault(named, path)
        self.assertEqual(missing, {}, "resources the launcher names but its export does not list (resource: named in)")

    def test_its_main_scene_is_listed(self):
        with open(os.path.join(ROOT, "project.godot")) as handle:
            found = re.search(r'^run/main_scene\.launcher="res://([^"]+)"', handle.read(), re.M)
        self.assertIsNotNone(found, "project.godot names no main scene for the launcher feature")
        self.assertIn(found.group(1), launcher_files()[0])

    def test_launcher_and_game_share_the_user_folder(self):
        with open(os.path.join(ROOT, "project.godot")) as handle:
            project = handle.read()
        with open(os.path.join(ROOT, "tools", "release", "build.sh")) as handle:
            build = handle.read()
        self.assertRegex(project, r'(?m)^config/use_custom_user_dir\.launcher=true$')
        self.assertRegex(build, r'(?m)^config/use_custom_user_dir=true$')
        launcher = re.search(r'(?m)^config/custom_user_dir_name\.launcher="([^"]+)"$', project)
        game = re.search(r'(?m)^config/custom_user_dir_name="([^"]+)"$', build)
        self.assertIsNotNone(launcher, "project.godot names no user folder for the launcher")
        self.assertIsNotNone(game, "the release's override.cfg names no user folder")
        self.assertEqual(launcher.group(1), game.group(1),
                         "the launcher's user folder is not the release game's: the fresh-start wipe would miss it")


if __name__ == "__main__":
    unittest.main()
