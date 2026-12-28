---
id: "FIX.2140"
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
landed: "26562840836f 2026-12-28"
landed_work: "c8ca8ebea32e"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "the user in the Bugfixing session, on tickets landed on main but not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2140 — A cave room resized in the editor can keep its old rock face: the kept face's key has no room size
## Goal and scope

Request: found by the independent review of FIX.2007 on 28 Dec 2026, not reported by a player.
Outcome: a cave room whose size changes in the editor gets a new rock face at the next build.
Cause as read, not run: kept_faces in room_fill.gd (about line 409) is not cleared by a layout change and its key has no room size. Older than FIX.2007. Only the editor changes a room's size while the game runs.

## Acceptance

- A room resized in the editor draws its face at the new size; an unchanged room still takes the kept one.

## Validation

Checks: a new check beside the smoke of FIX.2007, red with the old key.

## Decisions and evidence

Review: storage/bugfixing-ten-1227/review-2007.md, the point on the editor.

## Handoff / resume

Updated: 2026-12-28 14:05 (CET), handed to the session Bugfixing
Commit: none, no code
Next action: pick up; no bake expected

## Independent review 2026-12-28 · 26562840836f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 26562840836f
- verdict: land
- check: fill_facts_wait_smoke
- source: storage/topics/bugfixing-1224b/review-independent-118.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: the user in the Bugfixing session, on tickets landed on main but not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
