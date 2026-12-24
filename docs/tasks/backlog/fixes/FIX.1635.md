---
id: "FIX.1635"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Vaeification screenshot rendering"
verification: {"test": "tests/test_verify_tickets.py passes"}
topic_plan: "self"
fast_check: "tests/test_verify_tickets.py"
deep_check: "tool only; the five verify test files"
review: {"reviewer": "fresh Claude Opus reviewer a806badedfc176b53", "model": "claude-opus-5-6", "day": "2026-12-24", "sha": "37573247545e", "verdict": "land", "check": ["test_verify_tickets.py"], "source": "its hand-back report in session 320ea2a0, 2026-12-24", "topic": {}, "recorded_by": "320ea2a0-1d90-43ea-a16d-311497934b40"}
implementers: ["320ea2a0-1d90-43ea-a16d-311497934b40", "Claude Sonnet, session 320ea2a0", "Vaeification screenshot rendering"]
stage: "handed-over"
branch: "fix/verify-night-and-checks-1224@37573247545e1c1d60d68a19d323be3a7c407afe"
worktree: "mume3d-verifyfix"
stage_note: "gate passed; review land"
assignment: {"session": "320ea2a0-1d90-43ea-a16d-311497934b40", "name": "Vaeification screenshot rendering", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d-verifyfix", "branch": "fix/verify-night-and-checks-1224@37573247545e1c1d60d68a19d323be3a7c407afe", "started": "2026-12-24T10:37:21Z"}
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

## Independent review 2026-12-24 · 37573247545e · fresh Claude Opus reviewer a806badedfc176b53

- reviewer: fresh Claude Opus reviewer a806badedfc176b53
- model: claude-opus-5-6
- day: 2026-12-24
- sha: 37573247545e
- verdict: land
- check: test_verify_tickets.py
- remaining: A check dated before the landing is still quoted as current (FIX.903's 12-17 State); not fixed.
- source: its hand-back report in session 320ea2a0, 2026-12-24
- recorded_by: 320ea2a0-1d90-43ea-a16d-311497934b40

## Independent review 2026-12-24 · 37573247545e · fresh Claude Opus reviewer a806badedfc176b53

- reviewer: fresh Claude Opus reviewer a806badedfc176b53
- model: claude-opus-5-6
- day: 2026-12-24
- sha: 37573247545e
- verdict: land
- check: test_verify_tickets.py
- source: its hand-back report in session 320ea2a0, 2026-12-24
- recorded_by: 320ea2a0-1d90-43ea-a16d-311497934b40

## Review note 2026-12-24 (not blocking, outside this ticket's acceptance)

A dated check older than the ticket's landing is still quoted as current: FIX.903's '## State 2026-12-17' predates its landing of 12-20. It is the only such ticket at shots. Read FIX.903's verdict with that in mind.
