---
id: "FIX.1906"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the whole-map count of walls starting above both floors is 0 or named"}
topic_plan: "self"
fast_check: "test_side_frames.py"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-26", "sha": "5d3516c66050", "verdict": "land", "check": ["test_side_frames.py"], "remaining": "bake (7s and what follows); then only the 14 named keys changed, floating starts 0; pictures of 102807 102808, 18808 west, 22040 west and north, 105225 south", "source": "storage/topics/bugfixing-1224b/review-independent-1906.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
track: "House kit track"
user_word: {"quote": "IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.", "day": "2026-12-30", "source": "the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0)", "recorded_by": "6f05406a-8f1e-50de-9ca7-a08a71901553"}
closed: "2026-12-30"
---

# FIX.1906 — A wall between two ground rooms hangs in the air where another room stands above one of them (102808 south, 8 walls, most in Angmar)
## Goal and scope

Outcome: see the title and the evidence below.
Constraints: cured at the cause, for every place it affects; no room list; closed comes from the exits only.

## Acceptance

- No wall piece starts above both floors it stands between with nothing below it, over the whole map, or the case is named with its reason.
- The wall of the room stacked above does not change.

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

## Decisions and evidence

Cause A of FIX.1791 (storage/topics/bugfixing-1224b/1791-findings.md), proven by the worker: edge_deck() takes the higher deck of the two faces, so side_frames.flat_ground() puts the floor of the room stacked above under the wall pieces. Direction: a ground per edge in side_pieces, or a job of its own for that edge. Needs a bake.

## Independent review 2026-12-26 · 5d3516c66050 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 5d3516c66050
- verdict: land
- check: test_side_frames.py
- remaining: bake (7s and what follows); then only the 14 named keys changed, floating starts 0; pictures of 102807 102808, 18808 west, 22040 west and north, 105225 south
- source: storage/topics/bugfixing-1224b/review-independent-1906.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Audit against git 2026-12-27

Checked against git: 8d8984495c (fix/bugfixing-joint-1225k) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bugfixing, who can pick it up again for what is left. Its last stage note was: Joint branch 1225k with main (nr1614) merged in, needs a bake; smokes on the merge still to run (rented machine lacks the new props pack).

## House kit check 2026-12-30

Fix 5d3516c660 is on main. test_side_frames passes on tonight's world and the named walls start at floor level.

## Closed by the user, 2026-12-30

> IF house kit already adjusted some place and landed. And there is a ticket about this place - close it.

Source: the user to the Bugfixing session, about 22:00, relayed on the board (a8d646a8baa0). Recorded by 6f05406a-8f1e-50de-9ca7-a08a71901553.
