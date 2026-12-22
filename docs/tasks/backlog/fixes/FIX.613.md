---
id: "FIX.613"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.613 — Verifier red stairs_smoke: a way down under a stair model shows the void through the well's corners
## Goal and scope

Found by the verifier at main ef78fe98e (red/ list): stairs_smoke `winding down in TUNNEL`, `101335 Steep Path through the Vineyards slope down ROAD`, `102655 Durin's Hall winding down CITY`: `1 looks into the void from the hole`. Cause: 1193ba903 (Broken ground, A3 flicker at 13241) stopped drawing the way down's dark well floor under a stair model (Mesher.lining(..., floored=false)); a winding stair or a slope does not cover the whole well, so a corner looked through into nothing.

## Acceptance

- stairs_smoke green; a stair model's well has its dark floor, never coplanar with the model's lowest treads.

## Validation

`tests/run_all.sh stairs_smoke` on arch: green (fix/reds-b). One run in between was red on `ladder: climbing out plays the climbing clip, not Walk` (a frame-timing check under load, not touched here); the rerun green. tools/quick_gate.sh. No bake needed.

## Decisions and evidence

Mesher.lining(): under a stair model the well's walls and dark floor go 0.05 deeper than the treads instead of the floor being left out: no flicker (faces apart) and no void.

## Handoff / resume

Updated: 2026-11-22 (Europe/Berlin)
Commit: branch fix/reds-b
Implemented: lining() keeps the floor under a stair model, 0.05 under the treads.
Validation: see Validation
Next action: coordinator: land with fix/reds-b; shots of 13241 (no flicker) and 102655 down.
Blockers / unverified: 13241 flicker not re-measured
