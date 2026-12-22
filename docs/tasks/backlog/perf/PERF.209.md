---
id: "PERF.209"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
---

# PERF.209 — Ring houses, ground frames, portals and door leaves are still built whole on the main thread
## Goal and scope

Request: House kit, 2026-12-22, left over from building planned houses off the main thread (FEAT.692, src/runtime/houses/house_draft.gd; one house took 41.4 ms).
Outcome: the same steps for what is still made whole in one frame. Sizes in rows, a Bree house has a median of 356: ring houses 126 to 255, ground frames median 48 and at most 119, one portal of 414, door leaves 2 to 4 a plain house. Measure first: only what passes the frame's slice needs work.
Depends on: FEAT.692 on feat/house-everywhere-1222

## Acceptance

- No single build step of these passes FrameBudget.SLICE_CAP_USEC on the test machine, or the ticket names the one that does and why it stays.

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
