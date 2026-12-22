# 0441 — Explicit in-progress and handed-over ticket stages, pickup assignment, and script-only ticket workflow
Status: superseded by 0519
Date: 2026-12-20   Decided by: the user
Tags: process, tickets, sessions, tooling   Tickets: FEAT.693

## Decision

On 20 December 2026 the user clarified that ticket states must explicitly distinguish active work
("in progress", when a session picks up a ticket and starts working on it) from completed handovers
("handed over", when a session finishes and asks the coordinator to land it), that both must appear
separately on the board with session name, worktree, branch, and assigned owner, and that all ticket
work must go through the ticket skills and scripts underneath them.

This revises part of [ADR 0379](0379-reconcile-active-assignments-separately-from-topic-ownership.md):

- Canonical active-work stages are `in-progress` and `handed-over`, replacing the overloaded `fixing`
  and `gate` labels. Legacy values `fixing`, `in_progress`, `gate`, and `handed_over` remain accepted
  as aliases on read and CLI for historical events and concurrent sessions.
- Both CLI (`tools/status.py board`) and web (`tools/status_page.py`) boards separate **In progress**
  and **Handed over** into distinct counts, tiles, phases, and ticket lists showing assigned owner,
  worktree basename, and branch. `/ticket/<ID>` shows Assigned, Session, Worktree, Branch, and Stage note.
- Picking up or handing over a ticket (`tools/task_index.py pickup`, `tools/task_index.py handover`,
  and legacy `stage` routing through the same check) requires and records:
  - session ID and single-line sanitized session name (`status_store.clean_name()`),
  - worktree folder basename (never an absolute path),
  - branch name (not detached `HEAD`),
  - and sets `owner` to the picking-up session (revising ADR 0379's separation of `owner` from active
    assignment on pickup).
- `tools/task_index.py release` clears all stage fields (`stage`, `branch`, `worktree`, `stage_note`,
  `assignment`) and resets `owner: "unassigned"`. Setting a ticket `done` or `superseded` strips all
  stage fields and resets `owner: "unassigned"`. Automated reconciliation releases session-assigned
  `owner` back to `"unassigned"` while preserving unrelated legacy topic owners.
- All ticket work goes through the ticket skills (`indemma-task-records`, `indemma-refine`,
  `indemma-prioritize`, `indemma-review`, `indemma-verify-tickets`, `indemma-acceptance`,
  `indemma-intake-requests`) and underneath them through scripts (`tools/task_index.py
  pickup|handover|release|new|route|set|block|unblock|supersede|note`, `tools/ticket_review.py`,
  `tools/verify_tickets.py`, `tools/accept.py`, `tools/finds.py`, `tools/status.py`). Never hand-edit
  ticket frontmatter or stage fields.

## Consequences

- `tools/task_index.py check` flags closed records with leftover stage fields, `worktree` values that
  are not folder basenames, and active `in-progress`/`handed-over` records missing `branch`, `worktree`,
  `owner`, or `assignment(session, name)`.
- Rollout writes `in-progress`/`handed-over` to `ledger` only after the code branch supporting them
  lands on `origin/main`, so the running status board and landing tools remain consistent throughout.
