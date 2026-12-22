---
id: "FIX.1182"
kind: "fix"
status: "superseded"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
superseded_by: "FIX.974"
closed: "2026-12-21"
---

# FIX.1182 — Cave room 37221: surround rock lies under its floor (sloping_runs_smoke, parked tier)
## Goal and scope

Request: verifier run of 16d6fe0cad (2026-12-16): sloping_runs_smoke (parked tier) red on cave room 37221.
Outcome: the room's surround rock stands around its floor, not under it.
Depends on: none
Constraints: fixed in the bake's surround step, never per room.

Fact and owner: surround rock (`tools/facts.py who surround`).

## Acceptance

- sloping_runs_smoke green on a bake with the fix.

## Validation

sloping_runs_smoke.

## Decisions and evidence

- Found by the verifier reds round of 2026-12-16; details in storage/reds-1216/findings-C.md.

## Handoff / resume

Updated: 2026-12-16 CET. Next action: read the surround step for room 37221.

## Superseded 2026-12-21 by FIX.974

Same storey-blind shell plane; its table names 37221 west and its acceptance is the same smoke. FIX.974 stays open while sloping_runs_smoke is parked. Audit 2026-12-21, reviewed by Fable.
