#!/usr/bin/env python3
"""What moved between two outputs of tools/rooms_where.gd: every room of the map whose frame, space, place in the
world or size differs, so that a hand placement's "nothing else moved" is read, not assumed.

    tools/rooms_where_diff.py BEFORE.json AFTER.json [--expect=110559,110702]

Prints each moved room (id, name where either file describes it, before -> after) and exits 1 when a room outside
--expect moved (with no --expect it only lists and exits 0)."""

import json
import sys


def main(arguments):
    paths = [a for a in arguments if not a.startswith("--")]
    expect = None
    for a in arguments:
        if a.startswith("--expect="):
            expect = set(a[len("--expect="):].split(","))
    if len(paths) != 2:
        sys.exit(__doc__)
    before, after = (json.load(open(path)) for path in paths)
    moved = [id for id in sorted(set(before["stands"]) | set(after["stands"]), key=int)
             if before["stands"].get(id) != after["stands"].get(id)]
    stray = []
    for id in moved:
        name = (after["rooms"].get(id) or before["rooms"].get(id) or {}).get("name", "")
        unsaid = expect is not None and id not in expect
        if unsaid:
            stray.append(id)
        print("%s%s %s: %s -> %s" % ("UNSAID " if unsaid else "", id, name, before["stands"].get(id), after["stands"].get(id)))
    new = [w for w in after.get("warnings", []) if w not in before.get("warnings", [])]
    for warning in new:
        print("NEW WARNING: %s" % warning)
    print("%d rooms moved, %d unsaid, %d new warnings" % (len(moved), len(stray), len(new)))
    return 1 if stray else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
