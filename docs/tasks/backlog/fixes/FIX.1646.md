---
id: "FIX.1646"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "play testing"
verification: {"scenario": "Each text names the path that exists."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
stage: "in-progress"
branch: "fix/menu-paths-ticket-reply-1224"
worktree: "mume3d-ui-texts"
assignment: {"session": "04e012fb-be8c-5c49-bc41-615bb09e7e19", "name": "play testing", "machine": "archalpha", "worktree": "mume3d-ui-texts", "branch": "fix/menu-paths-ticket-reply-1224", "started": "2026-12-24T12:05:24Z"}
implementers: ["04e012fb-be8c-5c49-bc41-615bb09e7e19", "play testing"]
review: {"reviewer": "Sonnet reviewer subagent", "day": "2026-12-24", "sha": "73221c78e4", "verdict": "land", "check": ["menu_smoke"], "source": "subagent a58afde601a62a94c, second report", "topic": {}, "recorded_by": "04e012fb-be8c-5c49-bc41-615bb09e7e19"}
---

# FIX.1646 — Texts name menu paths that no longer exist
## Goal and scope

Request: the user, 2026-12-24: "Keep working on testing and fixing"; found on the stand-in MUME at e37341fe08.
Seen: Game > Data collection program (data_program_dialog, map_requests_page), Game > Play online (start_controller), Game > Profile (profiles_controller), Game > Key hints (command_runner). The Game menu holds none of them.
Outcome: Each text names the path that exists.

## Acceptance

- Each text names the path that exists.

## Validation

menu_smoke (texts_name_entries_that_exist).

## Decisions and evidence

Pictures and notes: storage/play-testing-1224/findings.md.

## Check

menu_smoke (texts_name_entries_that_exist).

## Independent review 2026-12-24 · 73221c78e4 · Sonnet reviewer subagent

- reviewer: Sonnet reviewer subagent
- day: 2026-12-24
- sha: 73221c78e4
- verdict: land
- check: menu_smoke
- source: subagent a58afde601a62a94c, second report
- recorded_by: 04e012fb-be8c-5c49-bc41-615bb09e7e19
