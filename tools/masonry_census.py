"""FIX.816 step 2: who draws each room, the owner's answer (tools/masonry_census.gd: MasonryRule.drawer(), what found.json
`facts.masonry` will hold) against the cave shell's own rule today (bake/cave_shell/rooms.py frame_rooms()), room by room.

    python3 tools/masonry_census.py --owner=FILE [--out=FILE.json]

Prints the counts of each (shell's, owner's) pair and writes every room whose drawer or form changes, with its name and words' head.
"""
import argparse
import collections
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.paths import ROOT  # noqa: E402


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--owner", required=True)
    parser.add_argument("--out", default="")
    args = parser.parse_args()
    from bake import keys, paths as store_paths, room_floors, room_reading as rr
    from bake.cave_shell import rooms as R
    map_path = store_paths.map_path()
    edges = os.path.join(ROOT, "data", "world", "edges.json.gz")
    table, names = R.sources(edges, map_path)
    with open(os.path.join(ROOT, "data", "cave_shell_pilot.json"), encoding="utf-8") as handle:
        pilot = json.load(handle)
    shell = {str(k): room.owner for k, (frame, room) in room_floors.owners(table, names, pilot).items()}
    key_of = keys.overlay_keys(rr.load(map_path), "")
    with open(args.owner, encoding="utf-8") as handle:
        owner = json.load(handle)
    pairs = collections.Counter()
    changed = []
    for i, before in shell.items():
        k = key_of.get(int(i), key_of.get(i, ""))
        after = owner[k]["finish"] if k in owner else "built"
        pairs[(before, after)] += 1
        if before != after:
            said = names.get(i) or names.get(int(i)) or {}
            changed.append({"id": i, "key": k, "name": said.get("name", ""), "before": before, "after": after,
                            "answer": owner.get(k, {}), "words": str(said.get("desc", ""))[:160]})
    for (before, after), n in sorted(pairs.items(), key=lambda p: -p[1]):
        print("%-9s -> %-9s %6d%s" % (before, after, n, "" if before == after else "  CHANGED"))
    print("rooms in the frames: %d, changed: %d; the owner's shell rooms outside any frame: %d" % (
        len(shell), len(changed), len(set(owner) - {key_of.get(int(i), key_of.get(i, "")) for i in shell})))
    if args.out:
        with open(args.out, "w", encoding="utf-8") as handle:
            json.dump(sorted(changed, key=lambda c: (c["before"], c["after"], c["name"])), handle, indent=1)


if __name__ == "__main__":
    main()
