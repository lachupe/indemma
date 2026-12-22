---
id: "PERF.59"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "5f8b7e664fb4 2026-12-10"
closed: "2026-12-16"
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
tools/tiers.py --check refuses any other `# world:` line) and one loader for such tests, tests/readonly_world.gd
(ReadonlyWorld.laid(): the shipped layers laid out by the bake's pipeline and committed), which holds the world for the process
and gives the same LayoutResult to the next such test of the same Godot. Guards: a write to the held overlay's tables
(set_room_entry(), set_space_entry()) or to the held catalogue's is a SCRIPT ERROR at once (read-only tables); the base compares
the held world's fingerprint at the end of every such test (a moved room, space or height, a relayout), fails that test and
drops the world where it changed. A test without the header lets the held world go; tests/run_all.sh runs the read-only map tests
of a run in one list (shared-map-world.txt): one Godot and one world for all of them. Twelve tests carry the header: cave_mouths, entrance_models, lid_height_map, place_fronts
(parked on main), elven_lids_map, front_stairs, feature_dressing, readings_places, ways_climb, instance_floors,
instance_hand_floors, way_kit_places. No file of the game or the bake is changed: the branch needs no bake.
Validation: world_readonly_smoke (the contract: the second load is the first's object, the three SCRIPT ERRORs, the fingerprint
check after a change and after a relayout, a test without the header) passes, 15 checks. The twelve in one shared Godot,
2026-12-09: the first lays out in about 73 s, each one after it takes 1-3 s on the held world; a runner restarted past the
memory cap lays out once more. place_fronts and readings_places fail checks that were red on that night's tree before this
branch, and elven_lids_map fails the same check ("4 are not") alone in a Godot of its own. No map tier run before and after
(the user, 2026-12-09: "Just implement che mechanics, we will noticed the different. No map tier tests before and after, no
measureing.").
Next action: none for the layout class. The app class (101 tests through the explorer's begin_load and BakedMapLoad) shares
nothing yet: the explorer writes to the catalogue and overlay it is given, so it needs a held product of its own, and PERF.81's
read is most of what such a test costs.
Blockers / unverified: the saving on a whole map tier is not measured.

## Outcome 2026-12-09

The record's premise moved under it: since ADR 0266 the game loads a baked layout and lays nothing out, so the "place..edges"
stages of the acceptance are the bake pipeline's, run only by the tests that call LayoutPipeline.load() themselves (32, of them
18 pooled map tests). The held product is theirs and lives with the tests (tests/readonly_world.gd), not in the pipeline: a
change to bake/layout or src/shared/map makes every bake stage stale, and this is a rule of the tests. A relayout of the held
world is found at the end of the test that did it, not as an error at its line. The layout and the catalogue fill tables of
their own as they are read (67 `of(catalogue)` holders), so they cannot be read-only all through.

### Closed 2026-12-16
The user, 2026-12-16: "Close all perf tickets, no images really possible." Landed and waiting for verification; closed on that word.
