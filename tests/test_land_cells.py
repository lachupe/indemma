"""The cell facts (bake/edge_land/land_cells.py, FEAT.586): a cell is sea when the mean blue of its classes texels reaches the sea's cut, land when
the drawn land at its middle is over 0.5; a cell outside the box is neither. The edge step's bank, land and sea questions are answered
from the stage's pieces (bake/edge_land/answers.py).

    python3 -m unittest tests.test_land_cells
"""
import os
import sys
import tempfile
import unittest

import numpy as np

TESTS = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(TESTS), TESTS]
from bake.land_fixture import write_land  # noqa: E402
from bake.shared import land_codecs  # noqa: E402
from bake.edge_land import answers  # noqa: E402
from bake.edge_land import land_cells, land_cells_step, side_banks
from bake.inputs import room_reading
from bake.shared import game_file, keys as keys_mod, tile_keep  # noqa: E402
from bake.shared.dirty import Dirty  # noqa: E402
from bake.shared.world_io import as_folder  # noqa: E402
from test_transform_rules import put_map, write_inputs  # noqa: E402
from bake.edge_land.land_cells import LandCells, NoLand  # noqa: E402
from bake.shared.store import Store  # noqa: E402

BOX = (0, 4, -1, 1)


class Cells(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)

    def land(self, **kw):
        return LandCells(write_land(os.path.join(self.tmp.name, "land"), BOX, **kw))

    def test_sea_is_the_mean_of_the_cells_texels_at_the_cut(self):
        sea = round(land_codecs.READ_SEA * 255)
        cells = self.land(water={(0, 0): 255, (1, 0): [255, 255, 255, 0], (2, 0): [sea + 1] * 4, (3, 0): [sea - 2] * 4, (4, 1): 200})
        said = cells.sea(np.array([0, 1, 2, 3, 4, 0]), np.array([0, 0, 0, 0, 1, 1]))
        self.assertEqual(said.tolist(), [True, False, True, False, False, False])

    def test_land_is_the_drawn_land_over_half(self):
        cells = self.land(heights={(1, 0): 3.0, (2, 0): 0.25, (3, 1): 0.75})
        self.assertEqual(cells.land(np.array([1, 2, 3, 0]), np.array([0, 0, 1, -1])).tolist(), [True, False, True, False])

    def test_outside_the_box_is_neither(self):
        cells = self.land(heights={(4, 1): 9.0}, water={(4, 1): 255})
        self.assertEqual(cells.land(np.array([5, -1]), np.array([1, 0])).tolist(), [False, False])
        self.assertEqual(cells.sea(np.array([5, 0]), np.array([1, 2])).tolist(), [False, False])

    def test_a_folder_without_fine_land_is_refused(self):
        folder = os.path.join(self.tmp.name, "bare")
        os.makedirs(folder)
        with open(os.path.join(folder, "world.json"), "w") as handle:
            handle.write('{"box": {"west": 0, "east": 1, "south": 0, "north": 1}}')
        with self.assertRaises(NoLand):
            LandCells(folder)


class File(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.folder = write_land(os.path.join(self.tmp.name, "land"), (-40, 3, -2, 33), heights={(-40, 33): 2.0, (3, -2): 1.0, (0, 0): 0.2},
                                 water={(-40, 33): 255, (1, 1): 255})

    def read(self, spec):
        import zlib
        with open(os.path.join(self.folder, spec["file"]), "rb") as handle:
            bits = np.frombuffer(zlib.decompress(handle.read()), np.uint8).reshape(spec["height"], spec["width"])
        return bits

    def test_the_file_holds_each_cells_facts_rows_north_to_south(self):
        cells = LandCells(self.folder)
        store = Store(os.path.join(self.tmp.name, "store.sqlite"))
        self.addCleanup(store.close)
        bits = self.read(land_cells_step.run(self.folder, "land", store, say=lambda *_: None))
        self.assertEqual(bits.shape, (36, 44))
        ys, xs = np.meshgrid(np.arange(33, -3, -1), np.arange(-40, 4), indexing="ij")
        sea, land = cells.sea(xs.ravel(), ys.ravel()), cells.land(xs.ravel(), ys.ravel())
        self.assertEqual((bits.ravel() & land_cells.SEA != 0).tolist(), sea.tolist())
        self.assertEqual((bits.ravel() & land_cells.LAND != 0).tolist(), land.tolist())
        read = land_cells.CellFile(self.folder)
        self.assertEqual(read.sea(xs.ravel(), ys.ravel()).tolist(), sea.tolist())
        self.assertEqual(read.land(xs.ravel(), ys.ravel()).tolist(), land.tolist())
        self.assertEqual(read.land(np.array([4, -41]), np.array([0, 0])).tolist(), [False, False])
        self.assertEqual(bits[0, 0], land_cells.SEA | land_cells.LAND)
        self.assertEqual(bits[35, 43], land_cells.LAND)

    def test_a_stages_tiles_are_its_own_pieces(self):
        store = Store(os.path.join(self.tmp.name, "store.sqlite"))
        self.addCleanup(store.close)
        first = land_cells_step.run(self.folder, "land", store, say=lambda *_: None)
        second = land_cells_step.run(self.folder, "world", store, say=lambda *_: None)
        self.assertEqual(first["sha256"], second["sha256"])
        for stage in ("land", "world"):
            keys = store.db.execute("SELECT key FROM piece WHERE kind=?", (land_cells_step.kind(stage),)).fetchall()
            self.assertEqual(len(keys), len(LandCells(self.folder).tiles()))
        self.assertEqual(store.db.execute("SELECT count(*) FROM piece WHERE kind=?", (land_cells_step.KIND,)).fetchone()[0], 0)
        kinds = {kind for (kind,) in store.db.execute("SELECT DISTINCT kind FROM piece")}
        self.assertEqual({kind for kind in kinds if kind.endswith(".code")}, {"land_cells.land.code", "land_cells.world.code"})
        steps = {name for (name,) in store.db.execute("SELECT name FROM step")}
        self.assertTrue({"land_cells.land", "land_cells.world"} <= steps and "land_cells" not in steps, steps)

    def test_a_tile_the_box_meets_and_the_pieces_lack_is_refused(self):
        cells = LandCells(self.folder)
        tiles = cells.tiles()
        tiles.pop(sorted(tiles)[0])
        with self.assertRaises(land_cells.TilesShort):
            land_cells.write(self.folder, cells.box, tiles)


class Banks(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)

    def test_a_side_is_the_rooms_own_row_else_the_first_room_besides_back_row(self):
        banks = {"1": {"e": "cut"}, "2": {"w": "bar", "s": "cut"}, "5": {"w": "cut"}}
        beside = {"1": [[], [], ["2"], []], "2": [["1"], [], [], []], "3": [[], [], ["5", "2"], []], "4": [[], [], [], []]}
        self.assertEqual(side_banks.table(banks, beside), {"1": ["", "", "cut", ""], "2": ["bar", "", "", "cut"], "3": ["", "", "cut", ""],
                                                           "5": ["cut", "", "", ""]})

    def test_a_stages_rooms_are_its_own_pieces_and_the_game_file_holds_them(self):
        store = Store(os.path.join(self.tmp.name, "store.sqlite"))
        self.addCleanup(store.close)

        def put(stage, made):
            return side_banks.put(stage, made, side_banks.pieces(stage, store), say=lambda *_: None)

        land = put("land", {"1": ["", "", "cut", ""], "2": ["bar", "", "", ""]})
        world = put("world", {"1": ["", "", "bar", ""]})
        self.assertEqual((sorted(land), sorted(world)), (["1", "2"], ["1"]))
        kinds = {kind for (kind,) in store.db.execute("SELECT DISTINCT kind FROM piece")}
        self.assertEqual({kind for kind in kinds if kind.endswith(".code")}, {"side_bank.land.code", "side_bank.world.code"})
        again = put("land", {"2": ["bar", "", "", ""]})
        self.assertEqual(sorted(again), ["2"])
        folder = os.path.join(self.tmp.name, "w")
        os.makedirs(folder)
        side_banks.write(as_folder(folder), world)
        game = game_file.read_file(os.path.join(folder, "side_banks.var"))
        self.assertEqual(sorted(game["tables"]["banks"]["index"]), sorted(world))

    def test_a_stage_without_pieces_is_refused(self):
        with self.assertRaises(side_banks.NoBanks):
            side_banks.read_rows("land", {"1": b"[]"})
        with self.assertRaises(NoLand):
            land_cells_step.read_tiles("land", {})

    def test_the_tiers_with_no_tile_pieces_have_a_stage_of_their_own(self):
        self.assertEqual(tile_keep.stage_name(None), tile_keep.PLAIN)
        self.assertEqual(tile_keep.stage_name({"store": "planes.land"}), tile_keep.STAGE)


class BankStep(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        rooms = {1: ["101", "One", "Bree", "FIELD", (0, 0, 0), {}], 2: ["102", "Two", "Bree", "FIELD", (1, 0, 0), {}],
                 3: ["103", "Three", "Bree", "FIELD", (2, 0, 0), {}]}
        self.map = write_inputs(os.path.join(self.tmp.name, "inputs"), rooms, {}, {})[0]
        self.ids = {str(mm): key for mm, key in keys_mod.overlay_keys(room_reading.load(self.map)).items()}
        self.store = Store(os.path.join(self.tmp.name, "store.sqlite"))
        self.addCleanup(self.store.close)
        with self.store.tx() as tx:
            put_map(tx, self.map)
        self.land = write_land(os.path.join(self.tmp.name, "land"), BOX, banks={"2": {"w": "bar"}, "3": {"w": "cut"}})

    def layout(self, beside, extra=()):
        with self.store.tx() as tx:
            tx.put(side_banks.LAYOUT, side_banks.META, {"paths_drawn": True}, "layout_rooms")
            for rid, lists in beside.items():
                tx.put(side_banks.LAYOUT, self.ids[rid], {"beside": lists}, "layout_rooms")
            for key in extra:
                tx.put(side_banks.LAYOUT, key, {"beside": [[], [], [], []]}, "layout_rooms")

    def run_step(self, **kw):
        return side_banks.run(self.land, self.map, "land", self.store, say=lambda *_: None, **kw)

    def rows(self):
        return side_banks.rows_of(side_banks.pieces("land", self.store).all_bytes(side_banks.kind("land")))

    def test_the_banks_follow_the_layout_pieces_beside_lists(self):
        self.layout({"1": [[], [], ["2"], []], "2": [["1"], [], ["3"], []], "3": [["2"], [], [], []]})
        self.assertEqual(self.run_step(export=False), 3)
        self.assertEqual(self.rows()["1"], ["", "", "bar", ""])
        self.layout({"1": [[], [], ["3"], []], "2": [["1"], [], ["3"], []], "3": [["2"], [], [], []]})
        self.run_step(export=False)
        self.assertEqual(self.rows()["1"], ["", "", "cut", ""])

    def test_a_changed_layout_wakes_the_step_and_a_second_run_does_not(self):
        self.layout({"1": [[], [], ["2"], []]})
        d = side_banks.pieces("land", self.store)
        self.assertFalse(d.skip)
        self.run_step(export=False)
        self.assertTrue(side_banks.pieces("land", self.store).skip)
        self.layout({"1": [[], [], ["3"], []]})
        self.assertFalse(side_banks.pieces("land", self.store).skip)

    def test_no_layout_and_a_room_the_map_lacks_are_refused(self):
        with self.assertRaises(side_banks.NoLayout):
            self.run_step()
        self.layout({"1": [[], [], ["2"], []]}, extra=("room-the-map-lacks",))
        with self.assertRaises(side_banks.NoRoom):
            self.run_step()

    def test_the_step_puts_pieces_and_no_file_unless_it_exports(self):
        self.layout({"1": [[], [], ["2"], []]})
        os.remove(os.path.join(self.land, side_banks.FILE))
        self.run_step(export=False)
        self.assertFalse(os.path.exists(os.path.join(self.land, side_banks.FILE)))
        self.run_step()
        self.assertTrue(os.path.exists(os.path.join(self.land, side_banks.FILE)))


class Answers(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        store = Store(os.path.join(self.tmp.name, "store.sqlite"))
        self.addCleanup(store.close)
        self.folder = write_land(os.path.join(self.tmp.name, "land"), BOX, heights={(2, 0): 2.0}, water={(3, 0): 255},
                                 banks={"7": {"e": "cut"}, "9": {"w": "bar"}}, beside={"8": [["9"], [], ["9", "7"], []]}, store=store,
                                 stage="land")
        pieces = Dirty("edge_land", [land_cells_step.kind("land"), side_banks.kind("land")], store=store)
        self.tiles = land_cells_step.read_tiles("land", pieces.all_bytes(land_cells_step.kind("land")))
        self.banks = side_banks.read_rows("land", pieces.all_bytes(side_banks.kind("land")))
        self.box = as_folder(self.folder).meta["box"]

    def of_land(self, questions):
        return answers.of_land(questions, self.box, self.tiles, self.banks)

    def test_a_bank_is_the_rooms_own_row_else_a_neighbours_back_row(self):
        said = self.of_land(["bank|7|2", "bank|8|2", "bank|8|0", "bank|8|1"])
        self.assertEqual(said, {"bank|7|2": "cut", "bank|8|2": "bar", "bank|8|0": "", "bank|8|1": ""})

    def test_land_and_sea_name_their_cell(self):
        said = self.of_land(["land|1|2|2,0", "land|1|2|3,0", "sea|1|2|3,0", "sea|1|2|2,0"])
        self.assertEqual(said, {"land|1|2|2,0": True, "land|1|2|3,0": False, "sea|1|2|3,0": True, "sea|1|2|2,0": False})

    def test_a_face_or_an_unknown_question_is_not_the_lands(self):
        for question in ("face|1|2|0", "ford|1|2|0,0", "sea|1|2|3", "bank|1|x"):
            with self.assertRaises(answers.NotAQuestion, msg=question):
                self.of_land([question])


if __name__ == "__main__":
    unittest.main()
