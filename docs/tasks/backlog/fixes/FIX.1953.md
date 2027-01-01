---
id: "FIX.1953"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Fornost's cliff reads as rock by day with an even slope edge, by picture"}
topic_plan: "self"
fast_check: "the new test of the cure"
deep_check: "pictures"
landed: "e98516c1f13c 2026-12-28"
landed_work: "d67747a9cbe6"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6bd69ee95379", "verdict": "land", "check": ["frame_land_made_up_smoke"], "remaining": "the picture of Fornost's cliff by day", "source": "storage/topics/bugfixing-1224b/review-independent-102.md", "landed": "e98516c1f13c 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.1953 — Fornost's high cliff is nearly black and its slope has a saw-toothed edge
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- By day Fornost's cliff reads as the same rock as other cliffs, or the ticket says why it is only shade.
- The slope beside it has no saw-toothed edge.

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

## Origin, 2026-12-26

Left over from FIX.1943 (review-independent-35.md point 4); pictures storage/topics/bugfixing-1224b/seen-1943/all.png. Colour and light of the face not looked into.

## Decisions and evidence

Nearly black is only shade: the face is rock with the right ground average; the same pixel reads (23,22,21) at 13h and (129,117,101) at 9h when the sun reaches it. Nothing changed for it. The dark zigzag patches at the foot (fornost-erain j 64-84, i 34-51) are ordinary slopes turned from the sun, no cast shadow.

## Independent review 2026-12-27 · e79073ca0097 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: e79073ca0097
- verdict: land
- check: frame_land_made_up_smoke
- remaining: Picture of the Fornost cliff on the second bake of 27 Dec: no field of separate squares, no hard facets at split corners
- source: storage/topics/bugfixing-1224b/review-independent-52.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 6bd69ee95379 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: cliff_face_smoke
- remaining: the picture of Fornost's cliff by day
- source: storage/topics/bugfixing-1224b/review-independent-102.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 6bd69ee95379 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6bd69ee95379
- verdict: land
- check: frame_land_made_up_smoke
- remaining: the picture of Fornost's cliff by day
- source: storage/topics/bugfixing-1224b/review-independent-102.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28, pictures of main deb2541994, looked at by the Bugfixing main session: does NOT hold. Fornost's cliff is still a near black, ribbed wall high over the town, with a saw-toothed foot (storage/rented/results/probe-look-nb4c-1228-1228-095540-670942/pics/1953_ridge.png, 1953_south.png, 1953_east.png). Reopened.

## Decisions and evidence

28 Dec: the client trial fix/1953-cliff-face-1228 @ c64b5ad1d1 (rock beds and clefts by shader on near-vertical land) is DROPPED by the bug fixing session after the before and after pictures: noisy bands and glaring white upright streaks, still black between them. Never merge it. Causes: near black is shade (the east face gets no direct sun after noon) on dark rock, no material or normals fault; ribs come from course_cliffs() in bake/side_pieces/frame_land.py (inferred from the code), the saw-toothed foot from the ramp flanks (FACE_HOLD, FACE_BACK); the height belongs there (hand row in layout_hand.json, room 3851: 'sheer... about a hundred yards straight up'). 11 of 619 frames have drops over 10 units, 2 over 30 (Fornost, Dunland). Next: cure ribs and foot in the bake step, with the next planned bake; then judge the shade again.

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
