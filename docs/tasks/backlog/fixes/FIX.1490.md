---
id: "FIX.1490"
kind: "fix"
status: "needs-verification"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "127717f5785b 2026-12-23"
stage: "live"
stage_note: "Missing to close: an independent review; camera unclear: the text of FIX.1490 names FEAT.692; say whose request it is with task_index.py set FIX.1490 --request=ID, or --drop-request=ID --note=WHY where it is only quoted; a named check (a test_*.py, *_smoke or indemma-libs:TestName that proves it) \u00b7 name the builder with ticket_review.py attribute FIX.1490 --session=ID"
---

# FIX.1490 — A miniature built ahead for another frame leaves the lids of its realised rooms at their authored cell
## Goal and scope

Request: found by the review of FEAT.692, 2026-12-22 (House kit); older than that work.
Outcome: a miniature prepared for frame B while A is shown gets its lids with A active, so fit_lid (src/runtime/world/local_space_root.gd:924) returns early and the lids of rooms already realised are not fitted to them. Judged by reading; not seen in the game. A smoke for a miniature half built ahead, with a frame switch and return, is missing too.
Depends on: FEAT.692 on feat/house-everywhere-1222

## Acceptance

- After walking into B every lid of a miniature built ahead sits on its room.
- A smoke covers building ahead, switching the frame and coming back.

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
