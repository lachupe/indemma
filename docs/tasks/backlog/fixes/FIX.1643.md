---
id: "FIX.1643"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The player reads both."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
---

# FIX.1643 — Messages told to the status line reach no player, and #createticket's answer is not in the Log
## Goal and scope

Request: the user, 2026-12-24: "Keep working on testing and fixing"; found on the stand-in MUME at e37341fe08.
Seen: ui.tell() (43 call sites) ends in StatusNotice.told, which only the inspector hears; #createticket answers with write_notice (Main, Info), so the compact Log shows nothing.
Outcome: The player reads both.

## Acceptance

- The player reads both.

## Validation

A smoke of the reported case, then the stand-in play test.

## Decisions and evidence

Pictures and notes: storage/play-testing-1224/findings.md.
