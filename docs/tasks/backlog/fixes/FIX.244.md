---
id: "FIX.244"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
legacy_id: "FIX.244"
owner: "unassigned"
closed: "2026-10-29"
---

# FIX.244 — body_scale_smoke with --map: Into the Pony, the whole step ends in one or two frames, none past the door

## Closing evidence

Superseded 2026-10-29 by FIX.258 (FIX.259 and FIX.262 cite FIX.258), NOT closed as verified: tests/body_scale_smoke.gd:129-145 still counts frames, so nothing is fixed and a flaky check that passes sometimes is not verified. Its gate-log names, the map-path fix and its acceptance moved to FIX.258. Triage 2026-10-29 (critic-tickets D2-12 = QH-15b; TS-12 refuted).

## Goal and scope

`./run.sh --headless --script tests/body_scale_smoke.gd -- --map=<the map.conf map>` fails on main (bb0a3219c and
later): "Into the Pony: at 1.000 short of the door (9.32 along, 1-2 frames) and 0.667 past it (0 frames), within
~6.5: wrong []". Without --map the smoke passes. The body covers more than 6 m in one frame on entering the Pony, so
no frame lands past the door: a long frame there, or the check assumes short frames. Found by the FEAT.24 worker
(2026-10-17) at machine load around 10; not caused by FEAT.24.

## Acceptance

- The check passes with --map, or is made independent of frame length with the reason recorded.
- If a real hitch on entering the Pony exists, it is found and named.

## Validation

`tools/quick_gate.sh body_scale_smoke` with the map; a bisect of main if needed (about 2.5 min per run).

## Decisions and evidence

Gate logs: /tmp/mume3d-gate-1187371, /tmp/mume3d-gate-1275496.

## Handoff / resume

Next action: rerun on an idle machine to see whether it is load; then bisect main.
