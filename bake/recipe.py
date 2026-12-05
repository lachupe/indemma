#!/usr/bin/env python3
"""The bake's recipes in one place (BAKE.7): the argv of every `world_bake.py` run the release, the baseline and the quick
world make, and the Godot input steps they run before it. bake/release.sh, bake/baseline.sh and
tools/height_quick_world.sh run what this returns (and `release.sh --dry-run` prints it), so a flag added to the shipped
recipe is added here once; docs/current/bake-pipeline.md points at `release.sh --dry-run`.

Tiers of command():
  release-land   the release's stage 1: the land before any notch (--snapshots, --surface-resume), into `out`; an incremental
                 release (FEAT.163) runs it --from-stage S on the kept stage-1 run
  release-world  stage 2: the same inputs with the ledges, from stage 1's snapshot (--from-stage fine_field), or an incremental
                 release's --from-stage S on the kept stage-2 run
  baseline-fast  bake/baseline.sh fast: --surface quick, one story pass, no planes/faces stage
  baseline-full  baseline.sh full: the release's settings in ONE stage (no --ledges: the baseline's reference was made so;
                 the shipped two-stage recipe is release-land + release-world, which no check runs yet)
  quick          tools/height_quick_world.sh: the release's settings with --surface quick

From a shell, one argument per line (read with `mapfile -t`), and the input steps one shell-quoted command per line:
  python3 bake/recipe.py command TIER --map MAP --out OUT [--arda A] [--settle S] [--census C] [--readings R]
                               [--resume DIR] [--ledges L] [--snapshots] [--label NAME] [--snapshot-run RUN] [--from-stage S]
                               [--workers N] [--dump FILE]
  python3 bake/recipe.py inputs --map MAP --work DIR [--facts-out FILE]      (the people step writes DIR/people.json: people_file(); both steps on the piece store, ADR 0256)
  python3 bake/recipe.py ledges --map MAP --land DIR --out FILE
"""
import argparse
import os
import shlex
import sys

PYTHON = "python3"
WORLD_BAKE = "tools/world_bake.py"
TIERS = ("release-land", "release-world", "baseline-fast", "baseline-full", "quick")
# The release's settings, shared by every tier but the fast baseline.
STORY_PASSES = "3"
STORY_OFF = {"INDEMMA_HEIGHTS": "off"}


def command(tier, map, out, *, arda=None, settle=None, census=None, edges=None, readings=None, resume=None, ledges=None,
            snapshots=False, label=None, snapshot_run=None, workers=None, dump=None, from_stage=None, tiles=None, tiles_from=None, incremental_from=None,
            planes=None, planes_from=None, planes_of=None, touched=None, reach=None, ways=None, world=None, people=None, tile_pieces=None):
    """The argv of one world_bake.py run of `tier` (module doc) into `out`. Paths are written as given; the flags a tier
    does not take are ignored (`workers` and `dump` are the baseline's, `resume` the release's). `world` (release-land): the folder stage 2 bakes
    into, whose desolation record stage 1 reads too (--desolation-of), so that both stages plan one land before the notch."""
    if tier not in TIERS:
        raise ValueError("no tier %s: %s" % (tier, ", ".join(TIERS)))
    release = tier.startswith("release")
    argv = [PYTHON, WORLD_BAKE, "--map", map]
    if tier.startswith("baseline"):
        # the baseline's order of flags (bake/baseline.sh before BAKE.7): the arda, the frozen inputs, a pinned worker count
        argv += ["--arda", arda, "--settle", settle, "--census", census, "--readings", readings, "--surface-workers", str(workers)]
        argv += (["--surface", "quick", "--story-passes", "1", "--planes-faces", "off", "--surface-dump", dump] if tier == "baseline-fast"
                 else ["--surface", "release", "--story-passes", STORY_PASSES, "--planes-faces=all"])
        return argv + ["--out", out]
    argv += ["--settle", settle, "--census", census, "--story-passes", STORY_PASSES]
    argv += ["--edges", edges] if edges else []
    argv += ["--people", people] if people else []     # O1: the people step's record (bake/folk.py), held and shipped as data/world/people.json
    if tier == "quick":
        argv += ["--arda", arda, "--surface", "quick", "--planes-faces=all"]
        return argv + (["--readings", readings] if readings else []) + ["--out", out]
    argv += ["--planes-faces=all", "--arda", arda]
    if readings:
        argv += ["--readings", readings]
    if resume:
        argv += ["--surface-resume", resume]
    # FEAT.163 step 3: the planes tiles' outcomes kept (and, after a hand height edit alone, replayed where the touched area is not)
    argv += ["--planes-tiles", planes] if planes else []
    argv += ["--planes-tiles-from", planes_from] if planes_from else []
    argv += ["--planes-tiles-of", planes_of] if planes_of else []
    argv += ["--touched", touched] if touched else []
    argv += ["--tile-pieces", tile_pieces] if tile_pieces else []     # FEAT.517: the planes and paint tiles as pieces (bake/tile_pieces.py)
    if tier == "release-land":
        # ... and the surface's tiles (read back where the edit touches nothing; the surface writes the touched area, --touched)
        argv += ["--surface-tiles", tiles] if tiles else []
        argv += ["--surface-tiles-from", tiles_from, "--incremental-from", incremental_from] if tiles_from and incremental_from else []
        argv += ["--touched-reach", reach] if reach and tiles_from and incremental_from else []
        # FEAT.223 J3: no paint and no side pieces in stage 1; stage 2 (release-world) makes them on the world it ships
        argv += ["--desolation-of", world] if world else []
        argv += ["--lean-land", "--snapshots", "--snapshot-label", label or "release-land", "--out", out]
        return argv + (["--from-stage", from_stage, "--snapshot-run", snapshot_run] if from_stage else [])
    if snapshots:
        argv += ["--snapshots", "--snapshot-label", label or "release-world"]
    argv += ["--ledges", ledges]
    argv += ["--ways", ways] if ways else []      # FIX.795: the way records planned on stage 1's land (bake/steps/bake_ways.gd)
    if out:
        argv += ["--out", out]
    return argv + ["--from-stage", from_stage or "fine_field", "--snapshot-run", snapshot_run]


def people_file(work):
    """Where the people step writes its record in the release's scratch folder `work` (the world bake ships it as data/world/people.json)."""
    return os.path.join(work, "people.json")


def inputs(map, work, facts_out=None):
    """The steps that make the bake's inputs, in order: [(name, argv)]. The readings' facts (into `facts_out`; its default,
    data/world/reading_facts.json, when None; tools/transform_facts.py on the piece store, ADR 0256), the people of every room
    (bake/transform_people.py on the piece store, the rules bake/folk.py build_people(), O1 place.people: from stage 0-2 inputs only,
    BEFORE any Godot step, so the edge bake reads it and never decides it; Fable's order 2026-12-03), then the story-off Godot pass: `found.gd bake-input` lays the map out once and writes
    the settle input and the rect census (`work`/settle_input.json, `work`/census_storyoff.json; BakeFacts) beside the bake's own list
    (`work`/bake_input.json, not read: found.json's `bake` is). One Godot start where there were two (bake_facts.gd, arrow_census.gd).
    It is its own start, not part of the found pass 1: that pass runs on the last bake's story, these facts must not (the story off)."""
    facts = [PYTHON, "tools/transform_facts.py", "--map=%s" % map]
    if facts_out:
        facts.append("--out=%s" % facts_out)
    godot = ["env"] + ["%s=%s" % pair for pair in STORY_OFF.items()] + [
        "./run.sh", "--headless", "--no-header", "--script", "tools/found.gd", "--", "--map=%s" % map, "bake-input",
        "--out=%s" % os.path.join(work, "bake_input.json"), "--facts=%s" % os.path.join(work, "settle_input.json"),
        "--census=%s" % os.path.join(work, "census_storyoff.json"), "--people=%s" % people_file(work)]
    # the edge table (borders P1.1, FEAT.67): no land bytes, the coarse bodies of the land stage read it (--edges). Both Godot steps read
    # the builders of a room from the people step's record (PlacePeople, `--people`: O1 slice 2), never a culture of their own.
    edges = ["tools/edges_bake.sh", "--map=%s" % map, "--out=%s" % os.path.join(work, "edges.json.gz"), "--people=%s" % people_file(work)]
    people = [PYTHON, "-m", "bake.transform_people", "--map=%s" % map, "--out=%s" % people_file(work)]
    return [("reading facts", facts), ("people: who built each room (bake/folk.py)", people),
            ("bake facts: settle input and census (story off)", godot), ("edges: every side one edge with its kind", edges)]


def ledges(map, land, out):
    """The ledges' courses planned on stage 1's land."""
    return ["env", "MUME_WORLD_FINE=%s" % land, "./run.sh", "--headless", "--script", "bake/steps/ledge_input.gd", "--", "--map=%s" % map, "--out=%s" % out]


def ways(map, land, out, shell, edges, people=None):
    """The way records planned on stage 1's land (FIX.795: bake/steps/bake_ways.gd), the cave shell's rooms as `shell` names them; the ways
    through a side (FIX.794, the "sides" section) of this bake's edge table `edges`; a door's folk from the people step's record `people`
    (PlacePeople's --people, O1)."""
    return ["env", "MUME_WORLD_FINE=%s" % land, "./run.sh", "--headless", "--script", "bake/steps/bake_ways.gd", "--", "--map=%s" % map, "--out=%s" % out,
            "--shell-rooms=%s" % shell, "--edges=%s" % edges] + (["--people=%s" % people] if people else [])


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = parser.add_subparsers(dest="what", required=True)
    one = sub.add_parser("command")
    one.add_argument("tier", choices=TIERS)
    for name in ("map", "out", "arda", "settle", "census", "edges", "readings", "resume", "ledges", "label", "snapshot-run", "workers", "dump",
                 "from-stage", "tiles", "tiles-from", "incremental-from", "planes", "planes-from", "planes-of", "touched", "reach", "ways", "world", "people", "tile-pieces"):
        one.add_argument("--" + name)
    one.add_argument("--snapshots", action="store_true")
    two = sub.add_parser("inputs")
    for name in ("map", "work", "facts-out"):
        two.add_argument("--" + name)
    three = sub.add_parser("ledges")
    for name in ("map", "land", "out"):
        three.add_argument("--" + name)
    four = sub.add_parser("ways")
    for name in ("map", "land", "out", "shell", "edges", "people"):
        four.add_argument("--" + name)
    a = parser.parse_args(argv)
    if a.what == "command":
        lines = command(a.tier, a.map, a.out, arda=a.arda, settle=a.settle, census=a.census, edges=a.edges, readings=a.readings, resume=a.resume,
                        ledges=a.ledges, snapshots=a.snapshots, label=a.label, snapshot_run=a.snapshot_run, workers=a.workers, dump=a.dump,
                        from_stage=a.from_stage, tiles=a.tiles, tiles_from=a.tiles_from, incremental_from=a.incremental_from,
                        planes=a.planes, planes_from=a.planes_from, planes_of=a.planes_of, touched=a.touched, reach=a.reach, ways=a.ways, world=a.world,
                        people=a.people, tile_pieces=a.tile_pieces)
        print("\n".join(lines))
    elif a.what == "inputs":
        for name, line in inputs(a.map, a.work, a.facts_out):
            print("%s\t%s" % (name, " ".join(shlex.quote(word) for word in line)))
    elif a.what == "ways":
        print("\n".join(ways(a.map, a.land, a.out, a.shell, a.edges, a.people)))
    else:
        print("\n".join(ledges(a.map, a.land, a.out)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
