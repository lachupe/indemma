---
id: "FIX.1979"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"test": "The census refuses a side whose rock face is not drawn, as the open strips of FIX.1907, and its new count is reported"}
topic_plan: "self"
fast_check: "test_side_closers_census.py"
deep_check: "quick_gate.sh --landing"
review: {"reviewer": "Opus reviewer ae327460290f42766 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "45873107f7b1", "verdict": "land", "check": ["test_side_closers_census.py"], "remaining": "needs a bake (side_kits.py changed, same output); 7600 east and 7602 south not decided by data", "source": "storage/bugfixing-ten-1227/review.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413"}
implementers: ["Bugfixing", "Bugfixing Ten 1227", "Sonnet worker fix-1979", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "handed-over"
branch: "fix/1979-closed-sides-census-1227@45873107f7b10e8b2bfdfad42adbf8a595479b43"
worktree: "fix-1979-1227-634479"
stage_note: "reviewed, gated, needs a bake: 13:00 bake of 2026-12-28"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "fix-1979-1227-634479", "branch": "fix/1979-closed-sides-census-1227@45873107f7b10e8b2bfdfad42adbf8a595479b43", "started": "2026-12-27T23:51:53Z"}
---

# FIX.1979 — The census of closed sides counts a rock face from floor heights without checking that one is drawn
## Goal and scope

Request: found by the bug fixing session on 2026-12-27; no words of the user. Details in the notes below.
Outcome: the census of closed sides asks whether a face is drawn, not only how high the floors stand.

## Acceptance

- The census refuses the open strips FIX.1907 cured when run on the state before that cure.
- Its new count over the map is in the hand-over.

## Validation

Test-only proof: test_side_closers_census.py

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

## Independent review 2026-12-28 · 45873107f7b1 · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 45873107f7b1
- verdict: land
- check: test_side_closers_census.py
- remaining: needs a bake (side_kits.py changed, same output); 7600 east and 7602 south not decided by data
- source: storage/bugfixing-ten-1227/review.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413
