import hashlib
import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import leaf_crown_sources as sources
import leaf_crowns as crowns

SIDE = 6


def surface(near):
    rows = range(SIDE + 1)
    corners = [(x / SIDE, y / SIDE) for y in rows for x in rows]
    faces = [face for y in range(SIDE) for x in range(SIDE) for at in [y * (SIDE + 1) + x]
             for face in ((at, at + 1, at + SIDE + 1), (at + 1, at + SIDE + 2, at + SIDE + 1))]
    return dict(p=[value for x, y in corners for value in (x, y, 0)], n=[0, 0, 1] * len(corners),
                uv=[value for corner in corners for value in corner],
                i=[at for face in faces[:None if near else len(faces) // 2] for at in face])


class LeafCrowns(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        root = Path(temp.name)
        self.folder = root / "authored"
        self.out = root / "assets/props/leaf-crowns"
        self.catalog = root / "data/asset-provenance.json"
        paths = patch.multiple(crowns, ROOT=root, OUT=self.out, PROVENANCE=self.catalog,
                               SPECIES={"sample": "Sample"})
        paths.start()
        self.addCleanup(paths.stop)
        self.source = "res://assets/props/kit/Sample.glb"
        self.lod = "res://assets/props/kit/Sample_LOD2.glb"
        pieces = root / "data/props/imported_pieces.json"
        pieces.parent.mkdir(parents=True)
        pieces.write_text(json.dumps({"pieces": {"tree": {"path": self.source, "lod": [self.lod]}}}))
        self.catalog.write_text(json.dumps({"packs": [{"id": "other"}]}))
        self.near = self.packet("sample", True)
        self.middle = self.packet("sample_mid", False)
        self.atlas = self.near.with_name("leaves.png")
        self.atlas.write_bytes(b"fixture atlas")
        self.manifest = self.folder / "crowns-build.json"

    def packet(self, stem, near):
        path = self.folder / stem / (stem + ".json")
        path.parent.mkdir(parents=True)
        data = dict(texture="assets/props/kit/Sample_Image_0.jpg", atlas="leaves.png",
                    wood=surface(near), leaves=dict(surface(near), c=[1, 1, 1, 1] * (SIDE + 1) ** 2))
        path.write_text(json.dumps(data))
        return path

    def prepare(self):
        crowns.prepare(self.folder, ["sample"])
        job, = json.loads(self.manifest.read_text())
        return job

    def test_prepare_selects_matching_pairs_and_optional_distant_geometry(self):
        job = self.prepare()
        self.assertEqual((job["source"], job["far"], job["distant"]), (self.source, self.lod, ""))
        self.assertEqual((job["near"], job["middle"]), (str(self.near), str(self.middle)))
        self.assertEqual((self.out / job["atlas"]).read_bytes(), self.atlas.read_bytes())
        self.assertFalse(crowns.texture_imports.breaks(self.out / "leaves.png.import", False, True))
        distant = self.packet("sample_far", False)
        self.assertEqual(self.prepare()["distant"], str(distant))

    def test_the_middle_wood_is_the_authored_one_only_where_it_looks_like_the_near_wood(self):
        most = 1 / crowns.MIDDLE_PIXELS
        job = self.prepare()
        wood = json.loads(Path(job["wood"]).read_text())["wood"]
        self.assertLess(len(wood["i"]), len(surface(True)["i"]))
        self.assertNotEqual(wood, surface(False))
        self.assertLessEqual(job["wood_error"], most)
        packet = json.loads(self.middle.read_text())
        packet["wood"] = dict(p=[0, 0, 0, 1, 0, 0, 0, 1, 0, 1, 1, 0], n=[0, 0, 1] * 4, uv=[0, 0, 1, 0, 0, 1, 1, 1], i=[0, 1, 2, 1, 3, 2])
        self.middle.write_text(json.dumps(packet))
        job = self.prepare()
        self.assertEqual(json.loads(Path(job["wood"]).read_text())["wood"], packet["wood"])
        self.assertLessEqual(job["wood_error"], most)

    def test_an_authored_middle_wood_without_the_thin_top_is_not_kept(self):
        packet = json.loads(self.near.read_text())
        wood = packet["wood"]
        first = len(wood["p"]) // 3
        wood["p"] += [0.5, 1, 0, 0.501, 1, 0, 0.5, 1.2, 0]
        wood["n"] += [0, 0, 1] * 3
        wood["uv"] += [0.5, 1, 0.501, 1, 0.5, 1.2]
        wood["i"] += [first, first + 1, first + 2]
        self.near.write_text(json.dumps(packet))
        packet = json.loads(self.middle.read_text())
        packet["wood"] = surface(True)
        self.middle.write_text(json.dumps(packet))
        wood = json.loads(Path(self.prepare()["wood"]).read_text())["wood"]
        self.assertGreater(max(wood["p"][1::3]), 1.2 - 1.2 * crowns.REACH / crowns.MIDDLE_PIXELS)

    def test_rejects_bad_packets_before_installing(self):
        original = self.middle.read_text()
        for part, key, bad in [("wood", "i", [0, 1, (SIDE + 1) ** 2]), ("leaves", "i", [0, 1]),
                               ("leaves", "c", [1] * 12), ("wood", "n", [float("inf")] * 12),
                               ("wood", "i", surface(True)["i"])]:
            with self.subTest(part=part, key=key, bad=bad):
                data = json.loads(original)
                data[part][key] = bad
                self.middle.write_text(json.dumps(data))
                with self.assertRaises(ValueError):
                    self.prepare()
                self.assertFalse(self.manifest.exists())
                self.assertFalse(self.out.exists())

    def test_rejects_mismatched_texture_and_atlas(self):
        original = self.middle.read_text()
        for key in ("texture", "atlas"):
            with self.subTest(key=key):
                data = json.loads(original)
                data[key] = "other.png"
                self.middle.write_text(json.dumps(data))
                with self.assertRaisesRegex(ValueError, key):
                    self.prepare()

    def test_record_updates_hashes_without_duplicate_files_or_packs(self):
        self.prepare()
        before = self.catalog.read_bytes()
        with self.assertRaises(FileNotFoundError):
            crowns.record(self.folder)
        self.assertEqual(self.catalog.read_bytes(), before)
        mesh = self.out / "Sample.res"
        for content in (b"first", b"rebuilt"):
            mesh.write_bytes(content)
            crowns.record(self.folder)
            other, pack = json.loads(self.catalog.read_text())["packs"]
            self.assertEqual(other, {"id": "other"})
            self.assertEqual(pack["id"], crowns.PACK)
            files = pack["files"]
            self.assertEqual(len(files), 2)
            for path in (mesh, self.out / self.atlas.name):
                raw = path.read_bytes()
                self.assertIn(dict(path=f"assets/props/leaf-crowns/{path.name}", bytes=len(raw),
                                   sha256=hashlib.sha256(raw).hexdigest()), files)

    def test_archive_round_trip_requires_distant_pair_and_rejects_changed_input(self):
        archive = self.folder / "inputs.zip"
        extracted = self.folder / "unpacked"
        with patch.object(sources, "SPECIES", crowns.SPECIES):
            self.prepare()
            with self.assertRaisesRegex(ValueError, "missing distant"):
                sources.pack(self.manifest, archive)
            self.packet("sample_far", False)
            self.prepare()
            sources.pack(self.manifest, archive)
            with ZipFile(archive) as packed:
                packed.extractall(extracted)
            sources.verify(extracted)
            (extracted / "sample/leaves.png").write_bytes(b"changed")
            with self.assertRaisesRegex(ValueError, "changed input"):
                sources.verify(extracted)
