---
id: "FIX.1978"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "117725 east and 117726 east: the recorded step equals the ground gap"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_layout_elevation"
deep_check: "tests/elevation_frames_smoke.gd"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "e98516c1f13c 2026-12-28"
landed_work: "d67747a9cbe6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "e0ad16023f21", "verdict": "land", "check": ["test_layout_elevation.py"], "remaining": "needs the bake (3l, 6e, 6w, 8s, 8); then look at 117725 east, 117714 south, 117699 east, 117669 north, 118068 east", "source": "storage/topics/bugfixing-1224b/review-independent-58.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "e98516c1f13c 2026-12-28"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1978 — The step between a street and a house with a fine floor is computed with the wrong sign
## Goal and scope

Request: found by the bug fixing session on 2026-12-27; no words of the user. Details in the notes below.
Outcome: map_elevation.across() gives the step between a street and a house with a fine floor the right sign.

## Acceptance

- The step at 117725 east and 117726 east has the sign and size of the real ground gap.
- Every reader of raise_of() is listed with what changes for it; no other side changes unexplained.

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

map_elevation.across() subtracts raise_of() (bake/layout_py/ground_choice.py:312, 0 for a room with a fine floor) from the street's lift, so the rise comes out negative: rented probe 117725 east -2.4 against a ground gap of 2.9, 117726 east -1.9 against 3.4. No face is drawn there. FIX.1907 closes these sides with a wall; the wrong number remains for other readers. raise_of() has about 25 callers: count who reads it before changing it. Source: storage/topics/bugfixing-1224b/review-independent-40.md and 1907-findings.md.

## Decisions and evidence

2026-12-27: the cause named above is wrong, no fine floor is involved. raise_of() is a floor's height over the room's OWN ground: a realised house holds floor minus drawn ground (0.3), a street its land elevation over 0 (2.7); across() subtracts the two. 108 of 17771 records differ from the floor gap, 62 of them with a lifted house (the fault, 33 pairs, 42 rooms), 46 between unlifted rooms (meant). Cure approved by Bugfixing: in across() only, the floor difference where either room is lifted. raise_of() and its about 40 readers stay.

## Cure

across() in bake/layout_py/map_elevation.py: where either room is a lifted house the step is the difference of the floors (the ticket's first cause, the fine floor, was wrong). 62 of 806 side records next to a lifted room change, 16965 other sides are untouched; 15 joined sides move from metres off to 0-0.15. Branch fix/1978-step-sign-1227b @ e0ad16023f21320ba73ed6343bd40912ee0b1275 (the same files as 6ba89fb122, without its unproven changelog line; 1227 without b never merges). Gate 16/17, the red one is face_rows 15333 (FIX.2007, on the base too). Views after the bake: storage/topics/bugfixing-1224b/1978-findings.md.

## Independent review 2026-12-27 · e0ad16023f21 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: e0ad16023f21
- verdict: land
- check: test_layout_elevation.py
- remaining: needs the bake (3l, 6e, 6w, 8s, 8); then look at 117725 east, 117714 south, 117699 east, 117669 north, 118068 east
- source: storage/topics/bugfixing-1224b/review-independent-58.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
