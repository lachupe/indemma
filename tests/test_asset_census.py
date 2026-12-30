"""tools/asset_census.py (FEAT.440 step 1, ADR 0193): which store-pack files a code path of the game reaches, on a tiny
scratch tree only (rules, never today's counts).

    python3 -m unittest tests.test_asset_census
"""
import contextlib
import gzip
import io
import json
import os
import shutil
import struct
import sys
import tempfile
import unittest
from unittest import mock

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

import asset_census as ac  # noqa: E402
import asset_list  # noqa: E402
from bake.shared import godot_variant  # noqa: E402

PACKS = [("p", "assets/p", None), ("creatures", "assets/creatures", None)]
CATALOGUE = {"community_models": [], "neutral": {"models": []},
             "archetypes": {"orc": {"names": ["orc"], "models": ["orc"], "fallback": False}}}


class ScratchTree(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.root)
        self.tracked = []

    def put(self, rel, text="", tracked=False):
        full = os.path.join(self.root, rel)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "w" if isinstance(text, str) else "wb") as handle:
            handle.write(text)
        if tracked:
            self.tracked.append(rel)

    def census(self):
        rows, _notes = ac.census_of(self.root, PACKS, tracked=self.tracked)
        return {rel: row["status"] for rel, row in rows.items()}, rows

    def test_a_door_measurement_does_not_ship_its_model(self):
        self.put("src/a.gd", 'const DOORS: String = "res://data/model_doors.json"\n', True)
        self.put("data/model_doors.json", '{"models": {"p/measured_model": {}}}', True)
        self.put("assets/p/measured_model.glb", b"glTF")
        self.assertEqual(self.census()[0]["assets/p/measured_model.glb"], "unreferenced")
        self.put("data/placed.json", '{"model": "p/measured_model"}', True)
        self.put("src/b.gd", 'const PLACED: String = "res://data/placed.json"\n', True)
        self.assertEqual(self.census()[0]["assets/p/measured_model.glb"], "used")

    def test_a_table_left_unread_names_nothing(self):
        self.put("src/a.gd", 'const DOORS: String = "res://data/doors.json"\n', True)
        self.put("data/doors.json", '{"models": {"p/listed_model": {}}}', True)
        self.put("assets/p/listed_model.glb", b"glTF")
        self.assertEqual(self.census()[0]["assets/p/listed_model.glb"], "used")
        rows, _notes = ac.census_of(self.root, PACKS, tracked=self.tracked, unread=("data/doors.json",))
        self.assertEqual(rows["assets/p/listed_model.glb"]["status"], "unreferenced")

    def test_a_list_of_all_models_is_no_use_of_a_file(self):
        self.put("src/a.gd", 'const RECORD: String = "res://data/render/model_stand_ins.json"\n', True)
        self.put("data/render/model_stand_ins.json", '{"models": {"res://assets/p/listed_model.glb": ["block"]}}', True)
        self.put("assets/p/listed_model.glb", b"glTF")
        self.assertEqual(self.census()[0]["assets/p/listed_model.glb"], "unreferenced")

    def test_the_low_copy_of_a_door_git_holds_is_used(self):
        self.put("data/doors.json", '{"a": {"model": "res://assets/doors/x.glb"}}', True)
        self.put("assets/doors/x.glb", b"glTF", True)
        self.put("data/meshy_texture_variants.json", '{"res://assets/doors/x.glb": "res://assets/p/low.glb"}', True)
        self.put("assets/p/low.glb", b"glTF")
        self.put("assets/p/low_Image_0.jpg", b"jpg")
        self.assertEqual(self.census()[0]["assets/p/low.glb"], "used")
        self.assertEqual(self.census()[0]["assets/p/low_Image_0.jpg"], "used")

    def test_the_statuses(self):
        # a script names a model; its extracted picture and its .import follow it
        self.put("src/a.gd", 'const MODEL: String = "res://assets/p/used.glb"\n# "res://assets/p/commented.glb"\n', True)
        self.put("assets/p/used.glb", b"glTF")
        self.put("assets/p/used.glb.import", "[deps]\nsource_file=\"res://assets/p/used.glb\"\n")
        self.put("assets/p/used_Image_0.jpg", b"jpg")
        self.put("assets/p/commented.glb", b"glTF")
        self.put("assets/p/lonely.glb", b"glTF")
        self.put("assets/p/lonely.glb.import", "[deps]\n")
        self.put("assets/p/README.md", "credits")
        # a scene chain: script -> pack scene -> its dependency
        self.put("src/s.gd", 'var scene := preload("res://assets/p/holder.tscn")\n', True)
        self.put("assets/p/holder.tscn", '[ext_resource type="PackedScene" path="res://assets/p/dep.glb" id="1"]\n')
        self.put("assets/p/dep.glb", b"glTF")
        statuses, rows = self.census()
        self.assertEqual(statuses["assets/p/used.glb"], "used")
        self.assertEqual(statuses["assets/p/used_Image_0.jpg"], "used")
        self.assertEqual(statuses["assets/p/lonely.glb"], "unreferenced")
        self.assertEqual(statuses["assets/p/commented.glb"], "unreferenced", "a comment is no use")
        self.assertEqual(statuses["assets/p/used.glb.import"], "import-sidecar")
        self.assertEqual(rows["assets/p/used.glb.import"]["follows"], "used")
        self.assertEqual(rows["assets/p/lonely.glb.import"]["follows"], "unreferenced")
        self.assertEqual(statuses["assets/p/README.md"], "licence/readme")
        self.assertEqual(rows["assets/p/README.md"]["follows"], "used")
        self.assertEqual(statuses["assets/p/dep.glb"], "used")
        chain = rows["assets/p/dep.glb"]["chain"]
        self.assertTrue(chain[0].startswith("assets/p/holder.tscn:"), chain)
        self.assertTrue(chain[-1].startswith("src/s.gd:"), chain)

    def test_a_pack_whose_manifest_the_store_lacks_is_named_not_skipped(self):
        """Finding 5: data/store.json names a newer pack version than the store checkout holds: no verdict, not a pass."""
        import store_check
        record = {"packs": {"props": {"folder": "assets/p", "store": "packs/props", "sha256": "x"},
                            "world": {"folder": "data/world", "store": "world", "sha256": "y"}}}
        repo = os.path.join(self.root, "store")
        os.makedirs(repo)
        with mock.patch.object(store_check, "load_record", return_value=record), \
                mock.patch.object(store_check.store_paths, "store_repo", return_value=repo), \
                mock.patch.object(store_check, "manifest_of", return_value=None):
            self.assertEqual(ac.missing_manifests(self.root), ["props"])
        with mock.patch.object(store_check, "load_record", return_value=record), \
                mock.patch.object(store_check.store_paths, "store_repo", return_value=os.path.join(self.root, "nowhere")):
            self.assertIsNone(ac.missing_manifests(self.root))
        with mock.patch.object(store_check, "load_record", return_value={}):
            self.assertEqual(ac.missing_manifests(self.root), [])

    def test_the_asset_list_is_never_silently_absent(self):
        """FEAT.440 review finding 2: a list built from the checkout wins, then the stored one (named stale), else none."""
        built = {"release": "checkout", "pieces": {}}
        self.put("stored.json", json.dumps({"release": "abc", "pieces": {}}))
        stored = os.path.join(self.root, "stored.json")
        self.assertEqual(ac.resolve_asset_list("", build=lambda: built, stored=stored)[0], built)
        old, how = ac.resolve_asset_list("", build=lambda: None, stored=stored)
        self.assertEqual(old["release"], "abc")
        self.assertIn("older than this checkout", how)
        self.assertEqual(ac.resolve_asset_list("", build=lambda: None, stored=os.path.join(self.root, "none.json")), (None, ""))

    def test_a_model_made_anew_leaves_the_old_ones_pictures(self):
        """FEAT.662: the pictures of an older model of the same name share its stem and are not its own."""
        def model(*names):
            doc = json.dumps({"images": [{"name": n, "bufferView": 0, "mimeType": "image/jpeg"} for n in names]}).encode()
            return b"glTF" + struct.pack("<IIII", 2, 20 + len(doc), len(doc), 0x4E4F534A) + doc
        self.put("src/a.gd", 'const A: String = "res://assets/p/Drake.glb"\nconst B: String = "res://assets/p/Wolf.glb"\n', True)
        self.put("assets/p/Drake.glb", model("Color"))
        self.put("assets/p/Drake_Color.jpg", b"new")
        self.put("assets/p/Drake_Color.png", b"old, of the other kind")
        self.put("assets/p/Drake_Image_0.jpg", b"old")
        self.put("assets/p/Wolf.glb", model("Fur"))
        self.put("assets/p/Wolf_0.jpg", b"named otherwise at the import")
        statuses, _ = self.census()
        self.assertEqual(statuses["assets/p/Drake_Color.jpg"], "used")
        self.assertEqual(statuses["assets/p/Drake_Color.png"], "unreferenced")
        self.assertEqual(statuses["assets/p/Drake_Image_0.jpg"], "unreferenced")
        self.assertEqual(statuses["assets/p/Wolf_0.jpg"], "used", "no picture bears the embedded name: the stem decides")

    def test_a_model_without_a_picture_owns_none(self):
        """FIX.1395: a far level drawn with the near model's pictures; its old ones in the library are not in use."""
        doc = json.dumps({"meshes": []}).encode()
        self.put("src/a.gd", 'const A: String = "res://assets/p/Bush_LOD1.glb"\nconst B: String = "res://assets/p/Torn.glb"\n', True)
        self.put("assets/p/Bush_LOD1.glb", b"glTF" + struct.pack("<IIII", 2, 20 + len(doc), len(doc), 0x4E4F534A) + doc)
        self.put("assets/p/Bush_LOD1_leaves.png", b"old")
        self.put("assets/p/Torn.glb", b"glTF")
        self.put("assets/p/Torn_leaves.png", b"")
        statuses, _ = self.census()
        self.assertEqual(statuses["assets/p/Bush_LOD1_leaves.png"], "unreferenced")
        self.assertEqual(statuses["assets/p/Torn_leaves.png"], "used", "a model nobody can read: the stem decides")

    def test_a_file_named_in_a_models_bytes_is_used(self):
        self.put("src/a.gd", 'const A: String = "res://assets/p/Hut.fbx"\n', True)
        self.put("assets/p/Hut.fbx", b"\x00Skin.PNG\x00Roof\x00")
        for name in ("Skin.PNG", "Wall.PNG", "Roof.jpg"):
            self.put("assets/p/" + name, b"")
        statuses, _ = self.census()
        self.assertEqual({name: statuses["assets/p/" + name] for name in ("Skin.PNG", "Wall.PNG", "Roof.jpg")},
                         {"Skin.PNG": "used", "Wall.PNG": "unreferenced", "Roof.jpg": "unreferenced"})

    def test_every_string_of_nested_and_mixed_json_is_read(self):
        node = {"key": ["a", 1, ["b", 2.5, {"c": "d"}]], "numbers": [1, 2], "record": "left out", "one": [["e"]]}
        self.assertEqual(ac.strings_of("x.json", json.dumps(node)), ["key", "a", "b", "c", "d", "numbers", "record", "one", "e"])

    def test_a_path_in_prose_is_a_candidate_and_a_plain_word_is_none(self):
        self.assertIn(("assets/p/told.glb", False), ac.candidates("See res://assets/p/Told.glb, then go"))
        self.assertEqual(ac.candidates("Go on. Then rest"), [("go on. then rest", True)])

    def test_a_material_the_models_import_names_is_used(self):
        """ADR 0196: a used model ships what its .import names (use_external/path), not only what its glb names."""
        self.put("src/a.gd", 'const MODEL: String = "res://assets/p/Axe.glb"\n', True)
        self.put("assets/p/Axe.glb", b"glTF")
        self.put("assets/p/Axe.glb.import", '[params]\n_subresources={"materials": {"Wood": {"use_external/path": '
                 '"res://assets/p/DarkWood.tres"}}}\ndest_files=["res://.godot/imported/Axe.glb-x.scn"]\n')
        self.put("assets/p/DarkWood.tres", "[gd_resource]\n")
        self.put("assets/p/Unnamed.tres", "[gd_resource]\n")
        statuses, rows = self.census()
        self.assertEqual(statuses["assets/p/DarkWood.tres"], "used")
        self.assertEqual(statuses["assets/p/Unnamed.tres"], "unreferenced")

    def test_data_counts_only_when_the_game_names_it(self):
        self.put("src/a.gd", 'const TABLE: String = "res://data/read.json"\n', True)
        self.put("data/read.json", json.dumps({"model": "assets/p/by_read.glb", "record": "assets/p/by_record.glb"}), True)
        self.put("data/tool_input.json", json.dumps({"model": "assets/p/by_tool.glb"}), True)
        for name in ("by_read", "by_record", "by_tool"):
            self.put("assets/p/%s.glb" % name, b"glTF")
        statuses, _rows = self.census()
        self.assertEqual(statuses["assets/p/by_read.glb"], "used")
        self.assertEqual(statuses["assets/p/by_record.glb"], "unreferenced", "a record key is not a use")
        self.assertEqual(statuses["assets/p/by_tool.glb"], "unreferenced", "a data file no game file names is no root")

    def test_a_piece_names_its_picture_for_rock(self):
        rows = {"mural_a": {"path": "res://assets/p/a.tscn", "on_rock": "res://assets/p/a_rock.png"}, "mural_b": {"path": "res://assets/p/b.tscn"}}
        self.put("data/props/imported_pieces.json", json.dumps({"pieces": rows}), True)
        for name in ("a_rock.png", "b_rock.png"):
            self.put("assets/p/" + name, b"png")
        statuses, _rows = self.census()
        self.assertEqual((statuses["assets/p/a_rock.png"], statuses["assets/p/b_rock.png"]), ("used", "unreferenced"))

    def test_bare_names(self):
        # a distinctive stem names a model as a whole string; a common word does not; a sentence does not
        self.put("src/a.gd", 'var a := ["Oak_Big", "tree", "a Fern_Low here"]\n', True)
        for name in ("Oak_Big", "tree", "Fern_Low"):
            self.put("assets/p/%s.glb" % name, b"glTF")
        statuses, _rows = self.census()
        self.assertEqual(statuses["assets/p/Oak_Big.glb"], "used")
        self.assertEqual(statuses["assets/p/tree.glb"], "unreferenced")
        self.assertEqual(statuses["assets/p/Fern_Low.glb"], "unreferenced")

    def test_format_string_and_folder(self):
        self.put("src/a.gd", 'const ROOT := "res://assets/p/bush/Bush_%s.glb"\nconst KINDS := ["A"]\n'
                             'const ICONS := "res://assets/p/icons/"\nconst NAMES := ["sword"]\n', True)
        for name in ("Bush_A", "Bush_Q"):
            self.put("assets/p/bush/%s.glb" % name, b"glTF")
        for name in ("sword", "shield"):
            self.put("assets/p/icons/%s.png" % name, b"png")
        statuses, _rows = self.census()
        self.assertEqual(statuses["assets/p/bush/Bush_A.glb"], "used")
        self.assertEqual(statuses["assets/p/bush/Bush_Q.glb"], "unreferenced")
        self.assertEqual(statuses["assets/p/icons/sword.png"], "used")
        self.assertEqual(statuses["assets/p/icons/shield.png"], "unreferenced")

    def test_folder_lister_with_its_resolver(self):
        # the creature catalogue lists every model; its resolver keeps the ones an archetype's words pick
        self.put("src/runtime/data/creature_catalogue.gd", 'const TABLE_PATH: String = "res://data/creature_catalogue.json"\n', True)
        self.put("data/creature_catalogue.json", json.dumps(CATALOGUE), True)
        self.put("assets/creatures/kit/Orc_Grunt.glb", b"glTF")
        self.put("assets/creatures/kit/Orc_Grunt_Image_0.jpg", b"jpg")
        self.put("assets/creatures/kit/Elf_Archer.glb", b"glTF")
        self.put("assets/creatures/kit/Elf_Archer_Image_0.jpg", b"jpg")
        statuses, rows = self.census()
        self.assertEqual(statuses["assets/creatures/kit/Orc_Grunt.glb"], "used")
        self.assertEqual(statuses["assets/creatures/kit/Elf_Archer.glb"], "listed-only")
        self.assertEqual(statuses["assets/creatures/kit/Elf_Archer_Image_0.jpg"], "listed-only", "a listed model's picture follows it")
        self.assertIn("creature_catalogue", rows["assets/creatures/kit/Elf_Archer.glb"]["reason"])

    def test_light_pairs_follow_reached_species_and_shared_placement_roles(self):
        self.put("src/a.gd", 'const RULES = "res://data/props/rules.json"\n'
                 'const TREE = "res://assets/p/full_tree.glb"\n'
                 'const PANEL = "res://assets/p/full_panel.glb"\n', True)
        self.put("data/props/rules.json", json.dumps({"model_set": {
            "light_of": {"tree": "generic", "panel": "fence"},
            "light_pairs": {"tree": "oak", "generic": "other", "fence": "wattle"}}}), True)
        pieces = {}
        for name in ("tree", "panel", "generic", "fence"):
            pieces[name] = {"path": "res://assets/p/full_%s.glb" % name}
            self.put("assets/p/full_%s.glb" % name, b"glTF")
        for name in ("oak", "wattle", "other"):
            pieces[name] = {"path": "res://assets/p/%s_near.glb" % name, "light_levels": True,
                            "lod": ["res://assets/p/%s_far.glb" % name]}
            for suffix in ("_near.glb", "_far.glb", "_near_Image_0.jpg"):
                self.put("assets/p/" + name + suffix, b"glTF")
        self.put("data/props/imported_pieces.json", json.dumps({"pieces": pieces}), True)
        statuses, _rows = self.census()
        for suffix in ("_near.glb", "_far.glb", "_near_Image_0.jpg"):
            self.assertEqual(statuses["assets/p/oak" + suffix], "used")
            self.assertEqual(statuses["assets/p/wattle" + suffix], "used")
            self.assertEqual(statuses["assets/p/other" + suffix], "unreferenced")

    def test_a_light_stand_in_without_a_pair_is_used(self):
        self.put("src/a.gd", 'const RULES = "res://data/props/rules.json"\nconst POST = "res://assets/p/full_post.glb"\n', True)
        self.put("data/props/rules.json", json.dumps({"model_set": {"light_of": {"post": "light_post"}}}), True)
        pieces = {name: {"path": "res://assets/p/%s.glb" % stem} for name, stem in (("post", "full_post"), ("light_post", "post_low"))}
        for stem in ("full_post", "post_low", "post_low_Image_0"):
            self.put("assets/p/%s.%s" % (stem, "jpg" if stem.endswith("0") else "glb"), b"glTF")
        self.put("data/props/imported_pieces.json", json.dumps({"pieces": pieces}), True)
        statuses, _rows = self.census()
        self.assertEqual(statuses["assets/p/post_low.glb"], "used")
        self.assertEqual(statuses["assets/p/post_low_Image_0.jpg"], "used")

    def test_a_hand_placed_model_outside_the_release_set_fails_the_check(self):
        self.put("data/props/imported_pieces.json", json.dumps({"pieces": {"loom": {"path": "res://assets/p/loom.glb"}}}), True)
        self.put("data/props/rules.json", json.dumps({"kinds": {"loom": {"pieces": [{"piece": "loom"}]}}}), True)
        self.put("assets/p/loom.glb", b"glTF")
        self.put("data/release/p.txt", "\n", True)
        self.put("data/world/overlay.var", godot_variant.file_bytes(
            {"data": {"rooms": {"1": {"server_id": "r1", "hand": [{"prop": "loom"}]}}}}))
        self.put("data/world/edges.json.gz", gzip.compress(b"{}"))
        self.put("data/world/surface.json", "{}")
        self.put("data/world/mouth_seats.json", "{}")
        listed = asset_list.generate(os.path.join(self.root, "data", "world"), root=self.root, scan=False)
        rows, _notes = ac.census_of(self.root, PACKS, tracked=self.tracked, asset_list=listed)
        fails, _notes = ac.release_problems(rows, self.root, PACKS, False)
        self.assertTrue([f for f in fails if f.startswith("assets/p/loom.glb: used")], fails)

    def test_texture_tier_follows_its_body(self):
        self.put("src/a.gd", 'const BODY := "res://assets/p/Body_A.glb"\n', True)
        self.put("data/meshy_texture_variants.json", json.dumps({
            "res://assets/p/Body_A.glb": "res://assets/p/low/Body_A.glb",
            "res://assets/p/Body_B.glb": "res://assets/p/low/Body_B.glb"}), True)
        for rel in ("Body_A", "Body_B", "low/Body_A", "low/Body_B"):
            self.put("assets/p/%s.glb" % rel, b"glTF")
        statuses, _rows = self.census()
        self.assertEqual(statuses["assets/p/low/Body_A.glb"], "used")
        self.assertEqual(statuses["assets/p/low/Body_B.glb"], "unreferenced")

    def test_why_and_unused(self):
        self.put("src/a.gd", 'const MODEL: String = "res://assets/p/used.glb"\n', True)
        self.put("assets/p/used.glb", b"glTF")
        self.put("assets/p/lonely.glb", b"glTF")
        rows, notes = ac.census_of(self.root, PACKS, tracked=self.tracked)
        path = os.path.join(self.root, "census.json")
        with open(path, "w") as handle:
            json.dump({"schema": ac.SCHEMA, "notes": notes, "files": rows}, handle)
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            ac.main(["why", "res://assets/p/used.glb", "--census", path])
            ac.main(["unused", "--pack=p", "--census", path])
        text = out.getvalue()
        self.assertIn("src/a.gd: names", text)
        self.assertIn("assets/p/lonely.glb", text.split("used\n", 1)[-1])
        self.assertIn("# Asset census", ac.markdown(rows, notes))


if __name__ == "__main__":
    unittest.main()
