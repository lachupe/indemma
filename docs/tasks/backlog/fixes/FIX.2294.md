---
id: "FIX.2294"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "The acceptance bullets hold in the named test"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "fe2ca71167f2", "verdict": "land", "check": ["cobweb_holds_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-156.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1229n@8fe7d3c70a8c68312321bddacc850630e5916804"
worktree: "mume3d-bf-2273"
stage_note: "No bake. Gate --landing passed 19 of 19 and 12 Python on this SHA. Review 156 LAND. Pictures of Dwaling (17242) are still to come."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2273", "branch": "fix/bugfixing-nobake-1229n@8fe7d3c70a8c68312321bddacc850630e5916804", "started": "2026-12-29T12:56:15Z"}
---

# FIX.2294 — Hung things such as cobwebs drop to the floor or shift when their model loads late
## Goal and scope

Request: found 2026-12-29 by the House kit partner (HKP-P2E-4 and P2E-5, storage/topics/house-kit-proofread-1229/findings.md); by reading, not seen in the game.
Outcome: a hung prop keeps its place when MapProps.redress() swaps in its real model.
Depends on: none
Constraints: client only, no bake

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A cobweb hung by exact numbers stands at the same place before and after the swap (red before).
- A thing hung on rock is seated at the swap by the same catalogue as at the first build.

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

## Independent review 2026-12-29 · fe2ca71167f2 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: fe2ca71167f2
- verdict: land
- check: cobweb_holds_smoke
- source: storage/topics/bugfixing-1224b/review-independent-156.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
