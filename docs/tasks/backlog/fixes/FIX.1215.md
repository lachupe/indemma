---
id: "FIX.1215"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Outdoor free-standing climb up does not hang a rope from ceiling height"}
topic_plan: "self"
fast_check: "tests/way_mouth_smoke.gd"
deep_check: "none: synthetic way-mouth smoke test"
implementers: ["agy-ca702afd"]
stage: "gate"
branch: "fix/1215-outdoor-climb-up-rope-1220"
stage_note: "quick_gate --landing PASS, fresh review PASS; NO BAKE"
assignment: {"session": "agy-ca702afd", "machine": "archalpha", "started": "2026-12-20T09:23:04Z"}
---

# FIX.1215 — A free-standing climb up outdoors is drawn as a rope hanging from ceiling height
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- A free-standing climb up outdoors is not drawn as a rope hanging from empty ceiling height.
- Indoor/underground climbs keep their existing behavior.

## Validation

- `tests/way_mouth_smoke.gd`

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

Named checks: a new test: test_outdoor_climb_not_rope.py (to be written by the fix: a free-standing climb up outdoors is not drawn as a rope hanging from ceiling height).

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

## Capture

Room: unknown, ask the ticket's owner (an outdoor room with a free-standing way up).
