"""The release set (FEAT.440 step 2, ADR 0196): which library files a release checkout holds, what pull takes away, what
push keeps, and the census check that names a used file the set lacks. Rules on scratch trees only, never today's lists.

    python3 -m unittest tests.test_release_set
"""
# reads: world
# guards: tools/release_set.py tools/store_check.py tools/asset_census.py data/release/*
import contextlib
import io
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import asset_census as ac  # noqa: E402
import release_set as rs  # noqa: E402
import store_check as sc  # noqa: E402


class Members(unittest.TestCase):
    def test_listed_files_bring_their_sidecar_and_the_licences_above_them(self):
        names = ["kit/a.glb", "kit/a.glb.import", "kit/b.glb", "kit/b.glb.import", "kit/README.md", "LICENSE.txt",
                 "other/README.md", "other/c.png"]
        self.assertEqual(rs.members(names, {"kit/a.glb"}),
                         {"kit/a.glb", "kit/a.glb.import", "kit/README.md", "LICENSE.txt"})

    def test_a_model_called_notice_is_not_a_licence_file(self):
        """Finding 7: Notice_Board.glb and its picture, import and low copies are models; documents stay licences."""
        for model in ("a/Notice_Board.glb", "a/Notice_Board_Image_0.jpg", "a/Notice_Board.glb.import", "a/Credits_1.2"):
            self.assertFalse(rs.is_licence(model), model)
        for doc in ("a/LICENSE.txt", "a/License", "a/README.md", "a/notice.html", "a/Credits.pdf", "a/.gdignore"):
            self.assertTrue(rs.is_licence(doc), doc)

    def test_a_listed_file_the_pack_lacks_is_not_held(self):
        self.assertEqual(rs.members(["a.png"], {"gone.png"}), set())

    def test_the_world_pack_and_a_pack_without_a_list_are_held_whole(self):
        root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, root)
        with mock.patch.dict(os.environ, {"MUME_STORE_SET": "release"}):
            self.assertEqual(rs.allowed(root, "world", ["x"]), {"x"})
            self.assertEqual(rs.allowed(root, "props", ["x", "y"]), {"x", "y"})
            rs.write(root, "props", "assets/props", ["x"])
            self.assertEqual(rs.allowed(root, "props", ["x", "y"]), {"x"})
        with mock.patch.dict(os.environ, {"MUME_STORE_SET": "library"}):
            self.assertEqual(rs.allowed(root, "props", ["x", "y"]), {"x", "y"})

    def test_a_written_list_reads_back_without_its_comments(self):
        root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, root)
        rs.write(root, "zones", "assets/zones", ["b.jpg", "a.jpg", "a.jpg"])
        self.assertEqual(rs.listed(root, "zones"), {"a.jpg", "b.jpg"})
        self.assertIsNone(rs.listed(root, "props"))


class Mode(unittest.TestCase):
    def test_a_checkout_is_release_until_made_library(self):
        root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, root)
        subprocess.run(["git", "init", "-q", root], check=True)
        env = {k: v for k, v in os.environ.items() if k != "MUME_STORE_SET"}
        with mock.patch.dict(os.environ, env, clear=True):
            self.assertEqual(rs.mode(root), "release")
            rs.set_mode(root, "library")
            self.assertEqual(rs.mode(root), "library")
            with self.assertRaises(ValueError):
                rs.set_mode(root, "everything")


class PullTakesAway(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.root)
        os.makedirs(os.path.join(self.root, "assets/props/kit"))
        self.patch = mock.patch.object(sc, "PACKS", (("props", "assets/props", None),))
        self.patch.start()
        self.addCleanup(self.patch.stop)

    def put(self, rel, data):
        with open(os.path.join(self.root, rel), "wb") as f:
            f.write(data)
        return {"sha256": __import__("hashlib").sha256(data).hexdigest(), "bytes": len(data)}

    def test_the_library_copy_goes_and_own_work_stays(self):
        files = {"kit/a.glb": self.put("assets/props/kit/a.glb", b"a"),
                 "kit/b.glb": self.put("assets/props/kit/b.glb", b"b")}
        files["kit/c.glb"] = {"sha256": "0" * 64, "bytes": 1}
        self.put("assets/props/kit/c.glb", b"c")       # differs from the library: this machine's own work
        sums = sc.Sums(self.root)
        gone, left = sc.take_away_outside(self.root, {"props": ({"folder": "assets/props"}, files, {"kit/a.glb"})}, sums)
        self.assertEqual(gone, 1)
        self.assertEqual(left, ["assets/props/kit/c.glb"])
        self.assertTrue(os.path.isfile(os.path.join(self.root, "assets/props/kit/a.glb")))
        self.assertFalse(os.path.exists(os.path.join(self.root, "assets/props/kit/b.glb")))

    def test_park_reports_every_file_outside_the_release_set_that_is_not_the_librarys_copy(self):
        """s1201a: pull --release makes the checkout exactly the release; the differing file and the one the library does
        not hold are listed to be parked (the caller keeps a copy first), the library's copy simply goes."""
        files = {"kit/a.glb": self.put("assets/props/kit/a.glb", b"a"), "kit/b.glb": self.put("assets/props/kit/b.glb", b"b")}
        files["kit/c.glb"] = {"sha256": "0" * 64, "bytes": 1}
        self.put("assets/props/kit/c.glb", b"c")       # differs from the library
        self.put("assets/props/kit/d.glb", b"d")       # the library does not hold it at all
        outside = {"props": ({"folder": "assets/props"}, files, {"kit/a.glb"})}
        gone, left = sc.take_away_outside(self.root, outside, sc.Sums(self.root))
        self.assertEqual((gone, left), (1, ["assets/props/kit/c.glb"]))   # the ordinary pull leaves d unnamed, c named
        self.put("assets/props/kit/b.glb", b"b")
        gone, left = sc.take_away_outside(self.root, outside, sc.Sums(self.root), park=True)
        self.assertEqual((gone, left), (1, ["assets/props/kit/c.glb", "assets/props/kit/d.glb"]))
        self.assertTrue(os.path.isfile(os.path.join(self.root, "assets/props/kit/d.glb")), "the caller keeps a copy, then removes")


class PushKeepsTheLibrary(unittest.TestCase):
    def test_a_release_checkout_sends_the_library_version_with_its_files_over_it(self):
        root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, root)
        os.makedirs(os.path.join(root, "assets/props"))
        with open(os.path.join(root, "assets/props/new.glb"), "wb") as f:
            f.write(b"new")
        library = {"old.glb": {"sha256": "1" * 64, "bytes": 3}}
        record = {"packs": {"props": {"folder": "assets/props", "store": "packs/props", "sha256": "x"}}}
        with mock.patch.object(sc, "PACKS", (("props", "assets/props", None),)), \
                mock.patch.object(sc, "load_record", return_value=record), \
                mock.patch.object(sc, "manifest_of", return_value=library), \
                mock.patch.dict(os.environ, {"MUME_STORE_SET": "release"}):
            pk = sc.Pack(root, "props", sc.Sums(root), repo="/nowhere")
            self.assertEqual(set(pk.files), {"new.glb", "old.glb"})
            self.assertEqual(pk.library_only, {"old.glb"})
            with mock.patch.dict(os.environ, {"MUME_STORE_SET": "library"}):
                self.assertEqual(set(sc.Pack(root, "props", sc.Sums(root), repo="/nowhere").files), {"new.glb"})


class OneModelOfAKit(unittest.TestCase):
    """The user, 2026-11-30: "the kits, do we have to deploy them fully even if we just use one model?" No: the release set
    is per file. A used model ships with what it needs (its textures, its .import, the scene that instances it, the
    folder's licence) and nothing else of its kit."""

    def test_one_used_model_ships_alone_with_what_it_needs(self):
        root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, root)
        kit = "assets/p/meshy-kit/"
        files = {"Rock.glb": b"glTF Rock_Image_0.png", "Rock_Image_0.png": b"png", "Rock.glb.import": b"",
                 "Tree.glb": b"glTF", "Tree_Image_0.png": b"png", "Tree.glb.import": b"", "Well.tscn": b"",
                 "README.md": b"# kit"}
        for name, data in files.items():
            os.makedirs(os.path.join(root, kit), exist_ok=True)
            with open(os.path.join(root, kit, name), "wb") as f:
                f.write(data)
        os.makedirs(os.path.join(root, "src"))
        with open(os.path.join(root, "src/room.gd"), "w") as f:
            f.write('const ROCK := "res://assets/p/meshy-kit/Rock.glb"\n')
        with contextlib.redirect_stderr(io.StringIO()):
            rows, _ = ac.census_of(root, [("p", "assets/p", None)], tracked=["src/room.gd"])
        used = {r["path"][len("assets/p/"):] for r in rows.values() if r["status"] == "used"}
        self.assertEqual(used, {"meshy-kit/Rock.glb", "meshy-kit/Rock_Image_0.png"})
        held = rs.members(["meshy-kit/" + n for n in files], used)
        self.assertEqual(held, {"meshy-kit/Rock.glb", "meshy-kit/Rock_Image_0.png", "meshy-kit/Rock.glb.import",
                                "meshy-kit/README.md"})


class PackerReadsTheSet(unittest.TestCase):
    def test_release_set_files_is_the_same_from_either_kind_of_checkout(self):
        root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, root)
        rs.write(root, "props", "assets/props", ["kit/a.glb"])
        record = {"packs": {"props": {"folder": "assets/props", "store": "packs/props"},
                            "world": {"folder": "data/world", "store": "packs/world-1", "branch": "world"}}}
        manifests = {"packs/props": {"kit/a.glb": {}, "kit/a.glb.import": {}, "kit/b.glb": {}},
                     "packs/world-1": {"height.bin": {}}}
        want = {"props": {"assets/props/kit/a.glb", "assets/props/kit/a.glb.import"}, "world": {"data/world/height.bin"}}
        for kind in ("release", "library"):
            with mock.patch.object(sc, "load_record", return_value=record), \
                    mock.patch.object(sc, "manifest_of", side_effect=lambda repo, e: manifests[e["store"]]), \
                    mock.patch.dict(os.environ, {"MUME_STORE_SET": kind}):
                self.assertEqual(sc.release_set_files(root, repo="/nowhere"), want)


class ModelImages(unittest.TestCase):
    """A model's texture in another folder (Kenney's Textures/colormap.png) is followed by its uri (2026-12-01: six were
    missing from the release, and the game logged 'Resource file not found')."""

    def test_glb_and_gltf_name_their_images(self):
        import json as js
        import struct
        doc = js.dumps({"asset": {"version": "2.0"}, "images": [{"uri": "Textures/colormap.png"}, {"uri": "data:image/png;base64,AA"},
                                                                {"uri": "My%20Skin.png"}, {"bufferView": 0}]}).encode()
        doc += b" " * (-len(doc) % 4)
        glb = b"glTF" + struct.pack("<II", 2, 20 + len(doc)) + struct.pack("<I", len(doc)) + b"JSON" + doc
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "barrel.glb")
            with open(path, "wb") as handle:
                handle.write(glb)
            self.assertEqual(ac.model_image_uris(path), ["Textures/colormap.png", "My Skin.png"])
            gltf = os.path.join(folder, "cart.gltf")
            with open(gltf, "wb") as handle:
                handle.write(doc)
            self.assertEqual(ac.model_image_uris(gltf), ["Textures/colormap.png", "My Skin.png"])
            self.assertEqual(ac.model_image_uris(os.path.join(folder, "none.glb")), [])

    def test_the_census_uses_a_texture_in_a_subfolder(self):
        import json as js
        import struct
        doc = js.dumps({"images": [{"uri": "Textures/colormap.png"}]}).encode()
        doc += b" " * (-len(doc) % 4)
        glb = b"glTF" + struct.pack("<II", 2, 20 + len(doc)) + struct.pack("<I", len(doc)) + b"JSON" + doc
        with tempfile.TemporaryDirectory() as root:
            os.makedirs(os.path.join(root, "assets/kit/Textures"))
            with open(os.path.join(root, "assets/kit/barrel.glb"), "wb") as handle:
                handle.write(glb)
            open(os.path.join(root, "assets/kit/Textures/colormap.png"), "wb").close()
            census = ac.Census(root, ["assets/kit/barrel.glb", "assets/kit/Textures/colormap.png"])
            census.use("assets/kit/barrel.glb", "src/x.gd", "test")
            census.drain()
            self.assertIn("assets/kit/Textures/colormap.png", census.parent)


class CensusCheck(unittest.TestCase):
    PACKS = [("p", "assets/p", None)]

    def setUp(self):
        self.root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.root)

    def rows(self, **status):
        return {"assets/p/" + k.replace("_", "."): {"pack": "p", "path": "assets/p/" + k.replace("_", "."), "status": v,
                                                     "reason": "names it"} for k, v in status.items()}

    def test_a_used_file_missing_from_the_set_fails_and_names_itself(self):
        rs.write(self.root, "p", "assets/p", ["a.glb"])
        fails, _ = ac.release_problems(self.rows(a_glb="used", b_glb="used"), self.root, self.PACKS, False)
        self.assertEqual(len(fails), 1)
        self.assertIn("assets/p/b.glb", fails[0])

    def test_a_listed_file_the_library_lacks_fails(self):
        rs.write(self.root, "p", "assets/p", ["a.glb", "gone.glb"])
        fails, _ = ac.release_problems(self.rows(a_glb="used"), self.root, self.PACKS, False)
        self.assertEqual(len(fails), 1)
        self.assertIn("gone.glb", fails[0])

    def test_an_unused_released_file_fails_unless_reserved(self):
        # FEAT.507 (the user, 2026-12-04: "do not push the models into the release"): nothing unused ships unnoticed.
        rs.write(self.root, "p", "assets/p", ["a.glb", "old.glb"])
        fails, _ = ac.release_problems(self.rows(a_glb="used", old_glb="unreferenced"), self.root, self.PACKS, False)
        self.assertEqual(len(fails), 1)
        self.assertIn("assets/p/old.glb", fails[0])
        rs.write(self.root, "p", "assets/p", ["a.glb", "old.glb"], {"old.glb": "the warrens (FEAT.242)"})
        fails, _ = ac.release_problems(self.rows(a_glb="used", old_glb="unreferenced"), self.root, self.PACKS, False)
        self.assertEqual(fails, [])

    def test_a_leftover_no_store_version_holds_is_a_note(self):
        # FEAT.507: the meshy-rustic *_Image_1.jpg a newer pack version dropped, still on one checkout's disk.
        rs.write(self.root, "p", "assets/p", ["a.glb"])
        rows = self.rows(a_glb="used", a_Image_1_jpg="used")
        fails, notes = ac.release_problems(rows, self.root, self.PACKS, False, library={"assets/p/a.glb": ("p", 1)})
        self.assertEqual(fails, [])
        self.assertTrue(any("leftovers" in n for n in notes), notes)
        fails, _ = ac.release_problems(rows, self.root, self.PACKS, False, library={"assets/p/a.glb": ("p", 1),
                                                                                    "assets/p/a.Image.1.jpg": ("p", 1)})
        self.assertEqual(len(fails), 1)

    def test_a_release_checkout_holding_an_unreleased_file_fails(self):
        rs.write(self.root, "p", "assets/p", ["a.glb"])
        os.makedirs(os.path.join(self.root, "assets/p"))
        open(os.path.join(self.root, "assets/p/b.glb"), "w").close()
        rows = self.rows(a_glb="used", b_glb="unreferenced")
        self.assertEqual(ac.release_problems(rows, self.root, self.PACKS, False)[0], [])
        fails, _ = ac.release_problems(rows, self.root, self.PACKS, True)
        self.assertEqual(len(fails), 1)
        self.assertIn("assets/p/b.glb", fails[0])

    def test_the_census_reads_a_library_file_the_checkout_lacks(self):
        lib = os.path.join(self.root, "store")
        os.makedirs(os.path.join(self.root, "src"))
        os.makedirs(lib)
        with open(os.path.join(self.root, "src/main.gd"), "w") as f:
            f.write('var m = load("res://assets/p/kit.tscn")\n')
        with open(os.path.join(lib, "kit.tscn"), "w") as f:
            f.write('[ext_resource path="res://assets/p/tex_rock.png"]\n')
        files = {"assets/p/kit.tscn": ("p", 10), "assets/p/tex_rock.png": ("p", 5)}
        where = {"assets/p/kit.tscn": os.path.join(lib, "kit.tscn")}
        with contextlib.redirect_stderr(io.StringIO()):
            rows, _ = ac.census_of(self.root, self.PACKS, tracked=["src/main.gd"], library=(files, where))
        self.assertEqual(rows["assets/p/kit.tscn"]["status"], "used")
        self.assertEqual(rows["assets/p/tex_rock.png"]["status"], "used")


if __name__ == "__main__":
    unittest.main()
