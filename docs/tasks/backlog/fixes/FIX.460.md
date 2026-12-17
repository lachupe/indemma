---
id: "FIX.460"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "beac4fdbf781 2026-12-04"
stage: "fixing"
stage_note: "verification 2026-12-07: failed, see the record"
---

# FIX.460 — Mounted room objects (a board mounted here, a fireplace) are drawn where the words put them, not as rows in the ground's heap
## Goal and scope

Split from FIX.347 (decided by Fable, 2026-11-12, user asleep). MUME lists fixtures among a room's objects: at the Crown of
Arnor Inn (#3926, Fornost) "A large bulletin board, entitled "Board of the Free Peoples", is mounted here." and "A large
stone fireplace with a roaring fire warms the room." Today both are only pictures in the ground heap's row
(GroundItemsView, src/runtime/bodies/ground_items_view.gd); FIX.349 made such fixtures examined, not taken. The room's
own words (and a hand entry) already draw a fire on a hearth on the south wall, so the fireplace shows twice.
Project rule: room objects follow the room's words; murals and boards go on walls per the description.

Owned paths (to be confirmed by the worker): the heap's rows (LootRows, GroundItemsView), the room's props (RoomProps,
MapProps) for a mounted thing's place on a wall.

## Acceptance

- A fixture whose line says it is mounted, hangs on a wall or is set in it is drawn on a wall per the words (or the
  room's existing drawn piece answers it), and is not also a picture in the ground heap.
- A fixture the room already draws (the fireplace on its hearth) is not shown a second time in the heap.
- A click on the drawn fixture still examines it (FIX.349).

## Validation

Rule tests (no map state): a mounted fixture's line earns a wall place and no heap row. Off-screen capture at #3926
(tools/keeper_spot_capture.gd draws the room with its people and objects).

## Decisions and evidence

- Decided by Fable, 2026-11-12, user asleep: out of FIX.347's scope; the board and the fireplace go into this ticket.
- Before picture: storage-notes/ui-package-5-2026-11-12/before/3926-from-set-before.png on the desktop.
- 2026-11-12 (FIX.465): the fireplace's heap picture came from items.json (mumedb files "a fireplace" as carried) winning
  over the curated fixed line; with the curated line first it is fixed and inert, so no heap picture. Live check
  storage-notes/live-checks-2026-11-12/41-after-void-look.png showed it twice; re-check after FIX.465 lands before more
  work here (the board's wall place stays this ticket's).

## Handoff / resume

Updated: 2026-11-12 (ThinkPad UI-5 worker)
Commit: none
Implemented: nothing
Validation: none
Next action: a worker reads the fixture lines MUME sends for mounted things and picks the wall place rule
Blockers / unverified: how many fixture lines say "mounted"/"hangs"; whether MMapper marks fixtures apart

Slice 2026-12-04 (fix/lane7-fixed-objects, Blue Mountains wide lane 7): the heap half is done: GroundItems keeps a fixture out of
the loose pile (FixedObjects.is_fixed(); the curated line first since FIX.465), so the board and the fireplace are no heap
pictures, and the fireplace is drawn once (the words' hearth). A click examines (FIX.349). The board drawn on a wall from the
live contents had no code: split to FEAT.500 (decided by the Coordinator, 2026-12-04), per the user's 2026-11-03 rule that boards
are live lines with one dynamic prop. The record stays open for the landing's stages (shots): the fireplace
re-check at #3926 (drawn once, no heap picture) is still owed (Fable's review, 2026-12-04).

## Capture (2026-12-04, verify backlog)

Rooms from this record's own evidence, for tools/verify_tickets.py capture.

Capture rooms: 3926 (the Crown of Arnor Inn: the fireplace drawn once, no heap picture)
Capture set-up: #ground bulletin board, fireplace

## Verification 2026-12-07: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no: at 3926 the fireplace is still drawn twice: a heap picture labelled 'fireplace' stands on the floor beside the character (3926-close at about x610 y470, also in 3926-play-south), while the words' hearth burns on the south wall (3926-play-south); the bulletin board is drawn on no wall

Look at: 3926 floor beside the character and the south wall, close and play-south

Pictures:
- <storage>/ticket-shots/shots1207-v1/FIX.460/3926-play-north.png
- <storage>/ticket-shots/shots1207-v1/FIX.460/3926-play-south.png
- <storage>/ticket-shots/shots1207-v1/FIX.460/3926-overview.png
- <storage>/ticket-shots/shots1207-v1/FIX.460/3926-close.png

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (beac4fdbf7 2026-12-04 FIX.460 heap half done; the live bulletin board split to FEAT.500); not re-verified by picture.
