"""The shape of the terrain_fact and terrain_fact_area pieces step 1t writes (bake/facts/terrain_facts.py), read back through
bake.shared.step_pieces.terrain_facts(): the fields of a fact, its kind and source (never the hand), evidence, keys, a unique id, an area in the
areas table and the count of its facts. Run on a made-up map every time and on the store's real pieces when step 1t has run there.

    python3 -m unittest tests.test_terrain_fact_pieces_shape
"""
# reads: world
import os
import sys
import tempfile
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
from bake.facts import terrain_facts  # noqa: E402
from bake.shared import step_pieces  # noqa: E402
from bake.shared.store import NoStore  # noqa: E402

KEY_PREFIXES = ("mume:", "mm:", "fp:")
NUMBER = (int, float)


def problems(data):
    out = []
    if data["schema"] != 1:
        out.append("schema %r" % data["schema"])
    areas = data["areas"]
    seen, counts = set(), {}
    for f in data["facts"]:
        fid = f.get("id", "")
        for field in terrain_facts.FIELDS:
            if field not in f:
                out.append("%s lacks the field %s" % (fid, field))
        if not fid or fid in seen:
            out.append("%r: not a unique id" % fid)
        seen.add(fid)
        if f.get("kind") not in terrain_facts.KINDS:
            out.append("%s: kind %r" % (fid, f.get("kind")))
        if f.get("source") not in terrain_facts.SOURCES:
            out.append("%s: source %r (never the hand)" % (fid, f.get("source")))
        if not str(f.get("evidence", "")).strip():
            out.append("%s: no evidence" % fid)
        if not f.get("rev"):
            out.append("%s: no rev" % fid)
        if not str(f.get("a", "")).startswith(KEY_PREFIXES):
            out.append("%s: a is not an overlay key" % fid)
        two = f.get("kind") in ("rise", "storey")
        if two != str(f.get("b") or "").startswith(KEY_PREFIXES) or (not two and f.get("b") is not None):
            out.append("%s: b is %r" % (fid, f.get("b")))
        if not isinstance(f.get("value"), NUMBER) or isinstance(f.get("value"), bool):
            out.append("%s: value is no number" % fid)
        if not isinstance(f.get("sigma"), NUMBER) or not f["sigma"] > 0:
            out.append("%s: sigma is not above 0" % fid)
        if f.get("area") not in areas:
            out.append("%s: area %r is not in the areas table" % (fid, f.get("area")))
        counts[f.get("area")] = counts.get(f.get("area"), 0) + 1
    for name, info in areas.items():
        if info.get("facts") != counts.get(name, 0):
            out.append("area %s: counts %r facts, holds %d" % (name, info.get("facts"), counts.get(name, 0)))
    return out


class Shape(unittest.TestCase):
    def test_a_made_up_map_writes_pieces_of_the_shape(self):
        mm, k, masks = terrain_facts.synthetic()
        records = [{"upper": "2", "lower": "1", "group_kind": "terrain", "word": "cliff", "step": 3.0, "found": "cliff", "where": "the names"},
                   {"upper": "5", "lower": "4", "group_kind": "shaft", "word": "slope", "step": 4.6, "found": "hole", "where": "x"}]
        hand = {"schema": 1, "facts": [], "veto": [], "height": {}}
        data, _ = terrain_facts.generate(mm, k, masks, [{"name": "tiny", "step": 2.0}], hand,
                                         os.path.join(ROOT, "data/world/bake.json"), records, "a" * 40)
        with tempfile.TemporaryDirectory() as tmp:
            store_file = os.path.join(tmp, "pieces.sqlite")
            terrain_facts.write_store(data, "a" * 40, store_file)
            got = step_pieces.terrain_facts(store_file, require_step=True)
        self.assertTrue(got["facts"])
        self.assertEqual(problems(got), [])
        self.assertEqual(got["map"], {"sha1": "a" * 40})

    def test_the_stores_real_pieces_when_step_1t_has_run(self):
        try:
            got = step_pieces.terrain_facts(require_step=True)
        except (NoStore, LookupError) as error:
            self.skipTest("needs the store's terrain_fact pieces (step 1t): %s" % error)
        self.assertTrue(got["areas"])
        self.assertEqual(problems(got), [])


if __name__ == "__main__":
    unittest.main()
