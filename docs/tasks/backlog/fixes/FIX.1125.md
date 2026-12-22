---
id: "FIX.1125"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-19"
---

# FIX.1125 — camera_keep_out_smoke red at 8223 (Mountain Peak): the camera line to the body passes the land in 2 of 144 poses (allowed in 0.2.1)
## Goal and scope

`camera_keep_out_smoke` is red on main: "At 8223 (Mountain Peak) the line from the camera to the body is clear of the land in every pose (2 of 144 through it, worst -0.03)". The third-person camera's line to the body passes 3 cm into the land in two poses. Red in the map-tier records of ca67ec5aba (v0.2.0) and 028fef2d33 (v0.2.1); allowed by the user for both releases (`promote.py --allow-reds`).

Fact and owner: the camera's keep-out from the land (`tools/facts.py who camera`).

## Acceptance

- At 8223 every pose's line from the camera to the body is clear of the drawn land, and the rule holds for every room the smoke sweeps (fix the keep-out where it decides, never a margin raised for this room).
- `camera_keep_out_smoke` green on the map tier.

## Validation

`tests/camera_keep_out_smoke.gd` (map tier, `-- --map=`); `tools/quick_gate.sh`.

## Decisions and evidence

Map-tier record of 028fef2d33: logs the scratch folder indemma-gate-3546350/main-map (sweep at `tests/camera_keep_out_smoke.gd:506`). Earlier reds: `<storage>/release-train/v020-maptier-reds-1211.md`.

## Handoff / resume

Updated: 2026-12-19 Europe/Berlin
Commit: none
Implemented: nothing
Validation: see FIX.1103: camera_keep_out_smoke green at 8223 on main 4171ecc092.
Next action: none. Superseded by FIX.1103.
Blockers / unverified: none

## Superseded 2026-12-19

Duplicate of [FIX.1103](FIX.1103.md) (the same red at 8223, 2 of 144 poses, worst -0.03). Closed there: green on main 4171ecc092 with the current store.
