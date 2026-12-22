---
id: "FIX.1256"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Kit gate at 96683 north / 96979 south has walls on both sides (LONE_PIECES_MOST == 0)"}
topic_plan: "self"
fast_check: "tests/test_never_a_lone_arch.py"
deep_check: "quick_gate --landing + bake"
implementers: ["agy-ca702afd"]
landed: "4ea140c6c89f 2026-12-19"
stage: "shots"
branch: "fix/1256-one-sided-kit-gate-1219@4ea140c6c8"
stage_note: "Verifier \u00b7 visual \u00b7 Kit gate at 96683 north / 96979 south has walls on both sides (LONE_PIECES_MOST == 0) \u00b7 capture --queue"
requests: []
dropped_requests: ["FIX.1241"]
---

# FIX.1256 — A kit gate on a way out with wall on one side only stands as a lone arch (96683 north / 96979 south)
## Goal and scope

Request: the FIX.1241 census over side_pieces.bin (tests/test_never_a_lone_arch.py, LONE_PIECES_MOST 1) finds one kit doorway piece with wall course on one side only: 96683:north|96979:south, a dwarven kit gate on a way out with wall posts on one side. By ADR 0427 (the user: "Never put a single archway anywhere. Never"; "thats archway with a wall, not without it") that is a lone arch.
Outcome: find why that side lays wall on one side of its gate only (the side stage's course or the gate's seat), fix it at the root for every such side, and lower LONE_PIECES_MOST to 0.
Depends on: FIX.1241.
Constraints: ADR 0427.

Fact and owner: prop.arch, the side stage's kit gate placement (`tools/facts.py who`).

## Acceptance

- The census finds no kit doorway piece with wall on one side only; LONE_PIECES_MOST is 0.
- 96683 north seen from both rooms: the gate stands in its wall.


Capture rooms: 96683, 96979

## Validation

<route with tools/task_index.py route>

## Decisions and evidence

Filed by the Stabilize session from the FIX.1241 review (<storage>/ticket-analysis-1216/review-1241.md), 2026-12-18.

## Handoff / resume

Updated: 2026-12-18 Europe
Next: a fixer, after FIX.1241's bake.

## Request link 2026-12-22

found by a census; no player reported 96683, FIX.1241 is named for the rule (requests none. dropped FIX.1241, which held camera in room 5621 at 4864:1.69:509:172.3:-4.6)
