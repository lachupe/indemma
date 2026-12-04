"""A hand line's room key outlives an edit of the map (FIX.915; fact `room.key`, docs/contracts/facts.json).

The overlay's keys (MapCatalogue.stable_key(), mirrored by bake/keys.py overlay_keys()) were `local:<sha256 of the map file>:<map
id>` for the rooms alike to another even in their neighbours' descriptions: any edit of the map file, a moved room or a re-export,
changed the hash and silently turned every hand line on those rooms off (94 of them, the White Ship's among them); and `fp:`, a
room's content, for the other rooms MUME gave no id. The user (2026-12-05): the server id is the key, and "For them we write down
current mmapper ID": `mm:<MMapper id>`, which MMapper keeps across saves and exports of one map, checked against the map's lineage
(data/world/map_lineage.json). Rules, not map state:

- no key by a file's hash (or by any salt) stands in data/ or is made by code: ratchet 0;
- a key is an identity, never content (the user; Fable's review agreed): a map with one room moved, and one with
  the words of a room MUME gave no id (a former `fp:` room, a neighbour of one, a former `local:` room) changed, keeps every key of
  every layer naming the room it named; no store of data/ names a room by `fp:` any more (the fallback matcher still reads one);
- a map of another lineage (ids renumbered: MMapper's `map compact-ids`, or another player's map) answers no `mm:` key, and says
  so; File > Merge gives the merged-in rooms new ids and keeps the others';
- no new code or data names the map file's sha256 (the user, 2026-12-05: "We should never reference the map hash");
- every `mm:` key of data/ names a room of the current map (the overlay check; tests/test_hand_room_keys.py holds the hand layers).

    python3 -m unittest tests.test_room_key_stable
"""
from __future__ import annotations

import copy
import gzip
import os
import re
import subprocess
import sys
import unittest

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
if ROOT not in sys.path:
    sys.path.insert(0, ROOT)

from bake import keys, paths  # noqa: E402

# A key by a map file's hash or a salt, as data held them before FIX.915.
OLD_KEY = re.compile(r"(?<![0-9a-zA-Z_])local:(?:[0-9a-f]{8,}|[a-z]+):\d+")
# Code that makes one: a format or a concatenation of `local:` with a hash.
OLD_MAKER = re.compile(r"""local:%s:|['"]local:['"]\s*\+\s*\w*(hash|salt)|LOCAL_PREFIX\s*\+\s*[\w.]*source_hash""")
FP_KEY = re.compile(r"(?<![0-9a-zA-Z_])fp:[0-9a-f]{12}(?![0-9a-zA-Z])")
# The game's own overlay, never written from a worktree (AGENTS.md): its old `fp:` keys are read by the fallback matcher.
FP_ALLOWED = ("data/world_overlay.json",)
CODE = ("bake/", "src/", "tools/", "tests/")
ALLOW = ("tests/test_room_key_stable.py", "tools/fix915_rekey.py")
KEY = re.compile(r"(?<![0-9a-zA-Z_])(?:mume:\d+|fp:[0-9a-f]{12}|mm:\d+)(?![0-9a-zA-Z])")
# The layers whose keys the moved-map checks follow: every hand layer and the found layer (not the bake's own outputs).
LAYER_FOLDERS = ("data/overlays/", "data/props/murals.json", "data/world/readings/retired/", "data/special_places.json")


def tracked(prefixes):
    names = subprocess.run(["git", "ls-files"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split("\n")
    return [n for n in names if n.startswith(prefixes)]


def read(name):
    path = os.path.join(ROOT, name)
    try:
        if name.endswith(".gz"):
            with gzip.open(path, "rt", encoding="utf-8") as handle:
                return handle.read()
        with open(path, encoding="utf-8") as handle:
            return handle.read()
    except (OSError, UnicodeDecodeError, EOFError):
        return ""


class NoHashKeys(unittest.TestCase):
    def test_no_key_by_a_file_hash_or_by_content_in_data(self):
        found = []
        for name in tracked(("data/",)):
            if name.endswith((".json", ".jsonl", ".tsv", ".gz", ".txt", ".csv")):
                found += ["%s: %s" % (name, m) for m in sorted(set(OLD_KEY.findall(read(name))))][:3]
                if name not in FP_ALLOWED:
                    found += ["%s: %s" % (name, m) for m in sorted(set(FP_KEY.findall(read(name))))][:3]
        self.assertEqual(found, [], "keys by a map file's hash or a room's content: rewrite them (tools/fix915_rekey.py --write)")

    def test_no_code_makes_one(self):
        found = []
        for name in tracked(CODE):
            if name in ALLOW or not name.endswith((".py", ".gd", ".sh", ".json")):
                continue
            for number, line in enumerate(read(name).split("\n"), 1):
                if OLD_MAKER.search(line) or OLD_KEY.search(line):
                    found.append("%s:%d: %s" % (name, number, line.strip()[:120]))
        self.assertEqual(found, [], "code that makes or holds a key by a map file's hash (FIX.915: `mm:<map id>`)")

    def test_the_maker_keys_alike_rooms_by_map_id(self):
        room = lambda: dict(name="Field", desc="Grass.", terrain="FIELD", server="", exs={"e": [3]}, xf={"e": set()})
        mm = {1: room(), 2: room(), 3: dict(name="Ford", desc="Water.", terrain="FIELD", server="", exs={}, xf={})}
        made = keys.overlay_keys(mm, "a" * 64)
        self.assertEqual((made[1], made[2], made[3]), ("mm:1", "mm:2", "mm:3"))
        self.assertEqual(keys.overlay_keys(mm), made, "the export's hash keys nothing")


# The user (2026-12-05): "We should never reference the map hash." Stored answers are tied per entry to the input facts they
# were made from (a room's coordinates, its facts, its terrain), never to the map file. These lists are the references standing
# when FIX.915's key slice landed: they only shrink (the per-entry stamps are the next slice, with Bake reshaping's stored
# answers). A new file that names the map's sha256 fails here.
MAP_HASH_IN_CODE = re.compile(r"source_hash|(file_hash|sha256_of|sha1_of|get_sha256)\([^)]*map")
KNOWN_MAP_HASH_CODE = {
    "bake/common.py",
    "bake/folk.py",
    "bake/knowledge.py",
    "bake/masonry.py",
    "bake/pandora_match.py",
    "bake/readings.py",
    "bake/room_floors.py",
    "bake/room_reading.py",
    "bake/side_facts.py",
    "bake/side_houses.py",
    "bake/sky.py",
    "bake/spaces.py",
    "bake/steps/found_tool.gd",
    "bake/story.py",
    "src/runtime/features/edit/mapedit_request.gd",
    "src/runtime/session/sync_map.gd",
    "src/shared/map/found_layer.gd",
    "src/shared/map/map_catalogue.gd",
    "src/shared/map/space_rules_load.gd",
    "tools/asset_list.py",
    "tools/exits_census.py",
    "tools/feature_catalogue.py",
    "tools/geo_tool.gd",
    "tools/map_report.gd",
    "tools/migrate_tasks.py",
    "tools/pandora_place.py",
    "tools/preflight.py",
    "tools/reading_targets.py",
    "tools/relief_read.py",
    "tools/relief_reading_sides.py",
    "tools/room_mobs.gd",
    "tools/room_record.py",
    "tools/room_scout.py",
    "tools/sides_study.py",
    "tools/special_places.py",
    "tools/terrain_facts.gd",
    "tools/terrain_facts.py",
    "tools/world_bake.py",
    "tools/zone_models.gd",
}
KNOWN_MAP_HASH_DATA = {
    "data/overlays/props.json.gz",
    "data/overlays/found.json",
    "data/overlays/readings_light.json",
    "data/overlays/readings_materials.json",
    "data/store.json",
    "data/world/manifest.json",
    "data/world/world.json",
}


class NoMapHash(unittest.TestCase):
    def test_no_new_code_hashes_the_map(self):
        found = {n for n in tracked(("src/", "bake/", "tools/")) if n.endswith((".py", ".gd", ".sh")) and n not in ALLOW
                 and MAP_HASH_IN_CODE.search(read(n))}
        self.assertEqual(sorted(found - KNOWN_MAP_HASH_CODE), [], "code that names the map file's hash (FIX.915: never; stamp per entry)")
        gone = sorted(KNOWN_MAP_HASH_CODE - found)
        self.assertEqual(gone, [], "no longer hash the map: take them out of KNOWN_MAP_HASH_CODE (it only shrinks)")

    def test_no_new_data_names_the_map_hash(self):
        path = paths.map_path()
        if not os.path.exists(path):
            raise unittest.SkipTest("no map at %s" % path)
        digest = keys.file_hash(path, "sha256")
        found = {n for n in tracked(("data/",)) if digest in read(n)}
        self.assertEqual(sorted(found - KNOWN_MAP_HASH_DATA), [], "data stamped with the map file's sha256 (FIX.915: never)")


class LineageRecord(unittest.TestCase):
    def test_the_record_has_anchors(self):
        record = keys.read_lineage()
        self.assertGreaterEqual(len(record.get("anchors") or {}), keys.LINEAGE_MIN_ANCHORS, keys.LINEAGE_FILE)

    def test_verdicts(self):
        record = {"lineage": "t", "anchors": {str(i): str(1000 + i) for i in range(10)}}
        mm = {i: dict(server=str(1000 + i)) for i in range(20)}
        self.assertEqual(keys.lineage(mm, record)[0], "same")
        shifted = {i + 1: room for i, room in mm.items()}
        self.assertEqual(keys.lineage(shifted, record)[0], "other")
        self.assertEqual(keys.lineage({1: dict(server="")}, record)[0], "unchecked")
        mm[5]["server"] = "77"     # a server id fixed since: one anchor of ten off is the same lineage
        self.assertEqual(keys.lineage(mm, record)[0], "same")


class StableOnTheMap(unittest.TestCase):
    """On the shipped map: one room moved, one room's words changed, the ids renumbered."""

    @classmethod
    def setUpClass(cls):
        path = paths.map_path()
        if not os.path.exists(path):
            raise unittest.SkipTest("no map at %s (tools/store.sh pull)" % path)
        from bake.pandora_survey import load_mmapper
        cls.mm = load_mmapper(path)
        cls.resolve = staticmethod(keys.resolver(cls.mm))
        cls.layer_keys = set()
        for name in tracked(LAYER_FOLDERS):
            if name.endswith((".json", ".jsonl", ".tsv")):
                cls.layer_keys |= set(KEY.findall(read(name)))
        cls.named = {k: cls.resolve(k) for k in cls.layer_keys}

    def changed(self, mm):
        """{key: (room before, room after)} of the layers' keys that named a room and name another, or none, in `mm`."""
        after = keys.resolver(mm)
        out = {}
        for key, before in self.named.items():
            if before is not None and after(key) != before:
                out[key] = (before, after(key))
        return out

    def test_the_layers_name_rooms_by_id(self):
        self.assertTrue(any(k.startswith("mm:") for k in self.layer_keys), "no id: key in the layers: tools/fix915_rekey.py --write")
        dead = sorted(k for k in self.layer_keys if k.startswith("mm:") and self.named[k] is None)
        self.assertEqual(dead, [], "id: keys naming no room of the map")

    def test_a_moved_room_keeps_every_key(self):
        mm = copy.deepcopy(self.mm)
        room = 11998 if 11998 in mm else next(iter(mm))
        mm[room]["y"] = int(mm[room]["y"] or 0) + 1
        self.assertEqual(keys.overlay_keys(mm), keys.overlay_keys(self.mm))
        self.assertEqual(self.changed(mm), {})

    def test_changed_words_keep_every_key(self):
        fingerprinted = keys.fingerprint_keys(self.mm)          # the rooms keyed `fp:` before FIX.915
        hand = sorted({self.named[k] for k in self.layer_keys if k.startswith("mm:") and self.named[k] is not None})
        former_fp = [i for i in hand if i in fingerprinted][:2]
        self.assertTrue(former_fp, "no hand line on a room once keyed fp:")
        neighbour = [j for i in former_fp for t in self.mm[i]["exs"].values() for j in t if j in self.mm][:1]
        former_local = [i for i in hand if i not in fingerprinted][:1]
        for room in former_fp + neighbour + former_local:
            mm = copy.deepcopy(self.mm)
            mm[room]["desc"] = mm[room]["desc"] + "A new line of words.\n"
            mm[room]["name"] = mm[room]["name"] + " (renamed)"
            self.assertEqual(self.changed(mm), {}, "room %d's words changed: keys that lost their room" % room)

    def test_another_lineage_answers_no_id_key(self):
        shifted = {i + 7: room for i, room in self.mm.items()}
        self.assertEqual(keys.lineage(shifted)[0], "other")
        resolve = keys.resolver(shifted)
        self.assertTrue(all(resolve(k) is None for k in self.layer_keys if k.startswith("mm:")))
        self.assertEqual(keys.lineage(self.mm)[0], "same")


if __name__ == "__main__":
    unittest.main()
