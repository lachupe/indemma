---
id: "FEAT.839"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Board packages"
verification: {"scenario": "The live board shows one row per joined package with its hand-overs inside, and no hand-over whose work is on main"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_status_packages tests.test_status_landings"
deep_check: "tools/py_tests.sh on all tests/test_status*.py"
implementers: ["170d0d0e-2678-44f3-bfb9-90375a0f4328", "Board packages"]
stage: "in-progress"
branch: "fix/board-packages-1227"
worktree: "agent-a6846144731904a55"
assignment: {"session": "170d0d0e-2678-44f3-bfb9-90375a0f4328", "name": "Board packages", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "agent-a6846144731904a55", "branch": "fix/board-packages-1227", "started": "2026-12-27T21:58:05Z"}
---

# FEAT.839 — The status board shows a joined package as one row with its members, and drops hand-overs already on main
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A hand-over whose commit a planned package, another hand-over or a joining branch holds stands under that row, by ancestry or because merging it changes nothing.
- The package row shows its bake label, its state and its members, on the terminal board and on the page.
- A hand-over whose merge into main changes nothing is not in Waiting and not in the plan.
- An unchanged board asks git nothing again about commits it has compared.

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
