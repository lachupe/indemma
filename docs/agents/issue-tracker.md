# One record per ticket

The Markdown record in `docs/tasks/backlog/{features,fixes,mapedits,perf}/` owns scope, status, stage and evidence.
Its path stays fixed. The board reads records on `ledger` and overlays events about work in progress.
All work with tickets goes through the ticket skills and underneath them through scripts (`tools/task_index.py`,
`tools/ticket_review.py`, `tools/verify_tickets.py`, `tools/accept.py`, `tools/finds.py`, `tools/status.py`).
Never hand-edit ticket frontmatter, `owner`, `stage`, `branch`, `worktree` or `assignment`.
Use `tools/status.py brief ID` for local work, `tools/status.py board` for shared state.
TODO, pipeline, category indexes and the board archive are generated views.

## Tickets within a track

At pickup link the current plan and state what part of its outcome this ticket proves. Keep dependencies,
the latest user decision and what must survive the change beside the original request. Use a short
observable acceptance check. For a settlement include a relationship and the view or walk that proves it.
Follow [the session workflow](../agent-workflow.md#keeping-a-track-on-course) when discussion branches.

After each landing or verdict, [check the track](../../skills/session/indemma-track-check/SKILL.md).
Move the actual ticket through the ledger tools. A landed patch still waits for its required evidence.
Close verified work through the existing review and acceptance route. Supersede only when the successor
carries the full remaining ask and the reason. Keep distinct locations, failed clauses and missing views
individually traceable. Select the next ready ticket from the plan.

## Before editing

1. Search with `tools/task_index.py find "words"`. Extend the existing ask or use `new` as in
   [task commands](../manual/landing.md#task-records). Preserve the original wording, source, latest answers
   and any prior rejection. Name the goal or direct user assignment, scope, exclusions and dependencies.
2. Follow the [area row](../project-index.md), relevant contract and accepted design. Search
   `rg -i WORD docs/adr/INDEX.md` beyond direct ticket links. Read the applicable decisions and replacements.
   Record the constraint and its source once. If implementation differs, describe the gap. If two decisions
   disagree, establish which applies before changing that behavior. Only unresolved choices need a question.
3. For each requested outcome name an observable pass condition and the check or evidence that will show it.
   Name actual `test_*.py` or `*_smoke` checks under `## Validation`. Keep historical and unrelated tests
   outside that section. A ticket-only commit recording an earlier change cannot establish test-only scope.
   Include the fact owner when changing a shared rule. A small change needs only the ticket. Link a shared
   design when multiple tickets depend on the same choices. Mark proposals as proposals. Record a new lasting
   user decision [once in an ADR](../adr/INDEX.md#how-to-add-an-adr), linking it from the ticket.
4. Put the ID in the relevant Tickets cell in [goals](../plan/goals.md). Use Goal, Group or Topic as the
   name column. Link the plan for details. Keep player-visible bugs in their group and bake work on its track.
   Claims coordinate edits. An old handoff grants no ownership.

## Refine once before fixing

New tickets from either filing tool carry `verification`. An empty plan means intake only.
Use [indemma-refine](../../.claude/skills/indemma-refine/SKILL.md). Put one outcome per bullet under
`## Acceptance`. The shared plan holds `## Topic acceptance` bullets. Standalone tickets use `self`.
Link the actual plan for a track. For instance, new bake work uses `docs/plan/bake-track.md`.
Name the regression check and deeper proof or the specific reason the quick check suffices.
A visual check uses the reported room or a `Capture rooms: 123 456` line. The ticket briefing shows the plan.

```sh
tools/task_index.py route ID --topic-plan=self --fast="Check both door states on the fixture" \
  --deep="Walk both ways after reloading the room" --verify="scenario=Opening allows travel in both directions" \
  --verify="visual=The door fits its frame in both states"
tools/task_index.py pickup ID
```

Repeat `--verify` for multiple methods. `pickup` records the session ID, session name, worktree basename, branch and
sets `owner` to the picking-up session. Use the ticket's
`## Validation` section for named tools-only tests. A records-only note cannot establish test scope.
The board and `tools/ticket_review.py list` show the next check and who owns it. A `live` ticket waits
for a specific non-picture check, review or dated decision. Only a genuine live-game check requires playing.

| Method | Required result |
|---|---|
| test | Only tests, tools or documentation. A clean gate or `python3 tools/verify_tickets.py prove ID` proves every named check. |
| scenario | Reproduce the behaviour and affected caller, with the input, result and replay or log. |
| measurement | Compare before and after against the agreed target on matching inputs. |
| live | Record the observation and conditions. Existing permissions for live play still apply. |
| visual | Capture the requested room. Judge the original view and the whole room. Ask for a retake if unclear. |
| judgement | Identify the subjective question. Only the user decides it. |

Record each scenario, measurement or live outcome in order; ticket_review.py publishes it on the records branch at once (ADR 0400). Use the exact short revision
from `landed`. Add `--failed` to return a failed check to the open backlog. The tools never execute text supplied by a ticket.

```sh
tools/ticket_review.py observe ID scenario --landed=SHA --evidence="Both directions passed in replay RUN"
```

When a tied ticket lacks a builder, verify the original branch identity and use
`tools/ticket_review.py attribute ID --session=ID`. A fresh reviewer uses
[indemma-review](../../.claude/skills/indemma-review/SKILL.md) for all criteria, tests and regressions.
Review cannot replace user acceptance. Preserve evidence in the ticket and commit only the reviewed records.

## Who is working on a ticket

Use `tools/task_index.py pickup ID` in the working branch at pickup (sets `stage: in-progress`) and
`tools/task_index.py handover ID` when finished, gated and handed to the coordinator (sets `stage: handed-over`).
Both commands record the session ID, sanitized session name, machine, worktree folder basename, branch and start time,
and set `owner` to the picking-up session (revising ADR 0379 in part; the board shows **In progress** and **Handed over**
separately with owner, worktree and branch). Use `tools/task_index.py release ID` to relinquish work and reset
`owner: "unassigned"`. Use `tools/task_index.py supersede ID --by=OTHER --why=...` and
`tools/task_index.py note ID "..."` instead of editing frontmatter by hand. Record any hold explicitly.
After failed verification keep the finding and leave the ticket open without an assignment.

The assigned service checks changes on refresh and every 15 minutes. After a 24-hour warning,
report progress, hand over or release the ticket. At 72 hours the service releases only safe
inactive assignments. Check Issues for releases and unresolved ownership. The coordinator checks
the branch, jobs, holds and remaining work before resolving an ambiguity. The next landing
persists matching releases. See [ADR 0379](../adr/0379-reconcile-active-assignments-separately-from-topic-ownership.md).

## Evidence and closure

Status describes remaining work. Stage locates the work in the pipeline. A ticket can need verification
without being ready for the user. Recheck the original request and later answers before reporting a pass.

| When | Who updates the record | Result |
|---|---|---|
| Work starts, then the branch is ready to land | Worker | `task_index.py pickup ID` (`in-progress`), then `task_index.py handover ID` (`handed-over`) before the final commit |
| Gate passed and branch collected, then package running | Coordinator | `package`, then `baking` where applicable |
| A change lands | Landing tools | `Fixes:` names only completed work. Related room tickets enter through the changed-room feed. The landing writes `landed`. |
| Only tools, tests or records changed and the ticket names checks | Landing or verifier | A gate covering the fix and listing every check as passed proves it. Otherwise `shots` with `prove_by` waits for `python3 tools/verify_tickets.py prove ID` on clean main. New tickets close after review. Legacy tickets close directly (ADRs 0222 and 0371). |
| Visual change | Verifier | At `shots`, judge the whole result against the request. Pass with pictures moves to independent review, then `user`, failure to the open backlog, unclear pictures need a retake. |
| Live check or a judgment pictures cannot provide | Coordinator | `live` when needed. Only an explicit dated user decision permits `stage ID ask-user --why=...` from landed shots or live (ADR 0294). |
| Awaiting the user at `user` | Coordinator applies acceptance | Done closes, Broken reopens with the user's words, Skip leaves it pending. |
| Waiting on a user decision | Owner | `block ID --question=...` clears the stage. Record the answer, unblock and assign the next action together. |

Existing tickets without `verification` retain their former workflow. For older bugs and map edits follow
[ADR 0370](../adr/0370-route-new-bugs-and-map-edits-by-the-evidence-needed.md). Keep the user’s final check
or record the landed root cause and grounds for confident closure. File a fresh recurrence if it returns.
Never remove a new ticket’s verification field.

Use [the board](../manual/status-board.md) for questions and acceptance. A message acknowledgment records
reading. Applying the answer on a branch and landing the record updates shared state. Done and superseded
records stay in place. A replacement ticket needs a link and reason for supersession.
