---
id: "FIX.612"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
proven: "470966baa114 2026-12-11 side_dial_smoke"
closed: "2026-12-12"
---

# FIX.612 — Verifier red side_dial_smoke: the 2026-11-21 side models stand at full height on the distance dial
## Goal and scope

Found by the verifier at main ef78fe98e (red twice; report `<git common dir>/verifier/reports/20261122-042932-side_dial_smoke.md`). PERF.35 step 1 (a16922dc9) gave the side meshes thicket, tuft, rock, stone, rubble, scree, fence and log several 2026-11-21 models each, drawn under layer keys like `rock#1` (SideDraw.variant_of()) and in their own StandardMaterial3D. Two faults: (a) side_dial_smoke read the layer key as the mesh name (`rock#1` is no line mesh): a stale test; (b) the models of line meshes were no palette materials, so SideDraw left them off the distance dial (DialRanks.palette_drawn() false): rocks, stones, tussocks, fences and logs along a side stood at full height however far (FEAT.296's rule).

## Acceptance

- side_dial_smoke green: every layer on the dial is a line mesh by its base name, and every model on the dial draws the dial.

## Validation

`tests/run_all.sh side_dial_smoke` on arch: green (fix/reds-b). tools/quick_gate.sh. No bake needed.

## Decisions and evidence

Fix at the source: SideDraw.mesh_of() gives a model of a line mesh (SideDial.lines()) palette materials of its own colours (SideDraw.in_palette(): Palette.shade(own, white, saturation 1), as leaves() does for the thicket's leaves). The test reads SideDraw.base_of(key) and asks mesh_of() of the drawn key. Look change: these models are now drawn by the palette shader (muted like the rest of the world) and come down with distance; to be seen on the shots.

## Handoff / resume

Updated: 2026-11-22 (Europe/Berlin)
Commit: branch fix/reds-b
Implemented: SideDraw.in_palette() for line meshes; side_dial_smoke reads base_of().
Validation: see Validation
Next action: coordinator: land with fix/reds-b; shots of a side with rocks and tussocks near and far.
Blockers / unverified: the look of the models in palette materials not yet seen in a picture

## Verification 2026-11-25: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> needs a room to check: the side models' palette materials and their shrink on the distance dial were never seen in a picture (the fix's own note says so)

Look at: a side with rocks, tussocks, fences or logs, near and far on the distance dial: the models shrink with distance and keep their look

Pictures:

Pipeline 2026-12-01 (ticket cleanup): branch fix/reds-b gone (2026-12-01); back to the open pool.
