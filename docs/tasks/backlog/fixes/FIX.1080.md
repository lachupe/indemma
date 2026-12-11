---
id: "FIX.1080"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1080 — After death the character stands in the Halls of Mandos, a room the client does not recognise (not in data/map)
## Goal and scope

The user, 2026-12-11: "Another bug - after death the char is moved into hall of mandos. But this room is not recognised!"

MUME moves a dead good character to the Halls of Mandos (server id 10578781). MMapper seeds that room in
World-BaseMap.cpp beside the Halls of Awaiting (4489332), but data/map/rooms has no `room mume:10578781`, while
the Halls of Awaiting is there (018.txt, id 18052). The client therefore knows no room to stand in. Find where it
is lost: the player's map MMapper reads, the export into data/map, or a filter that drops rooms with no ways in
(like the death and start rooms), and what the client does with a room the map lacks.

Fact and owner: the map export's room set (`tools/facts.py who data/map/rooms`).

## Acceptance

- The Halls of Mandos is a room of the map with its own place (its readings), drawn like the Halls of Awaiting.
- Any other room the game can put a character in with no way in (the seeds MMapper names) is in the map too, by
  the same rule, not by a hand-made list.
- A room the map lacks shows as an unknown room with a clear notice, never a silent failure.

## Validation

A test over the export that every MMapper seed room is in data/map; the client's unknown-room path in a smoke;
quick_gate.

## Decisions and evidence

Filed from the user's report above.

## Handoff / resume

Updated: 2026-12-11 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: find where the room is lost
Blockers / unverified: none
