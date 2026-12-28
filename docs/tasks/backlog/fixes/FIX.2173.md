---
id: "FIX.2173"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
review: {"reviewer": "small-fixes-review", "model": "claude-opus-5-6", "day": "2026-12-28", "sha": "e210bf335bf8", "verdict": "land", "check": ["window_escape_smoke"], "source": "<storage>/readings/hardening-five-1227/review-2115-2146.md", "topic": {}, "recorded_by": "1d3cc1f5-008d-4257-be83-b46dd4ebb562"}
verification: {"test": "window_escape_smoke"}
topic_plan: "self"
fast_check: "window_escape_smoke"
deep_check: "none: the smoke drives the real control"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Bugfixing", "Live session bugs"]
stage: "handed-over"
branch: "fix/red-smokes-1228@e210bf335b"
worktree: "mume3d"
stage_note: "PLEASE LAND sent; taken over from Live session bugs 12-28"
assignment: {"session": "Bugfixing", "name": "Bugfixing", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/red-smokes-1228@e210bf335b", "started": "2026-12-28T12:55:54Z"}
---

# FIX.2173 — window_escape_smoke is red on main: the PlaceCard dialog has no Escape route in the test
## Goal and scope

Request: found on 2026-12-28; `window_escape_smoke` was red on main 57462a6cf2. Not reported by the user.
Outcome: the smoke opens the place card (FEAT.633) and closes it with Escape. The game itself already did so.

## Acceptance

- The smoke has a real route for PlaceCard, no exemption.

## Validation

window_escape_smoke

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

## Independent review 2026-12-28 · e210bf335bf8 · small-fixes-review

- reviewer: small-fixes-review
- model: claude-opus-5-6
- day: 2026-12-28
- sha: e210bf335bf8
- verdict: land
- check: window_escape_smoke
- source: <storage>/readings/hardening-five-1227/review-2115-2146.md
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562
