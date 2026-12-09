"""tools/made_for.py (FEAT.507, ADR 0254): the made-for table's rules, on small made-up tables (never today's bindings).

    python3 -m unittest tests.test_made_for
"""
# guards: data/mobs/*.json data/asset-provenance.json data/release/*.txt tools/images/tripo_install.py
import json
import re
import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools"), os.path.join(ROOT, "tools", "images")]

import made_for as mf  # noqa: E402

WOLF = "res://assets/creatures/tripo/Demon_Wolf_Tripo.glb"
OLD = "res://assets/creatures/meshy/Old_Wolf_Meshy.glb"


def problems(table, mobs=None, notables=None, made=None, released=None):
    mobs = {"demon wolf": {}, "black wolf": {}} if mobs is None else mobs
    return mf.table_problems(ROOT, table, mobs, notables or {}, made or {}, released)


class Rules(unittest.TestCase):
    def test_a_clean_binding_passes(self):
        table = {"bindings": [{"model": WOLF, "mobs": ["demon wolf", "black wolf"]}]}
        self.assertEqual(problems(table, released={WOLF[len(mf.RES):]}), [])

    def test_a_bound_model_outside_the_release_fails(self):
        table = {"bindings": [{"model": WOLF, "mobs": ["demon wolf"]}]}
        self.assertTrue(any("not in the release set" in f for f in problems(table, released=set())))

    def test_a_key_bound_twice_fails(self):
        table = {"bindings": [{"model": WOLF, "mobs": ["demon wolf"]}, {"model": OLD, "mobs": ["demon wolf"]}]}
        self.assertTrue(any("bound twice" in f for f in problems(table)))

    def test_an_unknown_mob_fails(self):
        table = {"bindings": [{"model": WOLF, "mobs": ["no such wolf"]}]}
        self.assertTrue(any("no such key" in f for f in problems(table)))

    def test_a_second_writer_fails(self):
        mobs = {"demon wolf": {"model": {"by": "hand", "model": OLD}}}
        table = {"bindings": [{"model": WOLF, "mobs": ["demon wolf"]}]}
        self.assertTrue(any("one writer" in f for f in problems(table, mobs=mobs)))
        notables = {"fenrir": {"names": ["fenrir"], "models": [OLD]}}
        table = {"bindings": [{"model": WOLF, "notables": ["fenrir"]}]}
        self.assertTrue(any("one writer" in f for f in problems(table, notables=notables)))
        copy = {"fenrir": {"names": ["fenrir"], "models": [OLD]}}
        fails = mf.table_problems(ROOT, table, {}, {"fenrir": {"names": ["fenrir"]}}, {}, None, {"demo.json": copy})
        self.assertTrue(any("one writer" in f and "demo.json" in f for f in fails))

    def test_a_shadowed_binding_fails(self):
        # A notable bound to the wolf names a mob whose hand entry draws another model.
        mobs = {"demon wolf": {"model": {"by": "hand", "model": OLD}}}
        notables = {"fenrir": {"names": ["the demon wolf"]}}
        table = {"bindings": [{"model": WOLF, "notables": ["fenrir"]}]}
        self.assertTrue(any(f.startswith("shadow") for f in problems(table, mobs=mobs, notables=notables)))
        # A bound mob that an unbound notable with another model names.
        mobs = {"demon wolf": {}}
        notables = {"fenrir": {"names": ["demon wolf"], "models": [OLD]}}
        table = {"bindings": [{"model": WOLF, "mobs": ["demon wolf"]}]}
        self.assertTrue(any(f.startswith("shadow") for f in problems(table, mobs=mobs, notables=notables)))

    def test_a_notable_a_bound_room_line_draws_over_fails(self):
        mobs = {"line:a demon wolf howls here": {}}
        notables = {"fenrir": {"names": ["demon wolf"], "models": [OLD]}}
        table = {"bindings": [{"model": WOLF, "mobs": ["line:a demon wolf howls here"]}]}
        self.assertTrue(any(f.startswith("shadow") for f in problems(table, mobs=mobs, notables=notables)))

    def test_a_made_for_model_no_binding_uses_fails_unless_waiting(self):
        made = {WOLF: "tripo-studio-x"}
        self.assertTrue(any("no binding uses it" in f for f in problems({"bindings": []}, made=made)))
        self.assertEqual(problems({"bindings": [], "waiting": [{"model": WOLF}]}, made=made), [])

    def test_a_bound_model_may_wait_for_more_mobs_only_when_it_says_so(self):
        table = {"bindings": [{"model": WOLF, "mobs": ["demon wolf"]}], "waiting": [{"model": WOLF}]}
        self.assertTrue(any("both bound and waiting" in f for f in problems(table)))
        table["waiting"][0]["more"] = True
        self.assertEqual(problems(table), [])

    def test_bind_writes_one_line_and_moves_a_key(self):
        root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, root)
        os.makedirs(os.path.join(root, "data", "mobs"))
        with open(os.path.join(root, mf.TABLE), "w") as f:
            json.dump({"bindings": [{"model": OLD, "mobs": ["demon wolf"]}], "waiting": [{"model": WOLF}]}, f)
        mf.bind(root, WOLF, mobs=["demon wolf"], said="this is the model for a demon wolf", said_on="2026-12-04")
        with open(os.path.join(root, mf.TABLE)) as f:
            table = json.load(f)
        self.assertEqual([(b["model"], b.get("mobs")) for b in table["bindings"]], [(WOLF, ["demon wolf"])])
        self.assertEqual(table["waiting"], [])
        self.assertEqual(table["bindings"][0]["said"], "this is the model for a demon wolf")

    def test_bind_keeps_the_record_beside_the_users_words(self):
        root = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, root)
        os.makedirs(os.path.join(root, "data", "mobs"))
        with open(os.path.join(root, mf.TABLE), "w") as f:
            json.dump({"bindings": [{"model": WOLF, "mobs": ["demon wolf"], "said": "wolves"}], "waiting": []}, f)
        mf.bind(root, WOLF, mobs=["black wolf"], record="batch #1: `black wolf`", pack="p", request="mob:wolf")
        with open(os.path.join(root, mf.TABLE)) as f:
            line = json.load(f)["bindings"][0]
        self.assertEqual((line["mobs"], line["said"], line["record"], line["pack"], line["request"]),
                         (["black wolf", "demon wolf"], "wolves", ["batch #1: `black wolf`"], "p", "mob:wolf"))


def name_parts(stem):
    """The words the creature catalogue's scan reads in a file stem (CreatureCatalogue.tokens_of(): `_` and a
    lower-to-upper step split words)."""
    return {p.lower() for chunk in stem.split("_") for p in re.findall(r"[A-Z]?[a-z0-9]+|[A-Z]+(?![a-z])", chunk)}


class Naming(unittest.TestCase):
    """A model is named after the mob it was made for (the user, 2026-12-05: "rename the files to the target mobs
    name"), and the name never pools the body with other mobs."""

    def test_a_model_is_named_after_its_mob(self):
        self.assertEqual(mf.model_name("swarm of blow-flies"), "Swarm_Of_Blow_Flies")
        self.assertEqual(mf.model_name("a huge, black wolf"), "Huge_Black_Wolf")
        self.assertEqual(mf.model_name("maranwë"), "Maranwe")
        self.assertEqual(mf.model_name("line:a partridge attempts to hide in the undergrowth"),
                         "Partridge_Attempts_To_Hide_In")

    def test_a_pool_word_never_reads_as_a_word_of_the_name(self):
        for key in ("grey wolf", "wolf spider", "huge, black wolf", "swarm of bee flies"):
            stem = mf.model_name(key, {"wolf", "spider", "bee"})
            self.assertTrue(stem, key)
            self.assertFalse(name_parts(stem) & {"wolf", "spider", "bee"}, stem)

    def test_a_name_that_is_one_pool_word_asks_the_installer(self):
        self.assertEqual(mf.model_name("goose", {"goose"}), "")

    def test_the_install_finds_the_mob_from_the_batch_folder(self):
        import tripo_install
        self.assertEqual(tripo_install.slug_of("huge, black wolf"), "huge-black-wolf")
        self.assertEqual(tripo_install.slug_of("dúnadan soldier"), "dunadan-soldier")
        self.assertEqual(tripo_install.slug_of("line:a partridge attempts to hide"), "line-a-partridge-attempts-to-hide")


class ShippedTable(unittest.TestCase):
    """The gate's check: the shipped table keeps the rules above (tools/made_for.py check)."""

    def test_the_shipped_table_keeps_the_rules(self):
        released = mf.released_files(ROOT)
        fails = mf.table_problems(ROOT, mf.load(ROOT, mf.TABLE), mf.load(ROOT, mf.MOBS)["mobs"],
                                  mf.load(ROOT, mf.NOTABLES)["notables"], mf.made_by_user(ROOT), released,
                                  mf.notable_copies(ROOT))
        self.assertEqual(fails, [], "\n".join(fails[:40]))


if __name__ == "__main__":
    unittest.main()
