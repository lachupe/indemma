---
name: indemma-acceptance
disable-model-invocation: true
description: >-
  Run the user's acceptance round for Indemma tickets end to end: collect the tickets that are really ready (landed by
  the landing tools and ready at stage `user`), show them on the board Acceptance tab
  with the open questions, then apply the user's verdicts on the records branch (Done closes, Broken reopens with the
  user's words) and route every reopened ticket to its owner. Use for "acceptance", "accept tool", "acceptance page",
  "what can I check", "push tickets to acceptance", "apply the acceptance results", "close or reopen tickets", or when
  a results file appears in storage/acceptance/.
---

# Acceptance round

Runs: the coordinator's session (it owns git and the landing); never delegated ([agent workflow](../../../docs/agent-workflow.md)).

Tool: `tools/accept.py` (its header has every rule); stages: `tools/task_index.py` STAGES and [pipeline](../../../docs/tasks/pipeline.md);
pictures before the page: skill indemma-verify-tickets. Each row shows the player's picture when asking beside the pictures the fix was passed on (both kept with the ticket in keep/finds/, FIX.791 step 6).

## 1. Collect

Use `tools/status.py board` for the current questions and count at `user`. Check the
[verification routes](../../../docs/agents/issue-tracker.md#evidence-and-closure).
Use indemma-verify-tickets for the landing queue, proof and retakes. The only picture exception
for new user checks is an explicit dated decision through `stage ID ask-user` (ADR 0294).
A separate `## Cases to check` table supports intake decisions at any stage.

## 2. Show the user

Use the [board Acceptance tab](../../../docs/manual/status-board.md) by default (ADR 0345).
`tools/status.py open` prints its URL. Keep the screen rule. Read `tools/status.py answers` and the
results file before applying decisions. A click records an event. The record changes through apply.

For a separate review of selected tickets or cases, serve `python3 tools/accept.py ID ID ...`
on the test machine, or use `--questions` for questions alone. Submit writes a results file under
`<storage>/acceptance/` and stops that standalone server.

## 3. Close or reopen (apply)

1. From a checkout at origin/main:
   `python3 tools/accept.py apply <storage>/acceptance/YYYY-MM-DD-HHMM.json`.
   - Done: status `done`, stage cleared (closed). A comment on Done is kept in the record.
   - Broken: status `open`, no active assignment, `## Acceptance DATE: broken` with any feedback.
   - Skip / unmarked: nothing changes; the ticket stays at `user` for the next round.
   - Case comments go under `## Acceptance DATE: cases`; answers under `## Answer DATE`, the question leaves its section.
   - It refuses the whole file on an unknown id; applying twice changes nothing.
2. Nothing to land: apply wrote the results on the records branch at once (ADR 0400); no branch, no bake.
3. Keep the raw results file and write `<storage>/acceptance/YYYY-MM-DD-HHMM-broken.md` (id, room, the user's words) when
   anything broke.

## 4. After the round

1. Route each reopened ticket: its record's `Root cause (...)` line names the class ticket (check with
   `tools/status.py brief ID` that it is still open; a closed one counts as no class);
   the session owning that class gets the ids in one message (skill indemma-channel). The next worker claims it via
   `tools/task_index.py pickup ID` (never hand-edit ticket frontmatter). A ticket with no class goes to the
   map-edit batches (skill indemma-map-edits). The user's words are the brief: give them verbatim, never a paraphrase.
2. A reopened ticket comes back only the lawful way: a branch whose commit carries `Fixes: ID`, landing, pictures, a
   verifier's pass. Several "broken" rounds on one ticket: send it to the class ticket's owner with all the verdicts, or
   ask Fable for the cause.
3. Answers to questions: the worker who owns the ticket acts; decisions that set a rule also get an ADR (skill
   indemma-task-records).
4. Report in the reply: done N, broken M (ids with a few words each and who now owns them), skipped K, questions
   answered. Update the coordinator's running to-do.
