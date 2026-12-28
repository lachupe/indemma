---
id: "FIX.2179"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "Bugfixing"
---

# FIX.2179 — The cover of a hidden way in a low wall stands prouder or lower than the wall beside it (9191 south, 13964 west)
## Goal and scope

Request: found by the bug fixing session on 2026-12-28 in the pictures of FIX.1983; no words of the user.
Outcome: an unfound way in a low wall or palisade looks like the wall beside it (ADR 0504).
Measured: 9191 south stands 0.17 m prouder than its neighbours; 13964 west is 1.23 to 1.30 m high beside neighbours of 2.0 m. Cause by the code: course_stones() lays its pieces at z 0 and flanks_of() ignores z. Needs a bake (side pieces, 7s).

## Acceptance

- The cover at 9191 south and 13964 west has the height, depth and sink of the pieces beside it, in pictures unfound and found.
- The rule is tested red first in tests/test_face_cover.py, and the course covers it changes are counted over the map.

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
