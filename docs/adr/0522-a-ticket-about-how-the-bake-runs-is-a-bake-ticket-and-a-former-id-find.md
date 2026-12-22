# 0522 — A ticket about how the bake runs is a BAKE ticket, and a former id finds the ticket that holds it now
Status: accepted (point 3: proposed by Orga)
Date: 2026-12-22   Decided by: the user
Tags: tickets, bake, process, tooling   Tickets: FEAT.721

## Evidence
The user, 2026-12-22, in the Bake session:

> I'd say, rename all bake performance tickets to BAKE, and tell orga session to add one moreticket category to the board.
> Everything that is only concerned with bake speed and bake quality, not runtime.

## Context
Bake work was spread over PERF, FEAT and FIX. An id stands in branches, `Fixes:` trailers, commits and code, and the landing
found a ticket by its live id only, so a renamed ticket would have landed unclosed. One record of a kind older tools do not
know stops every ticket command of their checkout ("invalid task metadata").

## Decision
1. The kind `bake`: ids BAKE.n, folder docs/tasks/backlog/bake, its own row on the board and group on the acceptance page. A
   ticket is BAKE when all its work is in how the bake runs: speed, what it makes again and why, steps, checks, faults. How a
   place looks, the game at runtime, and the landing, gate and test tools are not.
2. Numbers start at 101, and only three or more digits are a BAKE ticket: BAKE.1 to BAKE.22 are draft names of the bake review of
   2026-10-28 (FEAT.133) that code and records still say. They stay as they are, since a change in code wakes bake steps.
3. Closing (a proposal by Orga, it adds to ADR 0521): a BAKE ticket closes on its measured number or on the named check its review
   gives. The user's words cover speed and quality: a number proves speed, a test proves what the bake makes. The reviewer names
   the one that fits. All else in ADR 0521 holds.
4. A ticket gets an id of another kind only through `tools/task_index.py rename ID --kind=KIND`, in one records commit. The old id
   goes into `renamed_from` and is never given out again. Finished tickets keep their id.
5. A former id finds the ticket that holds it now, everywhere: commands, `Fixes:` and `Root:` trailers, "Covered by" lines, plans, the
   board and its events. A live id wins, and an id two records claim finds nothing.
6. One file owns the kinds and the id pattern, tools/ticket_ids.py. No other tool or test keeps a list.
7. A checkout leaves out a ticket whose kind, id prefix and folder are all unknown to it, and `check` and the board count them. An
   unknown kind beside a known prefix or folder is a damaged record and is refused.

## Why
Resolving old ids in one place spares every branch, commit and document a change at the moment of a rename.

## Consequences
- Tools older than this commit still refuse a bake record. The first one is made only when the board, the landing and the
  worktrees at work hold this commit.
- The user's quotes, dated lines, decisions and finished tickets keep the old ids.
- A branch name gives a BAKE ticket only as `bake/101` or `bake-101`, three digits, because four digits there are a date.
- A bake fault leaves the FIX count of ADR 0417's order when it becomes BAKE. In that order BAKE stands beside PERF until the user says otherwise.

## Sources
FEAT.721; the Bake session's list and requests of 2026-12-22; tests/test_ticket_ids.py.
