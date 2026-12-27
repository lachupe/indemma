---
id: "FIX.1979"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1979 — The census of closed sides counts a rock face from floor heights without checking that one is drawn
## Goal and scope

Request: found by the bug fixing session on 2026-12-27; no words of the user. Details in the notes below.
Outcome: the census of closed sides asks whether a face is drawn, not only how high the floors stand.

## Acceptance

- The census refuses the open strips FIX.1907 cured when run on the state before that cure.
- Its new count over the map is in the hand-over.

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

## Found while curing FIX.1907

tools/side_closers_census.py (about line 460) answers 'face' from the two floors alone, so it passed the open strips of FIX.1907. It should ask whether the face is drawn. Source: storage/topics/bugfixing-1224b/review-independent-40.md.
