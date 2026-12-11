from __future__ import annotations

import argparse
import json
import os
import sys

from bake.shared import godot_variant
from bake.shared.gzip_io import gzip_writer
from bake.ways import way_records


def write(doc, path):
    way_records.plain(doc)
    os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
    tmp = path + ".tmp"
    with gzip_writer(tmp, "wt") as handle:
        json.dump(doc, handle, separators=(",", ":"), sort_keys=True)
    os.replace(tmp, path)
    godot_variant.write_twin(path)
    return path


def export(store, given, out, through=None, say=print):
    doc = way_records.taken(given, store, through)
    if doc is None:
        say("way records: none given and none in data/world: no way records written")
        return None
    write(doc, out)
    say("way records: %d rooms' ends%s -> %s" % (len(doc["ends"]), " through the %s" % through if through else "", out))
    return out


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.ways.way_export",
                                     description="The game's ways.json.gz and its twin: the way bake's records with the pieces laid over them "
                                     "(bake/ways/way_records.py taken()).")
    sub = parser.add_subparsers(dest="what", required=True)
    world = sub.add_parser("export", help="the world folder's ways.json.gz, every layer")
    world.add_argument("--world", required=True)
    hand = sub.add_parser("hand", help="the records through one layer, for a Godot step that reads them (release step 8h, the seat)")
    hand.add_argument("--out", required=True)
    hand.add_argument("--through", required=True, choices=[name for name, _module in way_records.layers()])
    for one in (world, hand):
        one.add_argument("--ways", default=None, help="the way bake's records (release step 6m)")
        one.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        if a.what == "export":
            done = export(store, a.ways, way_records.path_in(a.world))
        else:
            done = export(store, a.ways, a.out, a.through)
    finally:
        store.close()
    return 0 if done else 1


if __name__ == "__main__":
    sys.exit(main())
