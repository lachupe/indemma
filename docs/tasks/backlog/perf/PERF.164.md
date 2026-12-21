---
id: "PERF.164"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.164 — Map tests that still load a world of their own or draw it all
## Goal and scope

Request: the user, 2026-12-21: "Review all tests in the project ... How to save time? ... Optimize, retire, find uncovered places". Left over by that review.
Outcome: the remaining tests that load or draw the whole real map only to judge a rule get a made-up map, the shared read-only world or a bake check. What must stay on the real map is named with its reason.
Depends on: branch tools/test-review-1221 (`tests/small_world.gd`, the shared world of `# world: readonly`, `data/verify_bands.json`).
Constraints: ADR 0021 (rules, not map state), ADR 0037 (outdated tests go), ADR 0436 (fixed lists).

Fact and owner: none new

## Acceptance

Each line is done, or has its reason written here:

- `drawn_ground_smoke` (68 s): the shared world instead of a world of its own.
- `found_fresh_smoke`: about 70 s go into `LayoutFacts.fill`, which its answer does not appear to need. Prove that, then drop it.
- Two rooms joined by a slope meet at their side on the shipped land: a check at step 7y. Until then `elevation_frames_smoke` and `test_cave_shell.py` hold it on made-up rooms.
- `test_house_walls_baked` (22-35 s): split `tools/house_census.py` so the test asks only for the walls.
- Summed test seconds before and after stand in the handoff.

## Validation

The changed tests by name, each with a planted fault that turns it red, then the hand-over gate once.

## Decisions and evidence

The user, 2026-12-21: "Dont just file dropping tests, just drop them". So the branch itself dropped `room_tiles_map_smoke`, `ship_moorings_smoke`, `sloping_runs_smoke`, `water_flume_smoke` and the `@quick` variants, and `feature_dressing_smoke` chooses its rooms; this ticket holds only what makes tests cheaper.
Stay on the real map: `exit_teardown_smoke`, `console_lines_smoke`, `notables_smoke`, and the map halves of `travel_zoom_smoke` and `body_scale_smoke`; their rule is about the real world or its size.
A kept cache of made-up bakes was considered and left out: little gain, and a stale entry would answer wrongly.
Measurements: storage/test-review-1221/work/small-world.md.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing yet
Validation: none
Next action: the user or the coordinator orders it; no worker is started from the review
Blockers / unverified: none
