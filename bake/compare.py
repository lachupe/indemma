#!/usr/bin/env python3
"""Compare two bake output dirs (tools/world_bake.py --out): are they the same bake?

    python3 bake/compare.py A B [--quiet]

Every *.bin (height_fine.bin too) is compared by sha256. Every *.json and *.json.gz is loaded and normalised before
it is compared: the keys that change from run to run are dropped wherever they stand (timings, timing, seconds,
tile_seconds_sum, made, cg_*, *_seconds, and the run's own paths: see VOLATILE_KEYS, PATH_KEYS), and every string that names either dir
reads `<OUT>`; what is left is dumped canonically (sorted keys) and hashed. Any other file (but *.log, *.pkl, *.stamp)
is compared by sha256. A file in one dir only is a difference.

First, keyed by inputs (BAKE.17): where both dirs hold a manifest.json, whether the two bakes were made of the same inputs, code
and knobs, and if not which (bake/stale.py): two bakes of other inputs are expected to differ. Then a table, one row per file
(`same`, `DIFF`, `only A`, `only B`), and for the first JSON difference the key path where the two differ. Exit 0 when every file is the same, 1 when any differs, 2 for a usage error.
Used by bake/baseline.sh (docs/tasks/optimize/B0.md): the proof that a refactor of the bake changes no byte.
"""
import argparse
import gzip
import hashlib
import json
import os
import sys

# Keys whose value is the run's, not the bake's: wall time, the day, the conjugate-gradient solver's iteration counts
# and the paths of a run (the map's and the dump's are where this run put them, not what was baked).
VOLATILE_KEYS = {"timings", "timing", "seconds", "tile_seconds_sum", "made", "kernel", "kernel_why"}
VOLATILE_PREFIXES = ("cg_",)
VOLATILE_SUFFIXES = ("_seconds",)      # a stage's own clock (heights.json report.mountain.clearance_seconds, unpit_seconds)
# Dropped only where the value is a string (a path); a `path` that is a list of cells is the bake's.
PATH_KEYS = {"path", "dump", "out", "inputs", "map_path", "spaces_from"}
SKIP_SUFFIXES = (".log", ".pkl", ".stamp")


def volatile(key, value=None):
    return key in VOLATILE_KEYS or key.startswith(VOLATILE_PREFIXES) or key.endswith(VOLATILE_SUFFIXES) or (key in PATH_KEYS and isinstance(value, str))


def normalise(value, roots):
    """The value with the volatile keys dropped at every depth and the dirs' names replaced by <OUT>."""
    if isinstance(value, dict):
        return {k: normalise(v, roots) for k, v in value.items() if not volatile(str(k), v)}
    if isinstance(value, list):
        return [normalise(v, roots) for v in value]
    if isinstance(value, str):
        for root in roots:
            if root in value:
                value = value.replace(root, "<OUT>")
        return value
    return value


def load_json(path):
    opener = gzip.open if path.endswith(".gz") else open
    with opener(path, "rt", encoding="utf-8") as handle:
        return json.load(handle)


def canonical(value):
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False)


def sha256(path):
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            digest.update(block)
    return digest.hexdigest()


def first_difference(a, b, path="$"):
    """The key path of the first place a and b differ (a depth-first walk in sorted key order), with both values."""
    if type(a) is not type(b):
        return path, a, b
    if isinstance(a, dict):
        for key in sorted(set(a) | set(b), key=str):
            if key not in a or key not in b:
                return "%s.%s" % (path, key), a.get(key, "<missing>"), b.get(key, "<missing>")
            found = first_difference(a[key], b[key], "%s.%s" % (path, key))
            if found:
                return found
        return None
    if isinstance(a, list):
        for index, (x, y) in enumerate(zip(a, b)):
            found = first_difference(x, y, "%s[%d]" % (path, index))
            if found:
                return found
        if len(a) != len(b):
            return "%s.length" % path, len(a), len(b)
        return None
    return None if a == b else (path, a, b)


def files_of(root):
    found = set()
    for folder, _dirs, names in os.walk(root):
        for name in names:
            if name.endswith(SKIP_SUFFIXES):
                continue
            found.add(os.path.relpath(os.path.join(folder, name), root))
    return found


def kind_of(name):
    if name.endswith(".bin"):
        return "bin"
    if name.endswith((".json", ".json.gz")):
        return "json"
    return "file"


def short(value, limit=80):
    text = canonical(value) if not isinstance(value, str) else value
    return text if len(text) <= limit else text[:limit - 3] + "..."


def compare(a, b):
    """[(name, kind, status, detail)] for every file of either dir."""
    roots = sorted({os.path.abspath(a), os.path.realpath(a), os.path.abspath(b), os.path.realpath(b)}, key=len, reverse=True)
    rows = []
    in_a, in_b = files_of(a), files_of(b)
    for name in sorted(in_a | in_b):
        kind = kind_of(name)
        if name not in in_b:
            rows.append((name, kind, "only A", ""))
            continue
        if name not in in_a:
            rows.append((name, kind, "only B", ""))
            continue
        pa, pb = os.path.join(a, name), os.path.join(b, name)
        if kind == "json":
            try:
                va, vb = normalise(load_json(pa), roots), normalise(load_json(pb), roots)
            except (ValueError, OSError) as error:
                rows.append((name, kind, "DIFF", "unreadable: %s" % error))
                continue
            if canonical(va) == canonical(vb):
                rows.append((name, kind, "same", hashlib.sha256(canonical(va).encode()).hexdigest()[:12]))
            else:
                where, x, y = first_difference(va, vb) or ("$", "?", "?")
                rows.append((name, kind, "DIFF", "%s: %s != %s" % (where, short(x, 40), short(y, 40))))
        else:
            ha, hb = sha256(pa), sha256(pb)
            rows.append((name, kind, "same" if ha == hb else "DIFF", ha[:12] if ha == hb else "%s != %s" % (ha[:12], hb[:12])))
    return rows


def made_of(a, b):
    """The line saying whether bakes `a` and `b` were made of the same inputs, code and knobs (their manifest.json), or None."""
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from bake import stale
    ma, mb = stale.load(a), stale.load(b)
    if ma is None or mb is None:
        return None
    found = stale.diff(ma, mb)
    if not found["changed"]:
        return "made of: the same inputs, code and knobs"
    return "made of: other inputs (expect differences): " + stale.reason(found, stale.earliest(found["changed"]))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("a")
    parser.add_argument("b")
    parser.add_argument("--quiet", action="store_true", help="print only the differing rows and the verdict")
    args = parser.parse_args(argv)
    for folder in (args.a, args.b):
        if not os.path.isdir(folder):
            print("compare.py: no dir %s" % folder, file=sys.stderr)
            return 2
    line = made_of(args.a, args.b)
    if line:
        print(line)
    rows = compare(args.a, args.b)
    width = max([len(r[0]) for r in rows] + [4])
    for name, kind, status, detail in rows:
        if args.quiet and status == "same":
            continue
        print("%-*s  %-4s  %-6s  %s" % (width, name, kind, status, detail))
    differ = [r for r in rows if r[2] != "same"]
    if differ:
        print("compare: DIFFER: %d of %d files (first: %s %s)" % (len(differ), len(rows), differ[0][0], differ[0][3]))
        return 1
    print("compare: EQUAL: %d files (%d bin, %d json)" % (len(rows), sum(r[1] == "bin" for r in rows), sum(r[1] == "json" for r in rows)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
