---
id: "BAKE.216"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Step 7s rebuilds only affected groups on a fit-only code edit and still rebuilds all consumers of a changed shared rule."}
topic_plan: "self"
fast_check: "tests/test_building_fronts.py, tests/test_side_keys.py and tests/test_side_frames.py with a fit-only change and a shared rule change"
deep_check: "Replay the shore fix and compare all side and frame bytes, dependencies, changed views and elapsed time against a full rebuild."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance height reduction"]
landed: "d909554f3172 2026-12-27"
landed_work: "a8a058ddf1d4"
review: {"reviewer": "review216", "model": "gpt-6.3-astra", "day": "2026-12-26", "sha": "a8a058ddf1d4", "verdict": "land", "check": ["test_side_keys.py", "test_building_fronts.py", "test_side_frames.py"], "measured": "Shore retry fixture 2 to 0 rebuilt frames, elapsed 4.495 to 4.073 s. Shared edits still rebuilt both. All 33 non-code rows and histories matched.", "remaining": "Package full-world cold and fit-only retry comparisons, data dependencies, actual computed groups, timings and peak memory.", "source": "<storage>/topics/performance-laptop-1226/build345/review216.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "landed": "d909554f3172 2026-12-27"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.216 — Avoid rebuilding every side when only the terrain fit of a building front changes
## Goal and scope

The user asked “Go on, study 3, 4 and 5 in parallel” on 2026-12-26. Study 4 found a code dependency
that invalidated the entire side calculation during a retry. This proposal is separate from BAKE.113,
which covers local reassembly after a frame edit. Keep the existing code tracking rules (ADRs 0314,
0324 and 0460) and the existing owner of `side.what_stands` in `bake/side_pieces/side_compose.py`.

Test a small split inside the planes folder. Keep one owner for shared building front selection,
dimensions and rock-door decisions, used by both the terrain fitter and the side stage. Isolate
terrain fitting code from these shared rules. Check actual recorded callers and imported values,
including `mouth_land`, before choosing the split. Update imports and contracts as required.
Never ignore a file, weaken a code key or hide changed terrain or placement data.

## Acceptance

- A fit-only source change with identical side inputs leaves the side calculation reusable.
  If a placed front or its terrain actually changes, recompute its dependent sides and frames.
- Changes to shared rules, dimensions or tables continue to invalidate every relevant consumer.
  Preserve openings, gated and rock doors, wall choices, ordering, empty groups and packed bytes.
- Report actual tasks computed, reused and resumed separately from unchanged writes. Compare
  timings, memory, full files and per-key reads with clean builds. Include the first cold rebuild.

## Validation

Run tests/test_building_fronts.py, tests/test_side_keys.py and tests/test_side_frames.py with both
kinds of code edit. Replay the shore change and a genuine shared-rule change, then undo each.
Compare the same inputs and worker limits. Coordinate phase timing and local edits with BAKE.113.

## Decisions and evidence

The nb2256 retry from ee46219bc7 to 13ce3a38a3 changed only `bake/planes/building_fronts.py`
under bake. Its terrain-fit changes invalidated 11 recorded side calculations and views.
The retry recomputed 13,631 first-pass keys and 1,779 storeys in pools of 20.2 and 22.4 s.
Only 44 and 22 writes respectively differed. The saving depends on how many groups still need work.
The log's “read back” count comes from identical puts in `bake/shared/dirty.py`.
See `storage/topics/performance-laptop-1226/study345/` on Arch, especially readers.log,
fronts.log, retry-files and side/report.md. The source comparison is a screening test only.

## Handoff / resume

Study only. First reproduce which files each step actually records after a proposed split and
how many inputs still change. Keep the fix only if total retry time improves.

## Implementation and retry evidence, 2026-12-26

At d909554f31, 459 focused tests passed after asset setup. Step 7s now records front_rules.py separately from the terrain fitter. The sampled helper outputs matched across 75427 real edge rows (selection and rock classification, non-town boxes and a synthetic water-body check). On a two-frame shore-fit retry, first-pass sides reused both before and after the patch in the isolated call. Frame recomputes 2 to 0, packed outputs identical. Shared size change still recomputes both frames. Moving an existing footprint recomputes one of two sides and one of two frames, with matching cold results. Adding the first footprint to an empty synthetic world exposes a pre-existing off_building_rows zero-count difference on both versions, with the same shipped bytes. Arch storage/topics/performance-laptop-1226/build345/216.md indexes checks and omissions. Check real caller invalidation, cold and retry elapsed time, memory, full outputs and read sets in package.

## Independent review 2026-12-26 · d909554f3172 · review216

- reviewer: review216
- model: gpt-6.3-astra
- day: 2026-12-26
- sha: d909554f3172
- verdict: land
- check: test_side_keys.py, test_building_fronts.py, test_side_frames.py
- measured: Shore retry fixture 2 to 0 rebuilt frames, elapsed 4.495 to 4.073 s. Shared edits still rebuilt both. All 33 non-code rows and histories matched.
- remaining: Package full-world cold and fit-only retry comparisons, data dependencies, actual computed groups, timings and peak memory.
- source: <storage>/topics/performance-laptop-1226/build345/review216.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Independent review 2026-12-26 · a8a058ddf1d4 · review216

- reviewer: review216
- model: gpt-6.3-astra
- day: 2026-12-26
- sha: a8a058ddf1d4
- verdict: land
- check: test_side_keys.py, test_building_fronts.py, test_side_frames.py
- measured: Shore retry fixture 2 to 0 rebuilt frames, elapsed 4.495 to 4.073 s. Shared edits still rebuilt both. All 33 non-code rows and histories matched.
- remaining: Package full-world cold and fit-only retry comparisons, data dependencies, actual computed groups, timings and peak memory.
- source: <storage>/topics/performance-laptop-1226/build345/review216.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d

## Note 2026-12-27

Step 7s with everything redone: 139.9 s against 183.7 s the night before. A resumed pass took all 13603 first sides and 66 laid sides from the store: 98.0 s. Source: <storage>/packages/nb2-1226 (tonight's bake, landed afe17b05de) against <storage>/packages/nb2256 (the bake of 2026-12-26), same machine. Not a controlled comparison: other changes landed in between and the inputs differ. Still open: no fit-only code edit happened in this package, so the reuse this ticket is about has not been seen live.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
