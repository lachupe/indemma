from __future__ import annotations

import argparse
import os
import subprocess
import sys

from bake.layout import baked_layout

STEP = "6w"
EMIT = "layout.emit"


def command(map_folder, land, out, shell, edges, emit, people=None, ledges=None):
    return ["env", "MUME_WORLD_FINE=%s" % land, "./run.sh", "--headless", "--script", "bake/steps/bake_ways.gd", "--", "--map=%s" % map_folder,
            "--out=%s" % out, "--shell-rooms=%s" % shell, "--edges=%s" % edges, "--emit=%s" % emit] + (
        ["--people=%s" % people] if people else []) + (["--ledges=%s" % ledges] if ledges else [])


def put(store, state):
    with store.tx() as tx:
        count = baked_layout.put(baked_layout.Staged(tx, baked_layout.LAND), state, baked_layout.WRITER)
        return dict(tx.puts, pieces=count)


def step(store, map_folder, land, out, shell, edges, people=None, ledges=None, say=print, run=subprocess.run):
    from bake.shared import game_file, paths
    with paths.handover(STEP) as home:
        emit = os.path.join(home, EMIT)
        run(command(map_folder, os.path.abspath(land), out, shell, edges, emit, people, ledges), cwd=paths.ROOT, check=True)
        state = game_file.read_file(emit)
    counts = put(store, state)
    say("ways on the land: the land's layout, %d pieces of %d rooms; %d changed, %d the same, %d removed" % (
        counts["pieces"], len(state.get("room_ids", [])), counts["changed"], counts["same"], counts["removed"]))
    return counts


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.ways.land_ways",
                                     description="The way records and ledge courses on stage 1's land (bake_ways.gd), and the layout they were "
                                     "decided on put as the land stage's layout pieces (land.baked_*).")
    for name in ("map", "land", "out", "shell", "edges"):
        parser.add_argument("--" + name, required=True)
    parser.add_argument("--people", default=None)
    parser.add_argument("--ledges", default=None)
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    from bake.shared import game_file
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        step(store, a.map, a.land, a.out, a.shell, a.edges, a.people, a.ledges)
    except (subprocess.CalledProcessError, baked_layout.NotALayout, game_file.NotDecoded) as error:
        print("ways on the land: %s; nothing put" % error, file=sys.stderr)
        return 1
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
