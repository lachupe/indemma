"""The house material table and the pack data/store.json records hold the same layers (tools/house_pack.py)."""
# guards: data/house_kit/materials.json, data/store.json, tools/house_pack.py
import copy
import json
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, "tools"))
import house_pack  # noqa: E402

TABLE = {"pack": {"albedo": "a.webp", "normals": "n.webp", "columns": 2, "size": 8},
         "layers": [{"id": "lime", "make": {"mean": "ffffff"}}, {"id": "oak"}, {"id": "slate"}]}
CUT = "[params]\n\nslices/horizontal=2\nslices/vertical=2\n"


class HousePack(unittest.TestCase):
    def checkout(self, table=TABLE):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        os.makedirs(os.path.join(folder.name, "data", "house_kit"))
        os.makedirs(os.path.join(folder.name, "pack"))
        self.write(folder.name, table)
        for name in ("a.webp", "n.webp"):
            for tail, text in (("", name), (".import", CUT)):
                with open(os.path.join(folder.name, "pack", name + tail), "w", encoding="utf-8") as handle:
                    handle.write(text)
        house_pack.stamp(os.path.join(folder.name, "pack"), table)
        return folder.name

    def write(self, root, table):
        with open(os.path.join(root, house_pack.TABLE), "w", encoding="utf-8") as handle:
            json.dump(table, handle)

    def changed(self):
        fewer, swapped, renamed, regraded, wider = (copy.deepcopy(TABLE) for _ in range(5))
        fewer["layers"].pop()
        swapped["layers"].reverse()
        renamed["layers"][1]["id"] = "elm"
        regraded["layers"][0]["make"]["mean"] = "eeeeee"
        wider["pack"]["columns"] = 3
        return {"count": fewer, "order": swapped, "name": renamed, "make": regraded, "columns": wider}

    def test_a_table_that_moved_on_from_the_recorded_pack_is_refused(self):
        root = self.checkout()
        record = {"packs": {house_pack.PACK: {"made_of": house_pack.held(root, "pack")[0]}}}
        self.assertEqual(house_pack.faults(root, record), [])
        for what, table in self.changed().items():
            self.write(root, table)
            self.assertTrue(house_pack.faults(root, record), what)

    def test_a_record_that_names_no_layers_is_refused(self):
        self.assertTrue(house_pack.faults(self.checkout(), {"packs": {house_pack.PACK: {}}}))

    def test_a_pack_is_sent_only_with_its_own_pictures_table_and_cut(self):
        self.assertEqual(house_pack.held(self.checkout(), "pack")[1], [])
        for name, text in (("a.webp", "other"), ("n.webp.import", CUT.replace("vertical=2", "vertical=3"))):
            root = self.checkout()
            with open(os.path.join(root, "pack", name), "w", encoding="utf-8") as handle:
                handle.write(text)
            self.assertTrue(house_pack.held(root, "pack")[1], name)
        for what, table in self.changed().items():
            root = self.checkout()
            self.write(root, table)
            self.assertTrue(house_pack.held(root, "pack")[1], what)

    def test_the_repositorys_table_is_the_recorded_packs(self):
        record = house_pack.read(os.path.join(ROOT, "data", "store.json"))
        self.assertEqual(house_pack.faults(ROOT, record), [])


if __name__ == "__main__":
    unittest.main()
