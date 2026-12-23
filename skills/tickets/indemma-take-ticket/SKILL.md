---
name: indemma-take-ticket
disable-model-invocation: true
description: >-
  Take a ticket and carry it to its next state: pick it, claim it with your session name, branch and worktree, and leave
  it in the state it is really in. Use when starting work on a FEAT, FIX, MAPEDIT, PERF or BAKE ticket, checking whether
  a ticket is already met, triaging many tickets at once, handing tickets to workers, or when the board still says open
  for a ticket somebody worked on.
---

# Take a ticket

Runs: this session. The state of the ticket is part of the work: a ticket you read, checked or changed is not `open` when you stop.

1. **Take it** from the worktree you will work in, before you read its code or data:
   `python3 tools/task_index.py pickup ID --name="YOUR SESSION"`, or let it choose: `pickup --next --kind=mapedit [--priority=P1]`.
   Branch and worktree come from where you run it (`--branch=`, `--worktree=` when the work sits elsewhere).
   Expect `ID: stage in-progress (name, worktree, branch)`. Any other answer means you do not hold it. Do what the line names, then run it again:
   - `write concrete bullet points under ## Acceptance`: write them from the user's words into the ticket's file (`find ID` names it), then `python3 tools/records.py commit -m "ID: acceptance" FILE`.
   - `set a verification method` or `name the shared docs plan`: `python3 tools/task_index.py route ID --topic-plan=self --fast="the quick check" --deep="the fuller check" --verify="visual=what the picture must show"` (methods: docs/agents/issue-tracker.md).
   A ticket in a town, village, castle or fort: ask the House kit session on the board first, and wait for its word before you build
   (docs/current/mapedit-process.md, Triage).
2. **Work it**, then leave it by the one row that is true:

   | What is true now | Command | The board then says |
   |---|---|---|
   | My fix is on a branch, not gated yet | nothing. Whoever collects the fix onto another branch runs `pickup ID --branch= --worktree= --name=` with theirs | in progress |
   | Gated, `PLEASE LAND` goes out | `handover ID` | handed over |
   | It was met already, or only a picture can tell | `outcome ID met --why="room, side, what the data shows; what is still owed"` | needs-verification |
   | It waits on another ticket, a model or another owner | `outcome ID waits --why="FIX.123 lays the wall"`; no such ticket: `new --kind=fix --title="..."` first | blocked |
   | It is not met, nothing blocks it, and I stop here | `note ID "cause and next step"`, then hand it to the next session, which picks it up; until then it stays with you | in progress |
   | It needs the user | `outcome ID ask --why="One question?"` | needs-decision |
   | I never looked into it | `release ID --why="..."` | open |

3. **Check** before you report: `python3 tools/task_index.py show ID | head -20`. Report the state in the same words.

**Many tickets, or workers.** Each worker picks up its own tickets under its own name; the one who hands them out answers for
their states. Every brief carries steps 1 to 3 with the ticket's ID, a check against data only included: a verdict in a report file changes nothing on the board. When the workers are done, compare your
list with `python3 tools/task_index.py list --kind=mapedit --status=open` and correct the rest before the summary. One call takes many IDs: `pickup ID ID ID`. Give it time (each
call pushes); a call that was cut off may have written part, so look at `tools/records.py status`.

Creating, priorities and decisions: [indemma-task-records](../indemma-task-records/SKILL.md). What closes a ticket:
[one rule](../../../docs/agents/issue-tracker.md#when-a-ticket-closes).
