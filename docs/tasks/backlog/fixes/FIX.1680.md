---
id: "FIX.1680"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "101639 is roofed and shaded; 101442 is not shaded as a whole roof"}
topic_plan: "self"
fast_check: "room_shade_smoke"
deep_check: "landing gate and the picture"
landed: "452b469acecb 2026-12-25"
landed_work: "4df96ab8612d"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "9cc4fe5d35", "verdict": "land", "check": ["room_shade_smoke"], "remaining": "counts after the bake; pictures of 101639, 101442; wording for 101639", "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "452b469acecb 2026-12-25", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1680 — Roofed rooms without a sun flag can still show the dark strip on their floor: the game cannot read whether their roof is whole
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 101639 is roofed and shaded; 101442 is not shaded as a whole roof.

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

Left over from FIX.1667, filed by Bugfixing 2026-12-25. 1,823 rooms are roofed; 1,103 carry NO_SUNDEATH and are shaded by FIX.1667 @ 8741807a34; 720 carry no flag and are left alone, since some are partly open (101639 Partly Roofless, 101442 Ivy Covered Portico) and must not be darkened on a guess. The bake already reads broken roofs (named_ruin and roof_state: whole, holed, half, gone), but writes no such fact per room for the game. Wanted: one per-room roof fact from that same reader, read by MapRoomView.build_shade(); no word list in the game. Needs a bake. Depends on FIX.1667. Capture rooms: 101639, 101442

## Independent review 2026-12-25 · b7b0341f1318 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: b7b0341f1318
- verdict: hold
- check: room_shade_smoke
- remaining: no sheet for 101442 and 119744, each held by a test; the 689 whole rooms searched again for sun and opening words
- source: storage/topics/bugfixing-1224b/review-independent-1680.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 9cc4fe5d3594 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 9cc4fe5d3594
- verdict: land
- check: room_shade_smoke
- remaining: after the bake (3r): counts 665/3/7/45, no sheet for the unknown rows, pictures of 101639, 101442 and a silent whole room, draw cost of the added sheets
- source: storage/topics/bugfixing-1224b/review-independent-1680.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Capture

Capture rooms: 101639, 101442

## Independent review 2026-12-27 · 9cc4fe5d35 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 9cc4fe5d35
- verdict: land
- check: room_shade_smoke
- remaining: counts after the bake; pictures of 101639, 101442; wording for 101639
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
