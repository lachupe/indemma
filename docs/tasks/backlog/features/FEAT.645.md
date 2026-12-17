---
id: "FEAT.645"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.645 — Status board in its own repository, deployed in minutes
## Goal and scope

Request: The user, 2026-12-16: "Can we probably MOVE the tool out to its own repo, we cannot wait 150 minutes until some bake finishes, this can and must be deployed within minutes".
Outcome: the status board (tools/status*.py, its page, service and tests) lives in its own repository with its own fast gate; a board change deploys by updating the service checkout and restarting, without a game landing. Game tools that use board modules (accept, task_index, land_stages, session_brief, handover_check, gate_results, landing_queue, ticket_review, agent_efficiency, lib/job.sh) call one small client API or the CLI; the board reads game records through the game checkout it is pointed at. First step landed with ADR 0398 (own service checkout, jobs out of the service cgroup).
Depends on: none
Constraints: ADR 0398, 0366, 0306

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
