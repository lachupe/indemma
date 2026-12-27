# reads: world
import gzip
import json
import os
import sys
import unittest
from unittest import mock

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT]
from bake.edges import doors  # noqa: E402
from bake.inputs import pandora_survey  # noqa: E402
from bake.layout_py import overlay_check  # noqa: E402
from bake.shared import keys, mapxml  # noqa: E402
from tests.test_edges_doors import PAIR, door, piece, table, world  # noqa: E402
from tools import model_doors, model_skins  # noqa: E402

LEAFLESS = "res://assets/props/meshy-ks2/Tower_Small_Elven.glb"
LEAFED = "res://assets/props/meshy-houses/Treehouse.glb"
TOWER = {"stands": "the tower", "quote": "a tower", "opening": False}


def readings_rows():
    with open(os.path.join(ROOT, "data", "overlays", "readings.json"), encoding="utf-8") as handle:
        rooms = json.load(handle)["rooms"]
    return {key: entry["way_stands"] for key, entry in rooms.items() if "way_stands" in entry}


def room_ids():
    survey = pandora_survey.load_mmapper(mapxml.default_map())
    return {key: str(room) for room, key in keys.overlay_keys(survey).items()}


def behind_a_hidden_door(row=None, fronted=False, model=LEAFLESS, flags=("HIDDEN",)):
    rooms = {"1": {"east": door(["2"], "hidden", list(flags))}, "2": {"west": door(["1"], "hidden", list(flags))}}
    step = world(rooms, PAIR, hand={"1": {"way_stands": {"east": row}}} if row is not None else None)
    if fronted:
        piece(step, "2")["own_space"] = {"house_model": True}
        piece(step, "2")["front_way"] = {"room": "1", "dir": "east", "to": "2"}
    with mock.patch.object(doors.house_models, "standing_model", return_value=model):
        piece(step, "2")["house"] = ["2"]
        made, _ = table(step)
        return made.doors.door_of("1", "east")


class TheWordOfAnUnfoundWay(unittest.TestCase):
    def test_a_quote_that_names_the_opening_stands_open(self):
        self.assertEqual(behind_a_hidden_door(dict(TOWER, opening=True))["unfound"], "open")

    def test_a_quote_that_names_the_thing_stands_closed(self):
        self.assertEqual(behind_a_hidden_door(TOWER)["unfound"], "closed")

    def test_nothing_named_is_unnamed(self):
        self.assertEqual(behind_a_hidden_door({"stands": ""})["unfound"], "unnamed")

    def test_a_leafless_front_without_a_row_is_unnamed(self):
        self.assertEqual(behind_a_hidden_door(fronted=True)["unfound"], "unnamed")

    def test_a_model_with_its_own_leaf_needs_no_row(self):
        self.assertNotIn("unfound", behind_a_hidden_door(fronted=True, model=LEAFED))

    def test_a_way_with_no_model_front_has_no_word_without_a_row(self):
        self.assertNotIn("unfound", behind_a_hidden_door())

    def test_a_plain_door_has_no_word(self):
        self.assertNotIn("unfound", behind_a_hidden_door(TOWER, flags=()))


class TheRows(unittest.TestCase):
    def test_every_row_quotes_its_room_or_names_nothing(self):
        ids = room_ids()
        said = {str(room.id): " ".join(room.desc.split()) for room in mapxml.rooms_of(mapxml.default_map())}
        for key, sides in readings_rows().items():
            for side, row in sides.items():
                with self.subTest(room=key, side=side):
                    self.assertIn(side, ("west", "north", "east", "south"))
                    if row["stands"]:
                        self.assertIsInstance(row["opening"], bool)
                        self.assertIn(row["quote"], said[ids[key]])
                    else:
                        self.assertEqual(set(row), {"stands"})

    def test_the_checker_refuses_a_row_without_its_quote(self):
        check = overlay_check.CHECKS["way_stands"]
        self.assertTrue(check({"east": TOWER}))
        self.assertTrue(check({"east": {"stands": ""}}))
        self.assertFalse(check({"east": {"stands": "the tower", "opening": True}}))
        self.assertFalse(check({"up": TOWER}))
        self.assertFalse(check({"east": {"stands": "", "opening": True}}))


class TheCovers(unittest.TestCase):
    def test_every_model_of_covers_carries_how_it_is_shut(self):
        with open(os.path.join(ROOT, "data", "model_doors.json"), encoding="utf-8") as handle:
            models = json.load(handle)["models"]
        bare = {key: row["bare"]["cover"] for key, row in models.items() if "bare" in row}
        self.assertEqual(bare, model_doors.COVERS)
        for key in bare:
            self.assertEqual(models[key]["faces"], {}, key)


def shipped_skins():
    path = os.path.join(ROOT, "data", "model_skins.json")
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)["models"]


PAST = 2      # elevation cells past the hollow where the skin has met the trunk
FURROW = 4    # skin grid cells: a furrow of the bark, a twentieth of the hollow's width


def skinned_keys():
    with open(os.path.join(ROOT, "data", "model_doors.json"), encoding="utf-8") as handle:
        models = json.load(handle)["models"]
    return sorted(key for key, row in models.items() if row.get("bare", {}).get("cover") == "bark" and "opening" in row["bare"])


class TheSkins(unittest.TestCase):
    def skinned(self):
        for key, record in shipped_skins().items():
            path = os.path.join(ROOT, "assets", key + ".glb")
            if not os.path.exists(path):
                self.skipTest("no models here")
            yield key, record, np.array(record["points"]).reshape(-1, 3), model_skins.mesh_of(path)

    def test_every_hollow_tree_with_an_opening_has_its_skin(self):
        self.assertEqual(sorted(shipped_skins()), skinned_keys())
        self.assertTrue(skinned_keys())

    def test_no_point_leaves_the_rims_box(self):
        for key, record, points, _mesh in self.skinned():
            x0, y0, x1, y1 = record["box"]
            with self.subTest(model=key):
                self.assertTrue((points[:, 0] >= x0 - 1e-3).all() and (points[:, 0] <= x1 + 1e-3).all())
                self.assertTrue((points[:, 1] >= y0 - 1e-3).all() and (points[:, 1] <= y1 + 1e-3).all())

    def test_no_edge_of_the_skin_stands_before_the_trunk(self):
        for key, _record, points, (pos, _normal, uv, faces, colour) in self.skinned():
            found, mask, big = model_doors.hollow(pos[faces])
            width = found["width"]
            cell = width / model_skins.ACROSS
            lo, hi = pos.min(0), pos.max(0)
            trunk, _tone = model_skins.view(pos[faces], uv[faces], colour, lo, hi, cell)
            bark = model_doors.window(np.where(np.isfinite(trunk), trunk, lo[2]), FURROW, np.max, lo[2])
            past = ~model_skins.grow(mask, PAST)
            my = np.clip(((points[:, 1] - lo[1]) / big).astype(int), 0, mask.shape[0] - 1)
            mx = np.clip(((points[:, 0] - lo[0]) / big).astype(int), 0, mask.shape[1] - 1)
            iy = np.clip(((points[:, 1] - lo[1]) / cell).astype(int), 0, trunk.shape[0] - 1)
            ix = np.clip(((points[:, 0] - lo[0]) / cell).astype(int), 0, trunk.shape[1] - 1)
            proud = (points[:, 2] - bark[iy, ix])[past[my, mx]]
            with self.subTest(model=key):
                self.assertTrue(len(proud))
                self.assertLessEqual(float(proud.max()), model_skins.PROUD * width)

    def test_the_hollow_lies_wholly_behind_the_skin(self):
        for key, record, points, (pos, _normal, uv, faces, colour) in self.skinned():
            found, mask, big = model_doors.hollow(pos[faces])
            lo, hi = pos.min(0), pos.max(0)
            made = np.array(record["faces"]).reshape(-1, 3)
            over, _tone = model_skins.view(points[made], np.zeros((len(made), 3, 2)), colour, lo, hi, big)
            rows, cols = min(mask.shape[0], over.shape[0]), min(mask.shape[1], over.shape[1])
            with self.subTest(model=key, opening=found):
                self.assertGreaterEqual(float(np.isfinite(over[:rows, :cols])[mask[:rows, :cols]].mean()), 0.99)


class TheShippedWords(unittest.TestCase):
    def test_no_unfound_way_is_unnamed_without_a_row(self):
        pack = os.path.join(ROOT, "data", "world", "edges.json.gz")
        if not os.path.exists(pack):
            self.skipTest("no baked world here")
        with gzip.open(pack, "rt") as handle:
            faces = json.load(handle)["doors"]
        if not any("unfound" in record for record in faces.values()):
            self.skipTest("the pack was baked before the word")
        ids = room_ids()
        rows = {(ids[key], side) for key, sides in readings_rows().items() for side in sides}
        silent = [face for face, record in faces.items() if record.get("unfound") == "unnamed" and tuple(face.split(":")) not in rows]
        self.assertEqual(silent, [])


if __name__ == "__main__":
    unittest.main()
