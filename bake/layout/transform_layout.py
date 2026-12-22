from __future__ import annotations

import argparse
import hashlib
import os
import sys

from bake.layout import baked_layout, layout_rows, room_rows
from bake.shared import game_file
from bake.shared.common import PROJECT

NAME = baked_layout.WRITER
KINDS = baked_layout.KINDS
EXPORT = "baked_export"
OUT = "layout.var"
MODE = "8"


class NoLandHere(ValueError):
    pass


def baked(made):
    """The layout's records of itself after the seat (layout_facts.fill, LayoutFacts.fill) over the live state of `made`, then the state as
    BakedLayout keeps it (baked_layout.state_of): what a land step puts as its layout pieces."""
    from bake.layout_rooms import solve
    from bake.layout_py import layout_facts
    from bake.ways import ground_asks
    state = made.state
    made.readers.attach(made.world)
    asks = ground_asks.GroundAsks(solve.ways_laid(made))
    reads, records = made.views()
    layout_facts.fill(layout_facts.Facts(reads, made.world, state.catalogue, state.overlay, state.layout), asks, records.grounds)
    return baked_layout.state_of(state.catalogue, state.layout)


def produce(map_path, input_dir, out, props, people, front, shell, project=PROJECT):
    """The found tool's `land` verb on the step's in/ folder (found_tool.land): the placement answers searched on its land, checked,
    written as found_land.json with overlay.var into `out`; the game's load laid out on the land through the seat (lay_out), its records
    filled and encoded (baked()). Returns the baked state."""
    from bake.layout_py import found_tool, land_input, layout_land, overlay_load
    from bake.layout_rooms import solve
    from bake.ways import way_records
    try:
        ends = way_records.game_ends(input_dir)
    except ValueError as error:
        raise NoLandHere("found land: %s" % error) from error
    if ends is None:
        raise NoLandHere("found land: no way records in %s" % input_dir)
    land = land_input.of_step(MODE, input_dir, ends=ends, people=people, front=front, shell=shell)
    found_path = os.path.join(project, overlay_load.FOUND_LAYER[len(overlay_load.RES):])

    def relayout(state):
        if not land.surface.fits(state.catalogue, state.layout):
            raise NoLandHere("found land: no baked land for this map in %s (world.json made for another map)" % input_dir)
        layout_land.use_land(state.layout, land.surface.sampler())
        return solve.place(state)

    result = {}

    def load(state):
        result["state"] = baked(solve.lay_out(map_path, land.people, props, solve.PROPS_LAYER, project, land, state))
        return state

    found_tool.land(map_path, project, land.people, found_path, input_dir, out, relayout, load, props, solve.PROPS_LAYER, land)
    return result["state"]


def put(store, state, stage=baked_layout.WORLD):
    with store.tx() as tx:
        count = baked_layout.put(baked_layout.Staged(tx, stage), state, NAME)
        counts = dict(tx.puts)
    return dict(counts, pieces=count)


def run_step(store, map_path, input_dir, out, say=print, state=None):
    if state is None:
        from bake.cave_shell import shell_members
        from bake.inputs import room_reading
        from bake.layout_rooms import stair_pieces
        from bake.people import people_pieces
        from bake.props import pieces
        from bake.shared import keys as keys_mod
        ids = {k: str(i) for i, k in keys_mod.overlay_keys(room_reading.load(map_path)).items()}
        with store.tx() as tx:
            props = pieces.rooms_of(tx)
            people = people_pieces.doc_of(tx)
            front = stair_pieces.ids_of(tx, ids)
            shell = shell_members.record_of(tx)["rooms"]
        state = produce(map_path, input_dir, out, props, people, front, shell)
    counts = put(store, state)
    say("layout: %d pieces of %d rooms; %d changed, %d the same, %d removed" % (
        counts["pieces"], len(state.get("room_ids", [])), counts["changed"], counts["same"], counts["removed"]))
    return counts


def export(store, out_dir, say=print):
    out = os.path.join(out_dir, OUT)
    with store.tx() as tx:
        state = baked_layout.read(tx)
        data = layout_rows.file_of(state)
        os.makedirs(out_dir, exist_ok=True)
        game_file.write_file(out, data)
        rows_out, rows = room_rows.write(state, out_dir)
        record_files(tx, data, rows)
    say("layout: the game's layout from the pieces -> %s (%d bytes), %s (%d bytes)" % (out, len(data), rows_out, len(rows)))
    return out


def record_files(tx, data, rows):
    cursors = tx.seqs(KINDS)
    for name, payload in ((OUT, data), (room_rows.OUT, rows)):
        tx.put(EXPORT, name, {"file": hashlib.sha256(payload).hexdigest(), "cursors": cursors}, NAME)


def exported(tx, world):
    cursors = tx.seqs(KINDS)
    return all(_exported(tx, world, name, cursors) for name in (OUT, room_rows.OUT))


def _exported(tx, world, name, cursors):
    held = tx.get(EXPORT, name)
    path = os.path.join(world, name)
    if held is None or not os.path.isfile(path) or held.get("cursors") != cursors:
        return False
    sha = hashlib.sha256()
    with open(path, "rb") as handle:
        for block in iter(lambda: handle.read(1 << 20), b""):
            sha.update(block)
    return sha.hexdigest() == held["file"]


def pack_state(raw, out):
    from bake.shared.store import canon, load
    pieces = baked_layout.split(raw)
    state = baked_layout.join({name: load(canon(piece)) for name, piece in pieces.items()})
    room_rows.write(state, os.path.dirname(os.path.abspath(out)))
    return game_file.write_file(out, layout_rows.file_of(state))


def pack(emit, out):
    import json
    with open(emit, encoding="utf-8") as handle:
        raw = json.load(handle)
    return pack_state(raw, out)


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.layout.transform_layout",
                                     description="The baked layout: the found land's layout into the piece store, and the game's "
                                     "layout.var from the pieces (FEAT.586).")
    sub = parser.add_subparsers(dest="what", required=True)
    step = sub.add_parser("step", help="the placement answers and the game's layout on the step's land, the layout put as pieces")
    step.add_argument("--map", default=None)
    step.add_argument("--in", dest="input_dir", required=True, help="the step's in/ folder the layout is laid out on, read only")
    step.add_argument("--out", required=True, help="the folder found_land.json and overlay.var are written into")
    step.add_argument("--store", default=None)
    out = sub.add_parser("export", help="layout.var, the game's row file of the pieces (bake/layout/layout_rows.py), and room_rows.bin, into --out")
    out.add_argument("--out", required=True)
    out.add_argument("--store", default=None)
    packed = sub.add_parser("pack", help="a fixture: a producer's emitted layout as the game's layout.var, through the pieces' form, no store")
    packed.add_argument("emit")
    packed.add_argument("out")
    from bake.layout_rooms import solve
    solve.seeded(argv)
    a = parser.parse_args(argv)
    if a.what == "pack":
        pack(a.emit, a.out)
        return 0
    from bake.layout_py import found_tool, layout_found, world_surface
    from bake.props import pieces
    from bake.shared import paths
    from bake.shared.store import Store, store_path
    from bake.ways import way_records
    store = Store(a.store or store_path())
    try:
        if a.what == "step":
            run_step(store, a.map or paths.map_path(), a.input_dir, a.out)
        else:
            export(store, a.out)
    except (NoLandHere, world_surface.NoLand, way_records.WrongRecords, found_tool.PlacementCheckFailed, layout_found.NotAFoundLayer, pieces.NoProps,
            baked_layout.NotALayout, game_file.NotDecoded, layout_rows.NotNative, LookupError) as error:
        print("layout: %s; nothing put, no file written" % error, file=sys.stderr)
        return getattr(error, "code", 1)
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
