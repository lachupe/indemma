---
id: "FIX.1494"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "mume-9f"
verification: {"scenario": "At a hidden prompt the terminal shows every acting command by its word alone; at an open prompt as today"}
topic_plan: "self"
fast_check: "inspector_smoke"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "7bd0d6ccd01c", "verdict": "land", "check": ["inspector_smoke"], "source": "<storage>/topics/bugfixing-1223/review-client2.md; the reviewer judged the code good at 8c5328884f and asked for an own branch on PERF.212 with inspector_smoke green; 7bd0d6ccd0 is those two commits on main, smoke green", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "Sonnet worker of the Bugfixing session", "mume-9f"]
stage: "handed-over"
branch: "fix/1494-hidden-prompt-1223@7bd0d6ccd01c9e0ec3286476337ed6b41e485303"
worktree: "mume3d-bf-1494"
stage_note: "Reviewed LAND; inspector_smoke and the landing gate green on the rented machine."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-1494", "branch": "fix/1494-hidden-prompt-1223@7bd0d6ccd01c9e0ec3286476337ed6b41e485303", "started": "2026-12-23T22:46:30Z"}
---

# FIX.1494 — Inspector: at a hidden prompt an attached session's call can show a pass phrase in the terminal
## Goal and scope

Request: none from the user. Found by the independent review of FEAT.720, 2026-12-22 (`<storage>/play-server/review/findings-720-third.md`, "Fourth look").
Outcome: while MUME hides what is typed, the terminal shows only the word of a visitor's command, for every acting command. Today `call link.send_command ["PHRASE"]` is written out in full (`shown_as()` in `src/runtime/app/inspector_attach.gd`: `TYPING` lacks `call`, `set`, `feed`). The phrase is masked in answers and saved files, until the developer options go off and on again.
Depends on: FEAT.720 on main
Constraints: developer options only; no wall against a program of the same user (FEAT.720, "Decisions and evidence").

Fact and owner: client.inspector, `src/runtime/app/inspector.gd`

## Acceptance

- At a hidden prompt every command in `ACTING` is shown by its word alone; at an open prompt as today.

## Validation

- `inspector_smoke`: with the echo off, `call` with a phrase leaves it neither in the terminal nor in a file saved after the options went off and on.

## Decisions and evidence

May wait, also from that review: `send look` at a hidden prompt masks every "look" until the options go off; a phrase of digits alone can leave an invalid line in `wire.jsonl`.

## Handoff / resume

Updated: 2026-12-22 Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: fix after FEAT.720 has landed
Blockers / unverified: none

## Held 2026-12-23

Commit 5c57ab6b4a is ready; held until PERF.212 (perf/idle-scans-1223) has landed, at Performance's request.

## Independent review 2026-12-23 · 7bd0d6ccd01c · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 7bd0d6ccd01c
- verdict: land
- check: inspector_smoke
- source: <storage>/topics/bugfixing-1223/review-client2.md; the reviewer judged the code good at 8c5328884f and asked for an own branch on PERF.212 with inspector_smoke green; 7bd0d6ccd0 is those two commits on main, smoke green
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
