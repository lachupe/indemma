---
id: "FIX.1702"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "The seven rooms show pale dressed stone overhead"}
topic_plan: "self"
fast_check: "ceilings_smoke"
deep_check: "landing gate; pictures where a room is named"
landed: "7fe23dc9ffbc 2026-12-26"
landed_work: "c3415e17a2b6"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "bc9ee2dd69b9", "verdict": "land", "check": ["test_readings_materials.py", "ceilings_smoke"], "remaining": "the bake; pictures of 8071 111187 111188 119779 119800 and outside 17480; lay_roof_record removed after the bake", "source": "storage/topics/bugfixing-1224b/review-independent-1702.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "7fe23dc9ffbc 2026-12-26"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1702 — Seven elven rooms whose words name stone overhead get the plaster ceiling; they should have pale dressed stone
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The seven rooms show pale dressed stone overhead; no other room's ceiling changes, or each one is listed with its words.

Capture rooms: 7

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

Found while curing FIX.1688. Seven elven rooms whose own words name stone overhead take the elven plaster ceiling: 13355, 13343, 110118, 113476, 119841, 17870, 13387. They should have pale dressed stone, the plaster's smooth look cut as stone. The rule is the elven layer in data/house_kit/ceilings.json (stone_picture.layers) read through RoomCeiling.stone_picture. Not in the FIX.1688 branch.

## Independent review 2026-12-25 · 1bbf34fa7b4e · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 1bbf34fa7b4e
- verdict: land
- check: ceilings_smoke, test_readings_materials.py
- remaining: bake; 8071 119800 111188 missed, 112049 13378 caught wrongly (in work); lay_roof_record in ceilings_smoke after the bake
- source: storage/topics/bugfixing-1224b/review-independent-1702.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · bc9ee2dd69b9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: bc9ee2dd69b9
- verdict: land
- check: test_readings_materials.py, ceilings_smoke
- remaining: the bake; pictures of 8071 111187 111188 119779 119800 and outside 17480; lay_roof_record removed after the bake
- source: storage/topics/bugfixing-1224b/review-independent-1702.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Seen in the new world

2026-12-26, world of nb1226, looking up, pictures storage/rented/results/tmp-bf-nobake-on-main-1226-1226-165913-934763/pics/u*.png. 8071, 111187, 111188: pale dressed stone overhead. 119778, 119779, 119800 and 102075: a dark blotched stone, right for their words (black slate). 17480 from outside: no fault seen (storage/rented/results/tmp-bf-nobake-on-main-1226-1226-161929-4133904/pics/b17480.png). Left: remove lay_roof_record from ceilings_smoke.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
