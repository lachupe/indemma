# 0400 — Ticket records live on their own branch, apart from main
Status: superseded by 0519
Date: 2026-12-16   Decided by: the user
Tags: process, tickets, tooling   Tickets: FEAT.648
Amended: 2026-12-18 (the user: records are tickets, docs and ADRs)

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

## Amendment 2026-12-18 — records, not only tickets; nothing blocks the records branch

Evidence: the user, 2026-12-18, after 38 records-only landings waited hours behind a bake: "tickets, docs, adr are on a
branch - MUST BE. Nothing blocks pushing on this branch - IF SOMETHING DOES, KILL IT".

Decision: the records branch carries the tickets (docs/tasks), the ADRs (docs/adr), the plans (docs/plan) and the decisions
summary (docs/decisions); TODO.md and the pipeline view are views generated from them, never committed. "ADRs and plans stay
on main" above is superseded. The branch is `ledger` (`records/*` and `tickets/*` are taken by sessions' branch names, and git
cannot hold `records` beside them). A records write is a commit on top of origin/ledger and a push, at once (tools/records.py,
the one reader and writer): no hand-over, no gate, no landing queue, and no lock a bake or a landing holds; a lost push race
fetches and builds the commit again; a ticket changed on both sides merges field by field: a field both changed is settled by this checkout's
edit (status never moves back) and the settlement is told; other records merge by lines (ADR INDEX.md by entry), and the
same lines changed twice keep this side's text in .records.kept and publish the rest: nothing is lost. Everything code, the bake or a test reads stays on
main (FEAT.648 lists it). A commit on main still names the ticket it closes (`Fixes: ID`); land.sh refuses a trailer naming a
ticket no record holds and, after its push, writes the named tickets' stages on the records branch.

