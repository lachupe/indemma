---
id: "BAKE.236"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Step 7k wall time and the tiles task's seconds before and after, equal results"}
topic_plan: "self"
fast_check: "tests/test_cave_shell_blocks.py"
deep_check: "replay of the largest spaces old against new, then the next bake"
implementers: ["29a42101-26b3-5da6-908d-7615aaec9d97", "Bake"]
review: {"reviewer": "fresh reviewer", "model": "Claude Sonnet", "day": "2026-12-28", "sha": "f2ccfe4aca", "verdict": "land", "check": ["test_cave_shell_blocks.py"], "measured": "CPU s: Goblin-town 218.3 to 161.2, Moria 166.5 to 137.4", "remaining": "step 7k wall time in the next cave bake", "source": "<storage>/topics/bake-236-1227/review.md", "topic": {}, "recorded_by": "29a42101-26b3-5da6-908d-7615aaec9d97"}
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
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

## Independent review 2026-12-28 · f2ccfe4aca · fresh reviewer

- reviewer: fresh reviewer
- model: Claude Sonnet
- day: 2026-12-28
- sha: f2ccfe4aca
- verdict: land
- check: test_cave_shell_blocks.py
- measured: CPU s: Goblin-town 218.3 to 161.2, Moria 166.5 to 137.4
- remaining: step 7k wall time in the next cave bake
- source: <storage>/topics/bake-236-1227/review.md
- recorded_by: 29a42101-26b3-5da6-908d-7615aaec9d97

## Note 2026-12-30

2026-12-30: merged on origin/land/bake-improve-1230 (joined branch for the next shared bake); the 11 covering cave and layout test modules pass; no gate and no bake yet.

## Closing reason 2026-12-31

On main: f2ccfe4aca. The Goblin-town task took 83 s on 31 December, 112 s before.

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
