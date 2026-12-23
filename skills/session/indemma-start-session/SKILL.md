---
name: indemma-start-session
disable-model-invocation: true
description: >-
  Start or reset a Indemma session: learn the current goals, the roadmap, this session's role and where the state lives,
  before any work. Use at the start of every session, after a context compaction or restart, when a session is unsure what
  it should be doing, or when the user says "start", "reset", "remember the process", "what are we doing", "who are you
  here".
---

# Start a session

Runs: this session (the session's model) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

1. Check the repository instructions, `git status -sb`, `git worktree list` and `tools/machine.sh --show`.
   Refresh the base with `git fetch -q origin && git log -1 --oneline origin/main`. Report a stale base if offline.
2. Run `tools/status.py brief ID` for the assigned ticket or `tools/status.py brief --topic="NAME"` for a topic.
   Plain `tools/status.py brief` lists the names. The latest handover is a dated pointer. Check its branch
   and ticket against Git and the current assignment. If absent or offline, use the ticket and flag the gap.
   Read the relevant row in docs/plan/goals.md and ticket sections from the listed path. Consult
   docs/plan/roadmap.md only when choosing what follows. Never load a backlog or handover chain.
   A topic lead runs [indemma-track-check](../indemma-track-check/SKILL.md) here and after steering,
   dispatch decisions, landings and reviews. Resume the active outcome after answering a side question.
3. Take the role from the assignment. A bounded branch is worker work. Ask only if scope or authority is unclear.
   - Worker — indemma-gate-and-hand-over.
   - Topic lead — the goal, its linked plan and the assigned records.
   - Designated coordinator — docs/COORDINATOR.md, indemma-run-batch and indemma-found-and-bake in full.
     Add indemma-overnight when the user is away. Only this role needs the package and queue checks.
4. Check `tools/status.py service status` and `tools/status.py coordinator status`. A service failure is a board issue;
   report it. An enabled dispatcher holds the coordinator assignment: a new human chat must pause dispatch and wait
   for a running bounded run to finish before accepting an explicit takeover. Ordinary sessions do not alter it.
   Register once with `tools/status.py hello --role=ROLE --topics=TOPIC`. Follow indemma-channel for the waiter
   and `tools/status.py inbox --brief` (ADR 0353). Use `tools/status.py board` for coordination or assignment gaps.
   Report current work with `session --state=working --doing="…" --next="…"`; update on changes and before pausing.
   When picking up a ticket, go through `indemma-task-records` (`python3 tools/task_index.py pickup ID`), never edit frontmatter by hand.
5. Before edits, follow AGENTS.md Start and docs/agents/issue-tracker.md. Match the user's words to the
   applicable ADRs, design and a check. Read the skill for this job. State the next action and goal in one line.
6. On reset or compaction repeat this procedure. Compare carried rules and the next step with the original
   request, recent answers, role instructions and current evidence. Correct unsupported instructions in your
   own state note and report any correction. Preserve original decisions and other sessions' records.
7. At a topic change or pause, the lead publishes [one handover](../../../docs/manual/status-board.md#topic-handover)
   with `tools/status.py handoff`. Add `--continue` for explicitly ready, unblocked work that needs another
   turn. Leave it off for a deliberate pause. Report the working state, current branch and next action on
   pickup. Check the board between stages and before handover. Workers update their ticket and message the lead. Do not start a handover file.
