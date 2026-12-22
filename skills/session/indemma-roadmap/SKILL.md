---
name: indemma-roadmap
disable-model-invocation: true
description: >-
  Read and maintain the Indemma global roadmap (now, next, later): say where a topic or idea belongs, propose moves with the
  reason, record the user's changes. Use for "roadmap", "what comes after X", "where does this idea go", "global plan",
  "what is later", or when a goal finishes and the next must start.
---

# Roadmap

Runs: this session (the session's model) ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

The roadmap: docs/plan/roadmap.md; the goals of "Now": docs/plan/goals.md.
1. Only the user changes the order. You propose: what, where, why (in game terms), what it displaces.
2. A new idea: find its place (now, next, later) by the user's standing orders (ADR 0417: open FIX tickets to
   zero, then MAPEDIT; unfinished topics, PERF and required models beside them) and the ADR index; file it as a ticket at that priority.
3. When a goal of "Now" closes: propose the next line from "Next" as a goal row, with its tickets and an owner; the user OKs.
4. Record the user's decision in the roadmap the same turn, and an ADR if it changes how something is built or judged.
5. Link plans, never copy them: each line points at its ticket or plan document.
