---
id: "FIX.1723"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "A branch that changes a shader runs shader_compile_smoke and the facts check at landing"}
topic_plan: "self"
fast_check: "the tests of the gate's lists"
deep_check: "landing gate and the picture or count named in the verification"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-ready-1225h"
worktree: "mume3d-bf-ready"
stage_note: "PLEASE LAND sent, or in the 13:00 bake"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-ready", "branch": "fix/bugfixing-ready-1225h", "started": "2026-12-25T13:08:57Z"}
---

# FIX.1723 — The landing gate lets a forbidden shader form through: shader_compile_smoke is not in the landing set for a changed .gdshader, and tools/facts.py never scans shader files
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A branch that changes a shader runs shader_compile_smoke and the facts check at landing.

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

## Origin, 2026-12-25

Found by the review of FIX.1678: fix/1678b-1225 @ d7bbd20e8c declares an instance uniform in palette_both.gdshader, forbidden by window.storey_rendering and shader_compile_smoke, and its landing gate passed. Source: storage/topics/bugfixing-1224b/review-independent-1678.md

## Independent review 2026-12-25 · 4335a89f5da6 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 4335a89f5da6
- verdict: land
- check: test_fact_owners.py
- source: storage/topics/bugfixing-1224b/review-independent-1723.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
