---
id: "FIX.1701"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"visual": "115892 looking north: no black gap at the hall's ceiling"}
topic_plan: "self"
fast_check: "ceilings_smoke"
deep_check: "landing gate and the picture or count named in the verification"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "57018b20d81e 2026-12-28"
landed_work: "d67747a9cbe6"
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1701 — Lake 115892: black gap between ceiling edge and rock wall at the upper right (also on main)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 115892 looking north: no black gap at the hall's ceiling.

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

Found while curing FIX.1688. Room 115892 (the lake, underground, water) with its hall members 115893 and 115894: looking north from the room's eyes, the ceiling ends at the upper right and black shows between it and the rock wall; the same black is in the main code's picture (hewn block vault), so the ceiling change neither opens nor enlarges it. 115893 looking west into 115892 shows no gap. Likely the dark mouth toward 115893 (hall rise 4.0 against the wall height) or a seam at the hall edge; not diagnosed to the face. Pictures: the lake views of the FIX.1688 runs.

## Waits for the picture machine, 2026-12-25

No cause proven, no code. Lead: hall h115892 is an L of three rooms; its box takes in the missing corner cell 115895, a cave room of its own, and the ceiling's skirt rule (room_ceiling.gd plan_for) may leave the sides towards that corner open. Next: one run that prints plan_for and side_top for 115892 to 115895. Findings: storage/topics/bugfixing-1224b/1701-findings.md. Look also at fix/ceilings-of-their-place-1225 first, which changes ceilings today.

## Capture

Capture rooms: 115892

## Independent review 2026-12-25 · 1bb948689c74 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 1bb948689c74
- verdict: hold
- check: test_hall_owner.py
- remaining: gate red; 115892's gap not shown closed
- source: storage/topics/bugfixing-1224b/review-independent-1701.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 9b6037a648c1 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 9b6037a648c1
- verdict: land
- check: ceiling_halls_smoke, ceilings_smoke, test_hall_owner.py
- remaining: cave_shell bake, then pictures: 115892 115893 115894 34381 34382 96469 116601 109770 120020 120025
- source: storage/topics/bugfixing-1224b/review-independent-1701.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 9029b8ee9d93 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 9029b8ee9d93
- verdict: land
- check: ceiling_halls_smoke, ceilings_smoke
- remaining: pictures after the bake; the mesh count at 34285 on the new world
- source: storage/topics/bugfixing-1224b/review-independent-1701.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

2026-12-26, Bugfixing, pictures on main d8e79d7a0e (storage/rented/results/main-1226-024312-726413/pics): 115892 north and east, 115893 west, 115894 south: no gap between ceiling and rock. 34381 east is NOT closed (black over a torn wall top): FIX.1768. 96469 east: a band of rock in the opening, FIX.1769.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
