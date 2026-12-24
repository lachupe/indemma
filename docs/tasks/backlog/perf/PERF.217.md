---
id: "PERF.217"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.217 — A bridge's model still loads on the main thread the first time its deck is planned
## Goal and scope

Request: split from FIX.1636 (its review, 2026-12-24).
Outcome: planning a bridge's deck for the first time loads no model on the main thread.
Constraints: FIX.1636 keeps the carve off the main thread; one owner of the model's mesh (NatureMeshes.mesh).

`DeckJob.plan` (src/runtime/rooms/deck_job.gd) asks NatureMeshes.mesh for the bridge's model on the main thread; a model not loaded ahead
costs 10-20 ms once (a cold jump to 5110). The props stage would load it there anyway a moment later.

## Acceptance

- A cold jump to 5110 shows no load of the bridge's model on the main thread, or the load is spread below the frame's budget.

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

## Note 2026-12-24

Same place, from FIX.1636's second review: a deck planned while its bridge model is still a loading stand-in is kept for that mesh; when the real model takes its place the props stage carves again on the main thread (review-1636.md, point b). Narrow, since PropsAhead loads bridge models during Loading.
