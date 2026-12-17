"""Release step 1r puts a relief reading into the piece store, checked against the ingested map's rooms and its completed area masks."""
from __future__ import annotations

import argparse
import json
import os
import sys

from bake.inputs import area_masks, input_view
from bake.land import knowledge
from bake.shared import map_seed
from bake.shared.common import PROJECT, log
from bake.shared.store import Store, store_path


class Rooms:
    def __init__(self, tx):
        self.tx = tx

    def __contains__(self, key):
        return self.tx.get_bytes("room.pm", key) is not None

    def __getitem__(self, key):
        return self.tx.get("room.pm", key)


def put_reading(reading, recipe, known, masks, store_file=None):
    """The reading at `reading` put into the piece store as kind `relief` (keyed by its area, writer `relief`) with no map digest, where
    its area is one of the area masks `masks` (step 1m's pieces) and knowledge.relief_problem() finds nothing against `recipe`'s
    relief_with for it and this map's rooms `known` (by key: name, terrain, x, y); None when put, else why not."""
    with open(reading, encoding="utf-8") as handle:
        data = json.load(handle)
    area = data.get("area")
    problem = (knowledge.relief_area_problem(data, reading, masks, "the area masks (release step 1m)")
               or ("" if masks[area].get("ok", True) else "%s: %s" % (area, masks[area].get("message", "faulty")))
               or knowledge.relief_problem(data, reading, area, known, knowledge.layer_settings(recipe, area)["relief_with"]))
    if problem:
        return problem
    data["inputs"] = dict(data.get("inputs") or {}, map={"file": ((data.get("inputs") or {}).get("map") or {}).get("file")})
    from bake.shared import step_pieces
    store = Store(store_file or store_path())
    try:
        with store.tx() as tx:
            changed = step_pieces.put_sections(tx, step_pieces.RELIEF, {area: data}, "relief")
    finally:
        store.close()
    log("relief %s: %d rooms and %d ring rooms of this map (%d changed)" % (
        area, len(data.get("rooms", {})), len(data.get("ring", [])), changed))
    return None


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--map", required=True)
    parser.add_argument("--store")
    parser.add_argument("--reading", default=os.path.join(PROJECT, "data/world/relief.json"))
    parser.add_argument("--recipe", default=os.path.join(PROJECT, "data/world/bake.json"))
    args = parser.parse_args(argv)
    store = Store(args.store or store_path(), create=False)
    try:
        tx = store.reader()
        inputs = input_view.current(tx, args.map, None, PROJECT)
        if inputs.receipt.get("map") != map_seed.file_digest(args.map):
            return "the map differs from the one ingested for step 1m"
        masks = tx.step(area_masks.NAME)
        if not masks["code"] or masks["seen"] < tx.seqs(["room.pm"])["room.pm"]:
            return "run step 1m for this map before stamping relief"
        with open(args.recipe, encoding="utf-8") as handle:
            recipe = json.load(handle)
        return put_reading(args.reading, recipe, Rooms(tx), area_masks.read(tx), args.store)
    finally:
        store.close()


if __name__ == "__main__":
    sys.exit(main())
