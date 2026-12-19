"""tools/stale_imports.py: an asset whose .import names a file missing from .godot/imported is stale; one without
its source (an asset not installed here) is not, or every start would import again for nothing."""
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
import stale_imports  # noqa: E402

IMPORT = '[remap]\n\nimporter="texture"\n\n[deps]\n\nsource_file="res://{source}"\ndest_files=["res://.godot/imported/{dest}"]\n'


class StaleImportsTest(unittest.TestCase):
    def setUp(self) -> None:
        self.dir = tempfile.TemporaryDirectory()
        self.root = self.dir.name
        os.makedirs(os.path.join(self.root, ".godot", "imported"))
        os.makedirs(os.path.join(self.root, "assets"))

    def tearDown(self) -> None:
        self.dir.cleanup()

    def asset(self, name: str, dest: str, source: bool = True, imported: bool = False) -> None:
        path = os.path.join(self.root, "assets", name)
        if source:
            open(path, "w").close()
        with open(path + ".import", "w") as handle:
            handle.write(IMPORT.format(source="assets/" + name, dest=dest))
        if imported:
            open(os.path.join(self.root, ".godot", "imported", dest), "w").close()

    def test_imported_asset_is_current(self) -> None:
        self.asset("a.jpg", "a.jpg-1.s3tc.ctex", imported=True)
        self.assertEqual(stale_imports.stale(self.root), [])
        self.assertEqual(stale_imports.main(["--root=" + self.root, "--quiet"]), 0)

    def test_changed_import_without_its_file_is_stale(self) -> None:
        self.asset("b.jpg", "b.jpg-2.s3tc.ctex")
        self.assertEqual(stale_imports.stale(self.root), ["assets/b.jpg"])
        self.assertEqual(stale_imports.main(["--root=" + self.root, "--quiet"]), 1)

    def test_a_name_with_a_space_is_read_whole(self) -> None:
        self.asset("Town Hall _01a.fbx", "Town Hall _01a.fbx-5.scn", imported=True)
        self.assertEqual(stale_imports.stale(self.root), [])
        self.asset("Town Gate _01a.fbx", "Town Gate _01a.fbx-6.scn")
        self.assertEqual(stale_imports.stale(self.root), ["assets/Town Gate _01a.fbx"])

    def test_asset_not_installed_is_not_stale(self) -> None:
        self.asset("c.glb", "c.glb-3.scn", source=False)
        self.assertEqual(stale_imports.stale(self.root), [])

    def test_folders_godot_skips_are_skipped(self) -> None:
        for marker in (".gdignore", "project.godot"):
            folder = os.path.join(self.root, "assets", "sub" + marker)
            os.makedirs(folder)
            open(os.path.join(folder, marker), "w").close()
            open(os.path.join(folder, "d.png"), "w").close()
            with open(os.path.join(folder, "d.png.import"), "w") as handle:
                handle.write(IMPORT.format(source="d.png", dest="d.png-4.ctex"))
        self.assertEqual(stale_imports.stale(self.root), [])


if __name__ == "__main__":
    unittest.main()
