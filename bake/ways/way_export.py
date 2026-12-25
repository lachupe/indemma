from __future__ import annotations

import argparse
import json
import os
import sys

from bake.edges import house_receipts, look_receipts
from bake.inputs import hand_receipts
from bake.land import layer_receipts
from bake.props import prop_receipts
from bake.shared import godot_variant
from bake.shared.gzip_io import gzip_writer
from bake.ways import frame_receipts, land_receipts, way_receipts, way_records


def write(doc, path):
    way_records.plain(doc)
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    tmp = path + ".tmp"
    with gzip_writer(tmp, "wt") as handle:
        json.dump(doc, handle, separators=(",", ":"), sort_keys=True)
    os.replace(tmp, path)
    godot_variant.write_twin(path)
    return path


def export(store, out, through=None, say=print, receipts=False):
    doc = way_records.taken(store, through)
    write(doc, out)
    if receipts:
        reader = store.reader()
        book = way_receipts.carry(reader, doc["ends"], hand_receipts.book_of(reader, hand_receipts.SIDES))
        book = look_receipts.carry(reader, book)
        book = prop_receipts.carry(reader, doc["ends"], book)
        book = land_receipts.carry(reader, book)
        book = layer_receipts.carry(reader, book)
        book = house_receipts.carry(reader, book)
        book = frame_receipts.carry(reader, book)
        hand_receipts.write(os.path.dirname(os.path.abspath(out)), book)
    say("way records: %d rooms' ends%s -> %s" % (len(doc["ends"]), " through the %s" % through if through else "", out))
    return out


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.ways.way_export",
                                     description="The game's ways.json.gz and its twin in the world folder: the way bake's records with every "
                                     "layer of pieces laid over them (bake/ways/way_records.py taken()), and the hand receipts of step 7s with the lines "
                                     "this step answers added (bake/inputs/hand_receipts.py).")
    parser.add_argument("what", choices=["export"])
    parser.add_argument("--out", required=True)
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        export(store, way_records.path_in(a.out), receipts=True)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
