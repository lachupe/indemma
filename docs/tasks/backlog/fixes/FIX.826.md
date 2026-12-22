---
id: "FIX.826"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "906d10c92585 2026-12-03"
proven: "fa86f0f1d26a 2026-12-04 test_play_no_core_dump.py"
closed: "2026-12-04"
---

# FIX.826 — A crashed game closes at once: no core dump for the play game (ulimit -c 0 in the launcher and run.sh's play path)
## Goal and scope

The user's game crashed at 00:53:41 on 2026-12-03 (FIX.818) and its core dump ran until 00:58:27: 4 m 46 s the user saw as a frozen window (Fable's analysis <storage>/fable-1203-crash/ANALYSIS.md, sections 1, 2, 6; the coordinator confirmed in the journal).

A crashed game must close at once. Core dumps off for the play game: `ulimit -c 0` in the launcher's start of the game
and run.sh's play path (tests and developers keep theirs when they ask); Godot's own backtrace in the log stays.

## Acceptance

- A crash in the play game closes its window within a second; the log keeps the backtrace.

## Validation

a smoke that crashes a child game on purpose and times its exit.

## Decisions and evidence

- Order (the coordinator, 2026-12-03): FIX.818 first, then ADR 0223 slices 1-2, ahead of FIX.817 and the feed's slice b.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: after the network crash guards
Blockers / unverified: none

## Proof (2026-12-04, verify backlog)

The landing commit 906d10c92 added the test that holds the rule: tests/test_play_no_core_dump.py.
