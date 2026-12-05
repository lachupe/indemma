"""A hand line's room key outlives an edit of the map (FIX.915; fact `room.key`, docs/contracts/facts.json).

The overlay's keys (MapCatalogue.stable_key(), mirrored by bake/keys.py overlay_keys()) were `local:<sha256 of the map file>:<map
id>` for the rooms alike to another even in their neighbours' descriptions: any edit of the map file, a moved room or a re-export,
changed the hash and silently turned every hand line on those rooms off (94 of them, the White Ship's among them); and `fp:`, a
room's content, for the other rooms MUME gave no id. The user (2026-12-05): the server id is the key, and "For them we write down
current mmapper ID": `mm:<MMapper id>`, which MMapper keeps across saves and exports of one map, checked against the map's lineage
(data/world/map_lineage.json). Rules, not map state:

- no key by a file's hash (or by any salt) or by content (`fp:`) stands in data/ or is read or made by code: ratchet 0 (red on
  the branch for data/world_overlay.json's 3 `fp:` keys until the landing runs tools/fix915_rekey.py --write --world-overlay
  in the main checkout); no code but the one maker and its mirror makes an `mm:` key;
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
CODE = ("bake/", "src/", "tools/", "tests/")
ALLOW = ("tests/test_room_key_stable.py", "tools/fix915_rekey.py")
# The game, the bake and the tools (not the tests, which name the old forms to see them refused).
MAKERS = ("bake/", "src/", "tools/")
# No code reads `fp:` as a key form (the user, 2026-12-05: "no old ways should stay"); tools/fix915_rekey.py, the one-off
# that read the old keys once, is the only one.
FP_FORM = re.compile(r"""['"]fp:|FINGERPRINT_PREFIX""")
# No code makes an `mm:` key but its one maker and its mirror (fact room.key).
MM_MAKER = re.compile(r"""LINEAGE_PREFIX\s*\+|['"]mm:['"]\s*[+%]|['"]mm:%|f['"]mm:\{""")
MM_MAKERS = ("src/shared/map/map_catalogue.gd", "bake/keys.py", "tools/fix915_rekey.py")
# `local:` is still the profile's key of a room MUME gave no id (`local:<map id>`, RoomKey.profile_id(), ProfileKnowledge, and
# the probes that start in a room by it): a scheme of its own, kept until the profile's records move to `mm:` (a follow-up of
# FIX.915: the players' profiles hold it). These files only; the list only shrinks. No other code reads `local:` as a key.
LOCAL_FORM = re.compile(r"""['"]local:|LOCAL_PREFIX""")
KNOWN_LOCAL_PROFILE = {
    "src/runtime/core/imported_source.gd",
    "src/runtime/profile/profile_knowledge.gd",
    "src/shared/map/room_key.gd",
    "src/shared/profile/discovery_policy.gd",
    "tools/bake_probe.gd",
    "tools/band_body_probe.gd",
    "tools/batch_probe.gd",
    "tools/bridge_ends_probe.gd",
    "tools/building_fit_census.gd",
    "tools/crossing_probe.gd",
    "tools/deck_surfaces_probe.gd",
    "tools/door_objects_census.gd",
    "tools/flicker_census.gd",
    "tools/floating_stones_census.gd",
    "tools/frame_cost_probe.gd",
    "tools/land_mask_probe.gd",
    "tools/long_frames_probe.gd",
    "tools/perf_probe.gd",
    "tools/place_probe.gd",
    "tools/reach_probe.gd",
    "tools/render_probe.gd",
    "tools/room_nodes_probe.gd",
    "tools/surface_index_probe.gd",
    "tools/visible_edges_probe.gd",
}
KEY = re.compile(r"(?<![0-9a-zA-Z_])(?:mume:\d+|fp:[0-9a-f]{12}|mm:\d+)(?![0-9a-zA-Z])")
STORES = (".json", ".jsonl", ".tsv", ".gz", ".txt", ".csv")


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
                # No allow list: data/world_overlay.json, the game's own overlay, is rewritten in the main checkout at landing
                # (tools/fix915_rekey.py --write --world-overlay).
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

    def test_no_code_reads_an_old_form_or_makes_an_mm_key_of_its_own(self):
        fp, mm, local = [], [], []
        for name in tracked(MAKERS):
            if name in ALLOW or not name.endswith((".py", ".gd")):
                continue
            text = read(name)
            for number, line in enumerate(text.split("\n"), 1):
                if FP_FORM.search(line):
                    fp.append("%s:%d: %s" % (name, number, line.strip()[:100]))
                if MM_MAKER.search(line) and name not in MM_MAKERS:
                    mm.append("%s:%d: %s" % (name, number, line.strip()[:100]))
            if LOCAL_FORM.search(text) and name not in KNOWN_LOCAL_PROFILE:
                local.append(name)
        self.assertEqual(fp, [], "code reading `fp:` as a key form (FIX.915: gone)")
        self.assertEqual(mm, [], "code making an mm: key itself: ask MapCatalogue.stable_key() or bake/keys.py overlay_keys()")
        self.assertEqual(local, [], "code reading `local:` as a key outside the profile's scheme (KNOWN_LOCAL_PROFILE)")

    def test_the_maker_keys_alike_rooms_by_map_id(self):
        room = lambda: dict(name="Field", desc="Grass.", terrain="FIELD", server="", exs={"e": [3]}, xf={"e": set()})
        mm = {1: room(), 2: room(), 3: dict(name="Ford", desc="Water.", terrain="FIELD", server="", exs={}, xf={})}
        made = keys.overlay_keys(mm)
        self.assertEqual((made[1], made[2], made[3]), ("mm:1", "mm:2", "mm:3"))
        self.assertEqual(keys.overlay_keys(mm), made, "the export's hash keys nothing")


# The user (2026-12-05): "We should never reference the map hash." Stored answers are tied per entry to the input facts they
# were made from (a room's coordinates, its facts, its terrain), never to the map file. These lists are the references standing
# when FIX.915's key slice landed, by sha256 or sha1 (found.json, the readings layers, terrain_facts, relief, the readings' index,
# world.json, ...): they only shrink (the per-entry stamps are the next slice, with Bake reshaping's stored answers). A new file
# that names the map's hash fails here. data/store.json is the store's catalogue of its files, not a stamp: not scanned.
MAP_HASH_IN_CODE = re.compile(r"source_hash|(file_hash|sha256_of|sha1_of|get_sha256)\([^)]*map")
KNOWN_MAP_HASH_CODE = {
    "bake/common.py",
    "bake/folk.py",
    "bake/knowledge.py",
    "bake/masonry.py",
    "bake/pandora_match.py",
    "bake/readings.py",
    "bake/room_reading.py",
    "bake/sky.py",
    "bake/spaces.py",
    "bake/steps/found_tool.gd",
    "src/runtime/features/edit/mapedit_request.gd",
    "src/runtime/session/sync_map.gd",
    "src/shared/map/found_layer.gd",
    "src/shared/map/map_catalogue.gd",
    "src/shared/map/space_rules_load.gd",
    "tools/geo_tool.gd",
    "tools/map_report.gd",
    "tools/migrate_tasks.py",
    "tools/pandora_place.py",
    "tools/preflight.py",
    "tools/relief_reading_sides.py",
    "tools/room_mobs.gd",
    "tools/room_scout.py",
    "tools/special_places.py",
    "tools/terrain_facts.gd",
    "tools/terrain_facts.py",
    "tools/world_bake.py",
    "tools/zone_models.gd",
}
KNOWN_MAP_HASH_DATA = {
    "data/overlays/found.json",
    "data/overlays/props.json.gz",
    "data/overlays/readings_light.json",
    "data/overlays/readings_materials.json",
    "data/world/manifest.json",
    "data/world/pandora_match.json",
    "data/world/readings/index.json",
    "data/world/readings/sides/index.json",
    "data/world/relief.json",
    "data/world/terrain_facts.json",
    "data/world/world.json",
}
NOT_A_STAMP = ("data/store.json",)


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
        from bake.common import sha1_of
        stamps = (keys.file_hash(path, "sha256"), sha1_of(path))
        found = {n for n in tracked(("data/",)) if n.endswith(STORES) and n not in NOT_A_STAMP
                 and any(stamp in read(n) for stamp in stamps)}
        self.assertEqual(sorted(found - KNOWN_MAP_HASH_DATA), [], "data stamped with the map file's sha256 or sha1 (FIX.915: never)")
        self.assertEqual(sorted(KNOWN_MAP_HASH_DATA - found), [], "no longer stamped: take them out of KNOWN_MAP_HASH_DATA (it only shrinks)")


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
    """On the shipped map: one room moved, one room's words changed, the ids renumbered. Every key of every store of data/
    (the hand layers, found.json, the readings and their .gz, the bake's own outputs)."""

    @classmethod
    def setUpClass(cls):
        path = paths.map_path()
        if not os.path.exists(path):
            raise unittest.SkipTest("no map at %s (tools/store.sh pull)" % path)
        from bake.pandora_survey import load_mmapper
        cls.mm = load_mmapper(path)
        cls.resolve = staticmethod(keys.resolver(cls.mm))
        cls.layer_keys = set()
        for name in tracked(("data/",)):
            if name.endswith(STORES):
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

    def test_every_mm_key_names_a_room_mume_gave_no_id(self):
        self.assertTrue(any(k.startswith("mm:") for k in self.layer_keys), "no mm: key in data: tools/fix915_rekey.py --write")
        dead = sorted(k for k in self.layer_keys if k.startswith("mm:") and self.named[k] is None)
        self.assertEqual(dead, [], "mm: keys naming no room of the map")
        # The bake looks keys up forwards (key -> room): an mm: key on a room that has a server id is one a map of another
        # lineage, or a rekey left behind; it is rekeyed to mume: (tools/map_rekey.py), never left.
        served = sorted(k for k in self.layer_keys if k.startswith("mm:") and self.named[k] is not None
                        and self.mm[self.named[k]].get("server"))
        self.assertEqual(served, [], "mm: keys naming a room with a server id")

    def test_a_moved_room_keeps_every_key(self):
        mm = copy.deepcopy(self.mm)
        room = 11998 if 11998 in mm else next(iter(mm))
        mm[room]["y"] = int(mm[room]["y"] or 0) + 1
        self.assertEqual(keys.overlay_keys(mm), keys.overlay_keys(self.mm))
        self.assertEqual(self.changed(mm), {})

    def test_changed_words_keep_every_key(self):
        # Rooms MUME gave no id with hand lines (95615, the White Ship's hold, was keyed by the file's hash; the others by their
        # words), a neighbour of one, and a room with a server id: an edit of their words moves no key.
        unserved = sorted({self.named[k] for k in self.layer_keys if k.startswith("mm:") and self.named[k] is not None})
        picked = ([95615] if 95615 in self.mm else []) + unserved[:2]
        picked += [j for i in unserved[:1] for t in self.mm[i]["exs"].values() for j in t if j in self.mm][:1]
        picked += [i for i in sorted(self.mm) if self.mm[i].get("server")][:1]
        for room in picked:
            mm = copy.deepcopy(self.mm)
            mm[room]["desc"] = mm[room]["desc"] + "A new line of words.\n"
            mm[room]["name"] = mm[room]["name"] + " (renamed)"
            self.assertEqual(self.changed(mm), {}, "room %d's words changed: keys that lost their room" % room)

    def test_another_lineage_answers_no_mm_key(self):
        shifted = {i + 7: room for i, room in self.mm.items()}
        self.assertEqual(keys.lineage(shifted)[0], "other")
        resolve = keys.resolver(shifted)
        self.assertTrue(all(resolve(k) is None for k in self.layer_keys if k.startswith("mm:")))
        self.assertEqual(keys.lineage(self.mm)[0], "same")


if __name__ == "__main__":
    unittest.main()
