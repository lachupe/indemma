---
id: "BAKE.236"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "Bake"
verification: {"measurement": "Step 7k wall time and the tiles task's seconds before and after, equal results"}
topic_plan: "self"
fast_check: "tests/test_cave_shell_blocks.py"
deep_check: "replay of the largest spaces old against new, then the next bake"
implementers: ["29a42101-26b3-5da6-908d-7615aaec9d97", "Bake"]
stage: "in-progress"
branch: "perf/7k-tiles-1227"
worktree: "mume3d-7ktiles"
assignment: {"session": "29a42101-26b3-5da6-908d-7615aaec9d97", "name": "Bake", "machine": "archalpha", "worktree": "mume3d-7ktiles", "branch": "perf/7k-tiles-1227", "started": "2026-12-27T22:39:15Z"}
---

# BAKE.236 — Step 7k: the Goblin-town tiles task takes 112 s and sets the step's length; split or speed it
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Every task result of Goblin-town and Moria is equal, old against new.
- Step 7k takes less wall time in the next bake that builds the cave shells.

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
