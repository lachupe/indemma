---
id: "PERF.59"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.59 — Read-only map tests share one loaded world (a world product held for the process)
## Goal and scope

One loaded world per shared Godot for tests that only read it. A test header `# world: readonly` declares that it neither re-lays, commits an edit nor mutates the catalogue, overlay or layout; the process holds the LayoutResult of its first load read-only (the guard the parsed map already has) and the loader returns it to the next such test instead of running place..edges again. Owned paths: src/shared/map/layout_pipeline.gd (the held product), tests/test_support.gd, tests/shared_runner.gd, tests/tiers.txt.

Report: [map-tier memory and sharing](../../../perf/map-tier-memory-and-sharing-2026-12-06.md). Goal 4 (tests in a minute); the user, 2026-12-06: "a) godot reused during map tier tests b) find out why godot needs 11 Gb for godot tests during map tier tests".

Fact and owner: none new (when and where a test runs, not what a room is).

## Acceptance

- A second `world: readonly` test in one Godot shows no place..edges stage in its startup.jsonl and holds the first's LayoutResult object.
- A readonly test that mutates fails at once (SCRIPT ERROR), not the next test.
- Map tier summed Godot minutes fall by the loads not repeated (~28 of 136 estimated).

## Validation

A contract test with two readonly tests in one runner; a map tier run before and after; quick gate.

## Decisions and evidence

Depends on PERF.57 (its number first). The app tests' loader thread and the commit() step mutate the catalogue's layout, so only tests with no re-lay and no commit of their own qualify at first (the layout-only class, ~25-35 tests); the app class needs the explorer to take a held product, a larger change to price after the first.

## Handoff / resume

Updated: 2026-12-09
Commit: branch perf/58-59-map-tests
Implemented: the header `# world: readonly` on a test's second line (tests/test_support.gd sets INDEMMA_SHARE_WORLD from it;
tools/tiers.py --check refuses any other `# world:` line); LayoutPipeline (bake/layout) holds the committed LayoutResult of
such a test and load() with the same map, layers, bake folder and options returns it; one loader for those tests,
tests/readonly_world.gd. Guards: relayout() of the held world, MapOverlay.set_room_entry() / set_space_entry() on its overlay and
a write to its catalogue's tables are SCRIPT ERRORs at once; the base compares the held world's fingerprint at the end of every
such test, fails that test and drops the world where it changed. A test without the header lets the held world go;
tests/run_all.sh puts the read-only tests first in each shared map list. Twelve tests carry the header: cave_mouths,
entrance_models, lid_height_map, place_fronts, elven_lids_map, front_stairs, feature_dressing, readings_places, ways_climb,
instance_floors, instance_hand_floors, way_kit_places.
Validation: world_readonly_smoke (the contract: the second load is the first's object, the three SCRIPT ERRORs, the fingerprint
check, a test without the header) passes, 14 checks. The twelve in one shared Godot, 2026-12-09: the first lays out in 73 s,
each one after it takes 1-3 s on the held world; a runner restarted past the memory cap lays out once more (entrance_models, 74 s).
Nine pass; place_fronts and readings_places fail checks that were red on that night's tree before this branch, and
elven_lids_map fails the same check ("4 are not") alone in a Godot of its own. No map tier run before and after (the user,
2026-12-09: "Just implement che mechanics, we will noticed the different. No map tier tests before and after, no measureing.").
Next action: none for the layout class. The app class (101 tests through the explorer's begin_load and BakedMapLoad) shares
nothing yet: the explorer writes to the catalogue and overlay it is given, so it needs a held product of its own (PERF.81's
read first, it is most of what such a test costs).
Blockers / unverified: the saving on a whole map tier is not measured.

## Outcome 2026-12-09

The record's premise moved under it: since ADR 0266 the game loads a baked layout and lays nothing out, so the "place..edges"
stages of the acceptance are the bake pipeline's, run only by the tests that call LayoutPipeline.load() themselves (32, of them
18 pooled map tests). The held product is theirs. The owned path src/shared/map/layout_pipeline.gd is bake/layout/layout_pipeline.gd.
A held world is guarded by errors on the three ways a test changes one and by the fingerprint at the test's end, not by read-only
containers all through: the layout and the catalogue fill their own tables as they are read (67 `of(catalogue)` holders).
