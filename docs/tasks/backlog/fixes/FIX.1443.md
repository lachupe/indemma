---
id: "FIX.1443"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "e38e67a1ae76 2026-12-23"
stage: "live"
stage_note: "Missing to close: an independent review; a named check (a test_*.py, *_smoke or indemma-libs:TestName that proves it) \u00b7 name the builder with ticket_review.py attribute FIX.1443 --session=ID"
---

# FIX.1443 — A closed house wall gets no piece in the bake: Rivendell 114396 south stands open over 16 m
## Goal and scope

Request: found by the elven kit worker, 2026-12-22.
Outcome: the edge `114396:south|` (Deeds, Writs and Maps, Rivendell) is closed and has kit facts, but side_pieces.bin holds no piece for it. One stands in the hall and looks out on the meadow through a hole 16 m wide (storage topics/feat-633/review-43/claude-1221/goal-3/round-3/rivendell-eye.png, right). Cause not looked for; the 96 m path 8045 lies across that line. Count every closed edge with kit facts and no piece before fixing this one.
Depends on: none

## Acceptance

- 114396 has its south wall.
- No closed edge with kit facts is left without a piece, or each one left out has a stated reason; a check in the bake says so.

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
