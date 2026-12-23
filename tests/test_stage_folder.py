"""The planes stage's folder (bake/planes/stage_folder.py StageFolder) against a held WorldFolder: through any run of passes each reads the same and
the disk ends with the same bytes, while a document's text is parsed once a version and the land is packed once.

    python3 -m unittest tests.test_stage_folder
"""
import json
import os
import random
import tempfile
import unittest
from unittest import mock

import numpy as np

from bake.planes.stage_folder import StageFolder
from bake.shared import world_io
from bake.shared.world_io import WorldFolder

ROWS, COLUMNS = 24, 40
DOCUMENTS = ("heights.json", "surface.json", "water.json")
OFTEN_GONE = ("rock.bin", "massifs.json")
FACTS = {"height": ("min", "max"), "height_fine": ("min", "max", "sha256", "bytes")}


def made_up_world(root):
    fine = (np.arange(ROWS * COLUMNS, dtype=np.float32).reshape(ROWS, COLUMNS) / 7.0).astype(np.float16)
    meta = {"box": {"west": 0, "east": 4, "south": 0, "north": 2}, "height": {"file": "height.bin", "texels_per_room": 2, "width": COLUMNS // 4, "height": ROWS // 4},
            "height_fine": {"file": "height_fine.bin", "codec": "zstd", "width": COLUMNS, "height": ROWS}, "name": "Lhûn", "share": 0.1}
    folder = WorldFolder(root)
    folder.put_fine(fine, meta)
    folder.dump("world.json", meta, indent=1)
    folder.dump("heights.json", {"rooms": {str(k): {"floor": k * 0.5, "core": [k, k + 1]} for k in range(9)}})
    folder.dump("surface.json", {"plates": {str(k): {"f": 2.0 * k, "rim": [1.23456, 2.0]} for k in range(9)}})
    folder.dump("water.json", {"reaches": [], "rooms": {}})


def without_facts(meta):
    return dict(meta, **{part: {k: v for k, v in meta[part].items() if k not in names} for part, names in FACTS.items()})


class SameWorld(unittest.TestCase):
    def setUp(self):
        self.held = tempfile.TemporaryDirectory()
        self.addCleanup(self.held.cleanup)

    def two_worlds(self, name):
        roots = [os.path.join(self.held.name, name, side) for side in ("plain", "stage")]
        for root in roots:
            os.makedirs(root)
            made_up_world(root)
        return WorldFolder(roots[0], held=True), StageFolder(roots[1])

    def change_a_document(self, dice, worlds):
        name, room, value = dice.choice(DOCUMENTS), str(dice.randrange(12)), dice.choice((3, 4.0, 0.125, (1, 2.0), None, "déjà"))
        written = dice.random() < 0.6
        for world in worlds:
            doc = world.load(name)
            for row in [row for part in doc.values() if isinstance(part, dict) for row in part.values()]:
                row["seen"] = value
            doc.setdefault("rooms", {})[room] = {"value": value, "rim": [value]}
            if written:
                world.dump(name, doc, end="\n", separators=(",", ":"))

    def change_the_land(self, dice, worlds):
        j, i, by, last, kind = dice.randrange(ROWS), dice.randrange(COLUMNS), dice.uniform(-9.0, 9.0), dice.random() < 0.3, dice.choice((np.float16, np.float32))
        for world in worlds:
            meta = world.load("world.json")
            fine = np.array(world.fine).astype(kind)
            fine[j:, :i] += kind(by)
            meta["passes"] = meta.get("passes", 0) + 1.0
            if last or not isinstance(world, StageFolder):
                world.put_fine(fine, meta)
            else:
                world.keep_fine(fine)
            fine[:] = -1.0
            world.dump("world.json", meta, indent="\t", ensure_ascii=False)

    def change_the_files(self, dice, worlds):
        name, there, level = dice.choice(OFTEN_GONE), dice.random() < 0.6, dice.randrange(9)
        for world in worlds:
            if not there:
                world.remove(name)
            elif name.endswith(".json"):
                world.dump(name, {"level": level})
            else:
                world.put_raster(name, np.full((4, 4), level, np.uint8), 6)

    def read_the_same(self, plain, stage, packed):
        for name in DOCUMENTS:
            self.assertEqual(json.dumps(plain.load(name)), json.dumps(stage.load(name)))
            self.assertEqual(json.dumps(plain.json(name)), json.dumps(stage.json(name)))
            self.assertEqual(plain.read_bytes(name), stage.read_bytes(name))
        self.assertEqual(json.dumps(without_facts(plain.load("world.json"))), json.dumps(without_facts(stage.load("world.json"))))
        self.assertEqual((plain.fine.dtype, plain.fine.shape, plain.fine.tobytes()), (stage.fine.dtype, stage.fine.shape, stage.fine.tobytes()))
        self.assertFalse(stage.fine.flags.writeable)
        for name in OFTEN_GONE:
            self.assertEqual(plain.exists(name), stage.exists(name))
        if plain.exists("massifs.json"):
            self.assertEqual(plain.load("massifs.json"), stage.load("massifs.json"))
        else:
            self.assertRaises(FileNotFoundError, stage.load, "massifs.json")
        if packed:
            self.assertEqual(plain.coarse.tobytes(), stage.coarse.tobytes())
            for name in ("height_fine.bin", "height.bin"):
                self.assertEqual((plain.exists(name), plain.size(name), plain.read_bytes(name)), (stage.exists(name), stage.size(name), stage.read_bytes(name)))

    def test_any_run_of_passes_reads_the_same_and_leaves_the_same_files(self):
        for seed in range(40):
            dice = random.Random(seed)
            plain, stage = self.two_worlds(str(seed))
            for _ in range(dice.randrange(4, 14)):
                dice.choice((self.change_a_document, self.change_the_land, self.change_the_land, self.change_the_files))(dice, (plain, stage))
                self.read_the_same(plain, stage, dice.random() < 0.3)
                if dice.random() < 0.15:
                    self.assertEqual(plain.flush(), stage.flush())
            self.assertEqual(plain.flush(), stage.flush())
            names = sorted(os.listdir(plain.folder))
            self.assertEqual(names, sorted(os.listdir(stage.folder)))
            for name in names:
                with open(plain.path(name), "rb") as one, open(stage.path(name), "rb") as other:
                    self.assertEqual(one.read(), other.read(), "seed %d: %s" % (seed, name))

    def test_the_land_is_packed_once_and_a_text_parsed_once(self):
        _plain, stage = self.two_worlds("counted")
        with mock.patch.object(world_io, "encode_fine", wraps=world_io.encode_fine) as packs, mock.patch.object(world_io, "read_fine_grid", wraps=world_io.read_fine_grid) as unpacks, \
                mock.patch.object(world_io.json, "loads", wraps=json.loads) as parses:
            for _ in range(4):
                meta = stage.load("world.json")
                stage.keep_fine(np.array(stage.fine).astype(np.float32) + 1.0)
                stage.dump("world.json", meta, indent="\t", ensure_ascii=False)
                for _reader in range(3):
                    stage.load("heights.json")
            self.assertEqual((packs.call_count, unpacks.call_count, parses.call_count), (0, 1, 5))
            stage.put_fine(stage.fine, meta)
            stage.dump("world.json", meta, indent="\t", ensure_ascii=False)
            stage.flush()
            self.assertEqual(packs.call_count, 1)


if __name__ == "__main__":
    unittest.main()
