---
id: "FIX.2179"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "a straight course's cover has the sink and top of the lower wall piece beside it"}
topic_plan: "self"
fast_check: "tests.test_face_cover"
deep_check: "count over the baked world's straight covers before and after"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
landed: "ffb5d83bffc7 2027-01-01"
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "82f81553d2", "verdict": "land", "check": ["test_face_cover.py"], "source": "<storage>/topics/bugfixing-1230/review-347.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780", "landed": "ffb5d83bffc7 2027-01-01"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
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

## Cause and count, 2026-12-31

Not built: needs a bake of side pieces (7s). Three causes: course_stones() passes the flanking piece's top only to wall-box kinds, so fences get their own heights; cover pieces are laid at z 0 while footed neighbours are sunk; flanks_of() ignores p.z (drystone cover 0.17 proud). 637 course covers, 98 of them straight kinds (drystone 50, ruined wall 4, fence 43, field fence 1), none sunk. Estimates: 29 of 37 fence covers with flank data differ by more than 0.15 m; 42 of 54 drystone and ruined covers are laid to an unsunk height. Proposal: pass the lower flanking piece for straight kinds and give cover pieces its z and height; flanks_of() counts p.z; red test first in tests/test_face_cover.py.

## Independent review 2026-12-31 · 82f81553d2 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 82f81553d2
- verdict: land
- check: test_face_cover.py
- source: <storage>/topics/bugfixing-1230/review-347.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
