from __future__ import annotations

import argparse
import collections
import hashlib
import os
import sys

from bake.layout import baked_layout
from bake.ways import way_pieces

STEP = "6w"
LAND_FILES = (
    "classes.bin", "cuts.bin", "faces.bin", "height.bin", "height_fine.bin", "heights.json", "heights.var", "land_cells.bin",
    "massifs.var", "sea_mask.bin", "sea_mask.var", "side_banks.var", "surface.json", "surface.var", "surface_mask.bin",
    "water.bin", "water.json", "water.var", "water_sheet.bin", "world.json", "world.var",
)
BASE_INPUTS = ("room", "exit", "cell", "entry", "people", "props_room", "layout_room", "layout_space", "layout_stair", "land_answer", "shell_room")


class Refused(ValueError):
    pass


def put(store, state, stage=baked_layout.LAND):
    with store.tx() as tx:
        count = baked_layout.put(baked_layout.Staged(tx, stage), state, baked_layout.WRITER)
        return dict(tx.puts, pieces=count)


def ways_of(tx, made, stage=baked_layout.LAND):
    """The way rules of a land step over the context its layout `made` (solve.Laid) holds: its catalogue, overlay,
    people, front stairs and land, and a World of its own over the layout it laid out (the stage's own views, the geometry LandLayout
    reads)."""
    return ways_on(tx, made.stage_world(), made.land, made.front, stage)


def ways_on(tx, world, land, front, stage=baked_layout.LAND):
    from bake.cave_shell import shell_members
    from bake.edges import land_ask
    from bake.layout import land_layout
    from bake.ways import ground_placed, placed_ways
    catalogue = world.catalogue
    positions = {rid: tuple(catalogue.rooms[rid]["coord"]) for rid in catalogue.keys}
    laid = land_layout.LandLayout.of_store(tx, stage, land, positions)
    asked = land_ask.Asked(tx.all("land_answer"))
    shell = shell_members.record(tx.keys(shell_members.ROOM), ())["rooms"]
    return placed_ways.Ways(world, asked, laid, shell, ground_placed.Ground(), front)


def checked(ways, ends, say=print, project=None):
    from bake.shared import fault
    from bake.ways import way_refusals
    catalogue = ways.w.catalogue
    refused = way_refusals.refused(ends, catalogue.exits_of, catalogue.rooms)
    if refused:
        raise Refused("; ".join(refused[:20]) + (" (and %d more)" % (len(refused) - 20) if len(refused) > 20 else ""))
    for line in way_refusals.crowded(ends, ways):
        say("ways on the land: two ways of one room stand in each other: %s" % line)
    nowhere = way_refusals.unfitted(ends)
    most = way_refusals.unfit_ceiling() if project is None else way_refusals.unfit_ceiling(project)
    for line in nowhere:
        say("ways on the land: no plate holds it: %s" % line)
    if len(nowhere) > most:
        words = ("%d ways down fit on no spot of their plate, not even a trapdoor's opening, more than the %d of %s (grow the plate or "
                 "move the way by hand)" % (len(nowhere), most, way_refusals.RATCHET))
        if not fault.tell([words, *nowhere]):
            raise Refused(words)
    return ends


def doorways_told(ways, ends, say=print):
    from bake.ways import way_encode
    for rid, own in ends.items():
        for direction, row in own.items():
            room = "" if row.get("arrow", False) or len(row.get("at") or ()) < 2 else ways.on_doorway(rid, direction, way_encode.decode(row, direction))
            if room:
                say("ways on the land: a way stands on a doorway: room %s, its way %s (%s, placed by %s), a doorway of room %s" % (
                    rid, direction, row.get("way", ""), row.get("placed_by", ""), room))


def require_land_answers(tx):
    from bake.edge_land import side_way_pieces
    if tx.step(side_way_pieces.BY)["code"] is None:
        raise LookupError("step 6e (%s) has not run: no land has answered the edges" % side_way_pieces.BY)


def folder_stamp(folder, names):
    if not isinstance(folder, str):
        return None
    if not os.path.isdir(folder):
        raise FileNotFoundError("no land folder at %s" % folder)
    digest = hashlib.sha256()
    for name in sorted(names):
        path = os.path.join(folder, name)
        if not os.path.isfile(path):
            digest.update(("%s:missing\n" % name).encode("utf-8"))
            continue
        file_hash = hashlib.sha256()
        with open(path, "rb") as handle:
            for chunk in iter(lambda: handle.read(1 << 20), b""):
                file_hash.update(chunk)
        digest.update(("%s:%s\n" % (name, file_hash.hexdigest())).encode("utf-8"))
    return digest.hexdigest()


def commit_stamp(tx, stage, land_stamp):
    if land_stamp is None:
        return
    staged = baked_layout.Staged(tx, stage)
    top = staged.get(baked_layout.FIELD, baked_layout.STATE)
    if isinstance(top, dict):
        staged.put(baked_layout.FIELD, baked_layout.STATE, dict(top, land_stamp=land_stamp), baked_layout.WRITER)


def reads_change(tx, kind, key):
    from bake.inputs import input_view
    return input_view.reads_non_fact(kind, key)


def relevant_changes(tx, kinds, since):
    return [(kind, key) for kind, key in tx.changed(kinds, since) if reads_change(tx, kind, key)]


def decide(store, made, project=None, say=print, outer_run=None, land_stamp=None):
    with store.tx() as tx:
        return decided(tx, ways_of(tx, made), project, say, outer_run=outer_run, land_stamp=land_stamp)


def decided(tx, ways, project=None, say=print, stage=baked_layout.LAND, outer_run=None, land_stamp=None):
    from bake.shared import code_ran
    from bake.ways import way_trace
    state = tx.step(way_pieces.BY)
    def run_body():
        kept = code_ran.Kept.of(tx, way_pieces.BY, state["code"])
        made = way_trace.traced(tx, ways, stage, not kept.fresh(), say)
        before = dict(tx.puts)
        if made.whole:
            ends = checked(ways, made.ends, say, project)
            after = way_pieces.put(tx, ends)
            way_pieces.put_reads(tx, made.held)
        else:
            ends = checked(ways, made.ends, say, project) if (made.woken or made.gone) else {}
            after = way_pieces.put_delta(tx, ends, made.held, made.woken, made.gone)
        doorways_told(ways, ends, say)
        return kept, made, ends, before, after
    if outer_run is None:
        with code_ran.step(way_pieces.BY) as run:
            kept, made, ends, before, after = run_body()
        settle_run = run
    else:
        kept, made, ends, before, after = run_body()
        settle_run = outer_run
    commit_stamp(tx, stage, land_stamp)
    tx.set_step(way_pieces.BY, kept.settle(tx, settle_run))
    moved = {k: after[k] - before.get(k, 0) for k in after}
    by = collections.Counter(end.get("placed_by", "") for own in ends.values() for end in own.values())
    say("ways on the land: %d rooms decided of %d (%s), %d rooms' ways (%s); pieces %d changed, %d the same, %d removed" % (
        len(made.woken), len(ways.w.catalogue.keys), "code " + kept.why if not kept.fresh() else "per edit", len(ends),
        ", ".join("%s %d" % kv for kv in sorted(by.items())), moved["changed"], moved["same"], moved["removed"]))
    return made


def baked_ways(made):
    """The layout slice the ways steps (6w, 8s) read through LandLayout: only the ground record keys
    (ground_records.way_records()) and layout fields (baked_layout.WAY_LAYOUT_FIELDS) LandLayout reads."""
    from bake.layout_py import ground_records
    from bake.layout_py import map_layout as ml
    state = made.state
    made.readers.attach(made.world)
    grounds = made.views()[1].grounds
    ml.put(state.layout, "grounds", ground_records.way_records(state.layout, made.world, grounds))
    return baked_layout.way_state_of(state.catalogue, state.layout)


def laid_out(store, map_folder, land, say=print, stage=baked_layout.LAND, mode=STEP):
    """The layout of land step `mode` on its in/ folder `land` (solve.land_step, filled and encoded by baked_ways()), put as
    the `stage` layout pieces. Returns the layout (solve.Laid), whose context the step's way decisions keep."""
    from bake.cave_shell import shell_members
    from bake.layout_py import land_input
    from bake.layout_rooms import stair_pieces, solve
    from bake.people import people_pieces
    from bake.props import pieces
    with store.tx() as tx:
        props = pieces.rooms_of(tx)
        people = people_pieces.doc_of(tx)
        front = stair_pieces.ids_of(tx)
        shell = shell_members.rooms_of(tx) if land_input.MODES[mode].shell else None
        require_land_answers(tx)
    made = solve.land_step(mode, map_folder, land, props, people, front, shell=shell)
    state = baked_ways(made)
    counts = put(store, state, stage)
    say("ways on the %s: its layout, %d pieces of %d rooms; %d changed, %d the same, %d removed" % (
        stage, counts["pieces"], len(state.get("room_ids", [])), counts["changed"], counts["same"], counts["removed"]))
    return made


def step(store, map_folder, land=None, say=print, project=None):
    from bake.shared import code_ran, land_surface_pieces
    from bake.ways import way_trace
    if land is None:
        land = land_surface_pieces.open_store("land", store.path)
    stage_kinds = tuple(baked_layout.kind_of(kind, baked_layout.LAND) for kind in baked_layout.KINDS)
    if isinstance(land, land_surface_pieces.StoreSurface):
        stamp = None
        kinds = BASE_INPUTS + (land_surface_pieces.kind(land.stage),) + stage_kinds
    else:
        stamp = folder_stamp(land, LAND_FILES)
        kinds = BASE_INPUTS + stage_kinds
    with store.tx() as tx:
        state = tx.step(way_pieces.BY)
        kept = code_ran.Kept.of(tx, way_pieces.BY, state["code"])
        top = baked_layout.Staged(tx, baked_layout.LAND).get(baked_layout.FIELD, baked_layout.STATE)
        ready = kept.fresh() and top is not None and top.get("land_stamp") == stamp and tx.has_live(way_pieces.READS)
        changes = relevant_changes(tx, kinds, state["seen"]) if ready else []
        if ready and not changes:
            tx.set_step(way_pieces.BY, state["code"])
            say("ways on the land: 0 rooms decided (nothing changed); pieces 0 changed, 0 the same, 0 removed")
            return way_trace.Traced({}, set(), {}, set(), False)
    with code_ran.step(way_pieces.BY) as run:
        made = laid_out(store, map_folder, land, say=say)
        return decide(store, made, project, say, outer_run=run, land_stamp=stamp)


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.ways.land_ways",
                                     description="The land's layout (the layout in Python, put as the land stage's layout pieces "
                                     "land.baked_*), then every room's way ends decided on it, put as pieces (way_end).")
    parser.add_argument("--map", required=True)
    parser.add_argument("--store", default=None)
    from bake.layout_rooms import solve
    solve.seeded(argv)
    a = parser.parse_args(argv)
    from bake.layout_py import world_surface
    from bake.props import pieces
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        step(store, a.map)
    except (baked_layout.NotALayout, world_surface.NoLand, pieces.NoProps, Refused, LookupError) as error:
        print("ways on the land: %s; nothing put" % error, file=sys.stderr)
        return 1
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
