---
id: "FIX.1468"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "After an overlay edit, its undo and redo the kept wall facts equal ShellFacts.of"}
topic_plan: "self"
fast_check: "room_tiles_smoke"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "mume-9f"]
stage: "in-progress"
branch: "fix/1181-1468-1303-editor-b-1223"
worktree: "mume3d-bf-edit"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-edit", "branch": "fix/1181-1468-1303-editor-b-1223", "started": "2026-12-23T19:14:05Z"}
---

# FIX.1468 — An overlay edit in the editor leaves the room's kept wall facts as they were
## Goal and scope

Request: the review of PERF.167's merge, note 4, 2026-12-22; Performance asked for the ticket the same day, citing the user's rule that a hand edit that does not count somewhere is a fault.
Outcome: an overlay edit in the editor counts in the room's kept wall facts at once: floor, own wear, side kits and deck arms.
Depends on: none. Related: FIX.1021, PERF.167.
Constraints: ADR 0464 rule 16 (a changed room is rewritten in its own row); one rule for unmaking rows, no second path.

Fact and owner: `room_shell.facts`, src/runtime/rooms/shell_facts.gd:ShellFacts; `bridge.deck_arms`, src/runtime/rooms/deck_arms.gd:ways_of

## Acceptance

- After an overlay edit, its undo and its redo, the kept facts of the room and the rooms beside it equal `ShellFacts.of`.
- A deck added or taken away in the editor shows its new arms without a restart.
- Rooms the edit does not touch keep their rows.

## Validation

Fast: a case in tests/room_tiles_smoke.gd that edits the overlay and compares kept facts with the ones made on demand.

## Handoff / resume

Updated: 2026-12-22
Implemented: nothing yet
Next action: reproduce it with that test case, then change the cause
Blockers / unverified: found by reading, not reproduced

## Found 2026-12-22, by the review of PERF.167's merge (by reading, not reproduced)

src/runtime/editor/props/overlay_editor.gd apply() writes the overlay and rebuilds the room, but RoomFill.settle_knowledge (src/runtime/rooms/room_fill.gd) drops kept facts only for new knowledge or a new layout version. With prepare_wall_facts on, the floor, the own wear, the side kits and the deck arms (deck_ways) of the edited room and its neighbours stay as they were until the next start: a deck added or removed keeps its old arms. Already so on main before PERF.167. Cause to change: an overlay change must unmake the rows of the room and the rooms beside it, by the one rule finds use (forget_closures). Acceptance: after an overlay edit the kept facts of the room and its neighbours equal ShellFacts.of. Related: FIX.1021.

## Note 2026-12-23

2026-12-23, Bugfixing: does not hold as written. The game resolves a room's looks from the baked looks only (baked_world.gd:40, map_overlay.gd:154-163), so kept facts and ShellFacts.of read the same row and agree; the fix 7232d3fca6 changed nothing and was reverted (cd6cf7a424). What is really missing is wider: no overlay edit shows in the game before the next bake (overlay.merged, PERF.51). Showing it at once needs MapOverlay.resolve to lay the editor's layer over the baked look, ShellFacts' deck gate to read the items, and then forget_closures in OverlayEditor.apply. Asked the user.

## Note 2026-12-23

Closed 2026-12-23 by the Bugfixing session as settled elsewhere: FIX.1021 found the same and ended it as design (overlay.merged, PERF.51; docs/current/architecture.md:139 'a changed overlay shows after the next bake'). Reopen if the user wants overlay edits to show at once; what that takes stands in the note above.
