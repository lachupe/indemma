from __future__ import annotations

import argparse
import collections
import os
import subprocess
import sys

from bake.layout import baked_layout
from bake.shared import paths
from bake.ways import ledge_courses, way_pieces

STEP = "6w"
EMIT = "layout.emit"
PROSE = ("by", "disagree")
LAYOUT = "layout_room"


class Refused(ValueError):
    pass


def command(map_folder, land, edges, emit, people=None):
    return ["env", "MUME_WORLD_FINE=%s" % land, "./run.sh", "--headless", "--script", "bake/steps/bake_ways.gd", "--", "--map=%s" % map_folder,
            "--edges=%s" % edges, "--emit=%s" % emit] + (
        ["--people=%s" % people] if people else [])


def put(store, state, stage=baked_layout.LAND):
    with store.tx() as tx:
        count = baked_layout.put(baked_layout.Staged(tx, stage), state, baked_layout.WRITER)
        return dict(tx.puts, pieces=count)


def world_of(tx, catalogue, project=None):
    from bake.room_rules.room_facts.layout import Layout
    from bake.room_rules.room_facts.overlay import Overlay
    from bake.room_rules.room_facts.people import People
    from bake.props import pieces
    from bake.room_rules.room_facts.world import World
    ids = catalogue.ids
    views = tx.all(LAYOUT)
    meta = views.pop("meta", {}) or {}
    layout = Layout({ids[k]: v for k, v in views.items() if k in ids}, bool(meta.get("paths_drawn", True)), bool(meta.get("has_elevation", False)))
    people = People({ids[k]: [str(v.get("people", "")), str(v.get("by", ""))] for k, v in tx.all("people").items() if k in ids})
    props = pieces.rooms_of(tx)
    world = World(catalogue, Overlay.load(catalogue, props=props) if project is None else Overlay.load(catalogue, project, props=props), people, layout)
    world.prepare()
    return world


def ways_of(tx, map_folder, land, project=None, stage=baked_layout.LAND):
    from bake.layout import land_layout
    from bake.room_rules.room_facts.catalogue import Catalogue
    world = world_of(tx, Catalogue.read(map_folder), project)
    stairs = os.path.join(land, "front_stairs.json")
    front = paths.read_json(stairs).get("rooms") or {}
    return ways_on(tx, world, land_layout.Land(land), front, stage)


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


def sides_of(edges):
    rows = (paths.read_json(edges).get("sides") or {}).get("rows") or {}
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


def decide(store, map_folder, land, edges, project=None, say=print):
    sides = sides_of(edges)
    with store.tx() as tx:
        return decided(tx, ways_of(tx, map_folder, land, project), sides, project, say)


def decided(tx, ways, sides, project=None, say=print, stage=baked_layout.LAND):
    from bake.shared import code_ran, manifest
    from bake.ways import way_trace
    state = tx.step(way_pieces.BY)
    with code_ran.step(way_pieces.BY) as run:
        kept = code_ran.Kept(tx, way_pieces.BY, state["code"], manifest.static_code(way_pieces.BY))
        made = way_trace.traced(tx, ways, stage, not kept.current)
        ends = checked(ways, made.ends, say, project)
        before = dict(tx.puts)
        after = way_pieces.put(tx, ends, sides, made.courses)
        way_pieces.put_reads(tx, made.held)
    tx.set_step(way_pieces.BY, kept.settle(tx, run))
    moved = {k: after[k] - before.get(k, 0) for k in after}
    by = collections.Counter(end.get("placed_by", "") for own in ends.values() for end in own.values())
    by.update("side " + str(row.get("kind", "")) for row in sides.values())
    say("ways on the land: %d rooms decided of %d (%s), %d rooms' ways, %d side ways (%s), %d ledge courses (%d whole); pieces %d changed, "
        "%d the same, %d removed" % (
            len(made.woken), len(ways.w.catalogue.keys), "code " + kept.why if not kept.current else "per edit", len(ends), len(sides),
            ", ".join("%s %d" % kv for kv in sorted(by.items())), len(made.courses), sum(1 for c in made.courses.values() if c["whole"]),
            moved["changed"], moved["same"], moved["removed"]))
    return made


def laid_out(store, map_folder, land, edges, people=None, say=print, run=subprocess.run, step_tag=STEP, stage=baked_layout.LAND):
    from bake.shared import game_file
    with paths.handover(step_tag) as home:
        emit = os.path.join(home, EMIT)
        run(command(map_folder, os.path.abspath(land), edges, emit, people), cwd=paths.ROOT, check=True)
        state = game_file.read_file(emit)
    counts = put(store, state, stage)
    say("ways on the %s: its layout, %d pieces of %d rooms; %d changed, %d the same, %d removed" % (
        stage, counts["pieces"], len(state.get("room_ids", [])), counts["changed"], counts["same"], counts["removed"]))
    return counts


def step(store, map_folder, land, edges, people=None, say=print, run=subprocess.run, project=None):
    counts = laid_out(store, map_folder, land, edges, people, say, run)
    decide(store, map_folder, land, edges, project, say)
    return counts


def main(argv=None):
    parser = argparse.ArgumentParser(prog="python3 -m bake.ways.land_ways",
                                     description="The land's layout on stage 1's land (bake_ways.gd, put as the land stage's "
                                     "layout pieces land.baked_*), then every room's way ends, the side ways and the ledges' courses decided on it, put as "
                                     "pieces (way_end, way_side, ledge_course).")
    for name in ("map", "land", "edges"):
        parser.add_argument("--" + name, required=True)
    parser.add_argument("--people", default=None)
    parser.add_argument("--store", default=None)
    a = parser.parse_args(argv)
    from bake.shared import game_file
    from bake.shared.store import Store, store_path
    store = Store(a.store or store_path())
    try:
        step(store, a.map, a.land, a.edges, a.people)
    except (subprocess.CalledProcessError, baked_layout.NotALayout, game_file.NotDecoded, Refused) as error:
        print("ways on the land: %s; nothing put" % error, file=sys.stderr)
        return 1
    finally:
        store.close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
