---
id: "FEAT.218"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "ui/offline"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: a45aad33e (2026-11-09) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FEAT.218 — Offline mode answers 'open <dir>' and 'close <dir>' as the game does online: the leaf opens or shuts, the exit is passable or blocked, the same message lines
## Goal and scope

In offline mode the client answers the usual "open <dir>" and "close <dir>" commands the way the game does online: the door
leaf opens or shuts, the exit becomes passable or blocked, and the player gets the same kind of message lines. It drives the
same door state the online messages drive (find how MUME's door messages reach the client through MMapper and feed the door
state), never a second path. Door STATE only: the look stays the bake's (FEAT.217).

## Acceptance

- In offline mode, open/close <dir> on a door changes its state as online: the leaf opens or shuts, passable or blocked, with message lines like the game's.
- A locked or missing door answers as the game would (a message, no change).
- One door-state path for online and offline (no copy); a rule test.

## Validation

The startup/door smokes; off-screen captures for the gallery (startup before/after, an offline door open and shut).

## Decisions and evidence

The user's wishes, 2026-11-09, via the coordinator. One client-only branch with FEAT.218-220, feat/startup-offline-doors.

## Handoff / resume

Updated: 2026-11-09 CET
Commit: landed on main b4240abe7 and c4cbc3e2c (feat/startup-offline-doors)
Implemented: `src/runtime/app/offline_doors.gd` (OfflineDoors). In free travel the verb "offline-door" (registered by
OfflineDoors.install(), taken where the offline step is) answers `open|close` (two letters or more: `op`, `clo`), by
direction or its abbreviation, `<doorname> <dir>`, `<doorname>`, `exit`. One door-state path: it hands DoorState the
packages MUME would, through DoorState.on_package(): Room.Info on arriving (Navigator.take_room, free travel only),
Room.UpdateExits when a door opens or shuts, MMapper.Room.Door `locked` for a map door flagged NEEDS_KEY. DoorState swings
the leaves (both sides of the wall); the offline step asks DoorState.is_open() (Navigator.door_shut(), request_direction()
and follow_exit()). What the "game" remembers between rooms is only `opened` (fed into the next Room.Info).
Start: every map door shut; NEEDS_KEY doors locked, no unlock offline; a secret door not found is a wall.
Words, from MMapper's door parser (RoomDoors.cpp, citing the logs): "Ok." (open or close done), "It's already open!",
"It's already closed!", "It seems to be locked.", "You don't see any <word> there." (no such door; "door" when none
named), "Open what?", and a step into a shut door "The <door> seems to be closed.". The brief's "You open the door." is
not MUME's wording ("Ok." is), so it was not used.
Validation: tests/offline_doors_smoke.gd (fast); door_state, client_verbs, doors, offline_start, offline_avatar,
presentation smokes pass. Pictures: storage/ui-1109/offline-door/door-shut.png, door-open.png (tools/offline_door_capture.gd).
Next action: the user's look in play, or a verifier pass
Blockers / unverified: map-tier tests that walk offline through map doors (hud_smoke, free_travel_smoke) were not run;
a door's lock cannot be picked/unlocked offline; Exits-menu paths other than follow_exit() (room search) are not door-gated.
