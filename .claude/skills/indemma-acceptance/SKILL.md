---
name: indemma-acceptance
description: >-
  Run the user's acceptance round for Indemma tickets end to end: collect the tickets that are really ready (landed by
  a Fixes: trailer AND passed by a picture verifier, stage `user`), serve them on the acceptance page (tools/accept.py)
  with the open questions, then apply the user's verdicts on a branch (Done closes, Broken reopens with the user's
  words), land it and route every reopened ticket to its owner. Use for "acceptance", "accept tool", "acceptance page",
  "what can I check", "push tickets to acceptance", "apply the acceptance results", "close or reopen tickets", or when
  a results file appears in storage/acceptance/.
---

# Acceptance round

Runs: the coordinator's session (it owns git and the landing); never delegated ([agent workflow](../../../docs/agent-workflow.md)).

Tool: `tools/accept.py` (its header has every rule); stages: `tools/task_index.py` STAGES and [pipeline](../../../docs/tasks/pipeline.md);
pictures before the page: skill indemma-verify-tickets. Each row shows the player's picture when asking beside the pictures the fix was passed on (both kept with the ticket in keep/finds/, FIX.791 step 6).

## The one rule (2026-12-01)

Only tickets whose fix LANDED and whose pictures a verifier PASSED reach the user. On 2026-12-01 the page carried 389
tickets, most only "named" by a commit or a date-named hand spec; the user marked 51 broken, 32 of them never touched
by anything ("i have the feeling you did not really sort them"). FIX.791 made this mechanical; do not work around it.

How a ticket moves (nothing else may move it; `task_index.py stage` refuses, FIX.791 slice 2):

| stage | who moves it there | on what proof |
|---|---|---|
| `shots` (landed, needs pictures) | `land.sh` (tools/land_stages.py) | a landed commit with a `Fixes: ID` trailer; writes `landed: "<sha> <day>"` |
| `user` (needs the user's acceptance) | `verify_tickets.py apply` | a verifier passed its pictures (and, after FIX.791 step 5b, the room changed) |
| done / back to `fixing` | `accept.py apply` | the user's Done / Broken on the page |

Never: stage a ticket from a text match (a number in a commit subject, a `mapedit_MMDD_*` spec name, a triage or
"likely fixed" note); a green gate as proof for a map edit; a page of unchecked tickets (`--unchecked` is deleted).

## 1. Collect

1. On the test machine's main checkout, after the last landing: `git pull`, then
   `python3 -c "import sys;sys.path[:0]=['tools','.'];import accept;print(accept.counts())"`
   prints verified (stage `user`) / landed not pictured (`shots`) / the rest.
2. Tickets at `shots` first get pictures: skill indemma-verify-tickets (`verify_tickets.py capture --stage=shots`, a
   fresh verifier judges, `apply` on a branch, land). Only then do they count.
3. Open questions (`## Question for the user` sections) ride along: `accept.py --questions` lists them alone.
4. A review table for a decision (e.g. player requests not from the user's install, skill indemma-intake-requests) is a
   ticket with a `## Cases to check` table: it opens at any stage (`accept.py ID`).
5. Tell the user the counts before serving, in game terms: "30 verified rooms to check, N questions; M landed but not
   yet pictured (not on the page)". If the user asks for "all possible", give the same split and serve only the verified.

## 2. Push to the page

1. Serve on the test machine (arch) as a job, so it outlives this turn:
   `tools/job.sh start accept-MMDD -- python3 tools/accept.py` (all `user` tickets + questions), or
   `python3 tools/accept.py ID ID ...` for a chosen set (each must be at `user` or have Cases), `--questions` for questions
   only, `--port=N` when 8765 is taken (the log line names the URL).
2. The page listens on 127.0.0.1 of that machine. The user at arch opens http://127.0.0.1:8765/; from the laptop:
   `ssh -L 8765:127.0.0.1:8765 arch`, then the same URL. Never open it on a screen yourself.
3. What the user wants per row (2026-12-01 21:01): "a room number, mgoto and very short desc what to look at", no
   screenshots. The page shows exactly that (room, click to copy, `mgoto`, the request's words); keep record titles short.
4. Submit writes `<storage>/acceptance/YYYY-MM-DD-HHMM.json`, appends a line to the laptop channel's FROM-LAPTOP.md and
   stops the server. Watch for it (`tools/wait_for.sh accept-MMDD`), do not poll the page.

## 3. Close or reopen (apply)

1. On a fresh branch off origin/main (`chore/acceptance-MMDD-HHMM`, its own worktree):
   `python3 tools/accept.py apply <storage>/acceptance/YYYY-MM-DD-HHMM.json`.
   - Done: status `done`, stage cleared (closed). A comment on Done is kept in the record.
   - Broken: status `open`, stage `fixing`, `## Acceptance DATE: broken` with the user's words verbatim (reopened).
   - Skip / unmarked: nothing changes; the ticket stays at `user` for the next round.
   - Case comments go under `## Acceptance DATE: cases`; answers under `## Answer DATE`, the question leaves its section.
   - It refuses the whole file on an unknown id; applying twice changes nothing.
2. `python3 tools/task_index.py rebuild`, commit `Acceptance YYYY-MM-DD HH:MM: N done, M broken (back to fixing with the
   user's words), K skipped`. Records only: land with `tools/land.sh --no-tests` (docs-only rule); no bake.
3. Keep the raw results file and write `<storage>/acceptance/YYYY-MM-DD-HHMM-broken.md` (id, room, the user's words) when
   anything broke.

## 4. After the round

1. Route each reopened ticket: its record's `Root cause (...)` line names the class ticket (FIX.791-798 on 2026-12-02);
   the session owning that class gets the ids in one message (skill indemma-channel). A ticket with no class goes to the
   map-edit batches (skill indemma-map-edits). The user's words are the brief: give them verbatim, never a paraphrase.
2. A reopened ticket comes back only the lawful way: a branch whose commit carries `Fixes: ID`, landing, pictures, a
   verifier's pass. Several "broken" rounds on one ticket: send it to the class ticket's owner with all the verdicts, or
   ask Fable for the cause.
3. Answers to questions: the worker who owns the ticket acts; decisions that set a rule also get an ADR (skill
   indemma-task-records).
4. Report in the reply: done N, broken M (ids with a few words each and who now owns them), skipped K, questions
   answered. Update the coordinator's running to-do.
