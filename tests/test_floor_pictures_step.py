# tier: slow
import hashlib
import json
import os
import shutil
import sys
import tempfile
import unittest
from unittest import mock

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake import recipe  # noqa: E402
from bake.floor_pictures import export, file, kinds, materials, picture, produce, renderer  # noqa: E402
from bake.shared import game_file, piece_runner  # noqa: E402
from bake.shared.store import Store  # noqa: E402

GRASS = [0.396, 0.408, 0.353, 1.0]
CELL_GRASS = [0.408, 0.42, 0.361, 1.0]
CELL_FOREST = [0.294, 0.322, 0.271, 2.0]
SHORE = [0.271, 0.318, 0.306]


def room(**over):
    held = {"key": "1", "hidden": False, "lift": 0.0, "terrain_type": 0, "ground_color": GRASS, "map_origin": [2560.0, 912.0],
            "room_scale": [1.0, 1.0], "road_partner_styles": [-1.0] * 4}
    held.update(over)
    return held


def road(origin=(2560.0, 912.0), widths=(3.6, 0.0, 3.6, 0.0)):
    return room(map_origin=list(origin), road_widths=list(widths), edge_widths=list(widths), road_styles=[1.0] * 4, road_offsets=[0.0] * 4)


def border():
    return room(terrain_type=1, ground_color=CELL_FOREST[:3] + [1.0], map_origin=[1392.0, 1168.0], cell_blend=True,
                cell_grounds=CELL_GRASS * 4 + CELL_FOREST + CELL_GRASS * 4)


def shore():
    return room(terrain_type=4, ground_color=SHORE + [1.0], map_origin=[832.0, 1360.0], water_edges=[1.0] * 4, land_cells=256, water_near=True,
                cell_blend=True, cell_grounds=(SHORE + [5.0]) * 5 + [0.337, 0.38, 0.361, 6.0] + (SHORE + [5.0]) * 2 + [0.4, 0.42, 0.353, 1.0])


def plain():
    return room(terrain_type=2, ground_color=[0.412, 0.408, 0.439, 1.0], map_origin=[448.0, 784.0])


def sea_bottom():
    return room(terrain_type=7, map_origin=[100.0, 100.0])


def entry(held):
    raw = game_file.encode(held, native=True)
    return {"digest": hashlib.sha256(raw).hexdigest(), "raw": raw.hex(), "asks": [], "others": []}


def fast_draw(task):
    digest, p, stamp = task
    if not any(w > 0 for w in p.get("road_widths", [])) and p["terrain_type"] < 4 and not p.get("cell_blend"):
        return digest, picture.none_needed("fast", stamp)
    where = np.full((32, 32, 4), 255, np.uint8)
    where[..., 0] = int(digest[:2], 16)
    shade = np.full((32, 32, 4), 128, np.uint8)
    shade[..., 0] = 140
    quality = {"ids": [(int(p["terrain_type"]), 0.4, 0.4, 0.35)], "C": 1, "D": None, "more": (False, False)}
    return digest, picture.pack(where, shade, quality, 0, "fast", stamp)


class Step(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.store = Store(os.path.join(self.tmp.name, "pieces.sqlite"))
        self.addCleanup(self.store.close)

    def put(self, rooms):
        with self.store.tx() as tx:
            for name in tx.keys(kinds.NUMBERS):
                if name not in rooms:
                    tx.remove(kinds.NUMBERS, name, "room_tiles")
            for name, held in rooms.items():
                tx.put(kinds.NUMBERS, name, entry(held), "room_tiles")

    def rows(self):
        reader = self.store.reader()
        return {key: reader.get_bytes(kinds.PICTURE, key) for key in reader.keys(kinds.PICTURE)}

    def run_step(self, workers=1):
        said = []
        return produce.run(self.store, workers, said.append), said

    def run_fast(self, workers=1, limit=None):
        said = []
        with mock.patch.object(produce, "mesa_version", return_value="fast"), \
                mock.patch.object(produce, "draw", fast_draw):
            return produce.run(self.store, workers, said.append, limit=limit), said


class Drawing(Step):
    @classmethod
    def setUpClass(cls):
        cls.shared_tmp = tempfile.TemporaryDirectory()
        cls.base_path = os.path.join(cls.shared_tmp.name, "base.sqlite")
        base_store = Store(cls.base_path)
        try:
            rooms = {"1": road(), "2": border(), "3": shore(), "4": plain(), "5": sea_bottom()}
            with base_store.tx() as tx:
                for name, held in rooms.items():
                    tx.put(kinds.NUMBERS, name, entry(held), "room_tiles")
            cls.base_saved = produce.run(base_store, 1, lambda line: None)
            reader = base_store.reader()
            cls.base_rows = {key: reader.get_bytes(kinds.PICTURE, key) for key in reader.keys(kinds.PICTURE)}
            cls.mesa = picture.unpack(next(iter(cls.base_rows.values())))[0]["mesa"]
        finally:
            base_store.close()
        multi_path = os.path.join(cls.shared_tmp.name, "multi.sqlite")
        multi_store = Store(multi_path)
        try:
            with multi_store.tx() as tx:
                for name, held in (("1", road()), ("2", border()), ("3", shore()), ("4", plain())):
                    tx.put(kinds.NUMBERS, name, entry(held), "room_tiles")
            with mock.patch.object(produce, "mesa_version", return_value=cls.mesa):
                produce.run(multi_store, 8, lambda line: None)
            reader = multi_store.reader()
            cls.multi_rows = {key: reader.get_bytes(kinds.PICTURE, key) for key in reader.keys(kinds.PICTURE)}
            cls.multi_code = json.loads(reader.step(produce.STEP)["code"])
        finally:
            multi_store.close()

    @classmethod
    def tearDownClass(cls):
        cls.shared_tmp.cleanup()

    def copy_base(self):
        self.store.close()
        path = os.path.join(self.tmp.name, "copied.sqlite")
        shutil.copyfile(self.base_path, path)
        self.store = Store(path)
        self.addCleanup(self.store.close)

    def test_rooms_with_something_to_say_get_pictures_and_the_others_a_row_that_needs_none(self):
        self.assertEqual(self.base_saved, 4)
        self.assertEqual(len(self.base_rows), 4)
        flags = sorted(picture.unpack(piece)[0]["flags"] for piece in self.base_rows.values())
        self.assertEqual(flags[0], 0)
        self.assertTrue(all(flag & picture.WHERE for flag in flags[1:]))

    def test_nothing_changed_wakes_none_and_one_changed_room_wakes_one(self):
        self.put({"1": road(), "2": plain()})
        self.run_fast()
        before = self.rows()
        self.assertEqual(self.run_fast()[0], 0)
        self.put({"1": road(widths=(2.4, 0.0, 2.4, 0.0)), "2": plain()})
        self.assertEqual(self.run_fast()[0], 1)
        after = self.rows()
        self.assertEqual(len(after), 2)
        self.assertEqual(len(set(before) & set(after)), 1)

    def test_a_row_no_room_uses_any_more_goes(self):
        self.put({"1": road(), "2": plain()})
        self.run_fast()
        self.put({"2": plain()})
        self.assertEqual(self.run_fast()[0], 0)
        self.assertEqual(len(self.rows()), 1)

    def test_one_and_eight_workers_give_the_same_bytes(self):
        self.assertEqual(self.base_rows, self.multi_rows)

    def test_a_stopped_run_goes_on_with_what_was_saved(self):
        self.put({"1": road(), "2": border(), "3": shore()})
        self.run_fast(limit=1)
        self.assertEqual(len(self.rows()), 1)
        self.assertEqual(self.run_fast()[0], 2)

    def test_the_record_holds_the_code_that_drew_also_a_workers(self):
        for name in ("floor_pictures/produce.py", "floor_pictures/room.py", "floor_pictures/renderer.py", "floor_pictures/picture.py", "shared/game_file.py"):
            self.assertTrue(any(held.endswith(name) for held in self.multi_code), (name, sorted(self.multi_code)))

    def test_changed_code_draws_every_picture_again_also_after_a_stop(self):
        self.put({"1": road(), "2": border(), "3": shore()})
        self.run_fast()
        before = self.rows()
        with self.store.tx() as tx:
            recorded = json.loads(tx.step(produce.STEP)["code"])
            name = next(held for held in recorded if held.endswith("floor_pictures/produce.py"))
            tx.set_step(produce.STEP, json.dumps({**recorded, name: "another sum"}))
        self.run_fast(limit=1)
        self.assertEqual(len(self.rows()), 1)
        self.assertEqual(self.run_fast()[0], 2)
        self.assertEqual(self.rows(), before)

    def test_a_redraw_writes_what_it_drew(self):
        self.put({"1": road()})
        self.run_fast()
        (digest, piece), = self.rows().items()
        with mock.patch.object(produce, "stamp_of", return_value="other"):
            self.run_fast()
        again = self.rows()[digest]
        self.assertEqual(picture.unpack(again)[1], picture.unpack(piece)[1])
        self.assertEqual(picture.unpack(again)[0]["stamp"], "other")

    def test_a_kind_the_table_lacks_stops_the_step_with_a_sentence(self):
        self.put({"1": room(terrain_type=1, cell_blend=True, cell_grounds=CELL_GRASS[:3] + [40.0] + CELL_FOREST * 8)})
        with mock.patch.object(produce, "mesa_version", return_value=self.mesa), \
                self.assertRaisesRegex(materials.MissingMaterial, "ground kind 39 is not in the table"):
            self.run_step()

    def test_a_road_style_the_table_lacks_stops_the_step_with_a_sentence(self):
        held = road()
        held["road_styles"] = [9.0] * 4
        self.put({"1": held})
        with mock.patch.object(produce, "mesa_version", return_value=self.mesa), \
                self.assertRaisesRegex(materials.MissingMaterial, "road style 9 is not in the table"):
            self.run_step()

    def test_a_missing_renderer_fails_with_a_clear_sentence(self):
        self.put({"1": road()})
        with mock.patch.object(renderer.C, "CDLL", side_effect=OSError("no")), self.assertRaisesRegex(renderer.NoSoftwareRenderer, "Mesa's software renderer"):
            self.run_step()


HELDS = [road(), road((2576.0, 912.0)), road((2560.0, 912.0), (0.0, 3.6, 0.0, 3.6)), road((2560.0, 928.0), (0.0, 3.6, 0.0, 3.6))]


def drawn_pair(index):
    return produce.pictures().room(dict(produce.parameters(entry(HELDS[index]))))[:2]


class Neighbours(unittest.TestCase):
    def test_pictures_of_neighbours_agree_within_one_step_at_shared_edges(self):
        found = {}
        piece_runner.as_done(drawn_pair, [0, 1, 2, 3], 1, lambda item, value: found.__setitem__(item, value), step="test", isolate=True)
        centre, east, north_south, south = (found[index] for index in range(4))
        for index in range(2):
            self.assertLessEqual(np.abs(centre[index][:, -1].astype(int) - east[index][:, 0].astype(int)).max(), 1)
            self.assertLessEqual(np.abs(north_south[index][-1].astype(int) - south[index][0].astype(int)).max(), 1)


def drawn_planes(index):
    where, shade, _, _ = produce.pictures().room(dict(produce.parameters(entry(VARIANTS[index]))))
    return where, shade


def paved(**over):
    return room(terrain_type=3, ground_color=[0.412, 0.408, 0.439, 1.0], map_origin=[448.0, 784.0], road_widths=[3.6, 0.0, 3.6, 0.0],
                edge_widths=[3.6, 0.0, 3.6, 0.0], road_styles=[3.0] * 4, road_offsets=[0.0] * 4, **over)


VARIANTS = [border(), {**border(), "weathered": True}, paved(), paved(floor_kind=3)]


class Worn(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.found = {}
        piece_runner.as_done(drawn_planes, [0, 1, 2, 3], 1, lambda item, value: cls.found.__setitem__(item, value), step="test", isolate=True)

    def test_a_weathered_room_breaks_the_join_between_its_grounds(self):
        plain_where, worn_where = self.found[0][0], self.found[1][0]
        self.assertGreater(int(np.abs(plain_where[..., 0].astype(int) - worn_where[..., 0].astype(int)).max()), 40)

    def test_a_paved_road_is_drawn_only_where_the_floor_is_no_laid_stone(self):
        self.assertEqual(int(self.found[2][0][..., 1].max()), 0)
        self.assertGreater(int(self.found[3][0][..., 1].max()), 200)

    def test_the_table_rows_follow_the_numbers_the_game_reads(self):
        table = materials.table()
        look = materials.Look
        self.assertEqual(table.own_name(look({"terrain_type": 3})), "paving")
        self.assertEqual(table.own_name(look({"terrain_type": 3, "floor_kind": 1})), "planks")
        self.assertEqual(table.own_name(look({"terrain_type": 3, "floor_kind": 7})), "rock")
        self.assertEqual(table.own_name(look({"terrain_type": 3, "floor_kind": 7, "smooth_rock": True})), "smooth_rock")
        self.assertEqual(table.own_name(look({"terrain_type": 3, "culture_floor": 2})), "dwarven_tiles")
        self.assertEqual(table.own_name(look({"terrain_type": 4, "floor_kind": 10})), "wet_gravel")
        self.assertEqual(table.own_name(look({"terrain_type": 5, "floor_kind": 10})), "marsh")
        self.assertEqual(table.road_name(3, look({"terrain_type": 3, "floor_kind": 1})), "setts_road")
        self.assertEqual(table.road_name(3, look({"terrain_type": 0})), "field")
        self.assertEqual(table.road_name(3, look({"terrain_type": 3, "floor_kind": 0})), "paving")
        worn = look({"terrain_type": 0, "weathered": True})
        plain_row, worn_row = table.row("grass", look({"terrain_type": 0})), table.row("grass", worn)
        self.assertNotEqual(plain_row, worn_row)
        self.assertEqual(table.row("rock", worn), table.row("rock", look({"terrain_type": 2})))
        water = look({"terrain_type": 4, "weathered": True})
        self.assertTrue(water.worn)
        self.assertEqual(table.row("sand", water), table.row("sand_worn", look({"terrain_type": 0})))
        self.assertEqual(table.worn_name(table.ground_name(9, water), water), "sand_worn")
        culture = look({"terrain_type": 3, "culture_floor": 1, "weathered": True})
        self.assertEqual(table.road_name(3, culture), "grass")
        self.assertEqual(list(table.flat_road(3, culture)), list(table.row("grass", look({"terrain_type": 0}))["colour"]))
        self.assertIn("grass", table.key(set(), {3}, culture))


class Writer(Step):
    def test_the_file_the_export_writes_reads_back_through_the_layout(self):
        self.put({"1": road(), "2": plain()})
        self.run_fast()
        folder = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, folder)
        self.assertTrue(export.run(self.store, folder, lambda line: None))
        self.assertFalse(export.run(self.store, folder, lambda line: None))
        with mock.patch.object(file, "pack_file", return_value=b"other"):
            self.assertTrue(export.run(self.store, folder, lambda line: None))
        self.assertTrue(export.run(self.store, folder, lambda line: None))
        with open(os.path.join(folder, kinds.OUT), "rb") as handle:
            data = handle.read()
        layout = kinds.layout()
        self.assertEqual(data[:4], layout["magic"].encode())
        count = int.from_bytes(data[8:12], "little")
        self.assertEqual(count, 2)
        found = [file.unpack_row(layout, data[12 + i * 80:12 + (i + 1) * 80]) for i in range(count)]
        self.assertEqual([row["digest"] for row in found], sorted(row["digest"] for row in found))
        drawn = [row for row in found if row["flags"]]
        self.assertEqual(len(drawn), 1)
        row = drawn[0]
        from compression import zstd
        raw = zstd.decompress(data[row["offset"]:row["offset"] + row["length"]])
        sizes = file.levels(row["width"], row["height"], layout["mip_least_side"])
        self.assertEqual(len(sizes), row["mips"])
        planes = bin(row["flags"] & (picture.WHERE | picture.SHADE)).count("1")
        self.assertEqual(len(raw), planes * sum(w * h * 4 for w, h in sizes))
        self.assertEqual([row["offset"] for row in found if not row["flags"]], [0])


class Registry(unittest.TestCase):
    def test_the_steps_are_in_the_recipe(self):
        self.assertIn(("store", kinds.PICTURE), recipe.RELEASE_STEPS["8u"].writes)
        self.assertIn(("store", kinds.NUMBERS), recipe.RELEASE_STEPS["8u"].reads)
        self.assertIn(("8ue", kinds.OUT), recipe.RELEASE_FILES)


if __name__ == "__main__":
    unittest.main()
