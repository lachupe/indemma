---
name: indemma-refine
disable-model-invocation: true
description: >-
  Clarify an Indemma topic or ticket before implementation, especially vague requests, a scope change,
  conflicting decisions or a bug with several plausible causes. Define observable acceptance and regression checks.
---

# Refine a topic or ticket

Runs in the assigned session. Use [the ticket procedure](../../../docs/agents/issue-tracker.md).

1. Read the original request, corrections, rejections and the relevant plan and ADRs. Inspect current behaviour.
   Separate user requirements, implementation choices and temporary migration exceptions. Preserve the wording of
   non-negotiable constraints and their source. Find the affected callers, prior failures and one counterexample.
2. Walk the decisions in dependency order. Investigate what the repository can answer. For each unresolved choice
   that would change behaviour, scope, cost or success, ask one focused question with your recommendation first.
   Give a concrete example distinguishing the options. Record the answer immediately and follow its consequences.
   Stop asking when the remaining choices are reversible engineering details. An explicit answer already given stands.
3. Put shared requirements under `## Topic acceptance` in the existing plan. One bullet per observable outcome.
   Include what must stay unchanged, forbidden shortcuts, and a failure case. Put narrower outcomes under
   `## Acceptance` in each ticket. Link the plan. Use `self` only for an independent task.
   A migration step must say what remains for the topic. Never redefine the topic to match a passing partial test.
4. Choose the fastest check that would catch the reported problem and a likely regression. Name a deeper check
   for risky interactions or explain why it adds little. Choose the evidence route for each result. Run
   `tools/task_index.py route` as documented in the ticket procedure, then check the brief.
5. If a necessary answer is missing, block via `python3 tools/task_index.py block ID --question="..."`. Otherwise pick up via `python3 tools/task_index.py pickup ID` and begin the work.
   On changed instructions or compaction, compare against the original constraints again.
