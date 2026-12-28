---
id: "FIX.1678"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"visual": "113746 opened: no half of the floor is black"}
topic_plan: "self"
fast_check: "named_house_lid_smoke"
deep_check: "landing gate and the picture"
landed: "b1a71bf21135 2026-12-25"
landed_work: "3147217ec4eb"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "b1a71bf211", "verdict": "land", "check": ["named_house_lid_smoke"], "remaining": "pictures of 38004 and 105510", "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "b1a71bf21135 2026-12-25", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1678 — Ruined Farmhouse 113746: the near half of the ruin's floor is black, with grass growing out of it
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 113746 opened: no half of the floor is black.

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

## Note 2026-12-25

Found by Bugfixing on 2026-12-25 while judging FIX.1675's pictures, main 220527f020, not asked for by the user. storage/topics/bugfixing-1224b/1675-crops.png, top left: standing in the ruin, noon, camera above, the half of the floor nearer the camera is flat black with grass standing in it; the other half is a plain grey floor. Cause not looked at: a hole cut in the land under the house, a missing floor piece or the cutaway view are guesses. First step: a picture from the opposite side, to see whether the black half follows the camera. Capture rooms: 113746

## Note 2026-12-25

2026-12-25 (Bugfixing), main 56b35d0fab: judged from four views (storage/topics/bugfixing-1224b/1678-sheet.png; findings 1678-findings.md). The black half is always the half nearer the camera. Ruled out by pictures: missing land, the land's cut, sun shadow, the room layers, and FIX.1685's fault (its branch changes nothing here). Reading of the pictures, not proven by a run: the grey 'floor' is a slanting piece of the model House_Ruined.glb itself; the opening of a house toward the camera cuts it away on the near side, and what then shows is the inside of the model's base, black, with the grass of the land standing through it. Next: capture with the house opening off to prove it; then keep the model's floor from being cut, or let the land show there. Other rooms with House_Ruined.glb should show the same.

## Independent review 2026-12-25 · d7bbd20e8c80 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: d7bbd20e8c80
- verdict: hold
- check: shader_compile_smoke
- remaining: plate_top as a plain uniform on the opened twin, no instance uniform; a test of the real model foot
- source: storage/topics/bugfixing-1224b/review-independent-1678.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · b1a71bf21135 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: b1a71bf21135
- verdict: land
- check: named_house_lid_smoke
- remaining: pictures of 38004 and 105510 opened
- source: storage/topics/bugfixing-1224b/review-independent-1678c.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Capture

Capture rooms: 113746

## Independent review 2026-12-27 · b1a71bf211 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: b1a71bf211
- verdict: land
- check: named_house_lid_smoke
- remaining: pictures of 38004 and 105510
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28, pictures of main deb2541994, looked at by the Bugfixing main session: holds. 113746 opened: the floor is one even dark tone, no black half, no grass (storage/rented/results/probe-look-nb4c-1228-1228-095540-670942/pics/1678_113746.png).

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
