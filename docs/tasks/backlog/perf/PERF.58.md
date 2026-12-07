---
id: "PERF.58"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.58 — Tests that re-lay the layout free the old one and give memory back (found_equivalence, ground_model, adopt_overlay, layout_pipeline)
## Goal and scope

The map tests that re-lay the layout or hold several worlds free the old layout before the next re-lay, give the heap back (malloc_trim through the engine call PERF.2 adds, or a smaller map for the repeats), and drop out of the `own` list when their peak is under the group cap. Targets (arch peaks): ground_model_smoke 11.3 GB (9 re-lays, two layouts alive each), found_equivalence_smoke 12 GB, adopt_overlay_smoke 14.9, layout_pipeline_smoke 8.9, local_spaces_smoke 9.8 (12 apps), map_smoke 10.4 (2 loads), instance_cache_smoke 9.5.

Report: [map-tier memory and sharing](../../../perf/map-tier-memory-and-sharing-2026-12-06.md). Goal 4 (tests in a minute); the user, 2026-12-06: "a) godot reused during map tier tests b) find out why godot needs 11 Gb for godot tests during map tier tests".

Fact and owner: none new (when and where a test runs, not what a room is).

## Acceptance

- Each named test's peak under 8 GB (ground_model: world 5.3 + sweeps 0.9 + one re-lay at a time).
- The same checks still run (369 in ground_model_smoke); no check weakened.

## Validation

Slot-log peak of each test before and after (tools/slot_peaks.py) and INDEMMA_MEM_LEDGER=1 on ground_model_smoke; the tests themselves; quick gate.

## Decisions and evidence

Arch ledger 2026-12-06 (ground_model_smoke): world 5.3 GB, sweeps +0.9 to 6.2, then re-lays 8.2, 9.5, 10.7 ... peak 11.3; objects swing 177k-255k; rss never falls. The malloc_trim cut is PERF.2's (native call), this ticket uses it per re-lay and frees the old layout first.

## Handoff / resume

Updated: 2026-12-06
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: after PERF.57's number and PERF.2's trim call
Blockers / unverified: the coordinator's go on the price (PERF.57 first)
