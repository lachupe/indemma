---
id: "FIX.1635"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_verify_tickets.py passes"}
topic_plan: "self"
fast_check: "tests/test_verify_tickets.py"
deep_check: "tool only; the five verify test files"
---

# FIX.1635 — Ticket pictures: a night plan sets the hour to night, and the judge does not see the ticket's newest check
## Goal and scope

Request: the user, 2026-12-24, asked "Fix the night-time setup and give the judge each ticket's latest check?": "Fix both".
Outcome: a process phrase ("the night plan", "last night", "night run") sets no night hour for a ticket's pictures; the judge brief and ticket.md carry the record's newest dated `## Checked`, `## Evidence check` or `## State` section; the unchanged-room line then asks for a retake where that section says nothing needed to change. `apply` still refuses a pass for unchanged rooms.

Fact and owner: tools/verify_tickets.py (setups_of, latest_check).

## Acceptance

- FIX.903's words plan no `#hour 22`; "at night", "night sky", "dusk" still do.
- The judge brief and ticket.md of a ticket with a dated check quote the newest one and no older one.

## Validation

tests/test_verify_tickets.py

## Handoff / resume

Commit: 811deac37f on fix/verify-night-and-checks-1224.
