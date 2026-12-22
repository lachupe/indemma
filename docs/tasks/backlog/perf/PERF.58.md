---
id: "PERF.58"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
landed: "a8945f50a701 2026-12-10"
closed: "2026-12-16"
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

Updated: 2026-12-09
Commit: branch perf/58-59-map-tests
Implemented: layout_pipeline_smoke and found_equivalence_smoke hold one world at a time where the check allows (each comparison in
a function of its own, so its worlds are freed when it returns; found_equivalence guards the shipped load before the hand's
compare and drops the stored load before the guarded one). Every test Godot runs with glibc's MALLOC_MMAP_THRESHOLD_ fixed at
128 KB (tests/run_all.sh), so a freed world's large tables go back to the system instead of staying in the heap.
Validation: layout_pipeline_smoke run alone, 2026-12-09: the same 43 checks, the same three red (red on that night's tree before
this branch: the catalogue metas, the bridges, the reference's fingerprint); its slot-log peak 10363 MB before, 7651 MB after.
found_equivalence_smoke: no failed check up to its last load, then cut off at the 600 s limit (peak 9837 MB; 12048-12175 MB
on 2026-12-06): on that night's tree one LayoutPipeline.commit() takes about a minute and the test makes seven.
Next action: none here. ground_model_smoke, local_spaces_smoke and map_smoke load through the explorer; their memory is PERF.81's.
Blockers / unverified: found_equivalence_smoke's last check (the guarded placements) did not run to its end.

## Outcome 2026-12-09

Premises that moved: adopt_overlay_smoke is gone; found_equivalence_smoke and ground_model_smoke are nightly;
ground_model_smoke no longer re-lays (the game lays nothing out, ADR 0266). PERF.2's malloc_trim engine call is not in the tree
and GDScript cannot reach it, so the heap is given back by the allocator's own rule (the fixed threshold above) and by the
shared runner's restart past its memory cap. What takes a map test to 9-10 GB now is the game's read of the baked layout: PERF.81.

### Closed 2026-12-16
The user, 2026-12-16: "Close all perf tickets, no images really possible." Landed and waiting for verification; closed on that word.
