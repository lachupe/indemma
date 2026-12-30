"""FEAT.426: the macOS test app's data (tools/release/macapp/app_data.py): packed from a store's git objects at the
versions data/store.json records, the same bytes each time, unpacked only into the folders it names.

    python3 -m unittest tests.test_release_app_data
"""
import hashlib
import io
import json
import os
import subprocess
import sys
import tarfile
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools", "release", "macapp")]
import app_data  # noqa: E402
from tests.git_store_support import disable_git_store_maintenance  # noqa: E402


def git(repo, *args):
    return subprocess.run(["git", "-C", repo, *args], capture_output=True, text=True, check=True).stdout.strip()


class AppData(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        base = self.tmp.name
        self.store = os.path.join(base, "store")
        os.makedirs(self.store)
        git(self.store, "init", "-q")
        disable_git_store_maintenance(self.store)
        git(self.store, "config", "user.email", "t@example.org")
        git(self.store, "config", "user.name", "t")
        files = {"maps/current.txt": "m-1.xml\n", "maps/m-1.xml": "<map/>",
                 "packs/world-1/height.bin": "H"}
        sha = lambda text: hashlib.sha256(text.encode()).hexdigest()  # noqa: E731
        manifest = lambda **held: json.dumps({"files": {path: {"sha256": sha(text), "bytes": len(text)} for path, text in held.items()}})  # noqa: E731
        files["packs/world-1.json"] = manifest(**{"height.bin": "H"})
        for pack in app_data.PACKS:
            files[f"packs/{pack}/a.png"] = pack
            files[f"packs/{pack}/sub/b.png.import"] = pack + "i"
            files[f"packs/{pack}.json"] = manifest(**{"a.png": pack, "sub/b.png.import": pack + "i"})
        for path, text in files.items():
            os.makedirs(os.path.dirname(os.path.join(self.store, path)), exist_ok=True)
            with open(os.path.join(self.store, path), "w") as f:
                f.write(text)
        git(self.store, "add", "-A")
        git(self.store, "commit", "-q", "-m", "s")
        commit = git(self.store, "rev-parse", "HEAD")
        packs = {"world": {"folder": "data/world", "store": "packs/world-1", "sha256": sha(files["packs/world-1.json"]), "commit": commit}}
        for pack in app_data.PACKS:
            packs[pack] = {"folder": f"assets/{pack}", "store": f"packs/{pack}", "sha256": sha(files[f"packs/{pack}.json"])}
        self.checkout = os.path.join(base, "checkout")
        os.makedirs(os.path.join(self.checkout, "data"))
        with open(os.path.join(self.checkout, "data", "store.json"), "w") as f:
            json.dump({"commit": commit, "packs": packs}, f)
        self.parts = app_data.parts(self.checkout)

    def tearDown(self):
        self.tmp.cleanup()

    def tarball(self, name):
        path = os.path.join(self.tmp.name, name)
        app_data.pack(self.store, path, self.parts)
        return path

    def test_round_trip_and_same_bytes(self):
        a, b = self.tarball("a.tar.gz"), self.tarball("b.tar.gz")
        with open(a, "rb") as fa, open(b, "rb") as fb:
            self.assertEqual(fa.read(), fb.read())
        out = os.path.join(self.tmp.name, "out")
        count = app_data.unpack(a, out, app_data.ns.key_of(self.parts), self.parts)
        self.assertEqual(count, 2 + 2 * len(app_data.PACKS))
        with open(os.path.join(out, app_data.MAP)) as f:
            self.assertEqual(f.read(), "<map/>")
        with open(os.path.join(out, "assets", "nature", "sub", "b.png.import")) as f:
            self.assertEqual(f.read(), "naturei")
        self.assertTrue(os.path.isfile(os.path.join(out, "data", "world", "height.bin")))

    def test_a_picture_the_store_keeps_inside_its_model_is_packed(self):
        with open(os.path.join(self.store, "packs/nature/a.png"), "rb") as f:
            picture = f.read()
        whole = self.tarball("whole.tar.gz")
        with open(whole, "rb") as f:
            expected = f.read()
        with open(os.path.join(self.store, "packs/nature/tree.glb"), "wb") as f:
            f.write(b"model" + picture)
        with open(os.path.join(self.store, "packs/nature.inside.json"), "w") as f:
            json.dump({"a.png": {"glb": "tree.glb", "at": 5, "bytes": len(picture)}}, f)
        git(self.store, "rm", "-q", "packs/nature/a.png")
        git(self.store, "add", "-A")
        git(self.store, "commit", "-q", "-m", "inside")
        commit = git(self.store, "rev-parse", "HEAD")
        members = app_data.members(self.store, {**self.parts, "store_commit": commit})
        out = {path: app_data.content(self.store, *source) for path, *source in members}
        self.assertEqual(out["assets/nature/a.png"], picture)
        with tarfile.open(fileobj=io.BytesIO(expected)) as tar:
            held = {name: tar.extractfile(name).read() for name in tar.getnames() if name != "appdata-key.json"}
        self.assertEqual(out, held)
        with open(os.path.join(self.store, "packs/nature.inside.json"), "w") as f:
            json.dump({"a.png": {"glb": "tree.glb", "at": 4, "bytes": len(picture)}}, f)
        git(self.store, "commit", "-qam", "stale index")
        self.parts["store_commit"] = git(self.store, "rev-parse", "HEAD")
        with self.assertRaisesRegex(ValueError, "nature/a.png"):
            self.tarball("stale.tar.gz")
        os.remove(os.path.join(self.store, "packs/nature/tree.glb"))
        git(self.store, "add", "-A")
        git(self.store, "commit", "-q", "-m", "model gone")
        self.parts["store_commit"] = git(self.store, "rev-parse", "HEAD")
        with self.assertRaisesRegex(ValueError, "a.png"):
            self.tarball("broken.tar.gz")

    def test_another_pack_version_is_refused(self):
        self.parts["packs"]["ground"]["sha256"] = "0" * 64
        with self.assertRaises(ValueError):
            self.tarball("c.tar.gz")

    def test_other_key_and_stray_member_are_refused(self):
        a = self.tarball("a.tar.gz")
        out = os.path.join(self.tmp.name, "out")
        with self.assertRaises(ValueError):
            app_data.unpack(a, out, "f" * 64, self.parts)
        stray = os.path.join(self.tmp.name, "stray.tar.gz")
        with tarfile.open(stray, "w:gz") as tar:
            info = tarfile.TarInfo("src/evil.gd")
            info.size = 1
            tar.addfile(info, io.BytesIO(b"x"))
        with open(stray + ".sha256", "w") as f:
            f.write(app_data.ns.sha256_file(stray) + "  stray.tar.gz\n")
        with self.assertRaises(ValueError):
            app_data.unpack(stray, out, app_data.ns.key_of(self.parts), self.parts)
        self.assertFalse(os.path.exists(os.path.join(out, "src")))

    def test_key_follows_store_json(self):
        other = json.loads(json.dumps(self.parts))
        other["packs"]["nature"]["sha256"] = "1" * 64
        self.assertNotEqual(app_data.ns.key_of(self.parts), app_data.ns.key_of(other))
        self.assertTrue(app_data.asset_name(app_data.ns.key_of(self.parts)).startswith(app_data.PREFIX))


if __name__ == "__main__":
    unittest.main()
