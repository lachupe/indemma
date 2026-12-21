# 0519 — Records live on the ledger branch, tools write every state, and pickup names who is working
Status: accepted
Date: merged 2026-12-21; decisions 2026-12-09 to 2026-12-20   Decided by: the user
Tags: process, tickets, sessions, landing, tooling   Tickets: FEAT.583, FEAT.627, FEAT.648, FEAT.693, FIX.1169, FIX.1189

## Evidence
> Tickets actual state in the ticket. (2026-12-09, 0306)
> Commits can and must still mention which ticket they close. Move tickets onto their own branch. (2026-12-16, 0400)
> tickets, docs, adr are on a branch - MUST BE. Nothing blocks pushing on this branch - IF SOMETHING DOES, KILL IT (2026-12-18, 0400)

## Context
Where work stood lived in sessions' heads, so the user asked every session the same questions (0306). 38 records-only
landings waited hours behind a bake (0400).

## Decision
**Records** (from 0400)
- The branch `ledger` carries the tickets (docs/tasks), the ADRs (docs/adr), the plans (docs/plan) and the decisions summary
  (docs/decisions). TODO.md and the pipeline view are generated, never committed. Everything code, the bake or a test reads
  stays on main.
- A records write is a commit on origin/ledger and a push, at once, through `tools/records.py`, the one reader and writer: no
  hand-over, no gate, no landing queue, and no lock a bake or a landing holds. A lost push race fetches and builds again.
- A ticket changed on both sides merges field by field. A field both changed takes this checkout's edit, status never moves
  back, and the settlement is told. Other records merge by lines, ADR INDEX.md by entry. Lines changed twice keep this side's
  text in `.records.kept` and publish the rest.
- A commit on main names the ticket it closes with `Fixes: ID`. `land.sh` refuses a trailer naming a ticket no record holds
  and, after its push, writes the named tickets' stages on `ledger`.
- A branch that a ticket record names lands only with a `Fixes:` or `Root:` trailer; hand-over and landing refuse it otherwise
  (from 0398).

**Events** (from 0306)
- The ticket record is the one owner of its stage; events only say what the tools did.
- What happens to a branch, ticket, landing or machine is an event in the private state repository, written by the tool that
  did it. No agent writes an event by hand, except `tools/status.py hello` for its own role and topics.
- Each machine appends only to its own files. The board and the lost-items report are computed, never stored. A tool that
  changes where a branch or ticket stands writes its event from the start. A tool run in a repository whose origin is not the
  project's writes nothing.
- A topic is a record with a priority, a lead session and a state; the goals and roadmap pages are generated from the topic
  records (a later slice of FEAT.583).

**Working on a ticket** (from 0441)
- Active stages are `in-progress` and `handed-over`. `fixing`, `in_progress`, `gate` and `handed_over` are read as aliases.
  The boards show the two apart, with owner, worktree basename and branch; the ticket page adds session and stage note.
- `tools/task_index.py pickup` and `handover` require and record session ID, clean session name, worktree basename (never an
  absolute path) and branch (never detached), with machine and start (from 0379), and set `owner` to the picking-up session.
- `release` clears all stage fields and resets `owner: "unassigned"`; so does `done` or `superseded`.
- All ticket work goes through the ticket skills and their scripts. Never hand-edit ticket frontmatter or stage fields.
- `tools/task_index.py check` flags closed records with stage fields, worktree values that are not basenames, and active records
  without branch, worktree, owner or assignment.

**Reconciling assignments** (from 0379)
- Topic responsibility, ticket ownership and current work are separate. A new pickup replaces an old one. Board changes apply
  only to the matching ticket revision or assignment. Stage and status holds are independent; clearing a stage lifts no other
  hold.
- While online and assigned, the service checks main, stage, worker and session changes on refresh and again after 15 minutes.
  It warns the assignee after 24 hours of inactivity and releases after 72 hours, only with current, safe evidence. A merged,
  recorded gate without a completion marker can release earlier. A merge alone never closes, verifies or accepts a ticket.
- Active sessions, worker review, queued work, hand-overs, holds and local changes are respected. A session that ends with
  unfinished work, or unsafe evidence, shows the issue and sends the coordinator at most one request per assignment. Work and branch stay intact; check again before release.
- The board and worker admission use a release at once; the next landing clears a still-matching record after another
  safety check. Automated release
  resets a session-assigned owner and keeps unrelated legacy topic owners (from 0441). Eligibility grants no dispatch authority.
- A failed verdict, broken acceptance or unmet bake statement records the finding, clears obsolete proof and returns the ticket
  to the open backlog, keeping landing, history and findings. Retakes stay at shots. Refused or stale proof is no verdict.
  The next attempt needs an explicit pickup.

## Why
Ticket changes are no bake inputs and need no code gate (0400). An unfinished handoff must not hide eligible work (0379).

## Consequences
Boards read these records: ADR 0509. Procedure: docs/agents/issue-tracker.md, docs/manual/landing.md "Task records".

## Replaces
- 0306: carried, except point 5 (live ticket fields move to the state repository): replaced by 0379 and 0400; and point 6 and
  the temporary transports: replaced by 0366. Phone access, over a private network, stays a later step of FEAT.583.
  Beads was considered and not taken: the records, ids, acceptance page, verifier and trailers stay.
- 0379: carried, except keeping `owner` apart from the assignment on pickup: replaced by 0441.
- 0398: item 5 only.
- 0400: carried as amended on 2026-12-18; "ADRs and plans stay on main" was replaced by that amendment.
- 0441: carried whole. Dropped as finished work: the rollout order.

## Sources
ADRs 0306, 0379, 0398, 0400, 0441.
