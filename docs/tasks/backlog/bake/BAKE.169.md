---
id: "BAKE.169"
kind: "bake"
status: "done"
priority: "P1"
area: "perf"
renamed_from: ["PERF.180"]
owner: "unassigned"
verification: {"measurement": "lines of the bake's code and declared kinds of steps 7, 7k, 8 and 8t before and after; the files of the next bake equal but for what other branches explain"}
topic_plan: "self"
fast_check: "tests/test_step_folders.py"
deep_check: "rehearsal bake and the next normal bake"
implementers: ["2745cdd2-aab8-5221-8987-7075e448bfa1", "Bake"]
landed: "648e173fdf53 2026-12-22"
landed_work: "648e173fdf53"
review: {"reviewer": "Fresh reviewer of the portal shortcut", "day": "2026-12-22", "sha": "c9964c4033", "verdict": "land", "check": ["test_step_folders.py"], "measured": "declared piece kinds of steps 7, 7k, 8 and 8t: 97 before, 66 after; 44 files, 145 lines added, 1,877 removed; ways and gates of the whole map 24 of 24 sums equal, 3,012 rooms' tiles equal byte for byte", "remaining": "the files of the next bake equal but for what other branches explain", "source": "<storage>/bake-review-1221/checks/review/REVIEW-180.md; its two small deletions stand in 2f22570835 and 66f449c682", "topic": {}, "recorded_by": "2745cdd2-aab8-5221-8987-7075e448bfa1", "landed": "648e173fdf53 2026-12-22"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# BAKE.169 — The bake's shortcut for one moved portal goes: about 900 lines that no release bake used
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Code spaghetti and rewrites, bugs - what do we have to fix?" and "May it be simplified, trimmed down?"
On 2026-12-22 the user gave the bake to the Bake session: "Take over, decide what you do."
Outcome: the shortcut that handles one moved portal outside the normal way of a step is gone, and with it `from_run` (the folder layout before 12 December).
It was built on 2026-12-15 to move one portal room fast. No release bake used it (0 of 49 in the week to 2026-12-21). It is 7 modules with 720 lines, about 200 lines in
`bake/step_folders.py` and special cases in six more files. Steps 7 and 8 declare piece kinds only for it, which wakes them for nothing.
Depends on: FIX.1402 (unwatched layers), which changes the same file; this branch stands on it. Before: BAKE.102 (second land pass), which would have to carry the shortcut along.
Constraints: the release's results stay the same, byte for byte. ADR 0019 (one way, the old path deleted).
Not in scope: a fast look at one edit. That is a preview's job, and lower floors of the normal steps serve it better.

Fact and owner: none changes; the shortcut was a second path to facts the steps own.

## Acceptance

- No module, record field, case by tag or test of the shortcut is left, and no `from_run`.
- What a normal bake used of those modules stands with its owner, not in a file of its own for one function.
- Steps 7 and 8 declare only piece kinds that a normal run reads.
- No file of the world changes.

## Validation

Fast: `tests.test_step_folders`, the tests of the steps whose modules change. Deeper: the next normal bake, whose outputs other branches do not explain must be equal; the runner stops a step
that reads a kind it does not declare.

## Decisions and evidence

- Decided by the Bake session on 2026-12-22 under the user's order above.
- `<storage>/bake-review-1221/steps/X2-orchestration.md`: size, use and the false inputs.

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: a worker of the Bake session, after FIX.1402's last commit
Blockers / unverified: none

## Independent review 2026-12-22 · c9964c4033 · Fresh reviewer of the portal shortcut

- reviewer: Fresh reviewer of the portal shortcut
- day: 2026-12-22
- sha: c9964c4033
- verdict: land
- check: test_step_folders.py
- measured: declared piece kinds of steps 7, 7k, 8 and 8t: 97 before, 66 after; 44 files, 145 lines added, 1,877 removed; ways and gates of the whole map 24 of 24 sums equal, 3,012 rooms' tiles equal byte for byte
- remaining: the files of the next bake equal but for what other branches explain
- source: <storage>/bake-review-1221/checks/review/REVIEW-180.md; its two small deletions stand in 2f22570835 and 66f449c682
- recorded_by: 2745cdd2-aab8-5221-8987-7075e448bfa1

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
