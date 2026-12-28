---
id: "FIX.2068"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["453e13d2b7d0ad25bc412ec3b2bdc314"]
verification: {"scenario": "A campfire made, seen on entry and burnt out is drawn and removed with the room lines"}
topic_plan: "self"
fast_check: "campfire smoke"
deep_check: "quick gate landing"
landed: "indemma-libs:520ba7a 2026-12-28"
track: "Bugfixing"
implementers: ["Campfire and butchering shown", "a8358f32-4336-57b9-99e6-a54794557bfe"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "1b3a1ecfb6bd", "verdict": "land", "check": ["campfire_smoke"], "remaining": "live look: fire on entry at Marble Staircase; one lit while present at In the High Grass or Foothills", "source": "storage/topics/bugfixing-1224b/review-independent-111.md", "landed": "indemma-libs:520ba7a 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2068 — A campfire a player makes is not seen in the room
## Goal and scope

Request (the user, in game, 2026-12-27, room 515 Foothills): "campfile created by a player is not seen in the room"
Outcome: a campfire that burns in the room is drawn there, whoever made it, until it is gone.

## Acceptance

- A campfire made by the player or another player stands in the room as soon as the game shows it, burns, and goes when the game says so.

## Validation

A smoke on the room lines and packages of a campfire: made, seen on entry, burnt out.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/453e13d2b7d0ad25bc412ec3b2bdc314.webp`.

Cause (Live session bugs, 2026-12-27, from code and log, not tried): MUME lists the fire ("A small campfire burns here, its
low flames giving off only a little light."). data/items/room_objects.json calls the line a fixture, so FixedObjects keeps
it out of the things on the ground, expecting the map to build it. The room has none, so nobody draws it. A fixture MUME
lists that the built room does not have is drawn while it is listed. The lines "embers barely giving off any light" and
"ready to be lit" are in the same list. Log: `<storage>/perf/live-1227-position/all-2026-12-27-125105.log` lines 3542, 7137.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Independent review 2026-12-27 · 760e16cc9c · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: 760e16cc9c
- verdict: land
- check: campfire_smoke
- remaining: campfire made while player is present sends only text lines until next room display; needs indemma-libs/mumetext to add/remove it in Room.Contents; no visual capture
- source: <storage>/reviews-1227/review-butcher-clock.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Independent review 2026-12-27 · indemma-libs:060414f8ed · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: indemma-libs:060414f8ed
- verdict: land
- check: indemma-libs:TestRoomContents, indemma-libs:TestMumeCore
- remaining: not yet built into a release binary/MMapper bump; not verified live ('flickers and diminishes into ashes' from a player story); no visual capture; LOW two-campfire removeOne() mismatch
- source: <storage>/reviews-1227/review-campfire-libs.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Note 2026-12-28

Reported again by the user on 2026-12-28 for the same play session (all-2026-12-27-125105.log, 12:51 to 13:36, a build older than both halves of the fix). Cases to check live: a fire already burning on entry, 13:09:54 Marble Staircase (MUME 9349375) and 13:19:04 Foothills (6672523); a fire another player lights while one stands there, 13:17:33 In the High Grass (4261432) and 13:18:59 Foothills (6672523), where MUME sent only the two text lines and no new Room.Contents. The first kind is the client half (0f16f6d9c8, 8b6426b634, on main), the second the library half (indemma-libs 520ba7a), which still needs the MMapper build the player runs.

## Independent review 2026-12-28 · 1b3a1ecfb6bd · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 1b3a1ecfb6bd
- verdict: land
- check: campfire_smoke
- remaining: live look: fire on entry at Marble Staircase; one lit while present at In the High Grass or Foothills
- source: storage/topics/bugfixing-1224b/review-independent-111.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
