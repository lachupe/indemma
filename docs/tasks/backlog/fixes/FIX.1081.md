---
id: "FIX.1081"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "3fafe4695647 2026-12-11"
asked_user: "2026-12-16 3fafe4695647 9546489f02c7bd2d the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# FIX.1081 — Room info shows everything MUME sent about the room, placed or not
## Goal and scope

The user, 2026-12-11 (the client half of FIX.1080, the Halls of Mandos): "Another complain - when position is unknown room info shows nothing.
But we ALWAYS know room name and exits -> this information has to be passed through without filtering.
Anything about the room we get, lands on the screen in room info. name, desc, mobs, items etc and exit. I mean, sure, we adjust it, but do not throw any away, because we dont know the position"

The room card (MapExplorer.update_room_details, refresh_present; drawn by InfoBar) shows everything MUME told of the room the
character is in, whether MMapper placed the body or not; map knowledge only adds to it.

Fact and owner: room.card, src/runtime/app/map_explorer.gd:update_room_details.

## Acceptance

- With no position, MMapper searching, or a room the map lacks, the card shows MUME's name, description, terrain, area and
  exits (Room.Info), the people (Room.Chars) and the things (MMapper.Room.Contents).
- A placed body keeps the map's card; a view sent elsewhere (a ghost, a relocation) keeps the viewed room's card.

## Validation

tests/profiles_smoke.gd (a room MMapper cannot place: name, description, exits, people and things on the card); quick_gate.

## Decisions and evidence

Where it was lost (2026-12-11): update_room_details built the card only from the map room at body_view.current, which after an
unplaced position is still the room the body stood in (the death room); refresh_present hid the people and things while the
body was not placed (FIX.464's gate: "Nothing observed here: your body is elsewhere."); the unknown-room branch of
SessionController.apply_remote_position never refreshed the card. Room.Info itself was kept (GmcpValues.last) but not read.

Fix: MapExplorer.mume_room() is MUME's Room.Info whenever the body is not placed and the view is on it; update_room_details
shows it (show_mume_room) before the map path, refresh_present shows the lists for it, and the card is refreshed on an
unplaced position (searching, unknown room) and on a Room.Info while unplaced. FIX.464 stands for the placed body viewing
elsewhere.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: this branch, fix/mandos-room
Implemented: the card reads MUME's room where MMapper places none
Validation: profiles_smoke red at the branch base (card 'Halls of Awaiting', 'Exits: east', 'Nothing observed here: your body
is elsewhere.'), green on the branch; quick_gate on the last commit
Next action: none (lands with FIX.1080)
Blockers / unverified: no live look; exits from Room.UpdateExits after Room.Info are not merged into the card (Room.Info's
own list only); the scene still draws no people for an unplaced body (FIX.464)
