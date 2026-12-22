---
name: indemma-prioritize
disable-model-invocation: true
description: >-
  Set the priority and goal of Indemma tickets (features, bugs, fix-mes, map edits) by one set of rules, and keep P0/P1
  meaningful. Use for "prioritize", "what is important", "triage the backlog", "too many P1", a new ticket without a
  priority, or before picking the next batch of fixes or map edits.
---

# Prioritize

Runs: this session for a few tickets; an Opus subsession for a whole-backlog pass, with this skill as its brief ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Read the ticket and its rooms; then one rule, first match wins:
- **P0**: breaks play or landing now (a crash, the player stuck or falling, a package that cannot land, lost hand work).
- **P1**: serves a current goal (docs/plan/goals.md) and is on its path now, or a bug the player meets in many rooms
  (50 or more, or a place the user named).
- **P2**: serves a roadmap "Next" line, or a bug in a few rooms.
- **P3**: everything else, ideas and polish; parked until the roadmap reaches it.
Also set the ticket's goal (the goal row it serves, or none). Map edits follow the same rule; a map edit connected to a bug
goes with that bug (the user, 2026-11-25). On equal priority the alpha order decides: open FIX tickets to zero, then
MAPEDIT, with PERF, BAKE, unfinished topics and required models beside them (ADR 0417). Duplicates and outdated tickets become `superseded` with the reason.
1. Change records only through `tools/task_index.py` (`set ID --priority=PN`, `set ID STATUS`, `supersede`, `pickup`, `handover`, `release`, `note`), each published on the records branch at once; never hand-edit frontmatter.
   A priority the user set on the status page wins over these rules: `tools/status.py priorities` lists those the records
   lack, `--apply` writes them on the records branch; never set such a ticket back without asking.
2. A whole pass: in batches by area, written on `ledger` by the script, with a table in the report (id, old, new, why); P1 should end small enough
   to read in one screen. Taste calls and anything the user once named: ask, never demote silently.
3. Report the new counts per priority and per goal.
