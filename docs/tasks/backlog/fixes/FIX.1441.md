---
id: "FIX.1441"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Both ends of one way are the same kind"}
topic_plan: "self"
fast_check: "tests/test_way_kinds.py, the made-up way with two door names"
deep_check: "The list of changed pairs, pictures after the bake"
---

# FIX.1441 — The two ends of one way up or down can be different things, because each end reads its own door name first (93650 up a trapdoor, 93651 down a hole)
## Goal and scope

Request: found with FIX.1384 and FIX.1387 (2026-12-22); the adviser (Fable, ADVICE3.md in <storage>/topics/stabilize-1221) puts it before FIX.1387.
Outcome: one way between two rooms is one kind of thing at both ends: its door name, words and flags are weighed once for the way, not once for each end.
Depends on: FIX.1384 (the same patterns).

## Acceptance

- Made-up case: a way whose two rooms name the door differently ("ceiling" above, "pegs" below) has one kind at both ends, by a stated order of evidence.
- 93650 up and 93651 down are the same thing; so are 10972 and 11021.
- Every pair that changes is listed with both ends' evidence and read against its words.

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
