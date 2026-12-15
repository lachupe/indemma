from __future__ import annotations

import argparse
import collections
import hashlib
import os
import sys

from bake.layout import baked_layout
from bake.ways import ledge_courses, way_pieces

STEP = "6w"
PROSE = ("by", "disagree")
LAND_FILES = (
    "classes.bin", "cuts.bin", "faces.bin", "height.bin", "height_fine.bin", "heights.json", "heights.var", "land_cells.bin",
    "massifs.var", "sea_mask.bin", "sea_mask.var", "side_banks.var", "surface.json", "surface.var", "surface_mask.bin",
    "water.bin", "water.json", "water.var", "water_sheet.bin", "world.json", "world.var",
)
SEAT_FILES = LAND_FILES + ("cave_shell.bin", "cover.bin", "ledges.json", "ledges.var")
WAY_BASE_KINDS = ("room", "exit", "cell", "entry", "people", "layout_room", "layout_space", "land_answer", "shell_room", "shell_frame", "props_room")
SIDE_KINDS = ("edge", "door", "exit_door", "side_row", "frame", "world_moved", "model", "edge_land", "edge_table", "land_answer", "land_asked")
BASE_INPUTS = SIDE_KINDS + ("layout_stair",) + tuple(kind for kind in WAY_BASE_KINDS if kind not in SIDE_KINDS)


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
    return placed_ways.Ways(world, asked, laid, shell_members.record_of(tx)["rooms"], ground_placed.Ground(), front)


def sides_of(table):
    rows = (table.get("sides") or {}).get("rows") or {}
    return {key: {k: v for k, v in row.items() if k not in PROSE} for key, row in rows.items()}


def checked(ways, ends, say=print, project=None):
    from bake.ways import way_refusals
    catalogue = ways.w.catalogue
    refused = way_refusals.refused(ends, catalogue.exits_of, catalogue.rooms)
    if refused:
        raise Refused("; ".join(refused[:20]) + (" (and %d more)" % (len(refused) - 20) if len(refused) > 20 else ""))
    nowhere = way_refusals.unfitted(ends)
    most = way_refusals.unfit_ceiling() if project is None else way_refusals.unfit_ceiling(project)
    for line in nowhere:
        say("ways on the land: no plate holds it: %s" % line)
    if len(nowhere) > most:
        raise Refused("%d ways down fit on no spot of their plate, not even a trapdoor's opening, more than the %d of %s (grow the plate or "
                      "move the way by hand)" % (len(nowhere), most, way_refusals.RATCHET))
    return ends


def answered_table(store, map_folder):
    from bake.edge_land import answered_edges
    return answered_edges.load_answered(map_folder, store_file=store.path)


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


def decide(store, made, edges, project=None, say=print, outer_run=None, land_stamp=None):
    sides = sides_of(edges)
    with store.tx() as tx:
        return decided(tx, ways_of(tx, made), sides, project, say, outer_run=outer_run, land_stamp=land_stamp)


def decided(tx, ways, sides, project=None, say=print, stage=baked_layout.LAND, outer_run=None, land_stamp=None):
    from bake.shared import code_ran
    from bake.ways import way_trace
    state = tx.step(way_pieces.BY)
    def run_body():
        kept = code_ran.Kept.of(tx, way_pieces.BY, state["code"])
        made = way_trace.traced(tx, ways, stage, not kept.fresh())
        before = dict(tx.puts)
        if made.whole:
            ends = checked(ways, made.ends, say, project)
            after = way_pieces.put(tx, ends, sides, made.courses)
            way_pieces.put_reads(tx, made.held)
        else:
            ends = checked(ways, made.ends, say, project) if (made.woken or made.gone) else {}
            update_sides = sides is not None and (bool(tx.changed(SIDE_KINDS, state["seen"])) or (bool(sides) and not tx.has_live(way_pieces.SIDE)))
            update_ledges = made.courses is not None and bool(made.woken or made.gone)
            after = way_pieces.put_delta(tx, ends, sides, made.courses, made.held, made.woken, made.gone,
                                         update_sides=update_sides, update_ledges=update_ledges)
        tx.refresh_index(way_pieces.READS, way_trace.dependencies)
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
    by.update("side " + str(row.get("kind", "")) for row in (sides or {}).values())
    courses = made.courses or {}
    say("ways on the land: %d rooms decided of %d (%s), %d rooms' ways, %d side ways (%s), %d ledge courses (%d whole); pieces %d changed, "
        "%d the same, %d removed" % (
            len(made.woken), len(ways.w.catalogue.keys), "code " + kept.why if not kept.fresh() else "per edit", len(ends), len(sides or {}),
            ", ".join("%s %d" % kv for kv in sorted(by.items())), len(courses), sum(1 for c in courses.values() if c["whole"]),
            moved["changed"], moved["same"], moved["removed"]))
    return made


def baked_ways(made):
    """The layout slice the ways steps (6w, 8s) read through LandLayout: only the 13 ground record keys and 11 layout fields LandLayout reads."""
    from bake.layout_py import ground_records
    from bake.layout_py import map_layout as ml
    state = made.state
    made.readers.attach(made.world)
    reads, records = made.views()
    ml.put(state.layout, "grounds", ground_records.records(reads, state.layout, made.world, None, records.grounds, ground_records.WAY_KEYS))
    return baked_layout.way_state_of(state.catalogue, state.layout)


def laid_out(store, map_folder, land, edges=None, say=print, stage=baked_layout.LAND, mode=STEP):
    """The layout of land step `mode` on its in/ folder `land` (solve.land_step, filled and encoded by baked_ways()), put as
    the `stage` layout pieces. Returns the layout (solve.Laid), whose context the step's way decisions keep."""
    from bake.inputs import room_reading
    from bake.layout_rooms import stair_pieces, solve
    from bake.people import people_pieces
    from bake.props import pieces
    from bake.shared import keys as keys_mod
    if edges is None:
        edges = answered_table(store, map_folder)
    with store.tx() as tx:
        props = pieces.rooms_of(tx)
        people = people_pieces.doc_of(tx)
        front = stair_pieces.ids_of(tx, {k: str(i) for i, k in keys_mod.overlay_keys(room_reading.load(map_folder)).items()})
    made = solve.land_step(mode, map_folder, land, props, people, front, edges=edges)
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
            return way_trace.Traced({}, None, set(), {}, set(), False)
        if ready:
            from bake.ways import portal
            with code_ran.step(way_pieces.BY) as run:
                ways = portal.local(tx, changes, state["seen"], map_folder, land, baked_layout.LAND, say)
                if ways is not None:
                    return decided(tx, ways, None, project, say, outer_run=run, land_stamp=stamp)
    with code_ran.step(way_pieces.BY) as run:
        edges = answered_table(store, map_folder)
        made = laid_out(store, map_folder, land, edges, say)
        return decide(store, made, edges, project, say, outer_run=run, land_stamp=stamp)


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.ways.land_ways",
                                     description="The land's layout on stage 1's land (the layout in Python, put as the land stage's "
                                     "layout pieces land.baked_*), then every room's way ends, the side ways and the ledges' courses decided on it, put as "
                                     "pieces (way_end, way_side, ledge_course).")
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
