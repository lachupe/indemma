---
id: "BAKE.133"
kind: "bake"
status: "open"
priority: "P2"
area: "feature"
renamed_from: ["FEAT.615"]
owner: "unassigned"
---

# BAKE.133 — Land stage takes its room rects from step 3l's pieces, not a cross-check against found.json
## Goal and scope

Bake reshaping, 2026-12-14: "the land stage reads 3l's rects".

Filed for Bake reshaping, 2026-12-14 (goal 7, bake track). Records only; evidence gathered read-only on main 2b7852a4e1. Goal 7 (Bake reshaping track); stage backlog.

Fact and owner: see Decisions and evidence (cleanup of an existing fact; no new fact).

## Acceptance

- The land stage takes room rects from step 3l's pieces alone; found.json's copy and `rect_agreement` go (or, if the copy must stay, the reason is recorded and the fact registry names one owner).
- docs/contracts/facts.json names 3l as the owner of room rects.

## Validation

The named tests of the change plus tools/quick_gate.sh; bake-touching changes go through the coordinator's package (workers do not bake).

## Decisions and evidence

- tools/world_bake.py:579: with `ctx.settle`, the land calls `rect_agreement(..., settle_input.layout_rects(args.map), restoried)`.
- bake/land/settle.py:34-60 `RectsDisagree` / `rect_agreement` compares the land's own rects (found.json's bake section via `stamped_rooms`/`rect_of`) with 3l's `layout_room` pieces (bake/room_rules/settle_input.py:152 `layout_rects`), and refuses "stale against step 3l: run tools/found_refresh.sh".
- Two sources of one fact (a room's rect): found.json's copy and 3l's pieces, kept equal by a check.

## Handoff / resume

Updated: 2026-12-14
Commit: none (record only)
Implemented: nothing yet
Validation: none
Next action: pick up on the bake track
Blockers / unverified: evidence lines read on main 2b7852a4e1; callers not opened one by one may add more
