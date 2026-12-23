---
id: "FIX.1447"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "9381b3acef56 2026-12-23"
stage: "live"
stage_note: "Missing to close: an independent review; a named check (a test_*.py, *_smoke or indemma-libs:TestName that proves it) \u00b7 name the builder with ticket_review.py attribute FIX.1447 --session=ID"
---

# FIX.1447 — The open side census measures a house on a side as a thin line: 2746 east and 1927 north count as open
## Goal and scope

Request: found while fixing FIX.1206, 2026-12-22 (House kit).
Outcome: `open_sides` counts a side as open although a house stands there, because the census takes a house's thin line instead of its body. At 2746 east nothing is missing. Notes: storage topics/feat-633/review-43/claude-1221/wall-depth.md, step D.
Depends on: FIX.1206 on fix/kit-wall-depth-1222

## Acceptance

- 2746 east is no open side in the census, and a side with a real gap still is.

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
