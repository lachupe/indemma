#!/usr/bin/env python3
"""Lay an edge patch into a complete edge table (FEAT.222, tools/preview_bake.sh --rooms): the preview's edge step for a few rooms.

    python3 tools/edges_merge.py BASE.json.gz PATCH.json OUT.json.gz
    python3 tools/edges_merge.py --marks BASE.json.gz TABLE.json.gz OUT.json.gz

BASE is a whole edge table (bake/steps/bake_edges.gd's file), PATCH the rooms mode's patch of the faces touching some rooms, written with
`--whole` (EdgeTable.patch() plus the table's whole-map parts: kit_table, frames, world). OUT is BASE with every edge record and door of
the patch's faces replaced by the patch's, the counts made again and the whole-map parts taken from the patch: the table the full edge
bake writes, as long as no room moved. A room that moved (the patch's frames or world differ from BASE's) changes faces the patch does not
speak for, so then nothing is written and the exit is 3: run the full edge bake.

The coarse marks. The shipped table (data/world/edges.json.gz) carries the land bake's coarse-body marks (`coarse`, `coarse_why`:
bake/coarse_bodies.py, world_bake.py's fine_field stage), which the side pass reads; the edge step alone writes none. A preview that does
not bake the land keeps the shipped land and its bodies, so every closed edge takes the mark the shipped table has for its key (a new
closed edge has none: the side pass composes it fine). With PATCH the marks are carried onto the patch's records; `--marks` carries them
onto a whole table (the full edge step's).

Exit 0 written, 3 a room moved (full edge bake needed), 2 usage or an unreadable file.
"""
import gzip
import json
import os
import sys

WHOLE = ("kit_table", "frames", "world")


def read(path):
    opener = gzip.open if path.endswith(".gz") else open
    with opener(path, "rt", encoding="utf-8") as handle:
        return json.load(handle)


MARKS = ("coarse", "coarse_why")


def carry_marks(base_edges, edges):
    """The base's coarse marks on every closed record of `edges` whose key the base has closed. Returns the number marked."""
    marks = {record["key"]: {k: record[k] for k in MARKS if k in record} for record in base_edges
             if record.get("kind") == "closed" and any(k in record for k in MARKS)}
    n = 0
    for record in edges:
        for k in MARKS:
            record.pop(k, None)
        if record.get("kind") == "closed" and record.get("key") in marks:
            record.update(marks[record["key"]])
            n += 1
    return n


def merge(base, patch):
    """BASE with PATCH's faces laid in; None where a room moved (PATCH's frames or world are not BASE's)."""
    if any(name not in patch for name in WHOLE):
        raise ValueError("the patch has no whole-map tables: write it with bake_edges.gd --whole")
    if patch["frames"] != base.get("frames") or patch["world"] != base.get("world"):
        return None
    faces = set(patch.get("faces", []))

    def touched(record):
        return f"{record.get('a')}:{record.get('dir_a')}" in faces or (record.get("b") and f"{record['b']}:{record.get('dir_b')}" in faces)

    fresh = dict(patch.get("edges", {}))
    carry_marks(base["edges"], fresh.values())
    edges = []
    for record in base["edges"]:        # the base's order kept: a touched record is replaced where it stood, or dropped
        if touched(record):
            if record.get("key") in fresh:
                edges.append(fresh.pop(record["key"]))
        else:
            edges.append(record)
    edges += [fresh[key] for key in sorted(fresh)]
    doors = {face: door for face, door in base.get("doors", {}).items() if face not in faces}
    doors.update(patch.get("doors", {}))
    counts = {}
    for record in edges:
        counts[record.get("kind", "none")] = counts.get(record.get("kind", "none"), 0) + 1
    merged = dict(base, edges=edges, doors=doors, counts=dict(sorted(counts.items())))
    merged["kit_table"] = patch["kit_table"]
    if "models" in patch:
        merged["models"] = patch["models"]          # the rooms a building model draws (EdgeTable.building_models()), whole-map
        merged["models_inside"] = patch.get("models_inside") or []     # ... whose model is their inside (EdgeTable.inside_models())
    return merged


def write(table, out):
    """`table` gzipped to `out`, never through a link (a preview's links point into data/world)."""
    if os.path.islink(out):
        os.unlink(out)
    temporary = out + ".part"
    with gzip.open(temporary, "wt", encoding="utf-8") as handle:
        json.dump(table, handle, separators=(",", ":"))
    os.replace(temporary, out)


def main(argv):
    marks = argv[:1] == ["--marks"]
    argv = argv[1:] if marks else argv
    if len(argv) != 3:
        print("\n".join(__doc__.strip().splitlines()[2:4]), file=sys.stderr)
        return 2
    base_path, patch_path, out = argv
    try:
        base, patch = read(base_path), read(patch_path)
        if marks:
            n = carry_marks(base["edges"], patch["edges"])
            write(patch, out)
            print(f"edges_merge: the coarse marks of {n} closed edges carried from {base_path} into {out}")
            return 0
        merged = merge(base, patch)
    except (OSError, ValueError, KeyError) as error:
        print(f"edges_merge: {error}", file=sys.stderr)
        return 2
    if merged is None:
        print("edges_merge: a room moved (the patch's frames or world differ from the base's): the full edge bake is needed")
        return 3
    write(merged, out)
    print(f"edges_merge: {len(patch.get('faces', []))} faces of {len(patch.get('rooms', []))} rooms laid into {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
