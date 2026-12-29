---
id: "FIX.2147"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "774 unfound has a whole floor, found an open well"}
topic_plan: "self"
fast_check: "a smoke unfound and found, red first"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "e54702266c1d 2026-12-29"
landed_work: "e54702266c1d"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "953a1245cfd6", "verdict": "land", "check": ["door_ways_down_smoke"], "remaining": "Measure 774, 480 and 728 on the main thread before it lands and after the bake (limit 15 ms); the walker's stairwell box and doors, tree and hedge gaps go with FIX.2148.", "source": "storage/topics/bugfixing-1224b/review-independent-99.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "e54702266c1d 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2147 — A hidden way down leaves an open hole in the room's floor before it is found (774 down)
## Goal and scope

Request: found on 28 Dec in the pictures for FIX.2003: a flat pale rectangle in the floor of 774, sky seen through the floor.
Outcome: a floor whose way down is hidden and not found is whole; it opens when the way is found. By rule, for every built room.
Depends on: none
Constraints: ADR 0504 (hidden ways are never given away); one owner decides whether a way is known.

Fact and owner: RoomExits.hidden_down() (src/runtime/rooms/room_exits.gd) knows whether the way is found; RoomFloor.down_hole_anchor() (src/shared/rooms/room_floor.gd) cuts the hole.

## Acceptance

- 774 unfound: the floor is whole, nothing marks the place; found: the well is open with its climb.
- The floor changes when the way is found while the player stands in the room.
- A count over the map of rooms with a hidden way down whose floor is cut today; each is whole unfound.
- What stands on or walks over the floor (figures, props, the marker) treats the closed floor as floor.
- Cave floors are checked too, or named as FIX.2022's.

## Validation

A smoke, red first, for unfound and found; pictures of 774 and two more rooms both ways; the landing gate.

## Decisions and evidence

Read from data and code, not run: the hole is cut from down_hole_anchor(), which asks only BakedRooms.visible; the view draws the well but makes it invisible while hidden_down() holds, so the sky shows through. Notes: storage/topics/bugfixing-1224b/2003-findings.md, last heading. Picture: storage/rented/results/fix-2003-black-wedge-1227-1228-002101-529441/pics/i774.png.

## Handoff / resume

Updated: 2026-12-28 (CET)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing
Validation: none
Next action: pick up
Blockers / unverified: none

## Decisions and evidence

28 Dec: pictures accepted (storage/topics/bugfixing-1224b/2147-sheet.png: 774, 480, 728 unfound whole, found with their lid). Branch fix/2147-hidden-floor-hole-1228 @ 953a1245cf, gate passed (125 s, bake step 8t). Red smoke: 425 of 462 rooms were cut. Review 99 asked, with the question what the live floors cost. Ways up: FIX.2148.

## Independent review 2026-12-28 · 953a1245cfd6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 953a1245cfd6
- verdict: land
- check: door_ways_down_smoke
- remaining: Measure 774, 480 and 728 on the main thread before it lands and after the bake (limit 15 ms); the walker's stairwell box and doors, tree and hedge gaps go with FIX.2148.
- source: storage/topics/bugfixing-1224b/review-independent-99.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

28 Dec, measured (rented machine, headless, whole room view, fastest of 30, two runs): 774 11.4 to 12.4 and 14.7 ms, 480 16.6 to 16.3 and 17.4, 728 68 to 71: no cost to speak of today. After the 8t bake 480 would take about 8 ms more, because its props and dressing are then made live; FIX.2148 lets the bake hold the unfound form. So it lands in the next bake with FIX.2148.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
