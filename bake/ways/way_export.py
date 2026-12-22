from __future__ import annotations

import argparse
import json
import os
import sys

from bake.shared import godot_variant
from bake.shared.gzip_io import gzip_writer
from bake.ways import way_receipts, way_records


def write(doc, path):
    way_records.plain(doc)
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    tmp = path + ".tmp"
    with gzip_writer(tmp, "wt") as handle:
        json.dump(doc, handle, separators=(",", ":"), sort_keys=True)
    os.replace(tmp, path)
    godot_variant.write_twin(path)
    return path


def export(store, out, through=None, say=print, receipts_from=None):
    doc = way_records.taken(store, through)
    write(doc, out)
    if receipts_from is not None:
        way_receipts.carry(store.reader(), doc["ends"], receipts_from, os.path.dirname(os.path.abspath(out)))
    say("way records: %d rooms' ends%s -> %s" % (len(doc["ends"]), " through the %s" % through if through else "", out))
    return out


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.ways.way_export",
                                     description="The game's ways.json.gz and its twin in the world folder: the way bake's records with every "
                                     "layer of pieces laid over them (bake/ways/way_records.py taken()), and the hand receipts of --in with the way lines answered "
                                     "(bake/ways/way_receipts.py).")
    parser.add_argument("what", choices=["export"])
    parser.add_argument("--in", dest="source", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        export(store, way_records.path_in(a.out), receipts_from=a.source)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
