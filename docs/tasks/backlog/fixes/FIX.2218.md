---
id: "FIX.2218"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Inspect the roof visibility path on entering Observatory from Stairway and verify no GPU readback"}
topic_plan: "self"
fast_check: "elven_lids_map_smoke"
deep_check: "Inspect capture log on 8050 to 8058"
implementers: ["01a2b484-7cd8-7d62-942e-dcd483625d8a", "House kit Rivendell"]
landed: "6b7495efe7fb 2026-12-29"
landed_work: "6b7495efe7fb"
review: {"reviewer": "roofreadfirst29 and roofreadfresh29", "model": "Codex", "day": "2026-12-29", "sha": "6b7495efe7fb", "verdict": "land", "check": ["elven_lids_map_smoke"], "remaining": "Check 8050 to 8058 on installed observatory walk for roof fade and no READBACK shown mesh. Earlier log could not distinguish individual sheets.", "source": "storage/topics/rv-outdoor-28/roof-first.md and roof-fresh.md. Identical reviewed patch per git range-diff 259ba8389f..47633329a3 acb377a72b..6b7495efe7.", "topic": {}, "recorded_by": "01a2b484-7cd8-7d62-942e-dcd483625d8a", "landed": "6b7495efe7fb 2026-12-29"}
stage: "live"
stage_note: "Missing to close: the rest of the work: Check 8050 to 8058 on installed observatory walk for roof fade and no READBACK shown mesh. Earlier log could not distinguish individual sheets. \u00b7 planned: scenario \u00b7 Inspect the roof visibility path on entering Observatory from Stairway and verify no GPU readback"
---

# FIX.2218 — Rivendell observatory capture triggers a mesh readback during roof visibility checks
## Goal and scope

Request: Identify the roof mesh whose CPU arrays are missing at the observatory. Keep its arrays through GpuReadback when the mesh is made.

## Decisions and evidence

Reproduced once with integration/elven-stairs-28 at 7e06bd631f on NB5. See storage/topics/elven-stairs-28/preview/run2/godot.log:1482, after the camera moved from Stairway 8050 to Observatory 8058. SightCone.Model.covers at sight_cone.gd:42 asks for the triangles of a roof piece in MapRoof.front_blocks at map_roof.gd:1593. The camera settled and all captures completed. No specific mesh identified yet.

## Acceptance

- Identify which roof piece has no CPU copy. Retain the arrays without disabling the warning.
- Confirm roof fading and view into the stair remain correct.

## Validation

Replay the transition in storage/topics/elven-stairs-28/shot.txt in the next relevant capture batch and check the log for READBACK shown mesh.

## Handoff / resume

Open. Distinct from the room stair meshes. Do not start a parallel capture.

### Budget checkpoint, 28 December 2026

Keep this out of the landing package at 259ba8389f. That tip passed and was handed to Bake independently. Local draft 47633329a3 on fix/rv-roof-readback-28 in mume3d-rv-roof-readback-28 retains the crown arrays for roofs that stay visible indoors. See storage/topics/elven-stairs-28/roofarrays.md. The precise sheet is unconfirmed. Only static diff checks done. Next review the retention predicate and regression test independently, then run elven_lids_map_smoke and verify the 8050 to 8058 transition and roof fade. Coordinate with the existing rv-observatory-walk28 job to avoid competing captures.

## Independent review 2026-12-29 · 6b7495efe7fb · roofreadfirst29 and roofreadfresh29

- reviewer: roofreadfirst29 and roofreadfresh29
- model: Codex
- day: 2026-12-29
- sha: 6b7495efe7fb
- verdict: land
- check: elven_lids_map_smoke
- remaining: Check 8050 to 8058 on installed observatory walk for roof fade and no READBACK shown mesh. Earlier log could not distinguish individual sheets.
- source: storage/topics/rv-outdoor-28/roof-first.md and roof-fresh.md. Identical reviewed patch per git range-diff 259ba8389f..47633329a3 acb377a72b..6b7495efe7.
- recorded_by: 01a2b484-7cd8-7d62-942e-dcd483625d8a
