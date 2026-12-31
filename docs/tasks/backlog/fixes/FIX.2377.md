---
id: "FIX.2377"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "98918 north hangs one leaf"}
topic_plan: "self"
fast_check: "tests/test_way_sides_carried.py"
deep_check: "landing gate"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing", "Bugfixing worker (Sonnet)"]
landed: "6858fc9dea35 2026-12-30"
landed_work: "e7424a7aa643"
review: {"reviewer": "Opus reviewer a8fe2488076eb60cc (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "8d1d7c3e9566", "verdict": "land", "check": ["test_way_sides_carried.py"], "remaining": "after the bake: 98918 north open and closed, from both sides, beside the ruined house", "source": "storage/topics/bugfixing-1230/review-305.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "landed": "6858fc9dea35 2026-12-30"}
user_word: {"quote": "Ok, close bugs in verify state.", "day": "2026-12-31", "source": "chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs", "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
closed: "2026-12-31"
---

# FIX.2377 — small_world test map: the west house door has no leaf
## Goal and scope

Request: Found with click_views_smoke, 2026-12-30: the west house door of the small test map has no leaf.
Outcome: A house door whose space has no drawn outside hangs its leaf in the way itself, on real houses too.

## Acceptance

- 98918 north hangs one leaf. (Amended 2026-12-30 by Bugfixing: the small test map's west house door is an entrance whose own model brings its leaf in a real bake; the fixture runs no planes stage, so no leaf there is right.)
- No side with a hidden face changes.

## Validation

tests/test_way_sides_carried.py, click_views_smoke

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

## Found 2026-12-30

click_views_smoke uses the north door instead. Needs a dump of WayRecords.sides_of(catalogue, 1), the row's drawer, faces, leaf.hinge and layout.frame_of(6) to say whether real houses are affected.

## Decisions and evidence

30 Dec: real houses are affected. A house way whose space has no drawn outside gets no seat from bake/ways/way_records.py seat_faces(), so the client hangs no leaf: 98918 north. The cure is a bake input. Dump and plan: storage/topics/bugfixing-1230/2380-findings.md.

## Independent review 2026-12-30 · 8d1d7c3e9566 · Opus reviewer a8fe2488076eb60cc (independent, read only)

- reviewer: Opus reviewer a8fe2488076eb60cc (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 8d1d7c3e9566
- verdict: land
- check: test_way_sides_carried.py
- remaining: after the bake: 98918 north open and closed, from both sides, beside the ruined house
- source: storage/topics/bugfixing-1230/review-305.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Note 2026-12-30

30 Dec, Bugfixing: joined with MAPEDIT.1799 and MAPEDIT.1800 on fix/doors-bake-1230 @ e7424a7aa643f25a7d6baad3cecd60ecfa580028; review 306 LAND, gate PASSED, needs a bake; optional in the bake of 30 Dec 22:00. Missing guard, not urgent: no Python test holds the unseen exclusion in seat_faces().

## Closed by the user, 2026-12-31

> Ok, close bugs in verify state.

Source: chat with the Bugfixing session, 31 Dec about 20:38, after its table of open bugs. Recorded by 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a.
