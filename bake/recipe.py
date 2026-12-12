#!/usr/bin/env python3
"""The bake's recipes in one place (BAKE.7): the argv of every `world_bake.py` run the release, the baseline and the quick
world make, and the Godot input steps they run before it. bake/release.sh, bake/baseline.sh and
tools/height_quick_world.sh run what this returns (and `release.sh --dry-run` prints it), so a flag added to the shipped
recipe is added here once; docs/current/bake-pipeline.md points at `release.sh --dry-run`.

Tiers of command():
  release-land   the release's stage 1: the land before any notch (--snapshots), into `out`
  release-world  stage 2: the same inputs with the ledges, from stage 1's snapshot in the same release (--from-stage fine_field)
  baseline-fast  bake/baseline.sh fast: --surface quick, one story pass, no planes/faces stage
  baseline-full  baseline.sh full: the release's settings in ONE stage (no --ledges: the baseline's reference was made so;
                 the shipped two-stage recipe is release-land + release-world, which no check runs yet)
  quick          tools/height_quick_world.sh: the release's settings with --surface quick

From a shell, one argument per line (read with `mapfile -t`), and the input steps one shell-quoted command per line:
  python3 bake/recipe.py command TIER --map MAP --out OUT [--arda A] [--settle S] [--census C] [--readings R]
                               [--ledges L] [--label NAME] [--snapshot-run RUN] [--from-stage S]
                               [--workers N] [--dump FILE]
  python3 bake/recipe.py stamps --map MAP --work DIR       (TAG<tab>TITLE<tab>COMMAND: steps 1m, 1t, 1r, the knowledge layer's map-bound files)
  python3 bake/recipe.py inputs --map MAP --work DIR       (TAG<tab>TITLE<tab>COMMAND; steps 2, 2p, 3 write DIR/<tag>/out/; the people file is people_file(); all steps on the piece store, ADR 0256)

RELEASE_STEPS is the release's steps by their log tag (step<TAG>.log), in the order release.sh runs them, each with the code its command
runs: Python entry modules (their import graph, bake/shared/manifest.py code_and_kernels()), Godot scripts (their reach, manifest gd_files()),
other files by their bytes, and rows of manifest.STEP_CODE (their Python entries and Godot files); bake/step_folders.py sums them for a step's done.json.
Each step's folder (bake/step_folders.py): `reads` ((TAG, NAME) an earlier step's out/ file, NAME a glob over its writes, linked into in/;
("store", KIND) a piece kind it reads) and `writes` (NAME a file of its out/; ("store", KIND) a piece kind it writes).
  python3 bake/recipe.py ledges --map MAP --land DIR --out FILE --edges EDGES
"""
import argparse
import os
import shlex
import sys
from typing import NamedTuple

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if ROOT not in sys.path:
    sys.path.insert(0, ROOT)
from bake.shared.manifest import WAYS_RECORDS  # noqa: E402

PYTHON = "python3"
WORLD_BAKE = "tools/world_bake.py"
TIERS = ("release-land", "release-world", "baseline-fast", "baseline-full", "quick")
STORY_PASSES = "3"


class Code(NamedTuple):
    python: tuple = ()
    godot: tuple = ()
    files: tuple = ()
    rows: tuple = ()
    entry: str = ""
    always: str = ""
    reads: tuple = ()
    writes: tuple = ()
    sources: bool = False
    data: tuple = ()
    all_code: bool = False


GODOT_RUN = "run.sh"
FOUND = ("tools/found.gd", "bake/steps/found_tool.gd")
WAYS = ("bake/steps/bake_ways.gd", "bake/ways/way_rules.gd", "src/shared/map/way_records.gd")
LAYOUT_KINDS = ("baked_layout", "baked_ground", "baked_room", "baked_space")
TILE_PARTS = ("room", "ctx", "tile_in", "tile", "order", "code")
GROUND_READS = tuple(("7", name) for name in ("edges.json.gz", "frame_land.bin", "heights.json", "surface_mask.bin", "world.json"))
FAR_READS = tuple(("7", name) for name in (
    "world.json", "height.bin", "classes.bin", "sea_mask.json", "sea_mask.bin", "faces.bin", "water.bin", "water_sheet.bin", "cover.bin",
    "surface_mask.bin", "height_fine.bin", "world.var", "sea_mask.var", "water.var", "water.json", "land_cells.bin", "side_banks.var",
    "side_banks.json", "cuts.bin", "ledges.json", "ledges.var", "heights.json", "heights.var", "massifs.json", "massifs.var", "surface.json",
    "surface.var"))
FOUND_WRITES = "writes the found layer under data/, which has one writer"
MAP_STAMPS = (("1m", "pandora_match.json"), ("1t", "terrain_facts.json"), ("1r", "relief.json"))
BAKE_READS = MAP_STAMPS + (("2", "reading_facts.json"), ("2p", "people.json"), ("3", "edges.json.gz"), ("3l", "front_stairs.json"), ("4", "settle_input.json"),
              ("4", "census_storyoff.json"))
LAND_FILES = ("classes.bin", "corridors.bin", "cuts.bin", "edges.json.gz", "edges.var", "faces.bin", "far_rivers.bin", "ground.bin", "hand_receipts.json",
        "height.bin", "height_fine.bin", "heights.json", "heights.var", "land_cells.bin", "landform_groups.json", "manifest.json", "masses.json",
        "massifs.json", "massifs.var", "mouth_seats.json", "mouth_seats.var", "paint_classes.bin", "planes_faces.json", "play_zones.json",
        "play_zones.var", "rock.bin", "room_floors.json", "room_floors.var", "room_land.json.gz", "sea_mask.bin", "sea_mask.json", "sea_mask.var",
        "side_banks.json", "side_banks.var", "side_kinds.json", "side_land.json", "side_probes.json", "sides.json", "sites.json", "steps.json",
        "surface.json", "surface_mask.bin", "surface.var", "unstacked_ups.json", "water.bin", "water.json", "water_sheet.bin", "water.var",
        "world.json", "world.var")
WORLD_FILES = LAND_FILES + ("cave_shell.bin", "cover.bin", "cover.json", "frame_land.bin", "ground_field.bin", "ledges.json", "ledges.var", "paint.bin",
                "paint_ways.bin", "play_zones_cave.json", "shell_rooms.json", "side_pieces.bin", "side_ways.json.gz", WAYS_RECORDS, "ways.var",
                "way_walls.json")
BAKE_KINDS = ("land_block", "land_block_stamp", "mountain.code", "mountain_block",
              "surface.code", "surface_blade_band", "surface_border", "surface_corridor", "surface_crag_band", "surface_drain", "surface_fill_hole",
              "surface_lip_line", "surface_plate", "surface_river", "surface_room_cuts", "surface_tile", "water_lines", "water_reach", "water_sheet",
              "water_window")
PLANES_KINDS = ("code", "ctx", "order", "plane", "room", "room_planes.solve", "room_planes.solve.code", "tile", "tile_in", "join_sheet.code",
                "join_sheet.sheet", "join_window.code", "join_window.window") + tuple(
    "join.%s%s" % (part, end) for part in ("banks", "decks_banks", "mouths", "ways") for end in ("", ".code"))
STORY_PASSES_NAMED = ("trial-a", "trial-b", "real")


def stage_kinds(stage):
    return tuple("%s.%s%s" % (kind, stage, end) for kind in ("land_cells", "side_bank") for end in ("", ".code"))


LAND_KINDS = BAKE_KINDS + stage_kinds("land") + tuple("planes.land." + part for part in PLANES_KINDS) + tuple(
    "%s.land.%s.%s" % (step, story, part) for story in STORY_PASSES_NAMED for step, parts in (("land", ("area", "code")), ("solve_regions", ("code", "window")))
    for part in parts)
SIDE_KINDS = ("frame_land.code", "frame_land:out", "frame_land_view.code", "frame_land_view:common", "frame_land_view:in", "frame_storeys.code",
              "frame_storeys:out", "frame_storeys_view.code", "frame_storeys_view:common", "frame_storeys_view:in", "side_census.code",
              "side_census:out", "side_census_view.code", "side_census_view:common", "side_census_view:in", "side_first.code", "side_first:cand",
              "side_laid.code", "side_laid:cand", "side_models.code", "side_models:size", "side_plan.code", "side_plan:given", "side_view.code",
              "side_view:global", "side_view:key", "side_view:land", "side_view:world")
WORLD_KINDS = stage_kinds("world") + SIDE_KINDS + tuple("planes.world." + part for part in PLANES_KINDS) + tuple(
    "%s.world.%s" % (field, part) for field in ("cover_field", "paint") for part in ("code", "ctx", "tile", "tile_in"))
GODOT_PEOPLE_ROOMS_STAIRS = (("2p", "people.json"), ("2p", "people.var"), ("3r", "rooms.json.gz"), ("3r", "rooms.var"), ("3l", "front_stairs.json"),
                             ("3l", "front_stairs.var"))
RELEASE_FILES = (("1m", "pandora_match.json"), ("1t", "terrain_facts.json"), ("2p", "people.json"), ("2p", "people.var"), ("3r", "rooms.json.gz"), ("3r", "rooms.var"), ("3l", "front_stairs.json"),
                 ("3l", "front_stairs.var"), ("7", "*"), ("8r", "*"), ("8", "*"), ("8o", "*"),
                 ("8i", "*"), ("8x", "*"), ("8f", "*"), ("8t", "*"))
RELEASE_STEPS = {
    "1": Code(godot=FOUND, files=("tools/found_refresh.sh", GODOT_RUN), always=FOUND_WRITES),
    "1s": Code(python=("readings_sides",), always=FOUND_WRITES),
    "1m": Code(python=("bake.inputs.pandora_match",), entry="bake.inputs.pandora_match", sources=True,
               writes=("pandora_match.json",)),
    "1t": Code(python=("bake.facts.terrain_facts",), godot=("tools/terrain_facts.gd",), files=(GODOT_RUN,), entry="bake.facts.terrain_facts",
               sources=True, data=("data/world/terrain_facts_hand.json",),
               reads=(("1m", "pandora_match.json"),), writes=("terrain_facts.json",)),
    "1r": Code(python=("relief_read",), entry="relief_read", sources=True,
               reads=(("1m", "pandora_match.json"),), writes=("relief.json",)),
    "2": Code(sources=True, python=("bake.facts.transform_facts",), entry="bake.facts.transform_facts",
              reads=(("store", "room.pm"), ("store", "reading")), writes=("reading_facts.json", ("store", "fact"), ("store", "facts.code"))),
    "2p": Code(sources=True, python=("bake.people.transform_people",), entry="bake.people.transform_people",
               reads=(("store", "room.rr"), ("store", "entry")), writes=("people.json", "people.var", ("store", "people"), ("store", "people.code"))),
    "3l": Code(sources=True, python=("bake.layout_rooms.transform_layout_rooms",), godot=("bake/steps/layout_rooms.gd",), files=(GODOT_RUN,), entry="bake.layout_rooms.transform_layout_rooms",
               reads=(("2p", "people.json"), ("2p", "people.var"), ("store", "entry")),
               writes=("front_stairs.json", "front_stairs.var", ("store", "layout_room"), ("store", "layout_space"), ("store", "layout_stair"), ("store", "layout_rooms.code"))),
    "3": Code(sources=True, python=("bake.edges.transform_edges",), entry="bake.edges.transform_edges",
              reads=tuple(("store", kind) for kind in ("room", "exit", "cell", "entry", "people", "layout_room", "layout_space")),
              writes=("edges.json.gz", "edges.var") + tuple(("store", kind) for kind in ("edge", "door", "exit_door", "side_row", "frame", "world_moved", "model", "edge_land", "edge_table", "edge_room", "edge_reads", "edge_kept", "edge_fact", "edges.code"))),
    "3r": Code(sources=True, python=("bake.rooms.transform_rooms", "bake.room_rules.room_facts", "bake.room_rules.side_records"), entry="bake.rooms.transform_rooms",
               reads=(("store", "entry"), ("store", "people"), ("store", "layout_room")),
               writes=("rooms.json.gz", "rooms.var", ("store", "room_fact"), ("store", "room_fact_reads"), ("store", "rooms.code"))),
    "4": Code(sources=True, godot=FOUND + ("bake/steps/bake_facts.gd",), files=(GODOT_RUN,), reads=(("2p", "people.json"), ("2p", "people.var")),
              writes=("settle_input.json", "census_storyoff.json", "bake_input.json")),
    "5": Code(sources=True, python=("world_bake",), entry="world_bake", reads=BAKE_READS + (("store", "layout_room"),),
              writes=LAND_FILES + ("runs", "keep") + tuple(("store", kind) for kind in LAND_KINDS)),
    "6e": Code(sources=True, python=("bake.edge_land.transform_edge_land",), godot=("bake/steps/edge_land.gd",), files=(GODOT_RUN,), entry="bake.edge_land.transform_edge_land",
               reads=tuple(("5", name) for name in LAND_FILES) + GODOT_PEOPLE_ROOMS_STAIRS + tuple(("store", kind) for kind in ("edge", "door", "exit_door", "side_row", "frame", "world_moved", "model", "edge_land", "edge_table", "land_cells.land", "side_bank.land")),
               writes=("edges_land.json.gz",) + tuple(("store", kind) for kind in ("land_answer", "land_asked", "edge_land.code"))),
    "6c": Code(python=("bake.cave_shell.shell_members",), entry="bake.cave_shell.shell_members",
               reads=(("6e", "edges_land.json.gz"),), writes=("shell_rooms.json",)),
    "6w": Code(godot=WAYS + ("bake/steps/ledge_input.gd", "bake/ground/ground_ledges.gd", "bake/ground/ground_ways.gd"), files=(GODOT_RUN,),
               reads=(("5", "*"), ("6e", "edges_land.json.gz"), ("6c", "shell_rooms.json"), ("2p", "people.json"), ("2p", "people.var")),
               writes=(WAYS_RECORDS, "ledges.json")),
    "7": Code(sources=True, python=("world_bake",), entry="world_bake",
              reads=BAKE_READS + (("5", "runs"), ("5", "keep"), ("6e", "edges_land.json.gz"), ("6c", "shell_rooms.json"), ("6w", "ledges.json"), ("6w", WAYS_RECORDS))
              + tuple(("store", kind) for kind in ("layout_room",) + tuple("planes.land." + part for part in PLANES_KINDS)),
              writes=WORLD_FILES + tuple(("store", kind) for kind in WORLD_KINDS)),
    "8s": Code(godot=WAYS, files=(GODOT_RUN,),
               reads=(("7", "*"), ("6c", "shell_rooms.json"), ("6e", "edges_land.json.gz"), ("2p", "people.json"), ("2p", "people.var")),
               writes=("ways_seated.json.gz",)),
    "8r": Code(python=("bake.ways.way_records",), entry="bake.ways.way_records",
               reads=(("7", "*"), ("8s", "ways_seated.json.gz")), writes=(WAYS_RECORDS, "ways.var")),
    "8": Code(sources=True, python=("bake.layout.transform_layout",), godot=FOUND, files=(GODOT_RUN,), entry="bake.layout.transform_layout",
              reads=(("7", "*"), ("8r", WAYS_RECORDS), ("8r", "ways.var")) + GODOT_PEOPLE_ROOMS_STAIRS,
              writes=("found_land.json", "overlay.var") + tuple(("store", kind) for kind in LAYOUT_KINDS)),
    "8o": Code(
        python=("bake.ground_owners.ground_owners",),
        entry="bake.ground_owners.ground_owners",
        reads=(("7", "edges.json.gz"), ("7", "frame_land.bin"), ("7", "heights.json"), ("7", "surface_mask.bin"),
               ("7", "world.json"), ("store", "baked_layout"), ("store", "baked_ground"), ("store", "baked_room"),
               ("store", "baked_space")),
        writes=("ground_owners.json.gz",),
    ),
    "8i": Code(sources=True, data=("data/vocab/", "data/world/map_lineage.json", "data/world/terrain_facts_hand.json"), rows=("land_inputs",), entry="bake.land_inputs.land_inputs",
               reads=GROUND_READS + tuple(("store", kind) for kind in LAYOUT_KINDS),
               writes=("land_inputs.bin",) + tuple(("store", "land_inputs." + part) for part in TILE_PARTS)),
    "8x": Code(data=("data/vocab/", "data/world/map_lineage.json"), python=("bake.layout.transform_layout",), entry="bake.layout.transform_layout",
               reads=tuple(("store", kind) for kind in LAYOUT_KINDS),
               writes=("layout.var", "room_rows.bin", ("store", "baked_export"))),
    "8f": Code(rows=("far_levels", "far_packed"), files=(GODOT_RUN,), entry="bake.far.far_levels",
               reads=GROUND_READS + FAR_READS + tuple(("store", kind) for kind in LAYOUT_KINDS + ("land_inputs.tile",)),
               writes=tuple("far_levels.%d.bin" % part for part in range(4)) + tuple(("store", prefix + part) for prefix in ("far_levels.", "far_packed.") for part in TILE_PARTS)
               + (("store", "far_levels." + "drawn_by"),)),
    "8t": Code(rows=("room_tiles",), files=(GODOT_RUN,), entry="bake.room_tiles.step",
               reads=tuple(read for read in RELEASE_FILES if read[0] != "8t"), writes=("room_tiles.bin",)),
    "9": Code(python=("bake.bake_inputs",), files=("bake/shared/manifest.py",), entry="bake.bake_inputs", all_code=True,
              reads=RELEASE_FILES, writes=("manifest.json",)),
    "10": Code(data=("data/count_bands.json", "data/world/mouths_hand.json"), python=("bake.tools.verify",), files=("tools/store_check.py", "bake/shared/manifest.py"), entry="bake.tools.verify",
               reads=RELEASE_FILES + (("9", "*"),) + tuple(("store", kind) for kind in LAYOUT_KINDS + ("baked_export", "far_packed.tile")),
               writes=("verified.json",) + tuple(("store", kind) for kind in ("verify.code", "verify.sheet.code", "verify.sheet.window", "verify_verdict"))),
    "11": Code(python=("bake.place",), always="writes data/world, outside the release", reads=RELEASE_FILES + (("9", "*"), ("10", "verified.json"))),
    "12": Code(files=("tools/store.sh",), always="pushes to the store, outside the release"),
}


def command(tier, map, out, *, arda=None, settle=None, census=None, edges=None, readings=None, ledges=None,
            label=None, snapshot_run=None, workers=None, dump=None, from_stage=None,
            ways=None, people=None, front_stairs=None, edge_land=None, shell_rooms=None, keep=None,
            pandora_match=None, facts=None, relief=None):
    """The argv of one world_bake.py run of `tier` (module doc) into `out`. Paths are written as given; the flags a tier
    does not take are ignored (`workers` and `dump` are the baseline's). `keep`: the release stages' kept states, stage 1's out/ folder it
    writes them into, stage 2's in/ folder it reads them from."""
    if tier not in TIERS:
        raise ValueError("no tier %s: %s" % (tier, ", ".join(TIERS)))
    missing = [name for name, given in (("edges", edges), ("front_stairs", front_stairs), ("people", people), ("readings", readings),
                                        ("pandora_match", pandora_match), ("facts", facts), ("relief", relief)) if not given]
    if missing:
        raise ValueError("tier %s: no %s (the steps' files the bake reads; no default)" % (tier, ", ".join(missing)))
    release = tier.startswith("release")
    argv = [PYTHON, WORLD_BAKE, "--map", map, "--edges", edges, "--front-stairs", front_stairs, "--people", people,
            "--pandora-match", pandora_match, "--facts", facts, "--relief", relief]
    if tier.startswith("baseline"):
        argv += ["--arda", arda, "--settle", settle, "--census", census, "--readings", readings, "--surface-workers", str(workers)]
        argv += (["--surface", "quick", "--story-passes", "1", "--planes-faces", "off", "--surface-dump", dump] if tier == "baseline-fast"
                 else ["--surface", "release", "--story-passes", STORY_PASSES, "--planes-faces=all"])
        return argv + ["--out", out]
    argv += ["--settle", settle, "--census", census, "--story-passes", STORY_PASSES]
    if tier == "quick":
        argv += ["--arda", arda, "--surface", "quick", "--planes-faces=all"]
        return argv + ["--readings", readings, "--out", out]
    argv += ["--planes-faces=all", "--arda", arda, "--readings", readings]
    if not keep:
        raise ValueError("tier %s: no keep (stage 1 keeps its states in its out/, stage 2 reads them from its in/)" % tier)
    argv += ["--tile-pieces", "land" if tier == "release-land" else "world"]
    if tier == "release-land":
        return argv + ["--keep", keep, "--lean-land", "--snapshots", "--snapshot-label", label or "release-land", "--out", out]
    argv += ["--kept", keep]
    argv += ["--ledges", ledges]
    argv += ["--ways", ways] if ways else []
    argv += ["--shell-rooms", shell_rooms] if shell_rooms else []
    argv += ["--edge-land", edge_land] if edge_land else []
    if out:
        argv += ["--out", out]
    return argv + ["--from-stage", from_stage or "fine_field", "--snapshot-run", snapshot_run]


def step_file(work, tag, name):
    return os.path.join(work, tag, "out", name)


def people_file(work):
    return step_file(work, "2p", "people.json")


def step_in(work, tag, name):
    return os.path.join(work, tag, "in", name)


def stamps(map, work):
    """The steps that make the knowledge layer's map-bound files from this commit's sources, before every step that reads them:
    [(tag, title, argv)]. Each writes its own `work`/<tag>/out/ and reads the match from its in/."""
    match = [PYTHON, "-m", "bake.inputs.pandora_match", "--all", "--map=%s" % map, "--out=%s" % step_file(work, "1m", "pandora_match.json")]
    facts = [PYTHON, "-m", "bake.facts.terrain_facts", "--all", "--map=%s" % map,
             "--match=%s" % step_in(work, "1t", "pandora_match.json"), "--out=%s" % step_file(work, "1t", "terrain_facts.json")]
    relief = [PYTHON, "tools/relief_read.py", "--restamp", "--map=%s" % map, "--match=%s" % step_in(work, "1r", "pandora_match.json"),
              "--out=%s" % step_file(work, "1r", "relief.json")]
    return [("1m", "the Pandora match of this map (bake/inputs/pandora_match.py)", match),
            ("1t", "terrain facts of this map and match (bake/facts/terrain_facts.py)", facts),
            ("1r", "the relief reading stamped with this map (tools/relief_read.py --restamp)", relief)]


def inputs(map, work):
    """The steps that make the bake's inputs, in order: [(tag, name, argv)], the tag RELEASE_STEPS's, in the release's work folder `work`. Steps 2, 2p and 3
    write only into their own `work`/<tag>/out/ and steps 3l and 4 read the people from their `work`/<tag>/in/ (the step folder rule). The readings' facts (bake/facts/transform_facts.py on the piece store, ADR 0256), the people of every room
    (bake/people/transform_people.py on the piece store, the rules bake/inputs/folk.py build_people(), O1 place.people: from stage 0-2 inputs only,
    BEFORE any Godot step, so the edge bake reads it and never decides it; Fable's order 2026-12-03), then the story-off Godot pass: `found.gd bake-input` lays the map out once and writes
    the settle input and the rect census (4/out/settle_input.json, 4/out/census_storyoff.json; BakeFacts) beside the bake's own list
    (4/out/bake_input.json, not read: found.json's `bake` is). One Godot start where there were two (bake_facts.gd, arrow_census.gd).
    It is its own start, not part of the found pass 1: that pass runs on the last bake's story, these facts must not (the story off)."""
    facts = [PYTHON, "-m", "bake.facts.transform_facts", "--map=%s" % map, "--out=%s" % step_file(work, "2", "reading_facts.json")]
    godot = [
        "./run.sh", "--headless", "--no-header", "--script", "tools/found.gd", "--", "--map=%s" % map, "bake-input",
        "--out=%s" % step_file(work, "4", "bake_input.json"), "--facts=%s" % step_file(work, "4", "settle_input.json"),
        "--census=%s" % step_file(work, "4", "census_storyoff.json"), "--people=%s" % step_in(work, "4", "people.json")]
    edges = [PYTHON, "-m", "bake.edges.transform_edges", "--map=%s" % map, "--out=%s" % step_file(work, "3", "edges.json.gz")]
    people = [PYTHON, "-m", "bake.people.transform_people", "--map=%s" % map, "--out=%s" % people_file(work)]
    layout_rooms = [PYTHON, "-m", "bake.layout_rooms.transform_layout_rooms", "--map=%s" % map, "--people=%s" % step_in(work, "3l", "people.json"),
                    "--front-stairs=%s" % step_file(work, "3l", "front_stairs.json")]
    rooms = [PYTHON, "-m", "bake.rooms.transform_rooms", "--map=%s" % map, "--out=%s" % step_file(work, "3r", "rooms.json.gz")]
    return [("2", "reading facts", facts), ("2p", "people: who built each room (bake/inputs/folk.py)", people),
            ("3l", "rooms layout: the layout the room facts read (bake/layout_rooms/transform_layout_rooms.py)", layout_rooms),
            ("3", "edges: every side one edge with its kind", edges),
            ("3r", "rooms: every room's facts (bake/rooms/transform_rooms.py)", rooms),
            ("4", "bake facts: settle input and census (story off)", godot)]


def ledges(map, land, out, edges):
    return ["env", "MUME_WORLD_FINE=%s" % land, "./run.sh", "--headless", "--script", "bake/steps/ledge_input.gd", "--", "--map=%s" % map, "--out=%s" % out,
            "--edges=%s" % edges]


def ways(map, land, out, shell, edges, people=None, ledges=None):
    return ["env", "MUME_WORLD_FINE=%s" % land, "./run.sh", "--headless", "--script", "bake/steps/bake_ways.gd", "--", "--map=%s" % map, "--out=%s" % out,
            "--shell-rooms=%s" % shell, "--edges=%s" % edges] + (["--people=%s" % people] if people else []) + (["--ledges=%s" % ledges] if ledges else [])


def seat(map, world, out, shell, edges, people=None):
    return ["env", "MUME_WORLD_FINE=%s" % world, "./run.sh", "--headless", "--script", "bake/steps/bake_ways.gd", "--", "--map=%s" % map, "--out=%s" % out,
            "--shell-rooms=%s" % shell, "--edges=%s" % edges, "--seat=ground"] + (["--people=%s" % people] if people else [])


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="what", required=True)
    one = sub.add_parser("command")
    one.add_argument("tier", choices=TIERS)
    for name in ("map", "out", "arda", "settle", "census", "edges", "readings", "ledges", "label", "snapshot-run", "workers", "dump",
                 "from-stage", "ways", "people", "front-stairs", "edge-land", "shell-rooms", "keep", "pandora-match", "facts", "relief"):
        one.add_argument("--" + name)
    two = sub.add_parser("inputs")
    for name in ("map", "work"):
        two.add_argument("--" + name)
    stamped = sub.add_parser("stamps")
    for name in ("map", "work"):
        stamped.add_argument("--" + name)
    three = sub.add_parser("ledges")
    for name in ("map", "land", "out", "edges"):
        three.add_argument("--" + name)
    four = sub.add_parser("ways")
    for name in ("map", "land", "out", "shell", "edges", "people", "ledges"):
        four.add_argument("--" + name)
    five = sub.add_parser("seat")
    for name in ("map", "world", "out", "shell", "edges", "people"):
        five.add_argument("--" + name)
    a = parser.parse_args(argv)
    if a.what == "command":
        lines = command(a.tier, a.map, a.out, arda=a.arda, settle=a.settle, census=a.census, edges=a.edges, readings=a.readings,
                        ledges=a.ledges, label=a.label, snapshot_run=a.snapshot_run, workers=a.workers, dump=a.dump,
                        from_stage=a.from_stage, ways=a.ways, front_stairs=a.front_stairs,
                        people=a.people, edge_land=a.edge_land, shell_rooms=a.shell_rooms, keep=a.keep,
                        pandora_match=a.pandora_match, facts=a.facts, relief=a.relief)
        print("\n".join(lines))
    elif a.what in ("inputs", "stamps"):
        for tag, name, line in (inputs if a.what == "inputs" else stamps)(a.map, a.work):
            print("%s\t%s\t%s" % (tag, name, " ".join(shlex.quote(word) for word in line)))
    elif a.what == "ways":
        print("\n".join(ways(a.map, a.land, a.out, a.shell, a.edges, a.people, a.ledges)))
    elif a.what == "seat":
        print("\n".join(seat(a.map, a.world, a.out, a.shell, a.edges, a.people)))
    else:
        print("\n".join(ledges(a.map, a.land, a.out, a.edges)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
