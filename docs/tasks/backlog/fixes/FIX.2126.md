---
id: "FIX.2126"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "a roofed room whose words state daylight is at least as bright by day as a silent room with a window; dim, dappled and dark words keep their order"}
topic_plan: "self"
fast_check: "lighting_smoke"
deep_check: "before and after pictures of four rooms"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "20fe481bb6ff", "verdict": "land", "check": ["lighting_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-98.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "mume3d-bf-1787"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1228g@0065408d54e278d2965c982dbf2154134416d7ff"
worktree: "mume3d-bf-1776"
stage_note: "PLEASE LAND sent 28 Dec; gate PASSED 5 of 5 + 12 python modules; review 98 LAND; user: would be great"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1776", "branch": "fix/bugfixing-nobake-1228g@0065408d54e278d2965c982dbf2154134416d7ff", "started": "2026-12-28T13:25:50Z"}
---

# FIX.2126 — Rooms described as sunlit are dimmer by day than rooms that only have a window
## Goal and scope

Request: coordinator, 2026-12-28: "Rooms whose words say sunlit are now dimmer (0.38) than silent rooms with a window
(0.524). That is backwards. [...] a stated daylight gives at least what a window gives."
Outcome: by day a roofed room whose own words state daylight is lit inside at least as brightly as a room with a window
and no word about light. Words stating dim, dappled or dark, DARK rooms and the night are unchanged.
Depends on: FIX.1949 (the window light).
Constraints: ADR 0563 (its ruling that the window share is not bounded by a sunlit room is what this changes), ADR 0504.

Fact and owner: `room.daylight`, `src/runtime/render/map_lighting.gd:own_daylight`.

## Acceptance

- By day a roofed room with stated daylight has at least the ambient light of the same room with only a window.
- A room with stated dim, dappled or dark light, a DARK room and every room by night look as before.
- Before and after pictures of four rooms.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Decisions and evidence

28 Dec: pictures accepted by the Bugfixing session (storage/topics/bugfixing-1224b/2126-sheet.png): 2430, 1835 and 9168 a little lighter and cooler at noon, night and the control rooms unchanged. The user has not seen them yet. Branch fix/2126-stated-daylight-1228 @ 20fe481bb6 on FIX.1949; gate and review 98 next. If the user says no, the 28 Dec section of ADR 0563 is withdrawn.

## Independent review 2026-12-28 · 20fe481bb6ff · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 20fe481bb6ff
- verdict: land
- check: lighting_smoke
- remaining: The gate's result, the user's look at storage/topics/bugfixing-1224b/2126-sheet.png, and FIX.1949 landed first.
- source: storage/topics/bugfixing-1224b/review-independent-98.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

Cause: _stand in map_lighting.gd gave the window share only to a room lit by its window alone; told daylight and open roof got none. 120 rooms (105 told daylight, 15 with an open roof), all separately drawn. Red run 1228-053627-1647454 (0.38 against 0.524), green 1228-054028-1675913.

## Decisions and evidence

28 Dec: landing gate PASSED on 20fe481bb6 (6 of 6 and 12 Python modules, 252 s, run 1228-065152-2365614).

## Decisions and evidence

28 Dec, the user, asked with 2126-sheet.png: "would be great". Accepted. On main as fix/bugfixing-nobake-1228g @ 0065408d54, gate running, no bake.

## Independent review 2026-12-28 · 20fe481bb6ff · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 20fe481bb6ff
- verdict: land
- check: lighting_smoke
- source: storage/topics/bugfixing-1224b/review-independent-98.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
