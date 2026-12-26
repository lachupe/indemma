import json
import unittest
from pathlib import Path

from tests import test_land_package as package


def setUpModule():
    package.laid_package.cache_clear()
    unittest.addModuleCleanup(package.laid_package.cache_clear)


class PackageConflicts(unittest.TestCase):
    def setUp(self):
        self.fixture = package.LandPackage()
        self.addCleanup(self.fixture.doCleanups)
        self.fixture.setUp()

    def write(self, repo, path, value):
        target = repo / path
        target.parent.mkdir(parents=True, exist_ok=True)
        if target.is_symlink():
            target.unlink()
        if value is None:
            target.unlink()
        elif isinstance(value, Path):
            target.symlink_to(value)
        else:
            target.write_bytes(value)

    def prepare_conflict(self, files):
        fixture = self.fixture
        for path, (base, _, _) in files.items():
            self.write(fixture.home, path, base)
        fixture.commit(fixture.home, "shared base")
        package.git(fixture.home, "push", "-q", "origin", "main")
        for branch, side in (("feat/ours", 1), ("feat/theirs", 2)):
            work = fixture.tmp / branch.replace("/", "-")
            package.git(fixture.home, "worktree", "add", "-q", "-b", branch, str(work), "origin/main")
            for path, values in files.items():
                self.write(work, path, values[side])
            fixture.commit(work, "edit " + branch)
            package.git(work, "push", "-q", "origin", branch)
        return package.git(fixture.home, "rev-parse", "feat/theirs")

    def start_package(self):
        fixture = self.fixture
        (fixture.tmp / "land-red").touch()
        done, calls = fixture.run_package("pkg", "--alone", "feat/ours")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertIn("land", calls)
        (fixture.tmp / "land-red").unlink()
        return package.git(fixture.wt, "rev-parse", "HEAD")

    def assert_rejected(self, files, unresolved):
        theirs = self.prepare_conflict(files)
        before = self.start_package()
        fixture = self.fixture
        done, calls = fixture.run_package("--resume", "pkg", "feat/theirs")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertEqual(calls, [])
        self.assertEqual(package.git(fixture.wt, "rev-parse", "HEAD"), before)
        self.assertEqual(package.git(fixture.wt, "diff", "--name-only", "--diff-filter=U"), "")
        self.assertEqual(package.git(fixture.wt, "status", "--porcelain"), "")
        steps = fixture.steps("pkg")
        self.assertIn("resume branch feat/theirs has unresolved conflicts", steps)
        for path in unresolved:
            self.assertIn(path, steps)
        self.assertNotIn(theirs, (fixture.storage / "packages/pkg/merged-tips").read_text())

    def test_binary_conflict(self):
        self.assert_rejected({"shared.bin": (b"\0base", b"\0ours", b"\0theirs")}, ["shared.bin"])

    def test_text_conflict(self):
        self.assert_rejected({"shared.txt": (b"base\n", b"ours\n", b"theirs\n")}, ["shared.txt"])

    def test_mixed_binary_and_text_conflicts(self):
        self.assert_rejected({
            "shared.bin": (b"\0base", b"\0ours", b"\0theirs"),
            "shared.txt": (b"base\n", b"ours\n", b"theirs\n"),
        }, ["shared.bin", "shared.txt"])

    def test_symlink_conflict(self):
        self.assert_rejected({"shared.link": (Path("base"), Path("ours"), Path("theirs"))}, ["shared.link"])

    def test_modify_delete_conflict(self):
        self.assert_rejected({"shared.txt": (b"base\n", b"ours\n", None)}, ["shared.txt"])

    def test_delete_modify_conflict(self):
        self.assert_rejected({"shared.txt": (b"base\n", None, b"theirs\n")}, ["shared.txt"])

    def test_initial_package_drops_binary_conflict(self):
        fixture = self.fixture
        theirs = self.prepare_conflict({"shared.bin": (b"\0base", b"\0ours", b"\0theirs")})
        done, calls = fixture.run_package("pkg", "--alone", "feat/ours", "feat/theirs")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("land", calls)
        self.assertIn("DROPPED feat/theirs: conflicts in shared.bin", fixture.steps("pkg"))
        self.assertEqual((fixture.wt / "shared.bin").read_bytes(), b"\0ours")
        self.assertNotIn(theirs, (fixture.storage / "packages/pkg/merged-tips").read_text())
        self.assertEqual(package.git(fixture.wt, "rev-parse", "HEAD"), package.git(fixture.home, "rev-parse", "feat/ours"))

    def smoke_conflict(self, base, ours, theirs):
        fixture = self.fixture
        fixture.put(fixture.home, "tools/merge_allowlist.py", (package.ROOT / "tools/merge_allowlist.py").read_text())
        return {"tests/architecture_smoke.gd": (base, ours, theirs)}

    def test_explicit_smoke_merge_succeeds(self):
        fixture = self.fixture
        self.prepare_conflict(self.smoke_conflict(b"base\n", b"ours\n", b"theirs\n"))
        self.start_package()
        done, calls = fixture.run_package("--resume", "pkg", "feat/theirs")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("land", calls)
        self.assertEqual((fixture.wt / "tests/architecture_smoke.gd").read_bytes(), b"ours\ntheirs\n")

    def test_explicit_smoke_merge_refuses_markerless_modify_delete(self):
        self.assert_rejected(self.smoke_conflict(b"base\n", b"ours\n", None), ["tests/architecture_smoke.gd"])

    def test_explicit_smoke_merge_refuses_markerless_delete_modify(self):
        self.assert_rejected(self.smoke_conflict(b"base\n", None, b"theirs\n"), ["tests/architecture_smoke.gd"])

    def test_explicit_smoke_merge_refuses_markerless_binary(self):
        self.assert_rejected(self.smoke_conflict(b"\0base", b"\0ours", b"\0theirs"), ["tests/architecture_smoke.gd"])

    def test_explicit_smoke_merge_refuses_symlink(self):
        self.assert_rejected(self.smoke_conflict(Path("base"), Path("ours"), Path("theirs")), ["tests/architecture_smoke.gd"])

    def hand_layer(self):
        fixture = self.fixture
        fixture.put(fixture.home, "tools/hand_merge.py", (package.ROOT / "tools/hand_merge.py").read_text())
        return {
            "data/overlays/heights_hand.json": (
                b'{"rooms": {}}\n',
                b'{"rooms": {"1": {"height": 2}}}\n',
                b'{"rooms": {"2": {"height": 3}}}\n',
            ),
        }

    def test_explicit_hand_merge_succeeds(self):
        fixture = self.fixture
        self.prepare_conflict(self.hand_layer())
        self.start_package()
        done, calls = fixture.run_package("--resume", "pkg", "feat/theirs")
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertIn("land", calls)
        merged = json.loads((fixture.wt / "data/overlays/heights_hand.json").read_text())
        self.assertEqual(merged, {"rooms": {"1": {"height": 2}, "2": {"height": 3}}})
        self.assertIn("resolved by script: data/overlays/heights_hand.json", fixture.steps("pkg"))

    def test_explicit_resolution_does_not_authorize_an_unknown_conflict(self):
        files = self.hand_layer()
        files["shared.bin"] = (b"\0base", b"\0ours", b"\0theirs")
        self.assert_rejected(files, ["shared.bin"])


if __name__ == "__main__":
    unittest.main()
