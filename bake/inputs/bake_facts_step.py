"""Release step 4: run Godot's story-off bake-input pass (tools/found.gd bake-input, untouched until FEAT.600 ports it) into step
scratch and put its settle input and story-off census into the piece store as kinds `settle_input` and `census_storyoff` (FEAT.517).

    python3 -m bake.inputs.bake_facts_step --map=M --people=FILE [--store=P]"""
from __future__ import annotations

import argparse
import json
import os
import subprocess
import sys

from bake.shared import step_pieces
from bake.shared import paths

NAME = "bake_facts"


def run(map_path, people_path, store_file=None, say=print):
    map_path = os.path.abspath(map_path)
    people_path = os.path.abspath(people_path)
    with paths.handover(NAME) as scratch:
        bake_out = os.path.join(scratch, "bake_input.json")
        settle_out = os.path.join(scratch, "settle_input.json")
        census_out = os.path.join(scratch, "census_storyoff.json")
        cmd = [
            "./run.sh", "--headless", "--no-header", "--script", "tools/found.gd", "--",
            "--map=%s" % map_path, "bake-input",
            "--out=%s" % bake_out, "--facts=%s" % settle_out, "--census=%s" % census_out,
            "--people=%s" % people_path,
        ]
        done = subprocess.run(cmd, cwd=paths.ROOT)
        if done.returncode != 0:
            raise SystemExit(done.returncode)
        with open(settle_out, encoding="utf-8") as handle:
            settle_doc = json.load(handle)
        with open(census_out, encoding="utf-8") as handle:
            census_doc = json.load(handle)
    from bake.shared.store import Store, store_path
    store = Store(store_file or store_path())
    try:
        with store.tx() as tx:
            settle_changed = step_pieces.put_sections(tx, step_pieces.SETTLE, settle_doc, NAME)
            census_changed = step_pieces.put_sections(tx, step_pieces.CENSUS, census_doc, NAME)
    finally:
        store.close()
    say("bake facts: settle_input %d sections (%d changed), census_storyoff %d sections (%d changed)" % (
        len(settle_doc), settle_changed, len(census_doc), census_changed))
    return settle_changed, census_changed


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--map", required=True)
    parser.add_argument("--people", required=True)
    parser.add_argument("--store", default=None)
    args = parser.parse_args(argv)
    run(args.map, args.people, args.store)
    return 0


if __name__ == "__main__":
    sys.exit(main())
