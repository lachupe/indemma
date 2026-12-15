# One record per ticket

The Markdown record in `docs/tasks/backlog/{features,fixes,mapedits,perf}/` owns scope, status, stage and evidence.
Its path stays fixed. The board reads records on origin/main and overlays events about work in progress.
Use `tools/status.py brief ID` for local work, `tools/status.py board` for shared state.
TODO, pipeline, category indexes and the board archive are generated views.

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

## Evidence and closure

Status describes remaining work. Stage locates the work in the pipeline. A ticket can need verification
without being ready for the user. Recheck the original request and later answers before reporting a pass.

| When | Who updates the record | Result |
|---|---|---|
| Work starts, then the branch is ready to gate | Worker | `fixing`, then `gate` before the final commit |
| Gate passed and branch collected, then package running | Coordinator | `package`, then `baking` where applicable |
| A change lands | Landing tools | `Fixes:` names only completed work. Related room tickets enter through the changed-room feed. The landing writes `landed`. |
| Only tools, tests or records changed and the ticket names checks | Landing or verifier | A gate covering the fix and listing every check as passed closes it. Otherwise `shots` with `prove_by` waits for `python3 tools/verify_tickets.py prove ID` on clean main. Passing closes it directly (ADR 0222). |
| Visual change | Verifier | At `shots`, judge the whole result against the request. Pass with pictures moves to `user`, failure to `fixing`, unclear pictures need a retake. |
| Live check or a judgment pictures cannot provide | Coordinator | `live` when needed. Only an explicit dated user decision permits `stage ID ask-user --why=...` from landed shots or live (ADR 0294). |
| Awaiting the user at `user` | Coordinator applies acceptance | Done closes, Broken reopens with the user's words, Skip leaves it pending. |
| Waiting on a user decision | Owner | `block ID --question=...` clears the stage. Record the answer, unblock and assign the next action together. |

Use [the board](../manual/status-board.md) for questions and acceptance. A message acknowledgment records
reading. Applying the answer on a branch and landing the record updates shared state. Done and superseded
records stay in place. A replacement ticket needs a link and reason for supersession.
