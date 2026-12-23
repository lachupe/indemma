---
id: "FIX.1494"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "At a hidden prompt the terminal shows every acting command by its word alone; at an open prompt as today"}
topic_plan: "self"
fast_check: "inspector_smoke"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing"]
stage: "in-progress"
branch: "fix/1491-1494-1450-client-1223"
worktree: "mume3d-bf-tasks"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-tasks", "branch": "fix/1491-1494-1450-client-1223", "started": "2026-12-23T16:58:52Z"}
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
