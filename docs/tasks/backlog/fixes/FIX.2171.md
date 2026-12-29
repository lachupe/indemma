---
id: "FIX.2171"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "the acceptance lines hold"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "05174eab845a 2026-12-29"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "efd8e58d1b18", "verdict": "land", "check": ["heap_door_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-138.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "05174eab845a 2026-12-29"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.2171 — An opened heap of stones leaves one stone hanging in the air and cuts into the cave wall (111069)
## Goal and scope

Request: seen in the pictures of FIX.2152 (hidden boulder door) on 28 Dec 2026, not reported by a player; FIX.2152 does not touch this side.
Outcome: a door made of a heap of stones, opened, leaves its stones lying at the side of the way: none hangs in the air, none cuts into the wall.
Constraints: a heap turns about a hinge as one piece like a door leaf; count which leaf kinds are heaps before choosing the cure.

## Acceptance

- 111069, the way towards An Old Overgrown Path, open, seen from inside the cave: every stone rests on the ground or on another, none stands in the wall.
- The other ways with the same leaf kind are counted and checked.

## Validation

Checks: way_object_rows_smoke stays green; a new check that the open heap's stones stand on something.

## Decisions and evidence

Picture: storage/bugfixing-ten-1228/2152-pics/open-111069-side.png (laptop).

## Handoff / resume

Updated: 2026-12-28 (CET)
Implemented: nothing
Next action: after FIX.2152 has landed, the count of heap leaves

## Decisions and evidence

28 Dec, judged on 2171-sheet.png: not accepted. Opened, one small stone is left of the heap; 12 faces get none. Back at the worker.

## Independent review 2026-12-29 · efd8e58d1b18 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: efd8e58d1b18
- verdict: land
- check: heap_door_smoke
- source: storage/topics/bugfixing-1224b/review-independent-138.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
