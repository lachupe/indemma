"""FIX.963 (ADR 0331): one table of side mesh families, data/props/side_families.json, read by the bake (side_variants), the
game (side_draw.gd) and the censuses; no second list of a mesh's models or of the meshes laid along their yaw.

    python3 -m unittest tests.test_side_families
"""
import json
import os
import re
import unittest

from bake.side_pieces import side_fallen
from bake.side_pieces import side_pieces as sp
from bake.side_pieces import side_pieces_file
from bake.side_pieces import side_variants

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OLD_LISTS = re.compile(r"\b(MODEL_OF|CLOSED_MODEL|variant_from|model_facts)\b|^\s*(const\s+)?LINEAR\s*(:[^=]*)?=", re.M)
READERS = ("src/runtime/world/side_draw.gd", "tools/variant_census.py", "tools/side_closers_census.py", "tools/asset_list.py")


def load(path):
    with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
        return json.load(handle)


class OneTable(unittest.TestCase):
    def test_no_reader_keeps_its_own_list(self):
        for path in READERS:
            with open(os.path.join(ROOT, path), encoding="utf-8") as handle:
                found = [m.group(0).strip() for m in OLD_LISTS.finditer(handle.read())]
            self.assertEqual(found, [], "%s keeps a list of its own; read data/props/side_families.json" % path)

    def test_every_drawn_mesh_has_a_family(self):
        families = side_variants.families()
        self.assertEqual([m for m in sp.MESHES if not m.startswith("kit:") and m not in families], [])

    def test_every_model_is_installed(self):
        pieces = load("data/props/imported_pieces.json")["pieces"]
        models = {m for row in side_variants.families().values() for m in row["models"]}
        self.assertEqual(sorted(m for m in models if m not in pieces), [])

    def test_a_plant_in_a_family_has_levels_and_reeds_are_plants(self):
        pieces = load("data/props/imported_pieces.json")["pieces"]
        families = side_variants.families()
        reeds = families["reed"]["models"]
        self.assertTrue(reeds and all(pieces[m].get("plant") for m in reeds), reeds)
        self.assertTrue(families["reed"].get("reduced"))
        plants = {m for row in families.values() for m in row["models"] if pieces[m].get("plant")}
        self.assertEqual(sorted(m for m in plants if len(pieces[m].get("lod", [])) < 2), [])

    def test_a_variant_fits_its_byte(self):
        self.assertIn("variant", side_pieces_file.RECORD.names)
        self.assertTrue(all(len(row["models"]) <= 256 for row in side_variants.families().values()))

    def test_a_closed_model_is_in_its_family(self):
        for mesh, row in side_variants.families().items():
            if "closed" in row:
                self.assertLess(int(row["closed"]), len(row["models"]), mesh)


    def test_a_short_family_exists_and_its_pairs_are_its_own(self):
        families = side_variants.families()
        for mesh, row in families.items():
            if "short" in row:
                self.assertIn(row["short"], families, mesh)
                self.assertTrue(families[row["short"]]["linear"], mesh)
        for mesh, row in families.items():
            for long_model, short_model in row.get("pairs", {}).items():
                self.assertIn(short_model, row["models"], mesh)
                self.assertTrue(any(long_model in other["models"] for other in families.values() if other.get("short") == mesh), (mesh, long_model))
            self.assertTrue(len(row.get("pairs", {})) < len(row["models"]) or not row.get("pairs"), "a short family keeps a model no line pairs: " + mesh)

    def test_a_short_family_is_laid_like_its_long_one(self):
        families = side_variants.families()
        for row in families.values():
            if "short" in row:
                short = row["short"]
                self.assertIn(short, sp.MESHES)
                self.assertIn(short, sp.ALONG_MESHES)
                self.assertIn(short, sp.GROW)
                self.assertIn(short, sp.LONG_MESHES)


class FenceRule(unittest.TestCase):
    def setUp(self):
        self.rule = side_variants.table()["rules"]["fence"]
        self.fences = set(side_variants.families()["fence"]["models"])

    def test_every_set_names_fence_models(self):
        sets = [self.rule["plain"]] + [s for part in ("desolation", "people", "kind") for s in self.rule[part].values()]
        for chosen in sets:
            self.assertTrue(chosen and set(chosen) <= self.fences, chosen)

    def test_its_keys_are_known_words(self):
        from bake.surface import desolation
        self.assertLessEqual(set(self.rule["desolation"]), set(desolation.STATES))
        self.assertLessEqual(set(self.rule["people"]), set(load("data/folk_sizes.json")["folks"]))
        self.assertLessEqual(set(self.rule["kind"]), set(side_fallen.FENCE_KINDS))

    def test_posts_and_lintels_have_models_and_post_rule_fits(self):
        families = side_variants.families()
        posts = families["post"]["models"]
        self.assertIn("house_gate_post", posts)
        self.assertIn("grey_havens_gate_post", posts)
        post_rule = side_variants.table()["rules"]["post"]
        self.assertEqual(post_rule["plain"], ["house_gate_post"])
        self.assertEqual(post_rule["people"]["elven"], ["grey_havens_gate_post"])
        lintels = families["lintel"]["models"]
        self.assertEqual(lintels, ["house_gate_beam_a", "house_gate_beam_b", "house_gate_beam_c"])
        self.assertTrue(families["lintel"]["linear"])

    def test_posts_follow_the_people_unless_the_edge_is_named_by_hand(self):
        edge = "115477:north|115478:south"
        places = dict(side_variants.NOWHERE)
        self.assertEqual(side_variants.choose("post", "gate", edge, 0, 0, False, places), (0, "plain"))
        places["people"] = {"115478": "elven"}
        self.assertEqual(side_variants.choose("post", "gate", edge, 0, 0, False, places), (1, "people elven"))
        places["hand"] = {("115477", "north"): "house_gate_post"}
        self.assertEqual(side_variants.choose("post", "gate", edge, 0, 0, False, places), (0, "hand"))


if __name__ == "__main__":
    unittest.main()
