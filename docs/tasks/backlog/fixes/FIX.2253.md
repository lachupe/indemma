---
id: "FIX.2253"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "UX & UI"
verification: {"test": "window_place_popup_smoke passes at 1280x720 and 1600x900"}
topic_plan: "self"
fast_check: "window_place_popup_smoke, window_move_resize_smoke"
deep_check: "landing gate"
review: {"reviewer": "indemma-reviewer agent (fresh context, read-only)", "model": "inherit", "day": "2026-12-29", "sha": "228bb1d7da", "verdict": "land", "check": ["window_place_popup_smoke", "window_move_resize_smoke"], "source": "storage/topics/ux-ui/review-open-tickets-1229.md", "topic": {}, "recorded_by": "140bbc14-855d-4f52-bd66-7b31a4632148"}
implementers: ["140bbc14-855d-4f52-bd66-7b31a4632148", "UX & UI"]
stage: "handed-over"
branch: "fix/ux-open-tickets-1229@228bb1d7da0646f69b8e4ca83ab9daf60e808e24"
worktree: "mume3d-ux-fixes"
stage_note: "FIX.2253 LAND review + gate PASSED 6/6 smokes, 12/12 python; handed to coordinator"
assignment: {"session": "140bbc14-855d-4f52-bd66-7b31a4632148", "name": "UX & UI", "machine": "archalpha", "worktree": "mume3d-ux-fixes", "branch": "fix/ux-open-tickets-1229@228bb1d7da0646f69b8e4ca83ab9daf60e808e24", "started": "2026-12-29T09:27:00Z"}
---

# FIX.2253 — The map requests page opens 8 pixels too short (window_place_popup_smoke red on main since nb10)
## Goal and scope

Request: found by the landing gate of feat/share-choices-1228 (2026-12-29); not a player report.
Outcome: the dialog opens as tall as its words need. On main 00cbffb4b0 MapRequestsPage opens 560x587 while its contents need 595, at 1280x720 and 1600x900; it passed on a branch from before nb10 (17a4e87aea). Runs: storage/rented/results/main-1229-041153-3818124 and feat-share-choices-1228-1229-041153-3818130. No theme, font or WindowPlace change lies between the two; the cause is not known.
Depends on: none
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `MapRequestsPage` and any autowrap `AcceptDialog` opened through `WindowPlace.popup()` opens at least as tall as its settled `get_contents_minimum_size()` at `1280x720` and `1600x900`.
- `window_place_popup_smoke` and `window_move_resize_smoke` pass with no clipped content or regressions.

## Validation

- `tests/window_place_popup_smoke.gd`
- `tests/window_move_resize_smoke.gd`
- `tools/quick_gate.sh --landing`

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

## Independent review 2026-12-29 · 228bb1d7da · indemma-reviewer agent (fresh context, read-only)

- reviewer: indemma-reviewer agent (fresh context, read-only)
- model: inherit
- day: 2026-12-29
- sha: 228bb1d7da
- verdict: land
- check: window_place_popup_smoke, window_move_resize_smoke
- source: storage/topics/ux-ui/review-open-tickets-1229.md
- recorded_by: 140bbc14-855d-4f52-bd66-7b31a4632148
