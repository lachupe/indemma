"""What each step's code set holds (PERF.91 B3, ADR 0314): every `<step>.code` set of a piece store, its files grouped by folder.

    python3 -m bake.tools.code_sets [--store PATH] [--check]

--check also says, per step, the files its run recorded that lie outside the code its row declares (manifest.step_files(): the import closure of
its entry) and the files of a folder the step must never hold (NOT_HELD: the proof of ADR 0314, a cave shell edit leaves heights, water,
planes and paint alone). A step with no row of its own names its owner in OWNER. Exit 1 when --check finds any."""
from __future__ import annotations

import argparse
import collections
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))

from bake.shared import code_ran, manifest  # noqa: E402
from bake.shared.store import Store, Tx, store_path  # noqa: E402

SUFFIX = ".code"
OWNER = {"solve_regions": "land"}
NOT_HELD = {
    "land": ("bake/cave_shell",),
    "water": ("bake/cave_shell",),
    "planes": ("bake/cave_shell",),
    "paint": ("bake/cave_shell",),
    "surface": ("bake/cave_shell",),
}


def families(step):
    parts = step.split(".")
    return [".".join(parts[:n]) for n in range(len(parts), 0, -1)]


def row_name(step):
    for name in families(step):
        if name in manifest.STEP_CODE:
            return name
        if name in OWNER:
            return OWNER[name]
    return None


def kept_sets(db):
    """{step: {set key: {file name: sum}}} of every `<step>.code` kind."""
    tx = Tx(db, 0)
    out = {}
    kinds = [row[0] for row in db.execute("SELECT DISTINCT kind FROM piece WHERE kind LIKE ?", ("%" + SUFFIX,))]
    for kind in sorted(kinds):
        step = kind[:-len(SUFFIX)]
        out[step] = {key: value for key, value in tx.all(kind).items() if isinstance(value, dict)}
    return out


def folder_of(name):
    return os.path.dirname(name) or "."


def by_folder(files):
    grouped = collections.defaultdict(list)
    for name in sorted(files):
        grouped[folder_of(name)].append(os.path.basename(name))
    return dict(sorted(grouped.items()))


def declared(step):
    """The file names the step's row declares, None when the step has no row."""
    name = row_name(step)
    if name is None:
        return None
    return {code_ran.name_of(path) for path in manifest.step_files(name)}


def foreign(step, files):
    """The files of `files` in a folder `step` must never hold."""
    name = row_name(step) or step
    barred = NOT_HELD.get(name, ())
    return sorted(f for f in files if any(f.startswith(folder + "/") for folder in barred))


def outside(step, files):
    """The files of `files` the step's declared code does not hold, None when the step has no row."""
    held = declared(step)
    if held is None:
        return None
    return sorted(set(files) - held)


def problems(sets):
    """[(step, set key, what, [file])] over every set of every step."""
    found = []
    for step, held in sets.items():
        for key, recorded in held.items():
            bad = foreign(step, recorded)
            if bad:
                found.append((step, key, "holds a folder it must never hold", bad))
            gone = outside(step, recorded)
            if gone is None:
                found.append((step, key, "has no row (manifest.STEP_CODE) and no owner", []))
            elif gone:
                found.append((step, key, "ran files its declared code does not hold", gone))
    return found


def report(sets, out=print):
    for step, held in sets.items():
        for key, recorded in held.items():
            out("%s  set %s  %d files" % (step, key[:12], len(recorded)))
            for folder, names in by_folder(recorded).items():
                out("  %s/  %s" % (folder, " ".join(names)))


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--store", default=None)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args(argv)
    store = Store(args.store or store_path(), create=False)
    try:
        sets = kept_sets(store.db)
    finally:
        store.close()
    report(sets)
    if not args.check:
        return 0
    found = problems(sets)
    for step, key, what, files in found:
        print("PROBLEM %s set %s %s: %s" % (step, key[:12], what, " ".join(files)))
    print("code sets: %d steps, %d problems" % (len(sets), len(found)))
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main())
