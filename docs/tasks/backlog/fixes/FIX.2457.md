---
id: "FIX.2457"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Hause Kit Worker"
verification: {"visual": "Both raised spans and supports remain visible from 105221 and 105224 at eye level without hiding the player in cutaway views."}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "raised_deck_smoke"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["6f05406a-8f1e-50de-9ca7-a08a71901553", "Hause Kit Worker"]
stage: "in-progress"
branch: "fix/2457-raised-decks-1231"
worktree: "mume3d-raised-decks-2457"
assignment: {"session": "6f05406a-8f1e-50de-9ca7-a08a71901553", "name": "Hause Kit Worker", "machine": "archalpha", "worktree": "mume3d-raised-decks-2457", "branch": "fix/2457-raised-decks-1231", "started": "2026-12-31T05:15:03Z"}
---

# FIX.2457 — Rivendell crossing disappears when viewed from the High Garden
## Goal and scope

The user asked “The bridge hangs in the air, what is below”. While checking MAPEDIT.1801, High Worker found that looking up from the High Garden loses the crossing. The same symptom was reported on main before the redesign. Compare the same camera at both revisions. Check MapWindow.levels_drawn, deck ownership, filtering and visibility before deciding the cause.

## Acceptance

- From 105221 and 105224, see the connected 105228 and 105229 spans and their supports where in view. Check ascents, descents and camera changes.
- Keep the player visible in cutaway views. Keep unrelated floors, secret rooms and interiors concealed. Check an ordinary building and a bridge over water as controls.
- Avoid room IDs in the fix and avoid globally drawing every upper storey.

## Validation

Compare MAPEDIT.1801 frames 04–06 and 17 on 9bf286db2f and the main garden view. Prove the cause with a failing test, inspect view selection and room counts, and repeat the lower approach with the resolved crossing.

## Capture rooms

Capture rooms: 105221, 105224
