---
id: "FIX.2063"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"live": "North from An Excavation the figure stands in Home of the Grey"}
topic_plan: "self"
fast_check: "indemma-libs:TestMumeSync"
deep_check: "the user walks into Home of the Grey"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Live session bugs"]
landed: "indemma-libs:3e4dc174ee24 2026-12-28"
review: {"reviewer": "Independent reviewer (position sync)", "model": "opus", "day": "2026-12-27", "sha": "indemma-libs:8076c9251754", "verdict": "land", "check": ["indemma-libs:TestMumeSync"], "remaining": "The user walks north from An Excavation into Home of the Grey", "source": "subagent report to Live session bugs, 2026-12-27: LAND, by reading only; a far room with the same words can be tracked after a step that fits nothing", "topic": {}, "recorded_by": "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "landed": "indemma-libs:3e4dc174ee24 2026-12-28"}
track: "Bugfixing"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2063 — The body stays behind when MUME numbers a room our map holds without a number (Home of the Grey)
## Goal and scope

Request: the user, 2026-12-27, laptop, live in the Blue Mountains: "mapper is loosing position, kinda, does not draw me moving"; on the cause: "What do you mean, it lacks ID? sync lin is there exactly for that - to sync when ID is missing".
Outcome: when MUME sends a room number our map does not have, the position sync looks for the room among the map's rooms without a number, and the body stands there when one fits.
Constraints: MUME's number still decides where the map has it; a room with another number is never taken; a room the map really lacks stays "searching".
Fact and owner: the body's room, the core's `mumesync` and `MapMatch.place()` (ADR 0473).

## Acceptance

- North from An Excavation (97403) into Home of the Grey (119452, MUME 12412411) places the body there; south again is confirmed.
- A number the map lacks with other words, or with no description, stays searching.

## Validation

indemma-libs:TestMumeSync (testNumberTheMapLacks; 6 of its checks fail without the fix). Over the game's map: 464 steps from a numbered room into one without a number, 428 tracked, 4 a guess, 32 searching, none wrong; 4163 numbered rooms shown under a number the map lacks, 2 taken for a room with the same words. Live: the user walks into Home of the Grey.

## Decisions and evidence

- Cause: `Sync::onRoom()` answered searching for every number it did not know, without looking. 958 of the map's 30,057 rooms have no number.
- Evidence: the live log of 13:08:14 to 13:09:10, `<storage>/perf/live-1227-position/`.
- Not in scope: writing the learnt number into the map seed; the client lists it in `unknown_rooms.json`.

## Handoff / resume

Updated: 2026-12-27
Commit: indemma-libs fix/sync-unnumbered-room-1227 @ 8076c9251754
Implemented: the search for a number the map lacks, in mumesync.
Next action: independent review, then land on indemma-libs main and rebuild the core library.
Blockers / unverified: not yet walked live.

## Independent review 2026-12-27 · indemma-libs:8076c9251754 · Independent reviewer (position sync)

- reviewer: Independent reviewer (position sync)
- model: opus
- day: 2026-12-27
- sha: indemma-libs:8076c9251754
- verdict: land
- check: indemma-libs:TestMumeSync
- remaining: The user walks north from An Excavation into Home of the Grey
- source: subagent report to Live session bugs, 2026-12-27: LAND, by reading only; a far room with the same words can be tracked after a step that fits nothing
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
