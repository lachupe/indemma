"""The real-map proof of the piece store's slice 1 (FEAT.514, ADR 0256; the slice plan's proof, storage bake-model). Not a unit test: real
data, about two minutes. Prints PROOF lines; exit 1 on any difference.

    python3 tools/pieces_proof.py [--map=M] [--keep]

- cold: an empty store's exports == the whole-map run (the old writers where they still exist: folk.write_people(),
  terrain_facts.readings_everywhere(); and always build_people() / reading_facts() over the whole map), byte for byte, both files.
- for each edit (a moved room, a room's area, a renamed place a fact names, a per-room hand entry, a group hand entry):
  the incremental export (the edit run on a copy of the cold store) == the cold export of the edited inputs == the whole-map run of
  the edited inputs, both files; and, where the edit must change something, the whole-map run differs from the base.
Edits are made in a scratch folder (bake.paths.scratch_dir()); no repository file is touched.
"""
from __future__ import annotations

import argparse
import filecmp
import json
import os
import re
import shutil
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.dirname(HERE), HERE]
import terrain_facts as tf  # noqa: E402
import transform_facts  # noqa: E402
from bake import folk, ingest, paths, pandora_match as pm, room_reading, transform, transform_people  # noqa: E402
from bake.common import PROJECT  # noqa: E402
from bake.readings import load_readings  # noqa: E402
from bake.store import Store  # noqa: E402

READINGS = os.path.join(PROJECT, "data", "world", "readings")
QUIET = lambda *a, **k: None    # noqa: E731
FILES = ("people.json", "reading_facts.json")


def whole(map_path, project, out, readings=READINGS):
    """The whole-map run of the rules (no store): people.json and reading_facts.json in the transformers' file form."""
    os.makedirs(out, exist_ok=True)
    mm = room_reading.load(map_path)
    from bake import keys as keys_mod
    built = folk.build_people(mm, folk.layers(project))
    back = {k: i for i, k in keys_mod.overlay_keys(mm).items()}
    people = {k: {"people": v, "by": built["by"][k], "id": str(back[k])} for k, v in built["people"].items()}
    transform_people.dump(transform_people.document(people, built["unseated"]), os.path.join(out, FILES[0]))
    mp = pm.load_mmapper(map_path)
    keys = pm.overlay_keys(mp)
    facts, _info = tf.reading_facts(set(keys.values()), mp, keys, load_readings(mp, readings), "", tf.EVERYWHERE)
    facts = tf.unstamped(facts)
    tf.write_reading_facts({"schema": tf.SCHEMA, "generated_by": tf.READING_FACTS_BY, "area": tf.EVERYWHERE, "what": tf.READING_FACTS_WHAT,
                            "counts": tf.everywhere_counts(facts), "facts": facts}, os.path.join(out, FILES[1]))


def old_writers(map_path, project, out):
    """Commit A's whole-map writers, where they still exist (deleted by commit C): None when gone."""
    if not hasattr(folk, "write_people") or not hasattr(tf, "readings_everywhere"):
        return None
    os.makedirs(out, exist_ok=True)
    folk.write_people(map_path, os.path.join(out, FILES[0]), project=project, say=QUIET)
    mp = pm.load_mmapper(map_path)
    data, _info = tf.readings_everywhere(mp, pm.overlay_keys(mp), load_readings(mp, READINGS))
    tf.write_reading_facts(data, os.path.join(out, FILES[1]))
    return out


def store_run(store_path, map_path, project, out):
    os.makedirs(out, exist_ok=True)
    store = Store(store_path)
    try:
        got = {}
        for T, name in ((transform_people, FILES[0]), (transform_facts, FILES[1])):
            got[T.NAME] = transform.run(T, store, map_path, os.path.join(out, name), READINGS, project, say=QUIET)
    finally:
        store.close()
    return got


def same(a, b):
    return [name for name in FILES if not filecmp.cmp(os.path.join(a, name), os.path.join(b, name), shallow=False)]


def say_counts(counts):
    return "; ".join("%s woken %d computed %d changed %d" % (n, c["woken"], c["computed"], c["changed"]) for n, c in counts.items())


# --- the edits --------------------------------------------------------------------------------------------------------
def edit_room(map_path, out, room_id, fn):
    """A copy of the map with the <room id="room_id"> block passed through fn(text)."""
    text = open(map_path, encoding="utf-8").read()
    m = re.search(r'    <room id="%d" .*?</room>\n' % room_id, text, re.S)
    if not m:
        raise SystemExit("no room %d in %s" % (room_id, map_path))
    block = fn(m.group(0))
    if block == m.group(0):
        raise SystemExit("the edit of room %d changed nothing" % room_id)
    with open(out, "w", encoding="utf-8") as handle:
        handle.write(text[:m.start()] + block + text[m.end():])
    return out


def room_id_of(map_path, server_id):
    text = open(map_path, encoding="utf-8").read()
    m = re.search(r'<room id="(\d+)" server_id="%s"' % server_id, text)
    return int(m.group(1)) if m else None


def project_copy(scratch, name):
    """A project folder holding a copy of the step's layers (ingest.LAYERS) only: the people step reads them under `project`."""
    root = os.path.join(scratch, name)
    for rel in ingest.LAYERS:
        src = os.path.join(PROJECT, rel)
        if os.path.exists(src):
            os.makedirs(os.path.dirname(os.path.join(root, rel)), exist_ok=True)
            shutil.copyfile(src, os.path.join(root, rel))
    return root


def edit_json(root, rel, fn):
    path = os.path.join(root, rel)
    with open(path, encoding="utf-8") as handle:
        doc = json.load(handle)
    fn(doc)
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(doc, handle, ensure_ascii=False, indent=1)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--map", default=None)
    ap.add_argument("--keep", action="store_true", help="keep the scratch folder")
    a = ap.parse_args(argv)
    base = a.map or paths.map_path()
    scratch = paths.scratch_dir("pieces-proof-")
    bad = 0
    try:
        t = time.time()
        cold_store = os.path.join(scratch, "cold.sqlite")
        counts = store_run(cold_store, base, PROJECT, os.path.join(scratch, "cold"))
        print("cold run %.0fs: %s" % (time.time() - t, say_counts(counts)))
        whole(base, PROJECT, os.path.join(scratch, "whole"))
        diff = same(os.path.join(scratch, "cold"), os.path.join(scratch, "whole"))
        print("PROOF cold == whole-map rules: %s" % ("EQUAL" if not diff else "DIFFER " + ", ".join(diff)))
        bad += bool(diff)
        old = old_writers(base, PROJECT, os.path.join(scratch, "old"))
        if old:
            diff = same(os.path.join(scratch, "cold"), old)
            print("PROOF cold == commit A's writers (folk.write_people, terrain_facts.readings_everywhere): %s" % (
                "EQUAL" if not diff else "DIFFER " + ", ".join(diff)))
            bad += bool(diff)
        moved = room_id_of(base, "7388740")
        cliff = room_id_of(base, "13348933")
        dusty = room_id_of(base, "4670506")
        edits = [
            ("moved room 11998 1N", lambda d: (edit_room(base, os.path.join(d, "map.xml"), moved, lambda b: re.sub(
                r'(<coord x="-?\d+" y=")(-?\d+)"', lambda m: '%s%d"' % (m.group(1), int(m.group(2)) + 1), b, count=1)), PROJECT), None),
            ("area of A Dusty Trail to the Shire", lambda d: (edit_room(base, os.path.join(d, "map.xml"), dusty, lambda b: b.replace(
                "<area>the Grey Havens</area>", "<area>the Shire</area>")), PROJECT), FILES[0]),
            ("Cliff Brink renamed Brink", lambda d: (edit_room(base, os.path.join(d, "map.xml"), cliff, lambda b: b.replace(
                'name="Cliff Brink"', 'name="Brink"')), PROJECT), FILES[1]),
            ("layout_hand culture on a room", lambda d: (base, hand_room(d)), FILES[0]),
            ("instances_hand spaces row", lambda d: (base, hand_group(d)), FILES[0]),
        ]
        for name, make, must_change in edits:
            d = os.path.join(scratch, re.sub(r"\W+", "-", name))
            os.makedirs(d)
            map_path, project = make(d)
            t = time.time()
            shutil.copyfile(cold_store, os.path.join(d, "inc.sqlite"))
            counts = store_run(os.path.join(d, "inc.sqlite"), map_path, project, os.path.join(d, "inc"))
            dt = time.time() - t
            store_run(os.path.join(d, "cold.sqlite"), map_path, project, os.path.join(d, "cold"))
            whole(map_path, project, os.path.join(d, "whole"))
            d1 = same(os.path.join(d, "inc"), os.path.join(d, "cold"))
            d2 = same(os.path.join(d, "cold"), os.path.join(d, "whole"))
            moved_from_base = same(os.path.join(d, "whole"), os.path.join(scratch, "whole"))
            ok = not d1 and not d2 and (must_change is None or must_change in moved_from_base)
            bad += not ok
            print("PROOF %s: incremental == cold %s, cold == whole %s; whole differs from base in %s; %s (%.0fs) -> %s" % (
                name, "EQUAL" if not d1 else "DIFFER " + ",".join(d1), "EQUAL" if not d2 else "DIFFER " + ",".join(d2),
                ", ".join(moved_from_base) or "nothing", say_counts(counts), dt, "OK" if ok else "FAIL"))
    finally:
        if a.keep:
            print("kept %s" % scratch)
        else:
            shutil.rmtree(scratch, ignore_errors=True)
    print("PROOF %s" % ("all EQUAL" if not bad else "%d FAILED" % bad))
    return 1 if bad else 0


def hand_room(d):
    """A `culture` on a room of layout_hand.json that has none (the first such room on the map)."""
    root = project_copy(d, "project")

    def put(doc):
        mm = room_reading.load(paths.map_path())
        known = set(pm.overlay_keys(mm).values())
        key = next(k for k, v in sorted(doc["rooms"].items()) if "culture" not in v and k in known)
        doc["rooms"][key]["culture"] = "dwarven"
        print("  layout_hand: %s culture dwarven" % key)
    edit_json(root, folk.INPUTS[0], put)
    return root


def hand_group(d):
    """The first culture of a site of instances_hand.json's `spaces` turned to another people."""
    root = project_copy(d, "project")

    def put(doc):
        for space, row in sorted(doc["spaces"].items()):
            for site in row.get("sites") or ():
                if site.get("culture") and site.get("type") in folk.BUILT_SITES:
                    site["culture"] = "elven" if site["culture"] != "elven" else "dwarven"
                    print("  instances_hand: %s %s culture %s" % (space, site.get("name"), site["culture"]))
                    return
    edit_json(root, folk.INPUTS[3], put)
    return root


if __name__ == "__main__":
    sys.exit(main())
