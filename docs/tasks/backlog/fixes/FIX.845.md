---
id: "FIX.845"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "15cdf4f695ff 2026-12-03"
stage: "shots"
branch: "fix/room-panel-contents-845"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FIX.845 on a main checkout with a Godot slot"
prove_by: "room_panel_ground_smoke"
---

# FIX.845 — Room panel keeps listing an item after get or drop: it must follow the room's contents from their one owner

## Goal and scope

Found in the live test of 2026-12-03 (Idwar, Market Square #119803, main 760c99bbd): after `get torch` MUME said
"You get a torch.", the inventory's Ground drawer went to (0) and the torch stood in the right hand on the figure, but the
room panel at the top left still read "A large torch lies here among the dust." (evidence: shots 04 and 05 in
`<storage>/play-test/runs/2026-12-03-shots/`, 05-torch-held.png). The same after `drop` the other way.
The room panel must follow the room's contents as the take and drop events change them, from the one owner of the room's
contents (the one the Ground drawer reads, RoomContents), not by waiting for MUME to resend the room. Asked for by the
coordinator, 2026-12-03.

## Acceptance

- After a get, drop, put or take that MUME confirms, the room panel's item lines change in the same frame as the Ground drawer.
- One owner of the room's contents; the panel reads it; no second list of lying things in the panel.

## Validation

A smoke: a Room.Contents with a torch, then the get reply: the panel and the drawer both lose it; a drop puts it back.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: RoomContents.apply_item_event() applies MUME's confirmed get/drop to the room's one object list and tells every reader (panel, Ground drawer, pile) in the same frame; the inventory's own edit of its Ground copy (FIX.819 apply_ground_event) deleted; facts row room.lying_things
Validation: tests/room_panel_ground_smoke.gd (fast). Mob pick-up, sacrifice, junk: no MMapper event, they wait for the next Room.Contents
Next action: a client worker (room panel + RoomContents)
Blockers / unverified: none
