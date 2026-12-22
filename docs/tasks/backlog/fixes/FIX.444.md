---
id: "FIX.444"
kind: "fix"
status: "done"
priority: "P2"
area: "bake/paint"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.444 — Stated floors and stated water words are read by no bake stage (cobbles as dirt, a dry ford as a river)
## Goal and scope

Three user requests sit on readings the bake ignores. (1) Ost-in-Edhil's plaza streets are dirt under elven ruins: readings_materials 13308 states `floor: cobbles` but no stage reads `floor` (bake/surface_io.py defines cobbles 0.9; verdicts.ground is read by no stage: grass 6,934, rock 5,371, dirt 4,300, flagstones 759, boards 918, cobbles 258, planks 256, marble 76). Same gap: planks at 13144 (MAPEDIT.545 jetty). (2) MAPEDIT.548 (119632 "dried up ford") and 547 (13155 "sinks to the river bottom") have no readings_water / readings_ground row, so the river is drawn from terrain alone.
Fix: the path/plate paint takes the stated floor (cobbles 0.9, planks a deck, flagstones/marble); water rooms get reading rows (ford/dry, a floor at the bank) and the bake follows them. These are not map edits: MAPEDIT.536 and 545 are re-owned to P2.2, 547 and 548 to the readings worker then P2.2. Phase 1 of docs/current/plan-landscape-2026-11.md.

## Acceptance

- A room whose floor is stated paints that floor; 13308's streets are cobbles, 13144's jetty planks.
- 119632 reads as a dry ford, 13155 has a floor at the bank, with reading rows as the source (no hand edit).

## Validation

Stage test on made-up rooms with a stated floor; pictures of 13308, 13144, 119632 after the next bake.

## Decisions and evidence

Source: storage-notes/reviews/fable-bugs-mapedits-bake-2026-11-11.md findings 8-9; fable-reading-v2-application R6. Later the `floor` field of the lc-2 row (FEAT.225) replaces the readings_materials fallback. Phase: 1 (water rows by the coordinator, paint by P2.2).

## Handoff / resume

Updated: 2026-11-11 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: P2.2 paint reads readings_materials floor; coordinator writes the water rows (tools/readings_water, prompts in indemma-knowledge)
Blockers / unverified: the exact kinds readings_water supports are unchecked

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): MAPEDIT.547 (13155 "sinks to the river bottom") is no longer a sink: FIX.497/509 hold its walked bed at wading depth (0.70 under the sheet on the last bake), staged shots. What stays here for 547 and 548 is the dry look: a SHALLOW room has one channel width and depth (bake/planes_faces.py CHANNEL), so 119632 "Dried-up Ford" is wet over 50 of 64 points; the water rows (ford/dry, a trickle) are still to do.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: record tail: MAPEDIT.547 no longer a sink (12-01); cobbles/planks floor part unverified
