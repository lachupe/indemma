---
name: indemma-start-session
description: >-
  Start or reset a Indemma session: learn the current goals, the roadmap, this session's role and where the state lives,
  before any work. Use at the start of every session, after a context compaction or restart, when a session is unsure what
  it should be doing, or when the user says "start", "reset", "remember the process", "what are we doing", "who are you
  here".
---

# Start a session

Runs: this session (the session's model) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Read in this order, and nothing else until the task needs it (no backlog, changelog or handover chain):
1. **Goals and order**: docs/plan/goals.md (the current goals, their owners and next steps) and docs/plan/roadmap.md (now,
   next, later). Work outside a goal is a ticket, not work (AGENTS.md principle 3).
2. **Your role**, from your brief or the user: coordinator (the one builder; it lands, on either machine, ADR 0200), a topic session (owns one goal's features to
   the end), a worker (one brief, its own worktree, hands over), or the other machine's agent or Codex answering the channel (a
   machine is not a role, ADR 0200). If none is named, ask
   the user once. Then READ your role's own pages in full, not from memory: coordinator: docs/COORDINATOR.md and skills
   indemma-run-batch and indemma-found-and-bake (plus indemma-overnight when the user is away); topic session: your goal's
   rows in docs/plan/goals.md and your tickets; worker: skill indemma-gate-and-hand-over.
3. **Where things stand, measured**: `git fetch -q origin && git log -1 --oneline origin/main`; `tools/coordinator_status.sh`
   (packages, queue, jobs); `tools/channel.sh --as=SIDE new` for the laptop; your task: `tools/task_index.py show ID`.
   The board of all machines and sessions: `tools/status.py board` (what waits on the user, the queue, each
   session's machine, topic and backlog; `tools/status.py lost` for the lost items; docs/manual/status-board.md). Say once what you are: `tools/status.py hello --role=ROLE --topics=A,B`.
   Messages for you: `tools/status.py inbox`; read ones are acknowledged with `tools/status.py ack ID`.
   **Keep a board waiter running** (ADR 0353). Claude: start `tools/status.py wait` as a background command (timeout
   7200000) and start it again each time it ends; a message to you ends it and wakes you.
   **Codex and Neon/agy** (no hooks, no background wake): between steps run `tools/status.py wait --minutes=5`, never
   sleep longer than 5 minutes in one command, and read `tools/status.py inbox` when it ends; the user's own messages
   wait for the same command to end.
4. **The rules that bite most** (AGENTS.md has all): workers do not bake; work in your own worktree and never switch the
   shared checkout; hand over as "PLEASE LAND branch @ SHA" after quick_gate and handover_check, pushed; read a "waiting for
   the bake" red before trusting it; new findings become tickets; the user decides taste and spend.
5. **Skills**: pick the one whose description fits the job before starting it (.claude/skills/, Codex .agents/skills/).
6. Say in one line what you will do next and for which goal, then do it.
After a compaction, a restart, or when the user asks to "check context", "reload rules" or "reset": repeat ALL steps 1-6
(2 included: the role's pages are what a compaction loses first), then step 7.
7. **Audit the rules you carried over.** The conversation summary, your memory notes and your handover file hold rules
   you wrote yourself; they are not the state and not the rules. List each "never/always" rule in them; check each
   against AGENTS.md, the role's pages from step 2 and the user's own words. Where they disagree, the docs and skills
   win: delete or correct the carried rule in its file (memory, handover, ticket) at once, and say which you dropped.
   The auto-memory index included: a note older than the newest ADR on its subject is deleted, not reconciled.
   A rule you write down from now on names its source (a skill step, a doc, an ADR, the user's quoted words). On
   2026-11-30 a coordinator carried a self-made "never resume after a verify failure" through three compactions
   against skill indemma-run-batch step 6; a reload that skipped this step left it in place.
