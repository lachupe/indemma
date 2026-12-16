---
id: "FEAT.648"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.648 — Tickets on their own branch: ticket records leave main; commits still name the ticket they close
## Goal and scope

Request: the user, 2026-12-16: "Why cant we merge changes like tickets status change parallel to the code? Shall we may be
do it like beads proposes - keep tickets on a branch?" After the fast lane and the ticket branch were compared (pros and
cons in the session): "Commits can and must still mention which ticket they close. Move tickets onto their own branch."
Outcome: docs/tasks leaves main and lives on its own branch; a ticket change is written there at once by any session or
tool, never through the code landing queue; commits on main keep naming the ticket they close (`Fixes: ID`), and a landing
turns that into the ticket's state change. ADRs and plans stay on main.
Depends on: none.
Constraints: ADR 0400 (this decision); no staged migration (rip out the old path in the same change); one owner for reading
and writing ticket records; the user's acceptance page applies results without a landing.

Fact and owner: new: tickets.store (the ticket branch reader and writer), owner to be named by the design.

## Acceptance

- A ticket status or stage change from any session reaches the ticket branch in seconds, while a bake package runs.
- No ticket record remains on main; every tool that read docs/tasks (board, task_index.py, land.sh, verify_tickets.py,
  accept.py, the docs and gate checks, TODO.md and pipeline pages) reads the ticket branch, on arch and on the laptop.
- A commit landing on main with `Fixes: ID` moves that ticket to its next stage on the ticket branch; a landing whose
  trailer names an unknown ticket is refused.
- Two sessions writing different tickets at once both land; two writing the same ticket get a clear refusal or a merge,
  never a silent loss.
- Applying the acceptance page's results needs no code landing.

## Validation

Python tests for the ticket store (read, write, parallel writers, trailer -> stage), test_project_audit, the gate's
ticket checks; one trial on arch with a bake package running and a status change landing beside it.

## Decisions and evidence

- The user decided the ticket branch over the fast lane, 2026-12-16 (ADR 0400).
- Design first (step 1): inventory every reader and writer of docs/tasks; branch name; how checkouts read it (worktree,
  git show, a fetch per read); the merge rule for parallel writers; the landing trailer link; TODO.md and generated pages;
  then a Fable review of the design (long-reaching), then one build.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing; ADR 0400 recorded
Validation: none
Next action: the design study (inventory and proposal), then Fable's review
Blockers / unverified: none
