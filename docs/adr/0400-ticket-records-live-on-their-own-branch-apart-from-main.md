# 0400 — Ticket records live on their own branch, apart from main
Status: accepted
Date: 2026-12-16   Decided by: the user
Tags: process, tickets, tooling   Tickets: FEAT.648

## Evidence

The user, 2026-12-16, after a day of records-only branches waiting hours behind a bake package in the landing queue:
"Why cant we merge changes like tickets status change parallel to the code? Shall we may be do it like beads proposes -
keep tickets on a branch?" Offered a fast lane for records-only landings or a beads-style ticket branch, with the pros
and cons of both, the user decided: "Commits can and must still mention which ticket they close. Move tickets onto their
own branch."

## Decision

The ticket records (docs/tasks) move off main onto their own branch. A status change, a stage, a handoff note or an
acceptance result is a commit there, written at once, never queued behind code or a bake. Commits on main still name the
ticket they close (the `Fixes: ID` trailer stays required); a landing turns that trailer into the ticket's state change on
the ticket branch.

## Why

Ticket changes are not bake inputs and do not need the code's gate; holding them in the landing queue delayed the user's
acceptance page by hours and made every records change a branch, a hand-over and a landing.

## Consequences

Every reader and writer of docs/tasks moves to the ticket branch in one change (FEAT.648; no staged migration): the
board, tools/task_index.py, land.sh's trailer handling, verify_tickets.py, accept.py, the docs and gate checks. The
design (branch name, how checkouts read it, the merge rule for parallel writers, the link from a landing to its ticket)
is FEAT.648's first step. ADRs and plans stay on main.
