---
id: "FIX.377"
kind: "fix"
status: "open"
priority: "P2"
area: "map"
renamed_from: []
owner: "unassigned"
---

# FIX.377 — Goat trail zigzag ledge goes back up the same way, then drops without a ledge (MAPEDIT.348)
## Goal and scope

At Bottom of a Goat Trail 110245 (216,-89) the ledge up zigzags: the zig goes up, the zag returns the same way, then the trail drops without a ledge. Check how the ledge/stair way is added and rendered.

From the in-game requests MAPEDIT.348 (triage 2026-11-07, docs/tasks/mapedit-batches-2026-11-07.md). Kept out of the hand-fix batches: a rule or rendering bug, not a placement.

## Acceptance

- The goat trail climbs as one continuous zigzag to its upper room, no drop without a ledge.
- The source tickets get their visual acceptance from the user.

## Validation

Focused check for the rule; `tools/quick_gate.sh --auto`.

## Decisions and evidence

Room ids and cells: the MAPEDIT tickets above.

## Handoff / resume

Updated: 2026-11-07
Commit: none
Implemented: nothing yet
Validation: none
Next action: diagnose
Blockers / unverified: none

Epic: FEAT.272 (exits down and up), 2026-11-17
