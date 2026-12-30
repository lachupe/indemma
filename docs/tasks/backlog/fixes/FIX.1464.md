---
id: "FIX.1464"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "120682 has the walls its own words name and ransacked houses are drawn worn"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "tests/test_readings_materials.py, tests/test_kit_house.py"
deep_check: "Look at 120682 after the bake"
track: "House kit track"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit", "House kit worker"]
landed: "1975294f312c 2026-12-30"
landed_work: "ba3f8c9c9bf9"
review: {"reviewer": "closing-reviewer-1229", "day": "2026-12-29", "sha": "73d3f1d8b616", "verdict": "land", "check": ["test_readings_materials.py", "test_kit_house.py"], "source": "storage/topics/house-kit-tickets-1229/closing-review.md", "topic": {}, "recorded_by": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "landed": "1975294f312c 2026-12-30"}
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.1464 — The ransacked farmhouse 120682 reads earth walls from the cellar below, and defiled is no worn state
## Goal and scope

Request: found by the houses-everywhere survey, 2026-12-22 (House kit).
Outcome: 120682 takes its walls from the cellar under it (earth); its own words name a ransacked farmhouse. The state "defiled" is missing among the worn states, so ransacked houses look kept. storage topics/feat-633/review-43/claude-1221/everywhere.md section 8.
Depends on: none

## Acceptance

- 120682 has the walls its own words name.
- A house whose words say ransacked, defiled or looted is drawn worn.

## Validation

tests/test_readings_materials.py and tests/test_kit_house.py (named by the review of 2026-12-24); a look at 120682 after the bake.

Capture rooms: 120682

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

## Independent review 2026-12-24 · 63065fc2d7d2 · fresh reviewer, 24 Dec

- reviewer: fresh reviewer, 24 Dec
- day: 2026-12-24
- sha: 63065fc2d7d2
- verdict: land
- check: test_readings_materials.py, test_kit_house.py
- source: storage/topics/feat-633/review-43/claude-1221/review-house-tickets-1224.md
- recorded_by: 1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a

## Independent review 2026-12-29 · 73d3f1d8b616 · closing-reviewer-1229

- reviewer: closing-reviewer-1229
- day: 2026-12-29
- sha: 73d3f1d8b616
- verdict: land
- check: test_readings_materials.py, test_kit_house.py
- source: storage/topics/house-kit-tickets-1229/closing-review.md
- recorded_by: bc410bdf-7d74-5f6b-bc84-caa0fd7f992c

## House kit check 2026-12-30

Fixes 73d3f1d8b6 and 1975294f31 are on main. Farmhouse 120682 has its log walls in tonight's world; two independent reviews said land.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
