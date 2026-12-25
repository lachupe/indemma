---
id: "FIX.1751"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "fixer-1751"
verification: {"scenario": "Picture run with #view NAME:13343:eyes:0 completes without timeout and fast test covers rooms_ready cause"}
topic_plan: "self"
fast_check: "fast test of rooms_ready cause"
deep_check: "capture of 13343 and 13355"
review: {"reviewer": "reviewer-1751-cc02761f", "model": "Gemini", "day": "2026-12-25", "sha": "b9313a076d", "verdict": "land", "check": ["capture_console_smoke", "architecture_smoke"], "source": "storage/topics/bugfixing-1225-b1/review-FIX.1751.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["fixer-1751"]
stage: "handed-over"
branch: "fix/1751-mirdain-ready-1225@b9313a076d"
worktree: "mume3d-bf-1751"
stage_note: "ready for coordinator; runtime code only"
assignment: {"session": "fixer-1751", "name": "fixer-1751", "machine": "archalpha", "worktree": "mume3d-bf-1751", "branch": "fix/1751-mirdain-ready-1225@b9313a076d", "started": "2026-12-25T22:58:46Z"}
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
