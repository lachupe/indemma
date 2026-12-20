---
name: indemma-context-check
disable-model-invocation: true
description: >-
  Check how full this session's context is and, past about 35-40 %, write a short state note at a clean point and keep
  working (never wait for a /compact); after any compaction, come back through start-session (rules, settings, skills,
  goals read again). Use when the
  user or the coordinator says "check your context", "context check", "compact", "you are getting long", before starting
  a long new job, after a big tool output, or when replies slow down or the session forgets what it agreed.
---

# Context check

Runs: this session (the session's model) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

1. Use the available context indicator. If there is no measure, say so. Avoid loading large outputs to estimate it.
2. Around 35–40% or before a long handoff, reach a clean point. Commit named WIP and push the branch.
   Update the ticket handoff with the SHA, evidence paths, omissions, active jobs, blockers and one next action.
   The lead updates the [topic handover](../../../docs/manual/status-board.md#topic-handover). Workers send the ticket to the lead.
3. Tell the user what is complete, what is running and what waits on a decision. Keep working and watching jobs.
   Never wait for the user to compact.
4. On compaction, restart or an explicit context reload, follow indemma-start-session once, including the
   check of carried rules. A fresh worker starts from the brief and ticket.
