---
id: "FIX.1646"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Each text names the path that exists."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
---

# FIX.1646 — Texts name menu paths that no longer exist
## Goal and scope

Request: the user, 2026-12-24: "Keep working on testing and fixing"; found on the stand-in MUME at e37341fe08.
Seen: Game > Data collection program (data_program_dialog, map_requests_page), Game > Play online (start_controller), Game > Profile (profiles_controller), Game > Key hints (command_runner). The Game menu holds none of them.
Outcome: Each text names the path that exists.

## Acceptance

- Each text names the path that exists.

## Validation

A smoke of the reported case, then the stand-in play test.

## Decisions and evidence

Pictures and notes: storage/play-testing-1224/findings.md.

## Check

menu_smoke (texts_name_entries_that_exist).
