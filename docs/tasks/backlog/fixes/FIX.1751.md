---
id: "FIX.1751"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Picture run with #view NAME:13343:eyes:0 completes without timeout and fast test covers rooms_ready cause"}
topic_plan: "self"
fast_check: "fast test of rooms_ready cause"
deep_check: "capture of 13343 and 13355"
landed: "ce7d1845e04f 2026-12-26"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "fixer-1751"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "049c22b380", "verdict": "land", "check": ["capture_console_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "ce7d1845e04f 2026-12-26", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-27"
---

# FIX.1751 — A picture run waits forever in the House of Mirdain (13343): rooms_ready never comes though nothing is busy
## Goal and scope

Request: found by a picture run of the Bugfixing session, 2026-12-25, on a branch and again on main @ 7f443584cd.
Outcome: the room reports that it is ready as every other one does.

## Acceptance

- A picture run with `#view NAME:13343:eyes:0` ends with a picture, not "nothing moved for 120 s; waiting for rooms_ready".
- If rooms_ready can fail for a reason the busy list does not name, the list names it.

## Validation

A picture run of 13343 and of 13355 (ready after 0.1 s on the same run); a fast test of the cause once it is known.

## Decisions and evidence

`busy` is empty in every field (pending 0, plans 0, waking 0, barriers, land, camera false) and rooms_ready stays false, from the eyes and from above.
Not known: whether a player standing there sees anything missing.
Log: storage/rented/results/main-1225-221132-787345.

## Independent review 2026-12-25 · ce7d1845e0 · reviewer-1751-cc02761f

- reviewer: reviewer-1751-cc02761f
- model: Gemini
- day: 2026-12-25
- sha: ce7d1845e0
- verdict: land
- check: capture_console_smoke
- source: storage/topics/bugfixing-1225-b1/review-FIX.1751.md
- recorded_by: unregistered

## Independent review 2026-12-25 · b9313a076d · reviewer-1751-cc02761f

- reviewer: reviewer-1751-cc02761f
- model: Gemini
- day: 2026-12-25
- sha: b9313a076d
- verdict: land
- check: capture_console_smoke, architecture_smoke
- source: storage/topics/bugfixing-1225-b1/review-FIX.1751.md
- recorded_by: unregistered

## Independent review 2026-12-26 · b9313a076d88 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: b9313a076d88
- verdict: land
- check: capture_console_smoke
- remaining: HeadlessWorld.view_drawn does not check the current room after a refused request_room.
- source: storage/topics/bugfixing-1224b/review-independent-1751.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · ce7d1845e0 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: ce7d1845e0
- verdict: land
- check: capture_console_smoke
- remaining: picture run of 13343 and 13355
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Pictures on main 27 Dec

13343 and 13355 both finish in a picture run, no wait. (main 049c22b380, storage/topics/bugfixing-1224b/seen-close-3.png; seen by the session Bugfixing.)

## Independent review 2026-12-27 · 049c22b380 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 049c22b380
- verdict: land
- check: capture_console_smoke
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
