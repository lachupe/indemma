"""tools/made_for.py (FEAT.507, ADR 0254): the made-for table's rules, on small made-up tables (never today's bindings).

    python3 -m unittest tests.test_made_for
"""
# guards: data/mobs/*.json data/asset-provenance.json data/release/*.txt tools/images/tripo_install.py
import json
import os
import shutil
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path[:0] = [ROOT, os.path.join(ROOT, "tools")]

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


class ShippedTable(unittest.TestCase):
    """The gate's check: the shipped table keeps the rules above (tools/made_for.py check)."""

    def test_the_shipped_table_keeps_the_rules(self):
        released = mf.released_files(ROOT)
        fails = mf.table_problems(ROOT, mf.load(ROOT, mf.TABLE), mf.load(ROOT, mf.MOBS)["mobs"],
                                  mf.load(ROOT, mf.NOTABLES)["notables"], mf.made_by_user(ROOT), released)
        self.assertEqual(fails, [], "\n".join(fails[:40]))


if __name__ == "__main__":
    unittest.main()
