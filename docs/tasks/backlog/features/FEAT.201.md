---
id: "FEAT.201"
kind: "feature"
status: "done"
priority: "P2"
area: "geometry/landmarks"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.201 — Palisade ring on a miniature's footprint: one palisade round a miniature village (12998), not per-room runs

Depends on: FEAT.200 (settlements; the palisade ring rule of 2026-11-06)

## Goal and scope

The user, 2026-11-06, at In Front of a Palisade (12998): one palisade round the whole village, gates at its ways, no mixed edge. A palisaded settlement drawn as a miniature gets ONE ring of `urgent_palisade_run_village` on its footprint in the parent frame, with a gate where each way crosses it; its rooms draw no ring runs of their own. Paths: tools/found_gd/rooms/map_presentation.gd (palisade_ring()), src/runtime/rooms/low_wall_run.gd, the miniature's shell (FEAT.200 S3).

## Acceptance

- The 12998 village (space:dunlending-hut) seen from outside shows one closed palisade round its footprint, gates at its ways, no stone walls, rail fences or gaps.
- The land's side pieces outside stop at the ring.
- In-place villages keep today's per-room ring.

## Validation

Off-screen captures on arch: 12998 from outside (orbit looking south) and the village from above (13230); `tools/quick_gate.sh --auto`, ratchets not raised.

## Decisions and evidence

- Cause (2026-11-06, shots arch:~/mume/storage/village-models-2026-11-06/r7/c13230.png and r6/v12998-out.png): the ring rule (palisaded_space(), FEAT.200) picks the space, but a miniature's rooms stand as separate small rectangles with open ground between them, so the rule draws a short palisade along each room's own outer edge at the room's reduced scale: low, pale runs with gaps. The dark bars east and west are the land's side pieces beside Grasslands beside a Palisade (13000, 13004).
- Plan: draw the ring once on the space's footprint (MapLayout.space() `front_fit`/`box`) in the parent frame, gates where its ways cross (the ring doors: palisade_gate() PALISADE_RING_GATE); a miniature's rooms skip ring_sides; SidePieces stand down along the footprint. About 2-3 h Opus plus one capture round.

## Handoff / resume

Updated: 2026-11-06 (CET)
Commit: none (filed from feat/village-urgent-models 7744388a4)
Implemented: nothing yet
Validation: none
Next action: Build the footprint ring for miniature spaces, then capture 12998 from outside.
Blockers / unverified: none
