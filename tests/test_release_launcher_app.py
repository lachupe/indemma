# guards: tools/release/macapp/launcher_app.py, tools/release/build.sh, tools/release/publish_base.py
import io
import os
import plistlib
import sys
import tempfile
import unittest
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools", "release", "macapp"))
import launcher_app  # noqa: E402


def zipped(names, executable=True):
    raw = io.BytesIO()
    with zipfile.ZipFile(raw, "w") as archive:
        for name in names:
            info = zipfile.ZipInfo(name)
            info.external_attr = (0o755 if executable else 0o644) << 16
            archive.writestr(info, b"x")
    return raw.getvalue()


class LauncherApp(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.mkdtemp()
        self.whole = [f"{launcher_app.APP}/Contents/{p}" for p in (
            "Info.plist", f"MacOS/{launcher_app.PROGRAM}", f"Resources/{launcher_app.PROGRAM}.pck",
            "Resources/launcher.cfg", "_CodeSignature/CodeResources")]

    def write(self, name, data):
        path = os.path.join(self.tmp, name)
        with open(path, "wb") as handle:
            handle.write(data)
        return path

    def test_the_key_follows_the_launchers_sources_and_its_addresses(self):
        parts = launcher_app.key_parts()
        self.assertIn("src/runtime/launcher/launcher_run.gd", parts["files"])
        self.assertIn("project.godot", parts["files"])
        self.assertEqual(parts, launcher_app.key_parts())
        os.environ["RELEASE_BASE_URL"] = "http://127.0.0.1:1/base"
        try:
            self.assertNotEqual(launcher_app.key_parts()["cfg"], parts["cfg"])
        finally:
            del os.environ["RELEASE_BASE_URL"]

    def test_the_sources_default_to_the_game_repository(self):
        text = launcher_app.cfg_text()
        self.assertIn('base="https://github.com/', text)
        self.assertIn("/releases/latest/download", text)
        self.assertIn('delta="https://github.com/', text)
        self.assertIn('/releases/download/delta"', text)

    def test_the_app_names_its_program_and_runs_on_both_halves(self):
        plist = plistlib.loads(launcher_app.info_plist("1.0"))
        self.assertEqual(plist["CFBundleExecutable"], launcher_app.PROGRAM)
        self.assertEqual(plist["LSArchitecturePriority"], ["arm64", "x86_64"])
        self.assertTrue(plist["NSHighResolutionCapable"])

    def test_a_whole_signed_app_is_taken_and_a_part_missing_or_a_program_not_executable_refused(self):
        launcher_app.check_zip(self.write("whole.zip", zipped(self.whole)))
        with self.assertRaisesRegex(ValueError, "lacks"):
            launcher_app.check_zip(self.write("unsigned.zip", zipped(self.whole[:-1])))
        with self.assertRaisesRegex(ValueError, "not executable"):
            launcher_app.check_zip(self.write("modes.zip", zipped(self.whole, executable=False)))


if __name__ == "__main__":
    unittest.main()
