---
id: "PERF.248"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A comparison with held_over100 0 before and 50 after says worse"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "tests/test_perf_tour.py"
deep_check: "none: one pure Python function, covered by the fast test"
---

# PERF.248 — Tour comparison reports a rise from zero as no change
## Goal and scope

From the independent review of PERF.115 at 8af3d2595d, 2026-12-26. `compare` in `tools/perf_tour.py` gives a 0 % change whenever the
value before was 0. `held_over100` going from 0 to 50 long frames reads "no matter", so a new freeze can pass a comparison.
Starts after PERF.115 has landed.

## Acceptance

- A rise from 0 is reported as worse, with both values, for every column where more is worse.
- 0 to 0 stays "no matter", and a fall to 0 is reported as better.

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
