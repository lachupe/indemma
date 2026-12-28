---
id: "FIX.2133"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The size sdraw group foresees equals the size the new layout draws"}
topic_plan: "self"
fast_check: "room_moves_smoke"
deep_check: "quick gate landing"
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "cc520f8ed963 2026-12-28"
landed_work: "e8dffe2b7985"
review: {"reviewer": "Opus reviewer a724ad09cffbd17aa (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "cc520f8ed963", "verdict": "land", "check": ["room_moves_smoke"], "source": "storage/bugfixing-ten-1227/review-three.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "cc520f8ed963 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.2133 — sdraw group says a nested miniature's footprint does not hold it when it does (tools/edit/ops_groups.gd)
## Goal and scope

Request: found by the independent review of FIX.1951, 2100 and 2111 on 2026-12-28 (storage/bugfixing-ten-1227/review.md on the laptop); the user the same day: "File and fix. Write the tickets, then fix all three here, with review and tests"
Outcome: `sdraw group` says a nested miniature loses its shape only when it does, with the size it will really be drawn at, and writes no scale it does not need.
Cause: nested_footprint() hands fitted_basis() a size in cells and that divides it by Grid.SIZE again.

## Acceptance

- The size the tool foresees for the Small Street in Hobbiton's square equals the size the new layout draws it at, and the message names that size.

## Validation

room_moves_smoke with --map (parked, named by hand)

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

## Independent review 2026-12-28 · cc520f8ed963 · Opus reviewer a724ad09cffbd17aa (independent, read only)

- reviewer: Opus reviewer a724ad09cffbd17aa (independent, read only)
- model: opus
- day: 2026-12-28
- sha: cc520f8ed963
- verdict: land
- check: room_moves_smoke
- source: storage/bugfixing-ten-1227/review-three.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
