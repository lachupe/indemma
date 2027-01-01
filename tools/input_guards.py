"""The bake's input guards, callable without baking (Fable's exits3 review R4 (a), 2026-12-04).

A bake stage that cannot trust an input stops with a refusal (a SystemExit naming the file and what to run): found.json without its
`bake` section (bake/inputs/spaces.py found_bake()), without `facts.masonry` or `facts.chamber` (bake/inputs/masonry.py NoRecord), a
broken hand layer (bake/inputs/hand_layers.py HandLayerError, bake/play_zones.py). Inside the bake such a refusal came minutes in (exits3 attempt
2, 2026-12-03: found.json held no facts.masonry; bake/inputs/masonry.py said so after the edges and most of stage 1, 13 minutes in). Here every
guard runs at once, in a second: tools/preflight.sh runs this right after the package's found refresh, so the same refusal stops the
package before its bake.

    python3 tools/input_guards.py [--map=PATH]     every guard on the tree: `input guards: ok` or one `REFUSED` line each; exit 1 on one

GUARDS is the one list; each entry calls the stage's own guard (never a copy of its rule). It lives in tools/, the preflight's, so it is no
code of any stage: adding a guard here stales no bake. tests/test_input_guards.py holds the class: every module under bake/ that raises
a refusal class (a SystemExit subclass defined under bake/) has a guard here, so a new stage guard joins the preflight or the test fails;
a plain `sys.exit(message)` or `raise SystemExit(message)` outside a `main()` is called by a guard here or stands in the test's
NOT_INPUT_GUARDS with its reason (FIX.875), a list that only shrinks.
"""
from __future__ import annotations

import argparse
import json
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths  # noqa: E402  (the repo root and the store's map)
from bake.shared import found_layer  # noqa: E402
from bake.shared.common import PROJECT  # noqa: E402
from bake.shared import map_seed  # noqa: E402

ROOT = paths.ROOT


def _found(root):
    return os.path.join(root, found_layer.REL)


def _spaces(map_path, root):
    from bake.inputs import spaces
    spaces.found_bake(map_path, _found(root))


def _masonry(map_path, root):
    from bake.inputs import masonry
    masonry.recorded(_found(root))


def _chambers(map_path, root):
    from bake.inputs import masonry
    masonry.recorded_chambers(_found(root))


def _hand_layers(map_path, root):
    """Every hand layer the bake reads (hand_layer_files.LAYERS), each through hand_layers.read(), its one reader."""
    from bake.inputs import hand_layers
    from bake.shared import hand_layer_files
    for layer in hand_layer_files.LAYERS:
        hand_layers.read(os.path.join(root, os.path.relpath(hand_layer_files.path_of(layer), PROJECT)))


def _play_zones(map_path, root):
    from bake import play_zones
    from bake.inputs import hand_layers
    from bake.shared import hand_layer_files
    path = os.path.join(root, os.path.relpath(hand_layer_files.path_of("play_zones"), PROJECT))
    play_zones.hand_records(hand_layers.read(path).get("play_zones") or [])


def _open_floors(map_path, root):
    from bake import open_floors
    from bake.inputs import hand_layers
    from bake.shared import hand_layer_files
    path = os.path.join(root, os.path.relpath(hand_layer_files.path_of("play_zones"), PROJECT))
    open_floors.hand_records(hand_layers.read(path).get("open_floors") or [])


def _space_lists(map_path, root):
    from bake.verification import space_lists
    space_lists.refuse_unknown(root)


def _readings(map_path, root):
    from bake.land import readings
    with open(os.path.join(root, "data", "world", "bake.json"), encoding="utf-8") as handle:
        readings.readings_settings(json.load(handle)["heights"])


GUARDS = (
    ("found bake section", "read", "bake.inputs.spaces", _spaces),
    ("bake.json heights.readings", "solve", "bake.land.readings", _readings),
    ("found facts.masonry", "read", "bake.inputs.masonry", _masonry),
    ("found facts.chamber", "read", "bake.inputs.masonry", _chambers),
    ("hand layers", "read", "bake.inputs.hand_layers", _hand_layers),
    ("play zones", "write", "bake.play_zones", _play_zones),
    ("open floors", "write", "bake.open_floors", _open_floors),
    ("spaces the hand lists name", "read", "bake.verification.space_lists", _space_lists),
)


def run(map_path, root=ROOT, guards=GUARDS):
    """[(name, stage, refusal or "")] of every guard on the tree at `root` with the map `map_path`; "" where it passed. An error that is
    not a refusal (a guard that broke) is a refusal too: the bake would stop on it as well."""
    out = []
    for name, stage, _module, check in guards:
        try:
            check(map_path, root)
            out.append((name, stage, ""))
        except SystemExit as refusal:
            out.append((name, stage, str(refusal.code)))
        except Exception as error:   # noqa: BLE001  (the bake would stop on it as well)
            out.append((name, stage, "%s: %s" % (type(error).__name__, error)))
    return out


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--map", default="")
    args = parser.parse_args(argv)
    map_path = args.map or paths.map_path()
    if not map_seed.is_seed(map_path):
        print("input guards: no map at %s" % map_path)
        return 1
    began = time.time()
    rows = run(map_path)
    refused = [row for row in rows if row[2]]
    for name, stage, why in refused:
        print("input guards: REFUSED %s (stage %s): %s" % (name, stage, why))
    print("input guards: %s (%d guards, %.1f s)" % ("ok" if not refused else "%d refused" % len(refused), len(rows), time.time() - began))
    return 1 if refused else 0


if __name__ == "__main__":
    sys.exit(main())
