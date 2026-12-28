---
id: "FIX.1782"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "34334:south:unfound at eye height"}
topic_plan: "self"
fast_check: "doors_smoke"
deep_check: "model_door_passage_smoke"
landed: "7e2b29d0da19 2026-12-26"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "7e2b29d0da19", "verdict": "land", "check": ["closed_bays_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "7e2b29d0da19 2026-12-26", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1782 — Hidden way 34334 south: its cover is a closed carved dwarven doorway and so gives the secret away
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Until found, 34334 south looks like the wall beside it and nothing marks the way; the same for every hidden way whose cover is our own choice (ADR 0504).

Capture rooms: 34334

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

2026-12-26, review of FIX.1513 (storage/topics/bugfixing-1224b/review-independent-546-1513.md): the room's words say nothing of the south side, the cover is our choice, against ADR 0504. Picture: storage/rented/results/probe-546-1513-bookcase-1226-041329-1852961/pics/d34334_from.png.

## Independent review 2026-12-26 · 2ac02b8beb5a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 2ac02b8beb5a
- verdict: hold
- check: way_object_rows_smoke, hidden_house_side_smoke
- remaining: the seen state tested on drawn pieces, facts rows, three more smokes
- source: storage/topics/bugfixing-1224b/review-independent-1782.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · c60e3e3aacc9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: c60e3e3aacc9
- verdict: hold
- check: closed_bays_smoke, way_object_rows_smoke
- remaining: 8 all-window fronts get two plain bays where the hidden door is; front must be decided by the bake's rule
- source: storage/topics/bugfixing-1224b/review-independent-1782.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-26 · 41b4364d6c4f · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 41b4364d6c4f
- verdict: land
- check: closed_bays_smoke, way_object_rows_smoke
- remaining: 1648 S and 13 more faces whose door a model draws: FIX.1893
- source: storage/topics/bugfixing-1224b/review-independent-1782.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- answers: round 2: the filled bay carries on the front bay the bake laid
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 7e2b29d0da · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 7e2b29d0da
- verdict: land
- check: closed_bays_smoke
- remaining: picture of 34334
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

- 2026-12-28, pictures of main 6bd69ee953 (baked), looked at by the Bugfixing main session: holds. 34334 south, unfound: plain wall like its neighbours, nothing marks the way; found: the doorway (storage/rented/results/probe-look-nb4-1228-1228-083508-3888879/pics/34334s_u.png, 34334s_f.png).

## Independent review 2026-12-28 · 7e2b29d0da19 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 7e2b29d0da19
- verdict: land
- check: closed_bays_smoke
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
